# Codex review — scan-unknown-machine 02, round 2 (fix round)

Same rules, simulator (WT-Redesign-2), derived-data path and report format as
`work-record/scan-unknown-machine/codex-review-02-prompt.md`. Your round-1 report: `work-record/scan-unknown-machine/codex-review-02.md`.

**Diff since the reviewed commit: `5d39ea73..HEAD`.** Each finding → its fix → its test is in the ticket's
"Codex round 1" section (`work-record/scan-unknown-machine/issues/02-machine-row-order.md`), with the author's evidence
after it. In short:

1. P2 dangling id → `EquipmentPill` (`Features/ActiveWorkout/ExerciseEntryCard.swift`, end of file) queries the
   machine's offered ids and applies `MachineRowText.make`; `singleOfferedID` removed. Test `aDanglingIDDoesNotMakeASecondExercise`.
2. P2 stale name → no cache; the pill's `@Query` observes exercises. UI test `testSwitchingTheMachineRereadsThePill`.
   Your hosted card probe (rename, then switch) is the check I could not write as a UI test — please rerun it.
3. P2 rows sharing an id → `ExerciseByID` (`Domain/MachineDraft.swift`) in the four lists, the pill and
   `WorkoutSession.exercisesFor`. Test `rowsSharingAnIDResolveTheSameWay` (both orders).
4. P2 same-label order → `MachineRowText.sorted` ties by incoming index. Test `sameNamedMachinesKeepTheirOrder`.
5. P3 fixture gate → `launchVariants && typedMachinesIsEnabled` (`DesignSampleFixture.swift`); no test (launch args).
6. P3 AXL Equipment captures → the capture's framing loop + assertions; retaken `captures/02/` (`sum02-equipment-more-*`,
   new `sum02-equipment-nautilus-*`).

**Runs due:** build; Unit plan (or `MachineRowTextTests`, `MachineDraftTests`, `MachineExerciseLinksTests`,
`WorkoutSession`-related suites); UI — `MachineRowOrderUITests` and `NewMachineUITests` (UI code changed), serial; your
probes for 1–4.

Write `work-record/scan-unknown-machine/codex-review-02b.md`, last line exactly `Verdict: clear` or `Verdict: not clear`.
