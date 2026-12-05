# Machine settings 02 — independent review, round 1

Reviewed `51914314..737d9a23` on `ericlee4992/remove-my-settings` against D97 and ticket 02.

## Findings

1. **P2 — The migration regression can pass after losing unrelated rows.** `WorkoutTrackerTests/MachineNotesRemovalTests.swift:102` accepts any positive number of exercise entries. The fixture has 31. Losing a single entry while retaining its sets, or losing all 13 template items, would pass the preservation assertions. The comparison at line 121 takes its baseline *after* migration. Compare the retained entity rows and relationships in the scratch store with the original fixture immediately after opening, before the deliberate machine deletion. The independent comparison below passed on this commit.
2. **P2 — The card test never exercises first use of a machine.** `WorkoutTrackerUITests/NoMachineNotesUITests.swift:75` checks for the old chip in a live Push Day where all three assigned machines (Chest Press 2, Incline Press and Cable Station) have two prior entries apiece for that exercise. The other two cards have no machine. I verified these conditions in the running UI-test fixture. Bringing back only the “Add My Settings” chip under its former first-use condition would pass this check. The menu checks do exercise the old menu condition. Assign a machine with no prior use to an entry, bring that card into view, assert its machine label, then assert the absence of the chip.
3. **P2 — Both AccessibilityL Setup captures miss Setup.** `WorkoutTrackerUITests/NoMachineNotesUITests.swift:123` checks the unit control’s bottom edge without checking its top edge. A swipe can carry the Setup heading, Name and Default unit above the navigation bar. The checked-in light and dark AccessibilityL Setup PNGs show Exercises, Model and Delete Machine, with only part of the last unit choice at the top. Each is byte-identical to its corresponding Exercises PNG. Scroll in smaller increments and verify that the Setup heading and a surviving control are inside the visible content area before taking the screenshot. Retake both AccessibilityL Setup captures.
4. **P3 — The migration comments give the wrong installed baseline and point to a deleted test.** `WorkoutTrackerTests/MachineNotesRemovalTests.swift:11` describes build 22’s format as installed on the phone and testers. The latest confirmed install in STATE is build 20 (`802d4257…`), covered by the build-21 fixture. Build 22 (`a9e75644…`) is the latest upload. `WorkoutTrackerTests/StoreFormatGuardTests.swift:63` also sends readers to the removed `MachineSettingsMigrationTests`. Describe the fixtures by shipped build, keep installation status in STATE, and point the build-16 comment to `MachineNotesRemovalMigrationTests.buildSixteensStoreStillOpens`. Use past tense for the old suite at line 68.

## Migration, export and UI

- Inspected the build-22 SQLite fixture and the pre-removal seed code. The fixture passes integrity checking, has the build-22 model hash and three notes, and stores `plateLoaded` on Shoulder Press. The edited value is a valid stored raw value. The model diff removes the note and its inverse. No stored enum or encoded payload changes.
- On scratch copies of the design fixtures, a simulator probe linked to the reviewed app ran `SafetyCopyLaunch.run`, then `WorkoutTrackerStore.makeContainer(url:)`. For builds 16, 18, 21 and 22, the N1 copy matched the original file byte-for-byte. The migrated files matched the new pin and needed no second copy. Compared every pre-existing column of every retained entity row, keyed by primary key and resolving Core Data entity numbers to names. All 2,100 / 2,122 / 2,124 / 2,122 rows respectively matched. Build 22 retained 24 entity tables and dropped only the notes table. The production gate opens the container after N1 completes, with an explicit user override if copying fails.
- Fresh v18 exports omit both note keys. Synthetic v15, v16 and v17 payloads carrying notes decoded through `ExportJSON.decode` and retained the migrated fixture’s workouts and machines. The collector still follows exercise references from workout entries, templates, gym memories, rest overrides, presets, machine-recognized exercises and added machine links. The removed history lookup served only the old chip. Canonical-row selection and the equipment row retain independent coverage.
- Inspected the card, menu, machine page and fixture changes. Rest Durations, Add Preset, Superset with next, conditional Break superset and Delete Exercise keep their prior ordering and conditions. Setup keeps Name, Default unit and conditional Usually. No live note editor, fetch, model registration or identifying control remains. D97, D91’s reopening, SPEC, README, the delete rules and DEVELOPMENT agree with the product behavior.

## Verification

All independent Xcode runs used WT-Redesign-2 (`EB4328A1-87BD-4850-A3B2-A6E604701F1C`) and `-derivedDataPath /tmp/wt-ms02-codex`. Logs, process exit codes and result bundles are under `/tmp/wt-ms02-review.c946Mc/`.

| Independent check | Result |
| --- | --- |
| `scripts/prepare-test-simulator.sh`, `xcodebuild build` | Both exited 0 |
| Full Unit plan | 1,421/1,421 passed, 0 skipped, exit 0. `unit.xcresult` |
| Workout plan, serial, `NoMachineNotesUITests` and `ExercisePresetUITests` | 6/6 and 4/4 passed, 0 skipped, exit 0. `ui.xcresult`. The reviewer’s attachments also reproduced the identical Setup/Exercises pairs. |
| Fixture probe, row comparison, `scripts/test-plans.py --check`, `git diff --check 51914314..737d9a23` | All exited 0 |

**Verified** — Inspected the author’s result bundles in `/tmp/`. `wt-rms-unit.xcresult` passed 1,421/1,421 and `wt-rms-ui1.xcresult` passed 6/6. `wt-rms-ui2.xcresult` passed 56/57 (exit 65). `wt-rms-ui3.xcresult` records one test passing all three repetitions.

**Not verified** — Physical-device installation and restore. Gate S remains due before the phone installs a build carrying this migration.

**Known flaky** — The author’s broader UI run failed in `FloodlightLiveUITests.testANewBestDocksTheBandOnTheRestSlab` when its text field held “1” after typing “115”. All three isolated repetitions passed.

Verdict: not clear
