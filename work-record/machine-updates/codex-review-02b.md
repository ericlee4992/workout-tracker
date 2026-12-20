# Machine updates 02 · Independent review, round 2

Reviewed `c0f6e6e3..3a2ee3c8` on `ericlee4992/machine-02-fold-at-start` against [round 1](codex-review-02.md). App paths are relative to `WorkoutTracker/`.

## Findings

1. **P1 — The prefill still confuses an inherited bar with a user choice.** `Domain/PreviousPerformance.swift:147–172,181–196`, `Features/ActiveWorkout/LiveSetRow.swift:525–556`. Change an untouched working set to a warmup with the same 50 kg × 10 but a different historical bar. The equality check keeps the working set’s 20 kg bar even though the warmup used 15 kg. In the other direction, explicitly choose a bar, then switch to a grip with different historical reps. The preset change clears the numbers and preserves the bar. The screenless fill skips the row because it has a bar, but the row’s task writes the historical bar over the user’s choice. This changes the displayed plates per side. Track explicit bar choices including None separately from inherited values. Use the same rule in both fills, retaining a chosen bar with compatible totals and refusing incompatible values. Test equal numbers with different source bars, a changed preset after choosing or clearing a bar, and the resulting Done fingerprint.

2. **P1 — Focusing a field without editing still carries the old machine’s numbers across.** `Features/ActiveWorkout/LiveSetRow.swift:109–115,146–148`, `Domain/WorkoutSession.swift:369–376,810–813`. Prefill 50 kg × 10 on A, tap reps, tap keyboard Done without typing, then switch to B with no history. Losing focus calls `commitReps`, which clears `prefilledAt` even though nothing changed. The new cleanup skips the row. B can offer Done for A’s unchanged 50 × 10. Skip unchanged focus commits and test this interaction for both fields, including B with shorter history. Preserve actual edits. The current contract protects an entire edited row, so editing just reps also keeps the old weight (`WorkoutTrackerTests/PreviousPerformanceTests.swift:243–249`). Qualify D100 and SPEC’s claim about clearing inherited values if that row-level rule is intended.

3. **P2 — Splitting assumes completed sets form a prefix and gives bonus sets plan slots.** `Domain/WorkoutSession.swift:661–670`, `Domain/CardFolds.swift:180–192`. With targets [10, 8, 6], log only set 2 and change machines. The drafts from slots 1 and 3 inherit [8, 6] instead of [10, 6]. Those incorrect targets persist into JSON export and can propagate through another split. Separately, finish a one-set plan, let the next card open, add a bonus set on the first card, then change grip before logging it. The moved bonus gets `[nil]`, so its count is one and logging it scrolls away despite D100. The existing bonus regression switches with **no** draft to move. Select targets using each draft’s position before renumbering, excluding positions beyond the plan while preserving nil targets inside it. Test both sequences, deletion and a second split.

4. **P2 — A failed equipment save leaves the new selection and cleared drafts in memory.** `Domain/WorkoutSession.swift:369–377`, `Features/ActiveWorkout/MachinePickerSheet.swift:179–186`. On an unfrozen entry, a throwing save leaves the machine, tag, bar and newly cleared numbers mutated. The picker dismisses in release and a later save can persist the failed change. Follow the neighboring preset path. Snapshot the old selection and `DraftValues`, save through the injectable persistence closure, restore only those fields on failure and keep the picker available for retry. Inject a failure with unrelated pending edits and check both the model and the displayed draft.

5. **P3 — The ticket attributes MachineDeletion to the wrong run.** `work-record/machine-updates/issues/02-fold-at-start.md:133–138`. Neither the command in `t02-ui2.log` nor the test tree in `t02-ui2.xcresult` includes MachineDeletionUITests. Keep 146/147 for the actual selection and cite the separate deletion run below.

## Round 1 follow-up

- The original duplicate and reordered-continuation cases now work. A failed split discards the new entry and leaves the original plan untouched. The card’s Target line requires planned rest too, which the split does not copy. Drift, Repeat and Save as Template derive reps from completed sets. Export reads the plan directly.
- Findings 4–8 from round 1 are resolved. The batch fill saves once, and the failure test checks a second context and Done eligibility. Runtime teardown retains only workout-scoped folding state and edited IDs, which a new workout replaces. The cold path queues the reveal, refolding cancels it, and the list rechecks the requested ID and fold state. The UI test restores the positive title assertion.
- I ran three Swift checks from stdin using the checkout’s relevant function bodies with stand-in models and history, including a throwing save. All exited 0 and reproduced findings 1–4. They also confirmed the original duplicate, reorder, cold and refold fixes. These checks isolate the logic. They do not exercise UIKit focus transitions or an actual store failure.

## Evidence

WT-Redesign-2, iOS 27.3. Simulator preparation and `git diff --check c0f6e6e3..HEAD` exited 0. I used the Full plan with focused selections, `/tmp/wt-machine-codex` and `-collect-test-diagnostics never`. Independent bundles are under `/tmp/` with prefix `wt-machine-02b-codex-`.

| Independent run | Result | Exit | Bundle suffix |
| --- | --- | --- | --- |
| build-for-testing | Succeeded | 0 | `build.xcresult` |
| CardFolds, WorkoutActivityContent, PreviousPerformance, BarbellLogging, BarbellMath, ExercisePreset, PresetSuggestions, DumbbellExercises, WorkoutSession, NextSet, Superset, SupersetReviewRegression, TemplateDrift | 233/233 | 0 | `unit.xcresult` |
| FoldCard, LivePrefill, Barbell UI | 18/18 | 0 | `ui.xcresult` |
| HeartRateOwnership, HeartRateMonitor, SetLogging, WorkoutTemplate, ExportFidelity, SupersetTemplate, TemplateGroupingSurvival | 58/58 | 0 | `more.xcresult` |
| MachineDeletion UI | 2/2 | 0 | `deletion.xcresult` |

I inspected the author’s logs and bundles in `/tmp/machine-updates/runs/`. `t02-unit2` passed 1482/1482 (exit 0). `t02-ui2` passed 146/147 (exit 65). Its single failure was the receipt accessibility capture, which passed with its class in `t02-finish` (8/8, exit 0). Both `t02-r2done1` and `t02-r2cancel1` passed 1/1 with successful execution logs and reported exit 0. The deliberate mutation `t02-mut` (58/92 passed, exit 65) shows the three expected assertion failures and a SwiftData reset crash. The latter also appeared in an intermediate run, `t02-r2-b`. The next three CardFolds runs passed 43/43 each, as did the final suite.

- **Verified** — Independent build, 291 unit tests and 20 UI tests passed with no skips.
- **Not verified** — Real phone, VoiceOver by ear, physical storage failure or end-to-end UI reproduction of the new edge cases.
- **Known flaky** — Lock Screen and receipt capture as noted by the author. Neither was part of my round 2 UI selection.

Verdict: not clear
