# 05 — Fold an exercise card during a workout

Status: **prototype shown, waiting for the user's pick** — UI-first; Claude implements, Codex reviews (T6).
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
  `work-record/live-workout-fixes/codex-review-05*.md`). README if the workout screen description changes.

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
