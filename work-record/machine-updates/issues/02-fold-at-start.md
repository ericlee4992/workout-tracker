# 02 — Start folded; finishing one opens the next

Type: feature
Status: ready-for-agent — the user's go 2026-12-20 ([overnight rules](../overnight.md))
Driver: Orca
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
