# Codex review — gym logging 02, round 4

Same rules, repository, branch, simulator and derived data as round 1 (`codex-review-02-prompt.md`). **Diff range: `10a06896..HEAD`.** Your round 3
report is `codex-review-02c.md`; what was done about each finding is in the ticket, *Codex round 3*, with the red runs on the code you reviewed.

## Findings and fixes

| # | Fix | Tests |
|---|---|---|
| 1 | `ModelContext.saveWhole` (`Domain/ModelLiveness.swift`): what is pending is saved first, then the whole change, else `rollback()`. `WorkoutSession.setType` / `deleteSet` stage the change and the other drafts and save once; `updatingDrafts` no longer saves; `place(of:in:)` and `entryHasOtherCompletedSet` skip a pending delete | `DraftSaveTests.aRetagOrDeleteAndItsDraftsAreOneSave` |
| 2 | un-completing marks both boxes `own` in the same save (`WorkoutSession.toggleCompletion`) | `aLoggedSetEmptiedStaysEmpty`; `GreyPrefillUITests.testALoggedSetEmptiedAndUncompletedStaysEmptyAfterARelaunch` |
| 3 | numbers by the row (`WorkoutSession.number`), the preset question by `PersistentIdentifier`, no Done for a set whose id another set of the workout has | `anOldDoneNeverLogsTheOtherSet`, `aYesDoesNotCoverASetLoggedSince` |
| 4 | `addSet`, `applyBar` (its Add Set staged), `applyPrefill`, `clearObsoletePrefill`, `prefillDrafts` and the un-logged `switchToDumbbellCounterpart` through `saveWhole`; the card, the row and the sheet say "Couldn't Save" | `aFailedChangeLeavesNothingBehind`, `whatWasPendingIsNotUndone`, `theCardSaysWhenItsRowsCouldNotBeFilled`, `aRowBeingDeletedIsNotSavedNorForgotten` |
| 5 | D107 and SPEC → Export: an exception to D30 for draft state; D107 also on an older build's draft after a type change | — |

## Review questions

1. Is each finding closed on every path, and would its tests fail without the fix?
2. **`saveWhole`:** can its `rollback()` ever take something that is not this change's (everything pending is saved before it), or leave a row on screen
   holding a model that is gone? Its callers in loops: `WorkoutTemplates.start` and `repeatWorkout`.
3. **Un-completing marks both boxes `own`:** does any rule (`leaveContext`, `stageBar`, `updatingDrafts`, `adoptPreset`, reps-only sets) now treat such a
   draft worse than before?
4. **No Done for a shared id:** `restStartedBySetID` still names the resting set by id (stored that way); it decides labels and the rest, not what is logged.
   Is there a path left where an id reaches another set's numbers?
5. **Telling the user:** the bar's failure is shown once its picker has gone (`barNotSaved`); a fill that fails is tried again when the row next appears.
6. **Claims:** D107, SPEC, the ticket, comments.

## What to run

Build; `DraftSaveTests`, `SetSuggestionTests`, `SharedIDCardTests`, `PreviousPerformanceTests`, `CardFoldsTests`, `BarbellLoggingTests`,
`SetLoggingTests`, `WorkoutSessionTests`, `WorkoutActivityContentTests`, `ExercisePresetTests`, `UneditedWeightTests`, `SetNumberSourceMigrationTests`,
`StoreFormatGuardTests`, and any you judge affected; the UI classes `GreyPrefillUITests`, `FoldCardUITests`, `LivePrefillUITests`, `BarbellUITests` (UI
behaviour changed). Then inspect the author's results (paths in *Evidence*).

## Report

Write `work-record/gym-logging/reviews/codex-review-02d.md`, in the same form, with a last line that is exactly `Verdict: clear` or
`Verdict: not clear`.
