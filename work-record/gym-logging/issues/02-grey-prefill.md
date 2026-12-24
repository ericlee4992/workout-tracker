# 02 — Last time's numbers in grey: type over them, or just log

Status: in review
Type: feature
Driver: Orca
Implementer: Claude; Reviewer: Codex.
Spec: [gym logging](../spec.md) (request 1). Decisions: D1, D11, D36, D39, D40, D100.
First, in the same session: [weights saved unchanged](../../weight-precision/issues/01-keep-unedited-weights.md) — "an untouched value is
never re-read from its text" is what this ticket needs too.

## The problem

Last time's weight and reps are put in the boxes as real text. To log anything else the user must delete it first.

## What changes

- A value the user did not type (last time's, or the one Add Set carries from the set just logged) shows **in grey**, as a suggestion.
- Tapping the box and typing **replaces** it; nothing to delete. The other box keeps its grey value.
- The check is live while the boxes are grey, and logs exactly the suggested values. Changing only the weight logs the typed weight
  with the grey reps. Once logged, the numbers look like any logged set.
- Tapping a box and leaving it without typing changes nothing: still grey, still a suggestion.

## Care

- **Keep the suggestion in the model** (`prefilledAt`); this is a change to the row, not to prefill. The Lock Screen's Done and D100's
  fill of folded cards log from the stored draft.
- Paths in `LiveSetRow` that would now wipe it, because they read the box's text: `commitWeight` / `commitReps` through `endsInCommit`
  (empty text ≠ stored value → saves nil), `toggleCompletion` (commits both texts), `canComplete`, `totalCaption`, `toggleUnit`.
- `prefilledAt` is one mark for the whole set, and any commit clears it. A typed weight beside untouched reps must still show the
  reps grey, also after a fold, minimise or relaunch rebuilds the row; work out what the row can know without a stored-format change.
- **Typed, then deleted to empty:** cleared (the check goes dead, D100's "cleared") or back to the grey value? Show the user both.
- Bar mode: the grey number is the plates on one side, and "= 135 lb" still reads the total.
- A completed set tapped to correct it, and un-completing a set: real values, not suggestions.
- Grey must be readable in light, dark and AccessibilityL, and differ from the empty "–". VoiceOver says it is last time's value.
- History's editor and template targets are not part of this.

## Done when

- The user has seen real captures (grey, one typed and one grey, logged; default and AccessibilityL; light and dark) before the logic is finished.
- Unit and UI tests for each line above, including the Lock Screen's Done on a grey set. UI tests must tell a suggestion from typed
  text: check whether today's `setRow.weight` assertions can (`LivePrefillUITests`, `BarbellUITests` and others read it).
- Codex clear; merged; the decision recorded; README and STATE current.

## Progress

Branch `ericlee4992/gym-02-grey-prefill`, on top of [weight precision 01](../../weight-precision/issues/01-keep-unedited-weights.md)
(Codex clear in its round 4).

**The user saw real screens before the logic was finished** (2026-12-23; `captures/02/sheet-*.png`: grey, one typed and one grey, logged;
light and dark; default and AccessibilityL; bar mode; both answers for an emptied box) and decided:

- "Make the grey lighter"; then, from three greys side by side, "Right: lightest".
- Typed, then deleted: "Stay empty".

Recorded as [D107](../../../docs/DECISIONS.md#december-23--last-times-numbers-in-grey). The final screens are `captures/02/final-*.png`.

**How it works**

- `SetSuggestion` (Domain): which boxes of a draft hold a suggestion. With `prefilledAt` set, both filled ones. Once a typed value has
  cleared that mark, a box is grey if the user did not type in it (`CardFolds.ownBoxes`, while the app runs) and it still holds last time's
  value or that of the card's last logged set. After a relaunch only the values can tell: one box matches, the other does not.
- `SetBoxText`: a suggestion is the box's grey prompt, never its text, so nothing can read it back or save it.
- `LiveSetRow` draws it; the check, the unit switch and the total caption read the store where nothing was typed. No stored-format change.
- The field's label says "last time's" or "from the set before" (VoiceOver; also how UI tests tell a suggestion from typed text).
- For tests: `-uiTestKeepStore`, beside `-uiTestReset`, keeps the test store so a test can open the app again.

**Known limit (in D107):** after a relaunch, a number typed the same as the suggestion, beside a different one, shows grey; and with both
typed the same it shows as the user's own. What is logged is the same either way.

### Evidence

| Line of the ticket | Tests |
|---|---|
| Grey; typing replaces; the other stays grey; logged looks like any | `SetSuggestionTests`; `GreyPrefillUITests` captures ×4 and `testATypedWeightLeaves…` |
| Tapped and left: still grey; the check logs the suggestion | `testABoxOnlyLookedAtStaysGreyAndTheCheckLogsIt`, `theCheckLogsTheGreyNumbersExactly` |
| Typed weight + grey reps through fold, minimise, relaunch | `testATypedWeightLeavesTheRepsGreyThroughFoldMinimiseAndRelaunch`, `aTypedWeightLeavesTheRepsGreyAlsoAfterARelaunch` |
| Emptied stays empty, dead check, also after a fold | `testATypedNumberDeletedLeavesTheBoxEmpty`, `anEmptiedBoxStaysEmpty`, `FoldCardUITests.testClearedFieldsStayClearedThroughAFold` |
| Bar mode | `theGreyNumberInBarModeIsThePlatesOnOneSide`, `BarbellUITests`, `testCaptureBarMode` |
| Un-completed or corrected: real values | `aLoggedSetAndAnUncompletedOneHoldRealValues`, the first UI test above |
| Lock Screen's Done on a grey set | `doneLogsTheGreyNumbers` (all grey; one typed), `FloodlightSystemUITests` (the real button) |

```
Verified: Unit plan, whole, in two halves at once — 826/826 and 804/804 = 1630/1630, exit 0 and 0, /tmp/wt-g02b-unit-A.xcresult, -B
          Workout UI classes, on two simulators — GreyPrefillUITests 8/8; Barbell, LivePrefill, FoldCard 20/20
          (/tmp/wt-g02b-ui-1.xcresult, -2); the other 17 classes 66/66 and 46/46 (/tmp/wt-g02c-ui-1.xcresult, -2) — all exit 0
          After those runs only comments changed in the app's code (CardFolds, LiveSetRow)
Not verified: on the phone; the grey under Increase Contrast on screen; VoiceOver by ear
Known flaky: none seen
```
