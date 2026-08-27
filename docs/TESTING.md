# Testing

Two targets: `SeeHangulTests` (unit, Swift Testing) and `SeeHangulUITests` (XCUITest).

| Target | File | Covers |
| --- | --- | --- |
| `SeeHangulTests` | `HangulTests.swift` | syllable decomposition, jamo sounds, non-Hangul input |
| `SeeHangulTests` | `WordCatalogTests.swift` | label to word mapping, unique IDs, teaching content present |
| `SeeHangulTests` | `SessionResultTests.swift` | XP scoring, clean-sweep copy, sticker label, equality |
| `SeeHangulTests` | `AlbumSummaryTests.swift` | room chips, room filtering, sticker counts, subtitle copy |
| `SeeHangulTests` | `QuizTests.swift` | session shape, answer selection, catalog padding, tokenization, word bank, grading |
| `SeeHangulTests` | `PracticeModelTests.swift` | first tap locks, Check gating, feedback copy, session result |
| `SeeHangulTests` | `AppStateQuizTests.swift` | mastery clamping, accuracy counters, sticker acknowledgement, legacy snapshot decoding |
| `SeeHangulTests` | `ObjectTrackingTests.swift` | a pin needs two sightings, one word gets one pin, eased motion converges, a track outlives a missed pass then expires |
| `SeeHangulTests` | `PreviewGeometryTests.swift` | aspect-fill cropping both ways, Vision's bottom-left origin flipped, pins nudged apart when they crowd |
| `SeeHangulUITests` | `ScanFlowUITests.swift` | hold-to-capture saves to the album, early release cancels, tapping a live label opens the word without a hold |
| `SeeHangulUITests` | `AlbumFlowUITests.swift` | empty album copy, a row opens word detail, back restores the tab bar, "Practice this word" lands on the Practice tab |
| `SeeHangulUITests` | `RewardFlowUITests.swift` | a real answered session shows the reward, "See your album" lands on the album |
| `SeeHangulUITests` | `PracticeFlowUITests.swift` | empty-album state, a session answered to the reward, the miss panel |
| `SeeHangulUITests` | `ProfileUITests.swift` | the stat grid reads real numbers, the romanization toggle reaches word detail |

## Run

```sh
xcodebuild test -project SeeHangul.xcodeproj -scheme SeeHangul \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro'
```

If `xcodebuild` complains it needs Xcode, prefix with `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer`.

One class:

```sh
xcodebuild test -project SeeHangul.xcodeproj -scheme SeeHangul \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' \
  -only-testing:SeeHangulUITests/ScanFlowUITests
```

**Read the case lines, not the summary.** A run can print `** TEST SUCCEEDED **` alongside `xcrun: error: unable to find utility "simctl"`. Confirm you see real `Test case '...' passed` lines with timings before calling the suite green — a full run currently prints 111 of them.

## A UI-test flake worth knowing

The UI runner sometimes fails to start, and the run ends `** TEST FAILED **` with no test case lines from the UI suites:

```
Simulator device failed to launch com.elvernh.SeeHangulUITests.xctrunner.
... FBSOpenApplicationServiceErrorDomain Code=1 ... RequestDenied
```

That is the simulator refusing the launch, not a broken test. Re-run. If it repeats, `xcrun simctl shutdown all` and try again.

## UI-test launch flags

`LaunchFlags` (`SeeHangul/Support/LaunchFlags.swift`) reads process arguments so tests can start from a known state:

| Flag | Effect |
| --- | --- |
| `-uiTestingSkipOnboarding` | boots straight to Home, skipping auth and onboarding |
| `-uiTestingStartAtOnboarding` | signed in but not onboarded — boots on onboarding 1 |
| `-uiTestingResetAccount` | clears the stored account, so the run starts on Sign in |
| `-uiTestingResetAlbum` | builds `AppState` on a cleared store — no saved words, XP, or photos |
| `-uiTestingSlowMascotMoment` | slows the mascot beat so a screenshot can catch it |

```swift
let app = XCUIApplication()
app.launchArguments = ["-uiTestingSkipOnboarding", "-uiTestingResetAlbum"]
app.launch()
```

Any test that asserts on album contents must pass `-uiTestingResetAlbum`, or it passes once and fails on the second run.

## Camera in tests

The simulator has no camera. `ScanFlowModel` falls back to a demo outcome and `LiveLabelModel.startDemo()` drifts stand-in pins, which is what makes both the scan flow and the live-label overlay testable at all. Real recognition accuracy — how often saliency finds the right box and the classifier names it — can only be judged by hand on a device.

That split is deliberate: everything that does not need a camera is a unit test (`ObjectTrackingTests`, `PreviewGeometryTests`), because tracking and coordinate maths are where the bugs actually are, and neither needs Vision to run.

Two consequences for the UI tests. The live labels are demo words, so `ScanFlowUITests` asserts on `컵, Cup` rather than on whatever is really in frame. And the centre hint stands down while any pin is up, so "the flow is back to idle" is asserted by the pins returning, not by `HOLD THE SHUTTER ON ANY OBJECT` reappearing.

## Screenshots

```swift
let shot = XCTAttachment(screenshot: app.screenshot())
shot.lifetime = .keepAlways
add(shot)
```

They land in the `.xcresult` bundle under `~/Library/Developer/Xcode/DerivedData/.../Logs/Test/`. Timing matters — capture before a sheet animates in, or you photograph the sheet instead of the screen you meant.
