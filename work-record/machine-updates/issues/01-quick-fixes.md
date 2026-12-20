# 01 — Machines first, Add Machine on top, the photo is what you saw

Type: feature
Status: ready-for-agent — the user's go 2026-12-20 ([overnight rules](../overnight.md))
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
