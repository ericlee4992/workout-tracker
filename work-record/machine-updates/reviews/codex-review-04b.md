# Machine updates 04 · Independent review, round 2

Reviewed `72c16d75..f9ca8d48` on `ericlee4992/machine-04-machine-list`. Compared the gym page with `ab009927`. App paths are relative to `WorkoutTracker/`.

## Findings

1. **P2 — The dumbbell button can log a different exercise from the one found by search.** `Features/ActiveWorkout/MachinePickerSheet.swift:28,93–96,109–114,227–229`, `Domain/WorkoutSession.swift:600–601,604–612`. The sheet now uses `ExerciseByID.resolve`, which chooses the lowest name and then persistent ID among rows with the same UUID. The tap still takes the first unsorted fetch result. In a minimal in-memory SwiftData probe using the production resolver and tap predicate, I saved “Flat Dumbbell Press” (assisted) then “Dumbbell Bench Press” (weighted) with the Bench Press target UUID. Search for “bench” would show the weighted row. The tap lookup returned the assisted row. That changes the relationship and the draft snapshot or the new entry created by a split. Resolve the fetched candidates with `ExerciseByID.resolve(...)[targetID]` in the service too. Test duplicate targets in both insertion orders and assert the chosen persistent ID, snapshot name and load type agree with the sheet.

2. **P2 — Plural fallback still turns unrelated machines into hits.** `Domain/MachineList.swift:212–219,238–243`. With only Legend Fitness 1100 Chest Press at the gym, “legs” returns the chest press because “leg” is a prefix of “legend”. With only Gym80 5226 Half Rack Platform, “plates” returns the rack via “plat”. Both suppress the no-match state. Also, `singulars("biceps")` returns `["bicep"]` despite the comment at line 185. With literal prefix hits removed from the seeded catalog, 37 of 40 “legs” hits came from Legend without a “leg” word, and two “plates” hits came from “platform”. Keep prefix matching for what was typed, but require a complete word or joined pair for the inferred singular. Add those two single-machine regressions. All 341 “rows”, 527 “presses” and 386 “curls” hits already contain the corresponding whole singular word or pair.

3. **P3 — The last-machine regression passes even if the old search survives.** `WorkoutTrackerUITests/MachineListUITests.swift:225–251`, `Domain/MachineList.swift:157–161`. “chest” is a body part, so even the old code would leave both form fields empty. Hiding the field and message also happens independently of clearing the query. Search for “chest press” (eligible for Exercise prefill), assert the new form is empty, then save a differently named machine and check for an empty search and a visible new row. That catches removal of either the prefill guard or the query reset.

## Round 1 checks

- **Search state and prefill (#1, #3).** All four prefill paths require a nonempty inventory and zero machine matches. The reset handlers cover the last deletion and the template’s gym switch. The picker keeps the gym ID and query across tab switches, and `chooseInitialGym` leaves a valid selection alone. I found no remaining hidden prefill on those paths. All 23 makers worked with spaces and punctuation removed, including the four joined names in the brief. Equipment keeps the card’s exercise and falls back to the computed exercise when absent.
- **Search precision (#2).** The Prestige Row and Torso Rotation cases are fixed. In a Swift probe of the checkout’s search code against all 1,877 seeded models, “chest” and “chets” each found 579, “nautilus”, “nautilis” and “nautlius” each found 105, and “hammer strength”, “hamer strength”, “hammr” and “hammerstrength” each found 100. “bakc” found 634 of 635 “back” hits. Only the Lying Leg Extension with Adjustable Backrest dropped out, as expected under the whole-word typo rule. One remaining ambiguity under that rule is “hammer” matching “jammer” when no literal Hammer is present. I saw that for five models, including Panatta 1HP534 Jammer. This follows the specified one-edit rule.
- **Equipment (#4, #5).** The missing target retains its mapped name and disabled button. The lock note is independent of the free weights and the tap still calls the D19 split path. The UI assertion checks the warning and the new machine label. It does not independently verify the original entry’s completed sets.
- **Gym figures and cost (#6, #7).** Exercise still scopes by matching name, A–Z keeps machine-wide numbers and a stored selection wins. Cable & multi-use and Other show last use alone per revised D102. Both screens now build each search entry once. Visits are cached with machine use and exercise IDs are grouped once. I accept the existing linear `historySignature` for this ticket. A synthetic in-memory SwiftData check on this Mac took median 1.34 ms for 1,000 workouts and 6.97 ms for 5,000 to build and compare the signature over 21 runs. These are isolated measurements, excluding rendering.
- **Scan and captures (#8, #9).** The scan test now looks upward first and keeps both assertions. The corrected ticket records the earlier two-test run as 1/2. I inspected the 44 replacement captures. Light and dark AccessibilityL gym shots show the Body area menu, search and Chest heading at the top, and Other and Add Machine at the end.

## Verification

I prepared WT-Redesign-2 (iOS 27.3) with the repository script, then used the Full plan, `/tmp/wt-04-codex` and two UI workers. Preparation and `git diff --check 72c16d75..f9ca8d48` exited 0. I checked the individual test identifiers and summaries. No tests skipped.

| Independent run | Result | Exit | Result bundle |
| --- | --- | --- | --- |
| build-for-testing | Succeeded | 0 | `/tmp/wt-machine-04b-codex-build.xcresult` |
| MachineList (14), CatalogBrowsing (25), GymOverview (12), DumbbellExercises (19), StoreFormatGuard (5) | 75/75 | 0 | `/tmp/wt-machine-04b-codex-unit.xcresult` |
| MachineList UI (11 including four captures), DumbbellCounterpart UI (1), FloodlightScan edited-model test (1) | 13/13 | 0 | `/tmp/wt-machine-04b-codex-ui.xcresult` |

**Author’s evidence.** No app or test changes between `07baebc8` and the reviewed tip. In `/tmp/machine-updates/runs/`, `t04-unit2.xcresult` passed 1,513/1,513 (ticket exit 0, log says test succeeded without a separate numeric exit). `t04-unit-r1c.xcresult` passed 14/14. `t04-ui2.xcresult` passed 119/120 (logged exit 65). All selections in `t04-ui-selection-final.txt` were represented, with no extras or skips. The only failure was `FloodlightExercisesUITests/testMachinePageExerciseRowOpensTheExercise`, the same UI query timeout as in `t04-main-exercises.xcresult` (0/1). The earlier `t04-ui-fix2.xcresult` also failed only that test, with the scan test passing. The baseline supports tracking the timeout separately.

- **Verified** — Build, 75 focused unit tests including the approved store format, 13 focused UI tests, author’s bundles, committed captures and the isolated probes above.
- **Not verified** — Duplicate-target behavior in the full app, physical phone, spoken VoiceOver, on-device performance and the cause of the pre-existing exercise-page timeout.
- **Known flaky** — None observed in this rerun. The revised scan test passed in both the author’s run and mine.

Verdict: not clear
