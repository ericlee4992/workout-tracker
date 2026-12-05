# Machine settings 02 — independent review, round 2

Reviewed `737d9a23..3b9e76f5` on `ericlee4992/remove-my-settings`. The first-use test, AccessibilityL captures, and shipped-build comments address their round-1 findings. The migration comparison detects ordinary row loss and field changes, but two reproduced cases still pass.

## Findings

1. **P2 — An unreadable retained table passes the preservation check.** `WorkoutTrackerTests/MachineNotesRemovalTests.swift:72` returns the rows collected whenever `sqlite3_step` stops yielding rows, including on a database error. I damaged the root page of `ZSAVEDFOOD` in a scratch copy of the migrated build-22 fixture. A direct read failed with “database disk image is malformed”. The original fixture has zero saved foods, so the helper returned an empty array for both files and reported all 24 tables equal. Check the final step result and throw with the table or query and SQLite diagnostic unless it is `SQLITE_DONE`. Cover a failing read of an otherwise empty table.
2. **P3 — The comparison can miss changed text bytes.** `WorkoutTrackerTests/MachineNotesRemovalTests.swift:88` uses SQLite’s `quote()` to serialize field values. On a scratch copy I appended U+0000 and a text suffix to the existing “Pec Deck” label. The stored UTF-8 bytes changed, but `quote()` returned `'Pec Deck'` for both values and the helper reported equality. Encode TEXT values with a type tag and their full bytes, for example using `hex(CAST(column AS BLOB))`, or compare typed SQLite values directly. Use the changed label as a regression case.
3. **P3 — The ticket overstates the screenshot hash check.** `work-record/machine-settings/issues/02-remove-my-settings.md:132` says all four Setup/Exercises pairs differ. Three pairs differ. The checked-in dark/default pair shares SHA-256 `0dd67527c51dd68d58a33cc7d1d10b97d0658fc1d364a8a23f468b190a90956e`. That image shows both sections in one viewport. Correct the evidence sentence to reflect the three distinct pairs and the shared dark/default view. Both AccessibilityL pairs show the requested change.

## Checks against round 1

- Copied the reviewed `entityRows` helper verbatim into a scratch simulator executable. It matched 2,122 rows across 24 retained tables between the original and migrated build-22 fixtures. Deleting one exercise entry, changing a machine label, and clearing one template-item relationship each produced a difference in the expected table. The test now reads the migrated URL before deleting the machine, checks the notes table is gone, and requires exactly 31 entries and 13 template items. Findings 1 and 2 concern the comparison itself.
- The new UI test assigns Pec Deck to Machine Shoulder Press and checks for the chip after selection. The first-use capture shows the equipment pill beneath the intended exercise. Both checked-in AccessibilityL Setup captures now show the heading, Name, and Default unit with all three unit choices visible.
- The build-16 reference names the live migration test, the deleted suite is described in the past tense, and build 22’s uploaded format is distinguished from the installed build recorded in STATE.

## Verification

Independent Xcode runs used WT-Redesign-2 (`EB4328A1-87BD-4850-A3B2-A6E604701F1C`) with `-derivedDataPath /tmp/wt-ms02-codex`. Logs and exit-code files are under `/tmp/wt-ms02b-review.yljazI/`.

| Check | Result |
| --- | --- |
| Simulator preparation and `xcodebuild build` | Both exited 0 |
| `StoreFormatGuardTests`, `MachineNotesRemovalMigrationTests`, `MachineNotesRemovalExportTests` | 10/10 passed, 0 skipped, exit 0. `/tmp/wt-ms02b-review.yljazI/unit.xcresult` |
| `NoMachineNotesUITests`, serial | 7/7 passed, 0 skipped, exit 0. `/tmp/wt-ms02b-review.yljazI/ui.xcresult` |
| Six simulator comparator probes and `git diff --check 737d9a23..3b9e76f5` | Exited 0. The probes printed the comparison outcomes described above. |

**Verified** — Independently inspected the author’s bundles and logs. `/tmp/wt-rms-t4.xcresult` passed 10/10 and `/tmp/wt-rms-ui4.xcresult` passed 7/7, with zero skips. No app source changed in this round.

**Not verified** — Physical-device migration and restore. Gate S remains pending before the phone installs the changed format.

**Known flaky** — No failures or retries in this round. The broader round-1 keyboard flake remains recorded in the ticket.

Verdict: not clear
