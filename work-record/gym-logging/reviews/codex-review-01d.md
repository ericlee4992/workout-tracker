# Gym logging 01 · Independent review, round 4

Reviewed `ff26926c..d086dcf2` on `ericlee4992/gym-01-turn-on-recognition`.

## Findings

No new findings. Both round 3 findings are resolved. One failure in the author’s parallel UI run remains open outside the changed path.

1. **Saved attempt identity.** `WorkoutTracker/Domain/MachineDraft.swift:262–278,296–349,366–377` captures permanent row identifiers after the isolated save. The lookup includes newly inserted exercises and preserves draft order after deduplication. Both hand-back callers keep the saved attempt on failure and surface the changed-row error before any callback. `WorkoutTracker/Domain/MachineRecognitionStore.swift:111–135` checks the exact machine and the canonical first exercise before adding the entry. The two round 3 substitutions now fail without logging. I found no false refusal of an unchanged Add or Try Again.
2. **D106.** `docs/DECISIONS.md:342` now describes the conflict as a different exercise that would actually be logged. It distinguishes refusal before the save from a changed identity at retry. This agrees with the implementation. The full hand-back checks every saved exercise. The workout scan checks the first exercise it will log.

## Verification

I waited for `/tmp/gym01/done-r6.status` before simulator preparation, builds or tests. That file marks completion only. I checked the author’s runner output for actual exit codes and inspected the xcresult summaries, suites and failed test activities. All paths below are under `/tmp/gym01/`.

| Run | Result | Exit | Artifact |
| --- | --- | --- | --- |
| Independent simulator preparation and whitespace checks | Passed | 0 | Fix range and `342bb23e..d086dcf2` |
| Independent build for testing | 0 errors, 14 warnings | 0 | `codex-01d-build.xcresult` |
| Independent focused Unit plan | 197/197 in 15 suites | 0 | `codex-01d-unit.xcresult` |
| Author’s build for testing | Succeeded | 0 | `build-r6.log` |
| Author’s Unit plan | 1,588/1,588 | 0 | `unit-r6.xcresult` |
| Author’s UI selection | 190/191 in 13 classes | 65 | `ui-r6.xcresult` |

**Independent checks.** WT-Redesign-2 on iOS 27.3, derived data `/tmp/wt-gym01-codex`. No skipped tests. The unit run included MachineDraft (31), MachineRecognition (30), MachineRecognitionStore (14), both new retry tests, and the affected creation, machine, photo, exercise-link, gym, workout, scoring and client suites.

A separate on-disk simulator probe linked the built app module and used the current `logNew` source with a silent notification scheduler (exit 0). I simulated a failure after creation. Immediate Add and unchanged retries with existing, newly created, explicitly selected same-name and repeated exercises each created one machine and logged one entry with the expected row. Renaming a same-ID exercise so it became canonical, or replacing the saved machine with a same-ID row, blocked both hand-back and logging. Both attempts stayed saved. Changing only the second exercise blocked full hand-back and left the original first exercise eligible for logging.

**UI evidence.** I inspected the author’s UI run as requested for this domain-only fix. I did not rerun UI or the unchanged server. MachineRecognitionUITests passed 28/28, NewMachineUITests 16/16 and FloodlightScanUITests 21/21. The sole failure was `TemplateMachinesUITests.testThePickAtAccessibilitySize` at `WorkoutTrackerUITests/TemplateMachinesUITests.swift:41,164–166`. The activity trace shows Cancel on New Machine, a Pec Deck selection, gym switches and repeated swipes before the test could not reach Biceps Curl. It never saved a machine or used the changed retry logic. The same test passed in `workout-r5.xcresult`. I found no link to this diff. The author should rerun the class serially under DEVELOPMENT’s parallel-failure procedure and record the result before merge.

- **Verified** — Independent build, 197 affected unit tests, eight diagnostic scenarios, both prior fixes and the author’s evidence above.
- **Not verified** — Serial reproduction of the template failure, live recognition accuracy, physical phone or production deployment. The live privacy check remains a prerequisite for merge.
- **Known flaky** — No failures in the independent selection. The parallel template failure remains unclassified. The previously deferred exercise-page timeout was outside this UI selection.

Verdict: clear
