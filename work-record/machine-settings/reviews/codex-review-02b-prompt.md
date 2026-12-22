# Codex review — machine-settings 02, round 2 (fix round)

Same rules, simulator (WT-Redesign-2), derived-data path and report format as
`work-record/machine-settings/codex-review-02-prompt.md`. Your round-1 report: `work-record/machine-settings/codex-review-02.md`.

**Diff since the reviewed commit: `737d9a23..HEAD`** — test files, comments, captures and records only (no app code).

Each finding → its fix (details in the ticket's "Codex round 1" section,
`work-record/machine-settings/issues/02-remove-my-settings.md`):

1. P2 migration preservation → `WorkoutTrackerTests/MachineNotesRemovalTests.swift`: `entityRows` + the column-for-
   column comparison right after the open, before the deletion, plus the "notes table already gone in this read" check
   and exact entry/template-item counts. Check that it would fail on a lost entry or a changed column, and that the
   read sees the migrated store.
2. P2 first use → `WorkoutTrackerUITests/NoMachineNotesUITests.swift` `testAMachineUsedForTheFirstTimeOffersNoMySettings`
   (Machine Shoulder Press put on Pec Deck, never used for it).
3. P2 AccessibilityL Setup captures → the capture's small-drag loop and its assertion; retaken PNGs in
   `work-record/machine-settings/captures/02/` (`ms02-machine-setup-*-axl.png`, `ms02-first-use-light-default.png`).
4. P3 comments → `MachineNotesRemovalTests.swift` header, `StoreFormatGuardTests.swift` (build-16 pointer, past tense,
   "then").

**Runs due:** build; the unit suites `StoreFormatGuardTests`, `MachineNotesRemovalMigrationTests`,
`MachineNotesRemovalExportTests`; and, because UI test code changed, `NoMachineNotesUITests` (serial). Author's
evidence: `/tmp/wt-rms-t4.xcresult` (10/10, exit 0), `/tmp/wt-rms-ui4.xcresult` (7/7, exit 0).

Write `work-record/machine-settings/codex-review-02b.md`, last line exactly `Verdict: clear` or `Verdict: not clear`.
