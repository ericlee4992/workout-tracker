# Machine updates 02 · Independent review, round 1

Reviewed `33b9482a..c0f6e6e3` on `ericlee4992/machine-02-fold-at-start`. Paths below are relative to `WorkoutTracker/` except for the test target.

## Findings

1. **P1 — Done can replace a bar the user chose on the next card.** `Features/ActiveWorkout/WorkoutActivityCommands.swift:197–207`, `Domain/PreviousPerformance.swift:148–173`. Open the next three-set barbell card ahead of time. Last time had two sets with a 20 kg bar. Pick 15 kg for all three at compatible totals, then log the preceding card’s last set from the Lock Screen. The empty third row triggers a pass over *every* row. The picker leaves `prefilledAt` intact and does not mark the rows edited, so the first two revert to 20 kg. This changes the plates per side and the next fingerprint. Clearing a bar can likewise be undone. Limit the fill to genuinely empty, untouched drafts. Preserve explicit bar choices, including None, in both the screenless fill and row reconstruction. Test mixed filled/empty drafts and check the resulting Live Activity.

2. **P1 — A draft can still carry one machine’s numbers onto another (D11).** `Domain/WorkoutSession.swift:369–374`, `Features/ActiveWorkout/LiveSetRow.swift:128–135,531–536`, `Features/ActiveWorkout/WorkoutActivityCommands.swift:198–203`. After Done fills the new card from machine A, switch to B before its first completion. If B has no history, the in-place change drops the bar only. The row mirrors A’s values and the missing reference clears only PREVIOUS. A fully populated draft also bypasses the new fill. Done can now log A’s suggested numbers against B even though the new fingerprint matches. The in-place bug predates this diff and also affects the newly added fill path. Clear untouched inherited drafts on an actual equipment change as for a preset, preserving typed values. Cover no history and shorter history on B, including the card’s loggability.

3. **P2 — Adjacency misidentifies planned continuations.** `Domain/CardFolds.swift:180–208`. Start with planned A and B, fold A, add another B by hand and log it. The backward walk borrows planned B’s identity and opens and scrolls to A, taking Add Set away. Conversely, split planned A after a set and reorder to A, B, A-continuation, C. Finishing the continuation leaves C folded even though Next points to C. Deleting the source also loses the plan. Track which planned entry a successful split continues by entry ID, independent of position, and leave frozen history intact. Test both directions, including a repeated exercise and a dumbbell counterpart.

4. **P2 — Rollback cannot undo the earlier saves in a multi-row fill.** `Domain/PreviousPerformance.swift:162–174`, `Features/ActiveWorkout/WorkoutActivityCommands.swift:194–212`. When row one saves and row two fails, rollback leaves row one committed and the pushed card can offer Done. The single-draft failure test cannot catch this. Stage all eligible changes and save once after the already committed completion and rest. Inject a failure with two eligible drafts, refetch, and verify neither draft changed and no Done was published.

5. **P2 — A failed finish forgets folds and cleared fields.** `Features/ActiveWorkout/ActiveWorkoutView.swift:879–907,934–938`, `Domain/WorkoutHeartRateCoordinator.swift:258–260,421–426`, `Domain/CardFolds.swift:97–105`. The existing teardown clears the runtime before Finish succeeds. For example, a failure saving the initial rest skip leaves the workout active. Recovery reopens only the Live Activity. On resume, the new `begin` repeats the opening folds, closes manually opened cards and has lost the edited IDs protecting cleared fields. Keep the workout’s fold state until a successful end, or restore it on failure for that same live workout. Test failed finish followed by resume with an open, cleared draft.

6. **P2 — The first screenless Done can miss the scroll entirely.** `Domain/CardFolds.swift:103–110,164–172`. With ten finished exercises, cold-launch Done on set one of two in card 11. `foldAll` leaves 11 open and sets `hasBegun`, so the removal branch does nothing, the next set is still in 11, and the first screen skips `begin`. There is no reveal for the only open card below the viewport. Share the initial non-first reveal with the cold path and let a subsequent move override it. Test this before and after the first screen appears.

7. **P3 — A pending scroll survives a manual refold.** `Domain/CardFolds.swift:54–65`, `Features/ActiveWorkout/ActiveWorkoutView.swift:705–719`. Refold the newly opened card during the 400 ms delay. The task key has not changed and the entry still exists, so the list scrolls to the folded card anyway. Cancel the request on manual refold and check that the current request still targets an open card before scrolling. Test refold and a replacement reveal during the delay.

8. **P3 — The last-set UI check lost its positive assertion.** `WorkoutTrackerUITests/FoldCardUITests.swift:118–127`. The former `pressTitle.exists` check was removed. The absence of a folded row can also mean the lazy list has removed the card from the hierarchy. After checking the incline card, use `scrollBackToChestPress()` and verify the open chest press title before logging the incline set. Keep the later auto-fold check.

## Other checks

- Templates (including AI routines) and Repeat assign targets before presentation. Initial selection uses the same next-set logic as the tag and opens unfinished members of the contiguous superset. A normal minimize retains folds and edits. A different workout starts fresh. A failed row check or failed Done completion returns before moving any card. Manually reopened finished cards remain protected under D94.
- Treating a manual fold as “later” and keeping Add Set in reach on hand-added exercises and bonus sets are reasonable interpretations of the user’s request. D100, SPEC and README describe the ordinary flow. Findings 1–7 qualify the broader claims in the ticket and comments.
- Done checks the current fingerprint before logging, saves completion before the moves, handles rest separately, then fills and pushes the next state. History is fetched once per qualifying fill but scanned per draft. Check eligibility before that fetch, especially for an intentionally cleared draft. Preset matching uses the frozen ID after capture.
- The task defers while inactive or in cardio focus, cancels on a changed task key and guards deleted targets. Reduce Motion disables the scroll animation. I inspected all eight [start and next captures](../captures/02/). The first incline set is visible above the rest controls in both appearances and text sizes. The List retains its reorder, keyboard and sheet wiring. Other changed expectations retain the underlying value, order and completion checks.

## Evidence

WT-Redesign-2 on iOS 27.3, Full plan with focused selections, `/tmp/wt-machine-codex`, diagnostics collection disabled. Simulator preparation, restart before the isolated Lock Screen run, and `git diff --check 33b9482a..HEAD` succeeded. Independent result bundles use the prefix `/tmp/wt-machine-02-codex-`.

| Run | Result | Exit | Bundle suffix |
| --- | --- | --- | --- |
| build-for-testing | Succeeded | 0 | `build.xcresult` |
| CardFolds (38), WorkoutActivityContent (35), PreviousPerformance (11), NextSet (6) | 90/90 | 0 | `unit.xcresult` |
| FloodlightSystemUITests/testRealLiveActivityDoneLogsTheSet | 1/1 | 0 | `done1.xcresult` |
| FoldCard (15), LivePrefill (1), NoMachineNotes (7) | 23/23 | 0 | `ui.xcresult` |
| BarbellLogging, WorkoutSession, ExercisePreset and four superset/grouping suites | 85/85 | 0 | `related2.xcresult` |

The first additional run stalled at test host launch with zero cases started. I interrupted it (`related.log`, exit 73), restarted WT-Redesign-2, and ran the same selection successfully. No tests were skipped in the completed runs.

Two Swift checks run from stdin exited 0. I used the checkout’s fold, next-set, superset run and ordering functions with stand-in records for findings 3, 6 and 7. For 1 and 4 I used the actual bar and prefill methods with stand-in records, historical candidates and a simulated save boundary. The bars changed from [15, 15, 15] to [20, 20, 15] and row one was already committed on the second save failure. These checks isolate the logic. They do not simulate SwiftData persistence or UIKit scrolling.

I inspected the author’s bundles and logs under `/tmp/machine-updates/runs/`. `t02-unit` passed 1474/1474 (exit 0). `t02-ui` passed 139/149 (exit 65). The seven MachineRowOrder failures and chart capture passed in `t02-ui-b` (9/11, exit 65), leaving both Lock Screen tests. Each of `t02-done1…3` and `t02-cancel1…2` passed 1/1. Those five logs show successful execution and the ticket reports exit 0. I found no separate numeric status files for them.

- **Verified** — Independent build, 175 unit tests and 24 UI tests passed. The findings above cover paths outside the passing assertions.
- **Not verified** — Real phone behavior, spoken VoiceOver, a real store failure and end-to-end UI reproduction of the additional edge cases.
- **Known flaky** — The baseline Lock Screen logs show five failures in eleven attempts, counting the iterations in `t02-sys-base3`. My isolated Done run passed on the first attempt.

Verdict: not clear
