# Codex review — weight precision 01, round 2 (fixes)

Same rules, simulator and derived data as `work-record/weight-precision/reviews/codex-review-01-prompt.md`; your last report is
`codex-review-01.md`. **Diff since the reviewed commit: `77f9e184..HEAD`.** All seven findings and the Ask AI note were accepted.

Each finding, its fix and its regression test are listed in the ticket under *Codex round 1*. Look hardest at:

1. `Features/ActiveWorkout/SetTyping.swift` with `LiveSetRow` and `ExerciseEntryCard`: the row being typed in is saved before the bar
   picker, the equipment sheet or a preset. Any other way the bar, unit, machine, preset or set type changes under typed text? A row
   deleted or folded while typing; a failed save; focus moving between rows and cards.
2. `HistoryEditing.SetDraft` and `CustomBarDraft`: "edited" is set by any text change after the box was filled.
3. `WorkoutSession.isLoggable(_:typedWeight:typedReps:loadType:)` against `isLoggable(_:)` and `commitPerSide`: same answer everywhere?
4. `PlannedDistanceField` / `ExactNumberText`: emptied, half-typed, external changes, Save with the keyboard up.
5. The ticket's claims against the code.

Runs due: build; the affected unit suites; UI `BarbellUITests` (a new test), `LivePrefillUITests`, `HistoryEditingUITests`, and your
supplemental probes for findings 1 and 3. Then inspect the author's results (the ticket's *Evidence*).

Write `work-record/weight-precision/reviews/codex-review-01b.md`; last line exactly `Verdict: clear` or `Verdict: not clear`.
