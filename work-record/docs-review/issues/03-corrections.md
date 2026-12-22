# 03 — Correct what the audit found

Status: **in progress** (started 2026-12-21)
Type: task (documentation, file moves, removals; comments only in code)
Driver: Orca
Implementer: Claude (Opus 5.6); Reviewer: Codex.
Branch: `ericlee4992/docs-corrections` off `main`, in the worktree `~/orca/workspaces/Health App/docs-audit`.

Source: the [audit report](../audit-2026-12-21.md) and the user's decisions in [ticket 02](02-docs-audit.md).

## Scope

1. Every row marked "Routine" in the report (the documentation half of the "Routine + Ticket" rows).
2. Decisions 1 and 4–8 as recorded in ticket 02; decision 9's five confirmed checks closed, Apple Health's kept open.
3. Decision 3: review files into `reviews/`, every link into and out of them updated by script, `work-record/release/` left alone.

**Not here:** behaviour changes in the app, the server or the scripts; removing the release worktree (C13), which has sessions open in it.

## Acceptance

- No relative link that worked before is broken; links checked on the whole tree, old against new.
- Deleted images are findable: a pushed tag, named in the redesign folder.
- Nothing removed from DECISIONS is lost: the text is in the archive, each open item in `deferred-work.md`.
- `scripts/check-secrets.sh --all`, `scripts/test-plans.py --check` and the script self-tests that read documents pass.

## Progress
