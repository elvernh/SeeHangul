# Handoff: SeeHangul — iOS app (SwiftUI)

## Overview
SeeHangul teaches Korean vocabulary by pointing a phone camera at everyday objects. The camera names the object in Hangul, the word is saved to a personal album, and practice sessions quiz the learner only on words they scanned themselves. Audience: 18–25, mixed Korean level (most know little or no Hangul). Progress uses **streaks, hearts and XP**; there are no leaderboards.

The primary tabs are Learn, Album, Scan, Practice and Me. Learn owns the room path and today's review; Practice owns flashcards and focused games. The quiz and results remain focused flows outside the tab bar.

## About the design files
The files in this bundle are **design references written in HTML/CSS** — interactive prototypes that show intended look, motion and behavior. They are **not production code to port line by line**. The task is to rebuild these screens natively in SwiftUI, using the app's own patterns. Where this README gives a pixel value, it is the intended value; where SwiftUI has a better-fitting idiom (e.g. `Capsule()` instead of `border-radius: 999px`), use the idiom.

`SeeHangul.dc.html` is a design canvas: several options stacked as turns, newest at top. **Build from turn 4, turn 3 and turn 2** (`4a`, `3a`, `3b`, `2a`). `2a` is the live prototype and holds all thirteen screens; `4a` records the navigation rules. Turn 1 is an earlier exploration in a different palette — ignore it.

## Fidelity
**High-fidelity.** Colors, type, radii, copy and motion are final-intent. Recreate faithfully. The only placeholders:
- Every striped grey/sand block is a **photo placeholder** (object photography, avatar, quiz image). Real photography is still needed.
- The mascot is drawn from geometric shapes (circles and capsules). It is production-viable as-is, but it is also a complete spec sheet if you'd rather commission illustrated frames and animate them with Lottie/Rive.

---

## Design tokens

From the Organic design system (`styles.css` in this bundle is the source of truth).

### Color
| Token | Hex | Use |
| --- | --- | --- |
| `bg` | `#f5ead8` | app ground, all light screens |
| `surface` | `#ebddc5` | canvas behind device frames, deeper sand |
| `neutral-100` | `#f9f4ed` | cards on the ground |
| `neutral-300` | `#dcd3c4` | photo-placeholder stripe A |
| `neutral-400` | `#c0b6a5` | photo-placeholder stripe B |
| `text` | `#201e1d` | body and headings; also the dark screen ground |
| `accent` | `#c67139` | primary — buttons, scan button, reward ground, mascot body |
| `accent-200` | `#ffe1d0` | tinted pills, feedback panel (wrong), halo behind mascot |
| `accent-300` | `#ffc6a5` | mascot tongue |
| `accent-500` | `#d67f48` | mascot body gradient top |
| `accent-600` | `#b2622d` | mascot body gradient bottom, arms; pressed accent |
| `accent-700` | `#8c491a` | text on accent tints |
| `accent-2` | `#7a8a5e` | sage second voice — streak card, correct answers, audio button, toast |
| `accent-2-300` | `#ccdbb2` | correct-feedback panel, "Desk" tag |
| `accent-2-400` | `#aebf92` | mascot second leaf |
| `accent-2-700` | `#56633f` | text on sage tints |
| `accent-2-800` | `#3d472b` | correct-feedback text |

Rules from the system: over-round everything (`radius-lg` for containers, full capsule for buttons and inputs), lean on soft circles as decoration, never sharp corners, never grey out the warmth. Interactive states come from the ramp: hover/pressed one step past base (`accent-600` on light, `accent-400` on dark).

Text on tinted fills uses the deep ramp step, never the base accent (contrast).

### Typography
| Role | Font | Notes |
| --- | --- | --- |
| Display / headings | **Caprasimo** (regular 400 only) | screen titles, numbers in stat cards, reward copy |
| UI / body | **Figtree** 400 / 500 / 600 / 700 | everything else |
| Hangul | **Jua** 400 | every Korean string, all sizes |

Sizes as used (pt = px in the mock):
- Screen title: Caprasimo 32/1.05 (Onboarding hero 40/1.06)
- Card title: Caprasimo 19–20
- Stat number: Caprasimo 26–36
- Body: Figtree 400 13–15, line-height 1.45–1.55
- Label / kicker: Figtree 600 10–12, letter-spacing 0.06–0.12em, often uppercase
- Button: Figtree 700 15–16
- Hangul word (detail): Jua 42–46; scan capture Jua 54; choice row Jua 22; list row Jua 22
- Romanization: Figtree 600 12–14 in `accent-700`

### Radius, spacing, elevation
- Cards: 24–30pt corner radius. Sheets: 34pt top corners. Buttons, pills, tags, avatars: full capsule/circle.
- Screen gutter: 24pt. Card padding: 18–24pt. Gaps between cards: 10–12pt.
- Status-bar safe area: content starts ~74–82pt from the top of the frame (use `safeAreaInset` / `.safeAreaPadding`, don't hard-code).
- Elevation: `0 8px 24px rgba(32,30,29,.07)` for cards; `0 6px 18px rgba(143,78,35,.28)` for the accent button (a warm accent-tinted shadow, not neutral); `0 8px 20px rgba(143,78,35,.35)` for the floating scan button.
- Icons: Lucide at stroke-width 2.75 (SF Symbols at `.semibold`/`.bold` is an acceptable substitute — match the heavier round look).

---

## Screens

### 0a. Sign in (`2a`, entry point)
**Purpose:** the app's first screen. Auth comes *before* onboarding — the camera permission primer only makes sense once we know who is scanning.

Layout on `bg`, 26pt gutter, content starting below the status bar:
1. Wordmark lockup: "S" + ㅇㅇ (Jua 26, `accent`) + "Hangul" (Caprasimo 30).
2. Title "Welcome back" Caprasimo 34/1.1; body "Your album and streak are waiting on this device." Figtree 400 14/1.5 at 55%.
3. Fields: label kicker (Figtree 600 11, tracking .1em, 45%) above a full-capsule input — `neutral-100` fill, no border, 17/20 padding, Figtree 500 15. EMAIL, then PASSWORD.
4. "Forgot password?" trailing text button, Figtree 600 12 in `accent-700`.
5. Primary capsule "Sign in" (`accent`, warm shadow).
6. "OR" divider: 1pt hairlines at 12% either side of a Figtree 600 11 label.
7. Two secondary capsules: "Continue with Apple" (`text` fill, `bg` label) and "Continue with Google" (`neutral-100` fill).
8. Footer, centered: "New here?" + "Create an account" in `accent-700` → Register.

### 0b. Register (`2a`)
**Purpose:** account creation, framed as starting the album rather than as a form.
1. Circular back button (38pt, `text` at 7%) → Sign in.
2. Title "Start your album" Caprasimo 34/1.1; body "One account keeps your scanned words safe if you change phones. Everything still works offline."
3. Fields, same capsule treatment: "WHAT SHOULD SSIAT CALL YOU?" (name), EMAIL, PASSWORD with placeholder "8 characters or more".
4. Password strength meter: three equal 6pt capsule segments, filled in `accent-2`, unfilled `text` 12%, with a Figtree 600 11 verdict label ("Good") in `accent-2-700`.
5. Primary capsule "Create account" → Onboarding 1.
6. Legal note, centered, Figtree 400 11.5/1.5 at 45%: "By continuing you agree to the Terms and Privacy Policy. Photos are processed on your device and never uploaded."
7. Footer: "Already have an account?" + "Sign in".

Validation (not visualised, implement it): email format on blur, password ≥8 characters driving the meter (weak/ok/good), primary button disabled until name, valid email and a valid password are present.

### 1. Onboarding 1 — meet Ssiat (`2a`, `3b` first frame)
**Purpose:** introduce the mascot and the core gesture; single screen, no account wall.

Layout, top to bottom, 26pt side gutter:
1. Three progress dots, 26×6pt capsules, gap 6. Active `accent`, inactive `text` at 14%.
2. Mascot stage, flexible height, centered: a 280pt square containing a full-circle `accent-200` halo inset 14pt, with the mascot at 240pt on top, expression `happy`, loop `bob`, `wave` on.
3. Headline: "안녕! I'm Ssiat." — Caprasimo 40/1.06, `text`.
4. Body, max width 290: "Point your camera at anything around you. I'll tell you its Korean name, keep it in your album, and grow a little every time you learn one." Figtree 400 15/1.55, `text` at 60%.
5. Primary button, full width, capsule, 19pt vertical padding, `accent` fill, `neutral-100` label, Figtree 700 16: "Nice to meet you".
6. Primary button label: "Show me how" → Onboarding 2. (No secondary text button here — sign-in already happened.)

### 1b. Onboarding 2 — hold, don't tap (`2a`)
**Purpose:** teach the one gesture the whole app depends on, then ask for camera access. The prompt lands better after the reason.
1. Progress dots, second active.
2. Stage, 280pt square: a dashed 3pt `accent`-at-50% circle inset 22 (the reticle idea), a solid `accent-200` circle inset 52, the mascot at 200pt (`curious` / `lean`), and a `text` speech bubble bottom-right (radius 999 with a 4pt notch on the bottom-right corner) containing "의자" in Jua 17.
3. Headline "Hold, don't tap." Caprasimo 36/1.08.
4. Body, max width 295: "Keep the shutter pressed for a second while you aim. Ssiat reads the object, says its name out loud, and drops it into your album. One object is enough to start."
5. Reassurance card: `neutral-100`, radius 24, a 36pt `accent-2-300` circle (icon slot — use a shield/lock glyph) + "Recognition runs on your phone. Nothing you point at is uploaded."
6. Primary capsule "Allow camera access" → triggers the system permission sheet, then Onboarding 3.

### 1c. Onboarding 3 — daily goal (`2a`)
**Purpose:** let the user choose the number the streak is measured against, and opt into one reminder.
1. Progress dots, third active.
2. Headline "How many a day?" Caprasimo 36/1.08; body "Hitting your goal keeps the streak alive. You can change it any time in your profile."
3. Three selectable rows, radius 24, padding 17/18, gap 10:
   - unselected: `neutral-100` fill, `text` label, 22pt hollow circle (2.75pt stroke in currentColor);
   - selected: `accent-200` fill, `accent-700` label, 2.75pt inset `accent` ring, filled circle.
   - Copy: "3 objects a day / A minute. Good for busy weeks." · "5 objects a day / The default. About two minutes." (default selection) · "8 objects a day / Serious. Expect to hunt for them."
4. Reminder card: `neutral-100`, radius 24, 64pt mascot (`sleepy` / `breathe`), "Evening nudge" + "One reminder at 8pm if you haven't scanned", and a switch (52×30 capsule track, `accent-2` on / `text` 14% off, 24pt `bg` knob, 0.2s). Default on.
5. Primary capsule "Start learning" → Home. Request notification permission only if the nudge is on.

### 2. Learn (`2a`, Learn tab)
Scrolling progression path on `bg`; bottom tab bar pinned.
1. **Status strip**: streak, hearts, XP and today's scan goal in one compact row. Hearts refill after recent mistakes cool down.
2. **Today's review**: `accent-2` card, radius 28. A 72pt progress ring carries the due count; copy explains that fading scanned words take about two minutes; the light capsule starts a three-question review.
3. **Room section header**: sticky `accent` card, radius 26, with `SECTION n · KITCHEN`, the room-set title and a dark translucent progress pill.
4. **Learning path**: a winding vertical rail. Completed nodes are sage with checkmarks, the single live node is 84pt `accent` with an inset light ring, and future nodes are muted. Each icon names the drill it launches. A room boss closes the path.
5. Empty state: Ssiat introduces the path and explains that the first scanned object creates the first lesson.

### 2b. Practice (`2a`, Practice tab)
Scrolling column on `bg`; bottom tab bar pinned until a game starts.
1. Title "Practice" (Lilita One 30) and subtitle "Flashcards and games built from the n words in your album."
2. **Flashcard**: `neutral-100`, radius 30, minimum height 268, soft card shadow. Front shows `FLASHCARD · n DUE`, Hangul at Jua 76 and scan context. Tap flips to `MEANING`, an English gloss, and the example sentence. Two 7pt dots communicate the face.
3. Two capsule actions: "Still learning" on a quiet ink tint and "Got it" on sage. Either advances to the next album word.
4. **Other drills**: exactly three rows in the current design — Listen and pick, Build the block, and the room boss. Open rows use `neutral-100`; locked rows are transparent with a 2pt inset border and show how many words remain.
5. Empty state: Ssiat and a primary "Scan an object" action.

### 3. Camera scanning (`2a` Scan, `3b` third frame)
Full-bleed dark screen. **Point-and-hold** is the capture gesture.
- Camera preview fills the screen. A radial vignette darkens outside a ~118pt radius circle at 50%/38–40% of the frame, focusing the center.
- Reticle: 250pt circle, 3pt border, `bg` at 20%.
- Top row: a "POINT AT ANYTHING" kicker (Figtree 600 11, tracking .1em, `bg` at 50%) and a romanization toggle pill — on: `accent` fill, `neutral-100` label "ROMANIZATION ON"; off: `bg` at 16%, label "ROMANIZATION OFF". This is the same setting as in Profile.
- Idle center label: Figtree 600 12/1.5 tracking .1em, `bg` at 55%: "HOLD THE SHUTTER ON ANY OBJECT" → while holding: "READING…".
- On hold: an `accent` ring (3pt) scales from 0.55 → 1.0 over ~0.85s ease-out and fades in; the shutter's inner circle shrinks 58 → 44pt over 0.25s. Completing the hold = capture; releasing early cancels both.
- On capture, the center shows the word: Hangul Jua 54 in `bg`, romanization Figtree 600 13 in `accent-200` (hidden when romanization is off), gloss Figtree 400 15 in `bg` 60%. Then the result sheet rises.
- Mascot moment (`3b`): 112pt mascot `excited`/`jump` bottom-left with a speech bubble (radius 22 with a 6pt notch on the bottom-left corner, `bg` fill): "Found one! Save it before it gets away."
- Bottom bar: "TODAY / n of 5 objects" glass card (`bg` 12%, blur, radius 22) and the 80pt shutter (`bg` at 22% ring, 58pt `bg` core).

### 4. Scan result card (`2a`, sheet over Camera)
Bottom sheet, `bg` fill, 34pt top radius, 24pt gutter, drag handle 46×5.
- Tag pill "NEW OBJECT FOUND" — `accent-2-300` fill, `accent-2-700` label, Figtree 700 11.
- Row: 80pt photo thumbnail (radius 24) · word block (Hangul Jua 42, romanization Figtree 600 12 in `accent-700`, gloss Figtree 400 15 in `text` 58%) · 50pt circular audio button in `accent-2` with a `bg` play triangle.
- Example sentence card: `neutral-100`, radius 24, Jua 19/1.5 + translation Figtree 400 12.5 in `text` 55%.
- Actions row: primary capsule "Save to album  +5 XP" (`accent`) — becomes "Already saved" if the word is in the album — and a secondary capsule "Details" (`text` at 7%) → Word detail.
- Saving: +5 XP, daily count +1, sheet dismisses, toast appears.
- **Toast**: `accent-2` capsule-ish card (radius 22), 28pt check circle, Figtree 700 13 in `bg`: "의자 saved · +5 XP". Auto-dismisses after 2.6s, sits 122pt above the bottom.

### 5. Album / object dictionary (`2a` Album; alternative layout in `2d`)
Scrolling list on `bg`.
- Title "Your album" Caprasimo 32/1.05; subtitle "n objects named · 4 stickers earned".
- Filter chips, horizontal scroll: active = `text` fill / `bg` label; "Kitchen" = `accent-200`/`accent-700`; "Desk" = `accent-2-300`/`accent-2-700`; rest = `text` 7%.
- Rows: `neutral-100`, radius 24, padding 12/16, gap 10. 58pt photo thumbnail (radius 18, saturation 0.75 — the system's "washed" imagery treatment), Hangul Jua 22 + inline romanization Figtree 600 12 in `accent-700`, gloss Figtree 500 13. Trailing: room tag pill + three mastery dots (14×5 capsules, filled `accent-2`, empty `text` 14%).
- Empty slot row: dashed border, 52pt "?" circle, "Scan one more object today to keep the streak."
- **Alternative (`2d`) — sticker sheet:** grouped by room, each group a header with "5 / 5 · BADGE" progress and a wrapping grid of 68pt circular stickers showing the Hangul; unearned ones are `text` at 8% with a "?". Earned-badge callout card in `accent-200`. Worth building if the collection metaphor tests well with 18–25s; the list is the safer default.

### 6. Word detail (`2a`)
- Hero: 310pt photo placeholder, washed (saturation 0.8). Circular back button top-left; "SCANNED BY YOU" pill top-right (`bg` at 85%, `accent-700` label). Both at 74pt from the top.
- Overlapping card, pulled up 34pt, `neutral-100`, radius 30, padding 24: Hangul Jua 46, romanization Figtree 600 14 in `accent-700`, gloss Figtree 400 16; 52pt circular audio button in `accent-2`. Below: tag row — "NOUN" (`accent-200`), room (`accent-2-300`), "TOPIK 1" (`text` 7%).
- "In a sentence" section: Caprasimo 20 header + `neutral-100` card with Jua 19/1.5 and translation.
- "Letter by letter": three equal `neutral-100` cards, radius 20, each with a jamo in Jua 26 `accent` and its sound in Figtree 600 10. (Data per word; e.g. 컵 → ㅋ k / ㅓ eo / ㅂ p.)
- Primary capsule button: "Practice this word".

### 7. Practice quiz (`2a`; alternative format in `2c`)
Multiple choice, 3 questions per session, drawn only from scanned words.
- Header: 34pt circular close button, progress bar (12pt tall capsule, `text` 10% track, `accent-2` fill, 0.3s width animation), counter "1/3" Figtree 700 13 in `accent-2`.
- Prompt: Caprasimo 26/1.2 — e.g. "Which one did you scan?", "Name this one.", "From your kitchen set."
- Image: 184pt photo placeholder, radius 28, washed.
- Four choice rows pushed to the bottom: capsule, `neutral-100`, padding 16/20, Hangul Jua 22 + romanization Figtree 600 12 at 60% opacity. Tap locks the answer.
- After answering: correct choice turns `accent-2` with `bg` text; a wrong pick turns `accent`; untouched rows fade to 50% white / 40% text. Only the first tap counts.
- Feedback panel slides up from the bottom, radius 30 top corners: correct → `accent-2-300` ground, `accent-2-800` text, title "맞아요!", sub "+10 XP · you scanned this one yourself". Wrong → `accent-200` ground, `accent-700` text, title "아니에요 — 의자", sub "Back in tomorrow's review pile". Continue button: `text` capsule, `bg` label.
- Scoring: 10 XP per correct answer, applied at the end of the session.
- **Alternative (`2c`) — build the syllable block:** the prompt shows the scanned photo and the learner taps jamo/syllable tiles in order into slots (filled slot = `neutral-100` with 2.75pt `accent` border; empty = dashed `text` 22%); a disabled "Check" button activates when the slots are full. Better for the "knows the alphabet" cohort — worth an A/B.

### 8. Results / XP reward (`2a`, `3b` fourth frame)
Full-bleed `accent` screen, centered column, 32pt gutter.
- 250pt stage: `bg`-at-20% circle inset 16pt, 220pt mascot `proud`/`jump`, and a sage "+30 XP" pill at the bottom-right.
- "잘했어요!" Jua 36 in `neutral-100`; then Caprasimo 26 title — "Clean sweep" on a perfect round, otherwise "Session done".
- Body: "Three of three right, and Ssiat grew a new leaf. Tomorrow's pile is smaller." (dynamic: "n of 3 right, and your streak is safe…").
- Sticker chip: `text`-at-22% capsule, 26pt `bg` circle with 한 in Jua, label "New sticker: Kitchen 5/5".
- Primary capsule "See your album" (`neutral-100` fill, `text` label) + text button "Scan one more".

### 9. Profile & stats (`2a` Me tab)
- Header: 76pt avatar (photo placeholder), "Mira" Caprasimo 26, "Level 4 · learning since June".
- 2×2 stat grid, radius 24, gap 12: "12 / day streak · best 19" (`neutral-100`), "n / objects named" (`neutral-100`), "340 / XP · 180 to level 5" (`accent-2`, `bg` text), "86% / quiz accuracy" (`neutral-100`). Numbers Caprasimo 30.
- Stickers: wrapping row of 62pt circles cycling `accent` / `accent-2` / `text` / `accent-200` grounds with a Hangul glyph, plus a dashed "3 left" slot.
- Settings: "Show romanization" row — `neutral-100` card, radius 24, title Figtree 700 14, sub "Turn it off once Hangul feels comfortable", and a switch (track 52×30 capsule, `accent-2` when on, `text` 14% when off; 24pt `bg` knob, 0.2s ease). Shares state with the camera pill.

### Tab bar (Learn, Album, Scan, Practice, Me)
`neutral-100` ground, 1pt top hairline `text` 7%, 14/26/8 padding. Four 20pt outline glyphs at stroke 2.75 (square, circle, rotated square, filled circle) with Figtree 700 10 labels; active `accent`, inactive `text` 35%. The center **Scan** item is a 64pt `accent` circle raised 30pt above the bar with a 26pt ring inside and a warm shadow.

Bar is present on **Learn, Album, the Practice menu, Profile and Camera**; hidden during a quiz/game, on Results and Word detail, and on Sign in / Register / Onboarding.

On Camera the bar switches to its dark variant: `text` at 82% with a 16pt backdrop blur, 1pt top hairline in `bg` at 12%, inactive labels `bg` at 45%, Scan lit in `accent`. It overlays the feed rather than taking layout space.

### Navigation rules (no redundant doors)
These are requirements, not styling notes:
1. **Learn owns progression; Practice owns repetition.** Today's review and room nodes live on Learn. Flashcards and the three game rows live on Practice.
2. **One entry point per action.** The raised Scan item remains the only persistent camera entry point.
3. **No back button where a tab bar exists.** Camera relies on the bar; only the modal-ish flows (Practice, Results, Word detail, Register) get an explicit close or back control.
4. **A duplicated control is allowed only when it is a live control, not navigation.** The romanization toggle appears on Camera and in Profile because a learner needs it mid-scan; both write the same setting.
5. **Focused flows hide tabs.** Starting a review, path node or practice game enters the quiz flow with its own close control.

---

## Mascot — 씨앗 / Ssiat

A seed with a sprout: the thing that grows every time you name an object. Reference implementation: `Mascot.dc.html`. Geometry on a 200×200 design canvas, scaled by `px / 200`:

- **Sprout:** 7×26 capsule stem in `accent-2` at center-top; a 34×20 leaf (radius 999/999/999/4) rotated −14°, and a smaller 26×15 leaf in `accent-2-400` rotated +16° on the left.
- **Body:** inset 22 left/right, top 42, bottom 20; corner radii `48% 48% 44% 44% / 56% 56% 44% 44%`; vertical gradient `accent-500` → `accent-600`; inner shadow `inset 0 -10px 18px` in `accent-700` at 35%.
- **Belly:** 80×52 capsule in `accent-200` at 38% opacity, bottom-centered.
- **Cheeks:** two 20×11 capsules in `accent-700` at 40%.
- **Eyes:** 26pt `neutral-100` circles with 13pt `text` pupils and a 5pt highlight. Blink loop: `scaleY` 1 → 0.08 → 1 in the last 8% of a 4.4s cycle.
- **Arms:** 46×17 capsules in `accent-600`, ±14° when down, ±58° when up.
- **Feet:** two 28×14 capsules in `accent-700`.

**Six expressions**
| Name | Eyes | Mouth | Extras | Used for |
| --- | --- | --- | --- | --- |
| happy | round, blinking | 40×20 smile arc (5pt bottom stroke) | — | home, album, toasts, idle |
| curious | round + one raised brow (26×5, −16°) | 16pt filled circle | — | camera searching |
| excited | ^ arcs (28×15, 5pt top stroke) | 42×34 open mouth + `accent-300` tongue | two sparkles, sage and accent, pulsing 1.6s offset | new word found, correct answer |
| proud | shut (24×5 bars) | 46×24 wide smile | arms up | session complete, badge |
| sleepy | shut | 18pt open ring (4pt) | two "z" glyphs drifting up-right, 2.6s, staggered 0.9s | streak lapsing, empty album |
| oops | round | 30×6 flat bar | — | wrong answer, nothing recognised |

**Five loops** (all `easeInOut`, infinite unless noted) — `bob` 3.2s translateY 0→−9 with −1.5° tilt · `breathe` 2.6s scale 1→1.035 · `jump` 1.5s squash-and-stretch to −26pt · `lean` 3.4s rotate −5°→6° with a small x-shift · `pop` 0.7s spring entrance (once). A `wave` flag rotates the right arm 18°→−42° at 1.1s on top of any loop — use it once, on first launch.

In SwiftUI: build as one `Mascot(expression:loop:size:wave:)` view over `ZStack` + `Circle`/`Capsule`/`RoundedRectangle`, with the loop driven by `withAnimation(.easeInOut(duration:).repeatForever(autoreverses:true))` on a `@State` phase. Keep the animation on an inner container and the size scale on an outer one — a transform and a keyframe animation cannot both own `transform` on the same node (this bit us in the web prototype).

Readability floor: the pupils stop reading below 40pt. Use the plain seed silhouette for anything smaller.

## Logo (`2e`)
Direction: wordmark with a Hangul letter swapped in.
- **A (recommended):** "S" + ㅇㅇ in Jua (`accent`) + "Hangul" in Caprasimo. ㅇ is a real jamo that reads as an eye; the pair reads as "See" instantly and teaches a letter.
- **B:** "See" + ㅎ + "angul", sage ㅎ — the actual first letter of 한글, carrying the same "h" sound. Quieter, more linguistically correct.
- **C:** stacked lockup + app icon — a 92pt `accent` squircle with ㅇㅇ in Jua over 한글 in Caprasimo, alongside the horizontal wordmark and the tagline "POINT · NAME · KEEP". Icon holds down to 30pt; alternate grounds in `accent-2` and `text`.

Deliverables still needed: vector versions of the chosen mark, App Store icon at 1024², and a dark-ground variant.

---

## State
Per-session and persisted state used by the prototype (SwiftData or equivalent):

- `screen` / navigation: sign in ⇄ register → onboarding 1 → 2 → 3 → home → camera → (result sheet) → album → detail → practice → results → profile.
- `isAuthenticated`, `hasCompletedOnboarding` — decide the launch screen; returning users land on Learn.
- `dailyGoal: Int` (3 / 5 / 8, default 5) — set in Onboarding 3, editable in Profile; drives the goal ring denominator and streak safety.
- `eveningNudgeEnabled: Bool` (default true) — one local notification at 20:00 when `todayCount < dailyGoal`.
- `savedWords: [Word]` — album membership drives quiz content, album count, and "Already saved".
- `word: {hangul, romanization, gloss, room, topikLevel, jamo: [(glyph, sound)], sentence: (ko, en), masteryLevel 0–3, photoRef, scannedAt}`.
- `todayCount: Int` (0–`dailyGoal`) → the daily goal ring and streak safety; `streakDays`, `bestStreak`.
- `xp: Int` → level = derived; +5 per saved word, +10 per correct answer (applied at session end).
- `romanizationEnabled: Bool` — global, toggled from the camera pill and Profile; hides every romanization line.
- Camera: `isHolding`, `hasCaptured`, `candidateWord`; releasing before completion cancels.
- Quiz: `questionIndex`, `pickedAnswer` (locks the row set), `correctCount`; wrong answers go back into tomorrow's review pile.
- Toast (camera): the same toast sits 220pt from the bottom here, clearing both the shutter row and the tab bar.
- Toast: message + 2.6s auto-dismiss timer.

## Implementation notes (SwiftUI)
- **Recognition:** `VNCoreMLRequest` with an on-device classifier (MobileNetV3 / YOLO-class model). Do **not** surface raw model labels — map them through a curated table of ~240 objects to guarantee TOPIK-appropriate words, and show the "nothing recognised" `oops` state when confidence is below threshold.
- **Camera:** `AVCaptureSession` + `AVCaptureVideoPreviewLayer`. The hold gesture is a `DragGesture(minimumDistance: 0)` driving the ring progress; cancel on `onEnded` before completion.
- **Audio:** `AVSpeechSynthesizer` with `ko-KR` as a stopgap; budget for recorded native audio per word.
- **Offline:** everything above works on-device. The prototype's "Works offline" copy is a promise — keep it true.
- **Fonts:** bundle Caprasimo, Figtree and Jua; register in `Info.plist`. Set Jua as the fallback for Hangul so mixed strings ("안녕, Mira") render correctly in one Text view.
- **Colors:** put every token in an Asset Catalog color set with the names above, plus dark-ground variants for the camera and reward screens.
- **Motion:** durations in this doc are the intended values; respect Reduce Motion by dropping the loops to static poses.

## Assets needed
- Object photography for album tiles, quiz prompts and word-detail heroes (washed treatment: ~0.8 saturation, rounded corners).
- User avatar image.
- Optional: illustrated mascot frames (six expressions) if you replace the geometric build.
- Logo vectors + App Store icon.

## Files in this bundle
- `SeeHangul.dc.html` — the design canvas. Build from turn 3 (`3a` mascot sheet, `3b` mascot in context) and turn 2 (`2a` interactive prototype of all thirteen screens; `2b` alternative dark visual style; `2c` alternative quiz format; `2d` alternative album layout; `2e` logo). Turn 1 is a superseded exploration in a different palette.
- `Mascot.dc.html` — mascot component: six expressions, five loops, size scaling, wave flag.
- `styles.css` — the Organic design system token sheet; authoritative color, type, spacing, radius and shadow values.
- Turn `4a` — the auth/onboarding rationale and the redundancy pass, in card form.
- `ios-frame.jsx` — the device bezel used to present the screens. Presentation only; nothing to implement.

To view the design: open `SeeHangul.dc.html` in a browser. `2a` is interactive — sign in, walk the onboarding, hold the shutter to capture, save the word, run the quiz; the pills beneath the phone jump to any of the thirteen screens.
