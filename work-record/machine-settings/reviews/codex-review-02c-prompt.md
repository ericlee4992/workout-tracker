# Codex review — machine-settings 02, round 3 (fix round)

Same rules, simulator, derived-data path and report format as `work-record/machine-settings/codex-review-02-prompt.md`.
Your round-2 report: `work-record/machine-settings/codex-review-02b.md`.

**Diff since the reviewed commit: `3b9e76f5..HEAD`** — `WorkoutTrackerTests/MachineNotesRemovalTests.swift` and the
ticket only (no app or UI code).

1. P2 failed read → `strings` in `entityRows` throws unless the final step is `SQLITE_DONE`; regression test
   `theComparisonFailsOnAnUnreadableTable`.
2. P3 bytes after NUL → per-value `typeof || quote || hex(CAST(… AS BLOB))`; regression test
   `theComparisonSeesBytesAfterAnEmbeddedNul`.
3. P3 ticket wording → the ticket's "Codex round 1" fix 3.

Author's mutation check and evidence are in the ticket's "Codex round 2" section.

**Runs due:** build; `StoreFormatGuardTests`, `MachineNotesRemovalMigrationTests`, `MachineNotesRemovalExportTests`.
No UI run (no UI behaviour or UI test code changed) — say so in the report.

Write `work-record/machine-settings/codex-review-02c.md`, last line exactly `Verdict: clear` or `Verdict: not clear`.
