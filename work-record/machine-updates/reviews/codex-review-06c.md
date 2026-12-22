# Machine updates 06 · Independent review, round 3

Reviewed `7280652f..594b8d3b` on `ericlee4992/machine-06-recognise-machine`, dispatched at `01da5143`. I checked through `f810eee5`. The only changes after `594b8d3b` were the review brief and ticket evidence.

## Findings

No new findings. All seven round 2 findings are resolved for the ticket’s **built, off until measured** state.

1. **Add and Log.** `MachineRecognition.logNew` now fetches by the created machine’s UUID in the logging context and checks uniqueness, liveness, archive status and gym membership. I repeated the on-disk SwiftData probe with an empty gym and a one-machine gym. After a separate context inserted the machine, the original relationship still missed it but the new lookup succeeded in both cases. The real cross-context creation test and the UI test that enters “Fresh Press”, taps Add and Log and checks the card both passed.
2. **Maker conflicts.** Maker identity no longer depends on exercise names. The Matrix, Life Fitness and Hammer Strength conflicts returned choices even with the corresponding custom exercises. All 23 bundled makers produced distinct, nonempty word sets. In synthetic single-machine checks across 1,877 catalog models, exact maker and model readings with a matching exercise passed the rule. Adding a different known maker to the reading blocked automatic selection in all 1,877 cases. These inputs test the decision logic only.
3. **Duplicate IDs.** The request records ambiguous IDs before numbering or applying the cap. The decision excludes both original and current duplicates from automatic picks and choices. The surviving twin no longer inherits the original number. In a 151-row probe, a duplicate in position 151 excluded its twin in position 1, leaving 149 sent machines.
4. **Reproducible rescoring.** Saved replies retain the gym UUID, request, candidates, generic words and maker sets. The offline path checks the photo and gym and uses the saved vocabulary. I changed the live vocabulary after a synthetic round trip. The strict score still counted the wrong automatic match.
5. **Exercise identity.** The first exercise ID goes through `ExerciseByID.resolve`. In both insertion orders of the shared-ID Alpha Press and Zeta Press probe, the logging and display lookups agreed on the same weighted Alpha Press record.
6. **Note lifetime.** A replacement workout clears prior notes in the start flow and coordinator. Lock Screen completion drops the relevant note after the set save. The workout screen reconciles on appearance. Resuming the same workout retains eligible notes. I traced the wiring and ran the affected runtime and card tests.
7. **Measurement report.** Expected rows now show the resolved name and an ID prefix. The guide explains the ID option. In a synthetic mixed report, one known choice hit and one new machine offered choices produced 1/1 for known-machine coverage. A wrong automatic match on a new machine still counted as wrong.

## Verification

I waited for `/tmp/machine-updates/runs/t06-scope.done` before starting. WT-Redesign-2, iOS 27.3, Full plan with focused selections, derived data at `/tmp/wt-06-codex`. Simulator preparation and `git diff --check` for the fix range and full ticket exited 0. I inspected the individual suite counts and results. No skipped tests.

| Independent run | Result | Exit | Bundle |
| --- | --- | --- | --- |
| build-for-testing | Succeeded | 0 | `/tmp/wt-machine-06c-codex-build.xcresult` |
| Recognition (30), store (7), scoring (2), PhotoText (2), WorkoutSession (15), CardFolds (47), MachineDraft (28), AIServerClient (26), WorkoutActivity (15), StoreFormatGuard (5) | 177/177 | 0 | `/tmp/wt-machine-06c-codex-unit.xcresult` |
| WorkoutActivityContent (39) and HeartRateSeries (26) | 65/65 | 0 | `/tmp/wt-machine-06c-codex-runtime.xcresult` |
| MachineRecognitionUITests including captures and Add and Log | 13/13 | 0 | `/tmp/wt-machine-06c-codex-ui.xcresult` |

The unit bundles recorded main-thread warnings in CardFoldsTests (3) and HeartRateSeriesTests (15). The extended Add and Log UI test passed with one invalid-frame warning, also seen in earlier New Machine flows. I did not isolate the warning’s source.

**Author’s evidence.** Under `/tmp/machine-updates/runs/`, `t06-scope-unit.xcresult` passed 1,578/1,578 (exit 0), `t06-scope-ui.xcresult` passed 97/98 (exit 65) and `t06-scope-ui2.xcresult` passed 40/40 (exit 0). The only failure was the previously deferred query timeout in `FloodlightExercisesUITests/testMachinePageExerciseRowOpensTheExercise`. All 13 recognition tests passed there. The earlier `t06-r2-unit.xcresult` passed 104/104 (ticket exit 0). Its measurement entry returns early without a configured photo folder.

- **Verified** — Independent build, 242 unit tests, 13 UI tests, author’s bundles and the isolated checks above. Server code did not change in this round.
- **Not verified** — Actual recognition accuracy, physical phone, spoken VoiceOver, live AI behavior and the cause of the deferred timeout. No live measurement, deployment or installation performed. Keep recognition off pending the user’s photo measurement, approval of the wording and server deployment.
- **Known flaky** — None observed in the focused runs.

Verdict: clear
