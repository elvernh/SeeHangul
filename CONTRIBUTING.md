# Contributing

The full workflow — branch naming, commit format, pre-commit checks, PR checklist — lives in [`docs/workflow.md`](docs/workflow.md). Read it before your first change. Short version below.

## Branches

One branch, one piece of work. `feature/`, `fix/`, `improve/`, `docs/`, `chore/` + a short hyphenated description.

```
feature/object-camera-scan
fix/library-save-error
```

## Commits

```
type: short imperative description
```

Types: `feat`, `fix`, `docs`, `refactor`, `test`, `style`, `chore`. Lowercase, imperative, one logical change per commit. No `wip`, no `update`.

## Before you commit

- Build the `SeeHangul` scheme.
- Run the tests that cover what you touched (see [docs/TESTING.md](docs/TESTING.md)).
- Walk the changed flow by hand in the simulator; use a device if it involves the camera.
- No debug prints, no dead code, no stray files.

## Before you open a PR

Use the checklist in `docs/workflow.md` section 6. The PR description says what changed, why, and how it was tested.
