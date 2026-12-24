# Gym logging 01 · Independent review, round 2

Reviewed `40d45d4f..0c2be04d` on `ericlee4992/gym-01-turn-on-recognition`. The later commit `19125597` changes only the ticket’s evidence. The original archived-card reproduction is fixed. The remaining identity failures below used synthetic duplicate or changing records. They do not establish how often those records occur.

## Findings

1. **P1 — A station pick can log on a different machine.** `WorkoutTracker/Features/Gyms/IdentifyEquipmentSheet.swift:214–218,522–528,597–610`, `WorkoutTracker/Domain/MachineRecognitionStore.swift:59–67`. The send and reply checks catch shared IDs, but the station picker hands back just the machine UUID for lookup. I got a sure match for Panatta with two exercises, then inserted a same-ID replacement and archived Panatta before selecting Seated Chest Press. The store identified the UUID as shared, yet `usableMachine` returned Replacement because it alone was active at this gym. The entry saved against Replacement, which only offered Leg Press. A choice can change identity the same way. The gym page also reduces a found machine to its UUID and opens the first active match (`GymDetailView.swift:132–134,146–151`). Keep a local persistent row identifier alongside each candidate through choice, station pick and opening. At use, require that exact row, an unambiguous store lookup and current eligibility. Reject stale selections without writing. Cover the swap after the reply and a duplicate arriving at another gym.

2. **P2 — A typed exercise can still log a different name and load type.** `WorkoutTracker/Domain/MachineDraft.swift:277–280,295–296,319`, `WorkoutTracker/Domain/MachineRecognitionStore.swift:85–91`. With Zeta Row (assisted, Back) and Alpha Press (weighted, Chest) sharing an ID, the merged form kept Zeta Row and displayed Back. Creation reduced it to the shared UUID. `ExerciseByID.resolve` then selected Alpha Press and the log was weighted in both insertion orders. The canonical resolver correctly agrees with a machine tap, but the form promised a different exercise. Validate the typed row against the canonical exercise before saving. If the selected name cannot be represented by that ID, keep the form open and explain the conflict. Test both insertion orders through creation and log, including no partial save on rejection.

3. **P2 — “Not this one” can delete an unrelated draft.** `WorkoutTracker/Domain/ScanMatchNotes.swift:28–55`, `WorkoutTracker/Features/ActiveWorkout/ActiveWorkoutView.swift:1004–1006,1025–1037`. Two live cards on the same station with the same entry UUID but different exercises both passed the note check after pruning. Running the tap guard and delete on the second card removed Leg Press, left the scanned Seated Chest Press and cleared its undo note. Bind the runtime note to the saved entry, workout and machine rows. Use those identities for lookup, pruning, invalidation and removal, or fail closed on ambiguous entries. Add a regression with a same-ID second card that must never receive the first card’s action.

4. **P2 — A missing gym row silently falls back to a UUID twin.** `WorkoutTracker/Domain/MachineDraft.swift:270–272`, `WorkoutTracker/Domain/MachineRecognitionStore.swift:49–54,111–114`, `WorkoutTracker/Features/Gyms/IdentifyEquipmentSheet.swift:419`. With Sample and Neighbor sharing an ID, I saved Neighbor’s row identifier, removed that row from a synthetic store, then passed its identifier to creation. The single remaining UUID match won, saving the machine at Sample. A later log refusal is too late to undo that save. This probe simulated row removal, distinct from ordinary in-app archival. Only allow the singleton fallback when no row was supplied. Also capture the original gym row in the scan scope. If the workout and sheet both switch to the twin, the old UUID-only scope currently passes. Test both stale cases and unchanged machine/exercise counts.

5. **P3 — The gym page’s “All machines” still keeps the filter.** `WorkoutTracker/Features/Gyms/IdentifyEquipmentSheet.swift:189–192`, `WorkoutTracker/Features/Gyms/GymDetailView.swift:61,128,144–151`. A no-result search followed by the gym’s own Scan Machine → unsure → All machines only dismisses the sheet. The same no-result search remains. Wire that explicit list action to clear `query` and preserve it on Cancel. Extend the workout search regression to the gym page.

6. **P3 — The measurement tool now sends a different list.** `WorkoutTrackerTests/MachineRecognitionMeasurement.swift:92–93,129–136` and `WorkoutTracker/Features/Gyms/IdentifyEquipmentSheet.swift:411–417`. With an archived twin and one active candidate, the app built a list of zero and the measurement path built a list of one. A fresh measurement would send a machine the app excludes and could score a match the app cannot make. Use the same store-aware request builder for both. Keep offline rescoring tied to its saved request. Test parity with an archived or other-gym twin without making a service call.

## Round 1 follow-up

- **1–2.** Card reuse now compares both persistent rows. The request and reply exclude store-wide duplicates at those two points. Both creation callers pass the gym row. An immediately saved gym resolved to the same persistent identifier across contexts on disk, and each of two present same-ID gyms received its own machine. Findings 1–4 cover the remaining gaps.
- **3.** The merge preserves changed exercise rows, order, chosen IDs, model, category and unit through the resumed scan. Letting the scan refine unchanged search text is consistent with D106. The non-workout form still fills gaps in the scan. The shared-ID save issue is downstream of that merge.
- **4–5.** Both workout routes clear the search for All machines. Cancel and tab changes keep it. The real resting add block at XS now measures 98 pt including the 10 pt gap, up from 96 pt. I found no other secondary-button caller depending on the old 43 pt height. Default and AccessibilityL measurements stayed unchanged.
- **6–7.** STATE and the measurement guide agree on deployment ownership and timing. SPEC and README now cover the result paths, retry, signed-out behavior and thumbnail. The source and build 24 are distinguished. D106’s exact-row promise remains stronger than the code in the cases above. No measured accuracy is claimed.

## Verification

I waited for `/tmp/gym01/workout-r2.status` (exit 0) before preparing WT-Redesign-2 or starting builds or tests. iOS 27.3, serial runs, derived data `/tmp/wt-gym01-codex`. Artifacts below are under `/tmp/gym01/`. I checked the logs, status files and result bundles.

| Independent check | Result | Exit | Artifact |
| --- | --- | --- | --- |
| Simulator preparation and whitespace checks through `0c2be04d` | Passed | 0 | Fix and full ticket ranges |
| Build for testing | 0 errors, 14 warnings | 0 | `codex-01b-build.xcresult` |
| Focused Unit plan, 16 suites | 228/228 | 0 | `codex-01b-unit.xcresult` |
| MachineRowText (13), UnitPrecedence (6), MachineFirstLogging (5), MachineCreation (4) | 28/28 | 0 | `codex-01b-adjacent.xcresult` |
| MachineRecognitionUITests | 27/27 | 0 | `codex-01b-ui.xcresult` |

The first 16 suites were MachineRecognition (30), MachineRecognitionStore (9), MachineDraft (30), AIServerClient (26), CardFolds (47), WorkoutSession (15), MachineExerciseLinks (17), MachineList (14), EquipmentLifecycle (13), GymCreation (6), GymSelection (3), ScanMachine (5), ScanPhotoAsShown (5), ShutterInFlight (4), PhotoText (2) and MachineRecognitionMeasurementScoring (2).

**Diagnostic checks.** In-memory and temporary on-disk simulator probes linked the built app module. I exercised the store helpers and reproduced the picker and note action sequences outside the UI. For the standalone log check I used the current `logNew` source with a silent notification scheduler. The probes and SwiftUI size check exited 0 and printed the discrepancies above. Six UI tests logged invalid frame dimensions and the first unit run logged three AVAudioSession main-thread warnings. I did not isolate their causes.

**Author’s evidence.** `unit-r2.xcresult` passed 1,582/1,582 (exit 0). `gyms-r2.xcresult` passed 111/112 (exit 65), including 27/27 recognition tests. `workout-r2.xcresult` passed 94/94 (exit 0). No skipped tests. Earlier `fu-r1.xcresult` and `fui-r1.xcresult` show 69/69 and 4/4 with success markers. The ticket reports exit 0 for both, with no separate status files for those two runs. The server diff since round 1 is empty. I inspected `server.log` and `codex-01-server.log` (365/365 Vitest plus 21/21 scripts, prior independent exit 0) without rerunning them.

**Outside the reviewed range.** `git diff --check 0c2be04d..19125597` exits 2 for one trailing space at `work-record/gym-logging/issues/01-turn-on-recognition.md:148`. Remove it on the next ticket update.

- **Verified** — Independent build, affected units, recognition UI run, author’s bundles, earlier server results, routing, layout and synthetic store checks.
- **Not verified** — Physical phone, real recognition accuracy, live AI, production deployment, installation or the frequency of duplicate identities in user data. Keep deployment and the live privacy check before merge.
- **Known flaky** — The author’s only failure was the previously recorded UI query timeout in `FloodlightExercisesUITests/testMachinePageExerciseRowOpensTheExercise`. The possible hang remains open.

Verdict: not clear
