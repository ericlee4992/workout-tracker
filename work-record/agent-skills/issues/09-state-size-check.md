# 09 — A warning when STATE grows too long

Status: in review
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
  ran it by hand. Switched on for this clone with this ticket; it applies to every worktree.
- AGENTS.md says what to do on the warning; DEVELOPMENT → *Commit hook* describes the hook; the Server workflow runs the test.

## Evidence
```
Verified: scripts/test-check-state-size.sh — 11/11, exit 0 (both limits at and over, staged text vs disk, not staged,
  deleted, subfolder, outside a repository, the hook letting a long STATE through and still refusing a secret)
Verified: scripts/test-check-secrets.sh — exit 0
Not verified: the test on GitHub's Linux runner (runs on the push to main)
Known flaky: none seen
```
