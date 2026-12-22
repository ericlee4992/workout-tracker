# 01 — Machines first, Add Machine on top, the photo is what you saw

Type: feature
Status: done — Codex round 2 clear 2026-12-20, merged into `main` from `ericlee4992/machine-01-quick-fixes`; in build 24 (2026-12-21); a phone check is open ([overnight rules](../overnight.md))
Driver: Orca
Reviewer session: Codex terminal `term_881d4a0b-cd31-4274-ad51-4dbc03025af4` (all six tickets)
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

### Screens

[Lists](../captures/01/) (Add Exercise → Machines, a template's Machines tab, the Equipment sheet) and the scan (camera, identifying,
error, answers, Added): `lists-*` and `scan-*`, light and dark, default and AccessibilityL. The camera is the drawn stand-in, on purpose a
white wall: the hardest background for the white buttons, which carry their own dark shade now that nothing dims the picture.

## Evidence

Scope (DEVELOPMENT → Verification scope): the sheet every workout and template adds exercises with, so every UI class that opens Add
Exercise, the template picker, the Equipment sheet or the scan; the Scan Food tests that use the shared camera and photo views; the Unit plan.
WT-Floodlight, iOS 27.3, results in `/tmp/machine-updates/runs/`.

- **Before the change** (`d8c691ab`, the first UI run on iOS 27.3): CoreLoop, FloodlightLive, TemplateMachines, FloodlightScan, NewMachine,
  LiveRecent — 62/62, exit 0, `base-ui.xcresult`.
- **The new wiring test bites:** with the cut taken out, `testThePhotoIsWhatTheCameraShowed` fails (shape 0.7495 against 0.4926), `mut.xcresult`.

```
Verified: Unit plan — 1446/1446, exit 0, unit2.xcresult (the final app code)
Verified: FloodlightScanUITests — 21/21, exit 0, ui6.xcresult (the final app code)
Verified: FloodlightLive, TemplateMachines, 2 of FloodlightScan — 33/33, exit 0, ui5.xcresult (before a height at AccessibilityL on the scan's photo)
Verified: the other classes, whole or in part (CoreLoop, NewMachine, MachineLink, MachineRowOrder, MachineDeletion, ExercisePreset, HistoryTemplate,
  HistoryEditing, HistoryEditFlows, ProgressChart, DumbbellCounterpart, HeartRate, HeartRateSummary, Cardio, Barbell, WorkoutName, NoMachineNotes,
  TemplateDetail, FloodlightWorkoutTab, CodexScreenshot, 6 of AskAI, 5 of ScanFood, 8 of RedesignScreenshot) — 140/140 with FloodlightScan,
  TemplateMachines and LiveRecent, exit 0, ui4.xcresult (before the same height change and one comment)
Not verified: the cut on a real camera, and the buttons over a real gym — a phone check (the simulator has no camera)
Known flaky: none seen
```

### Codex round 1 — not clear (1 × P1, 2 × P2)

[Report](../reviews/codex-review-01.md), on `655e7e8f`. All three accepted and fixed:

1. **P1, a late photo taken for the next tap** (the single "pending" slot is older than this ticket; the cut would also have used the
   wrong tap's size). `ShutterInFlight` ties the tap to its capture's `uniqueID`: a photo or failure of an earlier tap answers nothing,
   and stopping the camera clears it. A view with no height no longer takes a photo either. Tests: `ShutterInFlightTests` (4, through the
   controller: tap A, tap B, A's late photo or failure, then B's).
2. **P2, Scan Food's label photo had become a square** (`aspectRatio(nil)` fits the content's own shape). The shape is applied only when
   there is one. Test: `assertLabelPhotoFillsItsSpace` in both `ScanFoodUITests` captures, while reading and on failure. For it, the
   photo's accessibility frame is now the tile's, not the overflowing picture's.
3. **P2, a gym deleted during the workout still opened on Machines and took new machines.** `Workout.gymForMachines` (nil for a deleted gym;
   the workout keeps its link) is what the opening tab, the Machines tab and the Equipment sheet use. Tests:
   `EquipmentLifecycleTests.aDeletedGymTakesNoMachinesFromARunningWorkout`, `FloodlightLiveUITests.testADeletedGymOffersNoMachines`.

## Evidence, round 2

```
Verified: Unit plan — 1451/1451, exit 0, unit3.xcresult (the round 2 app code)
Verified: FloodlightScanUITests and the two ScanFood captures — 23/23 in ui7.xcresult (exit 65: its 24th test, the new deleted-gym one, looked for
  Resume on the wrong tab; the test was corrected, no app code changed, and it passes: 1/1, exit 0, ui8.xcresult)
Verified: FloodlightLive, MachineDeletion, MachineRowOrder, MachineLink, CoreLoop, NewMachine, ScanFood, TemplateMachines, LiveRecent — 84/84, exit 0,
  ui9.xcresult
Verified: FloodlightAIAccess (missed by the first selection: it drives the scan too) and 6 scan tests of AskAI — 12/12, exit 0, ui10.xcresult
Not verified: the cut, a late photo and the buttons on a real camera — a phone check
Known flaky: none seen
```

### Codex round 2 — clear

[Report](../reviews/codex-review-01b.md), on `0e2bc271`: all three findings resolved, no new ones; its own build, 32 unit and 3 UI tests passed. It names one older
limit, left for later ([deferred work](../../deferred-work.md)): in Scan Food, a camera session that stops by itself while focusing gives no
message, and the sheet may have to be closed and opened again (Scan Machine gives up after ten seconds and says so).

## Handoff

Nothing left to build. Open: the phone check under *Not verified*. The next ticket is [02](02-fold-at-start.md), with notes from this one at its end.
