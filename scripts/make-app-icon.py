#!/usr/bin/env python3
"""Render the app icon from the logo spec in Design/handoff (`2e`, option C).

The mark is ㅇㅇ in Jua over 한글, on the `accent` ground. Geometry is the
handoff's 92pt icon scaled to 1024: ㅇㅇ at 30, 한글 at 15, 2pt apart.

    python3 scripts/make-app-icon.py

Writes the three 1024² variants into the app icon set. iOS masks the corners
itself, so the light ground is drawn full-bleed; the dark and tinted variants
are art on transparency, which is what the system composites against.
"""

from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
FONT = ROOT / "SeeHangul/Resources/Fonts/Jua-Regular.ttf"
OUT = ROOT / "SeeHangul/Assets.xcassets/AppIcon.appiconset"

SIZE = 1024
SCALE = SIZE / 92  # the handoff draws the icon at 92pt

ACCENT = (198, 113, 57, 255)      # --color-accent
NEUTRAL_100 = (249, 244, 237, 255)  # --color-neutral-100
ACCENT_200 = (255, 225, 208, 255)   # --color-accent-200

TOP = "ㅇㅇ"
BOTTOM = "한글"


def fade(color, alpha):
    return color[:3] + (round(255 * alpha),)


def render(path, background, top_color, bottom_color):
    image = Image.new("RGBA", (SIZE, SIZE), background)
    draw = ImageDraw.Draw(image)

    top_font = ImageFont.truetype(str(FONT), round(30 * SCALE))
    bottom_font = ImageFont.truetype(str(FONT), round(15 * SCALE))
    gap = round(2 * SCALE)

    # Bounding boxes, so the pair is centred on its ink rather than on the
    # font's line box — Jua carries a lot of leading.
    top_box = draw.textbbox((0, 0), TOP, font=top_font)
    bottom_box = draw.textbbox((0, 0), BOTTOM, font=bottom_font)

    top_height = top_box[3] - top_box[1]
    bottom_height = bottom_box[3] - bottom_box[1]
    total = top_height + gap + bottom_height

    top_y = (SIZE - total) / 2 - top_box[1]
    bottom_y = top_y + top_box[1] + top_height + gap - bottom_box[1]

    draw.text((SIZE / 2, top_y), TOP, font=top_font, fill=top_color, anchor="ma")
    draw.text((SIZE / 2, bottom_y), BOTTOM, font=bottom_font, fill=bottom_color, anchor="ma")

    image.save(path)
    print("wrote", path.relative_to(ROOT))


def main():
    OUT.mkdir(parents=True, exist_ok=True)

    # Light: the accent ground from the handoff.
    render(OUT / "icon-1024.png", ACCENT, NEUTRAL_100, fade((255, 249, 238), 0.85))

    # Dark: the handoff's `text` ground is the system's job, so only the art
    # ships — in accent-200, the alternate the logo sheet pairs with it.
    render(OUT / "icon-1024-dark.png", (0, 0, 0, 0), ACCENT_200, fade(ACCENT_200, 0.85))

    # Tinted: grayscale art, tinted by the system.
    render(OUT / "icon-1024-tinted.png", (0, 0, 0, 0), (255, 255, 255, 255),
           fade((255, 255, 255), 0.85))


if __name__ == "__main__":
    main()
