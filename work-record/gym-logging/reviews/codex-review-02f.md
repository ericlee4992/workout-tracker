# Gym logging 02 · Independent review, round 6

Reviewed `be3195a4..e2944754` on `ericlee4992/gym-02-grey-prefill`. The code and test fix is `9cc55d43`. The tip adds the evidence and brief. I found no blocking defect in the fix.

## Finding

1. **P3 — Narrow the ticket's claim about other rollbacks after insertion.** `work-record/gym-logging/issues/02-grey-prefill.md:176–177`. A first completion at a gym can insert a `GymExerciseMemory` in the screen's context (`WorkoutTracker/Domain/WorkoutSession.swift:1133–1137,1180–1184,1220–1234`). A failed check or Lock Screen Done then rolls that insert back (`WorkoutTracker/Features/ActiveWorkout/LiveSetRow.swift:557–569`, `WorkoutActivityCommands.swift:158–167`). If preferences are absent, starting rest can also insert `AppPreferences` through `RestTimer.swift:192` and `Models.swift:806–812`, followed by rollback at `WorkoutActivityCommands.swift:179–183`. Boot normally creates preferences first. I observed the new rows in the respective failing save closures. Neither model has an inverse relationship to the entry. The completion probe on the older runtimes retained all four links. This is a nonblocking correction to the record. Say the remaining rollbacks **of relationship inserts** are isolated, and mention these scalar inserts separately.

## Review checks

- **Refused insertion.** `WorkoutSession.swift:754–804` saves pending work first, then stages the new row and any bar in one attempt. On refusal, the new row was disconnected, marked deleted and absent from both the inverse and a fetch. On 27.3 I observed one object on both the inserted and deleted lists with `hasChanges == true`. A subsequent save left no extra or orphaned set in a fresh store read. A failed initial save staged no new set and left the pending notes available. A failure after that save preserved the notes on disk. Retrying added exactly one row.
- **Next action.** The residual flag can cost a preliminary save. `saveWhole`, `deleteEntryExactly`, the row check, Lock Screen Done and the heart-rate rest rollback paths save pending changes before the operation they might roll back. A failed preliminary save stops the action. I tested a subsequent failed type change and successful retry, a typed edit, successful and failed Done, failed check and failed rest. A failed rest kept the completed set. Entry links and counts survived reopening. Avoid calling bare `rollback()` directly after taking back a new row. The older-runtime insert/delete/rollback probe shows why.
- **Visible card.** Because the transient row still appeared in SwiftData's pending lists, I exercised the production card in an isolated read-only host. No additional row was rendered. A failed Add Set preserved 7 being typed over suggested 8. A failed type change after a refused add kept the original row. Two consecutive refused bar picks with every set logged kept the same completed row, unit, total and links. The save alerts appeared.
- **Bars.** `WorkoutSession.swift:963–1000` applies the same per-row rules. The all-logged and zero-row paths now stage only the single new row, including when clearing bar mode. Forty combinations of clearing, compatible, too-heavy and different-unit bars across ten entry states passed after fresh reads. I checked totals, units, normalization, carried sources, mixed drafts and completed rows. Each case took one save on a clean context.
- **Other callers.** I traced the app's rollback sites and every `saveWhole` closure. The remaining closures edit or delete. `GymCreation.swift:17–29`, `MachineDraft.swift:287–351` and `AIRoutine.swift:135–160` each create a separate context. I found no remaining rollback of a newly linked set in a context used by the workout screen. The ticket's description of the fault and STATE's distinction between the red main runs and the green branch agree with the logs. The affected versions demonstrated here are 27.0–27.2. The evidence does not establish behavior on iOS 26.

## Verification

WT-Redesign-2, iOS 27.3, derived data `/tmp/wt-gym02-codex`. I inspected exit files, logs and xcresult summaries. No skipped tests. Local 27.3 checks establish behavior after the change. The older-runtime runs below establish the regression and its fix.

| Independent check | Result | Exit | Evidence |
| --- | --- | --- | --- |
| Simulator preparation, diff whitespace and test-plan consistency | Passed | 0 each | `be3195a4..HEAD` |
| Build for testing | 0 errors, 25 warnings | 0 | `/tmp/wt-g02f-codex-build.xcresult` |
| Selected unit tests, 32 suites | 455/455 | 0 | `/tmp/wt-g02f-codex-unit.xcresult` |
| Supplemental read-only card checks | 3/3 | 0 | `/tmp/wt-g02f-codex-refused.xcresult` |
| Refusal, retry and command probes | 16 cases, 0 mismatches | 0 | `/tmp/wt-g02f-codex-stage-retries.log` |
| Bar probes | 40 cases, 0 mismatches | 0 | `/tmp/wt-g02f-codex-stage-bars.log` |

The first probe assumed the canceled insertion was absent from the pending lists. I corrected the injection to let the preliminary save run and fail the type edit itself, then repeated all cases. Supplemental hosts ran outside the checkout and were removed.

**Author results.** `/tmp/wt-g02f-unit-{A,B}.xcresult` passed 825/825 and 839/839 with 1,664 distinct tests. `/tmp/wt-g02f-ui-{1,2}.xcresult` passed 18/18 and 29/29. Logs show success and the ticket records exit 0 for all four. Separate numeric author status files were unavailable. I inspected those UI bundles instead of rerunning the standard UI classes.

**GitHub evidence.** I checked the saved logs under `/tmp/wt-g02f-ci-{main-red,probe,unfixed,fixed,branch}/` and the corresponding GitHub job results.

- Main runs 51596005428 and 51599069938 each failed the Add Set case, 1,662/1,663. Diagnostic run 51599088412 failed it with the files kept and removed. Its separate account test reported unreachable after 36 seconds.
- Probe 51601975043 ran 18 cases per runtime. On 27.0, 27.1 and both 27.2 images, unread workout, exercise, machine and preset links disappeared after insert/rollback, insert/delete/rollback and the previous Add Set. They survived exact removal and were intact on reopen.
- Unfixed run 51608499221 failed 2 of 12 tests on 27.0, exit 65, including both arguments of the new regression test. It stopped there. Fixed run 51608495728 passed 12/12 on each of 27.0, 27.1, 27.2 and the 27.2 iPhone19-4 image. Run 51608491718 checked out `9cc55d43` and passed the full 1,664/1,664 on 27.2.

**Not verified** locally on earlier runtimes, on iOS 26 or on a phone. The account timeout did not recur in the full branch run.

Verdict: clear
