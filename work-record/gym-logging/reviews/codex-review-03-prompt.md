# Codex review — gym logging 03, round 1

Implementer: Claude. Reviewer: you (Codex), independently (T6). Repository:
`/Users/ericlee06/orca/workspaces/Health App/gym-logging`. Branch `ericlee4992/gym-03-plates-per-side`.
**Diff range: `83766c36..HEAD`** (the tip named in the message that sent you here). **It changes the stored format** (one additive optional,
`SetRecord.weightEntry`) and what a typed number means: 45 is logged as 90. **A set logged at half or double what was lifted, or an old set
changed or read as one side, is the worst outcome. Look hardest there.**

## Read first

- `AGENTS.md` (the self-check list and "What the reviewer reruns").
- The ticket `work-record/gym-logging/issues/03-plates-per-side.md` with the user's decisions, and `docs/DECISIONS.md` **D108**; D11, D23, D25, D39, D40, D96, D107.

## Review questions

1. **The number logged is the number shown, times two or not.** Every path to a completed set: the check, typed and unsaved text, Done on the Lock Screen, a grey
   suggestion, an odd total (47.5), the unit switch, the switch tapped while typing (`ExerciseEntryCard.chooseWeightEntry`,
   `LiveSetRow`, `WorkoutSession.commitPerSide` / `total(fromTyped:)`, `SetRecord.weightReading`). Can a row show one meaning and save the other?
2. **Old sets** (`PlateLoading.settle`, `isOldSuggestion`, `PerformanceHistory.offered`). Is an unlabelled number ever suggested, halved, labelled while logged, or
   changed? Also drafts of a workout open when the app is updated, and a logged one un-completed.
3. **Which way a card reads** (`PlateLoading.current`, `lastUsed`, `equipmentChanged`): new card, Add Set, split, preset, another machine, a category edited
   mid-workout in either direction, a deleted machine, a relaunch. Right machine and exercise; no way left on a set where it is not offered.
4. **Saves.** Changes land whole or not at all; new rows go through `saveNewSet` (iOS before 27.3, 02's *GitHub's run*). Does a row's own load
   (`settleWeightEntry`) write when there is nothing to do, or fetch per row or per render?
5. **Stored format.** Additive; `StoreFormatGuardTests` (the user's approval is quoted there), `SetNumberSourceMigrationTests` on build 24's store, the raw values pinned.
6. **Exports.** JSON v20 and the CSV column after the cardio columns; strength and cardio rows both 52 wide; an old file still decodes.
7. **Screens.** `work-record/gym-logging/captures/03/final-*.png`. AccessibilityL, VoiceOver labels and values, a logged one-side row under a WEIGHT header.
8. **Tests and claims.** Would each new test fail without its change? The sample now logs plate-loaded sets as totals (`DesignSampleFixture`): does any existing UI test
   lose what it proved? D108, SPEC, README, the ticket, doc comments.

## What to run

Per AGENTS.md: build; the affected unit tests (`WeightEntryTests`, `BarbellLoggingTests`, `SetSuggestionTests`, `DraftSaveTests`, `StoreFormatGuardTests`,
`SetNumberSourceMigrationTests`, `ExportTests`, `CardioExportTests`, `WorkoutActivityContentTests`, and any you judge affected); the UI classes `PlatesPerSideUITests`,
`GreyPrefillUITests`, `BarbellUITests`. Use **WT-Redesign-2** (`EB4328A1-87BD-4850-A3B2-A6E604701F1C`) with `-derivedDataPath /tmp/wt-gym03-codex`; at most
two UI workers. The author runs nothing heavy meanwhile. Then inspect the author's results (paths in the ticket's *Evidence*).

## Rules

Modify nothing but the report. No phone, Apple account, backups, deploys, OpenAI calls or desktop control.

## Report

Write `work-record/gym-logging/reviews/codex-review-03.md`: numbered findings with severity P0–P3, file:line, the failure scenario and a
suggested fix; what you ran, with counts and exit codes; a last line that is exactly `Verdict: clear` or `Verdict: not clear`.
