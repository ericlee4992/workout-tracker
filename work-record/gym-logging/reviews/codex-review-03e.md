# Gym logging 03 · Independent review, round 5

Reviewed `38b1e025..3c490d1c` and the feature delta `83766c36..3c490d1c` on `ericlee4992/gym-03-plates-per-side`. The checked-bar correction and receipt test are fixed. I agree with separating the pre-existing workout lifecycle failures into refused-saves 01. **One branch-specific data-loss path remains in the new switch.** Paths beginning with `Domain/` and `Features/` are relative to `WorkoutTracker/`.

## Findings

1. **P1 — A refused One side switch can erase previously entered weights on the next unrelated write.** `Domain/WorkoutSession.swift:1077–1087`, `Domain/WeightEntry.swift:134–145`, `Domain/ModelLiveness.swift:11–27`, `WorkoutTrackerTests/WeightEntryTests.swift:674–692`. This is the risk identified at `work-record/gym-logging/issues/03-plates-per-side.md:190`. The underlying save defect predates the branch. The transition that clears every open unknown weight is new here. Clearing after a successful choice is deliberate under D108. The same clearing after a refusal loses data the app still presents as saved.

   I removed the prefill timestamps from two Incline drafts in a temporary copy of the build 24 fixture before migration, modelling a typed 60 × 10 and 60 × 8. I let the persistent store itself refuse `chooseWeightEntry(.perSide)`, restored write access, and read the store in a separate container. Both 60s were still present. SwiftData reported no pending changes in the original context, while its backing context still had changes. I then committed only 12 reps on the third draft with no intervening fetch in the original context. A fresh reader found **both 60s gone**, with 10 and 8 reps left, and those rows marked per side. Saving only workout notes reproduced the loss. With known totals the refused mode could stick without changing the total. With all rows checked the switch's automatic row could appear later.

   **Scope and controls.** This reproduced through the production service on iOS 27.3. I did not reproduce loss by tapping a second field in the rendered screen. In those runs the backing changes had cleared before the next write. A same-context fetch between the two operations also prevented the leak in a direct probe. Waiting or processing pending changes alone did not. The existing test throws before the store attempts the write, which also leaves the original pair intact. The result depends on operation order. A redraw or incidental fetch should not be required for preservation.

   **Suggested fix.** Isolate both paths of the new mode switch after flushing typed values. Resolve the exact entry in a short-lived writer, discard the failed writer, and make the view adopt the new state only after success. In my isolated-writer controls, later edits preserved the unknown and known weights and added no refused row. Cover a real store refusal, a same-context sibling or notes save without a fetch in between, then a fresh read. Include the automatic-row case. This can be addressed independently of redesigning Finish, recovery or Cancel.

2. **P3 — Clarify the draft marker and the failure record.** `docs/SPEC.md:178`, `Domain/WorkoutSession.swift:769–785,1077–1087`, `work-record/refused-saves/issues/01-a-refused-save-changes-nothing.md:11–19`. SPEC says every other set has nil mode, although open sets on other equipment can store `.total` until logging. The switch comment should mention the unknown-weight exception. The new ticket captures the important risks but says the new workout was taken back. After the revert, `startWorkout` inserts then saves directly at lines 79–83, with no cleanup on throw. Distinguish this from `saveNewSet`'s exact removal. Qualify “the next save of anything” as a subsequent save through the affected context **can** persist all or part of the rejected write. Include failed completion as well as uncheck, and test without an intervening fetch. The warning on `saveWhole` correctly identifies the lower-layer problem. Qualify its opening guarantee and the “nothing in it to write” claim on `saveNewSet` to agree with that warning.

## Scope and prior findings

- **Finish, start and recovery.** I compared the lifecycle block in `WorkoutSession.swift`, `ActiveWorkoutView.finishTapped` through `reopenActivity`, and `stopHeartRate` byte for byte with local main `83766c36`. They match. `TemplateDrift.swift`, `WorkoutStartFlow.swift` and `WorkoutHeartRateCoordinator.swift` are also identical. The only feature changes in `ActiveWorkoutView` are to the activity cache inputs. The former failed-Finish alert and its stay-open behavior are gone. Round 4 findings 1, 2 and 4 remain real baseline concerns. The generic issues can be tracked separately. The specific switch effect in finding 1 above is additional.
- **Checked corrections.** I exercised 72 combinations across selectorized, rack with and without a bar, free weight, assisted, plate per-side, plate total and unlabelled rows. I checked live corrections, the unit control with and without typed input, reps, History edits, an assisted-to-weighted load-type correction, running and finished JSON/CSV, category changes, fresh reads and the next check. Bar-mode unit changes were refused as intended. I found no path in these corrections that changed the mode of an already logged set. History's new-row inheritance at `HistoryEditing.swift:248–258` initializes a new row. It does not rewrite the original. Unchecking and logging again is a new completion.
- **The original 45 → 135 failure.** On the rendered production card, both corrected and uncorrected bar histories now started the reclassified machine on One side with an empty box and no bar. Selecting Total, typing 45 and checking stored **45 lb**, nil bar and `.total`. The new test also covers a contradictory pre-existing bar and mode. The activity key includes the mode, and both history filters exclude bar rows.
- **Other controls.** The 486 undo steps, 36 settlement combinations, screenless build 24 commands, category edits, indirect machine move, rack carry and save-count probes passed their intended checks. D108 covers the open versus checked distinction. The receipt test now stops at the top, checks that the sheet is still open and passed the light AccessibilityL case.

## Verification

WT-Redesign-2, iOS 27.3, derived data `/tmp/wt-gym03-codex`. I inspected status files, logs and xcresult summaries. No skips. Bundle names expand to `/tmp/wt-gym03e-codex-<name>.xcresult`.

| Independent check | Result | Exit | Bundle |
| --- | --- | --- | --- |
| Simulator preparation, both diff whitespace checks, test-plan consistency | Passed | 0 each | — |
| Build for testing | 0 errors, 25 warnings | 0 | `build` |
| Selected unit tests, 60 suites | 748/748 | 0 | `unit` |
| PlatesPerSide 10, Barbell 3, FloodlightFinish 8, two workers | 21/21 | 0 | `ui` |
| Corrected rack and control | 2/2 | 0 | `correct_ui` |
| Refused switch in the workout, isolated card, queued synthetic sample and automatic row | 10/10 | 0 each | `reject_ui`, `reject_final`, `cardonly`, `sensor`, `autoadd` |

The supplemental UI runners were serial and used disposable stores. I removed the temporary simulator hosts. The 11 replay runs and six additional service probes completed with exit 0. Their logs record observations, including the failed preservation checks above. Under `/tmp/wt-gym03e-codex-`, see `run-*.log`, `matrix.log`, `migratedtap.log`, `tap.log`, `yield.log`, `fetch.log` and `isolated.log`. The store was made read-only only for the refusal on the relevant test copy.

**Author evidence inspected.** `/tmp/wt-gym03-u11-{A,B}.xcresult` passed 825/825 and 877/877 with 1,702 distinct tests. `/tmp/wt-gym03-ui7-{1,2}.xcresult` passed 27/27 and 23/23. All four logs show success. The ticket reports exit 0 each. Separate numeric author status files were unavailable. [GitHub run 51698606140](https://github.com/ericlee4992/workout-tracker/actions/runs/51698606140) finished successfully at `3c490d1c`, 1,702/1,702.

**Not verified** on a physical phone or with real sensor input. No flaky project test observed in my runs.

Verdict: not clear
