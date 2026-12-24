# Codex review — gym logging 02, round 5

Same rules, repository, branch, simulator and derived data as round 1 (`codex-review-02-prompt.md`). **Diff range: `567908d9..HEAD`.** Your round 4
report is `codex-review-02d.md`; what was done is in the ticket, *Codex round 4*, with the red run on the code you reviewed.

## Findings and fixes (`Domain/PreviousPerformance.swift`)

| # | Fix | Tests |
|---|---|---|
| 1 | one rule, `follow`, for `updatingDrafts`, `applyPrefill` and `clearObsoletePrefill`; a draft with unknown sources takes last time's set for its new type or place, or is emptied when the picked bar cannot carry it, in the deletion's save. `updatingDrafts` now asks whether type or place changed, not whether the history value did | `DraftSaveTests.anOlderDraftFollowsItsPlaceInTheSameSave`, `numbersWhoseHistoryIsGoneGoWithTheType` |
| 2 | D107 gives the matching-history and the no-history case; behaviour unchanged | `SetNumberSourceMigrationTests.anOldGreyDraftTakesLastTimesWarmupOrKeepsItsNumbers` (Build24 fixture) |
| 3 | `applyPrefill` writes nothing when the draft already holds the value, unit, bar and `.lastTime` sources (`holds`) | `DraftSaveTests.theRowsOnScreenDoNotSaveAgain` (rendered card, `ModelContext.didSave`) |

## Review questions

1. Is there a state left in which the staged edit and the row's refresh disagree about the same draft: any source, a bar picked or not, another unit, reps
   only, a logged sibling or none, history changed or deleted since the fill?
2. Can `holds` skip a write that is needed (equal totals with another bar, unit or source; an older build's draft)?
3. D107, the ticket and the comments against the code.

## What to run

Build; `DraftSaveTests`, `SetSuggestionTests`, `SetNumberSourceMigrationTests`, `PreviousPerformanceTests`, `CardFoldsTests`, `BarbellLoggingTests`,
`WorkoutActivityContentTests`, `ExercisePresetTests`, `SharedIDCardTests`, and any you judge affected; your own probes of finding 1. `GreyPrefillUITests` once
(the row's refresh changed). Then inspect the author's results (paths in *Evidence*).

## Report

Write `work-record/gym-logging/reviews/codex-review-02e.md`, in the same form, with a last line that is exactly `Verdict: clear` or
`Verdict: not clear`.
