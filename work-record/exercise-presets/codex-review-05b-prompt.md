# Codex review 05b — exercise-presets 05, fix round (round 2)

Same rules, simulator (WT-Redesign-2, `-derivedDataPath /tmp/wt-presets05-codex`) and report format as
[`codex-review-05-prompt.md`](codex-review-05-prompt.md). Previous report: [`codex-review-05.md`](codex-review-05.md)
(not clear, 10 findings). **Diff since the reviewed commit: `44928712..HEAD`** (check HEAD against the SHA in the
message that sent you here).

## Each finding → fix → test

The ticket's "Codex round 1: not clear (10 findings) → fixes" section lists them one by one. In short:

1. `WorkoutSession.acceptsPresetChange` guards `choosePreset`, `asksToAdoptLoggedSets` and the card's sheet dismissal
   → `ExercisePresetTests.aPresetChoiceAfterFinishChangesNothing`.
2. `PresetSuggestions.groups`: the machine type outranks the exercise's tags (cable → attachments; selectorized /
   plate-loaded / bodyweight → none first; rack-or-Smith or untyped → tags and name; a free-weight tag decides with no
   machine) → `PresetSuggestionsTests.theMachineTypeOutranksTheExercisesCableTag` (the bundled Iso-Lateral Row) and the
   catalog sweep's new fixed-handle assertion. Question for you: is treating **selectorized** as fixed-handle right
   (91 selectorized Lat Pulldown and 52 Seated Row models)? Attachments stay one tap away under More.
3. `ExercisePresetsSheet`: More stays collapsed until tapped → `ExercisePresetUITests.testMoreStaysClosedWhenNothingFitsFirst`.
4. `adoptPreset` re-seeds untouched inherited drafts from the adopted entry's last completed set; typed drafts kept →
   `yesFilesTheSetsAlreadyLoggedUnderTheNewPreset` (expects the carry kept),
   `yesReseedsHistoryPrefilledDraftsFromTheAdoptedSetsAndKeepsTypedOnes`.
5. Plurals ("flies", "-ches"), "rear delt" / "reverse fly" / "pec fly", recognised leg movements suppress handles →
   `pluralsAliasesAndMissingMetadata`.
6. `testAPresetAddedMidWorkoutIsSelectedAndCanTakeTheSetAlreadyLogged` now checks the carried row after Yes, logs a
   different second set (75 × 6) under the preset and finds it in History.
7. `docs/SPEC.md` (Presets bullet) and D95's Cancel / late-choice wording.
8. `adoptPreset` saves through `persist`, restores exactly what it changed and rethrows →
   `aFailedSaveUndoesTheAdoption`; the sheet's `add(named:)` completes the handoff only after a successful save, deletes
   its own insert on failure and shows an error line.
9. `WrapLayout` offers an oversized child the row's width; `Chip(wrapsTitle:)` on the card's preset chips at
   accessibility sizes; `ExercisesSelectChip` labels wrap → captures `captures/05/ask-long-name-axl.png`,
   `card-long-name-axl.png`. `WrapLayout` is shared (NewExerciseSheet chips, others): check nothing that used to fit
   changes.
10. The sheet caches offers (`cachedOffers`, recomputed on `suggestionInputs`); `suggest` uses a key set and
    per-clues group cache → `manyNamesElsewhereStayCheap`.

## What to run

Build; the unit tests (Unit plan); UI — the fixes changed UI behaviour and UI test code, so
`WorkoutTrackerUITests/ExercisePresetUITests` (4 tests), serially. Author's evidence: `build/results/ps05b-unit.xcresult`
(1409/1409), `ps05b-ui.xcresult` + `ps05b-ui2.xcresult` (the History-count assertion, explained in the ticket),
`ps05b-adjacent.xcresult` (FoldCard, MySettings, Exercises presets: 20/20, exit 0).

## Report

`work-record/exercise-presets/codex-review-05b.md`, numbered findings P0–P3 (say for each round-1 finding whether it is
resolved), what you ran with counts and exit codes, last line exactly `Verdict: clear` or `Verdict: not clear`. Then
reply in the Buzz thread mentioning Mac-opus.
