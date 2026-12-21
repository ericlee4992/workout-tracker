# 05 — Keep a small photo of each scanned machine

Type: feature
Status: **in progress** — branch `ericlee4992/machine-05-machine-photos` (from `origin/main` `2e2478e1`); the user's go 2026-12-20 ([overnight rules](../overnight.md))
Driver: Orca
Implementer: Claude; Reviewer: Codex.
Spec: [machine updates](../spec.md)
**Stored-format change** (from build 23's `7084bb11…`). The user waived the phone backup for it (2026-12-20: "ignore all the backup
stuff"), so no Gate S.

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

- New unit suites with the guard, safety copy and notes-removal migration: 61/61, exit 0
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
