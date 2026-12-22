# 05 — Keep a small photo of each scanned machine

Type: feature
Status: **done** — Codex clear in round 2 ([report](../reviews/codex-review-05b.md)); merged into `main` by fast-forward (branch `ericlee4992/machine-05-machine-photos`); the user's go 2026-12-20 ([overnight rules](../overnight.md)). In build 24 (2026-12-21); the privacy page's new words were deployed 2026-12-21 (effective December 21, 2026).
Driver: Orca
Implementer: Claude; Reviewer: Codex.
Spec: [machine updates](../spec.md)
**Stored-format change** (from build 23's `7084bb11…`). The user waived the phone backup for it (2026-12-20: "ignore all the backup
stuff") for the overnight build work. For installing build 24, Gate S was needed and the user skipped it (2026-12-21, [release record](../../release/0.2.0-build-24.md)).

## What changes (reopens D34 and D56's "does not retain photos", for machines)

- Adding a machine from a scan keeps a small copy of its photo on the phone. It shows in the machine lists and on the machine's
  page, where it can be replaced or removed.
- Machines added before, or typed in, show their category's symbol until they are scanned.
- The photo is stored like a meal's (`FoodPhoto`): its own row, owned by the machine, so lists load without it.

## Care

- Location and camera details are stripped, as for the photo sent to the AI.
- The photo may show other people in the gym: it stays on the phone (and in the phone's own backup), is never in the JSON
  export (which says only that there is one), and goes when the machine's photo is removed. The privacy page says so (the
  user approves the words).
- The consent text for Scan Machine must stop saying the photo is not kept.
- Migration fixture from build 23, the safety copy, export version and `StoreFormatGuardTests`, as DEVELOPMENT says.

## Done when

Migration and export tests; UI tests; captures; Codex clear.

**Tonight** (the user is asleep): the consent text in the app is corrected, since it must be true; the privacy page's words are
changed in the source but **not deployed**. Both are listed word for word under *For the user* in the overnight log.

## Notes from ticket 01

- The photo to keep is the one `IdentifyEquipmentSheet` holds in `photo`: already cut to what the camera showed
  (`EquipmentPhoto.asShown`), or whole from the library. It may carry the library's orientation; `EquipmentPhoto.jpeg` draws it upright
  and drops the metadata.

## Notes from ticket 04

- **Codex reviewer now:** `term_d43be881-4545-4046-95f2-3b641f26c6ab` (a new session from 04 round 2; the first one,
  `term_881d4a0b…`, passed 70% of its context — do not reuse it).

- Machine rows are drawn in four places, each its own view: `AddByMachineSheet.machineRow`, `MachinePickerSheet.machineRow`,
  `TemplateMachinesTab.row` and `GymDetailView.machineRow` (D102 grouped and searchable all four through `Domain/MachineList.swift`;
  a thumbnail goes in those rows, the grouping does not change).
- `-uiTestDesignManyMachines` puts 16 more machines at Iron Temple (a long list; "Grip Station" has no exercise). `MachineListUITests`
  has helpers that scroll sheets without closing them (`toTop` stops as soon as the search shows: one more swipe down at the top
  dismisses the sheet) and an order check that scrolls down only.
- Rows with the gym's machines are found by `machineOption.<label>` (sheets, template) and `machineRow.<label>` (gym page); a
  group header is `machineGroup.<title>` in the sheets.

## Progress (Claude, 2026-12-20, overnight)

Built as [D103](../../../docs/DECISIONS.md#december-20--a-photo-of-each-scanned-machine). Codex reviewer:
`term_d43be881-4545-4046-95f2-3b641f26c6ab` (from 04).

- **Stored format:** `MachinePhoto` (id, JPEG bytes, its machine) and `MachineInstance.photo` (cascade), additive:
  `7084bb11…` (build 23, now `StoreFormatGuardTests.build23Fingerprint`) → `3ce4f926…` (`approvedFingerprint`). The photo
  is a row in the database file (no `.externalStorage`), so the safety copy carries it.
- **Build 23 fixture:** `WorkoutTrackerTests/Fixtures/Build23.store`, written by build 23's own Debug build
  (`/tmp/wt-dd-b23`, 0.2.0 (23), `6534e3ae`) on WT-iPhone27 with `-uiTestReset -uiTestDesignSample -uiTestDesignGyms
  -uiTestDesignHistory -uiTestDesignLive -uiTestDesignMachineLinks -uiTestDesignTypedMachines`, WAL checkpointed: 15
  machines (1 archived, 3 typed with a category), 8 workouts (1 live), 31 entries, 73 sets. (A first try read the wrong
  file: with `-uiTestReset` the app writes `Caches/UITestStore/UITestStore.store`, not `default.store`.)
  `MachinePhotoMigrationTests` checks its fingerprint, that the safety copy runs first, every row column for column
  (the comparison helpers moved from `MachineNotesRemovalTests` to `StoreFixtureSupport.swift`), and that a migrated
  machine keeps a photo across a reopen and loses it with the machine.
- **Saved with the machine:** `MachineCreation.create(…, photo:)`, in its one save; `IdentifyEquipmentSheet.commit` passes
  the photo on screen (after any Retake), encoded only when the machine is created (Try Again keeps the first).
  `EquipmentPhoto.keepable`: ≤ 600 px, JPEG 0.72, redrawn upright — no EXIF/GPS (unit-tested with a located, sideways
  photo).
- **Shown:** `MachineThumbnail` (photo or `EquipmentTile`, 40 pt) in the four lists (`AddByMachineSheet`,
  `MachinePickerSheet`, `TemplateMachinesTab` through a new `LookRow(leading:)`, `GymDetailView`) and Deleted Machines;
  the machine page's hero. Decoded small and cached by photo id (`MachinePhotoThumbnails`).
- **Replace / remove:** a Photo row in the machine page's Setup, only with a photo — Take Photo (camera only), Choose Photo,
  Remove Photo… (confirmed). `MachinePhotos` works in the screen's context in two saves (a first version used an
  isolated context; a unit test showed the page's machine did not see the change).
- **Consent:** "A small copy stays on this iPhone if you add the machine. Stacked’s server keeps none." (iPhone glyph).
- **Export v19:** `machines[].hasPhoto` (true only); the 12 pins of 18 moved to 19.
- **Privacy page source** (`server/src/pages.ts`, not deployed): the Camera and photos item and the export item.
- **UI-test stand-ins:** `-uiTestDesignMachinePhotos` (drawn photos on Chest Press 2 and Lat Pulldown) and
  `-uiTestMachinePhotoPick` (Choose Photo hands back a drawn photo); both need `-uiTestReset`.

### Decisions (with Fable where marked)

- Every row gets a 40 pt tile, a photo or the category symbol, in all four lists (Fable): mixed rows would shift titles.
- The Photo row only when there is a photo; a machine typed in or added before cannot add one (Fable; the ticket's "until
  they are scanned"). Left to the user: allow adding one from the camera or library.
- No second consent for people who already agreed (Fable): the consent is about sending to OpenAI, unchanged. Fable also
  suggested a one-time line on the next scan result for them ("A small copy of this photo is kept on this iPhone with the
  machine. Remove it on the machine’s page.") — new wording on an approved drawing, so **not built**; listed for the user.
- A deleted (archived) machine keeps its photo (D10's Restore "as it was"); the privacy text says so.
- The privacy page's effective date is left as it is: the user sets it when the words are approved and deployed.

### Test scope (DEVELOPMENT → Verification scope: persistence + shared rows)

The Unit plan whole; the GymsExercises plan whole (with the new `MachinePhotoUITests`); and the classes that open the
changed sheet and template rows: TemplateMachinesUITests, MachineLinkUITests, MachineRowOrderUITests,
NoMachineNotesUITests, DumbbellCounterpartUITests, CoreLoopUITests, ExercisePresetUITests, LivePrefillUITests,
BarbellUITests. Known before: `FloodlightExercisesUITests/testMachinePageExerciseRowOpensTheExercise` fails on build 23's
code too ([deferred work](../../deferred-work.md)).

### Evidence (round 1 code, `cfd3d05d`; counts from the xcresults)

- New unit suites with the guard, safety copy and notes-removal migration: 60/60, exit 0 (61 at the device level, which counts a parameterised test twice; codex-review-05 #7)
  (`/tmp/machine-updates/runs/t05-guard.xcresult`).
- **Unit plan: 1533/1533, exit 0** (`/tmp/machine-updates/runs/t05-unit.xcresult`).
- `MachinePhotoUITests` functional: 5/5 with the warm-up, exit 0 (`t05-ui1.xcresult`); captures 4/4, exit 0
  (`t05-cap1.xcresult`), saved to `captures/05/` (32 PNGs).
- **UI scope** (the classes above, 2 workers): 127/130, exit 65 (`/tmp/machine-updates/runs/t05-ui-scope.xcresult`). The
  three failures:
  - `FloodlightExercisesUITests/testMachinePageExerciseRowOpensTheExercise` — "Timed out while evaluating UI query", the
    known failure that build 23's code has too (deferred work).
  - `MachineRowOrderUITests/testCaptureLightAccessibility`, `…DarkAccessibility` — "Leg Extension / Hammer is in view with
    it": at AccessibilityL each sheet row now has its picture (60 pt there), names wrap more, and the station (Back) and
    "Leg Extension / Hammer" (Legs) no longer fit one screen. Test changed: at AccessibilityL each is revealed and shot on
    its own (as the test's Add Exercise half already did); Default keeps the side-by-side check. Rerun pending.
- Server tests: not run locally (no `node_modules` in this worktree); the Server workflow runs them on push.

### DEVELOPMENT's migration steps, checked

- A store in the installed build's format (0.2.0 (23), `7084bb11…`), written by that build's own code, opened by the new model
  with every row compared: `MachinePhotoMigrationTests`; `LegacyStoreMigrationTests` and the older fixtures' suites run in the
  Unit plan.
- N1's safety copy sees the change before the first open (`theSafetyCopySeesTheChangeBeforeTheOpen`) and carries the photo
  (`SafetyCopyTests.aMachinePhotoComesBackWholeFromACopy`; `noAttributeIsStoredOutsideTheDatabaseFile`).
- `StoreFormatGuardTests`: `build23Fingerprint` pinned, `approvedFingerprint` = `3ce4f926…` with the user's approval quoted;
  no stored enum or JSON payload changed. Export v19.
- **Code that touches the store on first launch (the guard cannot see it), reviewed by hand:** `MachinePhotos.sweepEmptyOrphans`
  in `WorkoutTrackerApp.prepare` deletes only `MachinePhoto` rows with no machine and no bytes. A build-23 store has no such
  table, so on the first launch of this build it deletes nothing; no other row or preference is rewritten.
- Gate S and the phone backup: waived by the user for tonight (rule 5); installing is the user's step.

### Codex round 1 — not clear (7 findings)

[Report](../reviews/codex-review-05.md) (Codex ran: build, 126/126 unit, 19/19 UI, exit 0; inspected the author's bundles).

1. **P1 — the camera and library permission prompts said "the app does not save it".** Both keys, both configurations, now:
   "Photograph equipment, a meal or a food label. With your permission, AI features send the photo through Stacked’s server
   to OpenAI. A machine you add or a meal you log keeps its photo on this iPhone." (library: "Choose a photo of equipment, a
   meal or a food label. …"). `LabelCameraView`'s D34 comment now speaks for the view only. Test:
   `BackgroundModesTests.thePhotoPromptsSayWhatIsKept` (the built Info.plist).
2. **P1 — a failed second save, or a stop between the two saves, left an unlinked row with the old photo's bytes.**
   `MachinePhotos` now clears the old row's bytes in the first save (with the link change; both restored if it fails), and a
   launch sweep (`sweepEmptyOrphans`, in `WorkoutTrackerApp.prepare`; only rows with no machine and no bytes, fetched by an
   unlinked-only predicate) deletes an emptied row left behind. Tests:
   `aFailedDeletionLeavesNoBytesAndTheSweepFinishesIt` (on-disk store, second save fails, the context is dropped unsaved,
   reopened fresh: no row holds the bytes; the sweep removes the empty one — for replace and for remove),
   `theSweepNeverTouchesAPhotoWithBytes`.
3. **P2 — a photo that failed to encode added the machine without it.** `EquipmentPhoto.keptData(for:encode:)` throws
   `MachineCreationError.photoUnreadable` ("The photo couldn’t be kept. Try again, or retake it.") inside the create closure, so
   nothing is saved and Add can be retried (a machine already saved skips it). Test: `aPhotoThatCannotBeKeptStopsTheAddUntilItCan`.
4. **P3 — the replace UI test passed for a no-op.** The Photo row reports a fixture-only marker of the photo row it shows
   (`MachinePhotoFixture.marker`, empty outside UI tests); `testChoosePhotoReplacesIt` waits for it to change and checks it
   again after closing and reopening the page.
5. **P3 — the AccessibilityL consent captures did not show the new line.** `revealKeptFact` scrolls until the fact is wholly
   above the pinned Allow button and asserts it; the consent test and capture use it. Captures retaken.
6. **P2 — the AccessibilityL Equipment captures failed.** Changed in `7b1fffe6` (each row shown and shot on its own at
   AccessibilityL); rerun below.
7. **P3 — evidence overcounted the guard run.** 60/60 (the device-level 61 counts a parameterised test twice).

Verification of the round 1 fixes: the affected unit suites (`MachinePhoto*Tests`, `BackgroundModesTests`,
`MachineDraftTests`, `StoreFormatGuardTests`) 58/58, exit 0 (`/tmp/machine-updates/runs/t05-fix1.xcresult`); UI
`MachinePhotoUITests` (all 8, captures retaken into `captures/05/`) and `MachineRowOrderUITests` AccessibilityL captures
(light, dark) with the warm-up 11/11, exit 0 (`t05-ui-fix1.xcresult`); server tests locally 341/341 + 21 node tests, exit 0
(`/tmp/machine-updates/runs/t05-server.log`).

### Codex round 2 — clear

[Report](../reviews/codex-review-05b.md): all seven round 1 findings resolved, no new ones. Codex ran: build, 58/58 unit, 10/10 UI
(`MachinePhotoUITests`, the two AccessibilityL row captures), exit 0, and repeated its on-disk failure probes (no row keeps a
removed photo's bytes; the sweep removes one empty orphan and never a row with bytes). It noted an "Invalid frame dimension"
runtime warning in one passing test (also seen in ticket 04; deferred work).

### Final evidence (the scope run in full once more on the final code, `83282930`)

```
Verified: Unit plan — 1536/1536, exit 0, /tmp/machine-updates/runs/t05-unit2.xcresult; UI scope (GymsExercises plan +
  TemplateMachines, MachineLink, MachineRowOrder, NoMachineNotes, DumbbellCounterpart, CoreLoop, ExercisePreset,
  LivePrefill, Barbell, with the warm-up, 2 workers) — 129/130, exit 65, /tmp/machine-updates/runs/t05-ui-scope2.xcresult,
  the one failure the known one below; server 341/341 + 21 node tests, exit 0 (t05-server.log); Codex's own runs in both
  reports. Captures: captures/05/ (lists with photos, the machine page, its menu and alert, the consent) and
  captures/05/lists/ (the Equipment sheet, a template's Machines tab and Deleted Machines from this run, no photos there).
  Earlier: round 1 code — Unit 1533/1533 (t05-unit.xcresult), UI scope 127/130 (t05-ui-scope.xcresult); fixes 58/58 and
  11/11 (t05-fix1, t05-ui-fix1).
Not verified: the real camera and photo library (Take Photo / Choose Photo use a drawn stand-in in UI tests); the phone;
  spoken VoiceOver; the deployed privacy page (not deployed); SQLite free pages or WAL contents after a removal (the claim
  is row level).
Known flaky: FloodlightExercisesUITests/testMachinePageExerciseRowOpensTheExercise — "Timed out while evaluating UI query",
  fails on build 23's code too (deferred work).
```
