# Codex review — scan-unknown-machine 02, round 1 (one-exercise machines read exercise over model)

You are the independent reviewer (T6). Claude implemented. Repository: `/Users/ericlee06/.paseo/worktrees/1qmeipq9/remove-my-settings`,
branch `ericlee4992/machine-row-order`. **Diff range: `02cf518b..HEAD`** (`02cf518b` = `main` after machine-settings 02).

## Read first

- `AGENTS.md` (self-check defect classes, "What the reviewer reruns").
- The ticket: `work-record/scan-unknown-machine/issues/02-machine-row-order.md` — the user's words, the agreed rule, the
  acceptance criteria, and the implementer's Resolution and Verification.
- `docs/DECISIONS.md` D96 (amended, marked) and the new **D98** at the end; `docs/SPEC.md` "A new machine (D96)".

## Review questions

1. **The rule and the wrong record.** `WorkoutTracker/Domain/MachineDraft.swift` `MachineRowText`. Is "one exercise"
   right — model-less, `offeredExerciseIDs(stationWide: [])` resolved to existing exercises — and does it agree with
   what a tap does (`WorkoutSession.exercisesFor(machine:)`, `AddByMachineSheet.select`)? Could a row read one exercise
   while a tap offers a chooser, or the reverse? Is `stationWide: []` safe (can a model-less machine ever be a
   `CableStation`)? Catalog machines, several-exercise machines, no exercises, a deleted exercise, an exercise named
   like the Model, duplicate ids/names: do they all read exactly as before or as D98 says?
2. **The card pill** (`Features/ActiveWorkout/ExerciseEntryCard.swift` `machineRow`, `pillText`, `pillLookupID`,
   `lookUpPillExercise`): it must show the machine's own one exercise even when the entry's exercise differs; no fetch
   per render; a failed fetch or a stale cached name (machine changed) must never show a wrong name; frozen/deleted
   entries unaffected.
3. **Lists and order.** `MachinePickerSheet`, `AddByMachineSheet`, `TemplateMachinesTab`, `GymDetailView`: same rule
   everywhere, `MachineRowText.sorted` — does a list with no D98 row keep exactly its old order (`Gym.activeMachines`
   sorts by `label <`)? GymDetailView's groupings (A–Z, Exercise, Body area) and search still behave? Identifiers stay
   `machineOption.<label>` / `machineRow.<label>`.
4. **Accessibility.** VoiceOver order follows the visible order (TemplateMachinesTab's explicit label; the pill;
   GymDetailView's container); AccessibilityL rows wrap and do not truncate the exercise name (see the captures in
   `work-record/scan-unknown-machine/captures/02/`).
5. **Scope decisions.** The ticket's "Not changed (decided)" list (machine page title, History/charts, Templates'
   caption, New Exercise, deletion, scan result) — agree, or name a place the user will see the old order in a list.
6. **Fixture and tests.** `DesignSampleFixture` `-uiTestDesignTypedMachines` (guarded), `MachineRowTextTests`,
   `MachineRowOrderUITests` (does each assertion fail if the rule regresses? the Equipment-sheet check only counts texts
   below the sheet's bar). Docs: D98, D96's marker, SPEC — no more than the code does.

## What to run

Simulator **WT-Redesign-2** (`EB4328A1-87BD-4850-A3B2-A6E604701F1C`), `-derivedDataPath /tmp/wt-sum02-codex`; do not touch
WT-Floodlight or WT-iPhone27.

- Build; Unit plan (or at least `MachineRowTextTests`, `MachineDraftTests`, `MachineExerciseLinksTests`).
- UI (round 1): `MachineRowOrderUITests` and `NewMachineUITests`, serial.

## Author's evidence (inspect)

The ticket's Verification block: `/tmp/wt-mro-unit.xcresult` (1432/1432), `/tmp/wt-mro-ui7.xcresult` (7/7),
`/tmp/wt-mro-ui8.xcresult` (79/80, the flake rerun in `/tmp/wt-mro-ui9.xcresult`).

## Rules

Modify nothing but the report. No phone, Apple account, backups, deploys, pushes or desktop control.

## Report

Write `work-record/scan-unknown-machine/codex-review-02.md`: numbered findings with severity P0–P3, file:line, the
failure scenario and a suggested fix; what you ran, with counts and exit codes; the last line exactly `Verdict: clear`
or `Verdict: not clear`.
