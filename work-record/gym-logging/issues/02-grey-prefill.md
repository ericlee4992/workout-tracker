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

- `SetSuggestion` (Domain): which boxes of a draft hold a suggestion, and where it came from. With `prefilledAt` set, both filled ones.
  Once a typed value has cleared that mark, `SetBoxNotes` says it: which boxes are the user's, and the number the other still suggests,
  noted at the moment the user types. Kept in `CardFolds`, and for a relaunch in UserDefaults (`SetBoxNotesStore`).
- `SetBoxText`: a suggestion is the box's grey prompt, never its text, so nothing can read it back or save it.
- `LiveSetRow` draws it; the check, the unit switch and the total caption read the store where nothing was typed. No stored-format change.
- The field's label says "last time's" or "from the set before" (VoiceOver; also how UI tests tell a suggestion from typed text).
- For tests: `-uiTestKeepStore`, beside `-uiTestReset`, keeps the test store so a test can open the app again.

### Codex round 1 — not clear (7 findings), [report](../reviews/codex-review-02.md)

Findings 1, 3 and 5 had one cause: once a number was typed, the row guessed from equal values which of the others were suggestions. It is
recorded now. Each finding was first reproduced by a failing test (`/tmp/wt-g02red-ui.xcresult`, 4/4 red; `/tmp/wt-g02red-unit.xcresult`,
2 of 21 red).

1. **P1 the set before is corrected, and typing 7 logs 87** → the grey number is noted when the other box is typed in, with its value and
   source (`testCorrectingTheSetBeforeLeavesTheReps`; `theSetBeforeChangesAndTheRepsStayGrey`: corrected, deleted, un-completed, another logged).
2. **P1 a bar that cannot carry the total left last time's reps behind** → numbers nobody typed go together; typed reps stay
   (`aBarThatCannotCarryLastTimesTotalLeavesNothingBehind`: other unit and heavier bar, preset and equipment; `…KeepsTypedReps`).
3. **P2 both boxes emptied came back after a relaunch** (so did `main`, but D107 promises they do not) → the notes are kept over a relaunch,
   outside the store, and read by the row and the Lock Screen's fill (`testBothBoxesEmptiedStayEmptyAfterARelaunch`,
   `aSetEmptiedWholeStaysEmptyAfterARelaunch`, bodyweight too).
4. **P2 a working set made a warmup kept last time's numbers, though last time had no warmup** → emptied
   (`testAWarmupIsNotOfferedTheWorkingSetsNumbers`, `numbersOfAnotherTypeAreClearedNotOffered`, `typedAndCarriedNumbersAreNotCleared`).
5. **P2 one equal number named the wrong source to VoiceOver** → a source is named only when every number is its own; otherwise "suggested"
   (`testEqualRepsDoNotChangeWhereTheWeightCameFrom`, `oneEqualNumberDoesNotNameTheSource`).
6. **P2 two sets sharing an id** → notes, picked bars, last time's place and "another set is logged" go by the row itself
   (`aSetIsFoundByItselfNotByItsID`, `setsThatShareAnIDKeepTheirOwnBoxes`).
7. **P3 checks for typed 77 and 125 also passed on a suggestion** → they read the label too, also after the fold and the machine change.

**Not as suggested:** after another machine is chosen, reps nobody typed beside a typed weight stay grey ("suggested") instead of turning into
the user's own text. They are kept (D100), but as text the 87 problem would be back. **Found on the way:** SwiftData's
`PersistentIdentifier` read back from JSON equals the row's but hashes differently, so the notes are a list searched by equality
(`everySetIsFoundAfterARelaunch`).

### Codex round 2 — not clear (5 findings), [report](../reviews/codex-review-02b.md)

Findings 1, 2 and 5 are the round 1 design itself: notes kept beside the store cannot be saved together with the numbers they describe, do not
say where a draft's numbers came from, and put workout numbers in preferences. **Open: the user's decision** whether each set may store where its
two numbers came from (an added field, so a stored-format change this ticket had ruled out; 03 plans one for the same build). To fix either way:
3 (a set's place changes when an earlier one changes type) and 4 (two rows sharing an id in the card's list).

### Evidence

| Line of the ticket | Tests |
|---|---|
| Grey; typing replaces; the other stays grey; logged looks like any | `SetSuggestionTests`; `GreyPrefillUITests` captures ×4 and `testATypedWeightLeaves…` |
| Tapped and left: still grey; the check logs the suggestion | `testABoxOnlyLookedAtStaysGreyAndTheCheckLogsIt`, `theCheckLogsTheGreyNumbersExactly` |
| Typed weight + grey reps through fold, minimise, relaunch | `testATypedWeightLeavesTheRepsGreyThroughFoldMinimiseAndRelaunch`, `aTypedWeightLeavesTheRepsGreyAlsoAfterARelaunch` |
| Emptied stays empty, dead check, also after a fold and a relaunch | `testATypedNumberDeletedLeavesTheBoxEmpty`, `testBothBoxesEmptiedStayEmptyAfterARelaunch`, `anEmptiedBoxStaysEmpty`, `FoldCardUITests.testClearedFieldsStayClearedThroughAFold` |
| Bar mode | `theGreyNumberInBarModeIsThePlatesOnOneSide`, `BarbellUITests`, `testCaptureBarMode` |
| Un-completed or corrected: real values | `aLoggedSetAndAnUncompletedOneHoldRealValues`, the first UI test above |
| Lock Screen's Done on a grey set | `doneLogsTheGreyNumbers` (all grey; one typed), `FloodlightSystemUITests` (the real button) |

```
Verified: after the round 1 fixes — Unit plan, whole, in two halves at once — 826/826 and 816/816 = 1642/1642, exit 0 and 0,
          /tmp/wt-g02e-unit-A.xcresult, -B
          Workout UI classes, on two simulators — GreyPrefillUITests 12/12; Barbell, LivePrefill, FoldCard 20/20
          (/tmp/wt-g02e-ui-1.xcresult, -2); the other 17 classes 66/66 and 46/46 (/tmp/wt-g02f-ui-1.xcresult, -2) — all exit 0
Not verified: on the phone; the grey under Increase Contrast on screen; VoiceOver by ear
Known flaky: none seen
```
