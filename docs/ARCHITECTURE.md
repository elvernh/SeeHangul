# Architecture

No backend, no database. Everything runs on device: Vision classifies the frame, a hand-curated catalog maps the label to a Korean word, `UserDefaults` plus a photo file store keeps the album.

## Scan flow

```
CameraScanView
   │  press and hold
   ▼
ScanFlowModel ──► CameraSession.capture()  ──► UIImage
   │                                            │
   │                                            ▼
   │                              ObjectRecognizer.recognise()
   │                                  VNClassifyImageRequest
   │                                            │
   │                                     label (e.g. "mug")
   │                                            ▼
   │                              WordCatalog.word(forLabel:)
   │                                            │
   ▼                                            ▼
 .captured ──► ScanResultSheet ──► AppState.save(word, photo:)
```

`ScanFlowModel.Phase`: `idle → holding → reading → captured` on success, `→ missed` when nothing in the catalog matches. Releasing the hold early cancels back to `idle`. The phase drives every animation in `CameraScanView` — ring, shutter, hint copy (`holdHint`) — so animation changes belong in the model, not scattered in the view.

## Pieces

**`CameraSession`** wraps `AVCaptureSession`. Owns permission request and async still capture. On the simulator there is no camera; `CameraPreview` shows a placeholder and the flow falls back to `demoOutcome`.

**`ObjectRecognizer`** runs `VNClassifyImageRequest` on the captured frame, filters by confidence, and returns `Outcome.recognised(Word)` or `.unrecognised`. It does not know about Korean — it only produces an English label.

**`WordCatalog`** is the curated bridge. Each `CatalogEntry` pairs a `Word` with classifier aliases. Lookup tries exact alias match, then token overlap, then a looser contains match. Extending vocabulary means adding an entry here with its aliases, not retraining anything.

**`Word`** is the unit of learning: `hangul`, `romanization`, `gloss`, `room`, `topikLevel`, an example `Sentence`, plus per-user fields (`masteryLevel`, `photoRef`, `scannedAt`). Its `id` is the Hangul string, so a word cannot be saved twice. `jamo` decomposes the syllables via `Hangul`.

**`Hangul`** is pure syllable maths — decomposes a precomposed syllable into leading/vowel/trailing jamo. Used by the result sheet to teach letter by letter. No dependencies, easy to unit test.

**`AppState`** (`@Observable`, injected with `.environment`) holds `savedWords`, `xp`, `todayCount`, `streakDays`, `bestStreak`. `save(_:photo:)` returns `false` for a duplicate. Persistence goes through `ScanStore`: a `Codable` snapshot in `UserDefaults`, photos written as files and referenced by `photoRef`. `AppState(resettingStore:)` clears everything — that is how UI tests start clean.

**Auth** is three layers: `Model/GoogleOAuth.swift` and `Model/PKCE.swift` hold the pure decisions (URLs, form bodies, id_token claims, the S256 challenge); `Services/AppleAuthService.swift` and `Services/GoogleAuthService.swift` do the system and network calls; `State/SignInModel.swift` carries the busy flag and the error copy. Providers hand back a `SocialCredential`, which `AccountModel.signIn(with:)` turns into a session. There is no backend — see [AUTH_SETUP.md](AUTH_SETUP.md) for the two setup steps.

**`SpeechPlayer`** (`Services/`) pronounces words with `AVSpeechSynthesizer` (ko-KR). No audio files shipped.

**`SessionResult`** is what a finished practice session hands to the reward screen: `correct`, `total`, an optional `Sticker`, and the derived `xpEarned` (10 XP per correct answer), `title` and `summary`. It is a value type with no UI dependency, so the copy rules are unit-tested. `AppState.finish(_:)` applies the XP in one go at the end of the session, matching the prototype's scoring.

**`AlbumSummary`** (`Model/`) is what screen 5 reads off `AppState.savedWords`: the room chips to offer (only rooms actually scanned, in case order), the words behind a chip, and the subtitle's object and sticker counts. Stickers are derived at five words per room, matching the reward screen's "Kitchen 5/5"; nothing persists them.

**`Mascot`** (Ssiat) is drawn from SwiftUI shapes in `MascotShapes.swift` — six expressions, five animation loops. No image assets, no Lottie.

## Entry points

`SeeHangulApp` registers the bundled fonts, then shows `RootView`. `RootView` is only a router: `AccountModel.isSignedIn` and `hasCompletedOnboarding` decide between auth, onboarding and home, owns the single `AppState` and `AccountModel` instances, injects them with `.environment(...)`, and presents the modal flows — `CameraScanView` and `RewardView` — as full-screen covers. It holds no layout of its own; the signed-in shell is `MainTabView`, which owns the tab selection and puts `TabBar` under whichever screen is showing.

`MainTabView` also owns the album's push stack (`[Word]`). `AlbumView` binds to it, and the tab bar drops out of the safe-area inset while a word is pushed — the handoff lists Word detail as one of the bar-free focused flows. "Practice this word" clears the stack and selects the Practice tab rather than opening a second door to the quiz.

Until Practice (screen 7) exists, its tab shows `ComingSoonView` with a single action that raises the reward screen with `SessionResult.demo`, so the flow stays reachable and testable. Replace that action with the real quiz when it lands.

## Folder rules

One kind of thing per folder. `Screens/` and `Components/` hold views, `State/` holds `@Observable` types, `Model/` and `Services/` hold code with no UI dependency. A type used by more than one screen moves to `Components/` — `SpeechBubble`, `StripePattern` and `PrimaryCapsuleButtonStyle` all got there that way.

## Conventions

- Screens own no persistence. They read `AppState` from the environment and call into it.
- Flow state lives in an `@Observable` model next to its screen (`ScanFlowModel`), never in `@State` scattered through the view body.
- `LaunchFlags` in `Support/LaunchFlags.swift` reads process arguments for UI-test hooks. See [TESTING.md](TESTING.md).
