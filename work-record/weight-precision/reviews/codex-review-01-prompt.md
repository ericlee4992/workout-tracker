# Codex review — weight precision 01, round 1

Implementer: Claude. Reviewer: you (Codex), independently (T6). Repository:
`/Users/ericlee06/orca/workspaces/Health App/gym-logging`. Branch `ericlee4992/gym-02-grey-prefill`.
**Diff range: `6b415cb7..HEAD`** (the tip named in the message that sent you here). No stored-format change. Gym logging 02 (grey
suggestions) will be built on this and is not in the diff.

## Read first

- `AGENTS.md` (the self-check list and "What the reviewer reruns").
- The ticket `work-record/weight-precision/issues/01-keep-unedited-weights.md`; `docs/DECISIONS.md` D11, D23, D25, D36, D39, D40, D47,
  D52, D100.

## Review questions

1. **Typed or not** (`Domain/SetBoxText.swift`, `Features/ActiveWorkout/LiveSetRow.swift`). Only the text field's binding calls `type`.
   Can typed text be lost (a bar, unit, machine, preset or type change while the keyboard is up; a failed save; Done on the Lock Screen;
   the row rebuilt), or untouched text be saved? Can `showStoredValues` overwrite an edit?
2. **The check** (`LiveSetRow.toggleCompletion`, `WorkoutSession.isLoggable(_:typedWeight:typedReps:loadType:)`). Can it be live on
   something the store refuses, or dead on something loggable? A set whose bar is heavier than its total.
3. **`prefilledAt` is cleared by completing and by the unit switch** (`WorkoutSession`). Every reader of `prefilledAt`: does anything
   now keep, empty or refill a set differently from before, other than what the ticket says? A failed completion rolled back.
4. **History** (`HistoryEditing.SetDraft`, `EditLoggedSetSheet.swift`). The deleted-record guards, a new set, the badge's "changed"
   test, the bar's provenance, and the kept weight of a set whose type shows no weight box: right, or can it hide something?
5. **The other boxes** in the ticket's table: is one missing or judged wrongly? `PlannedCardio.distanceFormat` while typing.
6. **Tests.** Would each new test fail without its change?

## What to run

Build; `UneditedWeightTests`, `PreviousPerformanceTests`, `SetLoggingTests`, `CardFoldsTests`, `HistoryEditingTests`,
`BarbellLoggingTests`, `GoalSetupTests` and any you judge affected; UI: `LivePrefillUITests`, `HistoryEditingUITests`,
`BarbellUITests`. Use **WT-Redesign-2** (`EB4328A1-87BD-4850-A3B2-A6E604701F1C`) with `-derivedDataPath /tmp/wt-gym02-codex`; at most two
UI workers. The author runs nothing heavy meanwhile. Then inspect the author's results (paths in the ticket's *Evidence*).

## Rules

Modify nothing but the report. No phone, Apple account, backups, deploys or desktop control.

## Report

Write `work-record/weight-precision/reviews/codex-review-01.md`: numbered findings with severity P0–P3, file:line, the failure scenario
and a suggested fix; what you ran, with counts and exit codes; a last line that is exactly `Verdict: clear` or `Verdict: not clear`.
