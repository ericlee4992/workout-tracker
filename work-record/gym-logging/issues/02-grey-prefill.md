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
- 2026-12-24, after Codex round 2: each set may store where its weight and reps came from, **a stored-format change this ticket had ruled out**
  ("Yes, store it"). Told: two empty fields are added, nothing logged is changed, the app makes its own safety copy first, and a phone
  backup (Gate S) is asked about before build 25.

Recorded as [D107](../../../docs/DECISIONS.md#december-23--last-times-numbers-in-grey). The final screens are `captures/02/final-*.png`.

**How it works**

- `SetRecord.weightSource` / `repsSource` (`SetNumberSource`: `own`, `lastTime`, `setBefore`, `other`) say where each number of a draft came
  from. `Domain/SetSuggestion.swift` holds the rules: `suggestions` (which boxes are grey), `markOwn`, `markFilled`, `leaveContext`. Written in the
  same save as the number and put back with it when that fails. Nil once logged, and in drafts of older builds, whose grey numbers read "suggested".
- `PerformanceHistory`: the source, not "is another set logged", decides what may be filled, replaced or cleared. `updatingDrafts` runs a type change
  or a delete and gives the card's other drafts last time's numbers for their new place, on screen or not.
- `SetBoxText`: a suggestion is the box's grey prompt, never its text, so nothing can read it back or save it.
- `LiveSetRow` draws it; the check, the unit switch and the total caption read the store where nothing was typed.
- The field's label says "last time's" or "from the set before" (VoiceOver; also how UI tests tell a suggestion from typed text).
- **Stored format:** `3ce4f926…` (build 24) → `3720bc50…`, two added optional columns; `Fixtures/Build24.store` was written by build 24 itself
  and holds three grey drafts (`SetNumberSourceMigrationTests`). Not in the exports, like `prefilledAt`: a logged set has none.
- For tests: `-uiTestKeepStore`, beside `-uiTestReset`, keeps the test store so a test can open the app again.

### Codex round 1 — not clear (7 findings), [report](../reviews/codex-review-02.md)

Findings 1, 3 and 5 had one cause: once a number was typed, the row guessed from equal values which of the others were suggestions. It is
recorded now. Findings 1–6 were first reproduced by failing tests (`/tmp/wt-g02red-ui.xcresult`, 4/4 red; `/tmp/wt-g02red-unit.xcresult`,
2 of 21 red); 7 only made existing checks stricter. (Round 2 replaced this round's notes, and with them some of the tests named here.)

1. **P1 the set before is corrected, and typing 7 logs 87** → the grey number is noted when the other box is typed in, with its value and
   source (`testCorrectingTheSetBeforeLeavesTheReps`; `theSetBeforeChangesAndTheRepsStayGrey`: corrected, deleted, un-completed, another logged).
2. **P1 a bar that cannot carry the total left last time's reps behind** → numbers nobody typed go together; typed reps stay
   (`aBarThatCannotCarryLastTimesTotalLeavesNothingBehind`: other unit and heavier bar, preset and equipment; `…KeepsTypedReps`).
3. **P2 both boxes emptied came back after a relaunch** (so did `main`, but D107 promises they do not) → the notes are kept over a relaunch,
   outside the store, and read by the row and the Lock Screen's fill (`testBothBoxesEmptiedStayEmptyAfterARelaunch`,
   `aSetEmptiedWholeStaysEmptyAfterARelaunch`).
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

Findings 1, 2 and 5 were the round 1 design itself: notes beside the store cannot be saved together with the numbers they describe, did not say
where a draft's numbers came from, and put workout numbers in preferences. With the user's go the sources are stored (above) and the notes, their
UserDefaults key and all code for them are gone. Findings 1–4 were first reproduced on `bea4706e`: `/tmp/wt-g02cred-1.xcresult` (3/3 red) and
`-2` (2/2 red, and the shared-id case of `SharedIDCardTests` red with its separate-id case green).

1. **P1 a second edit interrupted or failed turned the saved 8 into text (87)** → a box is the user's only once its number is saved
   (`testASecondEditInterruptedLeavesTheSavedRepsGrey`, `testAFirstEditInterruptedLeavesTheSetUntouched`,
   `aFailedSaveChangesNeitherTheNumberNorItsSource`, `aFailedFirstSaveLeavesTheSetUntouched`, `aCheckThatFailsHalfWayKeepsWhatWasSaved`).
2. **P1 a logged sibling protected last time's numbers as if carried, and an undone one unprotected carried ones** → the stored source decides
   (`testAWarmupBelowALoggedSetIsNotOfferedTheWorkingSetsNumbers`, `testUncompletingTheSetsBeforeKeepsWhatAddSetCarried`,
   `aPlannedDraftBelowALoggedSetIsStillLastTimes`, `aCarriedDraftKeepsItsNumbers`). The label uses it too: `equalNumbersDoNotNameTheSource` now
   includes both numbers equal.
3. **P2 retagging an earlier set left the later ones on the old place** → `updatingDrafts` for a type change and a delete, and the place in the row's
   refresh key (`testRetaggingTheFirstSetMovesTheNextOneUp`, `aRetaggedOrDeletedSetMovesTheOthersUp`,
   `theUsersOwnNumbersAndBarStayWhenTheirSetMovesUp`). What is being typed in another row is saved first, as for a bar or machine change.
4. **P2 two rows sharing an id sent edits to the first** → the card's rows, their number and Next go by `persistentModelID`
   (`SharedIDCardTests`, the real card typed into). The New best marks stay by id: they only mark, and History, the receipt and the charts share them.
5. **P2 workout numbers in UserDefaults** → nothing is written there any more.

Also: a real bodyweight exercise with reps-only history (`aBodyweightSetHasOneSuggestion`), and the "reproduced" claim above corrected.
**Decided here:** a planned set made a warmup and then a working set again below a logged one stays empty (B1: once a set is logged, empty
drafts are not filled); an older build's grey draft has no source, so it is never cleared as last time's, as before.

### Codex round 3 — not clear (5 findings), [report](../reviews/codex-review-02c.md)

Reviewed `10a06896`. Round 2's five are closed but for the edges below; the stored format and the Build24 fixture are confirmed. **None of the five is
fixed yet; no code for them is written.** Plan, from reading the code (check it as you go):

1. **P1 a type change or delete saves twice** (the change, then the drafts), so an interruption between leaves old reps that a stale Lock Screen Done
   logs → stage everything, save once. One helper: save what is already pending first (if that fails, nothing changes), run the change, save; on
   failure `rollback()`, as `LiveSetRow.toggleCompletion` does. Replace `updatingDrafts { try session.setType… }` with
   `PerformanceHistory.setType` / `deleteSet` built on it. `place(of:in:)` and `entryHasOtherCompletedSet` must skip a pending deletion (`isLive`).
2. **P2 logged, both boxes emptied, then un-checked: comes back after a relaunch** → un-completing marks both boxes `own` in the same save
   (`WorkoutSession.toggleCompletion`).
3. **P2 shared ids, two places left** → `WorkoutActivityContent.nextSet` and `ActiveWorkoutView.nextLabel` number by `===`; no Done (`setID` nil) when another
   set of the workout has the same id; `completedSetIDs`, `PresetChange.adopt` and `AdoptQuestion` use `PersistentIdentifier`.
4. **P2 failed saves leave changes pending** (bar, prefill, clear, Add Set, the bar's automatic Add Set) → the same helper in `addSet`, `applyBar` (its Add Set
   staged, not saved apart), `applyPrefill`, `clearObsoletePrefill`; the card and row show "Couldn't Save" (`setTyping.saveFailed`) instead of only
   asserting. Test: failed save, then an unrelated good one, then a fresh read. Verify that `rollback()` really takes back an insert and a delete.
   In `ExerciseEntryCard.deleteSet`, leave the deleted row out of the flush rather than removing it first, so a failed delete keeps its typing.
5. **P3 the reason for leaving the sources out of the exports is wrong** (drafts are exported, D30) → say in D107 and SPEC → Export that it is an exception for
   draft state: a reader cannot tell grey from typed, or emptied from untouched.

Also: D107 says what an older build's grey draft does after a type change (stays loggable); the "reference label only" comment above `applyPrefill` tells
planned history from a carry. Reproduce 1–4 red on `10a06896` first. Then the Unit plan, the UI classes, and round 4 (`codex-review-02d-prompt.md`).

### Evidence

| Line of the ticket | Tests |
|---|---|
| Grey; typing replaces; the other stays grey; logged looks like any | `SetSuggestionTests`; `GreyPrefillUITests` captures ×4 and `testATypedWeightLeaves…` |
| Tapped and left: still grey; the check logs the suggestion | `testABoxOnlyLookedAtStaysGreyAndTheCheckLogsIt`, `theCheckLogsTheGreyNumbersExactly` |
| Typed weight + grey reps through fold, minimise, relaunch | `testATypedWeightLeavesTheRepsGreyThroughFoldMinimiseAndRelaunch`, `aTypedWeightLeavesTheRepsGreyAlsoAfterARelaunch` |
| Emptied stays empty, dead check, also after a fold and a relaunch | `testATypedNumberDeletedLeavesTheBoxEmpty`, `testBothBoxesEmptiedStayEmptyAfterARelaunch`, `anEmptiedBoxStaysEmpty`, `FoldCardUITests.testClearedFieldsStayClearedThroughAFold` |
| Bar mode | `theGreyNumberInBarModeIsThePlatesOnOneSide`, `BarbellUITests`, `testCaptureBarMode` |
| Un-completed or corrected: real values | `aLoggedSetAndAnUncompletedOneHoldRealValues`, the first UI test above |
| Stored with the number, or not at all; older data | `aFailedSaveChangesNeitherTheNumberNorItsSource`, the two `…Interrupted…` UI tests, `SetNumberSourceMigrationTests` |
| Lock Screen's Done on a grey set | `doneLogsTheGreyNumbers` (all grey; one typed), `FloodlightSystemUITests` (the real button) |

```
Verified: after the round 2 fixes — Unit plan, whole, in two halves at once — 825/825 and 826/826 = 1651/1651, exit 0 and 0,
          /tmp/wt-g02i-unit-A.xcresult, -B
          Workout UI classes, on two simulators — GreyPrefillUITests 17/17; Barbell, LivePrefill, FoldCard 20/20
          (/tmp/wt-g02g-ui-1.xcresult, -2); the other 17 classes 66/66 and 46/46 (/tmp/wt-g02h-ui-1.xcresult, -2) — all exit 0
          A first Unit run (/tmp/wt-g02g-unit-B.xcresult) failed 1 of 826: the new Build24 fixture was still in SQLite's WAL mode, which the
          read-only test bundle cannot always open. Converted as the older fixtures are (same content); no app code changed after it.
Not verified: on the phone; the grey under Increase Contrast on screen; VoiceOver by ear
Known flaky: none seen
```

**For the next session.** Scripts (copies in `/tmp/wt-gym02-tools/`): `/tmp/wt-gym02-build.sh`; `/tmp/wt-gym02-unit.sh <name>` (whole Unit plan, two halves at
once, ~75 s); `/tmp/wt-gym02-ui.sh <name> "<classes>" "<classes>"` (two simulators at once; the 17 other classes take ~40 min); `/tmp/wt-gym02-test.sh
<name> <xcodebuild args>`. Codex's one session: `term_c3c1869e-3d8e-44f6-b504-d082e1d6f4c0` (20% context used); never build while it reviews.
