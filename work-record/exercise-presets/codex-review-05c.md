# Exercise-presets 05 · Independent review, round 3

Reviewed `e41526b6..a7b4ead6` on `ericlee4992/presets-in-workout`. Both round-2 simulator reproductions now pass. A new probe found a draft that the app accepted as a completed 65 lb lift on a 75 lb bar. Two other probes found ways to file sets under a variation the user did not select for them.

## Findings

1. **P2 · Adoption can create a total lighter than the selected bar.** `WorkoutTracker/Domain/WorkoutSession.swift:471` checks unit equality before copying the adopted weight. I prefilled a draft with 135 lb from the previous workout, logged 65 lb on today's first set, selected a 75 lb bar for the draft, then answered Yes. The draft retained the 75 lb bar and acquired a 65 lb total. The built app's plates-per-side calculation returned nil, its loggability check returned true, and the completion operation saved the set. Preserve the chosen bar and apply the same compatibility check used when choosing it. Clear an incompatible inherited weight and its normalized value. Cover the sequence above and require a valid weight before completion.

2. **P2 · Deleting the active preset prevents an explicit switch to None.** `WorkoutTracker/Domain/WorkoutSession.swift:394` compares the target with the live relationship. Log under A, delete A from the card’s preset-management sheet, then select None. The live relationship is nil but the entry’s frozen preset ID is still A. My probe returned the same entry, still frozen under A, so subsequent sets can count toward A. If A was the last preset, the card also hides the None control at `WorkoutTracker/Features/ActiveWorkout/ExerciseEntryCard.swift:318`. Compare against the frozen selection on logged entries and keep None reachable while a deleted named selection is active. Verify that old sets stay under A and a new set lands under None, both with and without another preset available.

3. **P2 · A cable station can also have a fixed pull-up bar or Smith bar.** `WorkoutTracker/Domain/PresetSuggestions.swift:87` sets one cable flag for the whole model. In a probe using the bundled catalog and compiled matcher, the Hoist MotionCage MC-7001 correctly offered attachments for Triceps Pushdown but also put them first for its bodyweight Pull-Up. The Hoist Mi7SMITH included attachments for Smith Machine Bench Press. These are different components of the same station. Use the selected movement's explicit bodyweight or Smith context when deciding whether it uses a cable. Keep attachments first for a pushdown on the same machine and under More for its fixed-bar movements. Change the catalog sweep at `WorkoutTrackerTests/PresetSuggestionsTests.swift:224` to cover this pair. The affected catalog rows are at `WorkoutTracker/Resources/SeedCatalog.json:1569` and line 1582.

4. **P2 · Try Again can adopt more sets than the user confirmed.** `WorkoutTracker/Features/ActiveWorkout/ExerciseEntryCard.swift:134` replays the stored action with only its target preset. I confirmed adoption for one completed set, injected a persistence failure, completed a second set under None, and called the same retry action. It adopted both sets. Lock Screen Done can complete a set while the alert is up (`WorkoutTracker/Features/ActiveWorkout/WorkoutActivityCommands.swift:164`). Bind the confirmation to the completed set IDs it described. If they change before retry, show the updated question. A plain draft selection that failed should likewise pass through the normal decision path if the entry has since gained completed sets. Test both an unchanged retry and a retry after a completion.

5. **P3 · The History test still accepts extra digits in the saved rep count.** `WorkoutTrackerUITests/ExercisePresetUITests.swift:162` uses `CONTAINS '× 6'` for set 2 and the analogous check for set 1. A saved row reading “Set 2, 75 lb × 68” still matches. The field check before completion tests input replacement, while the History check should validate the persisted value. Compare the first two comma-delimited components of each row with “Set 1” / “70 lb × 8” and “Set 2” / “75 lb × 6”. The History row formats optional badges as later components at `WorkoutTracker/Features/History/WorkoutDetailPieces.swift:372`.

## Round-2 disposition

| # | Result |
|---|---|
| 1 · Changed bar | The original 135 lb draft kept its selected 35 lb bar in the rerun. The unit test also covers clearing the bar. Finding 1 is the remaining incompatible-total case. |
| 2 · Selectorized models | S2CC and Panatta 1MTH114 pushdowns now offer attachments first. The Iso-Lateral Row offers grips and arms first. Finding 3 covers mixed stations. |
| 3 · Deleted target | Resolved for a deleted pending target. The original probe kept the named card and its single entry. Finding 2 concerns deletion of the current preset followed by an explicit None choice. |
| 4 · Save failure | Insert, draft choice, split and adoption now have failure-path coverage. The card offers an error and retry, and rollback preserves unrelated changes. Finding 4 covers a retry after the workout changes. |
| 5 · History test | The test replaces each field, checks its new value and counts exactly two History rows. Exact persisted reps still need finding 5. |
| 6 · Suggestion cache | Resolved for the reported owner edits. The key includes owner name, tags and muscle group, and the regression changes owner clues while keeping identity stable. |

## Verification

| Independent check on WT-Redesign-2 | Result | Exit |
|---|---|---:|
| Prepare simulator and build for testing, Full plan | Succeeded | 0 |
| Unit plan | 1,414/1,414 passed, 0 skipped | 0 |
| Serial UI run | 4/4 ExercisePresetUITests and 1/1 DumbbellCounterpartUITests passed | 0 |
| Additional serial run | 3/3 passed. Repeated the mid-workout test and reran both My Settings tests whose runners were killed in the author’s bundle. | 0 |

Immediately after the repeated UI test, a read-only query of its throwaway store found exactly two completed Neutral grip rows in the finished workout, 70 lb × 8 and 75 lb × 6. This verifies the saved data for this revision independently of the substring check in finding 5.

The in-memory domain probes ran against the built app. The bar and deleted-target reproductions from round 2 passed. The heavier-bar, deleted-current-preset, changed-set retry and mixed-station probes produced the results in findings 1–4. A separate failed equipment split on a frozen superset member restored both entries, both sets, the superset group and unrelated notes after saving. Its retry created the intended dumbbell entry with one draft. The Try Again action was exercised through the card’s operation handler with an injected failure. The alert presentation itself was inspected in source.

**Author's evidence correction.** The actual `build/results/ps05c-ui.xcresult` summary is **21 passed of 24**, with one History assertion failure and two My Settings runner kills. The ticket and brief report 20/21. The author’s `ps05c-ui2.xcresult` passed 4/4 and `ps05c-unit.xcresult` passed 1,414/1,414. Both killed tests passed in the independent rerun.

Reviewer logs, probes, the saved-row readback and the three independent xcresults are in `/tmp/exercise-presets05-round3.qmEsLL/`. Derived data was at `/tmp/wt-presets05-codex`. Test counts were checked with `xcresulttool`.

Verdict: not clear
