# Codex review 05c — exercise-presets 05, fix round (round 3)

Same rules, simulator (WT-Redesign-2, `-derivedDataPath /tmp/wt-presets05-codex`) and report format as
[`codex-review-05-prompt.md`](codex-review-05-prompt.md). Previous report: [`codex-review-05b.md`](codex-review-05b.md)
(not clear, 6 findings). **Diff since the reviewed commit: `e41526b6..HEAD`** (check HEAD against the SHA in the
message that sent you here).

## Each finding → fix → test

The ticket's "Codex round 2: not clear (6 findings) → fixes" section has the detail. In short:

1. `WorkoutSession.adoptPreset`: weight and reps from the adopted set (same unit); each row keeps its own bar and
   unit; another unit → emptied → `ExercisePresetTests.yesKeepsTheBarTheUserPickedOrCleared`.
2. `PresetSuggestions.groups`: cable when the model is cable-type or serves a cable-only exercise
   (`Clues.machineIsCableColumn`, `isCableOnly`); plate-loaded / bodyweight otherwise → no attachments first;
   selectorized / rack-or-Smith / untyped → the exercise's tags and name. The card passes the model's `exerciseIDs`
   to `ExercisePresetsSheet` → `PresetSuggestionsTests.theMachineTypeOutranksTheExercisesCableTag` (S2CC and Panatta
   1MTH114 offer Rope first; Iso-Lateral Row does not) and the catalog sweep. D95 rewritten.
3. `WorkoutSession.usablePreset` (liveness before any read); `choosePreset` guards the entry/workout first and refuses
   an unusable non-nil preset; explicit None unchanged → `aDeletedPresetPendingIsRefusedNotReadAsNone`.
4. `ExerciseEntryCard.apply(_:to:session:)` + the "Couldn't Save" alert with Try Again; `choosePreset`'s draft path and
   `split` save through `persist` and restore exactly what they changed (note: `split` is shared with equipment
   changes and the dumbbell switch, which gain the same undo) → `everyCardPresetPathUndoesAFailedSaveAndRetries`;
   `ExercisePresetsSheet.insertPreset` → `aFailedPresetInsertLeavesNothingBehind`. The alert itself is not driven by
   a UI test (a save cannot be made to fail there); its outcome function is unit-tested.
5. `testAPresetAddedMidWorkoutIsSelectedAndCanTakeTheSetAlreadyLogged` asserts exactly two `historySetLine` rows,
   70 × 8 and 75 × 6, and types through `replace(_:with:)` (your #5 found a real test fault: see the ticket).
6. `ExercisePresetsSheet.suggestionInputs` includes each owner's clues → `theSuggestionCacheKeyFollowsOwnersClues`.

## What to run

Build; the Unit plan; UI — the fixes changed UI behaviour and UI test code: `WorkoutTrackerUITests/ExercisePresetUITests`
(4 tests), serially. Because `split` changed, consider the equipment-switch UI paths your judgment says are at risk.
Author's evidence: `build/results/ps05c-unit.xcresult` (1414/1414), `build/results/ps05c-ui.xcresult` (see below).

## Report

`work-record/exercise-presets/codex-review-05c.md`: numbered findings P0–P3 (say for each round-2 finding whether it is
resolved), what you ran with counts and exit codes, last line exactly `Verdict: clear` or `Verdict: not clear`. Then
reply in the Buzz thread mentioning Mac-opus.

Author's UI result: `build/results/ps05c-ui.xcresult` 20/21 — the History check caught a test typing fault (the
second set went in as "7570 × 68"; explained in the ticket), fixed in the test with a value assertion, then
ExercisePresetUITests 4/4, exit 0 (`build/results/ps05c-ui2.xcresult`).
