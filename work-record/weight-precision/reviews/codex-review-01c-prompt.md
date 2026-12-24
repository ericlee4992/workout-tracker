# Codex review — weight precision 01, round 3 (fixes)

Same rules, simulator and derived data as `work-record/weight-precision/reviews/codex-review-01-prompt.md`; your last report is
`codex-review-01b.md`. **Diff since the reviewed commit: `592bde44..HEAD`.** Both findings were accepted; each fix and its tests are in
the ticket under *Codex round 2*.

Look hardest at:

1. `PlannedCardioDraft` and `TemplateEditorSheet`: Save, Cancel's "Discard changes?", the toggle and the units all read the same text.
2. `WorkoutSession.saveValues`: what it puts back after a failed save, and what it leaves alone.
3. `SetTyping` with `LiveSetRow` and `ExerciseEntryCard`: a failed number is kept, reported, and holds back the bar, equipment, preset
   and fold until saved or discarded; two rows; a row deleted meanwhile; a retry that fails again.
4. The ticket's claims against the code. `CardioPlanEditor` has no caller and is as on `main`.

Runs due: build; the affected unit suites; UI `FloodlightWorkoutTabUITests` (a new test) and `BarbellUITests`, with your keyboard-open
distance probes and the failed-save check. Then inspect the author's results (the ticket's *Evidence*).

Write `work-record/weight-precision/reviews/codex-review-01c.md`; last line exactly `Verdict: clear` or `Verdict: not clear`.
