#!/usr/bin/env python3
"""Embed SeeHangul's vocabulary for on-device MobileCLIP matching.

Needs ``pip install coremltools``. Run this developer-only script again
whenever ``SeeHangul/Model/WordCatalog.swift`` changes; it writes the bundled
``SeeHangul/Resources/VocabularyEmbeddings.json`` file.
"""

from __future__ import annotations

import base64
import gzip
import html
import json
import math
import re
import sys
import unicodedata
import urllib.request
from pathlib import Path
from typing import Any


BPE_URL = (
    "https://raw.githubusercontent.com/openai/CLIP/main/clip/"
    "bpe_simple_vocab_16e6.txt.gz"
)
BPE_CACHE_NAME = "bpe_simple_vocab_16e6.txt.gz"
CONTEXT_LENGTH = 77
EMBEDDING_DIMENSION = 512
START_OF_TEXT = "<|startoftext|>"
END_OF_TEXT = "<|endoftext|>"
PROMPT_TEMPLATES = (
    "a photo of a {gloss}",
    "a close-up photo of a {gloss}",
    "a photo of the {gloss}",
)


def bytes_to_unicode() -> dict[int, str]:
    """Return the reversible byte-to-Unicode mapping used by CLIP BPE."""

    byte_values = (
        list(range(ord("!"), ord("~") + 1))
        + list(range(ord("¡"), ord("¬") + 1))
        + list(range(ord("®"), ord("ÿ") + 1))
    )
    unicode_values = byte_values[:]
    next_codepoint = 0

    for byte in range(256):
        if byte not in byte_values:
            byte_values.append(byte)
            unicode_values.append(256 + next_codepoint)
            next_codepoint += 1

    return dict(zip(byte_values, map(chr, unicode_values)))


def get_pairs(word: tuple[str, ...]) -> set[tuple[str, str]]:
    pairs: set[tuple[str, str]] = set()
    previous = word[0]
    for current in word[1:]:
        pairs.add((previous, current))
        previous = current
    return pairs


class CLIPTokenizer:
    """Small standard-CLIP tokenizer with no torch/open_clip dependency."""

    def __init__(self, merges_path: Path) -> None:
        self.byte_encoder = bytes_to_unicode()
        with gzip.open(merges_path, "rt", encoding="utf-8") as handle:
            merge_lines = handle.read().splitlines()

        # This is the vocabulary slice used by OpenAI's SimpleTokenizer.
        merge_lines = merge_lines[1 : 49152 - 256 - 2 + 1]
        merges = [tuple(line.split()) for line in merge_lines if line.strip()]
        vocabulary = list(self.byte_encoder.values())
        vocabulary.extend(f"{value}</w>" for value in self.byte_encoder.values())
        vocabulary.extend("".join(pair) for pair in merges)
        vocabulary.extend((START_OF_TEXT, END_OF_TEXT))
        self.encoder = {token: index for index, token in enumerate(vocabulary)}
        self.bpe_ranks = {pair: index for index, pair in enumerate(merges)}
        self.cache = {START_OF_TEXT: START_OF_TEXT, END_OF_TEXT: END_OF_TEXT}
        # The official tokenizer uses the third-party `regex` module for
        # Unicode \p{L}/\p{N} classes. These stdlib classes cover the same
        # catalog prompts without adding another required dependency.
        self.token_pattern = re.compile(
            r"<\|startoftext\|>|<\|endoftext\|>|'s|'t|'re|'ve|'m|'ll|'d|"
            r"[^\W\d_]+|\d|(?:[^\w\s]|_)+",
            re.IGNORECASE,
        )
        self.start_token = self.encoder[START_OF_TEXT]
        self.end_token = self.encoder[END_OF_TEXT]

    def bpe(self, token: str) -> str:
        cached = self.cache.get(token)
        if cached is not None:
            return cached

        word = tuple(token[:-1]) + (f"{token[-1]}</w>",)
        pairs = get_pairs(word)
        if not pairs:
            result = token + "</w>"
            self.cache[token] = result
            return result

        while True:
            bigram = min(pairs, key=lambda pair: self.bpe_ranks.get(pair, math.inf))
            if bigram not in self.bpe_ranks:
                break

            first, second = bigram
            new_word: list[str] = []
            index = 0
            while index < len(word):
                try:
                    next_index = word.index(first, index)
                except ValueError:
                    new_word.extend(word[index:])
                    break

                new_word.extend(word[index:next_index])
                index = next_index
                # Merge the pair, or keep `first` alone — never both, or the
                # word never collapses and every token stays character-sized.
                if index < len(word) - 1 and word[index + 1] == second:
                    new_word.append(first + second)
                    index += 2
                else:
                    new_word.append(first)
                    index += 1

            word = tuple(new_word)
            if len(word) == 1:
                break
            pairs = get_pairs(word)

        result = " ".join(word)
        self.cache[token] = result
        return result

    def encode(self, text: str) -> list[int]:
        text = unicodedata.normalize("NFKC", text)
        text = html.unescape(html.unescape(text))
        text = re.sub(r"\s+", " ", text).strip().lower()
        tokens: list[int] = []
        for token in re.findall(self.token_pattern, text):
            encoded = "".join(self.byte_encoder[byte] for byte in token.encode("utf-8"))
            tokens.extend(self.encoder[piece] for piece in self.bpe(encoded).split(" "))
        return tokens

    def tokenize(self, text: str) -> list[int]:
        tokens = [self.start_token, *self.encode(text), self.end_token]
        if len(tokens) > CONTEXT_LENGTH:
            raise ValueError(
                f"Prompt has {len(tokens)} tokens; CLIP context length is "
                f"{CONTEXT_LENGTH}: {text!r}"
            )
        return tokens + [0] * (CONTEXT_LENGTH - len(tokens))


def ensure_bpe_cache(path: Path) -> None:
    if path.is_file():
        return

    path.parent.mkdir(parents=True, exist_ok=True)
    print(f"Downloading CLIP BPE vocabulary to {path}")
    temporary_path = path.with_name(f"{path.name}.download")
    try:
        with urllib.request.urlopen(BPE_URL, timeout=60) as response:
            temporary_path.write_bytes(response.read())
        temporary_path.replace(path)
    except Exception as error:
        if temporary_path.exists():
            temporary_path.unlink()
        raise RuntimeError(f"Could not download the CLIP BPE vocabulary from {BPE_URL}") from error


def swift_string(raw: str) -> str:
    """Decode the ordinary Swift string literals used in the catalog table."""

    try:
        return json.loads(raw)
    except json.JSONDecodeError as error:
        raise RuntimeError(f"Could not decode catalog string {raw!r}") from error


def parse_catalog(path: Path) -> list[tuple[str, str]]:
    source = path.read_text(encoding="utf-8")
    string_literal = r'"(?:\\.|[^"\\])*"'
    entry_pattern = re.compile(
        rf"\bmake\(\s*(?P<hangul>{string_literal})\s*,\s*"
        rf"(?P<romanization>{string_literal})\s*,\s*"
        rf"(?P<gloss>{string_literal})\s*,",
        re.MULTILINE,
    )
    entries = [
        (swift_string(match.group("hangul")), swift_string(match.group("gloss")))
        for match in entry_pattern.finditer(source)
    ]

    if len(entries) < 50:
        raise RuntimeError(
            f"Parsed only {len(entries)} catalog entries from {path}; expected at least "
            "50. The WordCatalog.make(...) format may have drifted."
        )

    seen: set[str] = set()
    for hangul, _ in entries:
        if hangul in seen:
            raise RuntimeError(f"Duplicate Hangul entry in {path}: {hangul}")
        seen.add(hangul)
    return entries


def load_text_model(path: Path) -> tuple[Any, Any, Any, Any]:
    try:
        import coremltools as ct
        import numpy as np
    except ImportError as error:
        raise RuntimeError(
            "This script needs coremltools. Install it with: pip install coremltools"
        ) from error

    if not path.exists():
        raise RuntimeError(f"MobileCLIP text model is missing: {path}")

    try:
        model = ct.models.MLModel(str(path), compute_units=ct.ComputeUnit.ALL)
    except TypeError:
        # Keep compatibility with older coremltools releases that do not expose
        # compute_units on MLModel's constructor.
        model = ct.models.MLModel(str(path))
    except Exception as error:
        raise RuntimeError(f"Could not load the MobileCLIP text model at {path}") from error

    spec = model.get_spec()
    input_features = {feature.name: feature for feature in spec.description.input}
    output_features = {feature.name: feature for feature in spec.description.output}
    if "text" not in input_features:
        raise RuntimeError(
            f"MobileCLIP text model has no 'text' input; found {sorted(input_features)}"
        )
    if "final_emb_1" not in output_features:
        raise RuntimeError(
            "MobileCLIP text model has no 'final_emb_1' output; "
            f"found {sorted(output_features)}"
        )

    return model, input_features["text"], "final_emb_1", np


def model_input(tokens: list[int], input_feature: Any, np: Any) -> Any:
    shape = list(input_feature.type.multiArrayType.shape)
    if not shape:
        raise RuntimeError("The MobileCLIP text input has no fixed shape")

    expected_count = 1
    for size in shape:
        expected_count *= int(size)
    if expected_count != CONTEXT_LENGTH:
        raise RuntimeError(
            f"Expected a {CONTEXT_LENGTH}-token MobileCLIP input, found shape {shape}"
        )

    values = np.asarray(tokens, dtype=np.int32)
    return values.reshape(shape)


def embed_prompt(model: Any, input_feature: Any, output_name: str, tokenizer: CLIPTokenizer,
                 prompt: str, np: Any) -> Any:
    values = model_input(tokenizer.tokenize(prompt), input_feature, np)
    try:
        prediction = model.predict({"text": values})
    except Exception as error:
        raise RuntimeError(f"Core ML could not embed prompt {prompt!r}") from error

    vector = np.asarray(prediction[output_name], dtype=np.float32).reshape(-1)
    if vector.size != EMBEDDING_DIMENSION:
        raise RuntimeError(
            f"MobileCLIP returned {vector.size} values for {prompt!r}; "
            f"expected {EMBEDDING_DIMENSION}"
        )
    return vector


def normalize(vector: Any, np: Any) -> Any:
    length = float(np.linalg.norm(vector))
    if not math.isfinite(length) or length == 0:
        raise RuntimeError("MobileCLIP returned a zero or non-finite embedding")
    return (vector / np.float32(length)).astype(np.dtype("<f4"), copy=False)


def build_embeddings(catalog: list[tuple[str, str]], model: Any, input_feature: Any,
                     output_name: str, tokenizer: CLIPTokenizer, np: Any) -> list[dict[str, str]]:
    result: list[dict[str, str]] = []

    for index, (hangul, gloss) in enumerate(catalog, start=1):
        lower_gloss = gloss.lower()
        prompts = [template.format(gloss=lower_gloss) for template in PROMPT_TEMPLATES]
        print(f"[{index}/{len(catalog)}] {hangul} — {gloss}")
        vectors = [
            embed_prompt(model, input_feature, output_name, tokenizer, prompt, np)
            for prompt in prompts
        ]
        average = np.mean(np.stack(vectors, axis=0), axis=0, dtype=np.float32)
        vector = normalize(average, np)
        encoded = base64.b64encode(vector.astype(np.dtype("<f4"), copy=False).tobytes()).decode("ascii")
        result.append({"hangul": hangul, "prompt": prompts[0], "vector": encoded})

    return result


def main() -> None:
    root = Path(__file__).resolve().parents[1]
    catalog_path = root / "SeeHangul" / "Model" / "WordCatalog.swift"
    bpe_path = root / "Tools" / "models" / BPE_CACHE_NAME
    model_path = root / "Tools" / "models" / "mobileclip_blt_text.mlpackage"
    output_path = root / "SeeHangul" / "Resources" / "VocabularyEmbeddings.json"

    catalog = parse_catalog(catalog_path)
    ensure_bpe_cache(bpe_path)
    tokenizer = CLIPTokenizer(bpe_path)
    model, input_feature, output_name, np = load_text_model(model_path)
    embeddings = build_embeddings(catalog, model, input_feature, output_name, tokenizer, np)

    payload = {
        "model": "mobileclip_blt",
        "dimension": EMBEDDING_DIMENSION,
        "normalized": True,
        "entries": embeddings,
    }
    output_path.parent.mkdir(parents=True, exist_ok=True)
    output_path.write_text(
        json.dumps(payload, ensure_ascii=False, indent=2) + "\n",
        encoding="utf-8",
    )
    print(f"Wrote {output_path}")
    print(f"Embedded {len(embeddings)} vocabulary entries.")


if __name__ == "__main__":
    try:
        main()
    except (OSError, RuntimeError, ValueError) as error:
        print(f"error: {error}", file=sys.stderr)
        raise SystemExit(1) from error
