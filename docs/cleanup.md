# Cleanup

Run this at the end of every task, before reporting the work as done. A finished
task leaves the repository holding the change and nothing else.

## The checklist

1. **Revert temporary code.** Debug toggles, forced default tabs, stubbed data,
   `print` statements, hard-coded values used for a screenshot — all of it goes
   back. `git diff` should read as the change that was asked for.
2. **Delete scratch files from the repo.** Probe test files, dumps, generated
   JSON, `.bak` copies. Temporary files belong in the session scratchpad, never
   in the project directory.
3. **Check `git status`.** Every modified and untracked path should be part of
   the change, or something the learner-owned repo already carried. If a path is
   neither, remove it or say why it stays.
4. **Clean what the work touched outside the repo.** Seeded simulator state
   (`~/Library/Developer/CoreSimulator/Devices/<id>/data/Library/Preferences/`),
   installed debug builds, stray launch arguments. A seeded preference survives
   `-uiTestingResetAccount` and will fail the next test run for no visible reason.
5. **Leave the build green.** The change compiles and the suites that cover it
   pass, or the report says plainly which do not and why.

## What never gets deleted

- Anything tracked by git that the task did not touch.
- Design bundles under `Design/`, and untracked directories the repo already
  carried before the task started.
- The learner's own data on a simulator that is not a test device.

When in doubt, list the path and ask — deleting is the one step that cannot be
undone by reading the diff again.
