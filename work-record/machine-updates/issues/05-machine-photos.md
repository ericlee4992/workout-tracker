# 05 — Keep a small photo of each scanned machine

Type: feature
Status: ready-for-agent — the user's go 2026-12-20 ([overnight rules](../overnight.md))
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
