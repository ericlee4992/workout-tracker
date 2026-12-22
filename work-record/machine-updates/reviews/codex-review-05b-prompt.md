# Codex review — machine updates 05, round 2

Same rules, simulator (WT-Redesign-2, `-derivedDataPath /tmp/wt-05-codex`) and report format as
`work-record/machine-updates/codex-review-05-prompt.md`. Your round 1 report: `work-record/machine-updates/codex-review-05.md`.
**Diff since the reviewed commit: `e58c98ba..HEAD`** (the tip named in the message). The fixes are recorded finding by
finding in the ticket (`work-record/machine-updates/issues/05-machine-photos.md` → "Codex round 1").

## Each finding → its fix → its test

1. **Permission prompts.** `project.pbxproj` (both keys, Debug and Release): "… A machine you add or a meal you log keeps its
   photo on this iPhone." `LabelCameraView.swift` comment. Test: `BackgroundModesTests.thePhotoPromptsSayWhatIsKept` (reads
   the built Info.plist).
2. **Bytes left in an unlinked row.** `Domain/MachinePhotos.swift`: step 1 clears the old row's `data` together with the link
   change (both restored on failure); step 2 deletes the emptied row; `sweepEmptyOrphans()` (unlinked-only predicate, then
   `data == nil` in memory) runs in `WorkoutTrackerApp.prepare` at every launch. Tests (`MachinePhotoTests.swift`):
   `aFailedDeletionLeavesNoBytesAndTheSweepFinishesIt` (on-disk store; second save fails; the screen's context is dropped
   without another save; reopened fresh, for replace and remove), `theSweepNeverTouchesAPhotoWithBytes`,
   `aFailedReplaceOrRemoveKeepsThePhoto` (first save fails: bytes and link back). The claim is row level — no row keeps a
   removed photo's bytes; whatever SQLite leaves in freed pages or the WAL is not claimed either way (this Mac's
   `sqlite3` reports `SECURE_DELETE` compiled in; the phone's library was not checked).
3. **Unencodable photo.** `MachineCreationError.photoUnreadable` and `EquipmentPhoto.keptData(for:encode:)`
   (`MachinePhotoViews.swift`), used inside `IdentifyEquipmentSheet.commit`'s create closure. Test:
   `aPhotoThatCannotBeKeptStopsTheAddUntilItCan` (no machine, exercise or photo; then one machine with its photo on retry).
4. **Replace UI test.** `MachinePhotoFixture.marker(for:)` → the Photo row's accessibility value, only with a stand-in
   argument (empty otherwise); `MachinePhotoUITests.testChoosePhotoReplacesIt` waits for it to change and rechecks after
   reopening the page.
5. **AccessibilityL consent capture.** `MachinePhotoUITests.revealKeptFact` (fact wholly above the pinned button, asserted);
   captures in `captures/05/` retaken (`t05-8-consent-*-axl.png`).
6. **AccessibilityL Equipment captures.** `MachineRowOrderUITests.capture` (from `7b1fffe6`): rerun and passing.
7. **Evidence count.** 60/60.

## What to run

Build; the affected unit suites: `MachinePhotoMigrationTests`, `MachinePhotoLifeTests`, `MachinePhotoKeptCopyTests`,
`MachinePhotoExportTests`, `BackgroundModesTests`, `MachineDraftTests`, `StoreFormatGuardTests`. UI (the fixes changed UI
test code): `MachinePhotoUITests` and `MachineRowOrderUITests/testCaptureLightAccessibility`, `…DarkAccessibility`.
Author's evidence: `/tmp/machine-updates/runs/t05-fix1.xcresult` (58/58), `t05-ui-fix1.xcresult` (11/11),
`t05-server.log` (server 341/341 + 21).

Report: `work-record/machine-updates/codex-review-05b.md`, last line exactly `Verdict: clear` or `Verdict: not clear`.
