# Exercise-presets 05 · Independent review, round 6

Reviewed `9ee6e21e..1501990e` on `ericlee4992/presets-in-workout`.

## Finding disposition

1. **Resolved · The latest preset selection survives dialog dismissal.** In the round‑5 reproductions, choosing None during dismissal suppressed the older Close grip question and kept both sets under None. Choosing Wide grip replaced the pending question. The fixture waited past the earlier deadline, verified the Yes button named Wide grip, and confirmed it. A fresh SwiftData context then found both sets filed under Wide grip. Both cases passed under normal motion and Reduce Motion.

   The card now keeps `nextPrompt` available for replacement throughout the 450 ms dismissal interval. A fresh choice clears the pending request before the no-op check, so None can cancel it even when None is already selected. A named choice can replace it while `promptSettling` is true. The main-actor task reads the queue after the wait and rechecks eligibility. A new dismissal cancels the previous sleeper, and a disappearing card drops its pending request. The tested ordering no longer depends on the delayed task holding the original target. See `WorkoutTracker/Features/ActiveWorkout/ExerciseEntryCard.swift:405`.

## Normal-motion label read

**I would change the fixture assertion to wait for the expected accessibility label.** After the second Yes, I recorded the first label read, checked the store from a fresh context, then allowed up to four seconds for the label and checked the store again. There was no additional tap. In all three normal-motion runs the first read already said Close grip, and both store reads found exactly two completed sets under Close grip. The same checks passed in all three Reduce Motion runs.

The 450 ms task presents the question. Once the user answers it, the card calls the adoption service, which updates the snapshot and saves synchronously. XCTest’s first read of the rendered label has no equivalent guarantee. I did not reproduce the author’s two instantaneous failures, so I cannot identify the exact event timing in those runs. The readbacks and the author’s successful bounded-wait runs support a fixture timing issue. I found no lost acceptance or delayed store write.

## Verification

| Independent run on WT-Redesign-2 | Normal motion | Reduce Motion |
|---|---:|---:|
| Original dialog fixture · fresh confirmation and repeated save failure | 2/2 | 2/2 |
| Rapid None fixture · original cases plus a newer None selection | 3/3 | 3/3 |
| Wide grip fixture · original cases plus a newer named selection | 3/3 | 3/3 |

The app build and all three fixture builds exited 0. The Unit plan passed 1,418/1,418, and the serial production preset UI suite passed 4/4, both with exit 0. The six fixture runs passed 16/16 in total, each run exiting 0. `xcresulttool` confirmed the counts. The author’s Unit and UI bundles also passed 1,418/1,418 and 4/4.

All three fixtures embedded a byte-identical copy of my built app library. For fresh Yes, I retained the original immediate read for comparison and used a bounded predicate wait for the final assertion. I added fresh-context readbacks to distinguish persisted data from the rendered label. Fast inputs used the production chips’ accessibility actions. The simulator’s initial motion setting was restored. Logs, xcresults, fixture sources and fresh-context readbacks are in `/tmp/exercise-presets05-round6.bqFdcg/`.

Verdict: clear
