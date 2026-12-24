# Codex review — gym logging 02, round 2

Same rules, repository, branch, simulator and derived data as round 1 (`codex-review-02-prompt.md`). **Diff range: `5cb46d15..HEAD`.** Your
round 1 report is `codex-review-02.md`; what was done about each finding is in the ticket, *Codex round 1*, and D107 is rewritten.

## The change of approach

Which boxes are suggestions is no longer worked out from equal values. `prefilledAt` marks a set whose numbers are all suggestions; once a box
is typed in, `SetBoxNotes` (`Domain/SetSuggestion.swift`) records which boxes are the user's and what the other still suggests. The notes are in
`CardFolds` and, for a relaunch, in UserDefaults (`SetBoxNotesStore`), written by the coordinator.

## Review questions

1. **Findings 1–7:** is each closed, on every path, and would its tests fail without the fix?
2. **The notes.** When they are written against the store (typed but not saved, a failed save, the app killed between the two); read by the row,
   the Lock Screen's fill and a cold launch; dropped on finish, discard, another workout. Can a stale or missing note log, hide or replace a
   number the user did not mean? Is anything in them that should not be in UserDefaults?
3. **`PersistentIdentifier`** read back from JSON equals the row's but hashes differently, so `SetBoxNotesByRow` searches by equality. Any place
   left that hashes a restored one?
4. **`applyBar` and `clearObsoletePrefill`:** do they ever empty a number the user typed, or one carried from today's logged set (B1)?
5. **One deliberate difference from your finding 1:** after a machine or preset change, reps nobody typed beside a typed weight stay grey, spoken
   "suggested", not turned into text. Reasons in the ticket. Is it wrong anywhere?
6. **Claims:** D107, the ticket, comments in `CardFolds.swift` and the coordinator.

## What to run

Build; `SetSuggestionTests`, `PreviousPerformanceTests`, `CardFoldsTests`, `BarbellLoggingTests`, `WorkoutActivityContentTests`, `ExercisePresetTests`,
`UneditedWeightTests`, and any you judge affected; the UI classes `GreyPrefillUITests`, `FoldCardUITests`, `LivePrefillUITests`, `BarbellUITests` (UI
behaviour changed). Then inspect the author's results (paths in *Evidence*).

## Report

Write `work-record/gym-logging/reviews/codex-review-02b.md`, in the same form, with a last line that is exactly `Verdict: clear` or
`Verdict: not clear`.
