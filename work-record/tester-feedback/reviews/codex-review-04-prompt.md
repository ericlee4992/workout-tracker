# Codex review — tester feedback 04, round 1

Claude implemented; you review independently (T6). Repository: `/Users/ericlee06/.paseo/worktrees/1qmeipq9/machine-link-exercise`,
branch `ericlee4992/machine-link-exercise`. **Diff range: `2c9024f2..4a5761ed`** (the code is in `7ac03e71..4a5761ed`;
the earlier commits are the ticket, the throwaway prototype — removed again, kept at tag `design/machine-link-prototype` —
the decision record and the `Build18.store` fixture).

## Read first

- `AGENTS.md` (the self-check defect classes; delete rules; "What the reviewer reruns").
- The ticket: `work-record/tester-feedback/issues/04-add-existing-exercise-to-machine.md` — the user's feedback, the
  findings, the user's pick and answers, and the "built" note with the evidence.
- `docs/DECISIONS.md` **D93** (new), and D7, D23, D24, D27, D28, D36, D91; `docs/SPEC.md` → "Exercises the user adds to
  a machine"; `docs/DEVELOPMENT.md` → Gate S / migration rules (*When a backup is required*).

## What changed (short)

An exercise that already exists can be offered on a machine: in New Exercise opened from a machine, a taken name gets
"Use “Face Pull” at Cable Station"; the machine page gets "Add Exercise…" and "Remove from …" on added rows. Added at a
cable station (cable-type model whose own list has Cable Crossover) it is offered on every cable station at any gym;
elsewhere on that machine only; a machine with no list of its own takes none. Stored as new `MachineExerciseLink` rows
(never in a catalog model's `exerciseIDs`), canonical per scope × exercise, removal marks the row. Export v16. A
stored-format change (`802d4257…`, approved by the user) with a build-18-format fixture.

## Review questions

1. **Stored format and migration (data safety first).** `Domain/MachineExerciseLinks.swift` (`MachineExerciseLink`),
   `Domain/Models.swift` (`MachineInstance.exerciseLinks`, cascade; `modelTypes`), `WorkoutTrackerTests/StoreFormatGuardTests.swift`,
   `WorkoutTrackerTests/Fixtures/Build18.store`, `MachineExerciseLinksMigrationTests`. Is the change additive and
   CloudKit-compatible (defaults, optional relationship, no unique)? Does the fixture really carry the shipped
   `016aa14c…` format and does the new model open it with every row? Is the delete rule right — a machine's own links
   cascade, the shared ones (no machine) survive any machine's deletion? Anything else that runs on first launch?
2. **Scope correctness.** `CableStation.contains`, `MachineInstance.offeredExerciseIDs/addedExerciseIDs`,
   `MachineExerciseLinking.insertLink/remove`. Can a machine-scope row ever be read as "every station" (orphaned row,
   machine archived/deleted, model corrected from or to a station)? Can a link ever reach a machine with no list of its
   own (which would turn its full-catalog picker into an auto-fill)? Is the "own list" always the model's/confirmed
   list and never the links?
3. **Canonical rows, removal and undo.** Duplicates from a sync, re-add after remove, a removal racing an older
   duplicate; `add`/`remove` failure paths restoring exactly (`save:` injection) without `context.rollback()`;
   `EquipmentLifecycle.createExercise(offeredAt:)` creating the exercise and the link in one save and undoing both
   on failure. Any path that leaves a pending change after a failed save, or drops unrelated pending edits?
4. **The wrong record / never a duplicate.** `Features/Exercises/NewExerciseSheet.swift`: the Use button must act on
   the exact row(s) the typed name matched (`ExerciseNames.comparable`), never a first match; Add stays off; no second
   exercise is ever created. What happens with two live rows of one name? With the sheet opened from the Exercises tab
   or the plain picker (no machine) — unchanged?
5. **Every reader of a machine's exercise list.** Compare `supportedExerciseIDs` callers before/after: Machines tab
   and template Machines tab (`WorkoutSession.exercisesFor`, `AddByMachineSheet`, `TemplateMachinesTab`), machine page
   (`MachineDetailView`: Exercises, My settings rows, the usual-preset rule left on the own list), exercise page
   (`ExerciseOverview.machineUses`, `ExerciseDetailView`), gym page (`MachineBrowseRow`, `GymDetailView`). The AI
   paths (`AIRoutine`, `AIRoutineSheet`, `WorkoutTemplates.resolvedMachine`, `TemplateDetailView`) were left on the
   own list on purpose so no new data reaches an AI prompt — agree? Any per-row or per-render full fetch introduced?
6. **Catalog reconciliation (D24/D27).** A catalog update must never touch the links and the links never touch
   catalog rows. `CatalogSeeder` is unchanged; check the test `aCatalogUpdateKeepsACatalogExerciseAddedToACatalogStation`
   really exercises an update (version bump with a changed own list).
7. **Export (D28).** `ExportSnapshot` v16 `machineExerciseLinks` + count, `ExportCollector` (rows as stored, removed
   ones too; a link's exercise counted as referenced). A v15 file still decodes. Any field missed?
8. **Screens.** `MachineDetailView` Exercises section (Added by you, context menu + VoiceOver action, Add Exercise…,
   hidden for a machine with no list), the Use button at AccessibilityL (captures in
   `work-record/tester-feedback/captures/04/`), Reduce Motion, a failed save's error line / alert.
9. **Claims.** README, SPEC, D93, AGENTS.md and doc comments against the code.

## What to run

On **WT-Redesign-2** (`EB4328A1-87BD-4850-A3B2-A6E604701F1C`) with `-derivedDataPath /tmp/wt-tf04-codex` (run
`scripts/prepare-test-simulator.sh EB4328A1-87BD-4850-A3B2-A6E604701F1C` first). Build, then the affected unit suites
(`-testPlan Unit -only-testing:` MachineExerciseLinksTests, MachineExerciseLinksMigrationTests, StoreFormatGuardTests,
MidWorkoutExerciseCreationTests, MachineSettingsTests, MachineSettingsMigrationTests, ExerciseOverviewTests,
CatalogBrowsingTests, ExportTests, ExportFidelityTests), and round 1's UI class
(`-testPlan Workout -only-testing:WorkoutTrackerUITests/AAAWarmUpUITests -only-testing:WorkoutTrackerUITests/MachineLinkUITests`;
the capture tests may be skipped with `-skip-testing:` if time is short — say so). Report counts and exit codes.

My evidence to inspect: `build/results/tf04-unit1.xcresult` (34 tests; the one failure is the guard before pinning),
`build/results/tf04-ui1.xcresult` (6/7; the failure is the cold first launch), `build/results/tf04-ui2.xcresult`
(warm-up + that test, 2/2), logs `build/tf04-unit1.log`, `build/tf04-ui1.log`, `build/tf04-ui2.log`.

## Rules

Modify nothing but the report. No phone, Apple account, backups, deploys or desktop control. Do not touch the
simulators WT-Floodlight or WT-iPhone27.

## Report

Write `work-record/tester-feedback/codex-review-04.md`: numbered findings with severity P0–P3, file:line, the failure
scenario and a suggested fix; what you ran, with counts and exit codes; the last line exactly `Verdict: clear` or
`Verdict: not clear`.
