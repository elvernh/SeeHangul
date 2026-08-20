# Design system

The "Organic" system. Source of truth is `Design/handoff/styles.css`; `SeeHangul/DesignSystem/Theme.swift` mirrors it into SwiftUI. If they disagree, the CSS wins.

## Color

Xcode generates one `Color` symbol per colorset in `Assets.xcassets/Colors`. **Colorset names contain no underscores or hyphens** — `accent2300` generates a symbol, `accent2_300` does not. `Theme.swift` re-exports the awkward ones under readable names.

| CSS token | Colorset | Swift | Use |
| --- | --- | --- | --- |
| `bg` | `bg` | `.bg` | app ground, light screens |
| `surface` | `surface` | `.surface` | deeper sand behind frames |
| `neutral-100` | `neutral100` | `.neutral100` | cards on the ground |
| `neutral-300` | `neutral300` | `.neutral300` | photo placeholder stripe A |
| `neutral-400` | `neutral400` | `.neutral400` | photo placeholder stripe B |
| `text` | `text` | `.ink` | body, headings, dark screen ground |
| `accent` | `accent` | `.brand` | buttons, scan button, mascot body |
| `accent-200` | `accent200` | `.accent200` | tinted pills, wrong-answer panel, mascot halo |
| `accent-300` | `accent300` | `.accent300` | mascot tongue |
| `accent-500` | `accent500` | `.accent500` | mascot gradient top |
| `accent-600` | `accent600` | `.accent600` | mascot gradient bottom, pressed accent |
| `accent-700` | `accent700` | `.accent700` | text on accent tints |
| `accent-2` | `accent2` | `.sage` | streak card, correct answers, audio button, toast |
| `accent-2-300` | `accent2300` | `.sage300` | correct-feedback panel, tags |
| `accent-2-400` | `accent2400` | `.sage400` | mascot second leaf |
| `accent-2-700` | `accent2700` | `.sage700` | text on sage tints |
| `accent-2-800` | `accent2800` | `.sage800` | correct-feedback text |

Rules from the system:

- Over-round everything. `Capsule()` for buttons and inputs, a large radius for containers. Never a sharp corner.
- Text on a tinted fill uses the deep ramp step (`accent700`, `sage700`), never the base accent — contrast.
- Pressed and hover states step one past base: `accent600` on light, `accent400` on dark.
- Never grey out the warmth. Disabled states lose saturation, not temperature.

## Typography

Three families, all bundled as `.ttf` under `SeeHangul/Resources/Fonts` and registered at launch by `FontRegistry.registerBundledFonts()` — it walks every `.ttf` in the bundle, so dropping a new file into the target is enough. No `UIAppFonts` entry exists or is needed.

| Role | Font | API |
| --- | --- | --- |
| Display, headings, big numbers | Caprasimo 400 | `AppFont.display(_:)` |
| UI and body | Figtree 400/500/600/700 | `AppFont.ui(_:_:)` |
| Every Korean string | Jua 400 | `AppFont.hangul(_:)` |

**Cascading matters.** Neither Caprasimo nor Figtree carries Hangul glyphs, so `display` and `ui` build a `UIFontDescriptor` with Jua in the cascade list. A mixed string like `"안녕, Mira"` renders correctly inside one `Text`. Never bypass `AppFont` with `.custom(...)` or `.system(...)` — that is how tofu boxes appear.

Sizes in use: screen title Caprasimo 32 (onboarding hero 40), card title 19–20, stat number 26–36, body Figtree 13–15.

## Elevation

Two shadows, both view modifiers: `.cardShadow()` for cards on the ground and `.accentButtonShadow()` for warm accent buttons. Do not hand-roll a `.shadow(...)`.

## Shared controls

`PrimaryCapsuleButtonStyle` (`Components/PrimaryCapsuleButtonStyle.swift`) is the full-width capsule. Two ready-made forms, both reached through the `ButtonStyle` shorthand:

| Style | Fill | Label | Used on |
| --- | --- | --- | --- |
| `.primaryCapsule` (default) | `accent`, pressed `accent600` | `neutral-100` | light grounds — onboarding, home, result sheet |
| `.onAccent` | `neutral-100` | `text` | the accent-ground reward screen |

Reach for one of these before writing another button background.

## Mascot

씨앗 ("Ssiat") is drawn from SwiftUI shapes in `Components/MascotShapes.swift` and assembled in `Components/Mascot.swift` — six expressions, five animation loops, no image assets. The handoff README carries the full spec sheet if it is ever swapped for illustrated frames.

## Photo placeholders

Every striped grey/sand block in the mock is a photo placeholder — object photography, avatars, quiz images. Real photography is still outstanding.
