# 01 — Machines first, Add Machine on top, the photo is what you saw

Type: feature
Status: in progress — built on `ericlee4992/machine-01-quick-fixes`, not yet reviewed ([overnight rules](../overnight.md))
Driver: Orca
Implementer: Claude; Reviewer: Codex.
Spec: [machine updates](../spec.md)

## What changes

1. **Tabs:** Add Exercise reads Machines | Exercises and opens on Machines, in a workout (`AddExerciseSheet`) and in a
   template (`TemplateEditorSheet`). Amends D65 and D66. With no gym there are no machines, so it opens on Exercises.
2. **Add Machine… sits at the top** of the Machines tab, above the list (`AddByMachineSheet`, `TemplateMachinesTab`), and in
   the Equipment sheet (`MachinePickerSheet`) so the three agree.
3. **The scan uses the whole camera view:** the corner brackets and the dimming around them go, and the photo is cropped to
   exactly what the screen showed at the shutter. Cause: the preview fills the screen and cuts the photo's sides
   (`resizeAspectFill`, `LabelCameraView`), while the full photo is kept and sent. The crop is what the AI gets and what
   every later step shows.

## Care

- The crop is in the upright photo, by the same aspect-fill arithmetic as `LabelFramingBox` (a first version there once read a
  sideways strip). Controls drawn over the preview do not count as cropped out. A library photo is not cropped.
- `LabelCameraView` also serves Scan Food: its photo, label box and barcode band must not change.
- The simulator has no camera: the crop is unit-tested, and the real result is a phone check.

## Done when

Unit tests for the crop (portrait, wide and tall views); UI tests for the order, the opening tab with and without a gym, and
Add Machine's place; captures; Codex clear.

## Built (2026-12-20)

Recorded as [D99](../../../docs/DECISIONS.md#december-20--machines-first-and-the-scan-is-what-you-saw) (amends D65, D66, D56).

- **Tabs:** `AddExerciseTab` (order, titles, opening tab) and `AddExerciseTabPicker` are the one definition, used by the workout's
  sheet and the template's picker; both had "0 = Exercises" of their own.
- **Add Machine…:** `AddMachineRow` above the list in `AddByMachineSheet` and `MachinePickerSheet`; under the gym menu in
  `TemplateMachinesTab`.
- **Scan:** `LabelCameraController` reports the preview's size at the shutter tap with the photo (`CapturedLabel.shownIn`);
  `EquipmentPhoto.asShown` cuts the upright photo to `LabelFramingBox.visibleRegion`, in the one place the camera's photo enters
  (`IdentifyEquipmentSheet`'s `onPhoto`). Brackets and dimming are gone. `CapturedLabel.image` stays the full photo, so Scan Food
  still maps its own box into it.
- **Fixture:** the simulator's stand-in camera now fills the screen with a drawn 3:4 scene and answers the shutter through the same
  callback, so the cut runs there too; an orange post down each side of the full photo must never be seen.

### Decisions made while building

- A gym with no machines yet opens on Machines (Add Machine… is there). "No gym" for a template means no gym exists at all.
- The picture while identifying, and beside an error, is shown **whole** in its own shape and without brackets: filling a wider
  frame would cut its top and bottom again. Scan Food's is unchanged. The two small pictures later (beside the answers, on
  "Added") still fill their frames; ticket 03 redraws the first.
- The gym page's own Add Machine… row stays where it is (the ticket names three places).

### Tests whose expectation changed (new behaviour, not a weaker check)

- `FloodlightLiveUITests.captureListEnd`: "it opens on Exercises" → opens on Machines, Machines first, Add Machine… above the list.
- `LiveRecentUITests`, `addTemplateExercises`: switch to Exercises first (`showAddExerciseList`).
- `TemplateMachinesUITests.pickStation`: no tap on Machines needed; it must already be selected.
