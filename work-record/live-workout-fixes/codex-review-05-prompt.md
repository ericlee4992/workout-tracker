# Codex review 05 (round 1) — fold an exercise card during a workout

You are the independent reviewer (T6). Claude (Mac-fable) implemented. Repository:
`/Users/ericlee06/.paseo/worktrees/1qmeipq9/fold-exercise-card`, branch `ericlee4992/fold-exercise-card`.
**Diff range: `dfd138b0..HEAD`.** `a77d462e` added a throwaway prototype and `411a7be6` removes it (kept at tag
`design/fold-card-prototype`) and holds the feature, so the net diff has no prototype code; `captures/05-prototype/`
stays as the record of what the user was shown. The commit after it holds STATE and this brief.

## Read first

- `AGENTS.md` — the self-check list, especially *state that leaks or is lost*, *the wrong record*, *screens* and
  *claims*.
- The ticket: `work-record/live-workout-fixes/issues/05-fold-exercise-card.md` (the request, the user's picks, why
  auto-fold changed, Built, the evidence block).
- `docs/DECISIONS.md` D94 (new); D48 (supersets), D90 (Done on the Lock Screen), D91 (My settings), tester-feedback
  05's `isLive` guard. `docs/SPEC.md` "Folding a card".
- No stored-format change is claimed: check that no model, schema or export field changed.

## Review questions

1. **The auto-fold rule** (`WorkoutTracker/Domain/CardFolds.swift`, `noteCompleted`, `settledEntryIDs`). D94: when a
   set is completed, every *other* finished card folds; the card logged in never folds itself; a finished card the
   user reopened stays open until a set is logged in it again. Is there a sequence where a card folds under the user
   while they work in it, refolds a card they reopened, or never folds a finished one? Consider: un-checking and
   re-checking a set, Add Set on a finished card, deleting a set or an exercise, a superset pair alternating (D48),
   drop and warmup sets, a set completed in a card that is itself folded (possible only from the Lock Screen), an
   exercise with no sets.
2. **Whose folds** (`CardFolds.adopt` / `end`, `WorkoutHeartRateCoordinator.cardFolds`, `releaseAlarm`). Can one
   workout's folds reach another workout (finish and start new, the "finish it and start new" recovery, cancel, a
   workout whose runtime never attached so `end` returns early)? Are stale entry IDs ever harmful? Is anything
   written to the store, an export, the Watch or the Live Activity?
3. **The card** (`WorkoutTracker/Features/ActiveWorkout/ExerciseEntryCard.swift`). The sheets and the My settings
   `.task` moved from `card` to a `Group` over both forms: does a live entry lose `@State` or an open sheet when the
   card folds or unfolds (including a fold caused by the Lock Screen's Done while a sheet is open)? Does the
   tester-feedback 05 guard still cover every read (`foldedCard`, `FoldedCardSummary(entry:)`, `supersetLabel`) for a
   deleted+saved entry? Does `FoldedCardSummary` ever count another entry's sets or name the wrong card as holding
   the next set?
4. **Values in edit.** Folding removes the set rows while a field may be focused (the chevron; a fold caused by a
   set logged elsewhere). `LiveSetRow` commits on a focus change; no commit on disappear was added because
   `FoldCardUITests.testATypedValueSurvivesFoldingWhileItsFieldIsInEdit` passed without one. Is a typed weight or
   reps value lost in any path (the reps field, bar mode, a fold from the Lock Screen while the app is in front)?
5. **Accessibility and layout.** The folded card is one button (label: name and superset position; value "Folded,
   …"; hint) and the chevron is "Fold"; `ActiveWorkoutView.announceFold` posts an announcement. Is the folded/unfolded
   state announced and discoverable; is anything unreachable while folded that must be reachable (the chart and "⋯"
   need an unfold first — D94 says so)? At accessibility sizes the three title buttons now sit under the name: check
   the captures in `work-record/live-workout-fixes/captures/05/` for truncation, and Reduce Motion
   (`withAnimation(nil)`).
6. **The Lock Screen path** (`WorkoutActivityCommands.performLogSet`). `noteCompleted` runs after the completion is
   saved and before the rest: can it run for a set that was rolled back, or change what the card or the Watch gets?
7. **Tests and claims.** Do `CardFoldsTests`, `doneFoldsTheFinishedCardTheUserMovedOnFrom` and `FoldCardUITests` guard
   the rule and the acceptance list (logging, rest, supersets, reorder, delete, Lock Screen, Finish with cards
   folded)? `FoldCardUITests` scrolls by a drag in the gutter and finds the next open set by its state (the List is
   lazy): is that robust? Do D94, SPEC, README and the ticket say more than the code does?

## What to run

- Build, and the affected unit tests yourself: `WorkoutTrackerTests/CardFoldsTests`,
  `WorkoutTrackerTests/WorkoutActivityContentTests`, `WorkoutTrackerTests/DeletedEntryCardTests` (or the Unit plan).
- UI (round 1): `FoldCardUITests`, `CoreLoopUITests`, `FloodlightLiveUITests`, `MySettingsUITests`,
  `FloodlightFinishUITests` with `-testPlan Workout`, 2 parallel workers; rerun a failure alone, serially, before
  calling it one.
- Your simulator: **WT-Redesign-2** (`EB4328A1-87BD-4850-A3B2-A6E604701F1C`), `-derivedDataPath /tmp/wt-lw05-codex`.
  Leave WT-Floodlight and WT-iPhone27 alone.
- The author's evidence, to inspect (git-ignored, local): `build/results/lw05-unitplan.xcresult` (1382/1382, exit
  0), `build/results/lw05-workout.xcresult` (100/104 with 2 workers, exit 65),
  `build/results/lw05-workout-rerun.xcresult` (those 4 serially, 4/4, exit 0), `build/results/lw05-fold-ui.xcresult`
  (9/9, exit 0, run after the reorder test was added).

## Rules

Modify nothing except your report. No phone, Apple account, backups, deploys or desktop control. Do not start a run
while another heavy build or test is going on this Mac.

## Report

Write `work-record/live-workout-fixes/codex-review-05.md`: numbered findings, each with a severity P0–P3, file:line,
the failure scenario and a suggested fix. Then what you ran, with counts and exit codes. The last line must be exactly
`Verdict: clear` or `Verdict: not clear`. Then reply in the task's thread mentioning the implementer.
