# Machine updates 01 · Independent review, round 2

Reviewed `655e7e8f..0e2bc271` on `ericlee4992/machine-01-quick-fixes` against the [round 1 report](codex-review-01.md) and amended D99.

## Findings

No new P0–P3 findings. All three round 1 findings are resolved.

1. **Late photo or error (P1) — resolved.** `WorkoutTracker/Features/Gyms/LabelCameraView.swift:198–224,265–289,325–330`. Both preview dimensions must be positive. The settings ID travels with the request and size, and the delegate uses the resolved ID. A session or output unavailable at dispatch, decode failure or capture error completes only its own request. The main queue consumes the match once. An old callback leaves a newer tap pending and cannot interrupt its one-shot focus. Continuous focus resumes on the serial session queue when no tap is pending. Stop clears the tap on main and invalidates outstanding focus waits on the session queue. The four controller tests exercise late success, late failure, unreadable input, duplicate delivery and stop. Scan Food retains its own mode, box and full image. One unchanged limit at line 223 is that a session which stops on its own during focus exits silently. Scan Machine has a timeout, while Scan Food may need to be dismissed and reopened in that case.
2. **Scan Food layout (P2) — resolved.** `WorkoutTracker/Features/Gyms/Scan/ScanPieces.swift:49–58,549–557,601`. Only the machine hero gets a fitted aspect ratio. The author’s `ui9` label-reading and label-not-found captures show the full-width food tile again at default and AccessibilityL. The latter retains the original 300-point height and aspect fill, which can crop the label vertically. The tile exposes its own image element with the previous label and trait. The consent, result and Added containers keep their existing accessibility grouping. I also inspected the machine captures in `ui7`.
3. **Archived gym (P2) — resolved.** `WorkoutTracker/Domain/EquipmentLifecycle.swift:41–48` and `Features/ActiveWorkout/{AddExerciseSheet.swift:32, AddByMachineSheet.swift:45, MachinePickerSheet.swift:17}`. Both workout routes to New Machine, including its scan, use the same gym eligibility check as the opening tab. An empty active gym still qualifies. The original workout relationship, exercise recents, existing entry machines, free-weight choices and snapshots remain available. The regression test deletes the gym while minimized, resumes and checks both pickers.

## Evidence

WT-Redesign-2, iOS 27.3, Full plan with focused selections, `/tmp/wt-machine-codex`, diagnostics collection disabled. Preparation and `git diff --check 655e7e8f..HEAD` exited 0.

| Independent check | Result | Exit | Result bundle |
| --- | --- | --- | --- |
| build-for-testing | Succeeded | 0 | `/tmp/wt-machine-01b-codex-build.xcresult` |
| ScanPhotoAsShown (5), ShutterInFlight (4), EquipmentLifecycle (13), AddExerciseTab (1), LabelFramingBox (9) | 32/32 | 0 | `/tmp/wt-machine-01b-codex-unit.xcresult` |
| FloodlightLive/testADeletedGymOffersNoMachines, ScanFood/testCaptureLightDefault, FloodlightScan/testThePhotoIsWhatTheCameraShowed | 3/3 | 0 | `/tmp/wt-machine-01b-codex-ui.xcresult` |

I checked the author’s status files and xcresults under `/tmp/machine-updates/runs/`. `unit3` passed 1451/1451 (exit 0). `ui7` passed 23/24 (exit 65). Its activity log shows the deleted-gym test failed waiting for `resumeWorkout`. The corrected test returns to Train before searching and passed in `ui8` (1/1, exit 0) and `ui9` (84/84, exit 0). No skips.

- **Verified** — Independent build and all 35 selected tests passed. The author’s failed run is accounted for.
- **Not verified** — Physical camera framing, hardware focus timing, actual interrupted capture and spoken VoiceOver output. The simulator exercises callback handling and accessibility frames.
- **Known flaky** — None observed.

Verdict: clear
