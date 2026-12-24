# Weight precision 01 · Independent review, round 3

Reviewed `592bde44..673fb13f` on `ericlee4992/gym-02-grey-prefill`. The template distance fix passed. The original failed-save probe now restores the set and blocks a change after blur. Recovery still has the following gaps.

## Findings

1. **P1 — Try Again can leave the intended weight in the wrong unit.** `WorkoutTracker/Features/ActiveWorkout/LiveSetRow.swift:463–474`, `WorkoutTracker/Features/ActiveWorkout/SetTyping.swift:47–52` and `WorkoutTracker/Features/ActiveWorkout/ExerciseEntryCard.swift:158–163`. The unit button first commits typed text in the old unit and then saves the switch separately. I replayed the picker’s save sequence with 89.505 on a kg row, a request for lb and an injected failure on the second save. A fresh context already held 89.505 kg. Try Again saved 89.505 kg again and cleared the failed edit. With no typed text it did not attempt another save at all. The alert retains only the box-saving closure, so it cannot retry the unit change. Save the number and requested unit together, restore the entire previous triple and inheritance marker on failure, and retry the specific target unit. Test failure after typing and without typing, including Discard and a fresh-context read.

2. **P2 — Recovery can discard or commit a different row’s input.** `WorkoutTracker/Features/ActiveWorkout/SetTyping.swift:25–29,46–65`. The map includes both failed and currently focused rows. In a two-row probe, row A failed, row B took focus and changed from 33 to 45. Discard Change for A also reset B to 33. After a failed retry the delayed task calls `saveRows()` again, including rows that started editing during dismissal. I entered `45.` in B in that interval. The delayed retry committed 45, removed the decimal point and marked B clean without an end-edit. Track failures separately from focus. Retry or discard only the failed edit and use the delay solely to present a still-current error. Cover a second failed retry, new input in another row and deletion before the delay expires.

3. **P2 — Discard leaves an inherited set marked as edited.** `WorkoutTracker/Features/ActiveWorkout/LiveSetRow.swift:106–118,130–153,538–567` and `WorkoutTracker/Domain/CardFolds.swift:44–51`. The failure restores `prefilledAt`, but the discard callback only reloads the two boxes. Both the local dirty bit and the workout’s edited-set memory still indicate typing. I replayed a discarded edit on a 61.235 kg prefill followed by a change of equipment. The model cleared the old weight, the box still held 61.24 and the edited flag blocked refreshing it. The row can show the previous machine’s values or miss the new machine’s prefill. Restore the prior edit status on discard, preserving any earlier successful edit. Test this case before and after rebuilding the row.

4. **P2 — A field save that fails inside the check bypasses the recovery alert.** `WorkoutTracker/Features/ActiveWorkout/LiveSetRow.swift:483–495,512–534`. The check directly commits pending fields. I injected failure on this path and got `.failed`, the original stored value and typed text still pending, with no failure registered in `SetTyping`. The view only calls `assertionFailure`, which traps in debug and gives no recovery in release. Route a failed field commit through the same pending-edit handling as blur. Distinguish a failed completion stamp so retry cannot toggle an already-completed set back off. Test both failure points and confirm no rest or fold before a successful completion.

## What passed

- **Template editor.** Save eligibility and serialization both use `PlannedCardioDraft.saved`. Dirty comparison includes the actual text, and the unit binding updates the same plan. The keyboard-open cases covered clearing the initial 1, invalid `3,5,`, long precision, distance toggle off/on and Cancel → Keep Editing with invalid text. `CardioPlanEditor` has no caller and matches the ticket base.
- **Persistence.** With a temporary read-only SwiftData store, a failed write of 77.505 left the original 61.235, normalization, reps and inherited marker intact. An unrelated pending rest edit survived. The text stayed typed and a second flush failed again. A later successful retry in the injected-failure probe saved the exact value. Removing a deleted row before the delayed task prevented it from being called again.
- **Wiring.** A direct failed flush blocks the bar picker, equipment, preset selection and manual fold. A live row disappearing also unregisters its callback (`LiveSetRow.swift:134`), so it can no longer block a flush. I verified that helper behavior, without reproducing loss of a live failed draft during scrolling.

## Verification

WT-Redesign-2, iOS 27.3, derived data `/tmp/wt-gym02-codex`. I inspected logs and xcresult summaries. No tests were skipped.

| Independent run | Result | Exit | Bundle |
| --- | --- | --- | --- |
| Simulator preparation and range whitespace checks | Passed | 0 | Fix and full ticket ranges |
| Build for testing | 0 errors, 39 warnings | 0 | `/tmp/wt-wp01c-codex-build.xcresult` |
| Focused Unit plan, 22 suites | 355/355 | 0 | `/tmp/wt-wp01c-codex-unit.xcresult` |
| FloodlightWorkoutTab and Barbell UI, two workers | 11/11 and 3/3 | 0 | `/tmp/wt-wp01c-codex-ui.xcresult` |
| Supplemental distance UI, serial | 5/5 | 0 | `/tmp/wt-wp01c-codex-distance.xcresult` |

The 355 units include all 25 UneditedWeight tests. The unit run logged three AVAudioSession main-thread warnings. The supplemental tests used a separate runner copy against the same app. Four standalone simulator checks linked the built app module and used temporary synthetic stores, the real session and typing helpers, and the view’s callback sequences. All four completed with exit 0 and printed the discrepancies above. One initial launch failed while the parallel run had the base simulator shut down (149), then ran successfully after it booted. The failure probes simulated user actions at the helper level. I did not trigger the failure alert on screen.

**Author’s evidence.** `/tmp/wt-wp01d-unit-A.xcresult` and `-B.xcresult` passed 825/825 and 788/788 with 1,613 distinct cases and no overlap. `/tmp/wt-wp01d-ui-1.xcresult` passed 7/7 and `-2.xcresult` passed 11/11. All four logs show success. The ticket records exit 0 for each, without separate numeric status files alongside the bundles.

- **Verified** — Independent build, affected units, requested UI classes, distance and failure probes, and author’s results.
- **Not verified** — Physical phone, on-screen failure alert, full Workout plan or recovery from a physical device storage error.
- **Known flaky** — None observed in the requested suites.

Verdict: not clear
