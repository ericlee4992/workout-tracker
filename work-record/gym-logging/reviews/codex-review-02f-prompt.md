# Codex review — gym logging 02, round 6

Same rules, repository, branch, simulator and derived data as round 1 (`codex-review-02-prompt.md`). **Diff range: `be3195a4..HEAD`** (`be3195a4` is on `main`).
You cleared round 5; GitHub's Tests run on `main` then failed on iOS 27.2. What was found and done: the ticket, *GitHub's run on `main`*.

## The fault and the fix

Before iOS 27.3, `rollback()` of a refused insert empties the entry's links that nobody had read yet, in memory only. `WorkoutSession.saveNewSet` now serves Add Set
and a bar picked when every set is logged: it takes back exactly its own row, without `rollback()`. `applyBar`'s per-set part moved to `stageBar(_:on:)`, meant
to be unchanged. Test: `DraftSaveTests.aRefusedNewSetIsTakenBackAlone`.

**Your simulator is iOS 27.3, which does not have the fault:** a green run there does not show the fix works. The runs that do are GitHub's, in *Evidence*, with their
logs: the new test after the fix on 27.0, 27.1 and 27.2, and before it on 27.0 only (that run stopped at its first failure); the probe shows the fault on all
three.

## Review questions

1. A row taken back leaves `hasChanges` true with nothing to write. Can that hurt anything: the next `saveWhole` or `rollback()`, the card's typing, a Lock Screen
   command, a row still on screen for a moment?
2. Is there another insert that is undone with `rollback()` in a context the screens use, in the whole app?
3. `applyBar`: same behaviour as before for drafts, for a cleared bar, and with every set logged?
4. The ticket's, STATE's and the comments' claims against the code and the logs.

## What to run

Build; `DraftSaveTests`, `SetSuggestionTests`, `BarbellLoggingTests`, `PreviousPerformanceTests`, `WorkoutActivityContentTests` and any you judge affected; your own
probes. No UI rerun is needed unless you find a reason; inspect the author's results (paths in *Evidence*).

## Report

Write `work-record/gym-logging/reviews/codex-review-02f.md`, in the same form, with a last line that is exactly `Verdict: clear` or
`Verdict: not clear`.
