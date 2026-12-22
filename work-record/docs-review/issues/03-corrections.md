# 03 — Correct what the audit found

Status: **done** — Codex clear (round 3), merged into `main` 2026-12-21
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

**2026-12-21, Claude — all of the scope is in, four commits on the branch:**

1. `9bb7a543` text: every Routine row of A–F. New tickets for what needs code: [weight-precision 01](../../weight-precision/issues/01-keep-unedited-weights.md)
   (A7), [tool-fixes 01](../../tool-fixes/issues/01-export-comparison-dates.md) (F1) and [02](../../tool-fixes/issues/02-secret-scanner-food-keys.md) (F3).
   Hardware ID out of STATE and three tickets, into `~/.config/workouttracker/phone.env` on the Mac (readable by the user only).
   Real totals out of STATE, `public-beta/issues/01` and `ai-gym/issues/06` ("counts matched").
2. `6230200d` removals: 526 PNGs, two skills, `run-review.sh`. The tag `design/floodlight-reference-2026-12-21` was pushed and its 526 images
   counted on the remote's commit **before** the removal; the folder's new README names it. History keeps the images, so a full clone is no smaller.
3. The `reviews/` move: 689 files in 33 folders (675 byte for byte the same, 14 with only link targets changed); 271 links rewritten, 24 written-out paths updated.

Choices made: `docs/archive/` untouched except its index and one new file (DECISIONS' old sections, word for word); paths written out as text
inside old reviews and release reviews stay as they were; dead links stay dead (E3, E4). C13 (release worktree) not touched.

**Evidence (docs-only, no build or test run)**

- Every link that worked before the move reaches the same document after it: 978 checked one by one, 0 wrong; 448 already dead, unchanged.
- Broken links, files and headings, whole tree: 432 before the ticket, 432 after, none new.
- DECISIONS: 104 rows, D1–D105 without D55, no duplicates, every row three cells, no row cut off from its table. Its archived sections are identical to the originals.
- Exit 0: `check-secrets.sh --all`, `python3 scripts/test-plans.py --check`, `test-check-secrets.sh`, `test-release-sync-check.sh`,
  `test-testflight-auth.sh`; `git diff --check` clean. Changes in Swift, TypeScript, shell and the workflow are comments only.

```
Verified: links, DECISIONS table and archive copy, secrets, script self-tests, tag on GitHub (above)
Not verified: how GitHub draws the pages; the app and server were not built (comments only)
Known flaky: none
```

### Codex round 1 — not clear (8 findings)

[Report](../reviews/codex-review-03.md), [brief](../reviews/codex-review-03-prompt.md), on `05ca6aa4`. Each was checked against the files; all eight were right.

| # | Finding | Fix |
|---|---|---|
| 1 P1 | Real totals, bits of real records and a cut-off phone ID were left in eight files | "Counts matched" in each; the reports keep what they proved (same counts, a changed set). My first search missed them: this Mac's `grep -E` ignores `\b`, so its empty result meant nothing. Repeated in Python over every current text file (round 2 found four more places with a different wording) |
| 2 P1 | DEVELOPMENT still told the reader to use the untried backup bridge | Direct copy first; the bridge only if that copy or its checks fail, and stop if its own checks fail |
| 3 P2 | The command for getting the pictures back would have undone later edits | Copies them into a new temporary folder; tried: 526 pictures |
| 4 P2 | The user's five confirmations were read too widely | The New Machine check is open again, the finer Ask AI checks are named, and tickets say when it was *reported*, build not given |
| 5 P2 | 16 written-out paths and labels in nine files named the old place | `reviews/` added; searched again, none left |
| 6 P3 | D19 and D23 still said "reopened once" | Reworded; D51 named as the one automatic change |
| 7 P3 | The date ticket forgot the export time, which is skipped on purpose | Added, with a test for it |
| 8 P3 | STATE and the move's description were out of date | Tickets linked; the server's comment-only difference stated; 675 + 14 recorded |

Checks again, all exit 0: broken links 432 before and after, `check-secrets.sh --all`, `test-plans.py --check`, `git diff --check`.

### Codex round 2 — not clear (2 findings; seven of the first eight closed, the first in part)

[Report](../reviews/codex-review-03b.md), [brief](../reviews/codex-review-03b-prompt.md), on `ba523100`. Both right.

| # | Finding | Fix |
|---|---|---|
| 1 P2 | Real set figures in four more files: DEVELOPMENT, milestone-9's spec, a codex-setup review, ui-redesign 18 | Said in words. Searched again for any count near words such as "real store", "user's phone", "rehearsal": the 45 other hits were read and are fixtures, samples, rules or worked examples |
| 2 P3 | DEVELOPMENT called every phone command development-only, and its process check could look fine after a failed query | Copying to the phone needs a development build, copying from it has also worked on TestFlight; the query must report success before its output is read |

Checks again, all exit 0: broken links unchanged, `check-secrets.sh --all`, `test-plans.py --check`, `git diff --check`.

### Codex round 3 — clear

[Report](../reviews/codex-review-03c.md), [brief](../reviews/codex-review-03c-prompt.md), on `eec273ba`. No open findings; its own scan of every tracked path outside the
archive found no real totals, and 988 of 988 working links kept their targets.

**After the verdict (2026-12-21):** the outdated ios-design guide now points to the pictures' tag. The figures in `redesign-floodlight/issues/09-settings.md:113, 135`
were counted, not assumed: the hand-written sample history (`DesignPrototype/Sources/Model/SampleData.swift`, `history`, at tag
`design/floodlight-mono-2026-11-07`) has exactly that many workouts and sets, so they are sample data and stay.

**Left open, on purpose:** the release worktree (C13); three tickets not started (weight-precision 01, tool-fixes 01 and 02).
