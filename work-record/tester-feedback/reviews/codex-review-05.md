# Tester feedback 05 — independent review, round 1

Reviewed `4b14df26..8b355803` on `ericlee4992/set-complete-crash`. Product changes are in `d4cf8c5a`; the difference from the brief's `5388b430` is review bookkeeping only. Claude implemented; Codex reviewed. No product or test files modified by this review.

## Findings

No P0–P3 findings requiring changes. The bounded crash fix is clear.

## Review questions

1. **Root cause:** the TestFlight stack identifies `ExerciseEntry.plannedRepsBySet` from the card's body. The simulator report and all four pre-fix hosted-test logs show the corresponding detached backing-data trap. Build 10's `toggleCompletion` stamps completion, snapshots and memory, then saves; it does not delete an entry or roll back the context. The active-screen deletion paths are Finish cleanup (including template-drift resolution and empty-workout discard), Delete Exercise, and Cancel's cascade. Recovery of stray workouts also uses finish cleanup, but is not a separate set-completion action. The actual user's tap sequence remains an inference, not proven by this crash stack.
2. **Card guard:** `body` checks liveness before evaluating `card`, including its modifiers and their argument expressions. The history task rechecks through `mySettingsMachine`. The four `@State` properties remain on the same `ExerciseEntryCard`, and the true branch remains stable while the entry is live; ordinary saves do not reset sheets. Delete Exercise runs synchronously and does not reread the deleted entry after the service returns. Bar/preset actions are not universally protected against an arbitrary stale callback; no reachable local deletion while those modal pickers are open was established. My settings saves a note against the captured machine/exercise, which entry deletion does not own or delete.
3. **Workout guards:** finished-but-retained workouts remain live; `isLive` is not a synonym for unfinished. Thus `reportFinished` still delivers the saved workout. Activity push/reopen retain exactly their previous context/deletion/finished checks. `stopHeartRate` still runs before finish/cancel deletion, so its normal `end(workoutID:)` path is unchanged. A save failure with a still-attached model does not newly fail this check; pre-existing finish/cancel failure handling is not made transactional by this patch. Badge, recent-exercise and header guards now exclude detached models. The brief slightly overstates the reach of `entries`: `WorkoutSession.nextSet(in:)` directly reads the workout, and `orderedEntries` sorts before the view filters. This is not a blanket guarantee that every workout property read is guarded, but no additional failure on these paths was established.
4. **Shared helper:** the food property/function bodies and evaluation order are unchanged. The new extension is internal, not public. No conflicting `PersistentModel.isLive` declaration was found in this checkout; the build verifies compatibility with the installed SDK. It also returns false for never-inserted models, so “differs only after saved deletion” is accurate for these persisted-screen callers, not for every possible model instance.
5. **Regression tests:** the four hosted cases exercise the real cards and the relevant domain operations in an on-disk store. Their pre-fix logs provide meaningful red evidence. The fixed 1.5-second settle and lack of an explicit assertion that a card actually rendered leave some scheduling sensitivity; `.serialized` serializes this suite, not every suite in the process. Windows are hidden and temporary store files are removed. A one-entry Delete Exercise case and an end-to-end planned-rest UI fixture would strengthen coverage, but the existing cascade and cleanup cases cover the guard's relevant distinction. Template-drift resolves through the same finish service.
6. **Adjacent holders:** `LiveSetRow` and `MachinePickerSheet` still use weaker or incomplete liveness protection. The reported fault is the entry's array attribute, not a set field. The author’s set-deletion probe did not reproduce a trap; ordinary modal selection blocks the underlying Finish/Delete controls. These remain follow-up hardening candidates, not demonstrated blockers for this bounded fix.

## Verification

Independent reviewer execution completed successfully. Simulator: WT-Redesign-2 (`EB4328A1-87BD-4850-A3B2-A6E604701F1C`), derived data `/tmp/wt-tf05-codex`. Ran `scripts/prepare-test-simulator.sh` first. Unit and UI runs are sequential, not competing builds.

- Separate `xcodebuild build`: **BUILD SUCCEEDED, exit 0**; `build/captures/tf05/codex-build.{log,exit}`.
- Unit plan: **1350/1350 passed, zero failures, exit 0**, including `DeletedEntryCardTests` 5/5 and the food suites. `build/results/tf05-codex-unit.xcresult`; log and exit status `build/captures/tf05/codex-unit.{log,exit}`.
- Workout plan, two workers, `AAAWarmUpUITests`, `CoreLoopUITests`, `FloodlightFinishUITests`, `FloodlightLiveUITests`, `MySettingsUITests`: **47/47 passed, zero failures, exit 0**. `build/results/tf05-codex-ui.xcresult`; log and exit status `build/captures/tf05/codex-ui.{log,exit}`.
- Inspected the author's xcresult summaries: green hosted regression 5/5; Unit 1350/1350; UI 44/47 with the three documented assertion failures; serial rerun 3/3. Inspected the TestFlight crash, simulator crash, and four red logs. These agree with the ticket's reported results.

Verified: source review; author's evidence inspected; independent build exit 0, Unit 1350/1350 exit 0, focused Workout UI 47/47 exit 0. Counts and failures read directly from xcresult summaries; exits read from the captured process status files.
Not verified: a real full-screen planned-rest Finish/Delete/Cancel tap, phone execution, the user's original action sequence.
Known flaky: author's three parallel UI failures documented in the ticket; none reproduced in the reviewer's two-worker run. No rerun required.

Verdict: clear
