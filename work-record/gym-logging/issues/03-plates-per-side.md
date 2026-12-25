# 03 — Plate-loaded machines: type one side

Status: done 2026-12-24 — Codex clear in round 6; merged to `main`; in TestFlight 0.2.0 (25), uploaded 2026-12-25, Developer group only
Type: feature
Driver: Orca
Implementer: Claude; Reviewer: Codex.
Spec: [gym logging](../spec.md) (request 2). Decisions: D11, D19, D23, D25, D39, D40, D96.
Blocked by: 02 (both change `LiveSetRow`).

## What changes

- On a machine whose category is **Plate-loaded** (`shownEquipmentType == .plateLoaded`), the weight box takes the plates on **one
  side** by default, as with a bar: the column says PER SIDE and the line under it says "= 90 lb".
- **"Or you can choose":** the card has a switch between one side and total weight (for a machine with one peg, or one arm at a time), and the
  machine's next workout starts as it was last used.
- **Plates only:** 45 a side logs 90 lb. No starting or empty weight (the user's choice).
- The stored weight stays the **total** (D39's rule), so records, volume, 1RM and the export's weight need no change.

## Old sets

The user has typed a mix of one side and totals on these machines, and chose to leave every old set as it is. So an old number has no
known meaning, and halving it into the per-side box could suggest a wrong weight ("45" that meant one side would read 22.5).
Proposed: PREVIOUS still shows it as logged, but it is not suggested as a per-side weight; suggestions start with the first set logged after this
change. Show the user this on a real screen. Never rewrite or relabel an old set.

## Decide first, with the advisor: where the choice is stored

- `barWeightValue = 0` is not allowed: `BarbellMath.isValidBarWeight` refuses 0 on purpose (a "bar" of nothing).
- Proposed: one optional field on `SetRecord` for how the weight was entered (nil = before this change; per side; total). It tells old sets
  from new, travels with the prefill and carry-forward as the bar does, lets history show "45 × 2 = 90 lb", and needs no separate setting on
  the machine.
- 02 already changes the stored format for the same build (`SetRecord.weightSource`, `repsSource`; `3720bc50…`), with build 24's store as
  `Fixtures/Build24.store`: extend its migration test and move `approvedFingerprint`. `DraftValues`, `emptyNumbers` and `leaveContext` are where a
  draft's fields are kept together; a new field on the set belongs there too.
- That changes the stored format: additive, no `@Attribute(.unique)`, the store fingerprint test, the export version and its CSV, a
  migration test, and Gate S before the phone gets it (DEVELOPMENT). The last backup was skipped by the user, so ask again at the release.

## Care

- Every reader of bar mode is a place to check: `applyPrefill` / `fill`, `addSet`'s carry-forward, `clearUntouchedDrafts` and `clearBars` on a machine change, `isLoggable`,
  `commitPerSide`, the unit switch (allowed here: there is no bar to fix the unit; the number is re-read, never converted, D25),
  `EditLoggedSetSheet`, `HistoryEditing`, `WorkoutDetailPieces`, the Lock Screen, both exports.
- Switching one side ↔ total with a number in the box: the stored total stays and the box is re-read, as clearing a bar does.
- Changing the machine or its category mid-workout: untouched suggestions go (D11); logged sets keep how they were entered.
- Rack and Smith machines keep the bar picker. Assisted machines, and exercises without a weight, get no per-side mode.
- An odd total halves to 23.75: an untouched value must log exactly (02's weights-saved-unchanged rule).

## Done when

- The user has seen real captures (per side, total, the switch, an old set beside a new one; default and AccessibilityL) before the logic is finished.
- Unit tests for the maths, the stored total, prefill from old, per-side and total sets, and the migration; UI tests for the switch and its memory.
- Codex clear; merged; the decision recorded; README, SPEC and STATE current, STATE saying the next release needs Gate S.

## Progress

Branch `ericlee4992/gym-03-plates-per-side`, from `origin/main` 83766c36.

**The user saw the real screens** (`captures/03/sheet-*.png`: first time, next time, the switch both ways, old sets beside new ones, large text) before
the logic was finished, and decided (2026-12-24):

- **The switch:** two buttons, *One side | Total*, not one small button.
- **Old sets:** suggest nothing, not even the reps (the captures showed the reps suggested; changed).
- **PREVIOUS:** "45/side × 10".
- **Stored format:** asked separately, told that it changes how workouts are stored and that old sets are left empty: "Yes, store it".

Recorded as [D108](../../../docs/DECISIONS.md#december-24--plates-on-one-side). Where it is: `Domain/WeightEntry.swift` (`WeightReading`, what the box
means; `PlateLoading`, which way a card's open sets take), `SetRecord.weightEntry`, `WorkoutSession.chooseWeightEntry`, `PerformanceHistory.offered`.

- **Format:** `3720bc50…` (02's, on `main` only) → `9ff1c53b…`; with 02, build 24's `3ce4f926…` → `9ff1c53b…`. `Fixtures/Build24.store` opens with every row as it
  was and no set labelled.
- **The sample data** logs its plate-loaded sets as totals, so the UI tests that use that machine for other features keep their numbers;
  `-uiTestDesignOldPlates` has them unlabelled, `-uiTestDesignPerSide` adds a workout logged by one side.

A consequence of leaving old sets alone, by design: the first set logged by one side can show **New best** over an old number that also meant one side
(90 lb over "45"). Records count the old number as the total it is stored as.

## Evidence (round 1, code at `3286e77a`)

**Verified**
- Build: exit 0. Whole Unit plan in two halves: 825/825 and 861/861, exit 0 (`/tmp/wt-gym03-u2-A.xcresult`, `-B`), `WeightEntryTests` among them.
- `PlatesPerSideUITests` 9/9, exit 0 (`/tmp/wt-gym03-ui2-1.xcresult`, `-2`): the switch and its memory, a fold and a relaunch, the unit switch, old sets, captures.
- `FloodlightLive`, `HistoryEditFlows`, `HistoryEditing`, `CoreLoop`, `FloodlightSystem`, `ExercisePreset`, `FloodlightFinish`, `DumbbellCounterpart`,
  `TemplateMachines`: 34/34 and 34/34, exit 0 (`/tmp/wt-gym03-ui3-1.xcresult`, `-2`).
- `GreyPrefill`, `LivePrefill`, `Barbell`, `FoldCard`: no failures (`/tmp/wt-gym03-ui1-1.xcresult`, `-2`), on the build **before** two last edits: the switch ignores a
  tap on the option already shown and is hidden on a card with no sets, and the one-side sample. The two failures in `ui1-1` were that sample (it started as Total); they pass in `ui2`.

**Not verified**
- iOS 27.2: GitHub's run 51673338924 on this commit, still running when this was written. A real phone.

**Known flaky:** none seen.

GitHub's run 51673338924 on `3286e77a` (iOS 27.2): success, 1686 tests.

## Codex round 1 (`reviews/codex-review-03.md`): not clear, eight findings, all fixed

One rule now covers 1, 2, 3, 4 and 6 (`PlateLoading`): a card's open sets always read the same way, and a number whose meaning nobody knows stays marked unknown.

| # | Finding | Fix | Regression test |
|---|---|---|---|
| 1 | P1 an un-completed set kept its own way beside the others | `settle` gives every open set one way, the card's from before the uncheck | `anUncheckedSetReadsLikeTheCard`, `aFailedUncheckChangesNothing`, UI `testAnUncheckedSetReadsLikeTheRest` |
| 2 | P1 Done logged a suggestion from before the update | settled before Done is judged and before the next card is offered; until then not loggable and not shown | `doneNeverLogsAnOldSuggestion`, `everyRowSurvivesAndItsGreyDraftsStayGrey` (build 24's data) |
| 3 | P1 Add Set, the switch and a preset carried an old number | `isUnknown` source: nothing is carried | `aCardBegunBeforeKeepsItsNumbersAsTheyAre`, `adoptingAPresetCarriesOnlyAKnownWeight` |
| 4 | P2 unchecked and rechecked, an old set became known | stays without a way until a weight is typed | `anOldSetCheckedAgainIsStillOld` |
| 5 | P2 the cached Lock Screen card kept the old command | bar and way are in its key | `theCardIsMadeAgainAfterTheSwitch` |
| 6 | P2 a typed set brought its way to another machine | the destination's last use decides; the total stays | `aTypedSetTakesTheOtherMachinesWay` |
| 7 | P3 "23.76 × 2 = 47.51" | half of the printed total, with a third decimal when needed; also for bars | `historyShowsHowItWasLoaded` |
| 8 | P2 a grey UI test tapped at the screen's edge | `bringUp` (shared helper) before typing | that test |

Also, as suggested: a set logged by one side under a WEIGHT column says "per side = 90 lb". The card saves what is being typed in its other rows before a set is unchecked.

### Evidence (round 2)

**Verified**
- Whole Unit plan: 825/825 and 868/868, exit 0 (`/tmp/wt-gym03-u5-A.xcresult`, `-B`).
- `PlatesPerSide`, `LivePrefill`, `CoreLoop`: 21/21; `GreyPrefill`, `Barbell`: 21/21, exit 0 (`/tmp/wt-gym03-ui4-1.xcresult`, `-2`). `final-default.png` and
  `final-accessibility-l.png` are from this run.

**Not verified**
- iOS 27.2 for this round: GitHub's run on the round's commit. `FloodlightLive`, `HistoryEdit*`, `FoldCard` and the other classes of round 1 were not repeated. A real phone.

**Known flaky:** none seen.

## Codex round 2 (`reviews/codex-review-03b.md`): not clear, four findings, all fixed

1, 2: equipment that does not ask could not tell a known total from an old unknown number. Now every weight typed in a running workout is marked `total` as it is
typed, on any equipment; an unmarked number stays unknown wherever the set goes; Finish removes the mark where the machine is not plate-loaded, so what is **stored**
stays what the user agreed to. The exports leave the mark out of a running workout's other sets.

| # | Finding | Fix | Regression test |
|---|---|---|---|
| 1 | P1 an old 60 went over a selectorized machine and became 30 a side | above (`areTotals` is gone) | `anOldNumberIsNotMadeKnownByAnotherMachine` (in place, split, failed save, typed control) |
| 2 | P1 a weight typed today was emptied after a category edit | above | `aTypedWeightSurvivesTheCategoryEditedAwayAndBack`, `theCategoryIsEditedDuringTheWorkout`, `otherEquipmentStoresNothingOnceFinished` |
| 3 | P2 *One side* emptied an old typed set's reps too | only the weight, marked as emptied by the user | `oneSideEmptiesOnlyTheOldWeight` |
| 4 | P3 a half cent still broke the printed sum | decimal arithmetic on the printed text | `historyShowsHowItWasLoaded` (1,200 sums) |

A machine that becomes plate-loaded mid-workout now opens on Total when a weight was typed on it before; it was typed as one.

### Evidence (round 3)

**Verified**
- Whole Unit plan: 825/825 and 872/872, exit 0 (`/tmp/wt-gym03-u8-A.xcresult`, `-B`).
- `PlatesPerSide`, `LivePrefill`, `CoreLoop`, `ExercisePreset`: 25/25; `GreyPrefill`, `Barbell`, `HistoryEditing`: 23/23, exit 0 (`/tmp/wt-gym03-ui5-1.xcresult`, `-2`).
- iOS 27.2, round 2's code `8dc6fe81`: GitHub's run 51681002828, success, 1693 tests.

**Not verified**
- iOS 27.2 for this round: GitHub's run on the round's commit. `FloodlightLive`, `HistoryEditFlows`, `FoldCard` and round 1's other classes were not repeated. A real phone.

**Known flaky:** none seen.

## Codex round 3 (`reviews/codex-review-03c.md`): not clear, four findings, all fixed

Round 2's rule let **Finish** take the mark off by the machine's category at that moment, which caused findings 1 (its new half) and 3. Replaced: how a set was entered is
decided **once, when it is logged** (kept on a plate-loaded machine without a bar, dropped anywhere else); Finish no longer touches it. An unmarked number is unknown on a
plate-loaded machine whatever else the set holds, a bar included.

| # | Finding | Fix | Regression test |
|---|---|---|---|
| 1 | P1 a refused Finish was saved by a later save | `finish` is whole or not at all, also for a workout replaced by the next start or left over at a relaunch; a refused start takes its new row back; the screen stays, with "Couldn’t Finish", instead of reporting nothing saved. Older than this ticket | `aRefusedFinishChangesNothing` (three paths), `aRefusedStartLeavesNoWorkout` |
| 2 | P1 a bar picked for an old number made it known | a bar proves nothing | `aBarDoesNotMakeAnOldNumberKnown` (reps corrected or not; open and logged; Add Set, switch, preset, next workout) |
| 3 | P2 the mark depended on when the category was edited | decided at logging | `theCategoryEditedAroundFinishChangesNoLoggedSet` (rack and plate-loaded, both orders, store, both exports, next card), `otherEquipmentStoresNothingOnceLogged` |
| 4 | P3 a settled card was saved again after Done | nothing is assigned when settled | `aSettledCardIsNotWrittenAfterDone` (three categories) |

**What this costs, on purpose:** a set logged on other equipment is an old number if its machine is made Plate-loaded later, also one typed today and also one on a bar. Nothing of it is
suggested, and un-checked, *One side* empties its weight. An open typed one stays known. Emptying the weight as a bar is picked for an unmarked number was considered and
refused: an ordinary 135 that is logged, un-checked and given its bar would lose its weight.

### Evidence (round 4)

**Verified**
- Whole Unit plan: 825/825 and 877/877, exit 0 (`/tmp/wt-gym03-u10-A.xcresult`, `-B`).
- `PlatesPerSide`, `CoreLoop`, `FloodlightFinish`, `FoldCard`, `TemplateMachines`: 47/47; `GreyPrefill`, `Barbell`, `LivePrefill`, `DumbbellCounterpart`, `FloodlightLive`,
  `HistoryEditFlows`: 56/56, exit 0 (`/tmp/wt-gym03-ui6-1.xcresult`, `-2`).
- iOS 27.2, round 3's code `0cb56615`: GitHub's run 51686106736, success, 1697 tests.

**Not verified**
- iOS 27.2 for this round: GitHub's run on the round's commit. The "Couldn’t Finish" message on screen: no UI test can make the store refuse. A real phone.

**Known flaky:** none seen.

## Codex round 4 (`reviews/codex-review-03d.md`): not clear, five findings: two fixed here, three moved to their own ticket

| # | Finding | What was done | Regression test |
|---|---|---|---|
| 3 | P1 a logged bar set corrected in its row got the mark back; after a category change 45 was logged as 135 | a logged set is never marked by a correction; bar sets are refused as suggestions and as the remembered way, whatever they say | `correctingALoggedSetKeepsItsWay` (three categories, weight and unit, both exports, next card logged), `aBarSetIsNeverReadAsPlates`, `anOldSetCheckedAgainIsStillOld` |
| 5 | P3 the receipt's UI test could swipe its own sheet away | it stops when the top is in view, and checks that the sheet is open | the test itself |
| 1, 2, 4 | P1 a write the store refuses (Finish, new rows, `saveWhole`) can be written by a later save; a refused Finish stops the recording | **not this ticket's:** on `main` before it, app-wide. [Refused saves 01](../../refused-saves/issues/01-a-refused-save-changes-nothing.md) | — |

Round 3's Finish change is **taken back**: `finish`, `startWorkout`, `resumableWorkout` and the workout screen's Finish are as on `main`. It did not hold when the store itself refuses, and it left
the screen open without its recording. This ticket no longer writes anything at Finish. Its round 3 tests for it (`aRefusedFinishChangesNothing`, `aRefusedStartLeavesNoWorkout`) went with it.
What this ticket adds to the gap: a refused tap on *One side* / *Total* can be written by a later save. The total does not change by it, except that an unknown number's box can be emptied, as that tap does.

### Evidence (round 5)

**Verified**
- Whole Unit plan: 825/825 and 877/877, exit 0 (`/tmp/wt-gym03-u11-A.xcresult`, `-B`).
- `PlatesPerSide`, `FloodlightFinish`, `CoreLoop`: 27/27; `GreyPrefill`, `Barbell`, `LivePrefill`: 23/23, exit 0 (`/tmp/wt-gym03-ui7-1.xcresult`, `-2`).
- iOS 27.2, round 4's code `38b1e025`: GitHub's run 51693655077, success, 1702 tests.

**Not verified**
- iOS 27.2 for this round: GitHub's run on the round's commit. A save the store itself refuses ([refused saves 01](../../refused-saves/issues/01-a-refused-save-changes-nothing.md)). A real phone.

**Known flaky:** the receipt's light AccessibilityL capture failed once for Codex in round 4 (finding 5); its swipes were changed since, and it passed here.

## Codex round 5 (`reviews/codex-review-03e.md`): not clear, two findings, both fixed

Codex agrees that the older failures belong in [refused saves 01](../../refused-saves/issues/01-a-refused-save-changes-nothing.md), and that Finish, start and recovery equal `main`'s.

| # | Finding | Fix | Regression test |
|---|---|---|---|
| 1 | P1 a tap on *One side* the store refused could still empty old weights with a later save | the switch puts the open sets' values back one by one, as typing does, which also replaces what Core Data kept; so the last sentence of round 4 above no longer holds for them | `aSwitchTheStoreRefusesIsNeverWritten`: the store itself refuses; old and known numbers; a later save of a sibling or the notes; read by another container. It failed on the code before the fix |
| 2 | P3 SPEC, comments and the new ticket said too much or too little | corrected | — |

Not changed here: with **every set logged**, a refused switch can leave its new draft, which may carry the last logged numbers, for a later save, as Add Set and a bar do on `main`. It loses nothing, and is item 2 of refused saves 01.

### Evidence (round 6)

**Verified**
- Whole Unit plan: 825/825 and 878/878, exit 0 (`/tmp/wt-gym03-u12-A.xcresult`, `-B`).
- `PlatesPerSide` 10/10; `Barbell`, `LivePrefill` 5/5, exit 0 (`/tmp/wt-gym03-ui8-1.xcresult`, `-2`).
- iOS 27.2, round 5's code `3c490d1c`: GitHub's run 51698606140, success, 1702 tests.

**Not verified**
- iOS 27.2 for this round: GitHub's run on the round's commit. The other paths a store can refuse (refused saves 01). A real phone.

**Known flaky:** none seen since the receipt test was changed.

## Codex round 6 (`reviews/codex-review-03f.md`): **clear**

Reviewed at `17c3e837`, 432 real refusals of the switch among its checks. Two notes that do not block, both recorded in [refused saves 01](../../refused-saves/issues/01-a-refused-save-changes-nothing.md):
cardio alerts that repeat while the store keeps refusing (typing and Add Set do it on `main` too; the switch now as well), and the draft of a refused Add Set can carry numbers (wording corrected above).

**Final evidence, code `17c3e837` (later commits: records only)**

**Verified**
- Here, iOS 27.3: whole Unit plan 825/825 and 878/878 (`/tmp/wt-gym03-u12-A.xcresult`, `-B`); `PlatesPerSide` 10/10, `Barbell` and `LivePrefill` 5/5 (`/tmp/wt-gym03-ui8-1.xcresult`, `-2`).
  On round 4's and 5's code: `GreyPrefill`, `CoreLoop`, `FloodlightFinish`, `FoldCard`, `FloodlightLive`, `TemplateMachines`, `DumbbellCounterpart`, `HistoryEditFlows`, all passed.
- GitHub, iOS 27.2: run 51702341789, success, 1703 tests. Codex: unit 749/749, `PlatesPerSide` 10/10.

**Not verified:** a real phone; VoiceOver by ear; the Lock Screen on a phone.

**Known flaky:** none seen since the receipt test was changed.
