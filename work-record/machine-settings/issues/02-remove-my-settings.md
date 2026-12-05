# 02 — Remove My Settings (feature and stored data)

Status: **done** — Claude implemented; Codex (`codex/gpt-6.2-astra`, agent `417ed00b`) clear in round 3; merged into `main` 2026-12-04. **Gate S** before the phone installs the build that carries it.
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
- 2026-12-04: implemented (Claude). Code checkpoint `1609dbe7`; docs, UI test class and captures after it.

## Resolution (implementer's notes)

- **Removed:** `Domain/MachineSettings.swift` (`MachineSettingsNote`, the store helper), `Features/ActiveWorkout/
  MySettingsViews.swift`; from `ExerciseEntryCard` the notes line, the first-use chip (and its per-card history
  fetch), the sheet and the "⋯" item; from `MachineDetailView` the Setup rows, their sheet and `mySettingsExercises`;
  `MachineInstance.settingsNotes` and the schema entry; `DesignSampleFixture`'s `-uiTestDesignMySettings`;
  `MachineSettingsTests`, `MySettingsUITests` (Workout plan, `scripts/test-plans.py`).
- **Stored format:** `StoreFormatGuardTests.approvedFingerprint` `a9e75644…` (now `build22Fingerprint`) →
  `7084bb118350d6b5e13e043896fd9cf9b9890fc21b416b9b220c1a52a3a59941`. A removal: SwiftData's lightweight migration
  drops the notes' table on the first open; N1's safety copy runs before it (the metadata no longer matches).
  **Gate S before the phone installs the build that carries it**; the next release record must say so.
- **Fixture `WorkoutTrackerTests/Fixtures/Build22.store`** (format `a9e75644…`, verified by its test): built from
  `bc7bbe97` (pre-change) in a temporary worktree, launched on WT-iPhone27 with `-uiTestReset -uiTestDesignSample
  -uiTestDesignGyms -uiTestDesignHistory -uiTestDesignLive -uiTestDesignMySettings`, the UI-test store copied, WAL
  checkpointed into one file (`PRAGMA wal_checkpoint(TRUNCATE); journal_mode=DELETE`, integrity ok): 3 notes, 13
  machines, 8 workouts, 73 sets. Then one hand edit so D96's column carries a value: `Shoulder Press`'s
  `ZEQUIPMENTTYPE = 'plateLoaded'`.
- **`MachineNotesRemovalMigrationTests`:** the fixture's format and its 3 notes; the safety copy sees the change;
  opening it keeps every other row (8 workouts, 73 sets, 13 machines, the live workout, the station's model and gym,
  the stored type), a machine that had notes still deletes with its history kept, the notes' table is gone from the
  file, the file now carries the approved format, and a second open needs no copy; build 16's store still opens in
  one step. `MachineCategoryMigrationTests` / `MachineExerciseLinksMigrationTests` lose their note counts (their
  fixtures had notes; the model can no longer count them).
- **Export v18:** `machineSettings` and `counts.machineSettings` gone; `MachineNotesRemovalExportTests` decodes a v17
  backup carrying both (the notes ignored, re-encoding drops them) and checks a fresh export has neither. Every
  `schemaVersion == 17` expectation → 18.
- **Docs:** D97 (reopens D91; D91's row marked), SPEC (machine section, data model), README (the My settings
  sentence), AGENTS.md delete rules, DEVELOPMENT (one timing note marked as past).
- **Left on purpose by `rg -i "mysettings|settingsNote|MachineSettings"`:** history in `work-record/`, DECISIONS'
  D91 and D97 rows, `StoreFormatGuardTests`' fingerprint history, `ExportSnapshot`'s v15/v18 version notes, two
  migration tests' fixture descriptions, and the removal tests themselves (they name the old table and JSON key to
  prove both are gone); `NoMachineNotesUITests` matches the words "my settings" to prove they are not shown.
- **New UI class `NoMachineNotesUITests`** (Workout plan): the card's "⋯" keeps Rest Durations…, Add Preset…,
  Superset with next and Delete Exercise and has no My Settings…; no card shows a notes line or chip; Chest Press 2's
  and the Cable Station's pages have no My settings rows; captures light/dark × Default/AccessibilityL.
- **Captures:** [`captures/02/`](../captures/02/) — `ms02-card-menu-*` (the "⋯" menu), `ms02-card-*`,
  `ms02-machine-setup-*` and `ms02-machine-exercises-*` (Chest Press 2's page: Setup, then Exercises).

## Verification (2026-12-04, WT-Floodlight `9E822EF6…`, build `/tmp/wt-rms-dd`)

Scope (DEVELOPMENT → persistence + UI removal): the Unit plan whole (format guard, the migration and export suites,
every export-version expectation); the new `NoMachineNotesUITests`; the UI classes over the card's "⋯" menu and the
machine page — ExercisePresetUITests (Add Preset… in the menu), FoldCardUITests (the card's header buttons),
FloodlightLiveUITests (the live card), MachineLinkUITests and FloodlightGymsUITests and GymsFlowsUITests (the machine
page).

```
Verified: Unit plan — 1421/1421, exit 0, /tmp/wt-rms-unit.xcresult
Verified: NoMachineNotesUITests — 6/6, exit 0, /tmp/wt-rms-ui1.xcresult (captures in captures/02/)
Verified: ExercisePreset, FoldCard, MachineLink, FloodlightLive, FloodlightGyms, GymsFlows UI classes (2 parallel
  workers) — 56/57, exit 65, /tmp/wt-rms-ui2.xcresult; the one failure rerun alone 3/3 passed, exit 0,
  /tmp/wt-rms-ui3.xcresult
Not verified: the real migration on the phone (Gate S comes first, at the next install); the safety copy's restore
  path (unchanged code; its decision is tested by MachineNotesRemovalMigrationTests)
Known flaky: FloodlightLiveUITests.testANewBestDocksTheBandOnTheRestSlab — under parallel load the simulator keyboard
  dropped keys ("1" in the field instead of "115"); passes alone; not filed (existing typing flake, no code touched)
```

### Codex round 1 — not clear (3 × P2, 1 × P3)

[Report](../codex-review-02.md) (agent `417ed00b-3004-41d7-9257-7dd1632afe00`, `codex/gpt-6.2-astra`; reviewed
`51914314..737d9a23`; its own runs: Unit 1421/1421, NoMachineNotes 6/6 + ExercisePreset 4/4, exit 0; a probe of the
safety copy + migration on builds 16/18/21/22 matched every retained row). Fixes:

1. **P2 — migration test could miss lost rows.** `MachineNotesRemovalTests.swift`: `entityRows` snapshots every
   retained entity table of the original fixture (every row, every column but `Z_ENT`, in primary-key order) and the
   test compares the migrated file to it right after the open, before anything is changed (24 tables, >2,000 rows);
   the same read must already lack the notes' table (proof it sees the migrated store). Exact counts for entries (31)
   and template items (13).
2. **P2 — the card test never hit first use.** `NoMachineNotesUITests.testAMachineUsedForTheFirstTimeOffersNoMySettings`:
   Machine Shoulder Press (no machine) is put on Pec Deck — never used for it, the old chip's condition — its pill
   is asserted, then no "my settings" text; capture `ms02-first-use-light-default.png`.
3. **P2 — AccessibilityL Setup captures missed Setup.** The capture now drags in small steps until the Setup heading
   is below the navigation bar and the Default unit control is above the tab bar, asserts it, then shoots; both
   AccessibilityL Setup captures were retaken and now differ from their Exercises captures (md5 checked); light/default
   differs too; dark/default's Setup and Exercises shots are the same image because both sections fit one screen.
4. **P3 — stale comments.** The test file describes `Build22.store` as the newest uploaded build's format and leaves
   install status to STATE; `StoreFormatGuardTests` points build 16 at `buildSixteensStoreStillOpens`, puts the
   removed suite in the past tense, and its old "the format on testers' phones now" lines say "then".

Verification of the fixes: build-for-testing exit 0; StoreFormatGuard + MachineNotesRemovalMigration +
MachineNotesRemovalExport 10/10, exit 0, `/tmp/wt-rms-t4.xcresult`; NoMachineNotesUITests 7/7, exit 0,
`/tmp/wt-rms-ui4.xcresult`. Only test files and comments changed, so the rest of round 1's evidence stands.

### Codex round 2 — not clear (1 × P2, 2 × P3)

[Report](../codex-review-02b.md) (its runs: build, the 3 unit suites 10/10, NoMachineNotesUITests 7/7, exit 0; round 1's
fixes confirmed, the comparison helper probed). Fixes:

1. **P2 — a failed read compared as an empty table.** `entityRows`' reader now throws (with the query and SQLite's
   message) unless the last step is `SQLITE_DONE`. Regression test `theComparisonFailsOnAnUnreadableTable` (the empty
   `ZSAVEDFOOD`'s root page overwritten → the comparison throws).
2. **P3 — `quote()` stopped at an embedded NUL.** Each value is now `typeof` + `quote` (exact REAL) + the full bytes
   (`hex(CAST(… AS BLOB))`). Regression test `theComparisonSeesBytesAfterAnEmbeddedNul` ("Pec Deck" → "Pec Deck\0x"
   differs, in ZMACHINEINSTANCE only).
3. **P3 — ticket overstated the hash check.** Round 1's fix 3 now says what the hashes show (dark/default's Setup and
   Exercises shots are one image: both sections fit one screen).

Verification: build-for-testing exit 0; StoreFormatGuard + MachineNotesRemovalMigration + MachineNotesRemovalExport
12/12, exit 0, `/tmp/wt-rms-t5.xcresult`. Mutation check: with the helper put back to round 2's form (quote only, no
step check) both new tests failed (6 tests, 2 issues, exit 65, `/tmp/wt-rms-mut.log`); restored. No UI code changed.

### Codex round 3 — clear

[Report](../codex-review-02c.md): all three round-2 findings resolved at `17c9fa1c`; its build and the three suites
12/12 (exit 0, `/tmp/wt-ms02c-review.EzAlfa/unit.xcresult`); a six-case probe of the comparator; the author's mutation
log and UI result inspected (no UI rerun due). Not verified: the phone's migration — **Gate S before the phone
installs the build that carries this.**
