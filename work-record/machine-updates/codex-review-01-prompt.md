# Codex review — machine updates 01, round 1

You are the independent reviewer (T6); Claude implemented. Repository: `/Users/ericlee06/orca/workspaces/Health App/machine-updates`,
branch `ericlee4992/machine-01-quick-fixes`, diff **`e149595f..HEAD`** (`e149595f` is `origin/main`). The first five commits are the plan
for all six tickets (docs only); the app change starts at `fc7039ee`.

This session reviews all six machine-updates tickets, one after another. This brief is ticket 01 only. The run is unattended: do not
ask questions; decide and write.

## Read first

`AGENTS.md`; `work-record/machine-updates/issues/01-quick-fixes.md`; `work-record/machine-updates/spec.md` and `overnight.md`; D99, D65, D66, D56 in
`docs/DECISIONS.md`; the Add Exercise and AI equipment recognition bullets in `docs/SPEC.md`.

## Questions

1. **The cut is what the screen showed.** `LabelFramingBox.visibleRegion` / `photoRegion` (`WorkoutTracker/Features/Gyms/LabelFramingBox.swift`),
   `EquipmentPhoto.asShown` (`IdentifyEquipmentSheet.swift`), and the preview size taken in `LabelCameraController.capture` (`LabelCameraView.swift`).
   Is the arithmetic the preview's (`resizeAspectFill`, centred)? Is the size the preview's own, including the bottom safe area? A photo whose stored
   pixels are sideways, or whose scale is not 1? Can a capture be paired with another request's size?
2. **One path.** Does every camera photo go through the cut before it is sent AND shown, and no library photo? Can the full photo still
   reach the AI, or a later step?
3. **Scan Food is unchanged.** `CapturedLabel.image` is still the full photo, `visionRegion` gives the same numbers after the refactor, its barcode
   band, focus point, brackets and `ScanPhotoHero` look the same.
4. **The opening tab.** `AddExerciseTab.opening`, `AddExerciseSheet.init`, `TemplateExercisePicker.tab`: with a gym, without one, at a gym with no
   machines, with only deleted gyms; state kept or lost on switching; a stale tab when the sheet is opened again.
5. **Add Machine… on top** in the three lists, with an empty list too: does anything that depended on its old place break (New Machine's Add and
   Log closing the sheet, the failure alert, delete actions)?
6. **Screens** (`captures/01/`): default and AccessibilityL, light and dark. Is anything cut off or hard to read now that the camera is not dimmed?
7. **Tests:** the ticket lists every changed expectation. Is any of them a weaker check? Does the fixture camera prove the wiring, or only itself?
8. **Claims:** D99, SPEC, README, the ticket and doc comments against the code.

## Run

- The affected unit suites: `LabelFramingBoxTests`, `LabelCropTests`, `LabelCropRenderingTests`, `ScanPhotoAsShownTests`, `AddExerciseTabTests`.
- UI, round 1: `FloodlightScanUITests/testThePhotoIsWhatTheCameraShowed`, `FloodlightScanUITests/testScanMachineAddsTheMachineDirectly`,
  `TemplateMachinesUITests`, `LiveRecentUITests`, `FloodlightLiveUITests/testCaptureListEndLightDefault`,
  `CoreLoopUITests/testFinishingAnEmptyWorkoutDiscardsItAndSaysSo`.
- On **WT-Redesign-2** (`EB4328A1-87BD-4850-A3B2-A6E604701F1C`), `-derivedDataPath /tmp/wt-machine-codex`, `-collect-test-diagnostics never`; run
  `scripts/prepare-test-simulator.sh EB4328A1-87BD-4850-A3B2-A6E604701F1C` first. Leave WT-Floodlight and WT-iPhone27 alone. The author runs nothing
  heavy while you work. Keep the derived data for the next tickets.
- The author's results are in the ticket under *Evidence*: inspect them.

## Rules

Change nothing but the report. No phone, Apple account, backups, deploys or desktop control. No test may be weakened.

## Report

`work-record/machine-updates/codex-review-01.md`: numbered findings with severity P0–P3, file:line, the failure scenario and a suggested fix; what you ran, with counts
and exit codes; a last line that is exactly `Verdict: clear` or `Verdict: not clear`.
