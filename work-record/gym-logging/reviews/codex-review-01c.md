# Gym logging 01 · Independent review, round 3

Reviewed `0c2be04d..ff26926c` on `ericlee4992/gym-01-turn-on-recognition`. The later `2f082f84` only records the author’s test evidence. The six round 2 reproductions are fixed. A saved creation attempt still has a separate identity gap on retry.

## Findings

1. **P2 — Try Again can log a different exercise or machine from the locked form.** `WorkoutTracker/Domain/MachineDraft.swift:259–262,331–332,350–357,366–370`, `WorkoutTracker/Domain/MachineRecognitionStore.swift:111–128`, `WorkoutTracker/Features/Gyms/IdentifyEquipmentSheet.swift:338–359`. The ticket lists the UUID lookups, but the saved attempt can survive a failed log. `Created` only retains UUIDs and the retry skips the creation-time `mixedUp` check.

   In a temporary on-disk store I gave Chosen Press (weighted) and Zeta Pull (assisted) the same ID. Chosen Press was the canonical row and saved correctly. I simulated failure after creation, renamed Zeta Pull to Alternate Pull, then retried the same attempt. Both `resolve` and the log now picked Alternate Pull, and the entry captured the assisted load type. In a separate probe, physically removing the created machine and inserting a same-ID replacement at the gym allowed the retry to log on the replacement. That second case requires actual row removal, beyond ordinary in-app archival. Both cases are synthetic. I found no evidence of their frequency in user data.

   Capture the saved machine’s persistent identifier and the resolved exercise row identifiers after the successful save. Require the same rows on hand-back and retry, including agreement with the current canonical first exercise. If they changed, explain that the machine was saved but the entry could not be logged. Keep the saved attempt and write no substitute entry. Test the rename, a replacement, and an unchanged retry that produces exactly one machine and one entry.

2. **P3 — D106 overstates which typed exercises are refused.** `docs/DECISIONS.md:342`, `WorkoutTracker/Domain/MachineDraft.swift:285–293`, `WorkoutTrackerTests/MachineDraftTests.swift:327–353`. D106 says sharing an ID with any differently named exercise causes refusal. The code and test deliberately accept the name a machine tap would use. Clarify the decision with “If a machine would log a differently named exercise because two exercises share an ID, New Machine explains the conflict and saves nothing.” Keep the current behavior for ordinary and canonical names.

## Round 2 checks

- **1 and 4 — Machine and gym identity.** The original station swap was rejected, including after `see`. An archived or other-gym twin blocks the request and tap. Choice drawing uses `listedMachine`. Selection, station logging and Open Machine use the throwing store check. A read failure leaves a retry path. Gym navigation carries the persistent identifier. Switching the workout and sheet to a same-ID gym failed the original scope check, and a missing supplied gym row produced `gymMissing`.
- **Save order.** Gym creation saves before hand-back. Ordinary, template and repeated workouts go through `startWorkout`, which saves before returning. Templates and repeats save their populated workouts too. Creation saves before returning the machine identity, and `addEntry` saves before the note captures its row. A newly saved gym’s identifier matched across contexts. Request numbers and exclusions are local to a scan. The remaining presentation-only fold keys use UUIDs. Finding 1 covers the saved attempt’s longer lifetime.
- **2 — Exercise refusal.** Matching and the conflict check use the same name normalization. Case, spacing, accents and an ordinary new name passed the probes. A differently named noncanonical exercise was refused in both test insertion orders. I found no false refusal of an unshared exercise.
- **3 — Notes.** The original draft alone received the note when another exercise on the same machine shared its entry UUID. Lookup, pruning, tap validation, lock-screen removal and workout cleanup use persistent rows. Workout identifiers stayed stable through Cancel and empty Finish in the on-disk probe.
- **5 — Gym page.** All machines clears the search and Cancel keeps it. Supplying both callbacks leaves `picksFromList` false. Signed-out and error actions still offer typing, including the offline and limit cases. The author’s scan outcomes tests also exercise offline and signed-out hand-back.
- **6 — Measurement.** The app and fresh measurement now use `MachineRecognition.request(at:in:)`. An archived twin left zero sent rows. Offline rescoring still reads the saved request. SPEC describes the search clearing. No real-world accuracy was measured.

## Verification

I waited for `/tmp/gym01/workout-r5.status` (0) before preparing WT-Redesign-2 or starting any build or test. iOS 27.3, serial tests, derived data `/tmp/wt-gym01-codex`. Paths below are under `/tmp/gym01/`. I checked the status files, logs and result bundles.

| Independent check | Result | Exit | Artifact |
| --- | --- | --- | --- |
| Simulator preparation, fix and full-ticket whitespace checks | Passed | 0 | Through `ff26926c` |
| Build for testing | 0 errors, 30 warnings | 0 | `codex-01c-build.xcresult` |
| Focused Unit plan, 26 suites | 356/356 | 0 | `codex-01c-unit.xcresult` |
| MachineRecognitionUITests | 28/28 | 0 | `codex-01c-ui.xcresult` |

Unit coverage included MachineRecognition (30), MachineRecognitionStore (12), MachineDraft (31), measurement scoring (2), AIServerClient (26), photo handling, machines, gyms, workout sessions, template starts, folds, heart-rate ownership and Live Activity commands. No skipped tests. Six UI tests logged invalid frame dimensions. The unit log contains 33 AVAudioSession main-thread warnings. I did not isolate their causes.

**Diagnostic probes.** Two standalone checks linked the built app module on the reviewer simulator and used temporary synthetic SwiftData stores. I used the current `logNew` source with a silent notification scheduler for the standalone process. Both exited 0 and printed the observations above. I simulated the first post-save failure, without a real disk failure.

**Author’s evidence.** `unit-r5.xcresult` passed 1,586/1,586 (exit 0), `gyms-r5.xcresult` passed 112/113 (exit 65), including 28/28 recognition tests, and `workout-r5.xcresult` passed 94/94 (exit 0). The earlier `fu-r4b.xcresult` and `fui-r4b.xcresult` passed 75/75 and 5/5. Both logs show success and the ticket reports exit 0, with no separate status files for those two. Server files are unchanged since round 1. I checked the earlier logs (365/365 Vitest and 21/21 scripts, prior independent exit 0) without running server tests again.

- **Verified** — Independent build and tests, author’s bundles, static checks and synthetic reproductions above.
- **Not verified** — Physical device, real-photo accuracy, live AI, production deployment or installation. The privacy page still needs deployment and a live check before merge.
- **Known flaky** — The author’s sole failure was the previously recorded query timeout in `FloodlightExercisesUITests/testMachinePageExerciseRowOpensTheExercise`. The possible hang remains open.

Verdict: not clear
