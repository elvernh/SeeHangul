# SeeHangul — app icon

Ssiat as a bust: sprout, body, face. No arms, feet, or wordmark — the shapes stay legible at 40 px.

## Files

- `AppIcon-1024-sage.png` — sage ground (current pick)
- `AppIcon-1024-cream.png` — cream ground
- `AppIcon-1024-sand.png` — sand ground

All 1024 × 1024, sRGB, no alpha, corners already rounded for preview purposes.

**For Xcode:** iOS single-size app icons must be a *square* 1024 PNG with **no rounded corners and no shadow** — the system applies the mask. Drop the flat square into `Assets.xcassets/AppIcon.appiconset` (1024pt, 1x). Use the source below to render a square version if you need it (set `borderRadius: 0`, remove `boxShadow`).

## Source of truth

- `AppIconMark.dc.html` — the mark. Props: `px` (40–1024), `variant` (`cream` | `sand` | `sage`).
- `AppIcon.dc.html` — spec sheet: 1024 master with safe-area guide, iOS size ladder, ground options, home-screen mock.
- `Mascot.dc.html` — full Ssiat with expressions and animation loops.

## Geometry (in a 208 × 208 authoring box, scaled 1.32× inside the icon)

| Part | Value |
| --- | --- |
| Stem | 9 × 34, radius 999, `--color-accent-2`, centered, top 44 |
| Right leaf | 44 × 26, radius `999 999 999 5`, `--color-accent-2`, rotate −14° |
| Left leaf | 34 × 19, radius `999 5 999 999`, `--color-accent-2-400`, rotate 16° |
| Body | inset l/r 16, top 70, bottom 14; radius `48% 48% 44% 44% / 54% 54% 46% 46%`; `linear-gradient(--color-accent-500 → --color-accent-600)`; inner shadow `inset 0 -14px 22px rgba(143,78,35,.35)` |
| Eyes | 34 dia `--color-neutral-100`, 17 pupil `--color-text`, 7 glint |
| Mouth | 52 × 26, `border-bottom: 7px --color-text`, radius `0 0 999px 999px` |
| Cheeks | 26 × 14, radius 999, `rgba(143,78,35,.4)` |
| Halo | circle 78% of icon, `rgba(122,138,94,.16)` (white 14% on sage) |

Icon corner radius in previews: 22.45% of size (iOS superellipse approximation).

## Safe area

Keep all artwork inside a 30/320 inset (≈9.4%) from every edge — checked with the safe-area toggle in `AppIcon.dc.html`.
