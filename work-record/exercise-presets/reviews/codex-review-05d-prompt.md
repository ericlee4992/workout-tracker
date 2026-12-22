# Codex review 05d — exercise-presets 05, fix round (round 4)

Same rules, simulator (WT-Redesign-2, `-derivedDataPath /tmp/wt-presets05-codex`) and report format as
[`codex-review-05-prompt.md`](codex-review-05-prompt.md). Previous report: [`codex-review-05c.md`](codex-review-05c.md)
(not clear, 5 findings). **Diff since the reviewed commit: `a7b4ead6..HEAD`** (check HEAD against the SHA in the
message that sent you here).

## Each finding → fix → test

The ticket's "Codex round 3: not clear (5 findings) → fixes" section has the detail. In short:

1. `WorkoutSession.adoptPreset`: the adopted weight is carried only when it fits the row's bar; else the row is left
   empty. `WorkoutSession.isLoggable(_:)` refuses a total lighter than its bar (so `toggleCompletion` throws
   `setNotLoggable`) → `ExercisePresetTests.yesNeverLeavesATotalLighterThanTheRowsBar`. Please check that the
   `isLoggable` change cannot refuse a legitimate set elsewhere (bar mode always stores the total, D39).
2. `choosePreset` compares with the entry's filed selection (snapshot once frozen); the card shows its chip row (None)
   while a deleted preset is selected → `noneStillWorksAfterTheActivePresetIsDeleted`.
3. `PresetSuggestions.groups`: an exercise tagged only bodyweight / Smith / barbell / dumbbell ignores the station's
   cable flag → `PresetSuggestionsTests.aStationsFixedPartsAreNotCables` (MotionCage MC-7001, H-8, Mi7SMITH) and the
   catalog sweep.
4. `AdoptQuestion` + `PresetChange.adopt(_:confirmedSetIDs:)`; `adoptPreset(_:forLoggedSetsOf:confirmedSetIDs:)` returns
   false on a mismatch → `.refused` → the card asks again; Try Again on a choice goes through `choose` →
   `yesCoversOnlyTheSetsTheQuestionNamed`.
5. `testAPresetAddedMidWorkoutIsSelectedAndCanTakeTheSetAlreadyLogged` compares each History row's first two parts
   whole: `["Set 1, 70 lb × 8", "Set 2, 75 lb × 6"]`.

The evidence miscount you corrected (`ps05c-ui.xcresult` is 21/24, not 20/21) is corrected in the ticket.

## What to run

Build; the Unit plan; UI (fixes changed UI behaviour and UI test code): `WorkoutTrackerUITests/ExercisePresetUITests`
(4 tests), serially. Author's evidence: `build/results/ps05d-unit.xcresult` (1418/1418), `build/results/ps05d-ui.xcresult`
(below).

## Report

`work-record/exercise-presets/codex-review-05d.md`: numbered findings P0–P3 (say for each round-3 finding whether it is
resolved), what you ran with counts and exit codes, last line exactly `Verdict: clear` or `Verdict: not clear`. Then
reply in the Buzz thread mentioning Mac-opus.

Author's UI result: UI serial: `build/results/ps05d-ui.xcresult` **24/25** (read with `xcresulttool`): ExercisePresetUITests 4/4 (the
exact History rows pass), Exercises presets, FoldCard, MySettings all pass; the one failure is
`DumbbellCounterpartUITests/testBenchPressOffersDumbbellBenchPressInsteadOfTheTag` — "Simulator device failed to launch
com.example.workouttracker" (no assertion reached); rerun alone 1/1, exit 0 (`build/results/ps05d-ui2.xcresult`).
