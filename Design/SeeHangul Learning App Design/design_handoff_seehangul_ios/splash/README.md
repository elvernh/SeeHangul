# SeeHangul — animated splash screen

Four motion variants, each in light and dark. Live loops and full timing tables: `SplashScreens.dc.html`.

## Source

- `SplashMark.dc.html` — the splash itself. Props: `theme` (`light` | `dark`), `motion` (`sprout` | `pop` | `focus` | `breathe`), `w`, `h`, `duration` (s).
- `SplashScreens.dc.html` — resource sheet: all eight combinations side by side, per-variant timelines, build notes.
- Mascot geometry is identical to `design_handoff_seehangul_ios/app-icon/README.md` — one rig serves both.

## Variants

| Variant | Character | Use |
| --- | --- | --- |
| **Sprout** | Body rises, both leaves unfurl from their stems | Recommended default |
| **Pop** | Scale-in with overshoot + one expanding ring | Highest energy |
| **Focus** | Scan-frame corners converge on the mascot, tagline tracking tightens | Ties the splash to the camera gesture |
| **Breathe** | No entrance — float and a single blink | Near-instant launches |

Timing, per-element delays and easing per variant are in the sheet's TIMELINE cards.

## Grounds

| | Light | Dark |
| --- | --- | --- |
| Background | radial `--color-neutral-100` → `--color-bg` at 115% 78% / 50% 32% | radial `--color-accent-2-800` → `--color-neutral-900` |
| Ink | `--color-text` | `--color-neutral-100` |
| Tagline | `rgba(32,30,29,.55)` | `rgba(245,234,216,.6)` |
| Halo | sage `rgba(122,138,94,.14)` | terracotta `rgba(198,113,57,.16)` |
| Dots / corners | `--color-accent` | `--color-accent-400` |

Mascot fill is unchanged across themes.

## Layout (metrics scale off `width / 320`)

- Halo: 260 circle, centered at 41% height.
- Mascot: 208 authoring box, scaled 1.1×, vertically centered with the wordmark block.
- Wordmark: Caprasimo 34, 26 below the mascot. Tagline `한글을 눈으로` in Jua 14, 9 below.
- Dots: three 7px circles, 7 gap, 48 from the bottom.
- Screen corner radius in previews only — ship full-bleed.

## iOS notes

- Launch screens can't animate. Ship a **static** `LaunchScreen` (ground + mascot at rest, no wordmark motion), then play the animation in the first SwiftUI view and cross-fade to Home when the session resolves.
- Never block on the animation — every variant reads mid-frame, so cut in whenever the app is ready. Budget 2.8s for a full loop.
- Match the launch ground to `UITraitCollection.userInterfaceStyle` so there's no flash between the static and animated stages.
- **Reduce Motion:** render the Breathe end state with no float or blink, wordmark already visible, dots static at 60% opacity.
