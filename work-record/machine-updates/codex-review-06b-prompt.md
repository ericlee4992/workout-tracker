# Codex review — machine updates 06, round 2

Same rules, reading list, simulator and report format as `work-record/machine-updates/codex-review-06-prompt.md`.
Your round 1 report: `work-record/machine-updates/codex-review-06.md` (13 findings).

**Diff since you reviewed: `537ce677..7280652f`** (`8d0e0158` was the scope-run evidence only). Each finding → its fix →
its regression test is in the ticket, section "Codex round 1 — not clear": `work-record/machine-updates/issues/06-recognise-machine.md`.

Please check each fix closes its finding without opening another, especially:
- #1/#2/#3/#11 in `Domain/MachineRecognition.swift` — could the stricter rule now let something through elsewhere (the
  maker list from the catalog; `isOnlyFit` with numbers removed; `Reply.read`'s downgrade)?
- #4 `MachineRecognition.logNew` / `workoutStillHolds` and `IdentifyEquipmentSheet.commit` (the first attempt vs Try Again).
- #6/#7 `ScanMatchNotes.prune`/`clear`, `ActiveWorkoutView` (`scanNoteSignature`, `notThisOne`, the new `ScanWiring`
  modifier that now holds Add Exercise, Scan Machine and the alert), `WorkoutSession.deleteEntryExactly` (is rolling back
  safe once everything else pending was saved?).
- #8–#10 the measuring tool.

**What to run:** build; the affected unit suites (`MachineRecognitionTests`, `MachineRecognitionStoreTests`,
`MachineRecognitionMeasurementScoringTests`, `PhotoTextTests`, `WorkoutSessionTests`, `CardFoldsTests` and any you judge
affected); `cd server && npm test`; and, since the fixes changed UI code (the workout screen's wiring, the consent test),
`MachineRecognitionUITests`. **Run nothing until `/tmp/machine-updates/runs/t06-scope.done` exists** (my scope run on
`7280652f` is going); then also inspect its results (`t06-scope-unit.xcresult`, `t06-scope-ui.xcresult`,
`t06-scope-ui2.xcresult` in `/tmp/machine-updates/runs/`).

Write `work-record/machine-updates/codex-review-06b.md`, last line exactly `Verdict: clear` or `Verdict: not clear`.
