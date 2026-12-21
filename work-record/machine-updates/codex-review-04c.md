# Machine updates 04 · Independent review, round 3

Reviewed `f9ca8d48..197395b1` on `ericlee4992/machine-04-machine-list`.

## Findings

No new findings. All three round 2 findings are resolved.

1. **P2 resolved — Dumbbell target identity.** `WorkoutTracker/Domain/WorkoutSession.swift:595–620` resolves the fetched target rows with the sheet’s `ExerciseByID.resolve` before the draft and frozen paths diverge. A missing target still returns nil. Both parameter cases passed, checking the persistent ID, snapshot name and load type. I also repeated the in-memory SwiftData probe with reversed insertion order and an equal-name tie. The sheet and tap lookups selected the same object in each case.
2. **P2 resolved — Plural matches.** `WorkoutTracker/Domain/MachineList.swift:213–221` keeps literal prefix search and requires a whole word or joined pair for an inferred singular. In isolated seeded lists, “legs” missed the Legend chest press, “plates” missed the Gym80 rack, “press” missed the Prestige row and “toes” missed Torso Rotation. Across 1,877 models, the fallback retained 341 “rows”, 527 “presses”, 386 “curls” and 37 “pullups” matches. With literal matches removed, all remaining “legs” and “plates” hits contained the actual singular.
3. **P3 resolved — Last-machine deletion.** `WorkoutTrackerUITests/MachineListUITests.swift:225–266` now uses “chest press”, which I verified would prefill Exercise. The test checks that text is absent from both fields, saves Hotel Row and confirms the replacement is visible and the stale search is gone.

## Verification

WT-Redesign-2, iOS 27.3, Full plan with focused selections, derived data at `/tmp/wt-04-codex`. Simulator preparation and `git diff --check f9ca8d48..197395b1` exited 0. I inspected the test identifiers and results. No failures or skips in these runs.

| Independent run | Result | Exit | Result bundle |
| --- | --- | --- | --- |
| build-for-testing | Succeeded | 0 | `/tmp/wt-machine-04c-codex-build.xcresult` |
| MachineListTests (14), DumbbellExercisesTests (20) | 34/34 | 0 | `/tmp/wt-machine-04c-codex-unit.xcresult` |
| Strengthened deletion test and DumbbellCounterpartUITests | 2/2 | 0 | `/tmp/wt-machine-04c-codex-ui.xcresult` |

**Author’s evidence.** In `/tmp/machine-updates/runs/`, `t04-unit3.xcresult` passed 1,514/1,514 and `t04-ui3.xcresult` passed 12/12 (11 MachineList and one DumbbellCounterpart). Neither bundle had failures or skips. Both logs end in test success. The ticket reports unit exit 0. I found no separate numeric exit codes in the author’s logs.

**Runtime warning.** Both UI runs recorded “Invalid frame dimension (negative or non-finite)” in the strengthened deletion test. The same warning appears in the previous round’s New Machine and scan flows, including `t04-ui2.xcresult`. The new test proceeds through saving the replacement and finding it. This diff changes no view layout. I found no evidence of a new layout regression and did not isolate the warning’s source.

- **Verified** — Independent build, 34 unit tests, two UI tests, author’s two bundles and the catalog and SwiftData probes.
- **Not verified** — Physical phone, spoken VoiceOver, cause of the frame warning and the separately deferred exercise-page timeout.
- **Known flaky** — None observed in this round.

Verdict: clear
