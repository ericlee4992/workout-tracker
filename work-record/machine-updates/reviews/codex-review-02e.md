# Machine updates 02 · Independent review, round 5

Reviewed `fff3a819..76062cf8` on `ericlee4992/machine-02-fold-at-start`.

## Findings

No outstanding findings. The [round 4](codex-review-02d.md) P2 was new in this ticket and is resolved.

`WorkoutTracker/Domain/CardFolds.swift:73–86` compares the equipment and optional `BarWeight`. The row’s entered value and unit both participate in equality. An explicit No bar remains distinct from an absent choice. Both the live set row and the Lock Screen fill consult this comparison.

`WorkoutTrackerTests/PreviousPerformanceTests.swift:277–308` exercises the actual equipment and set-type changes with in-memory SwiftData history. It verifies that the inherited 15 lb warmup bar is unprotected despite the earlier 15 kg choice, then checks that the working set returns to a loggable 50 kg with a 20 kg bar. I also repeated the isolated Swift check from round 4 with stand-in records and the current comparison. It returned 50 kg × 10 on the 20 kg bar, exit 0.

## Verification

WT-Redesign-2, iOS 27.3, Full plan with focused selections, `/tmp/wt-machine-codex`, diagnostics collection disabled. Simulator preparation and `git diff --check fff3a819..HEAD` exited 0.

| Independent run | Result | Exit | Bundle |
| --- | --- | --- | --- |
| build-for-testing | Succeeded | 0 | `/tmp/wt-machine-02e-codex-build.xcresult` |
| 17 unit suites including CardFolds, PreviousPerformance, WorkoutActivityContent, BarbellLogging and BarbellMath | 285/285 | 0 | `/tmp/wt-machine-02e-codex-unit.xcresult` |

I confirmed the new regression passed by name. I inspected the author’s result bundles, logs and exit statuses under `/tmp/machine-updates/runs/`. Per the brief, I used the author’s UI evidence for this comparison-only fix and did not rerun UI tests.

- `t02-r5-unit.xcresult` passed 1494/1494, exit 0.
- `t02-ui5.xcresult` passed 19/19, exit 0. FoldCard passed 15, LivePrefill 2 and Barbell 2, with zero failures or skips.
- `t02-mut5.xcresult` passed 17/18, exit 65. Removing the fix failed only the new regression, at both the pound-bar classification and the final working-set check.

- **Verified** — Independent build and 285 unit tests passed with zero skips. The author’s UI results match the ticket.
- **Not verified** — Physical phone behavior, spoken VoiceOver and a real storage failure. The documented limit on remembering a chosen bar after process termination remains.
- **Known flaky** — Earlier Lock Screen and receipt capture issues were outside this round’s selection. No flake observed here.

Verdict: clear
