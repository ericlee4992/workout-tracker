# Codex review — machine updates 06, round 3

Same rules, reading list, simulator and report format as `work-record/machine-updates/codex-review-06-prompt.md`.
Your round 2 report: `work-record/machine-updates/codex-review-06b.md` (7 findings).

**Diff since you reviewed: `7280652f..594b8d3b`** (later commits: records only). Each finding → its fix → its regression
test: the ticket's section "Codex round 2 — not clear" in `work-record/machine-updates/issues/06-recognise-machine.md`.

Check each fix closes its finding without opening another, especially `MachineRecognition.logNew` (#1, #5),
`contradicts`/`makerIdentity` (#2 — could the maker list now block or allow something wrongly?), `Request.ambiguousIDs`
(#3), the notes' lifecycle (`ScanMatchNotes.keepOnly`, `WorkoutHeartRateCoordinator.monitor(for:)`, `WorkoutStartFlow.startNew`,
`WorkoutActivityCommands`, the screen's `onAppear`) (#6), and the measuring tool (#4, #7).

**What to run:** build; the affected unit suites (`MachineRecognitionTests`, `MachineRecognitionStoreTests`,
`MachineRecognitionMeasurementScoringTests`, `PhotoTextTests`, `WorkoutSessionTests`, `CardFoldsTests` and any you judge
affected); `MachineRecognitionUITests` (its fixture and a test changed). **Run nothing until
`/tmp/machine-updates/runs/t06-scope.done` exists** (my scope run on `594b8d3b`); then inspect its results too
(`t06-scope-unit.xcresult`, `t06-scope-ui.xcresult`, `t06-scope-ui2.xcresult`).

Write `work-record/machine-updates/codex-review-06c.md`, last line exactly `Verdict: clear` or `Verdict: not clear`.
