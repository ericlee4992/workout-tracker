# Exercise-presets 05 · Independent review, round 4

Reviewed `a7b4ead6..770a6b55` on `ericlee4992/presets-in-workout`.

## Finding

1. **P2 · The card loses the next question or error alert during dismissal.** When Yes is refused because the completed set IDs changed, `WorkoutTracker/Features/ActiveWorkout/ExerciseEntryCard.swift:410` assigns a new question to `adopting` inside the old dialog’s button action. The old presentation’s binding clears that same state on dismissal (line 125). A repeated save failure uses the same pattern for `failedPresetChange` (lines 139, 143 and 408).

   I tested both transitions on WT-Redesign-2 with the compiled production card. In the first case I opened the one-set question, completed a second set through `WorkoutSession` in the same context, waited for completion, then tapped Yes. The card returned to the workout with both sets still under None. The two-set question never appeared. In the second case I used a read-only test store. The initial failure showed **Couldn't Save**. Tapping **Try Again** failed again, then returned to the card with the preset still unapplied and the error gone.

   Keep the next presentation separate from the one being dismissed. After dismissal, present the updated question or the repeated error if its entry and preset are still valid. Preserve the set-ID check. Verify the actual screen shows the new count and accepts a fresh Yes, and that a second failed save leaves Retry and Cancel available.

## Round-3 disposition

1. **Resolved · Total below the bar.** The original simulator probe retained the selected 75 lb bar and cleared the incompatible 65 lb prefill. Completion rejected both the emptied row and a separately injected 65 lb total. Entering zero plates per side then completed the bare bar correctly. Direct checks also completed bare and loaded bars in both kg and lb, a reps-only bodyweight set, zero assistance, and zero added weight. D39 stores the bar and total in the row's entered unit. The new check compares those two values and allows equality. Undoing completion bypasses the check.
2. **Resolved · None after deletion.** The old entry retained its frozen preset name and ID after the relationship was cleared. The same explicit None choice that formerly returned the original entry now created a new None entry. The service test logs under the new entry both with and without another preset available. The card keeps the None control visible in both cases.
3. **Resolved · Mixed stations.** With the bundled catalog and compiled matcher, the MotionCage offered attachments first for Triceps Pushdown and kept them under More for Pull-Up and Dip. The Mi7SMITH made the same distinction between pushdown and Smith bench press. S2CC and Panatta pushdowns still get attachments, and the Iso-Lateral Row gets grips and arms.
4. **Partial · Confirmation after the sets change.** The production card supplies the IDs captured by its question. In the compiled handler, a failed save followed by a second completion made the old Yes return `.refused` and left the entry under None. Submitting a fresh confirmation for both IDs then applied the preset in the service probe. Finding 1 explains why the user cannot give that fresh confirmation without starting the selection again.
5. **Resolved · Exact History values.** The revised UI test compares the complete first two components of each saved row label, in order, and counts the rows. It passed with exactly `Set 1, 70 lb × 8` and `Set 2, 75 lb × 6`. The previous `× 68` false positive cannot satisfy the equality check.

## Verification

| Independent check on WT-Redesign-2 | Result | Exit |
|---|---|---:|
| Prepare simulator and build for testing | Succeeded | 0 |
| Unit plan | 1,418/1,418 passed, 0 skipped | 0 |
| ExercisePresetUITests, serial | 4/4 passed, 0 skipped | 0 |
| Domain and catalog probes against the reviewed build | Bar compatibility, legitimate set completion, deleted selection, stale confirmation and mixed-station results as recorded above | 0 |
| Isolated presentation fixture, corrected run | 0/2 passed. Both reached their intended action and failed on the missing follow-up presentation. | 65 |

I inspected the author’s bundles with `xcresulttool`. The Unit bundle passed 1,418/1,418. The combined UI bundle passed 24/25. The dumbbell-counterpart runner failed to launch the app and passed 1/1 in the separate bundle. The round-3 ticket now correctly records 21/24 for its earlier combined run.

Reviewer artifacts are in `/tmp/exercise-presets05-round4.YfE4HL/`, including `unit.xcresult`, `ui.xcresult`, `dialog2.xcresult` and the reusable fixture under `dialog/`. The fixture hosts the actual `ExerciseEntryCard` from the compiled WorkoutTracker library. Its external completion stands in for Lock Screen Done and uses the same session mutation. The first fixture run stopped on an ambiguous XCTest button selector. The corrected run used the first matching Yes button, as the repository UI tests do. Only the report was added to the worktree.

Verdict: not clear
