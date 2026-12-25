# 02 — Last time's numbers in grey: type over them, or just log

Status: done 2026-12-24 — Codex clear in round 6; merged to `main` (round 5's code first, then the fix for the fault GitHub's run found) with [weight precision 01](../../weight-precision/issues/01-keep-unedited-weights.md); in TestFlight 0.2.0 (25), uploaded 2026-12-25, Developer group only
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
  and holds three grey drafts (`SetNumberSourceMigrationTests`). Not in the exports: draft state, an exception to D30 (D107).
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

Reviewed `10a06896`. Round 2's five are closed but for the edges below; the stored format and the Build24 fixture are confirmed. Findings 1–4 were
first reproduced on that code: `/tmp/wt-g02dred-unit-1.xcresult` (2/3 red, the third a probe), `-2` (3/3 red), `/tmp/wt-g02dred-ui.xcresult` (1/1 red).

1. **P1 a type change or delete saved twice, and an old Lock Screen Done could log the old place's reps in between** → one save
   (`ModelContext.saveWhole`: what is pending is saved first, then the change, else `rollback()`). `WorkoutSession.setType` and `deleteSet` bring the
   other drafts along themselves, so no caller can skip it; `updatingDrafts` only stages (`aRetagOrDeleteAndItsDraftsAreOneSave`).
2. **P2 logged, both boxes emptied, un-checked: filled again after a relaunch** → un-completing marks both boxes the user's own in the same save
   (`aLoggedSetEmptiedStaysEmpty`: both orders, reps only; `testALoggedSetEmptiedAndUncompletedStaysEmptyAfterARelaunch`).
3. **P2 shared ids, two places left** → sets are numbered by the row (`WorkoutSession.number`), the preset question holds `PersistentIdentifier`s, and a
   set whose id another set of the workout has gets no Done (`anOldDoneNeverLogsTheOtherSet`, `aYesDoesNotCoverASetLoggedSince`).
4. **P2 failed saves left changes pending** → bar (its Add Set included), Add Set, fills and clears go through `saveWhole` too, and the card says "Couldn't
   Save" (`aFailedChangeLeavesNothingBehind`, eight changes, each with a later good save and a fresh read; `whatWasPendingIsNotUndone`,
   `theCardSaysWhenItsRowsCouldNotBeFilled`). A row whose delete fails keeps its typing (`aRowBeingDeletedIsNotSavedNorForgotten`). The same gap in "Log
   as Dumbbell …" before a set is logged is closed as well; its sheet stays open with its own "Couldn't Save".
5. **P3 the reason for leaving the sources out of the exports was wrong** → D107 and SPEC → Export call it an exception to D30 for draft state.

Also: D107 says what an older build's grey draft does after a type change; the comment above `applyPrefill` tells planned history from a carry.
**String changed** (the user can object): "The last change wasn't saved. Any number you typed is still in its box. Try again.", as it now also stands for a
change without a typed number.

### Codex round 4 — not clear (3 findings), [report](../reviews/codex-review-02d.md)

Reviewed `567908d9`. Round 3's five are fixed for drafts written by the new build; Codex saw "Couldn't Save" on the real card for Add Set, a type, a delete
and a bar, and on the equipment sheet. Findings 1 and 3 were first reproduced on that code (`/tmp/wt-g02ered-unit-1.xcresult`, 3 red).

1. **P1 a draft filled by build 24 could still be logged with its old place's numbers after a delete, when the picked bar cannot carry last time's** → the
   type change or delete and the row's own refresh now use one rule (`PerformanceHistory.follow`), so the store holds the outcome at once
   (`anOlderDraftFollowsItsPlaceInTheSameSave`, with and without a bar, before and after the refresh). Found with it: the same gap when last time's workout has
   been deleted since (`numbersWhoseHistoryIsGoneGoWithTheType`), closed by looking at whether the set's type or place changed, not its history.
2. **P3 D107 said too much about which old numbers survive a type change** → it now gives both cases, tested on build 24's own data
   (`anOldGreyDraftTakesLastTimesWarmupOrKeepsItsNumbers`). The behaviour is unchanged.
3. **P3 rows on screen saved the same fill again** → a draft that already is what the fill would make it is left alone (`theRowsOnScreenDoNotSaveAgain`: the
   real card, saves counted).

### Codex round 5 — clear, [report](../reviews/codex-review-02e.md)

Reviewed `b9b7e86d` (code at `4fd27a5b`). Round 4's three are closed: checked on migrated copies of build 24's data, on the real card (one save per type change
or delete), and over 1,120 combinations of edits, sources, bars, units and history, where the staged edit and the row's refresh never differed.

### GitHub's run on `main` — a real fault, fixed after round 5

Run 51596005428 on `be3195a4`, 1662/1663: `DraftSaveTests.aFailedChangeLeavesNothingBehind`, "add set". First run of this suite on an iOS before 27.3; only 27.3
is installed here, so neither the author's nor Codex's runs could show it.

- **Cause:** before iOS 27.3, `ModelContext.rollback()` of an insert empties the links of the entry the new set belongs to, if nothing has read them yet: its
  workout, exercise, machine and preset read nil until it is loaded again. Add Set used it through `saveWhole` (round 3's change).
- **Extent** (a probe on GitHub's 27.0, 27.1 and 27.2, run 51601975043; every try): only in memory. A later edit of the entry stored its links intact. Links read
  before the refusal stay. Undoing a delete, an edit, a logged set or a bar put on a draft does not do it; deleting the new row first and then rolling back does.
- **Also there:** picking a bar when every set is logged adds a row the same way. The test had read the links, so it stayed green.
- **Fix:** `WorkoutSession.saveNewSet`, for both: a refused save takes back exactly the new row, as `addEntry` does. `saveWhole` is for changes that insert nothing.
  The other `rollback()`s of a new row **linked to others** are in contexts of their own that are then dropped (`GymCreation`, `MachineDraft`, `AIRoutine`).
  A refused check, or a rest that could not start, can also roll back a new gym memory or preferences row in the screens' context: neither is linked to an entry,
  and the probe's refused check kept every link.
- **Test:** `DraftSaveTests.aRefusedNewSetIsTakenBackAlone` (both cases, links unread, then one row on Try Again).
- **Ruled out:** the test deleting its store files while open (same 30 of 30 with the files kept).

### Codex round 6 — clear, [report](../reviews/codex-review-02f.md)

Reviewed `e2944754` (code at `9cc55d43`). One P3, the claim about other rollbacks above, corrected. Its rule for later work: never a bare `rollback()` right after a
new row was taken back; save first, as every caller does now.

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
| A change to the card's drafts, whole or not at all | `DraftSaveTests` |
| Lock Screen's Done on a grey set | `doneLogsTheGreyNumbers` (all grey; one typed), `FloodlightSystemUITests` (the real button) |

After round 5 (the rollback fault), code `9cc55d43`; GitHub's logs are kept in `/tmp/wt-g02f-ci-{main-red,probe,unfixed,fixed,branch}/`:

```
Verified: Unit plan here (iOS 27.3), in two halves at once — 825/825 and 839/839 = 1664/1664, exit 0 and 0, /tmp/wt-g02f-unit-A.xcresult, -B. After it only
          the new test's lookup of its entry was reworded; GitHub ran the committed code
          GreyPrefill 18/18; FoldCard, Barbell, LivePrefill, CoreLoop 29/29, exit 0 and 0, /tmp/wt-g02f-ui-1.xcresult, -2
          GitHub, the whole Unit plan on iOS 27.2 — 1664/1664, run 51608491718
          GitHub, DraftSaveTests with the fix — 12/12 on each of 27.0, 27.1, 27.2 and the 27.2 iPhone19-4 runtime, run 51608495728
          Red: the new test on the code before the fix, both cases, iOS 27.0, run 51608499221 (it stopped there; 27.1 and 27.2 not run). On 27.2 the older
          test is red in runs 51596005428 and 51599069938; the probe shows the fault itself on 27.0, 27.1 and 27.2, run 51601975043
Not verified: on iOS 26, which the app supports and neither GitHub nor this Mac has; on the phone
Known flaky: AccountTests.updateSendsOnlyWhatChangesAndNullRemovesTraining, once, on an overloaded GitHub runner (deferred work)
```

Before it:

```
Verified: after the round 4 fixes (`4fd27a5b`) — Unit plan, whole, in two halves at once — 825/825 and 838/838 = 1663/1663, exit 0 and 0,
          /tmp/wt-g02e-unit-A.xcresult, -B
          FoldCard, Barbell, LivePrefill, CoreLoop 29/29, exit 0, /tmp/wt-g02e-ui-2.xcresult; GreyPrefill 18/18 and FloodlightSystem 5/7 in
          /tmp/wt-g02e-ui-1.xcresult, exit 65; its other two pass in /tmp/wt-ab2-new.xcresult, 3/3, exit 0 (below)
          Before them (`567908d9`), all 21 workout UI classes — 72/72 and 78/78 = 150/150, exit 0 and 0, /tmp/wt-g02j-ui-1.xcresult, -2
Not verified: on the phone; the grey under Increase Contrast on screen; VoiceOver by ear
Known flaky: FloodlightSystemUITests.testRealLiveActivityDoneLogsTheSet and …EndsWhenTheWorkoutIsCancelled, when the simulator's Home Screen stops
          answering ("App animations complete notification not received", 60 s a step). The app's log shows Done applied and its 120 s rest started; the
          test looks after it has run out. Not this change: old (`567908d9`) and new code, the three real-card tests in order on freshly restarted
          simulators, then swapped, each failed once (WT-Floodlight, 7 hangs) and passed once (WT-iPhone27, none):
          /tmp/wt-ab1-old, -ab1-new, -ab2-old, -ab2-new.xcresult. Failed the same way in /tmp/wt-g02e-ui-1 and -lock-2; passed in -lock-1.
```

**For the next ticket's session.** Scripts (copies in `/tmp/wt-gym02-tools/`): `/tmp/wt-gym02-build.sh`; `/tmp/wt-gym02-unit.sh <name>` (whole Unit plan, two halves at
once, ~75 s); `/tmp/wt-gym02-ui.sh <name> "<classes>" "<classes>"` (two simulators at once; all 21 workout classes, balanced, take ~41 min; `split.sh` is the same for unit suites); `/tmp/wt-gym02-test.sh
<name> <xcodebuild args>`. Codex's one session: `term_c3c1869e-3d8e-44f6-b504-d082e1d6f4c0` (20% context used); never build while it reviews.
