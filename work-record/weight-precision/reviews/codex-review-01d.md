# Weight precision 01 · Independent review, round 4

Reviewed `673fb13f..f7887b84` on `ericlee4992/gym-02-grey-prefill`. I excluded the next ticket’s captures as requested.

## Findings

No new findings. All four round 3 findings are resolved.

1. **Unit switch.** `WorkoutSession.toggleUnit(of:typed:)` saves the typed value, target unit, normalization and inheritance change in one call. I forced that save to fail. Both the live row and a fresh context retained 61.235 kg and the original prefill marker. The box kept 89.505. Repeating the switch once saving worked persisted 89.505 lb and 40.59878507685 kg normalized. The row marks the switch as an edit only after success.
2. **Two rows and retries.** A failed row remained registered when the second row took focus. Acknowledging the alert triggered no write. After 650 ms the second row’s partial `45.` was still typed and its stored weight remained 33. A failed flush blocked the change. A later explicit flush saved both rows. Removing a deleted row left no stale callback.
3. **Discard.** The discard action and delayed retry are gone. OK only dismisses the alert. It cannot clear another row’s text or leave a discarded prefill flagged as typed. The card checks `flush()` before opening the bar picker or equipment sheet, applying a preset choice or folding manually.
4. **Completion.** Failed field saves and failed completion stamps now report failure through the card. Neither starts rest or folds the card. Repeating the check succeeded at both failure points. A field commit that succeeded before a failed stamp remains saved, as the regression test expects. The comment at `WorkoutTracker/Features/ActiveWorkout/LiveSetRow.swift:496` should be read narrowly here. The completion was rolled back, while a prior successful field commit can remain.

## Verification

WT-Redesign-2, iOS 27.3, serial runs, derived data `/tmp/wt-gym02-codex`. I checked exit codes, logs and result bundles. No skipped tests.

| Independent run | Result | Exit | Artifact |
| --- | --- | --- | --- |
| Simulator preparation and whitespace checks | Passed | 0 | Fix and full ticket ranges |
| Build for testing | 0 errors, 24 warnings | 0 | `/tmp/wt-wp01d-codex-build.xcresult` |
| Focused Unit plan, 22 suites | 357/357 | 0 | `/tmp/wt-wp01d-codex-unit.xcresult` |
| BarbellUITests and LivePrefillUITests | 3/3 and 2/2 | 0 | `/tmp/wt-wp01d-codex-ui.xcresult` |
| Supplemental failure-alert UI | 3/3 | 0 | `/tmp/wt-wp01d-codex-alert.xcresult` |

**Failure checks.** Two standalone simulator probes linked the built app module and used temporary synthetic stores. Both exited 0. A real read-only SwiftData failure (Cocoa 513) restored the set, kept a separate pending rest edit and blocked another flush. Injected failures exercised recovery after storage became writable, both completion failure points, unit switching and two-row focus and removal.

For the additional UI run I hosted the built `ExerciseEntryCard` and its real rows in a temporary simulator app backed by a read-only store. Seven failed actions covered leaving the field, folding, opening the bar picker, checking twice and switching units twice. Each showed one “Couldn't Save” alert. After OK the typed 89.505 remained, the model still held 61.235 kg and the set was incomplete. I removed the temporary app afterward. The project UI tests logged five invalid-frame warnings and the unit log recorded three AVAudioSession main-thread warnings, as in earlier rounds. I did not isolate those warnings.

**Author’s evidence.** `/tmp/wt-wp01f-unit-A.xcresult` and `-B.xcresult` passed 825/825 and 790/790, with 1,615 distinct tests and no overlap. `/tmp/wt-wp01f-ui-1.xcresult` passed 7/7 and `-2.xcresult` passed 11/11. The ticket records exit 0 for each. All four logs show success and their bundles agree. No separate numeric status files were present alongside them.

- **Verified** — Independent build, affected units, both requested UI classes, isolated failure paths and alerts, and the author’s results.
- **Not verified** — Physical phone, device storage exhaustion, the rest of the Workout plan or grey suggestions. The failure-alert UI ran in an isolated host.
- **Known flaky** — None observed in these selections.

Verdict: clear
