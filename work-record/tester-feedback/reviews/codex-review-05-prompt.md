# Codex review 05 (round 1) — crash after completing a set (TestFlight, build 10)

You are the independent reviewer (T6). Claude implemented. Repository:
`/Users/ericlee06/.paseo/worktrees/1qmeipq9/set-complete-crash`, branch `ericlee4992/set-complete-crash`.
**Diff range: `4b14df26..HEAD`**. `d4cf8c5a` is the fix and its tests; the commit after it holds the records. The
research before it (`48c743f5..4b14df26`) is records only. Review its conclusions too (question 1).

## Read first

- `AGENTS.md` — the self-check list, especially *state that leaks or is lost*, *errors read as absence*, *screens*
  and *claims*.
- The ticket: `work-record/tester-feedback/issues/05-set-complete-crash.md` (the report, Findings with the probe
  table, the user's answers, Fix).
- The crash: `build/captures/tf05/testflight-crash-build10.ips` (git-ignored, local). The simulator repros are
  `build/captures/tf05/sim-repro-*.ips`, and the scratch probes are in `build/captures/tf05/probes/` (not compiled
  into the targets).
- No decision changes. No stored-format change: no model, schema or export field was touched.

## Review questions

1. **Root cause.** Do the findings hold? The claimed mechanism: once a delete is saved, `isDeleted` is false and
   `modelContext` is nil. A List row still redraws its `ExerciseEntryCard` once and reads the unloaded
   `plannedRepsBySet`, and SwiftData traps. Is anything on build 10's (`e48ca60`) set-completion path missed that
   could delete, detach or roll back an entry? Is "Finish / Delete Exercise / Cancel" the complete list of deleters
   while the workout screen is up?
2. **The guard** (`WorkoutTracker/Features/ActiveWorkout/ExerciseEntryCard.swift` `body`/`card`). Can the card still
   read a dead entry anywhere before the `isLive` check, or from a `.task`, `.sheet` or closure that outlives the
   row (Delete Exercise's menu action, `chooseBar`, `choose(_:)`, the My settings sheet's save)? Does wrapping the
   body in `if/else` lose `@State` (`showingRestSettings`, `showingBarPicker`, `showingMySettings`,
   `mySettingsUsedBefore`) or reset an open sheet for a **live** entry?
3. **`isDeleted` → `isLive` in `ActiveWorkoutView`.** The claim is "identical before a save; differs only for a
   saved delete". Check each changed site, especially `stopHeartRate` (`end` vs `endAny`), `reportFinished`'s
   `saved`, `pushActivityState`/`reopenActivity`, the rename refusal (`renameRefused`), `refreshBadges`,
   `reconcileFreshBest` and `entries` feeding `nextSet`/`nextLabel`/the header counts. Could a finished workout, or one
   whose cancel failed, now be read as not live and lose its Live Activity, rest or summary?
4. **Moving `isLive` out of food** (`Domain/ModelLiveness.swift`, `FoodLog.swift`, `FoodSaving.swift`). Is the
   behaviour identical for the food callers (N5 undo, saved-food links)? Is a public `PersistentModel` extension
   named `isLive` likely to collide with anything?
5. **The tests** (`WorkoutTrackerTests/DeletedEntryCardTests.swift`). Do they guard the regression? They trapped
   before the fix (red logs) and pass after. Are they robust: a 1.5 s settle, a window on the test host's scene,
   `.serialized`, on-disk temp stores removed? Could they pass without the fix, e.g. if the List never redraws the
   row? Is a case missing, such as Delete Exercise on the **last** row or the template-drift resolution?
6. **Out of scope, but say so if wrong:** `LiveSetRow` still checks `set.isDeleted` only, and `MachinePickerSheet`
   holds an entry. Should either be in this fix?

## What to run

- Build and the affected unit tests yourself: `WorkoutTrackerTests/DeletedEntryCardTests` and the food suites that
  touch `FoodLog`/`FoodSaving` (your choice), or the Unit plan whole.
- UI (round 1): the ticket's focused classes on your simulator — `AAAWarmUpUITests`, `CoreLoopUITests`,
  `FloodlightFinishUITests`, `FloodlightLiveUITests`, `MySettingsUITests` with `-testPlan Workout`, 2 parallel
  workers.
- Your simulator: **WT-Redesign-2** (`EB4328A1-87BD-4850-A3B2-A6E604701F1C`), `-derivedDataPath
  /tmp/wt-tf05-codex`. Leave WT-Floodlight and WT-iPhone27 alone.
- The author's evidence, to inspect: `build/results/tf05-green.xcresult` (5/5), `build/results/tf05-unit.xcresult`
  (Unit 1350/1350, exit 0), `build/results/tf05-ui.xcresult` (44/47 with 2 workers, exit 65; the 3 failures pass serially, 3/3 exit 0, `build/results/tf05-ui-rerun.xcresult` — see the ticket's evidence), the red runs
  `build/captures/tf05/red-*.log`.

## Rules

Modify nothing except your report. No phone, Apple account, backups, deploys or desktop control. Do not start a run
while another heavy build or test is going on this Mac.

## Report

Write `work-record/tester-feedback/codex-review-05.md`: numbered findings, each with a severity P0–P3, file:line, the
failure scenario and a suggested fix. Then what you ran, with counts and exit codes. The last line must be exactly
`Verdict: clear` or `Verdict: not clear`.
