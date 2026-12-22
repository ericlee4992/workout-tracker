# Codex review — machine updates 04, round 2 (fix round)

Same rules, reading and simulator as round 1: `work-record/machine-updates/codex-review-04-prompt.md` — read it first. You are
a **new Codex session** (the round 1 session reached its context limit), so also read the round 1 report:
`work-record/machine-updates/codex-review-04.md`.

Branch `ericlee4992/machine-04-machine-list`. **Diff since the reviewed commit: `72c16d75..HEAD`** (the tip named in the
message that sent you here). The ticket's "Codex round 1" section lists each finding → its fix → its test.

## The fixes to check

1. Hidden search: `onChange` clears in `AddByMachineSheet`, `MachinePickerSheet`, `TemplateMachinesTab` (also on `gymID`),
   `GymDetailView`; prefill needs `!machines.isEmpty && no sections`. Does any path still filter or prefill with text the user
   cannot see? Does clearing on `gymID` ever fire when it should not (the tab recreated on a Machines ⇄ Exercises switch,
   `chooseInitialGym`)?
2. `MachineSearch.singulars` / `typoMatch` (`Domain/MachineList.swift`): plurals never cut a word's own s nor below three
   letters; typos against whole words only. Re-run your own small-list near misses. Any positive the user's words need that
   this lost (the tests keep chets, hammr, nautilis, nautlius, panata, technogim, hamer strength, bakc, rows, presses, curls)?
3. Joined makers in `MachineList.prefill`; the Equipment sheet's `initialExercise: entry.exercise?.name ?? prefill.exercise`.
4. The dumbbell slot under search (`MachinePickerSheet`: counterpart name from the loaded exercises; the fetch-based
   `counterpartRow` is gone — is D51's "disabled while the row is missing" kept?).
5. The D19 note as its own section (`equipmentLockNote`).
6. Gym page `RowNumbers` (`.machine`, `.exercises`, `.lastUseOnly`) — Exercise grouping and A–Z unchanged from before this ticket?
7. Per-evaluation work on the gym page and in the Equipment sheet. `historySignature` stays as it was (one string per finished
   workout) — say if you think that is not acceptable.
8. The scan test and the corrected Evidence; 9. the AccessibilityL capture.

## What to run

Build; the affected unit tests (`MachineListTests`, `CatalogBrowsingTests`, `GymOverviewTests`,
`DumbbellExercisesTests`, `StoreFormatGuardTests`). UI (the fixes change UI
behaviour): `MachineListUITests` (all, including the three new tests and the captures), `DumbbellCounterpartUITests`,
`FloodlightScanUITests/testEditingTheScannedModelSavesItAsTypedWithoutTheLink`. WT-Redesign-2, `-derivedDataPath
/tmp/wt-04-codex`. Inspect the author's `/tmp/machine-updates/runs/t04-unit2.xcresult` (Unit plan) and
`/tmp/machine-updates/runs/t04-ui2.xcresult` (the whole UI scope again on this code, selection in
`/tmp/machine-updates/runs/t04-ui-selection-final.txt`), and the ticket's final Evidence block.

## Report

`work-record/machine-updates/codex-review-04b.md`, same format; last line exactly `Verdict: clear` or `Verdict: not clear`.
