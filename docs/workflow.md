# Development Workflow

Use this workflow for every feature, bug fix, or improvement. Its purpose is to keep changes focused, reviewable, and safe to merge.

## 1. Start with a clean workspace

Before starting work:

- Pull the latest approved base branch.
- Confirm there are no unrelated local changes.
- Understand the feature, expected behaviour, and acceptance criteria.

## 2. Create a focused branch

Create one branch for one piece of work. Use lowercase words separated by hyphens.

| Change type | Branch format | Example |
| --- | --- | --- |
| New feature | `feature/<short-description>` | `feature/object-camera-scan` |
| Bug fix | `fix/<short-description>` | `fix/library-save-error` |
| Improvement | `improve/<short-description>` | `improve/scan-speed` |
| Documentation | `docs/<short-description>` | `docs/update-workflow` |
| Maintenance | `chore/<short-description>` | `chore/update-dependencies` |

Avoid vague branch names such as `test`, `updates`, `new-feature`, or a personal name.

### 2.1 A new request that does not fit the branch

Work arrives mid-branch. Before writing anything, compare the request to the branch's purpose.

If it does not fit, branch first — immediately, before the first edit:

```bash
git stash --include-untracked        # only if the branch has work in flight
git switch <base-branch>
git pull
git switch -c <type>/<short-description>
git stash pop                        # only if you stashed
```

A request does not fit when it changes a different feature, fixes an unrelated bug, refactors code the
branch never touches, or updates docs or tooling the branch has nothing to do with. It does fit when it
corrects, tests, or documents the change the branch already carries.

Never widen a branch to hold work it was not opened for. A branch whose diff spans two purposes cannot be
reviewed, cannot be reverted cleanly, and fails the final checklist item "the diff contains only changes
related to this branch".

## 3. Keep the change small and intentional

- Work only on the purpose of the current branch.
- Do not mix unrelated refactors, styling changes, or dependency updates into a feature branch.
- Add or update tests when behaviour changes.
- Handle expected error states, empty states, loading states, and invalid input.
- Keep secrets, API keys, local configuration, and generated files out of commits.

## 4. Check your work before committing

Before every commit:

- Review the changed files and remove accidental edits.
- Run the relevant formatter, linter, type check, and tests.
- Test the changed user flow manually when applicable.
- Confirm existing features still work.
- Read error messages and fix the cause; do not hide failures with temporary workarounds.

Do not commit code that is known to fail, contains debugging output, or has unfinished placeholders such as `TODO` unless the task explicitly requires it.

## 5. Write clean commits

Each commit should contain one logical change and leave the project in a working state.

Use this format:

```text
type: short imperative description
```

Allowed types:

- `feat`: new user-facing capability
- `fix`: bug correction
- `docs`: documentation only
- `refactor`: code improvement with no behaviour change
- `test`: test changes
- `style`: formatting or visual-only change
- `chore`: tooling, configuration, or maintenance

Examples:

```text
feat: save scanned words to the library
fix: prevent duplicate vocabulary entries
docs: add feature development workflow
refactor: extract camera permission handler
test: cover failed word-save request
```

Rules:

- Start with a lowercase type.
- Use the imperative form: `add`, `fix`, `remove`, not `added`, `fixed`, `removed`.
- Keep the first line short and specific.
- Do not use vague messages such as `update`, `fix stuff`, `wip`, or `changes`.
- Do not commit unrelated files together.

## 6. Final feature checklist

Before opening a pull request or merging, confirm all of the following:

- [ ] The branch name follows the naming convention.
- [ ] The feature matches its agreed requirements.
- [ ] New and changed behaviour has appropriate test coverage.
- [ ] Formatting, linting, type checks, and tests pass.
- [ ] The feature works manually in its primary user flow.
- [ ] Error, loading, empty, and invalid-input states are handled where relevant.
- [ ] No console debugging, dead code, temporary mocks, or accidental files remain.
- [ ] No secrets or sensitive data are included.
- [ ] Commits are small, clear, and follow the commit convention.
- [ ] The diff contains only changes related to this branch.
- [ ] The pull request description explains what changed, why, and how it was tested.

## 7. Review and merge

- Request review before merging.
- Address review feedback with focused commits.
- Re-run the relevant checks after changes.
- Merge only when checks pass and the feature is approved.

If any checklist item fails, fix it before merging. A clean workflow prevents avoidable errors from reaching users.
