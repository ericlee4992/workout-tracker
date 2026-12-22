# Review brief: docs-review 03, round 1 (the audit's corrections)

Implementer: Claude (Opus 5.6). You are the independent reviewer (T6). Repository: `/Users/ericlee06/orca/workspaces/Health App/docs-audit`,
branch `ericlee4992/docs-corrections`. Diff: `ffc939bb..7f048641` (three commits: `9bb7a543` text, `6230200d` removals, `7f048641` the
`reviews/` move). Use `git diff -M50%` for the last one: 689 renames.

**Read first:** `AGENTS.md`; `work-record/docs-review/issues/03-corrections.md` (scope, acceptance, evidence); "The user's decisions" in
`work-record/docs-review/issues/02-docs-audit.md`; `work-record/docs-review/audit-2026-12-21.md` (the worklist; its line numbers are those of
`17f0755a`).

## Questions

1. **Is each correction true?** For every row A1–A11, B1, B3, B4, C1–C12, D1–D12, E3, E5–E8, F1–F11: does the new text say what the code, Git
   or the records show, with its limits, and does it claim no more? Most dangerous if wrong: DEVELOPMENT's backup passages (A9, A11, F1) and
   the test commands (A1); the notes on D6, D11, D19, D22, D23, D28, D30, D34, D58, D69, D78, D80, D83–D86, D96 in `docs/DECISIONS.md`.
2. **Do the notes in DECISIONS keep the decisions?** A note may point to a later decision or state an exception; it must not rewrite a rule or
   invent one the user did not make.
3. **Is anything lost?** `docs/archive/DECISIONS-2026-12-21-deferred-and-reviews.md` against the removed sections; every item still open there, in the
   three archive-only rows (D12), in the old deferred-work rows I replaced, and in closed status lines must be in `work-record/deferred-work.md` or a ticket.
4. **The user's confirmation (decision 9)** covers five checks, "on the phone, signed in", with no date or build. Does any line claim more?
   Apple Health, the Korean search and barcode and Generate Goals must still be open.
5. **The move:** every file classified correctly (none moved that is not a review, prompt or cross-check; none left behind outside
   `work-record/release/`), links reach the same documents, written-out paths in current documents and tickets updated, guides
   (`review-round`, `issue-tracker`, `tools-paseo`, AGENTS) agree with the layout.
6. **The removals:** is the tag on GitHub at a commit that holds all 526 images; do the 18 documents and the logs remain; does anything current still
   need a removed file or skill; is `skills-lock.json` valid and otherwise unchanged?
7. **Privacy:** no hardware ID, real totals or other personal detail in any changed or new file outside `docs/archive/` (give path and line only,
   never the value). Is there a place that still holds them outside the archive?
8. **The three new tickets** (`work-record/weight-precision/issues/01…`, `work-record/tool-fixes/issues/01…`, `02…`): is the described defect in the code as
   stated, and would the acceptance catch it?
9. **Code files** (`WorkoutTrackerTests/CodexReviewRegressionTests.swift`, `server/src/env.ts`, `scripts/testflight.sh`, `.github/workflows/tests.yml`): comments only?

## What to run

Documentation work: link, consistency and claims checks, `scripts/check-secrets.sh --all`, `python3 scripts/test-plans.py --check`,
`scripts/test-release-sync-check.sh`. No app or server build and no simulator. Write your own link check rather than trusting mine. Keep each command to
about a minute.

## Rules

Modify nothing but your report. No phone, Apple account, backups, deploys, live server or desktop control. Do not open
`~/.config/workouttracker/`.

## Report

Write `work-record/docs-review/reviews/codex-review-03.md`: numbered findings with severity P0–P3, file:line, what goes wrong and a suggested fix; what you
ran, with counts and exit codes; the last line exactly `Verdict: clear` or `Verdict: not clear`.
