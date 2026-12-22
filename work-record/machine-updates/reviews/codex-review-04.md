# Machine updates 04 · Independent review, round 1

Reviewed `ab009927..72c16d75` on `ericlee4992/machine-04-machine-list`. App paths below are relative to `WorkoutTracker/`.

## Findings

1. **P2 — An invisible search can prefill an unrelated machine.** `Features/Start/TemplateMachinesTab.swift:44–61,90–94`, `Features/ActiveWorkout/AddByMachineSheet.swift:70–78`, `Features/Gyms/GymDetailView.swift:56–68,85–87`. Search for “Belt Squat” at gym A, then switch the template to gym B with no machines. The search disappears, but the empty sections still send A’s text to New Machine at B. Deleting the last machine while filtered has the same effect in the other lists. The hidden text can also filter out the first new machine. Scope the search to the gym and clear it when its field disappears, or keep it visible and clearable. Require a visible no-match state for prefill. Test gym switching and last-machine deletion while retaining the Machines ⇄ Exercises behavior.

2. **P2 — Plural and typo fallbacks admit unrelated machines in a real gym.** `Domain/MachineList.swift:209–217,233–255`. With only Cybex Prestige Strength VRS Row present, “press” returns that row. Both dropping the last s and allowing a one-edit prefix turn “press” into “pres”. Across the catalog with exact press hits removed, six unrelated models matched. “toes” also became “to” and returned 53 models, including Torso Rotation. The full-catalog press test masks this because it always includes a genuine press. Restrict plural endings and the shortened-prefix typo path together. Test these small lists alongside the existing presses, rows, hammr and bakc positives.

3. **P2 — Search and New Machine disagree on joined maker names.** `Domain/MachineList.swift:105–111,153–172,229–231`. “hammerstrength” finds all 100 Hammer Strength models. At a gym without one, Add Machine instead puts “hammerstrength” in Exercise, where saving can create a spurious exercise. I reproduced that with “lifefitness”, “bodysolid” and “startrac” too. Use the same adjacent-word recognition for makers before falling back to Exercise. Test the catalog spelling in Model. In Equipment, keep the card’s exercise when present. When absent, line 159 of `MachinePickerSheet.swift` also drops the computed `prefill.exercise` instead of using it as a fallback.

4. **P2 — Search hides the matching dumbbell exercise.** `Features/ActiveWorkout/MachinePickerSheet.swift:87–106,204–216`. On Bench Press, “dumbbell bench” or “bench” hides “Log as Dumbbell Bench Press instead”. Filtering tests only “Dumbbell” before computing the row. Match the actual counterpart name or its D51 fallback, preserving the disabled missing-row behavior. Resolve from the exercises already loaded instead of fetching again in the row. Check both searches and a missing target.

5. **P2 — Filtering hides the D19 equipment-change warning.** `Features/ActiveWorkout/MachinePickerSheet.swift:87–91,131–140`. On a frozen card, searching “impact leg” leaves a selectable machine and removes every free-weight row. That also removes the only explanation that the change starts another entry. Present it independently of free-weight matches whenever an equipment change is possible. Extend the existing frozen-card search test to assert the warning before the tap and the split afterward.

6. **P2 — The gym page shows unscoped numbers under Cable & multi-use and Other.** `Features/Gyms/GymDetailView.swift:218–221,341–351`, `Domain/GymOverview.swift:86–97`. Returning nil means use the machine-wide best and last visit. The default gym-end captures show figures beside Cable Station and Pec Deck. A “chest” search can thus show an unlabeled triceps best on a station. The brief asks for absence in these two groups. Distinguish suppressed numbers from the unrestricted A–Z case, and test a multi-use station with history in two groups. Arms correctly includes biceps, triceps and forearms.

7. **P2 — Typing in search repeats work over history and the exercise list.** `Features/Gyms/GymDetailView.swift:20–26,79–80,184–190,341–351,374–380`, `Features/ActiveWorkout/MachinePickerSheet.swift:33–47`. The gym page maps all finished workouts for its signature and computes visit statistics when rendering the header. Each displayed grouped row can rebuild the exercise dictionary and scan it for its section. Equipment builds entries once to filter and again to group the remaining matches. This contradicts the ticket’s once-per-evaluation claim. Separate the changing search from history-derived state, prepare exercise IDs once per group and retain the filtered entry alongside its machine for partitioning. Verify with a long history and a large list.

8. **P2 — The scan retry is brittle and the ticket overstates the result.** `WorkoutTrackerUITests/FloodlightScanUITests.swift:514–520`, `work-record/machine-updates/issues/04-machine-list.md:89–102`. Both author failures and my isolated failure show the bottom of the list, with the Chest section above the loaded rows. The test opens Add at the bottom and only swipes up looking for the new chest row, which moves farther from the target. I checked my simulator’s disposable UI-test store read-only. It contained the active “Insignia Series Shoulder Press” with no model link and the recognized ID for Seated Chest Press, confirming the save. Search for the typed model or return to the top first, retaining both assertions. Nine initial failures were addressed by test changes. The author’s `t04-ui-fix2` ran two tests serially and failed overall, with only the scan passing. Correct the “all 11 fixed” and “1/1 alone” claims.

9. **P3 — The AccessibilityL gym “groups” capture is the end of the list.** `WorkoutTrackerUITests/MachineListUITests.swift:296–300`. At accessibility sizes `machineGrouping.bodyArea` identifies an option inside a closed menu (`Features/Gyms/GymsPieces.swift:534–566`). The reach loop exhausts its swipes, then shoots anyway. In both committed appearances and my rerun the first and end captures show the bottom. Target the visible Group Machines By menu or the search field, assert visibility, then capture the top.

## Other checks

- The four lists share the D93 station rule and active links. A crossover station wins even with a single exercise, a dedicated cable pulldown stays in Back, and unresolved exercises leave a machine in the category fallback or Other. Body grouping keeps D98 order. Exercise grouping still lists a station under each applicable exercise. A–Z stays flat. The nil preference default writes nothing. The format guard passed at `7084bb11…`.
- Equipment computes exact matches across all machines before partitioning. For an entry without an exercise there is no suggested section. With a live exercise the Equipment form retains its name. The machine change still goes through the frozen-entry split. Search state survives tab switching. The maker fetch runs on the no-match tap and a failed fetch returns an empty prefill.
- I exercised the checkout’s Swift search and grouping code against all 1,877 models from `SeedCatalog.json`. Chest returned 579, Back 635, Nautilus 105, Hammer Strength 100. The four corresponding typos chets, bakc, nautilis and hammr produced the same counts. All 23 catalog makers prefilled correctly in their catalog spelling. The near misses above were checked on subsets as well as the full catalog.
- I inspected all 44 committed captures. Header, no-match and row text wrap at AccessibilityL where shown. The revised MachineRowOrder, TemplateMachines and MachineLink tests retain their content and behavior assertions. I found no new Reduce Motion issue.

## Verification

WT-Redesign-2, iOS 27.3, Full plan with focused selections, `/tmp/wt-04-codex`, diagnostics collection disabled. Simulator preparation and `git diff --check ab009927..HEAD` exited 0. Bundles below use the prefix `/tmp/wt-machine-04-codex-`.

| Independent run | Result | Exit | Bundle suffix |
| --- | --- | --- | --- |
| build-for-testing | Succeeded | 0 | `build.xcresult` |
| MachineList, CatalogBrowsing, MachineDraft, StoreFormatGuard, MachineRowText, GymOverview | 96/96 | 0 | `unit.xcresult` |
| MachineList UI including all captures, TemplateMachines UI | 13/13 | 0 | `ui.xcresult` |
| MachineExerciseLinks, MachineFirstLogging, DumbbellExercises | 41/41 | 0 | `links.xcresult` |
| FloodlightScan/testEditingTheScannedModelSavesItAsTypedWithoutTheLink alone | 0/1 | 65 | `scan.xcresult` |

I inspected the author’s results in `/tmp/machine-updates/runs/` and the selection in `t04-ui-selection.txt`. `t04-unit1` passed 1512/1512 (reported exit 0). `t04-ui1` passed 105/116 and `t04-ui-fix1` passed 12/14 (both logged exit 65). `t04-ui-fix2` passed 1/2 and `t04-main-exercises` passed 0/1. Both logs end in test failure. I found no independent numeric exit record for those last two. No skipped tests.

**Exercise-page timeout.** The baseline and branch logs both reach the same Seated Chest Press button in about 25 seconds, stall after tapping it, then time out querying `exerciseDetail` at `FloodlightExercisesUITests.swift:375` after about 214 and 212 seconds respectively. The baseline used a separate checkout and derived data. The test and destination screens are unchanged. This supports deferring the pre-existing failure. It does not establish its root cause or rule out a real hang.

- **Verified** — Independent build, 137 unit tests and 13 list/template UI tests passed. The additional isolated scan test failed as detailed above.
- **Not verified** — Physical phone, spoken VoiceOver, end-to-end reproduction of every search edge case and the cause of the exercise-page timeout.
- **Known flaky** — The edited-model scan assertion failed in both parallel and isolated runs. It also passed once in the author’s serial run.

Verdict: not clear
