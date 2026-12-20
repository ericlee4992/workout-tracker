# 02 — Start folded; finishing one opens the next

Type: feature
Status: in review — built 2026-12-20 on `ericlee4992/machine-02-fold-at-start` ([overnight rules](../overnight.md))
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
- A planned exercise continued in a new card (a machine, preset or dumbbell change after a logged set) still counts as planned.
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
