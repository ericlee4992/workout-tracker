# 09 — A warning when STATE grows too long

Status: **done 2026-12-20** — Codex (`gpt-6.3-astra`) clear in round 3; merged into `main`
Type: task (repository tooling; no app or server code)
Driver: Orca
Implementer: Claude (Opus 5.5); Reviewer: Codex.
Worktree: `~/orca/workspaces/Health App/state-size-check`, branch `ericlee4992/state-size-check` off `main` `b7c4ad76`.

## The user's request (2026-12-20)

STATE had grown to 807 lines and contradicted itself before [docs-review 01](../../docs-review/issues/01-docs-match-the-app.md)
cut it to 74. Offered "a small automatic check that warns when `STATE.md` goes over about 120 lines", the user: "add that".

## What it does

- `scripts/check-state-size.sh` reads the **staged** `docs/STATE.md` and warns over 120 lines or 12,000 bytes (about twice
  today's 6,110). Bytes too, because the old file's top was a few very long lines.
- The pre-commit hook runs it before the secret scan. It **never blocks**: a checkpoint commit matters more.
- **Found on the way:** the hook was not switched on (`core.hooksPath` unset), so the secret scan ran only when a session
  ran it by hand. Switched on for this clone on 2026-12-20 (the user was told); it applies to every worktree.
- `pre-merge-commit` runs the same checks for a merge that commits by itself; a fast-forward makes no commit.
- AGENTS.md says what to do on the warning; DEVELOPMENT → *Commit hook* describes the hook; the Server workflow runs the test.

## Evidence
```
Verified: scripts/test-check-state-size.sh — 28/28, exit 0; four deliberate breaks (no `|| :`, no byte limit, `wc -l`, no
  pipefail) each make it fail
Verified: scripts/test-check-secrets.sh — exit 0
Verified: with the hook on, this branch's own commits print the secret scan's line
Not verified: the test on GitHub's Linux runner (runs on the push to main)
Known flaky: none seen
```

### Codex round 1 — not clear (1 P1, 3 P2, 4 P3)

[Report](../reviews/codex-review-09.md) on `ea65ef4e`. All accepted and fixed, each with a case in the test:

1. P1: run inside a Git hook, the test could change the caller's index or commit its files → it clears Git's environment,
   checks the fixture is its own repository, and a nested case asserts an outer repository is untouched. The same clearing
   was added to `scripts/test-check-secrets.sh`, which had the same gap.
2. The hook was described as on before it was → switched on, and this branch's commits go through it.
3. Inherited `errexit` let the warning block a commit → `|| :`; tested with a clean and a secret-bearing commit.
4. A failed read could pass as short → the read's status is kept; an empty STATE is fine.
5. `git --literal-pathspecs` hid the warning → a plain path from the top folder.
6. A last line without a newline was not counted → `awk`.
7. The secret case accepted any failure → it requires the scanner's own message for that file.
8. Automatic merges skipped the checks → `pre-merge-commit`, with a real merge in the test.

### Codex round 2 — not clear (1 P1)

[Report](../reviews/codex-review-09b.md) on `b041b55c`: all eight round 1 findings closed. New: `scripts/test-check-secrets.sh` went on
when its own set-up failed (clearing Git's environment, or `mktemp`), and could then change the caller's repository. Fixed:
every set-up step must succeed and the fixture must be its own repository before anything is written. The size test now runs
both scripts from inside another repository with each of those failures and requires a stop and an untouched repository;
the old secret test fails both cases.

### Codex round 3 — clear

[Report](../reviews/codex-review-09c.md) on `8749610e`: no open findings. Merged into `main` with `--ff-only`; branch
`ericlee4992/state-size-check` kept.
