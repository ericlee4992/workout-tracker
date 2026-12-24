# Weight precision 01 · Independent review, round 2

Reviewed `77f9e184..592bde44` on `ericlee4992/gym-02-grey-prefill`. Both original bar failures now pass on the simulator. Two issues remain.

## Findings

1. **P2 — Saving a template with the keyboard open can keep a distance the user cleared or rejected.** `WorkoutTracker/Features/Templates/PlannedDistanceField.swift:18–32` and `WorkoutTracker/Features/Start/TemplateEditorSheet.swift:84–86,153–154,185–190,775–777,818–823`. Create a template, add a cardio target, switch on distance, clear the initial 1 and tap Save while still editing. Reopening the template showed 1. The field only clears the binding on blur, and the toolbar saves the previous valid number. With `3,5,` visible, Save also stayed enabled. In a separate save/reopen probe, `3,5,` silently became 3.5. The field ignores external changes while focused and does not reconcile a valid but stale box on blur.

   Keep the text and whether the target is enabled in the template draft, keyed by plan ID. Derive validation and the saved distance from the same current text. An empty field should remove the target distance, malformed input should prevent saving, and editing should remain possible through intermediate strings. Reconcile external updates explicitly. Add the keyboard-open save/reopen tests for empty, malformed and long valid input. The helper-only tests cannot catch this binding issue.

2. **P2 — A failed field save can be forgotten when focus moves.** `WorkoutTracker/Features/ActiveWorkout/LiveSetRow.swift:128–139,461–482`, `WorkoutTracker/Features/ActiveWorkout/SetTyping.swift:12–25` and `WorkoutTracker/Domain/WorkoutSession.swift:822–840,956–972`. The direct bar-button flush correctly returns false on failure. On focus loss the row discards the commit result and unregisters anyway. The commit has already mutated the context. In a temporary read-only SwiftData store, a failed write changed the in-memory weight from 61.235 to 77.505 and cleared `prefilledAt`. A fresh context retained the original values. After the failed blur and `end`, the next `flush()` returned true without retrying. A context change can now proceed with unsaved state, and a later unrelated save can persist it. In Debug, the assertion also traps before the caller can handle the failure.

   Restore the affected set fields on failure without rolling back unrelated edits. Keep the typed draft available for retry and block context-changing actions until the failed edit is resolved. Report the error visibly. Test a failed save followed by blur, a second row taking focus, a context change and a successful retry. The current test covers a failing closure but explicitly ends it without checking for a pending failed edit.

## Round 1 follow-up

- **1 and 3.** Both empty and previously populated weight fields retained the total when changing bars mid-edit. The prior 40 kg case now showed 23.63 per side and 62.25 kg total on the 15 kg bar. Reapplying the untouched custom bar displayed as 20.01 kept the zero-plate set. Folding, minimizing, changing units, selecting equipment, switching rows, deleting the active row and changing set type and preset passed. The cross-card test initially tried to type into a field below the keyboard without focus. Reversing the order kept both fields reachable and both edits survived.
- **2, 5 and 6.** History now distinguishes identical field write-back from clearing and retyping the rounded value. The latter returned 61.24 for 61.235. The shared parser rejected invalid weights, and the Save validation tests passed. A reps-only edit retained the original 61.23 normalization of a 135 lb record.
- **4.** A simulator comparison of 720 combinations of load type, bar, prior total and typed value found no mismatch between the live predicate and committing the input then checking the stored set. The overflow case returned unchanged and retained its original weight and inherited marker. A failed final stamp still leaves independently saved field edits intact.
- **7 and Ask AI.** Long fractions and small values round-tripped in English and German. The template editor saved and reopened 1.2345678901234567 exactly. Finding 1 concerns the field’s integration. I found no caller of `CardioPlanEditor`. The shared Ask AI measurement field now uses `changesOnly` for both height and weight, and the unchanged-binding regression passed.

## Verification

WT-Redesign-2, iOS 27.3, serial runs, derived data `/tmp/wt-gym02-codex`. All independent bundles below are `/tmp/wt-wp01b-codex-<name>.xcresult`. I checked the exit codes, logs and summaries. No skipped tests.

| Independent run | Result | Exit | Name |
| --- | --- | --- | --- |
| Simulator preparation and whitespace checks | Passed | 0 | Fix and full ticket ranges |
| Build for testing | 0 errors, 36 warnings | 0 | `build` |
| Focused Unit plan, 22 suites | 351/351 | 0 | `unit` |
| Barbell, LivePrefill, HistoryEditing UI | 7/7 | 0 | `ui` |
| Supplemental bar, keyboard and distance UI | 9/11, empty and malformed distances failed | 65 | `probes` |
| Supplemental deletion, set type and preset UI | 2/2 | 0 | `focus` |
| Supplemental cross-card and distance UI | 1/3, focus setup and malformed save failed | 65 | `more` |
| Cross-card focus rerun in reverse order | 1/1 | 0 | `cards` |

The supplemental XCUITests ran in separate test-runner copies outside the checkout against the same built app. The two standalone simulator checks exited 0. The failed-save check used a real read-only-store failure (Cocoa 513) and replayed the focus-handler sequence through the app’s session and `SetTyping` helpers, without triggering the view’s debug assertion. The requested UI run logged seven invalid-frame warnings and the unit run logged three AVAudioSession main-thread warnings. I did not isolate their causes.

**Author’s evidence.** Under `/tmp/wt-wp01c-`, `unit-A.xcresult` and `unit-B.xcresult` passed 825/825 and 784/784 with no overlap (1,609 distinct tests). `ui-1.xcresult` passed 3/3 and `ui-2.xcresult` passed 4/4. All four logs show success. The ticket records exit 0 for each, with no separate numeric status files alongside the bundles.

- **Verified** — Independent build, units, project and supplemental UI runs, author’s evidence and diagnostic checks above.
- **Not verified** — Physical device, live account saves, the full Workout plan or recovery from a real device storage failure.
- **Known flaky** — None observed in the requested suites.

Verdict: not clear
