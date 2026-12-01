# Live-workout 05 · Round 2 review

Reviewed `61aa8385..14c6c268d66916d4bfa25bccb3ca5de4ac0161ef` on `ericlee4992/fold-exercise-card`. The remote branch matched the local commit.

## Findings

1. **P2 · A failed first field save can discard another pending edit.** `WorkoutTracker/Features/ActiveWorkout/LiveSetRow.swift:502`. All three saves share one catch and call `ModelContext.rollback()`. If the very first weight save fails, any changes that were pending in the shared context before the tap are still unsaved and rollback discards them too. I ran the committed completion helper in a SwiftData probe with a read-only test store, a draft and a second record whose text I changed from “saved notes” to “pending edit.” The first field save threw Cocoa error 513. The helper returned `.failed`, but the second record reverted to “saved notes” and the context reported no pending changes. The probe used a minimal model and field-save methods against real SwiftData. The regression at `WorkoutTrackerTests/CardFoldsTests.swift:215` injects a failure at the final completion save, after the field helpers have saved pending edits. Establish a safe rollback boundary before mutating the row, as `WorkoutActivityCommands.swift:158` does. If saving existing edits fails, leave them pending and return without rolling back. Test failure at that boundary with a separate pending edit and verify it can still be saved on retry.

2. **P2 · Reopening an unfinished card can exempt it from auto-fold once it becomes finished.** `WorkoutTracker/Domain/CardFolds.swift:45`. Give A one completed set and one draft. Manually fold and reopen A, delete its remaining draft and log a set in B. A is now finished and was unfinished when reopened, so D94’s finished-card exception does not apply. The reopen nevertheless inserted A into `settledEntryIDs`, so the completion in B skips it at line 84. A Swift probe using the committed fold logic and in-memory workout relationships returned `A all done: true A folded: false`. On a manual unfold, use the card’s current set state to grant protection only if it is already finished. Keep that protection through draft additions and deletions until the next completion in A. Add the unfinished-at-reopen case alongside the two ordering regressions for a card reopened after finishing.

3. **P3 · Exercise the clear-field path that loses row-local state.** `WorkoutTrackerUITests/FoldCardUITests.swift:195`. The current UI test folds and immediately unfolds the card. With runtime edit protection disabled, the same set still had `isDirty == true` when its prefill task ran, so the test passed. My round 1 report overstated what an immediate fold alone does. In a temporary diagnostic build I tracked the first Incline Chest Press set by UUID. After I cleared both fields, both stored values were nil. Folding, minimizing, resuming, then unfolding the same card reset its row-local dirty flag. With protection disabled the task found the same historical candidate and wrote 55 lb × 10 back to that set. Keep the workout-local edit memory. Extend the committed UI test with minimize/resume while folded and check the same set’s two empty fields and disabled completion button. This covers the wiring between the row and the workout runtime that a unit test passing an explicit dirty flag cannot exercise.

## Prior findings and verification

The revised completion callback fires only after a saved transition. This fixes the original false fold, rest and record celebration on a failed completion. An unloggable tap likewise supplies no transition for `updateRest` or `celebrateIfNewBest` to act on. The new rollback finding concerns the earlier field-save boundary. The two add/delete orderings from round 1 now agree for a card that was already finished when reopened.

The workout UUID scopes the new edit memory, the set UUID identifies the row, and `RootView.swift:131` supplies the coordinator to the active workout. Remembering an explicit clear is appropriate across a fold and minimize/resume. A rebuilt, edited draft also skips history prefill on a subsequent equipment or preset change. The session already preserves committed user inputs during those changes. The independent bar/unit change handler still refreshes the weight field when its meaning changes.

Verification artifacts are in `/tmp/lw05-r2-1796083799612`. I checked the xcresult summaries and process exit codes.

| Independent check on WT-Redesign-2, iOS 27.0 | Result | Exit |
|---|---:|---:|
| Simulator build | Passed | 0 |
| CardFoldsTests, WorkoutActivityContentTests, DeletedEntryCardTests | 52/52 | 0 |
| FoldCardUITests, CoreLoopUITests, FloodlightLiveUITests, LivePrefillUITests, BarbellUITests, two workers | 42/42 | 0 |
| Diagnostic with runtime protection off, same-set trace and value readback | 1/1 | 0 |
| Diagnostic with production protection on, both fields asserted empty after minimize/resume | 1/1 | 0 |

The two diagnostic builds used temporary compiler overlays outside the worktree. In the protection-off run the test printed the post-resume value. Its successful exit means the readback completed. The app trace in `clear-trace.txt` shows the same set’s prefill declined on immediate unfold (`dirty=true`), then applied after minimize/resume (`dirty=false`, stored 55 and 10). The protection-on run reached the same candidate with local `dirty=false`, declined prefill and left both fields empty (`clear-on-trace.txt`). All 94 requested tests ran against the unmodified commit.

I also inspected the author’s Unit result (1,386/1,386), Workout result (103/106), the serial receipt and cardio results and the final fold class (10/10). The simulator runs cover the reported fold and save behavior to the extent described above. Device VoiceOver and physical Lock Screen interaction remain outside this round.

Verdict: not clear
