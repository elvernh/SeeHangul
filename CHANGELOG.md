# Changelog

Notable changes to SeeHangul. Newest first.

## 2026-08-21 — Gemini names what Vision cannot

Point the camera at something outside `WordCatalog` and the answer used to be "nothing I know yet". Now Vision runs first as it always did, and only a miss goes to Gemini, which comes back with a Korean word, its romanization, gloss, room and an example sentence. Common objects still resolve on device, instantly and free.

- `Services/GeminiLabeler.swift` — one `generateContent` call with the downscaled capture, Vision's own top guesses as context, and a `responseSchema` pinning the answer's shape. Its `init?` returns nil without a key, which is how the feature switches off; every failure returns nil rather than throwing, so a dead network and an unnameable object look the same to the flow.
- `Model/LabelDraft.swift` is the gate. It rejects an answer that is not in Hangul, has no romanization, gloss or example sentence, or rambles past twelve syllables; clamps `topikLevel` into 1–6; falls back to `Home` for an unknown room; and returns the curated `WordCatalog` entry when the model names a word we already teach. Pure, so it is tested without a network.
- `Services/ObjectLabeling.swift` — the protocol `ScanFlowModel` depends on, plus the JPEG downscale. Swapping the bundled key for a server later is one new conformance.
- `ObjectRecognizer.Outcome.unrecognised` now carries `hints` — Vision's top labels, passed to the model as context it may ignore.
- `ScanFlowModel` gained a `consulting` phase between `reading` and `captured`, hinting "LOOKING IT UP…". The ring stays filled; the mascot does not appear until there is an answer.
- `Services/Secrets.swift` — one reader for `AuthSecrets.plist`, now shared by `AuthConfig` and the new `LabelingConfig`.
- Setup is one key in a gitignored plist, written up in [docs/OBJECT_LABELING.md](docs/OBJECT_LABELING.md) along with why a bundled key does not ship.

21 new tests in `LabelDraftTests`, `GeminiLabelerTests` and `HangulTests`. Whole suite: 98 tests, all passing.

## 2026-08-20 — Home and the tab bar

`Screens/HomeView.swift` replaces the placeholder: the day kicker and greeting, the daily goal card with the 96pt progress ring, the streak and XP cards, the due-for-review rail and the Ssiat nap card. Built to the `2a` Home frame with turn 4's redundancy pass applied — no scan card, and the practice link is a plain count.

- `Components/TabBar.swift` — Home, Album, Scan, Practice, Me. The handoff draws the four side items as bare geometry; these are SF Symbols at the same 20pt with the same Figtree 700 labels and active/inactive colours. Scan is the raised 64pt `accent` circle, lifted with negative padding rather than an offset so its tap area follows its drawing.
- `Screens/MainTabView.swift` is the signed-in shell. Scan is not a tab: it raises the camera over whatever is showing.
- `Components/DailyGoalRing.swift` — the ring, punched out in the card colour.
- `Screens/ComingSoonView.swift` stands behind Album, Practice and Me until those screens exist. Practice carries the demo-session action that used to sit on the home placeholder.
- `HomePlaceholderView` is gone; the UI tests now reach the camera through the tab bar and read Home through the goal ring.

Whole suite: 50 tests, all passing.

## 2026-08-20 — Apple and Google sign-in

Both providers on the sign-in screen now work. No backend and no third-party SDK: a provider vouches for the learner, `AccountModel` records who they are on this device.

- **Apple** — `ASAuthorizationController` run from `Services/AppleAuthService.swift`, mapped to a `SocialCredential`. `AccountModel.verifyProviderCredential()` signs the learner out on the next launch if they revoked the app in Settings.
- **Google** — `ASWebAuthenticationSession` with PKCE, the flow Google documents for native apps. No Swift package, and the session owns the callback scheme, so nothing goes in the Info.plist. `Model/GoogleOAuth.swift` holds the URLs, the form body and the id_token claims; `Services/GoogleAuthService.swift` does the talking.
- `Model/SocialCredential.swift` and `AuthError` — one shape for both providers, one place for the alert copy. A cancelled sheet shows nothing.
- `AccountModel` gained `provider` and `providerUserID`. The same provider account coming back skips onboarding; a different one walks it. Signing out ends the session but keeps who the device remembers.
- Both provider buttons are `Components/ProviderCapsuleButton.swift`: one shape, one 20pt mark, one 12pt gap, so Apple and Google sit level. The Apple logo is `apple.logo`; the Google "G" is Google's own vector artwork, kept in `Assets.xcassets/Icons/GoogleG.imageset` and drawn by `Components/GoogleGlyph.swift`. Both artwork notes are in [docs/AUTH_SETUP.md](docs/AUTH_SETUP.md).
- Setup is two steps and neither can live in the repo — the Sign in with Apple capability, and an `AuthSecrets.plist` with a Google OAuth client id. Both are written up in [docs/AUTH_SETUP.md](docs/AUTH_SETUP.md).

Covered by `GoogleOAuthTests` and `PKCETests` (13 unit tests) plus four new `AccountModelTests`. Whole suite: 50 tests, all passing.

## 2026-08-20 — auth and the three onboarding screens

The handoff bundle in `Design/handoff/` was replaced with turn 4's, which adds four screens and a navigation pass. `styles.css` is byte-identical, so no token moved.

- `Screens/SignInView.swift`, `Screens/RegisterView.swift` — the entry point and account creation. Auth sits *before* onboarding: the camera primer only makes sense once we know who is scanning.
- `Screens/OnboardingView.swift` is now the flow container for three pages — `OnboardingIntroView` (meet Ssiat), `OnboardingGestureView` (hold, don't tap; asks for the camera), `OnboardingGoalView` (3 / 5 / 8 a day plus the evening nudge). The progress bar moved to `Components/OnboardingProgress.swift`.
- `State/AccountModel.swift` — `isSignedIn` and `hasCompletedOnboarding` decide the launch screen. Signing in means a returning learner and lands on Home; registering walks the three screens.
- `AppState` gained `dailyGoal` (3 / 5 / 8, default 5) and `eveningNudgeEnabled`. `todayCount` now caps at the chosen goal instead of 5, and Home reads the goal rather than hard-coding it.
- `Camera/CameraPermission.swift` and `Services/EveningNudge.swift` — the camera prompt from onboarding 2, and the 20:00 local reminder, which only asks for notification permission when the nudge is left on.
- New components: `AuthField`, `PasswordStrengthMeter`, `SecondaryCapsuleButtonStyle`. Validation lives in `Model/Credentials.swift` — email shape, a non-empty name, and a password of eight characters or more driving the meter.
- The register password field uses `.password` rather than `.newPassword`: the strong-password suggestion replaces what is typed.

Covered by `CredentialsTests` and `AccountModelTests` (11 unit tests) plus `AuthFlowUITests` and `OnboardingFlowUITests` (3 UI tests). Whole suite: 33 tests, all passing.

## 2026-08-20 — reward screen (screen 8)

`Screens/RewardView.swift` — full-bleed accent ground, 250pt mascot stage with the `bg`-at-20% circle and the sage XP pill, "잘했어요!" in Jua 36, a Caprasimo title that reads "Clean sweep" on a perfect round, the sticker chip, and the inverted capsule over a text button. Built from the handoff spec for `2a` / `3b`.

- `Model/SessionResult.swift` — correct, total, optional sticker; derives `xpEarned` (10 XP per correct answer), `title` and `summary`.
- `AppState.finish(_:)` applies session XP in one go, per the prototype's scoring.
- `PrimaryCapsuleButtonStyle` gained `fill` / `pressedFill`, reached through `.primaryCapsule` and `.onAccent`. No call-site changes.
- Practice (screen 7) does not exist yet, so the home placeholder raises the screen with `SessionResult.demo`. Swap that for the real result when the quiz lands.

Covered by `SessionResultTests` (6 unit tests) and `RewardFlowUITests` (2 UI tests, one of which keeps a screenshot).

## 2026-08-20 — second cleanup pass: one kind of thing per folder

Folders were named for a kind of file but held others.

| Was | Now | Why |
| --- | --- | --- |
| `Screens/ScanFlowModel.swift` | `State/ScanFlowModel.swift` | `@Observable` state, not a screen |
| `Components/SpeechPlayer.swift` | `Services/SpeechPlayer.swift` | a class with no SwiftUI, not a component |
| `StripePattern` in `Camera/CameraPreview.swift` | `Components/StripePattern.swift` | the design system's striped fill, used beyond the camera |
| `SpeechBubble` in `Screens/CameraScanView.swift` | `Components/SpeechBubble.swift` | generic reusable view |
| `ScanStore` in `State/AppState.swift` | `State/ScanStore.swift` | persistence, separate from the observable state |

`ToastMessage` stays with `ToastView` — it is that view's own payload, not domain data.

## 2026-08-20 — project documentation

Added the docs the repo had been running without: `README.md` (setup, layout, gotchas), `CLAUDE.md` (rules for AI agents), `CONTRIBUTING.md`, and `docs/` covering architecture, the design system, testing and the roadmap.

## 2026-08-20 — directory cleanup

Structure was unclear and carried template leftovers. Nothing about app behaviour changed; the build and the full suite pass.

**Removed**

- `SeeHangulTests/SeeHangulTests.swift`, `SeeHangulUITests/SeeHangulUITests.swift`, `SeeHangulUITests/SeeHangulUITestsLaunchTests.swift` — Xcode template stubs with no real assertions.
- `SeeHangul.xcodeproj/**/xcuserdata/` — per-user Xcode window state. Xcode regenerates it.

**Added**

- `.gitignore` — macOS, Xcode user state, build output, SPM, Claude worktrees. The repo had none.
- `SeeHangulTests/HangulTests.swift` — syllable decomposition, jamo sounds, non-Hangul input.
- `SeeHangulTests/WordCatalogTests.swift` — label mapping, unique IDs, teaching content present.

**Moved**

| Was | Now | Why |
| --- | --- | --- |
| `ContentView.swift` | `RootView.swift` | the template name said nothing; the type is a router |
| `HomePlaceholderView` (inside `ContentView.swift`) | `Screens/HomePlaceholderView.swift` | it is a screen |
| `LaunchFlags` (inside `ContentView.swift`) | `Support/LaunchFlags.swift` | test support, not view code |
| `PrimaryCapsuleButtonStyle` (inside `Screens/OnboardingView.swift`) | `Components/PrimaryCapsuleButtonStyle.swift` | used by three screens |
| `Resources/` | `Design/` | two directories named "Resources" meant two different things |
| `Resources/design_handoff_seehangul_ios/` | `Design/handoff/` | shorter, and it is the only handoff |
| `Resources/workflow.md` | `docs/workflow.md` | workflow rules were buried in a design bundle |

`SeeHangul/Resources/Fonts/` keeps its name — those are bundled app resources.

**Verified** — `BUILD SUCCEEDED`, 11 tests pass (9 unit, 2 UI) on iPhone 17 Pro / iOS 26.5.

## 2026-08-20 — camera scanner

Point-and-hold scanning: `CameraSession` capture, `ObjectRecognizer` Vision classification, `WordCatalog` label mapping, `ScanResultSheet` with save-to-album, toast confirmation, and UI tests over the flow.

## 2026-08-20 — onboarding and design system

`Theme.swift` tokens, the three bundled font families, the Ssiat mascot (six expressions, five animation loops), and `OnboardingView`.
