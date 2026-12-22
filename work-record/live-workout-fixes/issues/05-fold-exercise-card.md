# 05 — Fold an exercise card during a workout

Status: **done — merged into `main` 2026-11-30 (Codex clear, round 4)** — UI-first; Claude implements, Codex reviews (T6).
Type: task
Driver: Buzz
Implementer: Mac-fable (Buzz). Reviewer: Mac-astra (Buzz), one reviewer for every round.
Worktree: `~/.paseo/worktrees/1qmeipq9/fold-exercise-card` (Paseo workspace `wks_10625ef00070d565`), branch
`ericlee4992/fold-exercise-card` off `origin/main` `dfd138b0`.

## The user's request (2026-11-30)

> being able to fold the exercise card during a workout. Right now, the exercise card takes up a lot of space during a
> workout, so you have to scroll down a lot when there are a lot of exercises, right? Maybe there can be an option to
> fold the exercise card, so that when you're perhaps done with the exercise or not working on it, you can just fold
> it and it just shows the name or something like that.

## Today (verify)

- The live workout list is `WorkoutTracker/Features/ActiveWorkout/ActiveWorkoutView.swift`; each exercise is an
  `ExerciseEntryCard` (`ExerciseEntryCard.swift`). Nothing folds today. Read the superset grouping (D48), the
  "Next · <exercise>" logic, the rest timer and the Lock Screen / Live Activity path (live-workout 04, D90), the
  machine line and My settings (D91), and tester-feedback 05's `isLive` guard before choosing where folding lives.

## Questions for the prototype (the user picks)

UI-first: build a throwaway prototype and show the user real Default and AccessibilityL captures in the task's Buzz
thread before wiring. Options to show, for example:
- **What a folded card shows:** name only; name + "3/4 sets" progress; name + last completed set.
- **How to fold/unfold:** tap the card header; a chevron button; the card's "⋯" menu; auto-fold when every set is
  done (with a way to reopen).
- **Extras worth asking about:** "Fold all / Unfold all"; whether a folded card unfolds by itself when it becomes the
  next exercise (rest ends, Live Activity "Done", a superset member).
- **Is the fold remembered** — only while this screen is open, for the rest of this workout (e.g. across app
  relaunch), or not at all? Prefer view state unless the user wants persistence; persisting is a stored-format change
  (Gate S) and needs a decision.

Record the user's choices as a new D-number.

## Acceptance

- During a workout an exercise card can be folded to the agreed compact form and unfolded again; logging, rest,
  supersets, reorder/delete, the Lock Screen path and Finish work the same with cards folded.
- VoiceOver names the control and announces folded/unfolded; AccessibilityL stacks without truncation; Reduce Motion
  respected.
- Unit tests for any logic (e.g. folded-card summary text, auto-unfold rules); a UI test for fold/unfold and logging
  after unfolding; the existing Workout UI classes pass (scope per DEVELOPMENT → Verification scope).
- Codex review clear (`review-round` skill via Mac-astra in the thread; reports
  `work-record/live-workout-fixes/reviews/codex-review-05*.md`). README if the workout screen description changes.

## Comments

### 2026-11-30 — prototype (UI-first), waiting for the user

Throwaway, in the app, folds in memory only (no stored-format change):
`WorkoutTracker/Features/ActiveWorkout/FoldCardPrototype.swift` behind
`-uiTestReset -uiTestDesignSample -uiTestDesignLive -uiTestDesignGyms -foldCardPrototype` (options in the file's
header; a yellow switcher on the workout screen for a tappable run). Hooks, each marked `PROTOTYPE (live-workout 05)`
and a no-op without the flag: `ExerciseEntryCard` (folded card, chevron button, name-row tap, "⋯" Fold),
`ActiveWorkoutView` (Fold all row, auto-fold, switcher), `WorkoutTrackerApp` (sample). Build exit 0 (WT-iPhone27,
`build/dd-fold`). Sample: Seated Chest Press 3/3 done, Incline Chest Press 1/3 (holds the next set), Machine Shoulder
Press + Lateral Raise a superset, Triceps Pushdown untouched.

Shown (captures in [`../captures/05-prototype/`](../captures/05-prototype/), light default/AccessibilityL, two dark;
`sheet-1…3` are the contact sheets):
- **Folded card** — A name only; B name + "Done · 3 sets" / "1 of 3 sets" / "3 sets", a "Next" tag on the card
  holding the next set; C = B + the last completed set. The superset letter stays. The whole folded card unfolds.
- **Fold control** — 1 a chevron button beside the chart and "⋯" (at AccessibilityL three buttons squeeze the name
  to one word per line); 2 tapping the name row, with a small chevron after the name; 3 "Fold" in the "⋯" menu (no
  capture: the card looks as today).
- **Fold all / Unfold all** — a row above the first card. **Auto-fold** (switcher): a card folds when its last set is
  completed.

Found: with all five folded, the whole Push Day fits one screen at the default size. Plain view state would lose the
folds on minimise (the cover is dismissed); holding them on the RootView-owned workout runtime keeps them through
minimise and resume with no stored-format change; across an app relaunch needs a stored field (Gate S).

Recommended to the user: B; control 2 (name row) plus "⋯" Fold; Fold all; auto-fold on the last set; a folded card
does not unfold by itself (the "Next" tag marks it); remembered for this workout while the app runs (runtime, no
stored-format change). Not decided: waiting for the user. The real build must remove the prototype (`rg
FoldCardPrototype` empty) and keep the card's sheets reachable while folded.

### 2026-11-30 — the user's pick

In the task's thread: folded card **B** (name + sets done, "Next" tag); **chevron button**; Fold all **no**;
auto-fold **yes**; a folded card that becomes next **stays folded**; remembered **b** (this workout while the app
runs, through minimise; not stored). Recorded as **D94**.

**Auto-fold changed after the first build.** Built as "fold when the card's last set is done", the Workout plan
failed 9 tests (CoreLoop, FloodlightLive, Barbell, ExercisePreset): an exercise added mid-workout has one set, so
logging it folded the card at once and hid Add Set and the row just logged. Asked the user: A — fold a finished card
when a set is logged in another exercise; B — auto-fold only planned exercises; C — as picked. The user: **A**.

### 2026-11-30 — built

Prototype removed (kept at tag `design/fold-card-prototype`, `a77d462e`; `rg FoldCardPrototype WorkoutTracker` finds
nothing).

- `Domain/CardFolds.swift` — `CardFolds` (the folded entry IDs of one workout; `noteCompleted(_:)` is the auto-fold:
  every *other* finished card folds, the card logged in never does, a card reopened by hand stays open until a set
  is logged in it again) and `FoldedCardSummary` ("Done · 3 sets" / "1 of 3 sets" / "3 sets" / "No sets", `holdsNext`,
  VoiceOver's value).
- `WorkoutHeartRateCoordinator.cardFolds` — on the workout's runtime (survives minimise), cleared in `releaseAlarm`
  with the workout; never stored. **No stored-format change** (no model, schema or export field).
- `ExerciseEntryCard` — `isFolded` / `setFolded`; the folded card (one VoiceOver button: the name and superset
  position, value "Folded, …", hint); the "Fold" chevron beside the chart and "⋯"; at accessibility sizes the three
  buttons take their own row under the name; the card's sheets and the My settings task moved to a container both
  forms share.
- `ActiveWorkoutView` — passes the fold, animates it (not under Reduce Motion), announces "<name> folded/unfolded".
- `WorkoutActivityCommands.performLogSet` — the Lock Screen's Done runs the same auto-fold.
- Tests: `CardFoldsTests` (11), `WorkoutActivityContentTests.doneFoldsTheFinishedCardTheUserMovedOnFrom`,
  `FoldCardUITests` (9: fold/unfold and minimise, logging after unfolding and the auto-fold, a typed value kept
  through a fold, supersets and delete around a folded card, reorder by dragging a folded card, four captures); the
  class is in the Workout plan (`scripts/test-plans.py`).
- Docs: D94, SPEC (Folding a card), README (the sentence and `docs/readme/live-workout.png`, retaken).
- Captures: [`../captures/05/`](../captures/05/) — open, folded with "Next", folded done; light/dark ×
  default/AccessibilityL; `sheet-light.jpg`, `sheet-dark.jpg`.

Found on the way: a first version of the rule never refolded a card that was reopened and then logged in again (a
unit test and the UI test caught it; fixed, `aCardTheUserReopenedStaysOpenUntilItIsFinishedAgain`). A typed value in
edit when the chevron folds the card is kept without any change to `LiveSetRow` (removing the row ends editing): the
UI test is a guard only.

```
Verified: Unit plan — 1382/1382, exit 0, build/results/lw05-unitplan.xcresult
Verified: Workout plan, 2 workers — 100/104, exit 65, build/results/lw05-workout.xcresult; the 4 failures
  (FloodlightLiveUITests/testTheKeyboardUnitSwitchFollowsTheFocusedWeight, MachineLinkUITests/testCaptureDarkAccessibility,
  MachineLinkUITests/testCaptureLightAccessibility, FloodlightFinishUITests/testCaptureReceiptDarkAccessibility) rerun
  serially — 4/4, exit 0, build/results/lw05-workout-rerun.xcresult
Verified: FoldCardUITests (after adding the reorder test; app source unchanged since the plan runs) — 9/9, exit 0,
  build/results/lw05-fold-ui.xcresult
Not verified: VoiceOver by ear and the Lock Screen's Done on a phone (unit-tested only); the fold's animation and
  Reduce Motion by eye; a workout with many exercises on a phone. The reviewer's session scope in Buzz could not be
  read by the implementer (asked the user in the thread).
Known flaky: the four Workout-plan tests above failed only with 2 parallel workers (load); none is a fold test.
```

### Codex round 1 — not clear (3 findings, all P2)

[Report](../reviews/codex-review-05.md), on `61aa8385`. Its own runs: build exit 0; the three unit suites 48/48; the five UI
classes 53/55 with 2 workers, the 2 failures (the folded-card reorder, the dark AccessibilityL finish receipt) 1/1
each serially.

1. **A fold can restore values the user cleared** (a rebuilt row has no memory of the edit, and a cleared draft is
   nil in the store like an untouched one). Fix: the runtime remembers the drafts edited in this workout
   (`CardFolds.noteEdited` / `wasEdited`, with the folds' lifetime); `LiveSetRow` notes an edit when the row turns
   dirty and passes `wasEdited` to the prefill and to the preset/equipment refresh. Tests:
   `CardFoldsTests.anEditedDraftIsRememberedForItsWorkoutOnly`, `aClearedDraftIsNotPrefilledAgainOnceItIsKnownEdited`;
   `FoldCardUITests.testClearedFieldsStayClearedThroughAFold`. **Not reproduced on the simulator:** with the fix
   switched off the UI test still passed (the fields read empty after the unfold, `build/lw05b-clear-red.log`), so
   the UI test is a guard and the unit tests carry the rule. Why the rebuilt row did not prefill there is not known.
2. **Logging elsewhere could erase a manual reopen** (a card left the protected set whenever it was seen with an open
   set). Fix: a card leaves it only when a set is logged in that card. Tests:
   `anUnloggedDraftAddedAndDeletedLeavesAReopenedCardOpen` (both orders),
   `aCardTheUserReopenedStaysOpenUntilASetIsLoggedInItAgain`.
3. **The in-app check could fold cards (and start the rest) after a failed save.** Fix:
   `LiveSetRow.toggleCompletion(of:weightText:repsText:session:)` reports `.changed` only for a saved transition, and
   rolls a failed one back (as the Lock Screen's Done does); the row calls `onCompletionChanged` only then. Test:
   `aCheckWhoseSaveFailsReportsNoCompletionAndLeavesTheSetOpen` (injected save error, both directions). Behaviour
   change beyond the fold: a failed save no longer starts the rest either; a not-loggable row (unreachable, the check
   is disabled) no longer calls back.

Test code: the reorder test retries its drag while the order is unchanged (the synthesized long press did not always
pick the row up under two parallel workers — it failed there in round 1's reviewer run and in mine), the launch wait
is 40 s, and the typed-value test waits for the keyboard's scroll to settle before tapping the chevron (a tap aimed
too early landed on the equipment row; 4/4 over four iterations after).

```
Verified: Unit plan — 1386/1386, exit 0, build/results/lw05b-unitplan.xcresult
Verified: Workout plan, 2 workers — 103/106, exit 65, build/results/lw05b-workout.xcresult; the 3 failures:
  FloodlightFinishUITests/testCaptureReceiptDarkAccessibility — 1/1 serially (build/results/lw05b-workout-rerun.xcresult;
  that run's other test did not launch: "Simulator device failed to launch");
  FloodlightCardioUITests/testCardioOnlyPauseStopsTheWorkoutClock — 1/1 serially, exit 0 (build/results/lw05b-cardio-rerun.xcresult);
  FoldCardUITests/testAFoldedCardIsDraggedToReorder — the drag retry above, then in the class run below
Verified: FoldCardUITests after the test-code changes (app source unchanged since the plan runs) — 10/10, exit 0,
  build/results/lw05b-fold-ui.xcresult; the typed-value test alone, 4 iterations — 4/4, exit 0,
  build/results/lw05b-typed-x4.xcresult
Not verified: as round 1's block (VoiceOver by ear, the Lock Screen's Done on a phone, the animation by eye);
  finding 1's failure on a device.
Known flaky (parallel load only, none in fold code): testCaptureReceiptDarkAccessibility,
  testCardioOnlyPauseStopsTheWorkoutClock, testTheKeyboardUnitSwitchFollowsTheFocusedWeight, the two MachineLink
  AccessibilityL captures.
```

### Codex round 2 — not clear (2 × P2, 1 × P3)

[Report](../reviews/codex-review-05b.md), on `14c6c268`. Its own runs: build exit 0; the three unit suites 52/52; the five UI
classes 42/42 with 2 workers. Round 1's findings are confirmed fixed.

1. **P2 — a failed first field save could discard another pending edit** (one catch rolled back everything in the
   shared context). Fix: `LiveSetRow.toggleCompletion(of:…)` saves edits already pending before it touches the row
   (through `session.persist`); if that save fails it returns `.failed` with no rollback, so they stay pending.
   After that boundary a rollback takes only the check's own changes. Test:
   `CardFoldsTests.aCheckDoesNotDiscardAnEditThatWasPendingBeforeIt` (the edit survives the failure and is saved by
   the retry).
2. **P2 — reopening an unfinished card exempted it from auto-fold once finished.** Fix: `CardFolds.setFolded(_:entryID:in:isFinished:)`
   protects a reopened card only if it is finished at that moment (`setFolded(_:entry:in:)` reads it off the entry).
   Test: `aCardReopenedWhileUnfinishedFoldsOnceItIsFinishedAndTheUserMovesOn`.
3. **P3 — the cleared-fields UI test did not lose the row's state.** The reviewer found why round 1's fix-off run
   passed: on an immediate unfold the row kept its own dirty flag; fold, minimise, resume, unfold resets it, and
   without the fix the set refilled to 55 lb × 10. The test now minimises and resumes while folded. Red with the
   runtime's memory switched off (`build/results/lw05c-clear-red.xcresult`: "55" is equal to "55"), green with it
   (`lw05c-clear.xcresult`). This replaces round 1's "not reproduced" note.

```
Verified: Unit plan — 1388/1388, exit 0, build/results/lw05c-unitplan.xcresult (two earlier attempts ended "The test
  runner hung before establishing connection": the simulator had been shut down after the parallel UI run; passed
  once it was booted again)
Verified: FoldCardUITests, CoreLoopUITests, FloodlightLiveUITests, LivePrefillUITests, BarbellUITests, 2 workers —
  41/42, exit 65, build/results/lw05c-ui.xcresult; the failure
  (CoreLoopUITests/testAddSetCarriesForwardTheLastCompletedSet, "Train → Gyms" not reached) — 1/1 serially, exit 0,
  build/results/lw05c-ui-rerun.xcresult
Verified: the cleared-fields UI test red without the fix and green with it — build/results/lw05c-clear-red.xcresult
  (0/1, exit 65), build/results/lw05c-clear.xcresult (1/1, exit 0)
Not verified: as round 1's block (VoiceOver by ear, the Lock Screen's Done on a phone, the animation by eye). The
  whole Workout plan was not rerun for this round (last whole run: round 1's fixes, 103/106).
Known flaky: as above; testAddSetCarriesForwardTheLastCompletedSet under 2 workers.
```

### Codex round 3 — not clear (1 × P3)

[Report](../reviews/codex-review-05c.md), on `fd959773`. Its own runs: build exit 0; the three unit suites 54/54; the five UI
classes 42/42 with 2 workers. Round 2's fixes confirmed (the reviewer repeated its read-only SwiftData probe).

1. **P3 — an earlier auto-fold kept a later unfinished reopen exempt** (the auto-fold's own mark stayed when the
   user reopened the card unfinished). Fix: an unfinished manual reopen removes the card from the protected set
   (`CardFolds.setFolded`, the reviewer's one-line change). Test:
   `CardFoldsTests.anEarlierAutoFoldDoesNotExemptACardReopenedWhileUnfinished` (both of the reviewer's sequences).
   The red run is the reviewer's (its temporary regression, 17/18 on `fd959773`, 18/18 with the change); mine ran
   only with the fix.

```
Verified: Unit plan — 1389/1389, exit 0, build/results/lw05d-unitplan.xcresult (one attempt before it ended "The test
  runner hung before establishing connection"; passed after the app was terminated and the simulator prepared again)
Not verified: UI tests were not rerun for this round (a Domain-only fix: `CardFolds.swift` and its unit test; no UI
  or UI-test code changed since round 3's 42/42). Otherwise as round 1's block.
Known flaky: as above; the unit runner's launch hang on WT-iPhone27 (three times today, each cleared by preparing
  the simulator again).
```

### Codex round 4 — clear

[Report](../reviews/codex-review-05d.md), on `2edccb4b`: no open findings. Its own runs: build exit 0; the three unit suites
55/55; it inspected the author's Unit plan (1389/1389). UI tests were not rerun in round 4 (a Domain-only fix); its
last UI run is round 3's 42/42 on `fd959773`.

**Before the merge:** tools-buzz asks that the reviewer's Buzz session scope be "One session per thread" before the
first round. The implementer could not read that setting (not in the agent's profile or Buzz's readable settings)
and asked the user when round 1 was sent; no answer yet. All four rounds ran with Mac-astra in the task's thread.
The merge waits for the user's answer (or a Paseo-reviewer round if the scope is not per thread).

### 2026-11-30 — merged

The user, asked about the reviewer's session scope: "why does it matter?", then "merge". The scope ("One session per
thread", tools-buzz) was **not confirmed**; accepted because Mac-astra reviewed no other ticket during these rounds
(as far as the task's channel shows) and each finding was reproduced by its own builds and runs, recorded in the four
reports. Fast-forwarded `main` to this branch's tip and pushed. No stored-format change, so no Gate S for this ticket.
Not on a phone yet: it ships in the next build. Left for the user: VoiceOver by ear and the Lock Screen's Done on a
phone; archive the Paseo workspace `wks_10625ef00070d565` (the branch is kept); pull `main` in the home checkout.

### 2026-11-30 — after the merge

Shipped in [0.2.0 (20)](../../release/0.2.0-build-20.md), uploaded 2026-11-30 23:08 EST (not in any group yet). The
home checkout was fast-forwarded to `main`; the Paseo workspace `wks_10625ef00070d565` was archived on the user's go
(the branch is kept; the local `build/results/lw05*.xcresult` evidence went with the worktree, so the counts above
rest on this record, the reviewer's reports and CI). Still for the user: VoiceOver by ear and the Lock Screen's Done
on a phone.
