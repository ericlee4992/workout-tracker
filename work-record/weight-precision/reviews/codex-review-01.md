# Weight precision 01 · Independent review, round 1

Reviewed `6b415cb7..77f9e184` on `ericlee4992/gym-02-grey-prefill`. The original three rounding regressions pass. The highest-impact remaining issue is a bar switch that silently restores an older weight.

## Findings

1. **P1 — Changing bars with the keyboard open loses the new total.** `WorkoutTracker/Features/ActiveWorkout/LiveSetRow.swift:127–143,455–461` and `WorkoutTracker/Features/ActiveWorkout/ExerciseEntryCard.swift:156–161,306,336–345`. On a 20 kg bar I committed 10 kg per side, then changed the field to 21.125. The screen showed **62.25 kg**. Without pressing Done I picked the 15 kg bar. The UI reverted to **12.5 per side, 40 kg**. With no prior total it went blank. Opening the picker need not commit focus, and the bar observer unconditionally calls `show`, discarding the pending text. Commit pending input under the original bar and unit before applying a bar change, preserving it on failure. Then reload under the new bar. Test both scenarios, clearing the bar and the D40 incompatible-unit case. The existing unit-change UI test presses Done first.

2. **P2 — History ignores an explicit correction to the rounded number.** `WorkoutTracker/Domain/HistoryEditing.swift:38–68` and `WorkoutTracker/Features/History/EditLoggedSetSheet.swift:144–147,196–199`. I loaded 61.235 kg, cleared the displayed 61.24, typed 61.24 again, applied the edit, saved and fetched from a fresh context. It still held 61.235. Comparing just the final string with `shownWeight` also leaves the badge unchanged. Track actual changes since load, as `SetBoxText` does, ignoring identical focus writes while remembering a clear and retype. Test the unchanged and intentionally retyped paths separately.

3. **P2 — Reapplying a custom bar can erase an untouched set.** `WorkoutTracker/Features/ActiveWorkout/BarPickerSheet.swift:54–58,78–84` and `WorkoutTracker/Domain/WorkoutSession.swift:936–944`. The ticket’s box audit treats Use this bar as sufficient evidence of a typed number. In a simulator test I chose 20.005, entered zero plates, reopened the picker and tapped Use this bar without editing. It had rounded to 20.01. The original total was now below the bar, so the weight disappeared. Keep the exact custom value until the field changes and use it for validation and selection. Test zero and nonzero plates, including an explicit correction to the displayed number.

4. **P2 — The live check can enable for input the store rejects.** `WorkoutTracker/Domain/WorkoutSession.swift:956–972,1017–1038` and `WorkoutTracker/Features/ActiveWorkout/LiveSetRow.swift:521–536`. A stored total of 10 under a 20 bar with reps and a bodyweight load type returned true for the row, false for the store and `.unchanged` on tap. The row converts the bad total to nil, which bodyweight accepts. Separately, pasted `1e308` per side is finite but its total overflows. The enabled check cleared the prior weight and `prefilledAt` in the database before returning unchanged. Validate the candidate **total** before the commit, applying the same finite, nonnegative and bar checks as storage. Regress both and verify a refused check changes nothing.

5. **P3 — History’s Save validation accepts invalid weights.** `WorkoutTracker/Domain/HistoryEditing.swift:60–64,98–104` and `WorkoutTracker/Features/History/EditLoggedSetSheet.swift:202–216`. With valid reps, pasted `-1`, `nan` and `inf` each enabled Save but `apply` rejected all three. The sheet silently stays open. The draft still uses raw `Double` parsing. Use the same valid-weight parser as the live row and test the enabled state against `apply`.

6. **P3 — A reps-only History edit can still change stored normalization.** `WorkoutTracker/Domain/HistoryEditing.swift:121–127`. With the same 135 lb and 61.23 kg normalization used in the history test fixtures, changing only reps rewrote `normalizedKg` to 61.23496995. Already-canonical triples round-trip correctly. For the ticket’s exact-preservation requirement, leave all three fields alone when the entered weight and unit are unchanged. Recompute together for a real value or unit edit. Include a noncanonical fixture in the reps-only regression.

7. **P3 — The planned-distance format still loses valid digits.** `WorkoutTracker/Domain/PlannedCardio.swift:11–20`, `WorkoutTracker/Features/Start/TemplateEditorSheet.swift:822` and `WorkoutTracker/Features/Templates/CardioPlanEditor.swift:19`. The new format handles the ticket examples, but 1.2345678901234567 round-tripped as 1.234567890123457 and a valid 0.0000000000000001 rendered as 0. A 15-place cap cannot guarantee exact preservation. Stage text separately, retaining the original value until edited. Test long fractions, a decimal comma and incomplete typing such as “3.” in both editors.

## Additional checks

- **Profile audit.** The training profile editor protects unchanged measurements via `MeasureDraft`. Ask AI’s own fields deserve a separate check. `AIGoalsStep.swift:249–283` writes rounded text to `AIRoutineFlowModel.swift:36–37,234–241`, whose setters mark the measurement edited. Replaying an unchanged field write against a synthetic 62.25 kg profile produced a proposed profile of 137 lb in imperial mode or 62 kg in metric. I verified the setter path only. I did not establish whether this field emits that write on focus alone. Guard unchanged setter writes as in goal setup and test the prefilled profile through focus and blur. No account or service request was made.
- **Prefill and durability.** I traced equipment clearing, split, preset adoption, carry-forward, rebuilt rows and the screenless fill. Completion and unit changes clear the inherited marker as intended. A simulated failed untouched completion restored the marker, weight and incomplete state. Typed field commits save separately before the toggle. Those persisted edits survived a failed stamp, so the rollback comment’s scope is the completion itself. Lock Screen Done checks its stored fingerprint and uses the same completion method. I did not drive it on a device.
- **History.** New drafts start without a weight, bodyweight edits keep hidden values, and the existing rules drop bar provenance on unit changes or totals below the bar. A history edit does not recapture the entry snapshot. The sheet guards pending deletion. I did not reproduce a concurrent deletion during Save.
- **Other fields.** Body weight, food, scan entries and Today use `EditableNumber`. The personal detail editors compare with the initial display and manual cardio distance uses full-precision text. Template rep targets and max heart rate are integral. The goal setup guard preserved its entered weight and unit.
- **Test strength.** The author’s red bundle confirms the three original failures. The History regression stops at in-memory `apply`, without saving and reopening the store. The typed plate and below-bar tests also describe behavior the old path already supported. The typed plate test hard-codes a decimal point, which can make an initial identical write look like an edit in comma locales. The distance test covers formatting and parsing of short values only. Add the cases above through the real bindings and save boundaries.

## Verification

WT-Redesign-2, iOS 27.3, serial runs, derived data `/tmp/wt-gym02-codex`. Artifact names below follow `/tmp/wt-wp01-<name>.xcresult`. I checked exit codes, logs and bundles. No skipped tests.

| Independent run | Result | Exit | Name |
| --- | --- | --- | --- |
| Simulator preparation and diff whitespace | Passed | 0 | — |
| Build for testing | 0 errors, 39 warnings | 0 | `codex-build` |
| Focused Unit plan | 281/281 | 0 | `codex-unit` |
| Adjacent units, including 12 repeated SetLogging cases | 74/74 | 0 | `codex-adjacent` |
| LivePrefill, HistoryEditing and Barbell UI | 6/6 | 0 | `codex-ui` |
| Supplemental keyboard UI | 2/3, bar change failed | 65 | `codex-keyboard` |
| Supplemental custom bar and unit UI | 1/2, custom bar failed | 65 | `codex-extra` |
| Supplemental prior-total and equipment UI | 1/2, old total restored | 65 | `codex-confirm` |

The 343 distinct unit cases include all seven requested suites. The supplemental XCUITests used copies of the test runner outside the checkout against the same built app. Folding, minimizing, switching the keyboard unit and selecting Barbell from an untagged entry while typing passed. Three standalone simulator probes against the built module exited 0 and printed the discrepancies above. They used synthetic data and a silent notification scheduler. The six project UI tests logged invalid-frame warnings and the main unit run logged three AVAudioSession main-thread warnings. I did not isolate their causes.

**Author’s evidence.** `red` failed 3/3 as expected. `unit-A` passed 825/825 and `unit-B` passed 776/776, with 1,601 distinct suite/test pairs and no overlap. `ui-1` passed 4/4 and `ui-2` passed 2/2. The ticket reports exit 65 for red and 0 for each green run. The logs and xcresults agree on success or failure. I found no separate numeric status files for those runs.

- **Verified** — Build, focused and adjacent unit suites, requested UI classes, supplemental probes and author’s bundles above.
- **Not verified** — Physical phone, Lock Screen interaction, every keyboard and locale, or the full Workout plan. Grey suggestions are outside this diff.
- **Known flaky** — None observed in the requested suites. The supplemental bar failures are reproducible defects.

Verdict: not clear
