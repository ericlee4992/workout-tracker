# Gym logging 02 · Independent review, round 5

Reviewed `567908d9..b9b7e86d` on `ericlee4992/gym-02-grey-prefill`. The code and tests are at `4fd27a5b`. The remaining commit updates the records and review brief.

## Findings

No open P0–P3 findings in this round. All three round 4 findings are closed.

1. **Migrated drafts and stale Done.** `WorkoutTracker/Domain/PreviousPerformance.swift:164–188,204–225`. I repeated the deletion on temporary migrated copies of `Build24.store`. For the incompatible-bar case, I set the test machine to rack/Smith and the first historical total to 40 lb. A 45 lb bar remained on the migrated second row, originally 60 lb × 8. Deleting the logged first row emptied the pair in the deletion save. The actual command handler rejected the old Done on a fresh container both before and after the row's refresh. With the fixture's original history and no picked bar, deletion stored 60 × 10 and refused the old 8-rep command. In a separate rendered card I swiped to delete. The only post-delete save had empty reps and the check was disabled. I saw no intermediate 8-rep save.

2. **Old drafts and D107.** `docs/DECISIONS.md:351`, `WorkoutTrackerTests/SetNumberSourceMigrationTests.swift:66–84`. On the original fixture, undoing the Seated Chest Press completions and making the old 110 × 8 draft a warmup selected 22.5 × 12. The Incline case with no historical warmup retained the unnamed suggestion. D107 now covers matching history, missing history, incompatible bars and the logged-sibling condition. A known carry still keeps its numbers when its source is undone. The ticket and comments describe the distinction correctly.

3. **Repeated saves.** `WorkoutTracker/Domain/PreviousPerformance.swift:149–171,191–199,241–260`. On the production four-row card I counted `ModelContext.didSave` notifications while using the set-type menu. Switching the first row to Warmup saved once with reps empty/10/8/6. Switching back saved once with 10/8/6/4. The corresponding round 4 counts were four and five. The shortcut compares exact stored values, normalized weight, sources and the inherited bar. A picked bar or explicit no-bar choice stays under the user's control. The separate equal-value rebuild rule preserves a previous bar and leaves an unnamed legacy suggestion unnamed on a simple redraw.

## Independent checks

I exercised 1,120 synthetic combinations of retagging or deleting, weighted or reps-only sets, current and older sources, typed and emptied fields, actual carries, logged siblings, picked/inherited/cleared bars, different units, and changed or absent history. I compared the staged values, units, normalization, bar, sources and prefill timestamp with the result after ordinary and rebuilt row refreshes. **Zero differences and zero repeat saves.** Twenty focused checks also verified when a write was required, including equal displayed totals with different stored precision, another bar, another unit, missing normalization and different sources. Changing the type or place now triggers the history check even when both history lookups would have returned nil.

WT-Redesign-2, iOS 27.3, derived data `/tmp/wt-gym02-codex`. I checked status files, logs and result bundles. No skips. Bundle names below expand to `/tmp/wt-g02e-codex-<name>.xcresult`.

| Run | Result | Exit | Bundle |
| --- | --- | --- | --- |
| Simulator preparation, both diff whitespace checks, test-plan consistency | Passed | 0 each | — |
| Build for testing | 0 errors, 16 warnings | 0 | `build` |
| Unit plan, 32 selected suites including all requested classes | 454/454 | 0 | `unit` |
| GreyPrefillUITests, one run | 18/18 | 0 | `ui` |
| Supplemental legacy swipe delete and save count | 1/1 | 0 | `r5legacyui` |
| Supplemental visible retag and reverse, counts and values | 1/1 | 0 | `r5writes` |

The four simulator probes against the built module exited 0. Logs are in `/tmp/wt-g02e-codex-stage-{migration,legacy,matrix,holds}.log`. The supplemental UI runners ran serially outside the checkout. I removed the temporary simulator hosts.

## Author evidence inspected

- `/tmp/wt-g02ered-unit-1.xcresult` was 8/11 on the old code. The failing tests cover the stale migrated draft, deleted history and repeated visible saves. The picked-bar case specifically failed the refusal of the old Done.
- `/tmp/wt-g02e-unit-{A,B}.xcresult` passed 825/825 and 838/838 with 1,663 distinct tests. `/tmp/wt-g02e-ui-2.xcresult` passed 29/29. `/tmp/wt-g02e-ui-1.xcresult` passed 23/25, comprising GreyPrefill 18/18 and FloodlightSystem 5/7. The ticket reports exits 0, 0, 0 and 65 respectively. The logs and results agree. Separate numeric author status files were unavailable. The older `/tmp/wt-g02j-ui-{1,2}.xcresult` passed 72/72 and 78/78 on the round 4 code.
- **Known flaky.** The real Live Activity Done and cancellation tests passed in `/tmp/wt-g02e-lock-1.xcresult` (2/2) and failed in `-lock-2` (5/7). The latter app log records Done applied at 04:57:33 PST with rest ending at 04:59:33. The test waited through repeated minute-long animation timeouts. In `/tmp/wt-ab1-{old,new}.xcresult` the counts were 3/3 and 1/3. After swapping simulators, `/tmp/wt-ab2-{old,new}.xcresult` gave 1/3 and 3/3. Both failed runs had seven animation timeouts on WT-Floodlight, both passing runs had none on WT-iPhone27. The failed assertions in the swaps occurred while looking for Skip or the existing card. I found no evidence tying these failures to the prefill change.

**Not verified** on a phone, with VoiceOver audio or under Increase Contrast on screen. I inspected the author's real Live Activity UI runs and independently tested the command handler. Gate S remains due before the phone update.

Verdict: clear
