# Machine updates 01 · Independent review, round 1

Reviewed `e149595f..655e7e8f` on `ericlee4992/machine-01-quick-fixes` against D99, D56, D65 and D66.

## Findings

1. **P1 — A late capture can send the wrong photo on retry.** `WorkoutTracker/Features/Gyms/LabelCameraView.swift:182,290–297` and `IdentifyEquipmentSheet.swift:102–103,263–267`. Tap A, wait for the ten-second timeout, point at a different machine and tap B. The timeout clears the sheet’s ID while leaving the controller in place. B overwrites the single pending tuple. If A’s delegate callback arrives first, it consumes B’s ID and preview size, so the sheet accepts A’s pixels as B, sends them and drops B’s real photo. A late error can likewise fail B. The single-slot ID problem predates this change, and now also pairs the crop with the wrong shutter. Store `AVCapturePhotoSettings.uniqueID` alongside the request and size. Match it against `photo.resolvedSettings.uniqueID` before consuming or clearing the tuple on either outcome. Invalidate pending state on stop. Test A → B → late A success or error → B with distinct sizes and verify only B completes, with B’s size.

2. **P2 — Scan Food’s label photo now becomes a square.** `WorkoutTracker/Features/Gyms/Scan/ScanPieces.swift:556–559,586` and `WorkoutTracker/Features/Food/Scan/FoodScanFlow.swift:994`. When `whole` is false, `.aspectRatio(nil, contentMode: .fit)` still fits the stack’s ideal aspect ratio. The old tile filled the available rectangle. In the author’s `ui4.xcresult` attachments `n7-label-reading-light-default` and `n7-label-reading-dark-axl`, the square leaves large vertical gaps at default size and narrows the photo and brackets at AccessibilityL. The top of “Nutrition Facts” is clipped. The same square appears on label failure. This contradicts the ticket’s unchanged Scan Food claim. Apply the aspect-ratio modifier only in the whole-photo branch. Keep the original unmodified stack for food. Check the label image frame against its available width and height in the reading and failure captures at both sizes.

3. **P2 — A resumed workout defaults to a deleted gym’s Machines tab.** `WorkoutTracker/Features/ActiveWorkout/AddExerciseSheet.swift:32`, `AddByMachineSheet.swift:45–65` and `MachinePickerSheet.swift:17–26`. Start at the only gym, minimize, delete that gym, resume and open Add Exercise. Archiving leaves the workout’s relationship intact (`Domain/EquipmentLifecycle.swift:164–167`). The new non-nil check opens Machines even though `activeMachines` returns nothing for that gym. The promoted Add Machine action still targets the deleted gym, and `Domain/MachineDraft.swift:190` resolves it by ID alone. A newly saved machine stays hidden until the gym is restored. Resolve a usable, unarchived gym consistently for the opening tab and picker actions, preserving the workout’s history link. Test that sequence and contrast it with a live gym with zero machines, which should still open on Machines and offer Add Machine.

## Other checks

- The preview layer tracks the controller’s bounds, including the safe-area extension. The centered aspect-fill math, upright rendering, scale preservation and Vision Y flip check out. Camera and fixture use the same sheet callback. Its cropped image supplies both the JPEG and later views. Library input goes straight to `identify`. The helper falls back to the whole image for a missing or degenerate preview. Both camera producers pass a size, although the real capture guard at `LabelCameraView.swift:177` checks only width. Reject zero height there as well to avoid sending an uncropped image if layout is incomplete. The full capture, food label mapping, focus and barcode band remain intact.
- The fixture exercises the sheet’s crop and display. Removing the crop breaks the shape assertion. It bypasses AVFoundation and the network, so it cannot catch finding 1 or verify the outgoing request itself. I traced the JPEG into `scanBody` separately.
- Templates exclude archived gyms and retain the gym, picks and search across tab changes. Both sheets keep tab selection local to the presentation. The live exercise search remains local to its tab and resets when it is removed, as before. Add Machine precedes all three lists and their empty states. Add and Log dismissal, the deferred failure alert and machine deletion remain attached to their original owners.
- I inspected all eight [capture sheets](../captures/01/). The enabled camera controls remain legible on the white fixture wall in both appearances and sizes. The fixture disables the torch. The identifying and error photos show the whole machine, and the two later thumbnails fill their frames as documented. I found no weakened existing assertion in the tab or list changes.

## Verification

WT-Redesign-2, iOS 27.3, `/tmp/wt-machine-codex`, Full plan with focused selections and `-collect-test-diagnostics never`. Simulator preparation and `git diff --check e149595f..HEAD` both exited 0.

| Independent run | Result | Exit | Result bundle |
| --- | --- | --- | --- |
| build-for-testing | Succeeded | 0 | `/tmp/wt-machine-01-codex-build.xcresult` |
| LabelFramingBox (9), LabelCrop (4), LabelCropRendering (4), ScanPhotoAsShown (5), AddExerciseTab (1) | 23/23 | 0 | `/tmp/wt-machine-01-codex-unit.xcresult` |
| Both requested FloodlightScan tests, TemplateMachines (5), LiveRecent (1), CoreLoop empty workout (1) | 9/9 | 0 | `/tmp/wt-machine-01-codex-ui.xcresult` |
| FloodlightLiveUITests/testCaptureListEndLight | 1/1 | 0 | `/tmp/wt-machine-01-codex-live.xcresult` |

The brief’s `testCaptureListEndLightDefault` matched no case in the first UI run. I ran the actual light/default method at `WorkoutTrackerUITests/FloodlightLiveUITests.swift:94` separately and checked the result by name.

I inspected the author’s status files and result bundles under `/tmp/machine-updates/runs/`. Baseline `base-ui` passed 62/62. `unit2` passed 1446/1446, `ui4` 140/140, `ui5` 33/33 and `ui6` 21/21, all exit 0 with zero skips. The intentional mutation `mut` failed 1/1, exit 65, with photo ratio 0.7495 versus preview 0.4926. The subsequent height edit only changed the machine branch of the accessibility layout.

- **Verified** — Build, 23 unit tests and 10 UI tests passed. Finding 2 is visible in the author’s captures. Findings 1 and 3 follow from the code paths.
- **Not verified** — Physical camera framing and controls, live network submission, delayed device callback timing and the archived-gym sequence on a running device.
- **Known flaky** — None observed.

Verdict: not clear
