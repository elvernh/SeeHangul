# CLAUDE.md

Guidance for AI agents working in this repo. Read [README.md](README.md) first for setup.

## Non-negotiables

- Follow `docs/workflow.md` — branch naming, commit format, pre-commit checks. No exceptions.
- **One branch, one purpose.** Before touching a file, check the request against the branch you are on. If the new work is not what the branch is for, cut a fresh branch from the base branch immediately — do not append it to the branch in flight. See [docs/workflow.md](docs/workflow.md#21-a-new-request-that-does-not-fit-the-branch).
- `Design/handoff/styles.css` is the source of truth for design tokens. `Theme.swift` mirrors it; if the two disagree, the CSS wins.
- The `.dc.html` files in the handoff bundle are **design references, not code to port**. Rebuild screens natively in SwiftUI using the idiom that fits (`Capsule()`, not a 999pt corner radius). Build from turn 4, turn 3 and turn 2 (`4a`, `3a`, `3b`, `2a`); `2a` is the live prototype and holds all thirteen screens, `4a` records the navigation rules. Ignore turn 1.

## Where things go

| Kind of file | Directory |
| --- | --- |
| Full screen (a `View`, nothing else) | `SeeHangul/Screens/` |
| Reusable view | `SeeHangul/Components/` |
| Data type, catalog, pure logic | `SeeHangul/Model/` |
| Observable state, view models | `SeeHangul/State/` |
| Non-UI service (audio, IO) | `SeeHangul/Services/` |
| Capture, preview, recognition | `SeeHangul/Camera/` |
| Color, font, shadow helpers | `SeeHangul/DesignSystem/Theme.swift` |
| Test-only hooks, small utilities | `SeeHangul/Support/` |

`SeeHangul/`, `SeeHangulTests/` and `SeeHangulUITests/` are file-system-synchronized groups: put the file in the right directory and Xcode picks it up. No `project.pbxproj` edit, ever. If you find yourself hand-editing the project file, stop — you are doing it wrong.

A view used by more than one screen belongs in `Components/`, not inside the screen that happened to need it first.

## Traps that have already cost time

- **Colorsets take no underscores.** Name it `accent2300`; Xcode generates no `Color` symbol for `accent2_300`. Expose a readable alias in `Theme.swift`.
- **Fonts register at runtime**, not through `UIAppFonts`. `FontRegistry.registerBundledFonts()` picks up every `.ttf` in the bundle — a font on disk without target membership silently does not exist.
- **Deployment target is iOS 26.5.** Building against an older simulator fails at install, not at compile.
- **`xcodebuild test` can report success when the run never happened** (missing `simctl`). Confirm the test count in the output before claiming tests pass.
- Every Korean string uses the Jua font; mixed Korean/Latin strings rely on the cascade set up in `AppFont`. Do not hardcode `.system(...)` in a view.

## Style

Match the surrounding code. Existing views use `@Observable` models passed through `.environment(...)`, `private(set)` state, and small computed helpers for view copy (see `ScanFlowModel.holdHint`).
