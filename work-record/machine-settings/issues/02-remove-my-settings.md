# 02 — Remove My Settings (feature and stored data)

Status: **ready-for-agent** — Claude implements; Codex (`codex/gpt-6.2-astra`) reviews (T6).
Type: task (removal; **stored-format change → Gate S**)
Driver: Paseo
Worktree: `~/.paseo/worktrees/1qmeipq9/remove-my-settings` (Paseo workspace `wks_ada8d733d3c546b6`), branch
`ericlee4992/remove-my-settings` off `origin/main` `51914314`.
Decision: a new D-number that **reopens D91** (write it in DECISIONS with the user's words below).

## The user's request (2026-12-04, their words)

> Now lets get rid of "add my setting" part because we have the add preset feature now.

Asked what to do with notes already saved — (a) hide the feature and keep the notes stored, (b) keep existing notes
read-only, (c) delete the feature and its data entirely — the user chose **(c)**. Told before choosing: (c) is a
stored-format change (Gate S before the phone and testers install that build) and every saved note is lost.

## Where My Settings lives today (found 2026-12-04; verify)

- UI: the workout card's "+ Add My Settings" row and its "My Settings…" item in the card's ⋯ menu
  (`Features/ActiveWorkout/ExerciseEntryCard.swift`: `showingMySettings`, `mySettingsUsedBefore`, `mySettingsRow`,
  the menu item at ~602); `Features/ActiveWorkout/MySettingsViews.swift` (`MySettingsCopy`, `MySettingsSheet`,
  `MySettingsMachineRow`); the machine page's My Settings section (`Features/Gyms/MachineDetailView.swift` ~89, ~330,
  `mySettingsExercises`).
- Model: `Domain/MachineSettings.swift` (`MachineSettingsNote` @Model, `MachineSettings` store helper);
  `MachineInstance.settingsNotes` (cascade) in `Domain/Models.swift`; the schema list; AGENTS.md's delete rules
  ("machine → My settings notes"); `MachineExerciseLinks.swift` mentions.
- Export/backup: `ExportSnapshot.swift`, `ExportCollector.swift` (notes are exported; import of older exports must still
  work after removal).
- Tests: `MachineSettingsTests`, `MySettingsUITests` (+ `TestPlans/Workout.xctestplan`, `scripts/test-plans.py`),
  `StoreFormatGuardTests` (fingerprint), `MachineCategoryMigrationTests`, `MachineExerciseLinksTests`;
  `DesignSampleFixture` (the Shoulder Press card "offers Add My Settings").
- Docs: SPEC, DECISIONS (D91), STATE, README if it describes My Settings, AGENTS.md's delete-rule bullet.

## Acceptance criteria

1. No My Settings anywhere in the app: no card row, no ⋯ menu item, no machine-page section; nothing else moves (the
   card's menu keeps Rest Durations…, Add Preset…, Superset with next, Delete Exercise).
2. `MachineSettingsNote` is gone from the schema and `MachineInstance`; an **existing store that has notes opens
   cleanly** after the update (a migration test from a fixture store built by the current schema with notes in it,
   like `MachineCategoryMigrationTests`), every other row intact. Follow DEVELOPMENT's migration and backup steps;
   N1's safety copy still runs before the first launch of the new format.
3. `StoreFormatGuardTests.approvedFingerprint` updated (`a9e75644…` → the new one); the ticket and the next release
   record say **Gate S**. Export: bump the version; exports no longer carry notes; **importing an older export that
   has notes still succeeds** (notes ignored) — a test.
4. AGENTS.md's delete rules, SPEC, DECISIONS (new D, D91 reopened), README (if it mentions My Settings) and STATE agree.
   No dead code left behind (`rg -i "mysettings|settingsNote|MachineSettings"` finds only history in `work-record/`
   and DECISIONS' D91 row).
5. Verification per DEVELOPMENT → Verification scope: the Unit plan; the Workout UI classes the card touches; real
   Default and AccessibilityL captures of the workout card's ⋯ menu and the machine page, shown to the user.
6. Codex review clear (review-round skill, one Codex agent on `codex/gpt-6.2-astra`, full access, high).

## Progress

- 2026-12-04: ticket written by the coordinating session (agent-skills 06/07 worktree); implementer to start here.
