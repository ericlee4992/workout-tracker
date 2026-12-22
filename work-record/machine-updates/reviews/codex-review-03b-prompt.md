# Codex review — machine updates 03, round 2

Same rules as `work-record/machine-updates/codex-review-03-prompt.md`. Your round 1 report:
`work-record/machine-updates/codex-review-03.md`. **Diff since the reviewed commit: `ecfb3cd3..HEAD`.**

Each finding → its fix → its test (the ticket's "Codex round 1" section says the same):

1. Retyped shared name brought the old pick back → `MachineDraft.rename` (WorkoutTracker/Domain/MachineDraft.swift) drops
   `chosenID` when the comparable name changes; `nameBinding` types through it. Test:
   `MachineDraftTests.aRetypedSharedNameAsksAgainButACosmeticEditKeepsThePick`.
2. Body part by id alone → `MachineDraft.matchedOption` (id + name, `match`'s order) for the tag; the chooser's chips the same
   way; `match` counts one id once (two options, one id, one name → `.existing`); `closeNames` one chip per id. Test:
   `MachineDraftTests.aSharedIDShowsTheTypedNamesOwnBodyPart` (both orders).
3. Rows under 44 pt at small text → `rowHeight = max(44, scaledRowHeight)` in `MachineDraftFields`. No on-screen test at the small
   sizes (stated in the ticket's Not verified).
4. Retake while typing at AX / locked hero text → `canRetake` in `ScanResultStep` for both places; locked, `heroDetail` is the gym
   only. Tests: `NewMachineUITests.testRetakeIsHiddenWhileTypingAtAccessibilitySize`, `testLockedAnswersOfferNoRetake` (new
   test-only flag `-uiTestTerraHandBackFails` in `IdentifyEquipmentSheet.commit`, under `TerraAccess.fixture`).
5. Stale dark captures, AX never reached Retake → the capture test checks Add exercise at six (off, "Up to 6"; ✕ frees a place;
   a new line fills it), scrolls to Retake at AX; all 28 captures replaced from the final run.

**Runs due:** build and the affected unit tests; the fix changed UI behaviour and UI test code, so rerun
`NewMachineUITests` (16). The author's final runs, to inspect: Unit plan 1498/1498 exit 0
(`/tmp/machine-updates/runs/t03-unit2.xcresult`), UI scope 64/64 exit 0 (`/tmp/machine-updates/runs/t03-ui2.xcresult`), both on
`d0d40ebb`.

Write `work-record/machine-updates/codex-review-03b.md`, last line exactly `Verdict: clear` or `Verdict: not clear`.
