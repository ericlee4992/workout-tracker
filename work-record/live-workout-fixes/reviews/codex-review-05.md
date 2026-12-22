# Live-workout 05 · Round 1 review

Reviewed `dfd138b0..61aa83859a07446fbb2691c6d7ffe94582b579f8` on `ericlee4992/fold-exercise-card`. The remote branch matched the local commit.

## Findings

1. **P2 · A fold can restore values the user deliberately cleared.** `WorkoutTracker/Features/ActiveWorkout/ExerciseEntryCard.swift:62`. Consider the sample’s first unlogged Incline Chest Press set, with a previous performance and zero completed sets in that entry. Clear both prefilled fields and commit with keyboard Done. Folding destroys the row and its `isDirty` state. Unfolding creates a clean row and reruns `loadPreviousAndPrefill()` (`LiveSetRow.swift:489`). Both stored values are nil, so `holdsTypedValues` returns false and `applyPrefill` writes the old weight and reps back (`PreviousPerformance.swift:147`, `:170`). This can also happen after clearing just the reps on a bodyweight set with no weight. The existing typed-weight test uses a card with completed siblings, which independently suppress prefill. Preserve the user's explicit clear across fold/unfold, for example with workout-local edit state keyed by set ID. Add a UI case with history, no completed siblings and an intentionally cleared draft. Check that its fields stay empty and its completion check stays disabled after unfolding.

2. **P2 · Logging elsewhere can erase a manual reopen.** `WorkoutTracker/Domain/CardFolds.swift:70`. Finish A, log in B so A folds, reopen A, and add a draft to A. Log in B, delete A’s unlogged draft, then log in B again. A folds even though the user has logged nothing more in A. Omit that intermediate B completion and A stays open. I ran both event orders against the committed `CardFolds.swift` with in-memory stand-ins for the workout relationships. The outputs were `isFolded == true` and `false`, respectively. Retain manual-reopen protection until a completion in that same entry. Only grant the finished-card exception to a card that was finished when the user reopened it. Add coverage for deleting a draft with and without the intervening completion in B.

3. **P2 · The in-app check can fold cards after a failed save.** `WorkoutTracker/Features/ActiveWorkout/ActiveWorkoutView.swift:180`. `WorkoutSession.toggleCompletion` stamps the set before calling the throwing persistence operation (`WorkoutSession.swift:841`, `:851`). If that save throws, `LiveSetRow.toggleCompletion` catches the error, then calls `onCompletionChanged` using the in-memory stamp (`LiveSetRow.swift:467–472`). A release build therefore runs auto-fold and can hide another finished card even though this check failed to save. A failed field commit while trying to uncheck an already-completed set can also report a new completion. Only dispatch the completion callback on a successful transition and restore a failed transition before drawing it. Cover the failure path with an injected save error and assert that the other card stays open. The Lock Screen command already returns before folding when the completion save throws.

## Other review checks

- Fold state is scoped by workout UUID. If the monitor never attached, the coordinator’s early return can retain old UUIDs in memory, but reads for a different workout reject them and the next mutation adopts the new workout. The reviewed diff changes no SwiftData model, export schema, Watch payload or Live Activity payload.
- The folded summary counts the entry’s own sets, includes warmups and drops, leaves zero sets unfinished, and matches the next set by UUID. A Lock Screen completion updates folds after the set save. A subsequent rest rollback leaves that completion intact. Reordering preserves entry identity.
- The card’s live-entry guard encloses both renderings, and the folded summary and superset lookup also check liveness. The card owns its sheet flags above the conditional. The light and dark captures at Default and AccessibilityL show the exercise name and fold summary in full. At AccessibilityL, the open card puts its three actions below the name. The manual fold and in-app auto-fold paths consult Reduce Motion.
- The UI selection exercises manual fold/unfold, a nonempty weight edit, minimize/resume, reorder, delete, superset labels and ordinary Finish. The dedicated fold tests do not finish a workout while a card is folded. The report makes no runtime claim about retaining an open sheet across a Lock Screen fold, editing bar-mode or reps fields during that command, or VoiceOver speech on a device.

## Verification

The independent simulator build exited 0. The three affected unit suites passed 48/48, exit 0, on WT-Redesign-2 (iOS 27.0). Local result bundles and logs are in `/tmp/lw05-r1-1796075470940`.

I inspected the author's four xcresult summaries under `build/results/`. The Unit plan passed 1,382/1,382. The Workout plan passed 100/104 with two workers. The four failures were the focused-keyboard unit switch, two machine-link Accessibility captures and the dark Accessibility finish receipt. Their serial rerun passed 4/4. The final FoldCard class, including reorder, passed 9/9.

The independent five-class UI run on two workers finished with 53/55 passed, 2 failed, 0 skipped, exit 65. Result: `ui.xcresult`.

Serial rerun of `FoldCardUITests/testAFoldedCardIsDraggedToReorder` in `ui-serial-1.xcresult` — 1/1 passed, 0 failed, 0 skipped, exit 0.

Serial rerun of `FloodlightFinishUITests/testCaptureReceiptDarkAccessibility` in `ui-serial-2.xcresult` — 1/1 passed, 0 failed, 0 skipped, exit 0.

Verdict: not clear
