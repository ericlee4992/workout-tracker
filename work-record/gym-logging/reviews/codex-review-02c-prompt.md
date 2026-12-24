# Codex review — gym logging 02, round 3

Same rules, repository, branch, simulator and derived data as round 1 (`codex-review-02-prompt.md`). **Diff range: `bea4706e..HEAD`.** Your
round 2 report is `codex-review-02b.md`; what was done about each finding is in the ticket, *Codex round 2*, and D107 is rewritten.

## The change of approach

**The user approved a stored-format change on 2026-12-24** (the ticket and spec had ruled it out): `SetRecord.weightSource` and `repsSource`, optional,
say where each number of a draft came from: the user's own, last time's, the set before's, or other. They are written in the same save as the
number. `SetBoxNotes`, `SetBoxNotesByRow`, `SetBoxNotesStore`, the UserDefaults key and `CardFolds`' edited-set memory are gone.

## Review questions

1. **Findings 1–5:** is each closed, on every path, and would its tests fail without the fix? Red evidence on `bea4706e` is in the ticket.
2. **The rules** (`Domain/SetSuggestion.swift`, `PerformanceHistory.canPrefill`, `clearObsoletePrefill`, `updatingDrafts`): is there a path that writes a
   number without its source, or a source without its number; that leaves one behind on a logged set; or that restores one but not the other
   after a failed save (`DraftValues`)? Can a number the user typed or emptied be replaced, or one nobody typed pass as theirs?
3. **`updatingDrafts`** (a type change, a delete): the right place for every draft, folded and off-screen ones, typed boxes, picked bars, a logged
   set in the card, two sets sharing an id. It saves twice (the change, then the drafts): is the state between the two safe? The card and row
   first save what is still being typed (`SetTyping.flush`).
4. **Stored format:** additive only; `Fixtures/Build24.store` really build 24's (`8889ed13`) with grey drafts; the safety copy; the pinned fingerprint and
   raw values; drafts from an older build (no source: grey, "suggested", never cleared as last time's). Leaving both fields out of the exports, as
   `prefilledAt` is, with the reason in D107.
5. **Rows by `persistentModelID`:** every path that makes a set saves it before its row can show, so the identity does not change under a row.
   Left by id on purpose: the New best marks (`badges`), which only mark and are shared with History, the receipt and the charts.
6. **Two decisions to judge** (ticket, *Decided here*): a planned set made a warmup and back below a logged set stays empty (B1); an older build's
   grey draft is never cleared.
7. **Claims:** D107, SPEC's `SetRecord` line, the ticket, the spec's table, ticket 03, STATE (Gate S for build 25), comments.

## What to run

Build; `StoreFormatGuardTests`, `SetNumberSourceMigrationTests`, `MachinePhotoMigrationTests`, `SetSuggestionTests`, `SharedIDCardTests`,
`PreviousPerformanceTests`, `CardFoldsTests`, `BarbellLoggingTests`, `SetLoggingTests`, `WorkoutActivityContentTests`, `ExercisePresetTests`,
`UneditedWeightTests`, and any you judge affected; the UI classes `GreyPrefillUITests`, `FoldCardUITests`, `LivePrefillUITests`, `BarbellUITests` (UI
behaviour changed). Then inspect the author's results (paths in *Evidence*).

## Report

Write `work-record/gym-logging/reviews/codex-review-02c.md`, in the same form, with a last line that is exactly `Verdict: clear` or
`Verdict: not clear`.
