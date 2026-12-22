# Machine updates 02 · Independent review, round 4

Reviewed `9eae5a0d..fff3a819` on `ericlee4992/machine-02-fold-at-start`. The four [round 3](codex-review-02c.md) scenarios are fixed. One new case remains.

## Finding

1. **P2 — A historical 15 lb bar can be mistaken for a picked 15 kg bar. New in this ticket.** `WorkoutTracker/Domain/CardFolds.swift:73–86` compares equipment and the numeric value alone. Both bars are shipped presets (`Domain/BarbellMath.swift:67–73`), and D40 distinguishes them.

   On rack A, start with a 50 kg × 10 working prefill and choose a 15 kg bar. Switch to unused equipment B, change the draft to a warmup, and return to A. Suppose A’s warmup used a 15 lb bar. The equipment changes cleared the actual bar, so the warmup correctly inherits 15 lb. Now the old 15 kg marker matches that inherited bar. Switch back to working. The row incorrectly protects the pound bar, rejects the kilogram history and empties the set at `Domain/PreviousPerformance.swift:161–171,183–187`. Done is lost for a valid working set. The pre-ticket code had no such marker.

   Store the optional `BarWeight` from `set.resolvedBarWeight` (`Domain/Models.swift:636–639`) in `BarChoice` so equality includes the unit. Keep an explicit No bar distinct from a missing choice. Extend `comingBackToAMachineDoesNotMakeNoBarThePick` through the historical refill and a subsequent type change. Assert the inherited pound bar is unprotected and the kilogram working set is loggable.

   I reproduced the comparison and empty result with the checkout’s Swift methods and stand-in records, history and save. In the same isolated check using the unit-aware comparison, the working draft filled with 50 kg × 10 on its historical 20 kg bar. Both stdin checks exited 0. I did not change the app.

## Other checks

- **Round 3 #1.** A populated inherited draft now loses its old numbers when the chosen bar cannot carry the new candidate. The row reads back both fields. The bar stays, edited values are guarded and the emptied set cannot offer Done.
- **No matching history — older and independent of this ticket.** I would keep the existing behavior. Reclassifying a set, for example as a failure set, can legitimately retain the weight and reps already present. PREVIOUS shows a dash and no historical value is applied. This matches `33b9482a` at `Features/ActiveWorkout/LiveSetRow.swift:531–534` and the ticket’s explicit exception. An incompatible candidate is a separate case.
- **Round 3 #2–3.** Add Set propagates a picked bar or None from the preceding draft before any completion. Completed-set carry-forward remains separate. Returning to a rack with a cleared bar no longer turns a prior non-nil selection into an explicit No bar. D100 now states the relaunch limit.
- **Round 3 #4.** Focus loss checks edits in the current visit, then resets that flag. A different field’s prior edit no longer causes a rounded write on blur. A difference from stored text still commits. The completion check and unit switch retain their direct commit paths. I found no weakened assertion in this round.

## Verification

WT-Redesign-2, iOS 27.3, Full plan with focused selections, `/tmp/wt-machine-codex`, diagnostics collection disabled. Simulator preparation and `git diff --check 9eae5a0d..HEAD` exited 0.

| Independent run | Result | Exit | Result bundle |
| --- | --- | --- | --- |
| build-for-testing | Succeeded | 0 | `/tmp/wt-machine-02d-codex-build.xcresult` |
| 17 unit suites covering folds, activity commands, prefill, set logging, session, equipment, bars, presets, dumbbells, next set, supersets, templates, drift and export | 284/284 | 0 | `/tmp/wt-machine-02d-codex-unit.xcresult` |
| FoldCard (15), LivePrefill (2), Barbell (2) | 19/19 | 0 | `/tmp/wt-machine-02d-codex-ui.xcresult` |

I inspected the author’s logs and result bundles in `/tmp/machine-updates/runs/`. `t02-r4-a` passed 1493/1493 and `t02-ui4` passed 87/87 across the twelve listed classes, both exit 0. `t02-r4done1` passed the isolated Lock Screen Done test 1/1 with a successful execution log and reported exit 0.

- **Verified** — Independent build, 284 unit tests and 19 UI tests passed with no skips.
- **Not verified** — Physical phone, spoken VoiceOver, actual storage failure, the save alert on screen or the cross-unit sequence end to end in the UI.
- **Known flaky** — Previously recorded Lock Screen and receipt tests. No flake observed in my selection.

Verdict: not clear
