# 02 — Start folded; finishing one opens the next

Type: feature
Status: done — Codex round 5 clear 2026-12-20, merged into `main` from `ericlee4992/machine-02-fold-at-start`; in build 24 (2026-12-21); a phone check is open ([overnight rules](../overnight.md))
Driver: Orca
Reviewer session: Codex terminal `term_881d4a0b-cd31-4274-ad51-4dbc03025af4` (all six tickets)
Implementer: Claude; Reviewer: Codex.
Spec: [machine updates](../spec.md)

## What changes (amends D94)

- A workout that **starts with two or more exercises** (a template, Repeat, an AI routine) opens with the first one open and
  the rest folded.
- **Finishing an exercise** (its last set done) opens the next unfinished one and scrolls to it. This reopens D94's "no card
  unfolds by itself".
- Everything else in D94 stands: a finished card folds when a set is logged in another exercise, never under the user's
  finger; a card the user folded or opened by hand is respected; folds are kept through minimise and never stored.

## To settle while building

- A superset moves between its exercises set by set, so its cards open together.
- An exercise added during the workout opens; the others stay as they are.
- Done on the Lock Screen follows the same rule.
- After the app is closed mid-workout, folds are forgotten (D94): the card holding the next set opens, the rest fold.

## Care

A folded card's rows are rebuilt on opening: values the user typed or cleared must survive (`editedSetIDs`), and so must a
failed save.

## Done when

Unit tests on `CardFolds` for each rule above; UI tests for a template start and for finishing a card; captures at both text
sizes; Codex clear.

## Notes from ticket 01

- Add Exercise opens on Machines at a gym (D99): a UI test that adds an exercise there calls `app.showAddExerciseList()` first
  (`LiveWorkoutHelpers`); without a gym it opens on Exercises.
- `FloodlightLiveUITests` passed on iOS 27.3 before any change, so its captures are a sound baseline for the folds.

## Built (2026-12-20)

Recorded as [D100](../../../docs/DECISIONS.md#december-20--a-workout-opens-on-one-card) (amends D94).

- **`CardFolds.begin`** makes the opening folds once per workout while the app runs; the screen calls it in `onAppear`, and a Done on
  the Lock Screen after a cold launch makes them itself.
- **`CardFolds.noteCompleted`** still folds the other finished cards, and now opens the next one. Both callers (the row's check and
  Done) go through it, after the set is saved.
- **The scroll** waits on the runtime (`revealEntryID`) until the list is on screen, so a card opened from the Lock Screen or while
  minimised is scrolled to on return. It moves the list no further than needed: the set just logged stays in view when both fit.
- **Lock Screen:** last time's values are written by the set rows, and a folded card has none, so the card would have lost its Done at
  every new exercise. Done now fills the next card's empty drafts by the same rules (`PerformanceHistory.prefillDrafts`).

### Decisions made while building

The first two were put to Fable, as the overnight rules ask for hard product choices.

- **Its turn opens a card the user folded.** "Respected" holds otherwise: nothing the user opened is closed, and a skipped card comes
  up only after every card below it is done.
- **An exercise added by hand moves nobody on.** It starts with one set, so logging it is always "its last set done"; moving on would
  take Add Set away each time. The same goes for a set beyond the plan once the next card is open. Such a workout reopened after the
  app was closed keeps D94's behaviour: the "Next" tag, one tap.
- A planned exercise continued in a new card (a machine, preset or dumbbell change after a logged set) still counts as planned: the rest
  of its targets go with it (`WorkoutSession.split`; the old card keeps its own).
- With nothing left to do after a relaunch, the card last logged in opens.
- A set logged from the Lock Screen in a folded card opens that card.

### Tests whose expectation changed (new behaviour, not a weaker check)

- `FoldCardUITests`: "cards start open" → the card with the next set is open, the others folded; a finished card's last set opens the
  incline press; two tests open the incline press first. `LivePrefillUITests`, `NoMachineNotesUITests`: open their card first
  (`openCard`).
- `CardFoldsTests`: `noteCompleted` returns what it folded and what it opened; the old checks read the folded part.
  `anUnfinishedCardNeverFoldsItself` makes the screen's opening folds first.

- `MachineRowOrderUITests`: opens the shoulder press first. `FloodlightSystemUITests.testRealLiveActivityDoneLogsTheSet`: after Done on the
  chest press's last set the app has scrolled to the next card, so the test checks that card is open, filled and on screen, then scrolls up
  for the same "3 sets done".

### Screens

[captures/02](../captures/02/): a template start (`start-*`) and the moment after the first exercise's last set (`next-*`), light and
dark, default and AccessibilityL. The folded card itself is D94's, unchanged.

## Evidence

Scope (DEVELOPMENT → Verification scope): the card every workout is logged on, so the Unit plan, the whole Workout plan, and the classes
outside it that start a workout from a template (TodayUpNext, FloodlightWorkoutTab, HistoryTemplate, 2 of AskAI). WT-Floodlight, iOS 27.3,
results in `/tmp/machine-updates/runs/`. The app code did not change after `t02-unit`; later commits touch tests and docs.

```
Verified: Unit plan — 1474/1474, exit 0, t02-unit.xcresult
Verified: the UI scope above — 139/149 in t02-ui.xcresult (exit 65, two workers). The 10 failures:
  7 MachineRowOrder (it needed its card opened first; test corrected) and the live chart capture at AccessibilityL — 9/11 in t02-ui-b.xcresult, run alone
    (exit 65: the two below)
  2 FloodlightSystem, the real Lock Screen card — DoneLogsTheSet (test corrected, see above) 3/3, exit 0, t02-done1…3.xcresult;
    EndsWhenTheWorkoutIsCancelled 2/2, exit 0, t02-cancel1…2.xcresult, the simulator restarted before each run
Not verified: the Lock Screen and the scroll on a real phone; VoiceOver by ear
Known flaky: the two FloodlightSystem tests — on iOS 27.3 XCTest sometimes waits 60 s at a time for the Lock Screen's animations, and the sample's
  two-minute rest runs out. Unchanged `main` does the same (5 of 11 runs there failed so: t02-base-sys, t02-sys-base3, t02-ab-base1…3). Recorded in deferred work
```

### Codex round 1 — not clear (2 × P1, 4 × P2, 2 × P3)

[Report](../reviews/codex-review-02.md), on `c0f6e6e3`. All eight accepted and fixed:

1. **P1, Done (or a rebuilt row) put last time's bar back over the one the user picked.** The fill takes only drafts that hold nothing: no
   value, no bar, never edited. A row rebuilt over values it already inherited changes nothing (older than this ticket, but every fold
   rebuilds rows). Test: `doneKeepsTheBarChosenOnTheNextCard` (another bar, and none).
2. **P1, one machine's numbers could be logged on another.** Older than this ticket: choosing other equipment before the first logged set
   dropped only the bar. It now empties inherited values too, as a preset change does; typed ones stay. Tests:
   `changingTheMachineDropsTheOtherMachinesNumbers`, `switchingTheMachineAfterTheFillOffersNoDone`.
3. **P2, "planned" was guessed from the card above.** The split itself now hands the rest of the targets to the new card, in the field
   templates already use (stored format unchanged). Tests: `aPlannedExerciseAddedAgainByHandMovesNobodyOn`,
   `aContinuationKeepsItsPlanWhereverItIs` (dragged; source deleted), `aSwitchToTheDumbbellExerciseKeepsThePlan`,
   `aContinuationBegunAfterThePlanIsDoneHasNone`.
4. **P2, a fill that failed halfway left the first set filled.** One save for all of them. Test: `aFailedFillOfTheNextCardKeepsTheLoggedSet`,
   now with two drafts and a read from a second context.
5. **P2, a failed finish lost the folds and the cleared fields.** The runtime no longer clears them when it ends; another workout replaces
   them. Test: `endingTheRuntimeKeepsTheFoldsForAFinishThatFails`.
6. **P2, a first Done with no screen left the open card below the screen.** The opening folds ask for the scroll in both paths. Test:
   `aSetLoggedBeforeAnyScreenLeavesItsCardToBeScrolledTo`.
7. **P3, a scroll to a card folded again meanwhile.** Folding it cancels the scroll, and the screen checks again before scrolling. Test:
   `foldingTheOpenedCardCancelsItsScroll`.
8. **P3, a lost assertion** in `FoldCardUITests`: the finished card is again checked to be open, after scrolling back to it.

Also from its notes: the history is read only when a draft can be filled. With fixes 1, 2 and 5 switched off, their tests fail
(`t02-mut.xcresult`).

## Evidence, round 2

The whole chosen scope again, on `3a2ee3c8`'s app code:

```
Verified: Unit plan — 1482/1482, exit 0, t02-unit2.xcresult
Verified: the Workout plan's classes, TodayUpNext, FloodlightWorkoutTab, HistoryTemplate, 2 of AskAI — 146/147 in t02-ui2.xcresult
  (exit 65, two workers); the one failure, FloodlightFinishUITests.testCaptureReceiptLightAccessibility, passes with its class run alone: 8/8, exit 0,
  t02-finish.xcresult
Verified: the two real Lock Screen card tests, the simulator restarted before each — 1/1 and 1/1, exit 0, t02-r2done1, t02-r2cancel1.xcresult
Not verified: the Lock Screen and the scroll on a real phone; VoiceOver by ear; a real store failure
Known flaky: the two Lock Screen card tests (round 1's note), and that receipt capture under parallel load; both in deferred work
```

### Codex round 2 — not clear (2 × P1, 2 × P2, 1 × P3)

[Report](../reviews/codex-review-02b.md), on `3a2ee3c8`: round 1's findings 4–8 resolved, 1–3 narrowed to new cases. All five accepted and fixed:

1. **P1, a picked bar and an inherited one were still confused.** The runtime remembers the bars (or none) the user picked, for the
   equipment they were picked on (`CardFolds.noteBarChosen`); the rows and the Lock Screen's fill keep those and leave a set empty when the
   bar cannot carry last time's total. A row counts as merely rebuilt only while its set, type and equipment are the ones last read. Tests:
   `theFillKeepsAPickedBar`, `equalNumbersWithAnotherBarFollowTheSetType`, `aPickedBarIsRememberedForItsEquipment`.
2. **P1, tapping a field and leaving it made last time's number a typed one**, which a change of machine then kept. A field left unchanged
   and unedited is no longer saved. Tests: `onlyAnEditedFieldIsCommitted`, `LivePrefillUITests.testAFieldOnlyLookedAtIsEmptiedByAnotherMachine`
   (fails with the fix switched off). D100 and SPEC now say that an edited set is kept whole.
3. **P2, the targets left over after a split were the wrong ones** for sets logged out of order, and a bonus set got one. Each draft takes
   the target of its own place. Tests: `aSplitKeepsEachDraftsOwnTarget`, `aBonusSetMovedToAnotherGripDoesNotScrollAway`.
4. **P2, a failed equipment change stayed half done in memory.** It is put back, as a preset change is, and the Equipment sheet stays open with
   "Couldn't Save — The equipment wasn't changed. Try again." (new wording). Test: `aFailedMachineChangePutsEverythingBack`.
5. **P3, the evidence named a class that had not run** (MachineDeletion): my script's edit had not taken, and I reported the script instead of the result.
   Corrected above; the classes below are read from the result file.

## Evidence, round 3

The Unit plan, and the classes most about filling, editing and logging set rows, equipment, bars, presets and folds. (The sentence here first said the other classes
do not reach what changed; some do — HeartRate, WorkoutName and Cardio log sets — so they were run on the merged code, *Evidence, final*.)

```
Verified: Unit plan — 1489/1489, exit 0, t02-unit3.xcresult
Verified: CoreLoop 9, FloodlightLive 27, FoldCard 15, ExercisePreset 4, MachineLink 7, MachineRowOrder 8, NoMachineNotes 7, Barbell 2, HistoryTemplate 3,
  LivePrefill 2, DumbbellCounterpart 1, MachineDeletion 2 — 87/87, exit 0, t02-ui3.xcresult
Verified: FloodlightSystem testRealLiveActivityDoneLogsTheSet, the simulator restarted before it — 1/1, exit 0, t02-r3done1.xcresult
Not verified: the Lock Screen and the scroll on a real phone; VoiceOver by ear; a real store failure, and the Equipment sheet's alert on screen
Known flaky: as in round 2
```

### Codex round 3 — not clear (1 × P1, 3 × P2)

[Report](../reviews/codex-review-02c.md), on `9eae5a0d`: the folding, split, save and scroll fixes hold; four more cases of the picked bar and the unchanged field.
All accepted and fixed:

1. **P1, a set changed to a type whose history the picked bar cannot carry kept the old type's numbers**, ready to log. It is emptied now (the bar and typed
   numbers stay), and the row shows it. Test: `aHistoryThePickedBarCannotCarryEmptiesTheSet` (too light; another unit). Left as it was: a type with no
   history at all keeps the numbers, with "—" beside them.
2. **P2, Add Set copied a picked bar without the pick.** Test: `anAddedSetKeepsThePickedBar` (a bar; none).
3. **P2, back on an earlier machine, an old pick came alive as "no bar".** The pick now remembers the bar itself. Test:
   `comingBackToAMachineDoesNotMakeNoBarThePick`.
4. **P2, a field only looked at could still be rewritten rounded** after the row's other field was edited (50.25 kg became 50.26). Only typing in that field, in that
   visit, counts. Test: `aRoundedFieldLeftAloneKeepsTheExactWeight`.

D100 now says how long a picked bar is remembered.

## Evidence, round 4

```
Verified: Unit plan — 1493/1493, exit 0, t02-r4-a.xcresult
Verified: the same twelve UI classes as round 3 — 87/87, exit 0, t02-ui4.xcresult
Verified: FloodlightSystem testRealLiveActivityDoneLogsTheSet, the simulator restarted before it — 1/1, exit 0, t02-r4done1.xcresult
Not verified, known flaky: as in round 3
```

### Codex round 4 — not clear (1 × P2)

[Report](../reviews/codex-review-02d.md), on `fff3a819`: round 3's four fixes hold; the "no history keeps the numbers" choice kept, as older behaviour.

1. **P2, new in this ticket: a 15 lb bar inherited from history counted as the 15 kg bar picked earlier**, so a working set could be emptied. The pick now
   remembers the bar with its unit. Test: `anInheritedPoundBarIsNotThePickedKilogramBar` (fails without the fix, `t02-mut5.xcresult`).

## Evidence, round 5

```
Verified: Unit plan — 1494/1494, exit 0, t02-r5-unit.xcresult
Verified: LivePrefill, Barbell, FoldCard — 19/19, exit 0, t02-ui5.xcresult (the fix is one comparison in CardFolds; round 4's 87/87 covers the rest)
Not verified, known flaky: as in round 3
```

## Evidence, final

The rest of the chosen scope, on `5199aee8` (the merged code; with round 4's twelve classes and round 5's three, every class of the scope has passed on
the final app code):

```
Verified: FloodlightFinish 8, Cardio 9, FloodlightCardio 9, HeartRate 5, HeartRateSummary 3, WorkoutName 2, LiveRecent 1, FloodlightSystem 5 (all but the two
  real Lock Screen card tests), TodayUpNext 9, FloodlightWorkoutTab 10, 2 of AskAI — 63/63, exit 0, t02-final-ui.xcresult
Verified: FloodlightSystem testRealLiveActivityEndsWhenTheWorkoutIsCancelled, the simulator restarted before it — 1/1, exit 0, t02-finalcancel1.xcresult
Verified: GitHub's Tests run on main — run 50677765206, green
Not verified: the Lock Screen and the scroll on a real phone; VoiceOver by ear; a real store failure, and the Equipment sheet's alert on screen
Known flaky: the two real Lock Screen card tests on iOS 27.3, and the receipt capture under parallel load (deferred work)
```

### Codex round 5 — clear

[Report](../reviews/codex-review-02e.md), on `76062cf8`: round 4's finding resolved, nothing new; its own build and 285 unit tests passed, and it inspected the UI results.

## Handoff

Nothing left to build. Open: the phone check under *Not verified* (also in [deferred work](../../deferred-work.md)), and the wording "Couldn't Save — The
equipment wasn't changed. Try again." for the user to look at. Known limit, recorded in D100: after the app is closed, a picked bar is kept only while last
time's numbers are still the ones in the set. The next ticket is [03](03-cleaner-pages.md), with notes from this one at its end.
