# Codex review — machine updates 03, round 3

Same rules as `work-record/machine-updates/codex-review-03-prompt.md`. Your round 2 report:
`work-record/machine-updates/codex-review-03b.md`. **Diff since the reviewed commit: `3171c8c8..HEAD`.**

1. Same id and name, different body parts → `ExerciseNameOption.options(from:)` (WorkoutTracker/Domain/MachineDraft.swift):
   one option per (id, name), the lowest persistent id kept (`ExerciseByID`'s rule, the row a tap adds); different names under
   one id stay apart. `IdentifyEquipmentSheet.exerciseOptions` and `NewMachineForm.options` use it. Test:
   `MachineDraftTests.rowsSharingAnIDAndANameShowTheRowATapAdds` (both insertion orders × both fetch orders, a second "Press",
   the shared one picked).
2. Evidence wording → the ticket's Evidence and Screens sections.

**Runs due:** build and the affected unit tests (MachineDraft, MachineRowText). No UI behaviour or UI test code changed; the
author's runs: `/tmp/machine-updates/runs/t03-fix2.xcresult` (43/43), `t03-unit3.xcresult` (Unit plan 1499/1499), exit 0. The
author will run the full UI scope once more on the final code after your verdict.

Write `work-record/machine-updates/codex-review-03c.md`, last line exactly `Verdict: clear` or `Verdict: not clear`.
