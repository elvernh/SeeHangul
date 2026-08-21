# Labeling objects the catalog does not know

`WordCatalog` teaches a few dozen household objects, and Vision only ever sees
those. Point the camera at a ladder and the old answer was "nothing I know
yet". With a Gemini key configured, the app asks a model instead.

This is off by default. Without a key the app never opens a socket during a
scan, and the miss state behaves exactly as it always did.

## Setup

1. Create an API key at [Google AI Studio](https://aistudio.google.com/apikey).
2. Add it to `SeeHangul/Resources/AuthSecrets.plist` — the same gitignored file
   the Google client id uses. Create the file if it does not exist:

   ```xml
   <?xml version="1.0" encoding="UTF-8"?>
   <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
   <plist version="1.0">
   <dict>
     <key>GeminiAPIKey</key>
     <string>AIza…</string>
   </dict>
   </plist>
   ```

3. Optionally add a `GeminiModel` string to pin something other than
   `gemini-2.5-flash`.

Xcode picks the file up through the synchronized group — no project edit.

`LabelingConfig.isConfigured` reports the result. `GeminiLabeler.init?` returns
nil without a key, so `ScanFlowModel` simply has no fallback to call.

## When it fires

Only on a catalog miss, and only with a real capture:

```
Vision recognises a mug          → catalog hit, nothing leaves the phone
Vision recognises nothing useful → one call, one word, or a miss
Simulator with no camera         → demo word, no call
```

That ordering is the whole cost story. Every scan of a common object stays
free, instant and offline; the network is a last resort for the long tail.

## What is sent, and what comes back

Sent: the capture, downscaled to 768pt on its long edge and JPEG-encoded at
0.7 — a few tens of kilobytes, not the several megabytes a full-resolution
photo weighs. Plus Vision's own top five guesses, as context the model may
ignore.

The request pins `responseMimeType: application/json` and a `responseSchema`,
so the answer arrives in the shape of a `LabelDraft`: `recognised`, `hangul`,
`romanization`, `gloss`, `room`, `topikLevel`, and an example sentence in both
languages. `thinkingBudget` is zero — naming an object is a lookup, and
thinking only adds latency to a screen the learner is staring at.

## Why the model is not trusted

`LabelDraft.word` is the gate, and it is strict on purpose. A learner
memorising a hallucinated word is worse than a learner seeing a shrug.

It refuses an answer that:

- is not written in Hangul (models answer in English more often than you would
  expect),
- runs past twelve syllables, which means the model wrote a phrase, not a noun,
- is missing a romanization, gloss, or either half of the example sentence,
- has an example sentence that came back in English.

It repairs an answer that has an out-of-range `topikLevel` (clamped to 1–6) or
an unfamiliar room (falls back to `Home`).

And when the model names a word we already curate, the curated entry wins — the
handwritten sentence and room are better than anything generated on the spot.

Everything above is pure and unit-tested in `LabelDraftTests`; the envelope
parsing is tested in `GeminiLabelerTests`. Neither suite touches the network.

## Failure is a miss

`GeminiLabeler.label` never throws. No network, a timeout at eight seconds, a
401 on a bad key, a blocked prompt, prose instead of JSON — all of them return
nil, and `ScanFlowModel` shows the same "nothing I know yet" it would have
shown anyway. There is no error state to design because there is no error the
learner can act on.

## Before shipping

A key in `AuthSecrets.plist` is compiled into the app and can be pulled back
out of an IPA. That is acceptable for a development or demo build and not
acceptable for the App Store.

The fix is a small server that holds the key and forwards the call.
`ObjectLabeling` exists so that is one new conformance and one line in
`ScanFlowModel.init` — nothing else in the scan flow needs to know.

Restrict the key in AI Studio meanwhile, and keep an eye on usage: one call per
uncatalogued scan is cheap, but it is not free.
