# SeeHangul

iOS app that teaches Korean vocabulary by pointing the camera at everyday objects. The object is named in Hangul, saved to a personal album, and practice quizzes only use words the learner scanned themselves.

SwiftUI, on-device Vision classification, no backend.

## Requirements

- Xcode 26 or newer
- **iOS 26.5 deployment target** — the simulator you run must be 26.5 or newer, or the app will not install. Check with `xcrun simctl list runtimes`.
- A physical device for real camera capture. The simulator has no camera: `CameraPreview` falls back to a placeholder and the scan flow returns demo words.

## Run

Open `SeeHangul.xcodeproj` and run the `SeeHangul` scheme, or:

```sh
xcodebuild -project SeeHangul.xcodeproj -scheme SeeHangul \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' build
```

If that fails with `tool 'xcodebuild' requires Xcode`, the active developer directory points at the Command Line Tools. Either fix it once with `sudo xcode-select -s /Applications/Xcode.app/Contents/Developer`, or prefix the command with `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer`.

Bundle ID: `com.elvernh.SeeHangul`

Sign in with Apple and Google sign-in both need one setup step each before they
work — see [docs/AUTH_SETUP.md](docs/AUTH_SETUP.md).

Scanning works out of the box for the objects `WordCatalog` teaches. To have
Gemini name the rest, add a key — see
[docs/OBJECT_LABELING.md](docs/OBJECT_LABELING.md).

## Layout

```
SeeHangul/                 the app target
  RootView.swift           picks auth, onboarding or home; hosts the modal flows
  SeeHangulApp.swift       entry point, font registration
  Camera/                  CameraSession, CameraPreview, ObjectRecognizer,
                           CameraPermission
  Components/              reusable views only — Mascot, MascotShapes, ToastView,
                           SpeechBubble, StripePattern, PrimaryCapsuleButtonStyle,
                           SecondaryCapsuleButtonStyle, AuthField,
                           OnboardingProgress, PasswordStrengthMeter,
                           ProviderCapsuleButton, GoogleGlyph, TabBar,
                           DailyGoalRing
  DesignSystem/            Theme.swift — colors, fonts, shadows
  Model/                   pure data and logic — Word, WordCatalog, Hangul,
                           SessionResult, Credentials, SocialCredential, PKCE,
                           GoogleOAuth
  Screens/                 views only — SignIn, Register, Onboarding (container,
                           Intro, Gesture, Goal), MainTab, Home, ComingSoon,
                           CameraScan, ScanResultSheet, Reward
  Services/                SpeechPlayer, EveningNudge, AppleAuthService,
                           GoogleAuthService, AuthConfig
  State/                   observable state — AppState, AccountModel,
                           SignInModel, ScanFlowModel; ScanStore holds the
                           on-disk persistence
  Support/                 LaunchFlags — UI-test entry points
  Resources/Fonts/         Caprasimo, Figtree, Jua (registered at runtime)

SeeHangulTests/            HangulTests, WordCatalogTests, SessionResultTests,
                           CredentialsTests, AccountModelTests, GoogleOAuthTests,
                           PKCETests
SeeHangulUITests/          ScanFlowUITests, RewardFlowUITests, AuthFlowUITests,
                           OnboardingFlowUITests
Design/handoff/            design reference bundle (never shipped, never ported)
docs/                      workflow, architecture, design system, testing,
                           roadmap, auth setup
```

Each folder holds one kind of thing. A view that more than one screen uses lives in `Components/`, never inside the screen that needed it first; anything observable lives in `State/`; anything with no UI dependency lives in `Model/` or `Services/`.

Anything inside `SeeHangul/`, `SeeHangulTests/` and `SeeHangulUITests/` is picked up by Xcode automatically — those are file-system-synchronized groups, so adding, moving or deleting a Swift file needs no project-file edit.

## Docs

- [CONTRIBUTING.md](CONTRIBUTING.md) — branch, commit and PR rules (full version: [docs/workflow.md](docs/workflow.md))
- [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) — how the scan flow fits together
- [docs/OBJECT_LABELING.md](docs/OBJECT_LABELING.md) — the Gemini fallback for objects the catalog does not know
- [docs/DESIGN_SYSTEM.md](docs/DESIGN_SYSTEM.md) — tokens and the Theme API
- [docs/TESTING.md](docs/TESTING.md) — running tests, UI-test launch flags
- [docs/ROADMAP.md](docs/ROADMAP.md) — which of the nine screens exist
- [CHANGELOG.md](CHANGELOG.md) — notable changes

## Gotchas

- **Fonts are registered at runtime** by `FontRegistry.registerBundledFonts()` in `SeeHangulApp.init()`, not through `UIAppFonts`. It registers every `.ttf` in the bundle, so a new font only needs adding to the target — but it will not exist if the file is on disk without target membership.
- **Colorset names carry no underscores.** `accent2300`, not `accent2_300` — Xcode only generates a `Color` symbol for the former. `Theme.swift` re-exports readable aliases such as `Color.sage300`.
- The camera usage string lives in build settings (`INFOPLIST_KEY_NSCameraUsageDescription`), not in an `Info.plist` file.
