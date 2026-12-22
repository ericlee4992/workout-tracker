# Codex review — machine updates 05, round 1

Implementer: Claude. Reviewer: you (Codex), independently (T6). Repository:
`/Users/ericlee06/orca/workspaces/Health App/machine-updates`. Branch `ericlee4992/machine-05-machine-photos`.
**Diff range: `2e2478e1..HEAD`** (the tip named in the message that sent you here). **This ticket changes the stored
format** — data safety and privacy first.

## Read first

- `AGENTS.md` (the self-check list and "What the reviewer reruns").
- The ticket: `work-record/machine-updates/issues/05-machine-photos.md` (Care, Done when, Progress, Decisions, Test scope,
  Evidence).
- `docs/DECISIONS.md` **D103** (new), and the D34 / D56 notes it adds; D10 (archive, not delete), D82 (the meal photo it
  copies), D96 (one save in `MachineCreation`), D99 (the photo the scan uses), D102 (the four lists).
- `docs/SPEC.md`: the "Machine photos (D103)" bullet, the AI equipment recognition bullet, Export → JSON.
- `docs/DEVELOPMENT.md` → Persistence and export lessons; the format guard's own comments
  (`WorkoutTrackerTests/StoreFormatGuardTests.swift`).
- `work-record/machine-updates/overnight.md` rules 5–7 (no Gate S or phone backup tonight; the privacy page is changed in
  source but not deployed).

## What changed

- **Model:** `WorkoutTracker/Domain/MachinePhotos.swift` — `MachinePhoto` (id, `data`, `machine`), and `MachinePhotos`
  (replace / remove in the screen's context, two saves each). `Models.swift`: `MachineInstance.photo` (cascade) and
  `modelTypes`. Format `7084bb11…` → `3ce4f926…`.
- **Save:** `MachineDraft.swift` `MachineCreation.create(…, photo:)`; `IdentifyEquipmentSheet.commit` passes the shown photo
  through `EquipmentPhoto.keepable` (≤ 600 px, redrawn, no metadata; `render` shared with `jpeg`).
- **Show:** `Features/Gyms/MachinePhotoViews.swift` — `MachineThumbnail`, `MachinePhotoThumbnails` (decode cache),
  `MachinePhotoFixture` (UI-test stand-ins). Used in `AddByMachineSheet`, `MachinePickerSheet`, `TemplateMachinesTab` (new
  `LookRow(leading:)` in `Design/Look/Lists.swift`), `GymDetailView`, `MachineDeletion` (Deleted Machines) and
  `MachineDetailView` (hero; Photo row with Take / Choose / Remove…; the confirm and failure alerts).
- **Words:** the consent fact in `Scan/ScanSteps.swift`; `server/src/pages.ts` (privacy, not deployed); README.
- **Export v19:** `ExportSnapshot.Machine.hasPhoto`, `ExportCollector`; twelve test pins 18 → 19.
- **Tests:** `WorkoutTrackerTests/MachinePhotoTests.swift` (migration from `Fixtures/Build23.store`, the photo's life with
  failed saves, the kept copy's size/orientation/metadata, export), `StoreFixtureSupport.swift` (helpers moved from
  `MachineNotesRemovalTests`, which now wraps them), `SafetyCopyTests.aMachinePhotoComesBackWholeFromACopy`,
  `WorkoutTrackerUITests/MachinePhotoUITests.swift` (in `TestPlans/GymsExercises`).

## Review questions

1. **Migration and the fixture.** Is `Fixtures/Build23.store` really build 23's format with representative rows (the ticket
   says how it was written; the test pins its fingerprint to `build23Fingerprint`)? Does `MachinePhotoMigrationTests` prove
   every row survives column for column (did moving the helpers to `StoreFixture` change what `MachineNotesRemovalTests`
   compares — its `excluding:` of the notes' table)? Is the change truly additive and lightweight (optional to-one, no
   unique, no `.externalStorage`), and does N1's safety copy run before the first open (`storeNeedsCopy`)?
2. **No photo left behind.** `MachinePhotos.replace` / `remove`: the old row is deleted, never just unlinked; a failure in
   the first save undoes exactly (no `rollback()`), a failure in the second leaves only a pending delete. Is that true in
   every path, including the cascade when a machine row itself is deleted, and an archived machine (kept on purpose, D10)?
   Any other way a `MachinePhoto` can lose its machine (a model correction, a gym archive, CloudKit-style nil links)?
3. **The right photo on the right machine.** `IdentifyEquipmentSheet.commit`: the photo after Retake, Scan Another, a
   library photo, "Try Again" on a machine already saved (no second machine or photo), New Machine's shared attempt
   (`NewMachineForm` creates without a photo — is any scan path left that saves a machine without its photo?), Ask AI's
   equipment step. Could a photo from one scan end up on another machine?
4. **Privacy.** Location and camera details stripped (`EquipmentPhoto.keepable`, and the unit test's located, sideways JPEG);
   never in the export (only `hasPhoto`), never sent to the server or an AI prompt, not in feedback; the consent's new words
   and the privacy page source true to the code (an archived machine keeps its photo; a removed one is gone). Is not asking
   people who already consented again acceptable under the D103 reasoning?
5. **Screens and cost.** `MachineThumbnail` in the four lists, Deleted Machines and the hero: per-render work (decode cached
   by photo id and pixel bucket; the page's machine refreshes after replace/remove), AccessibilityL (rows top-aligned, the
   Photo row), VoiceOver (thumbnails decorative; the Photo row labelled). Captures: `work-record/machine-updates/captures/05/`.
   Anything truncated, misaligned, or a row taller than it should be?
6. **Export v19.** `hasPhoto` true-or-absent, a v18 file decodes; any other place that should mention the version (docs)?
7. **Claims.** D103, SPEC, README, the ticket, doc comments and the privacy text against the code.

## What to run

**Wait before building or testing:** the author's UI scope run was still going when this brief was sent. Read and review
first; start your own build or tests only once `/tmp/machine-updates/runs/t05-scope.done` exists (two heavy runs at once
throttle this Mac — overnight rule 9). The ticket's Evidence block is written when that run ends.

Build, and run the affected unit tests yourself: `MachinePhotoMigrationTests`, `MachinePhotoLifeTests`,
`MachinePhotoKeptCopyTests`, `MachinePhotoExportTests`, `StoreFormatGuardTests`, `SafetyCopyTests`,
`MachineNotesRemovalMigrationTests`, `MachineDraftTests`, `ExportTests`, `ExportFidelityTests`. Round 1 UI:
`MachinePhotoUITests` (the four functional tests; captures if time allows) and `MachineListUITests`. Use **WT-Redesign-2**
(`EB4328A1-87BD-4850-A3B2-A6E604701F1C`) with `-derivedDataPath /tmp/wt-05-codex`; leave WT-Floodlight and WT-iPhone27
alone. Run `scripts/prepare-test-simulator.sh EB4328A1-87BD-4850-A3B2-A6E604701F1C` first.

Author's evidence to inspect (exit codes, counts, failures): `/tmp/machine-updates/runs/t05-unit.xcresult` (Unit plan),
`/tmp/machine-updates/runs/t05-ui-scope.xcresult` (the UI scope in the ticket), `t05-guard.xcresult` (the new suites),
`t05-ui1.xcresult` and `t05-cap1.xcresult` (the new UI class), and the ticket's Evidence block.

## Rules

Modify nothing but the report. No phone, Apple account, backups, deploys or desktop control.

## Report

`work-record/machine-updates/codex-review-05.md`: numbered findings with severity P0–P3, file:line, the failure scenario
and a suggested fix; what you ran, with counts and exit codes; the last line exactly `Verdict: clear` or `Verdict: not clear`.
