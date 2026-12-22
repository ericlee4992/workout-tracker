# scan-unknown-machine 01 — Codex review, round 1

Reviewed `2c72a0fe..05f8dc3369c3fbfd179d92f7f0e9581ef0fac19b` on `ericlee4992/simple-unknown-machine`, against D96, the ticket and the decisions named in the brief. The working checkout was clean at `10930fc7b0e38deda52a2b1fd60472c5bd6172cb` when review began; its only change after the requested tip is STATE. The independent iOS build/tests use an unmodified `git archive` of the requested tip at `/tmp/wt-scan-review-05f8dc33`. Only this report is changed in the repository.

## Findings

1. **P2 — Undo the failed workout insertion before offering Add and Log again.** `WorkoutTracker/Features/ActiveWorkout/AddByMachineSheet.swift:116–119`.

   The new callback calls `WorkoutSession.addEntry`, which inserts an `ExerciseEntry` and its first `SetRecord` into the screen's context and then saves (`WorkoutTracker/Domain/WorkoutSession.swift:212–215`). If that save throws after the machine's isolated save succeeded, neither the callback nor the form/scan catch removes those pending objects. `MachineAddAttempt` remembers only the machine/exercise IDs, so pressing Add and Log again executes `addEntry` again: the successful retry saves both workout entries. Cancelling after the failure also leaves the first pending entry available for a later save/autosave. The isolated machine context's rollback does not protect this second context. This breaks the new flow's failure/retry behavior even though it correctly avoids a duplicate machine.

   **Fix:** make the workout insertion failure-safe, undoing exactly the new entry/set and their inverse relationships on failure (preserve unrelated pending workout edits), or retain and retry the exact entry as part of the attempt. Add an integration regression that fails the workout save after successful machine creation, retries, and asserts one machine, one exercise, one workout entry and one set; also cover cancelling after that failure. The existing `anAttemptCreatesOnceThoughWhatFollowsFails` uses a throwing closure with no real insertion, so it cannot detect this.

2. **P2 — Keep the editable answers consistent with the saved attempt.** `WorkoutTracker/Domain/MachineDraft.swift:261–265` (callers: `WorkoutTracker/Features/Gyms/NewMachineForm.swift:151–155`, `WorkoutTracker/Features/Gyms/IdentifyEquipmentSheet.swift:225–229`).

   After the machine saves but resolution/logging fails, all the fields remain editable and the scan still offers Take another photo. Once `created` is set, however, `run` never evaluates the closure containing the current draft again. For example, save Chest Press / Hammer Strength, hit the workout-save failure, change the fields to Leg Press / Panatta, and retry: the screen promises Leg Press on Panatta but resolves and logs the original Chest Press machine. Category and unit edits are ignored too. Retaking a photo has the same problem because `reset()` intentionally preserves the attempt; cancelling the scan returns to the form's separate, older draft while sharing that same saved attempt (`NewMachineForm.swift:77–83`).

   **Fix:** represent the post-save/retry state explicitly. Either reconcile edits into the same saved machine with proper exercise/link updates before logging, or show the saved answers and lock replacement edits/retake while offering an explicit retry of that saved machine. Keep the form and scan synchronized across cancellation; do not fix this by merely clearing the attempt and creating a duplicate machine. Add regression coverage for editing after a post-save failure, retaking, and returning to the parent form.

3. **P2 — Do not truncate a matched catalog model before checking its silent link.** `WorkoutTracker/Domain/MachineDraft.swift:131–137`.

   `linkedIDs` contains the model's entire exercise list, but `prefix(exerciseLimit)` displays/resolves only six rows. `CatalogLink.exerciseIDs` still contains all seven/eight IDs, so `linkHolds` is false even when the user changes nothing. Creation then saves a model-less machine with only the six surviving exercises, losing the catalog's shared-history fallback and its remaining movements. This affects **13 shipped catalog models**, not just hypothetical data: Hammer Strength HD Perimeter has seven (Hanging Knee Raise disappears), and Hoist MotionCage Package 1 MC-7001 has eight (Dip and Hanging Knee Raise disappear). The user cannot repair this on the result screen because the row limit also hides Another exercise at six.

   **Fix:** reconcile the six-row limit with inherited catalog lists so an untouched exact match preserves the whole model and its exercises—for example, apply the proposal/manual-add limit separately from inherited model-owned rows. Do not silently treat truncation by the app as removal by the user. Add a regression using one of the real seven/eight-exercise models that verifies its initial draft retains the link and its saved machine supports the full list.

Finding 1 is established by tracing the real mutation and retry paths; I did not inject a disk/save failure into the UI. Findings 2 and 3 also have an executable pure-logic reproduction described below. The passing normal-path tests do not verify recovery from an actual workout-save failure.

## Scope notes

- The optional category is additive and does not introduce a CloudKit uniqueness/relationship violation. The build-21 fixture and safety-copy detection tests cover the format transition; export includes the category and has a missing-field decoding test. The migration test checks selected row counts (workouts, sets, settings notes, machines), nil categories and rereading a saved category; it does not prove every entity/relationship in the fixture is unchanged.
- Reviewed exact-name disambiguation, deduplication of new names, seeded-only identity resolution, removal of the silent link when its required exercises/model change, the empty-model-list fallback, and D93 extra links. The oversized catalog-list case is finding 3; no additional finding in the other listed paths.
- The server change adds the category to the response schema/instructions. The app still decodes the old response without it. The outbound photo/candidate payload and consent/session checks do not add private user or Health data.
- Inspected real default and AccessibilityL New Machine and identified-scan captures exported from the author's `build/ui-rerun.xcresult`. No new blocking layout finding. This was artifact inspection, not desktop control.

## Independent verification

Xcode 27.2 (`27B52`); prepared **WT-Redesign-2**, `EB4328A1-87BD-4850-A3B2-A6E604701F1C`, with `scripts/prepare-test-simulator.sh` (exit 0). Derived data: `/tmp/wt-scan-unknown-codex`. Commands ran in the pinned archive unless stated otherwise.

| Check | Result | Evidence |
|---|---|---|
| `xcodebuild … -testPlan Full build-for-testing` | Passed, exit 0 | `/tmp/wt-scan-review-build.log`, `.exit` |
| `xcodebuild test-without-building … -testPlan Unit -parallel-testing-enabled NO` | **1431/1431**, 0 failed/skipped, exit 0 | `/tmp/wt-scan-review-unit.xcresult`, `/tmp/wt-scan-review-unit.log`, `.exit` |
| `xcodebuild test-without-building … -testPlan GymsExercises` with the named UI selection below, serial | **12/12**, 0 failed/skipped, exit 0 | `/tmp/wt-scan-review-ui.xcresult`, `/tmp/wt-scan-review-ui.log`, `.exit` |
| `cd server && npx vitest run test/ai.test.ts` | **79/79**, exit 0 | `/tmp/wt-scan-review-server.log`, `.exit`; ran in the working checkout, whose server tree is identical to the pinned tip |
| `python3 scripts/test-plans.py --check` | Passed, exit 0 | Plan consistency checked |
| `git diff --check 2c72a0fe 05f8dc33` | Passed, exit 0 | Diff whitespace checked |

UI selection: all **NewMachineUITests** (10/10), plus **FloodlightScanUITests/testEditingTheScannedModelSavesItAsTypedWithoutTheLink** and **FloodlightScanUITests/testScanMachineAddsTheMachineDirectly** (2/2). Both xcodebuild test runs use `-destination 'platform=iOS Simulator,id=EB4328A1-87BD-4850-A3B2-A6E604701F1C' -derivedDataPath /tmp/wt-scan-unknown-codex -parallel-testing-enabled NO`; the UI run also uses `-collect-test-diagnostics never`. Counts and failure lists were read from each xcresult's `test-results summary`, in addition to the shell exit files.

Additional diagnostics, outside the repository:

- `/tmp/wt-scan-review-pure.swift` (run with `swift -swift-version 5`, exit 0; output `/tmp/wt-scan-review-pure.log`) uses the pinned source's actual pure `MachineDraft`, identity resolution, name comparison, category and `MachineAddAttempt` code, with value stubs replacing the persistence types. It loads the shipped SeedCatalog, confirms unique exact resolution for all 13 oversized models, then observes `canSave == true` and `linkHolds == false` on every untouched generated draft. It also confirms that a retry after `then` throws never reads the revised creation closure and returns the original exercise IDs. This is not a persistence or UI integration test.
- `/tmp/wt-scan-review-save-readonly.swift` (exit 0; output `/tmp/wt-scan-review-save-readonly.log`) confirms SwiftData's relevant failure semantics using a disposable macOS store: after two caught read-only save errors, both inserted rows remain pending in the same context (counts 1, then 2). The app's actual insertion/callback was source-traced, not run in this diagnostic. An initial SQLite-trigger diagnostic (`/tmp/wt-scan-review-save-semantics.swift`) terminated inside CoreData with exit 133; that artificial trigger approach is not used as app evidence.

## Author evidence inspected

Read the actual xcresult summaries, including failures, rather than relying on the ticket's success counts:

| Bundle under this worktree's `build/` | Observed result |
|---|---|
| `unit2.xcresult` | Passed, 1431/1431 |
| `nm1.xcresult` / `nm2.xcresult` | Initial run 4 passed / 6 failed; subsequent six-test run 6/6 passed |
| `ui-rerun.xcresult` | 50 passed / 1 failed; failure is `ExercisePresetUITests.testChangingPresetClearsPrefilledInputsBeforeTheyCanBeLogged` |
| `ui-preset1.xcresult` | Rerun class 4/4 passed |
| `ui-AskAIUITests.xcresult` | 31/31 passed |
| `ui-FloodlightGymsUITests.xcresult` | 12/12 passed |
| `ui-FloodlightAIAccessUITests.xcresult` | 6/6 passed |
| `ui-FloodlightScanUITests.xcresult` / `ui-FloodlightScanUITests-rerun.xcresult` | 19 passed / 1 timed-out tap in `testCaptureOutcomesLightAccessibility`; that test then passed alone, 1/1 |

These are xcresult outcomes; I did not find separate shell exit-code files for those author runs. The independently executed commands above have their actual shell exits recorded.

## Verification boundary

Verified: pinned-tip build-for-testing — exit 0; Unit — 1431/1431, exit 0, `/tmp/wt-scan-review-unit.xcresult`; NewMachineUITests + the two named FloodlightScan tests — 12/12, exit 0, `/tmp/wt-scan-review-ui.xcresult`; server AI tests — 79/79, exit 0; plan/diff checks — exit 0; standalone diagnostics as qualified above.

Not verified: recovery from a real workout-save failure in the app UI; live signed-in recognition against the deployed server; physical-device/CloudKit behavior; VoiceOver by ear. The remaining FloodlightScan UI methods and other caller UI classes were inspected through author artifacts rather than independently rerun. No phone, account, backup, deploy or desktop-control actions were performed.

Known flaky: no flake observed in this independent test run. Author artifacts contain the preset-sheet failure and the scan AccessibilityL capture timeout listed above, both passing their subsequent reruns; the initial `nm1` failures predate the corrected scan identifiers.

Verdict: not clear
