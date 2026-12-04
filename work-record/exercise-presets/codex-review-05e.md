# Exercise-presets 05 · Independent review, round 5

Reviewed `770a6b55..9ee6e21e` on `ericlee4992/presets-in-workout`.

**Round-4 finding 1 is resolved for both reported cases.** I rebuilt the app and the original dialog fixture independently. The fixture embedded a byte-identical copy of the reviewed app library. After a second set completed during the question, a stale Yes left the sets under None, the updated question appeared, and a fresh Yes applied Close grip. With a read-only store, a second failed save again showed Try Again and Cancel. Both cases also passed with UIKit reporting Reduce Motion enabled.

## Finding

1. **P2 · A delayed question can outlive a newer preset selection.** `WorkoutTracker/Features/ActiveWorkout/ExerciseEntryCard.swift:412` clears `nextPrompt` and moves the request into an untracked sleeping task. A fresh chip selection at line 432 cannot supersede that captured request. On waking, `present` checks whether the workout, preset and None sets are still eligible. All three remain eligible when the newest choice is explicitly None.

   I reproduced this on the compiled card with Reduce Motion on. While the one-set Close grip question was visible, the fixture completed a second set and tapped Yes. As soon as the first dialog dismissed, the fixture successfully activated the card’s **None** chip via its accessibility action. The older “Were the 2 sets already logged also Close grip?” question then appeared over the card. The sets remained under None. This probe drives an accessible control programmatically to hit the short interval reliably.

   I repeated the interleaving with **Wide grip** as the newer choice. Both runs recorded successful activation of the Wide grip chip. In one, the two-set Wide grip question appeared and I tapped its “Yes, they were Wide grip” button, but the card still read None afterward. In the other, the Wide grip question never appeared within five seconds. These observations establish a lost user interaction. Neither run showed sets filed under the wrong preset.

   **450 ms assessment.** The delay was sufficient for dismissal on this simulator under both motion settings. It provides no ordering guarantee between the delayed request and the next user action. Keep the pending task or a request generation on the card until it fires. While dismissal is in progress, replace the pending question with the newest request. An explicit None should clear it, including when None is already selected. Invalidate outstanding work when the card disappears, and check the generation and card eligibility immediately before presenting. If using task cancellation, return when sleep throws. Verify that the updated question still appears without intervening input, and that it stays dismissed after a newer choice.

## Verification

| Independent check on WT-Redesign-2 | Result | Exit |
|---|---|---:|
| Simulator preparation and app build for testing | Succeeded | 0 |
| Unit plan | 1,418/1,418 passed, 0 skipped | 0 |
| ExercisePresetUITests, serial | 4/4 passed, including the exact History rows | 0 |
| Original dialog fixture, normal motion | 2/2 passed | 0 |
| Extended fixture, Reduce Motion | Both original tests passed. The first fast-input harness could not locate the chip, so its third test was inconclusive. | 65 |
| Corrected fast-input test, Reduce Motion | 0/1 passed. None activation succeeded and the old Close grip question returned. | 65 |
| Newer Wide grip activation, Reduce Motion | 0/1 passed on each of two runs. The newer selection did not complete. | 65 each |

Reviewer artifacts are in `/tmp/exercise-presets05-round5.CoFIh0/`. The original fixture result is `dialog.xcresult`. The corrected None reproduction is `motion2.xcresult`, with source under `rapid/`. The named-choice results are `wide.xcresult` and `wide2.xcresult`, with source under `wide/`. These fixtures use the compiled production card and its accessibility controls. The simulator’s original motion setting was restored.

I inspected the author’s three bundles with `xcresulttool`. Unit passed 1,418/1,418. The first preset UI run passed 3/4, with the mid-workout test stopping at Train → Gyms. The isolated rerun passed 1/1. My serial run passed that test on its first attempt.

Verdict: not clear
