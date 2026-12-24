# Gym logging 02 · Independent review, round 1

Reviewed `f7887b84..5cb46d15` on `ericlee4992/gym-02-grey-prefill`. The ordinary one-tap and replacement flows pass. I reproduced cases where an inherited number became editable text, survived a change of context or returned after the user had cleared it.

## Findings

1. **P1 — Typing 7 can produce 87 after correcting the preceding set.** `WorkoutTracker/Domain/SetSuggestion.swift:38–41,50–59`, `WorkoutTracker/Features/ActiveWorkout/LiveSetRow.swift:113–132`. In the live sample I changed the carried third set’s weight to 115, leaving its suggested 8 reps alone. I corrected the second set from 8 to 12 reps, minimized and resumed. The third set’s 8 became real text because the current candidates no longer matched it. Typing 7 at the end produced **87**. This happens in the same app session, outside D107’s relaunch limitation. Remember which fields were actually filled and their source while the workout runs, independently of the source set’s current numbers. Invalidate that information on deliberate context changes. Test source correction, deletion and a new last completed set, including the final logged value.

2. **P1 — An incompatible bar can make inherited reps survive a preset change.** `WorkoutTracker/Domain/WorkoutSession.swift:252–259,953–957`, `WorkoutTracker/Domain/PreviousPerformance.swift:177–179,229–235`. In a temporary store I prefilled 62.25 kg × 8 and chose a 45 lb bar without typing. The total and `prefilledAt` disappeared but the 8 stayed. The runtime reported no edits while `holdsTypedValues` returned true. I switched to Narrow, whose actual history was 135 lb × 6. Its fill was refused. Entering 20 per side logged **85 lb × 8** under Narrow. This existing storage path also turns the leftover suggestion into ordinary text on refresh. Preserve the inherited status of untouched reps, or clear inherited values together when they cannot be carried. Preserve genuinely edited rows under D100. Cover both a different unit and a heavier bar followed by a preset or machine switch.

3. **P2 — Clearing both boxes is undone at relaunch.** `WorkoutTracker/Domain/CardFolds.swift:24–29,124–127`, `WorkoutTracker/Domain/PreviousPerformance.swift:177–179,207–211,233–235`, `WorkoutTracker/Features/ActiveWorkout/LiveSetRow.swift:593–615`. I replaced and erased both suggested fields on the first Incline Chest Press row. Both boxes were empty and the check was disabled. After terminating and reopening the same test store, 55 × 10 returned and the check was enabled. A separate probe confirmed that screenless prefill also considers the cleared draft eligible. With both values nil there is no durable distinction from a fresh draft. This changes what one tap can log, beyond the documented ambiguity about colour. Retain an explicit cleared state for the active workout across launch and consult it in both fills. Test both empty fields and the single reps field of a bodyweight set. If that requires a storage decision, reopen the constraint explicitly.

4. **P2 — Changing type can leave the old working set ready to log with no matching history.** `WorkoutTracker/Features/ActiveWorkout/LiveSetRow.swift:120–126,599–615,626–636`, `WorkoutTracker/Domain/WorkoutSession.swift:813–816`. I changed an untouched 55 × 10 working draft to Warmup. Previous read “No previous set”, yet both grey numbers remained, the check was live and the labels said “from the set before” even though no set on the card had been logged. The no-candidate branch clears only the reference, then redraws the still-marked draft. Clear obsolete history-derived values when a type or ordinal change leaves no matching source. Preserve typed values, explicit bars and actual within-session carry-forward. Cover the same change with and without matching history.

5. **P2 — One matching field can mislabel the other for VoiceOver.** `WorkoutTracker/Features/ActiveWorkout/LiveSetRow.swift:122–126,323–330`, `WorkoutTracker/Domain/SetSuggestion.swift:36–41`. I logged 60 × 8 on the first incline row. The next row already held 55 × 8 from last time. After minimizing and resuming, its weight was announced as “Weight, from the set before”. With 60 × 10 on the first row the label was correct. A single source flag is selected by any matching field, and no match also defaults to “set before”. Bind source to each suggestion. Prefer the source that supplied the row and use a neutral suggestion label when provenance is unknown. Test equal reps with different weights and the reverse.

6. **P2 — A shared set UUID can select the wrong previous set and mix up typed fields.** `WorkoutTracker/Domain/CardFolds.swift:28,46–55,205–207`, `WorkoutTracker/Domain/SetSuggestion.swift:40`, `WorkoutTracker/Domain/PreviousPerformance.swift:121–129`. With two distinct same-ID draft rows and prior sets of 40 × 8 and 55 × 10, the second row resolved the first ordinal, 40 × 8. After typing reps in the second row, marking the first row’s weight as edited also removed the second row’s grey weight. This is a synthetic duplicate-record case. Use exact saved row identity for runtime ownership, ordinal lookup and self-exclusion. Test two same-ID rows with different histories and edits in opposite boxes.

7. **P3 — Some typed-value checks still pass on a suggestion.** `WorkoutTrackerUITests/LivePrefillUITests.swift:33,45,79` and `WorkoutTrackerUITests/FoldCardUITests.swift:153–167`. The tests still check only the accessible number for 77 and 125. A regression that renders the right digits as a prompt passes those assertions. Assert the plain field label as well, including after a fold or machine change. Include a value typed identically to its suggestion. The new grey tests demonstrate how to assert both label and value.

## Other checks

- **Logging and failures.** Grey prompts have empty text and nil `typed`. I saw no prompt parsed back into storage. A displayed 61.24 paired with typed reps logged exactly 61.235 kg × 12. Bar captions use the stored total’s plates. Both the live check and Lock Screen Done reach the stored completion path. The command tests cover fully grey and partly typed sets. The author’s system suite passed. In an isolated read-only host, seven failed actions retained typed 89.505, left 61.235 kg stored and incomplete, and showed the save alert.
- **Screens.** I inspected all five final captures and the README image. Light, dark, default and AccessibilityL distinguish grey suggestions, typed input and completed values. The bar image shows 28.75 per side and 102.5 lb total. The low contrast is the user’s explicit choice. The Increase Contrast branch uses `textTertiary`. I checked accessibility labels and values through XCTest, without listening to VoiceOver.
- **Fixture and tests.** `StoreGate.swift:91–101` only reaches the test-store factory with `-uiTestReset`, so `-uiTestKeepStore` alone leaves the real store path unchanged. The label assertions and direct typing distinguish the new UI. The exact-weight check also protects the already-cleared precision work. The helper tests for a single cleared field leave the other value present, and the fold test keeps the runtime alive. Neither covers finding 3. With two candidates, separate partial matches can also classify both boxes as grey after relaunch. The ticket’s single-candidate description is too narrow.
- **Records.** README’s new picture and feature line reflect the ordinary flow. Its screenshot comment at `README.md:23` still dates the live image to December 20. `work-record/weight-precision/issues/01-keep-unedited-weights.md:3` says merged, but `f7887b84` was not an ancestor of local main `6b415cb7` at review time. Record the merge when it happens. The deferred precision row was removed. D107 and SPEC’s unconditional empty-field claim needs the fix in finding 3.

## Verification

WT-Redesign-2, iOS 27.3, derived data `/tmp/wt-gym02-codex`. I checked the exit codes, logs and result summaries. The four project UI classes ran with two workers. Supplemental tests ran serially outside the checkout. No skipped tests.

| Independent run | Result | Exit | Bundle |
| --- | --- | --- | --- |
| Simulator preparation, whitespace, test-plan consistency | Passed | 0 | `scripts/test-plans.py --check` |
| Build for testing | 0 errors, 39 warnings | 0 | `/tmp/wt-g02-codex-build.xcresult` |
| Focused Unit plan, 18 suites | 297/297 | 0 | `/tmp/wt-g02-codex-unit.xcresult` |
| GreyPrefill 8, FoldCard 15, LivePrefill 2, Barbell 3 | 28/28 | 0 | `/tmp/wt-g02-codex-ui.xcresult` |
| Supplemental relaunch, correction, source control and warmup | 1/4, findings 1, 3 and 4 | 65 | `/tmp/wt-g02-codex-extras.xcresult` |
| Supplemental equal-reps source check | 0/1, finding 5 | 65 | `/tmp/wt-g02-codex-match.xcresult` |
| Supplemental failed-save UI | 3/3 | 0 | `/tmp/wt-g02-codex-g2errors.xcresult` |

The extra behavior tests used the built app and a separate test runner. The failure checks hosted the built exercise card against synthetic read-only data. I removed that temporary app. Three standalone simulator probes against the built module used temporary SwiftData stores and exited 0, printing the observed values above.

**Author’s evidence.** Under `/tmp/wt-g02b-`, `unit-A.xcresult` and `unit-B.xcresult` passed 826/826 and 804/804 with 1,630 distinct tests and no overlap. `ui-1.xcresult` and `ui-2.xcresult` passed 8/8 and 20/20. Under `/tmp/wt-g02c-`, the additional UI bundles passed 66/66 and 46/46. All six logs show success. The ticket records exit 0 for each. No separate numeric status files accompanied these bundles.

- **Verified** — Independent build and tests, author’s bundles, final captures, routing and supplemental cases above.
- **Not verified** — Phone, spoken VoiceOver, Increase Contrast on screen or frequency of duplicate records in real data.
- **Known flaky** — None observed in the requested suites. The supplemental failures above had concrete value or label mismatches.

Verdict: not clear
