# Codex review — machine updates 04, round 3 (fix round)

Same rules as `work-record/machine-updates/codex-review-04-prompt.md`; round 2's report is
`work-record/machine-updates/codex-review-04b.md`. **Diff since the reviewed commit: `f9ca8d48..HEAD`.** The ticket's
"Codex round 2" section lists finding → fix → test:

1. `WorkoutSession.switchToDumbbellCounterpart` resolves the target through `ExerciseByID`; test
   `DumbbellExercisesTests.aSharedCounterpartIdSwitchesToTheRowTheSheetNames` (both name orders).
2. `MachineSearch.matches`: an inferred singular only as a whole word or joined pair; tests in
   `MachineListTests.inASmallListAFallbackNeverFindsAnUnrelatedMachine` (Legend 1100 Chest Press + "legs", Gym80 5226 Half Rack
   Platform + "plates").
3. `MachineListUITests.testDeletingTheLastMachineWhileSearchingClearsTheSearch` strengthened as you suggested.

Run: build; `MachineListTests`, `DumbbellExercisesTests`; UI (the test code changed): the strengthened deletion test and
`DumbbellCounterpartUITests`. Inspect the author's `/tmp/machine-updates/runs/t04-unit3.xcresult` (Unit plan) and
`/tmp/machine-updates/runs/t04-ui3.xcresult` (MachineListUITests + DumbbellCounterpartUITests).

Report: `work-record/machine-updates/codex-review-04c.md`, same format; last line exactly `Verdict: clear` or
`Verdict: not clear`.
