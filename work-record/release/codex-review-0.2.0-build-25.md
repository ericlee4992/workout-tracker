# Stacked 0.2.0 (25) — independent release review

Reviewed `ericlee4992/release-0.2.0-25` at `f1333a0a` against build 24 (`8889ed13`) and the release base (`b6a2d6f3`). The build and Unit plan passed. The migration preserved the logged sets. Two cases in an unfinished plate-loaded workout can still offer inherited numbers that D108 excludes.

## Findings

1. **P2 — A reps-only suggestion survives the update and can be logged.** `WorkoutTracker/Domain/WeightEntry.swift:86–95,114–119`, `WorkoutTracker/Domain/WorkoutSession.swift:793–821`. Build 24 allows clearing the weight on a checked row and then using Add Set. The copy has reps, no weight and a prefill timestamp (`8889ed13:WorkoutTracker/Domain/WorkoutSession.swift:758–785,821–833`). On a migrated fixture copy with that draft shape, settlement left **10 suggested reps** and set the mode to One side. Entering only 35 made Done available and completion saved **70 lb × 10**. The guard requires a non-nil weight before checking either suggestion. D108 explicitly excludes even the reps. The ordinary 60 × 10 inherited pair cleared correctly, and a typed 9 alone survived correctly.

   Detect an untouched legacy prefill with suggested reps alone on a weighted plate-loaded card before assigning its mode. Clear the suggestion, preserve entered reps and exclude an unlabelled source with only reps from Add Set and preset carry. Test migration, the next card after Done, and entering only weight afterward. Completion should still require reps.

2. **P2 — Editing just one box in build 24 hides the other box's origin.** `WorkoutTracker/Domain/SetSuggestion.swift:39–46`, `WorkoutTracker/Domain/WeightEntry.swift:93–95,114–119`, `WorkoutTracker/Domain/WorkoutSession.swift:1135–1157`. Start with an inherited 60 × 10, change only reps to 9 and dismiss the keyboard. Build 24 clears the **whole row's** only marker on either commit (`8889ed13:WorkoutTracker/Features/ActiveWorkout/LiveSetRow.swift:114–122,454–458`, `8889ed13:WorkoutTracker/Domain/WorkoutSession.swift:831–840,954–970`). After migration, neither source exists. I observed zero suggestions, Done available and **60 × 9** saved by completion. That 60 could have meant one side. The reverse edit retained the inherited 10 alongside a typed 75. This is the reverse of losing a typed value. I found no path that mistakes a committed build 24 weight or rep count for a marked prefill and empties it.

   Preserve both values. A mixed draft and a fully typed pair can be identical on disk. Never infer authorship from matching history or clear an unmarked pair. Flag this ambiguity in the release record and require confirmation in the app before an ambiguous legacy plate pair can be logged, withholding Done until confirmed. Cover each single-field edit and a fully typed control. If retaining the existing one-tap behavior, record the explicit exception to D108 with the user.

3. **P3 — The first-launch description misses automatic recovery and other draft writes.** `work-record/release/0.2.0-build-25.md:50–53`. On first appearance, `WorkoutTracker/App/RootView.swift:121–132,151–164` resumes the active workout. Its next card opens automatically (`WorkoutTracker/Domain/CardFolds.swift:123–139`). The row task can save changes immediately (`WorkoutTracker/Features/ActiveWorkout/LiveSetRow.swift:157,598–617`, `WorkoutTracker/Domain/PreviousPerformance.swift:224–228`). Done also settles the **next** card after logging the preceding one (`WorkoutTracker/Features/ActiveWorkout/WorkoutActivityCommands.swift:149–165,194,208–217`). Settlement assigns modes to empty drafts and drops obsolete bar fields if a rack became plate-loaded. In the reclassification control, the 34 lb bar was removed while the 60 lb total and 10 reps stayed. That behavior is covered by the category-change tests.

   Distinguish the unchanged startup preparation from automatic workout recovery. State that open drafts may change on first launch, specify which suggestions can be identified, and describe mode assignment and bar removal. Qualify preservation as applying to logged sets and entered set totals and reps. Explicitly choosing One side can still clear an unknown open weight by design.

## Release checks

- **Scope.** The 49 paths since build 24 match the record, with 1,851 additions and 612 deletions. All 45 app paths trace to gym logging 01–03 and weight precision 01. The four server paths are gym logging 01's policy and test plus docs audit 03's README and environment comment. I checked the five final clear reports. Widget, Watch, Config and What's New sources are unchanged. Outside those paths, the summary also covers build 24 closeout records, the refreshed README workout image, the two audit helper scripts under the audit record, and the generated Workout plan matching the two new UI classes. No unaccounted runtime or release tooling change surfaced. The release branch alone has ten version edits and four records (README, STATE, release record and brief).
- **Versions.** Parsed all five native targets in Debug and Release. All ten configurations and both built plists in `Debug-iphonesimulator/WorkoutTracker.app` and its embedded `PlugIns/WorkoutTrackerWidget.appex` agree on **0.2.0 (25)**.
- **Store.** The only model additions are optional `SetRecord.weightSource`, `repsSource` and `weightEntry` at `WorkoutTracker/Domain/Models.swift:605–616`. The old approved fingerprint matches `build24Fingerprint` (`3ce4f926…`). The new one is `9ff1c53b…`. The fixture comparison checks every original entity row and column before editing. All 74 sets survived, including 60 completed sets, with all three new fields nil. The safety-copy check detects the old format before open and clears after migration. I found no new launch repair, seed change in production or preference rewrite.
- **Gate S and audience.** STATE and the record agree on installed build 24, Gate S required and skipped by the user's December 24 decision, N1's on-device copy and its loss on deletion. Build 25 is Developer only. Friends last had 20 and remain excluded pending the user's gym check. Refused saves 01 remains the recorded exception.
- **Privacy and server.** The matching paths are the workout camera, Add Exercise → Machines, New Machine from that flow, gym detail and Ask AI's equipment step. Other New Machine scans default to off. I traced `IdentifyEquipmentSheet.swift:121,402–474,686–699` through `MachineRecognitionStore.swift:9–42`, `MachineRecognition.swift:62–99`, `AIServerClient.swift:47–54` and `server/src/ai.ts:355–397` against `server/src/pages.ts:50–54,108–132`. Alongside the redrawn scan and seeded exercise catalog, each active machine contributes a request-local position, name, maker/model, category and exercise names. The server rebuilds the allowed fields. No gym name, stored machine photo, machine UUID, local OCR or workout history goes with the list. The shape-rejection retry omits it. The server tree matches `a895aae1`, recorded as deployment `2d6b03af`.
- **What to Test.** The approved text describes available behavior. A workout with a gym has the scan action, eligible suggestions appear grey, One side doubles the entered plates for weighted exercises, and Profile → Send Feedback is wired. The note promises no recognition accuracy.

## Verification

Xcode 27.3, WT-Redesign-2, iOS 27.3, derived data `/tmp/wt-rel25-codex`. I inspected the process results, logs and xcresult summaries.

| Check | Result | Exit |
| --- | --- | --- |
| Simulator preparation, whitespace for both ranges, test plan consistency, release source and deployed server comparisons | Passed | 0 each |
| Debug simulator build | 0 errors, 18 warnings, `/tmp/wt-rel25-codex-build.xcresult` | 0 |
| Unit plan, serial | 1,703/1,703 in 166 suites, 0 failed, 0 skipped, `/tmp/wt-rel25-codex-test.xcresult` | 0 |
| Author's Unit evidence inspected | 1,703/1,703, 0 failed, 0 skipped, `/tmp/wt-rel25-unit.xcresult`, `/tmp/stacked-release-0.2.0-25/unit.status` | 0 |
| Supplemental simulator diagnostics | Six settlement cases, then seven cases with next-set and completion checks | 0 each |

The diagnostics linked the built app module and used temporary copies of the synthetic build 24 fixture. I varied the first Incline draft before migration, read it through a fresh context after settlement and prefill, then checked the generated Done availability and the completion service. These were domain checks, not UI taps. The initial standalone host exited 134 because the system notification center requires an app bundle. Both completed runs used a silent notification scheduler. Temporary copies were removed.

- **Verified** — Build, version metadata, Unit plan including the five migration tests, author evidence, source and policy comparisons, and the draft cases above.
- **Not verified** — Physical phone, real gym accuracy, live deployment or account state. No UI or server tests were requested for this release branch. No archive, upload or deploy.
- **Known flaky** — No Unit failures or skips in either run. Both bundles contain main-thread audio warnings. The deferred UI hangs were outside this selection.

Verdict: not clear
