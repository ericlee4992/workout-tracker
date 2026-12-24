# Gym logging 02 · Independent review, round 4

Reviewed `10a06896..567908d9` on `ericlee4992/gym-02-grey-prefill`. The five round 3 reproductions are fixed for drafts written by the new build. I found one remaining path where a draft created by build 24 can still be logged between the card edit and a later row refresh.

## Findings

1. **P1 — A migrated draft can still expose stale reps to Lock Screen Done after deletion.** `WorkoutTracker/Domain/PreviousPerformance.swift:164–176,194–205,213–217`, `WorkoutTracker/Features/ActiveWorkout/LiveSetRow.swift:589–611`, `WorkoutTracker/Domain/WorkoutSession.swift:791–801`. A draft with `prefilledAt` and nil sources is eligible for replacement once the last completed sibling is deleted. When the new history is too light for a picked bar, `updatingDrafts` empties only a recognized `.lastTime` draft. The row's later `applyPrefill` empties **any** draft with `prefilledAt`. The two saves disagree.

   I migrated a temporary copy of `Build24.store`. To exercise an incompatible bar, I set the Incline machine's category to rack/Smith and used the history editor to change the first previous total to 40 lb. I logged the preceding rows, left the migrated second Incline row at 60 lb × 8 with nil sources, chose a 45 lb bar and retained its Done command. After deleting the first Incline row, its successor's new reference was 40 × 10. I reopened the store without drawing the row. **The old Done succeeded and persisted 60 × 8.** Running the visible row's refresh before reopening emptied both fields and rejected the same command. With the fixture's original history and no bar, deletion saved 60 × 10 and rejected the old command. A separate synthetic control with explicit `.lastTime` sources and an incompatible bar also rejected it.

   I also observed the real card on synthetic data with the old nil-source shape. After a swipe delete, `ModelContext.didSave` reported the remaining row with 8 reps, then a second save with no reps and a disabled check. Use a single rule for source-less drafts in the staged edit and the row. If retaining unknown suggestions as D107 specifies, keep them through the refresh as well. If incompatible history should empty them, do it in the deletion save and document the exception. Test the persisted state and the old command before and after the visible refresh, with and without a picked bar. `SetNumberSourceMigrationTests.swift:66–81` covers only the absence of matching history.

2. **P3 — D107 overstates which old numbers survive a type change.** `docs/DECISIONS.md:351`, `WorkoutTracker/Domain/PreviousPerformance.swift:198–204,213–217`. On a separate migrated copy with the original history and equipment, I unchecked the completed Seated Chest Press sets and made the last grey 110 × 8 row a warmup. It became **22.5 × 12** from the existing warmup history, marked `.lastTime`. The decision says a migrated row made a warmup keeps its old numbers. Specify the matching-history behavior alongside the no-history example, or preserve the unknown carry if the current wording is intended. Cover both cases with the fixture.

3. **P3 — Visible rows repeat the fill after the atomic save.** `WorkoutTracker/Domain/PreviousPerformance.swift:165–177,194–207,226–240`, `WorkoutTracker/Features/ActiveWorkout/LiveSetRow.swift:156–157,589–606`. In a four-row card, changing the first row to Warmup produced four save notifications, all with the same correct reps (empty, 10, 8, 6). Switching back produced five more, all 10, 8, 6, 4. The session saves the correct rows first. Each visible row whose history changed then refills and stamps a new `prefilledAt` because the equality shortcut only covers a rebuild. This adds a write per affected filled row and a chance to report a failed save for a change already committed. Refresh Previous and the displayed boxes without reapplying an already staged fill. Preserve the case of equal totals with different bars, units or sources. Count actual saves on a rendered card as well as calls through the session's injected closure.

## Round 3 follow-up

- **1.** With a logged sibling and a current draft, both retag and deletion saved the correct 10 reps before reopening. The old 8-rep command was refused in each case. Pending deletes no longer count toward the ordinal or B1. A typed 75 with suggested 8 retained both values after moving up, with neutral attribution for the reps. Deleting the sole logged row let a genuinely untouched empty draft take the first working reference.
- **2.** Both clear/undo orders and reps-only drafts stayed empty and ineligible for fill. A completed set returned to draft now owns both boxes. Retagging and adopting a preset kept those values. An incompatible bar dropped the total as required, keeping the reps. `leaveContext` preserves these drafts because they have no `prefilledAt`.
- **3.** I checked equal-value duplicate UUIDs within a card and across cards. Done was withheld for ambiguous rows, an old command was rejected, and the second working row was numbered 2. A stale preset answer was refused when the completed row count changed from one to two despite a shared UUID. The persisted rest ID and the badge maps can still conflate display or rest information. I found no path from them into another draft's saved numbers.
- **4.** A real read-only store rejected Add Set, bar, fill, clear, type and delete. Each retained the original pair and sources, two live rows and no pending changes. With injected failures I checked both failure of the initial pending save and failure of the following operation. The unrelated edit remained pending in the first case and persisted in the second. Rollback preserved the original row and identifier. The template and repeat loops call a throwing Add Set synchronously and stop on failure. They still save incrementally, so earlier successful rows can persist if a later addition fails. I verified multiple entries and targets on start and repeat. The production card showed “Couldn't Save” for Add Set, type, delete and bar on the read-only store, preserving the original weight and suggested reps. The bar alert appeared after the picker closed. The dumbbell counterpart failure left the Equipment sheet open with its own alert. A failed fill leaves the row eligible for another attempt on reappearance.
- **5.** SPEC's export section and D107 now explicitly describe the D30 exception and the lost distinction between grey, typed and cleared fields. The planned-versus-carried comment above `applyPrefill` matches B1. No further schema change in this round.

## Verification

WT-Redesign-2, iOS 27.3, derived data `/tmp/wt-gym02-codex`. I inspected exit codes, logs and xcresult summaries. No tests skipped. Bundle names below expand to `/tmp/wt-g02d-codex-<name>.xcresult`.

| Independent run | Result | Exit | Bundle |
| --- | --- | --- | --- |
| Simulator preparation, both diff whitespace checks, test-plan consistency | Passed | 0 each | — |
| Build for testing | 0 errors, 34 warnings | 0 | `build` |
| Unit plan, 32 selected suites including all requested classes | 450/450 | 0 | `unit` |
| GreyPrefill 18, FoldCard 15, LivePrefill 2, Barbell 3, two workers | 38/38 | 0 | `ui` |
| Read-only card and equipment alerts | 5/5 | 0 | `alerts` |
| Visible retag values and save observation | 1/1 for values, counts in finding 3 | 0 | `writes` |
| Visible legacy row after swipe delete | 0/1, finding 1 | 65 | `legacyui` |

The supplemental UI tests ran serially outside the checkout. The four simulator probes against the built module exited 0 and printed observations in `/tmp/wt-g02d-codex-stage-{extra,bounds,legacy,migration}.log`. I used an isolated store, the real command handler and a silent presenter. The fixture runs used temporary copies. The first uncheck/bar setup tried to log a sibling after an incompatible bar had emptied it. I corrected the setup to log that sibling first and reran the probe. I removed the temporary hosts.

**Author evidence inspected.** `/tmp/wt-g02k-unit-{A,B}.xcresult` passed 825/825 and 834/834 with 1,659 distinct tests. `/tmp/wt-g02j-ui-{1,2}.xcresult` passed 72/72 and 78/78 across 21 classes including FloodlightSystem. The logs show success and the ticket records exit 0 for each. `/tmp/wt-g02j-unit-B.xcresult` passed 833/834, failing the picked-bar test. The corrected test supplies the same bar choice as the row and checks the value immediately after retagging. `/tmp/wt-g02dred-unit-{1,2}.xcresult` passed 1/3 and 0/3. `/tmp/wt-g02dred-ui.xcresult` passed 0/1. The failures correspond to the earlier stale command, erased values returning, shared IDs and pending changes. These earlier logs show failure. I found no separate numeric author status files.

**Not verified** on the phone, with VoiceOver audio or under Increase Contrast on screen. No flaky project test observed in my runs.

Verdict: not clear
