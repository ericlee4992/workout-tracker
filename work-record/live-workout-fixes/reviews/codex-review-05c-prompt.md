# Codex review 05c (round 3) — fold an exercise card: the fixes for round 2

Same rules as `work-record/live-workout-fixes/codex-review-05-prompt.md`. Previous report:
`work-record/live-workout-fixes/codex-review-05b.md` (not clear: 2 × P2, 1 × P3). **Diff since the reviewed commit:
`14c6c268..HEAD`.** The ticket's "Codex round 2" section lists each fix.

## Findings → fixes → tests

1. **A failed first field save could discard another pending edit** → `LiveSetRow.toggleCompletion(of:weightText:repsText:session:)`
   (`WorkoutTracker/Features/ActiveWorkout/LiveSetRow.swift`) saves what is already pending first, through
   `session.persist`; a failure there returns `.failed` with **no rollback**. Later failures roll back only the
   check's own changes. Test: `CardFoldsTests.aCheckDoesNotDiscardAnEditThatWasPendingBeforeIt`. Is the boundary
   complete (a field commit that fails after it; `persist` vs the field commits' own `context.save()`)?
2. **Reopening an unfinished card exempted it from auto-fold** → `CardFolds.setFolded(_:entryID:in:isFinished:)`
   settles a reopened card only when it is finished at that moment; `ActiveWorkoutView.setFolded` calls
   `setFolded(_:entry:in:)`, which reads the sets. Test:
   `aCardReopenedWhileUnfinishedFoldsOnceItIsFinishedAndTheUserMovesOn`; round 1's two ordering cases still pass.
3. **The cleared-fields UI test** → `FoldCardUITests.testClearedFieldsStayClearedThroughAFold` now minimises and
   resumes while the card is folded. Red with `wasEdited` returning `isDirty` only
   (`build/results/lw05c-clear-red.xcresult`), green with the fix (`build/results/lw05c-clear.xcresult`).

## What to run

Build and the unit suites (`CardFoldsTests`, `WorkoutActivityContentTests`, `DeletedEntryCardTests`, or the Unit
plan). UI is due (UI test code and `LiveSetRow`'s check changed): `FoldCardUITests`, `CoreLoopUITests`,
`FloodlightLiveUITests`, `LivePrefillUITests`, `BarbellUITests` with `-testPlan Workout`, 2 workers. Author's
evidence: the ticket's round 2 block (`build/results/lw05c-*.xcresult`).

## Report

Write `work-record/live-workout-fixes/codex-review-05c.md` in the same format; the last line exactly
`Verdict: clear` or `Verdict: not clear`. Then reply in the task's thread mentioning the implementer.
