# Codex review 05d (round 4) — fold an exercise card: the fix for round 3

Same rules as `work-record/live-workout-fixes/codex-review-05-prompt.md`. Previous report:
`work-record/live-workout-fixes/codex-review-05c.md` (not clear: 1 × P3). **Diff since the reviewed commit:
`fd959773..HEAD`.**

## Finding → fix → test

1. **An earlier auto-fold kept a later unfinished reopen exempt** → `CardFolds.setFolded(_:entryID:in:isFinished:)`
   (`WorkoutTracker/Domain/CardFolds.swift`): an unfinished manual reopen now removes the entry from
   `settledEntryIDs` (your one-line change). Test:
   `CardFoldsTests.anEarlierAutoFoldDoesNotExemptACardReopenedWhileUnfinished`, both of your sequences (reopened
   finished first, then a draft, folded and reopened; and a draft arriving while the card is still auto-folded). I did
   not run it red myself: your round 3 run of the equivalent regression is the red evidence.

Nothing else changed in code: no UI, no UI-test code.

## What to run

Build and the unit suites (`CardFoldsTests`, `WorkoutActivityContentTests`, `DeletedEntryCardTests`, or the Unit
plan). UI tests are not due (a Domain-only fix; no UI behaviour or UI test code changed since your 42/42): inspect
the author's `build/results/lw05d-unitplan.xcresult` (1389/1389, exit 0) and say so in the report.

## Report

Write `work-record/live-workout-fixes/codex-review-05d.md` in the same format; the last line exactly
`Verdict: clear` or `Verdict: not clear`. Then reply in the task's thread mentioning the implementer.
