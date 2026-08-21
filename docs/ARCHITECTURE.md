# Architecture

No backend, no database. Vision classifies the frame on device, a hand-curated catalog maps the label to a Korean word, `UserDefaults` plus a photo file store keeps the album.

One thing does reach the network, and only when configured: an object Vision cannot place is sent to Gemini, which names it in Korean. Without a `GeminiAPIKey` the app is exactly as offline as it was — see [Labeling an unknown object](#labeling-an-unknown-object) and [OBJECT_LABELING.md](OBJECT_LABELING.md).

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
   │                                       hit  │  miss
   │                              ┌─────────────┴─────────────┐
   │                              │                           ▼
   │                              │           GeminiLabeler.label(imageData:hints:)
   │                              │                           │
   │                              │                  LabelDraft.word (vetted)
   │                              │                           │
   ▼                              ▼                           ▼
 .captured ──► ScanResultSheet ──► AppState.save(word, photo:)
```

### Labels that follow the object

The hold above is one deliberate act. Alongside it the viewfinder names what it
already sees, continuously, and pins a card to it:

```
CameraSession (AVCaptureVideoDataOutput, capture queue)
   │  CMSampleBuffer, throttled to 5 Hz
   ▼
FrameDetector ──► LiveObjectDetector.detect(in:)
   │                 VNGenerateObjectnessBasedSaliencyImageRequest   → boxes
   │                 VNClassifyImageRequest on each cropped box      → labels
   │                 WordCatalog.word(forLabel:)                     → words
   │  AsyncStream<DetectionFrame>  (plain values, safe to cross actors)
   ▼
LiveLabelModel ──► ObjectTrackSet.update(with:at:)
   │                 match by word, ease towards the new box, forget the stale
   ▼
CameraScanView ──► PreviewGeometry.pinAnchors(forVision:) ──► ObjectLabelPin
```

Why two Vision passes: `VNClassifyImageRequest` reports what a picture is *of*,
never where anything sits, so saliency draws the boxes and classification names
each one. Detection runs at 5 Hz but a pin has to look glued on at 60, and
`ObjectTrackSet` is what closes that gap — it keeps a track's identity across
passes, eases its box towards each new sighting rather than snapping, waits for
a second sighting before drawing anything, and keeps a pin alive for ~0.7s after
the detector loses sight of it. All of it is pure value logic, which is why it
is tested directly rather than through a running camera.

`PreviewGeometry` is the other half: the preview fills the screen with
`resizeAspectFill`, so part of every frame is cropped off-screen and Vision's
normalised bottom-left rectangles do not map onto the view by themselves. It
also spreads pins that would otherwise stack into a pile.

This path never touches the network — it is on-device Vision and the curated
catalog, nothing else. The Gemini fallback stays where it was, on a completed
hold. Tapping a pin skips the hold entirely: `ScanFlowModel.present(_:camera:)`
grabs a still for the album and opens the sheet. Pins stand down while a hold,
a captured word, or the sheet owns the viewfinder, and the centre hint stands
down while any pin is up.

`ScanFlowModel.Phase`: `idle → holding → reading → captured` on success, with `→ consulting` slotted in before `captured` when Vision missed and the fallback is configured, and `→ missed` when neither names anything. Releasing the hold early cancels back to `idle`. The phase drives every animation in `CameraScanView` — ring, shutter, hint copy (`holdHint`) — so animation changes belong in the model, not scattered in the view.

### Labeling an unknown object

The catalog covers a few dozen household objects. Anything else used to be a dead end; now it goes to Gemini.

The stages, in order, each one a smaller net than the last:

1. **`ObjectRecognizer`** returns `.unrecognised(hints:)` carrying Vision's own top guesses. They are passed along as context — the model reads them and ignores them when they are wrong.
2. **`GeminiLabeler`** (`Services/`) posts the downscaled JPEG plus those hints to `generateContent` with a `responseSchema`, so the model must answer in the shape of a `LabelDraft`. Its `init?` returns nil without a key, which is how the whole feature switches off. Every failure — no network, timeout, HTTP error, blocked prompt, prose instead of JSON — returns nil rather than throwing. A miss is a fine answer.
3. **`LabelDraft`** (`Model/`) is the vetting seam, and the reason this is testable without a network. Its `word` property rejects an answer that is not written in Hangul, has no romanization, gloss or example sentence, or rambles past twelve syllables; it clamps `topikLevel` into 1–6 and falls back to `.home` for a room it does not know. A word we already curate is returned from `WordCatalog` instead, because the handwritten sentence beats a generated one.

From there the word is an ordinary `Word` — it saves, appears in the album, and feeds the quiz like any other.

**`LabelingConfig`** and **`Secrets`** (`Services/`) read `AuthSecrets.plist`: `GeminiAPIKey` switches the fallback on, `GeminiModel` optionally pins a different model. `Secrets` is the one plist reader, shared with `AuthConfig`. See [OBJECT_LABELING.md](OBJECT_LABELING.md).

A bundled key is extractable from a shipped IPA. That is fine for a development build; a released one needs the call to go through a server that holds the key.

## Pieces

**`CameraSession`** wraps `AVCaptureSession`. Owns permission request, async still capture, and the video output that feeds live detection (`setLiveDetection(_:)` pauses that without tearing the session down). On the simulator there is no camera; `CameraPreview` shows a placeholder, the hold falls back to `demoOutcome`, and `LiveLabelModel.startDemo()` drifts stand-in pins so the overlay is still there to see. A *denied* camera gets neither — a pin over the "access is off" notice would only be a lie.

**`FrameDetector`** (`Camera/`) is the video output's delegate. It throttles to 5 Hz, drops late frames, and yields `DetectionFrame` values down an `AsyncStream`. Everything it touches stays on the one serial capture queue, and only plain values cross to the main actor — that is what keeps the whole path free of `@unchecked` hand-waving anywhere but the one place it is justified.

**`LiveObjectDetector`** (`Camera/`) runs the two Vision passes and maps each result through `WordCatalog`. Raw classifier labels never surface here either.

**`ObjectTrackSet`** (`Model/`) turns intermittent sightings into steady pins: identity by word, eased motion, a two-sighting floor before drawing, a memory that outlives a blurred frame, and a cap of three so the viewfinder is not a wall of cards.

**`PreviewGeometry`** (`Camera/`) maps Vision's normalised rectangles onto the aspect-filled preview and lays out the pins so two nearby objects do not stack their labels.

**`ObjectRecognizer`** runs `VNClassifyImageRequest` on the captured frame, filters by confidence, and returns `Outcome.recognised(Word)` or `.unrecognised(hints:)`. It does not know about Korean — it only produces an English label. It never calls the network; the fallback is `ScanFlowModel`'s decision, not its own.

**`WordCatalog`** is the curated bridge. Each `CatalogEntry` pairs a `Word` with classifier aliases. Lookup tries exact alias match, then token overlap, then a looser contains match. Adding an entry here is still how you teach a word properly — the Gemini fallback widens the net, it does not replace curation, and a curated entry always wins when both name the same word.

**`Word`** is the unit of learning: `hangul`, `romanization`, `gloss`, `room`, `topikLevel`, an example `Sentence`, plus per-user fields (`masteryLevel`, `photoRef`, `scannedAt`). Its `id` is the Hangul string, so a word cannot be saved twice. `jamo` decomposes the syllables via `Hangul`.

**`Hangul`** is pure syllable maths — decomposes a precomposed syllable into leading/vowel/trailing jamo. Used by the result sheet to teach letter by letter. No dependencies, easy to unit test.

**`AppState`** (`@Observable`, injected with `.environment`) holds `savedWords`, `xp`, `todayCount`, `streakDays`, `bestStreak`. `save(_:photo:)` returns `false` for a duplicate. Persistence goes through `ScanStore`: a `Codable` snapshot in `UserDefaults`, photos written as files and referenced by `photoRef`. `AppState(resettingStore:)` clears everything — that is how UI tests start clean.

**Auth** is three layers: `Model/GoogleOAuth.swift` and `Model/PKCE.swift` hold the pure decisions (URLs, form bodies, id_token claims, the S256 challenge); `Services/AppleAuthService.swift` and `Services/GoogleAuthService.swift` do the system and network calls; `State/SignInModel.swift` carries the busy flag and the error copy. Providers hand back a `SocialCredential`, which `AccountModel.signIn(with:)` turns into a session. There is no backend — see [AUTH_SETUP.md](AUTH_SETUP.md) for the two setup steps.

**`SpeechPlayer`** (`Services/`) pronounces words with `AVSpeechSynthesizer` (ko-KR). No audio files shipped.

**`SessionResult`** is what a finished practice session hands to the reward screen: `correct`, `total`, an optional `Sticker`, and the derived `xpEarned` (10 XP per correct answer), `title` and `summary`. It is a value type with no UI dependency, so the copy rules are unit-tested. `AppState.finish(_:answers:)` applies the XP in one go at the end of the session, moves each answered word's mastery by one, and counts every answer towards the profile's accuracy.

**`AlbumSummary`** (`Model/`) is what screen 5 reads off `AppState.savedWords`: the room chips to offer (only rooms actually scanned, in case order), the words behind a chip, and the subtitle's object and sticker counts. Stickers are derived at five words per room, matching the reward screen's "Kitchen 5/5"; nothing persists them.

**`Quiz`** (`Model/`) builds a session from the learner's saved words: two choice
questions and one sentence build, least-known words first, distractors padded
from `WordCatalog` when the album is thin. The random source is injected, so a
session is reproducible in a test. `State/PracticeModel.swift` owns one session's
transient state — the locked pick, the tokens on the answer line, the answers so
far — and nothing else in the app knows a quiz is running.

**`Mascot`** (Ssiat) is drawn from SwiftUI shapes in `MascotShapes.swift` — six expressions, five animation loops. No image assets, no Lottie.

## Entry points

`SeeHangulApp` registers the bundled fonts, then shows `RootView`. `RootView` is only a router: `AccountModel.isSignedIn` and `hasCompletedOnboarding` decide between auth, onboarding and home, owns the single `AppState` and `AccountModel` instances, injects them with `.environment(...)`, and presents the camera as a full-screen cover. It holds no layout of its own; the signed-in shell is `MainTabView`, which owns the tab selection and puts `TabBar` under whichever screen is showing.

`MainTabView` also owns the album's push stack (`[Word]`). `AlbumView` binds to it, and the tab bar drops out of the safe-area inset while a word is pushed — the handoff lists Word detail as one of the bar-free focused flows. "Practice this word" clears the stack and selects the Practice tab rather than opening a second door to the quiz. Practice is bar-free too — it carries its own close control — and `MainTabView` owns the reward cover so "See your album" can land on the Album tab.

A finished session is owned by `MainTabView`: `PracticeView` hands it a
`SessionResult` and the session's `[QuizAnswer]`, the shell attaches
`AppState.pendingSticker`, raises `RewardView`, and calls
`AppState.finish(_:answers:)` on appear. Leaving a session early discards it —
no XP, no mastery writes.

## Folder rules

One kind of thing per folder. `Screens/` and `Components/` hold views, `State/` holds `@Observable` types, `Model/` and `Services/` hold code with no UI dependency. A type used by more than one screen moves to `Components/` — `SpeechBubble`, `StripePattern` and `PrimaryCapsuleButtonStyle` all got there that way.

## Conventions

- Screens own no persistence. They read `AppState` from the environment and call into it.
- Flow state lives in an `@Observable` model next to its screen (`ScanFlowModel`), never in `@State` scattered through the view body.
- `LaunchFlags` in `Support/LaunchFlags.swift` reads process arguments for UI-test hooks. See [TESTING.md](TESTING.md).
