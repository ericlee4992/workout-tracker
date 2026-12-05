# Codex review — machine-settings 02, round 1 (remove My Settings and its stored notes)

You are the independent reviewer (T6). Claude implemented. Repository: `/Users/ericlee06/.paseo/worktrees/1qmeipq9/remove-my-settings`,
branch `ericlee4992/remove-my-settings`. **Diff range: `51914314..HEAD`** (the ticket commit `bc7bbe97` is inside it;
review everything after it, and the ticket text for the acceptance criteria).

## Read first

- `AGENTS.md` (delete rules, self-check defect classes, "What the reviewer reruns").
- The ticket: `work-record/machine-settings/issues/02-remove-my-settings.md` (acceptance criteria + Resolution notes).
- `docs/DECISIONS.md` D91 (now marked reopened) and the new **D97** at the end; `docs/SPEC.md` machine section and data
  model; `docs/DEVELOPMENT.md` → "When a backup is required" (Gate S) and the safety copy (N1).

## The change in one line

The user chose to delete My Settings entirely, notes included, knowing it changes the stored format (Gate S) and loses
saved notes. `MachineSettingsNote` and `MachineInstance.settingsNotes` leave the schema (`a9e75644…` → `7084bb11…`);
the card row/chip/menu item and machine-page rows go; export v18 drops `machineSettings`.

## Review questions

1. **Migration safety (highest).** `WorkoutTracker/Domain/Models.swift` (schema list, `MachineInstance`),
   `WorkoutTrackerTests/MachineNotesRemovalTests.swift`, `WorkoutTrackerTests/Fixtures/Build22.store`. Does a store
   in the format the phone and testers have (`a9e75644…`) *with notes in it* open cleanly with every other row intact,
   with N1's safety copy taken first? Is the fixture really that format with notes (check how it was made — ticket
   Resolution; the one hand edit of `ZEQUIPMENTTYPE`)? Is the removal of an entity that has an inverse relationship
   on `MachineInstance` a lightweight migration SwiftData performs without a `SchemaMigrationPlan` — on the real app
   path (`WorkoutTrackerStore.makeContainer`, and the safety-copy check in `SafetyCopy.swift` before it)? Any first-
   launch code that still touched notes (repairs, backfills, fixtures)? Would older fixtures (Build16/18/21) still open?
2. **Stored-format guard.** `WorkoutTrackerTests/StoreFormatGuardTests.swift`: the new pin, `build22Fingerprint`, and
   their doc comments. Is anything else in the guard (enum raw values, payload samples) affected?
3. **Export.** `ExportSnapshot.swift` (v18 note, removed `MachineSettingsRow`, `machineSettings`, `counts.machineSettings`),
   `ExportCollector.swift` (the notes no longer pull their exercises into the export's referenced catalog set — is any
   exercise now wrongly dropped from a backup that it still needs?). Does a v15–v17 backup carrying notes still decode
   (`ExportJSON.decode`)? Are version expectations consistent across tests?
4. **UI removal, nothing else moved.** `Features/ActiveWorkout/ExerciseEntryCard.swift` (state, `.task`, sheet, row,
   menu) and `Features/Gyms/MachineDetailView.swift` (Setup section, sheet, helper). The card's menu must keep Rest
   Durations…, Add Preset…, Superset with next, Break superset, Delete Exercise; Setup keeps Name, Default unit,
   Usually. Any dead code, stale doc comment or orphaned identifier left (`rg -i "mysettings|settingsNote|MachineSettings"`
   — the ticket's Resolution lists what is left on purpose; do you agree)?
5. **Tests and plans.** `MachineSettingsTests` and `MySettingsUITests` removed; `NoMachineNotesUITests` added to the
   Workout plan (`scripts/test-plans.py --check`). Did the removal lose coverage that still matters for something
   that stays (e.g. `CanonicalRow`, history fetches, the card's machine row)? Is the new UI class's assertion
   meaningful (it would fail if a My Settings item came back)?
6. **Docs and claims.** D97, D91's marker, SPEC, README, AGENTS.md delete rules, DEVELOPMENT: do they agree with the
   code and say no more than it does?

## What to run

Per AGENTS.md: build and run the affected unit tests yourself, and in round 1 the ticket's focused UI classes. Use
simulator **WT-Redesign-2** (`EB4328A1-87BD-4850-A3B2-A6E604701F1C`) and `-derivedDataPath /tmp/wt-ms02-codex`; do not
touch WT-Floodlight or WT-iPhone27.

- Unit: `-testPlan Unit` with at least `-only-testing:WorkoutTrackerTests/MachineNotesRemovalMigrationTests`,
  `MachineNotesRemovalExportTests`, `StoreFormatGuardTests`, `MachineCategoryMigrationTests`,
  `MachineExerciseLinksMigrationTests`, `ExportTests`, `ExportFidelityTests` (or the whole Unit plan, ~100 s).
- UI: `-only-testing:WorkoutTrackerUITests/NoMachineNotesUITests` and `ExercisePresetUITests` (serial is fine).

## Author's evidence (inspect)

- Unit plan: 1421/1421 passed, exit 0 — `/tmp/wt-rms-unit.xcresult`.
- `NoMachineNotesUITests`: 6/6, exit 0 — `/tmp/wt-rms-ui1.xcresult` (captures exported to `work-record/machine-settings/captures/02/`).
- UI classes ExercisePreset, FoldCard, MachineLink, FloodlightLive, FloodlightGyms, GymsFlows — `/tmp/wt-rms-ui2.xcresult`
  (result in the ticket's evidence block).

## Rules

Modify nothing but the report. No phone, Apple account, backups, deploys, pushes or desktop control.

## Report

Write `work-record/machine-settings/codex-review-02.md`: numbered findings with severity P0–P3, file:line, the failure
scenario and a suggested fix; what you ran, with counts and exit codes; the last line exactly `Verdict: clear` or
`Verdict: not clear`.
