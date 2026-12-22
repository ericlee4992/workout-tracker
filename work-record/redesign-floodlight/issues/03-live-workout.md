# 03 — Floodlight: the live lifting workout and its sheets

Type: feature (part of [01](01-implement-redesign.md))
Status: resolved — Codex clear after 3 rounds (codex-review-03c.md)
Implementer: Claude. Reviewer: Codex.
Branch: built on `ericlee4992/redesign-floodlight` after ticket 02.

## Scope

The live lifting workout in the chosen look — Paper Club's STRUCTURE in Floodlight's palette and
type (`Look.live(dark:)`); cardio focus and every sheet over the cover stay plain Floodlight.

- `ActiveWorkoutView`: toolbar minimise · workout name + pencil (rename) · Finish (Cancel moved
  out of the bar); header line gym · clock with seconds · N/M sets ring (`LiveHeaderLine`);
  vitals strip heart rate · active calories · total volume with the kept source line
  (`LiveVitalsStrip`); planned cardio as a list with explicit Start; Lifting | Cardio switch;
  exercise cards; "Recent at <gym>" on an empty workout; add block (Add Exercise filled unless
  resting · Add by Machine · Add Cardio); **Discard Workout…** at the end of the list (same
  confirmation dialog); the ink rest slab with "Next · Set 3 · 110 × 8" / "Next · <exercise>"
  (`LiveRestSlab` over `RestBar`).
- `ExerciseEntryCard`: title with superset letter, outlined previous-performance and "…" buttons
  (the "…" keeps its menu: Rest Durations…, Superset with next, Break superset, Delete
  Exercise), bordered equipment row (weight-stack glyph for machines), bar chip, Target caption
  (only with a planned rest, as before), assisted note, column header, rows, preset chips,
  dashed Add Set.
- `LiveSetRow` (replaces the old row): round set marker as the set-type menu, PREVIOUS with
  New best / First time sticker, weight/reps in pencil→ink boxes around the real text fields,
  unit suffix toggle, bar total, round check with stamp + ripple, swipe/menu delete. All the old
  row's commit, prefill, A1 and bar rules are carried over unchanged.
- Domain: `NextSet.swift` (`NextSetMath` — next-up set incl. superset alternation) with
  `NextSetTests`; `SetBadges.swift` (ticket 02) is now wired: marks recomputed on appear, on
  completion changes and when entries change.
- Sheets (native lists, Floodlight tokens via `lookGroupedList` / `lookListRows`): Add Exercise
  (sections head to toe with a family mark, "Recent at <gym>" first, clearer rows), equipment,
  Add by Machine, bar, rest durations, max heart rate, previous performance.
- Fixture: `-uiTestDesignLive` (Push Day running, two sets logged, rest running, machines with
  history) and `-uiTestDesignLiveEmpty` (an empty workout at Iron Temple).

## Behaviour and rules kept

Identifiers: `workoutTitle`, `minimizeWorkout`, `finishWorkout`, `workoutActivityFocus`,
`startPlannedCardio`, `hrBpm`, `hrSource`, `hrZone`, `hrZoneSetup`, `hrZoneEdit`, `hrCalories`,
`hrMessage`, `addExercise`, `addByMachine`, `addByMachineUnavailable`, `addCardio`, `addSet`,
`entryEquipment`, `barPicker`, `presetChip.*`, `supersetBadge`, `supersetWithNext`,
`breakSuperset`, `entryTitle.*`, `setRow.{setType,previous,weight,unit,reps,total,complete,
swipeDelete}`, `keyboardDone`, `exerciseOption.*`, `createExerciseFromSearch`, `newExercise`.
The heart-rate source is always named; zones only with a basis; the heart does not beat when
stale; rows are created only deliberately; rest skips between superset members (D48); D46
scheduled alarm untouched; the equipment/preset freeze rules are the session's, unchanged.

## Decisions to flag to the user

- Discard moved from the toolbar's Cancel to "Discard Workout…" at the end of the list (as the
  approved Paper-structure design). The confirmation is unchanged.
- PREVIOUS shows "105 × 8" when the unit matches the row (the approved design); VoiceOver and
  the tests still read the full "105 lb × 8".
- Sheets keep the system list/form (search, swipe, pickers) in Floodlight colours rather than
  the prototype's fully custom sheet layouts; functional additions ported where they matter
  (Add Exercise's "Recent at <gym>" and body-area sections).

## New / changed visible strings

New: vitals labels "Active calories", "Total volume", "cal"; "Recent at <gym>"; "Discard
Workout…"; rest slab "Next · Set N · W × R" / "Next · <exercise>" / "Next · Warmup";
"New best" / "First time"; "Cardio targets" (was "Planned cardio"); "Uncategorized" in Add
Exercise; the "0/0 sets" header on an empty workout (was the same count).
Changed: PREVIOUS short form (above); a non-bar weight field is rebuilt with
`WeightMath.displayNumber` (two decimals kept, e.g. "102.25") instead of `Format.weight` (one).
Removed: the toolbar Cancel.

## Tests changed

- `LiveWorkoutHelpers.discardActiveWorkout()` replaces "Cancel" → "Discard Workout" in
  `CoreLoopUITests` (2) and `HeartRateUITests` (3).
- New unit tests `NextSetTests` (6).

## Verification

Scope (DEVELOPMENT: shared workout lifecycle + new feature): build; the live-workout UI flows
below (core logging loop, supersets/rest, heart rate, bar mode, presets, machine deletion,
dumbbell counterpart, rename, cardio mix, captures); unit tests for the new Domain rules;
Default/AXL captures in light and dark. Simulator WT-Floodlight (iOS 27.0).

- Build: exit 0.
- `live-ui-1` (33 UI + 12 unit; exit 65 because of the five below): unit `NextSetTests` 6/6 + `SetBadgeTests` 6/6 passed. UI 28
  passed, 5 failed — all five **pre-existing**: they fail identically on untouched `main`
  a0364f2 (`base-5.log`): the Exercises tab's search field (CoreLoop
  `testCreatingAnExerciseMidWorkoutLogsASetAndReachesHistory`, both `ExercisePresetUITests`),
  the Gyms model-picker type submenu (CoreLoop `testModelPickerFiltersAndSearchesDownToOneModel`)
  and History detail's heart-rate section (`HeartRateSummaryUITests.testFinishShowsTheChart…`).
  None is in a screen this ticket changes; each goes to its area's ticket.
  Passed include: CoreLoop core loop / one-tap repeat / Add Set carry-forward / swipe delete /
  minimise-resume / View in History / empty finish / gym settings; HeartRateUITests 5/5;
  BarbellUITests 2/2; MachineDeletionUITests 2/2; DumbbellCounterpart; WorkoutNameUITests 2/2;
  CodexScreenshotUITests 3/3; HeartRateSummary no-series; RedesignScreenshot
  test02 default + AXL; Cardio mixed workouts 2/2.
- Captures: `/tmp/wt-floodlight/shots/l01-{light,dark,axl,empty}.png` (fixture).

## Progress

- 2026-09-26: implemented in the scratch checkout `/tmp/wt-floodlight/live` (branch
  `ericlee4992/redesign-floodlight-live`, rebased on 37f16a0) while Codex reviewed ticket 02.
  Captures: `/tmp/wt-floodlight/shots/l01-{light,dark,axl,empty}.png`.

## Codex review 03 — response (round 1)

Report: [codex-review-03.md](../reviews/codex-review-03.md) — not clear; 4 medium, 2 low. All accepted.

1. **Completed sets locked (medium).** Weight, reps and the unit suffix are editable again on a
   logged set (only bar mode locks the unit, as before); commits take the same field-end path,
   so a correction keeps its `completedAt` and does not restart rest. Regression:
   `FloodlightLiveUITests.testACompletedSetCanBeCorrectedInPlace`.
2. **Stale marks (medium).** `ActiveWorkoutView.badgeInputs` hashes everything the marks read
   (entry equipment/variation/load type; each set's id, type, completion, reps, normalized
   load); read in `body`, so SwiftData observation re-renders on any change and
   `.onChange(of: badgeInputs)` recomputes. Replaces the completion/entry-count triggers.
   Regression: `testTurningABestIntoAWarmupRemovesItsMark`.
3. **Preset coverage (medium).** See Verification round 2 below.
4. **L03 band (medium).** Implemented: `LiveFreshBest` + `LiveBestBand` docked on
   `LiveRestSlab` (one slab: shared background, divider), for 4 s after a deliberate completion
   that sets a new best (`SetBadgeMath.outcomes` — the incumbent it beat, history or this
   workout); un-completing takes it away; tapping opens previous performance; success haptic;
   the sticker slaps and the value is swiped in highlighter, Reduce Motion: it appears. With rest
   off the band shows alone for its seconds. `RestBar` gained `drawsBackground` and a shared
   `slabBackground`. `SetBadgeMath.outcomes` is the ticket-04 commit's version, moved here.
   AX sizes: **the user chose the prototype's behaviour (2026-09-26)** — with a rest running
   the band does not stack; for its seconds it takes the place of the Rest/time text
   (`LiveBestCompact` via `RestBar.axTimeReplacement`), then gives it back. Regressions:
   `testANewBestDocksTheBandOnTheRestSlab`, `testAtAccessibilitySizesTheBestTakesTheRestTextsPlace`.
5. **Bar / Rest sheets (low).** `floodlightSheet(from:)` resets the look at both presentation
   boundaries, keeping the scheme.
6. **Unit suffix target (low).** The suffix button is at least 44 × 44 pt of its own.

Also, from the capture comparison: completed rows now keep their PREVIOUS reference (approved
L01/L03 show it; the app has hidden it since ticket 11 because `prefill` returns nil for a
logged set). New `PerformanceHistory.reference(for:)` = the same lookup without the draft
guard; `prefill` is `reference` for drafts only, and `applyPrefill` still refuses a completed
row. Unit test: `PreviousPerformanceTests.aCompletedRowKeepsItsReferenceButIsNeverPrefilled`.

## Verification — round 2 (2026-09-26, after `1a04857` and the AX band change)

Scope: the regressions for every finding, the preset flows (finding 3), and the live flows the
fixes touch (row editing, marks, rest slab, sheets, PREVIOUS). Simulator WT-Floodlight, iOS 27.

- `live-build-2` / `live-build-4` (build-for-testing): exit 0.
- `live-ui-2`: first run of the new regressions — `testACompletedSetCanBeCorrectedInPlace`
  failed in the TEST helper (the tap put the caret before the text: "102.5100"); the band test
  passed for the same wrong reason ("115110"). Helper fixed (tap the trailing edge, assert the
  field holds exactly the typed value) and the band assertions tightened to "115 lb × 8" /
  "up from 110 lb × 8". Unit 21/21. A temporary probe (not committed) showed the Exercises
  tab's search field is hidden in the navigation-bar drawer on iOS 27 → `revealedSearchField()`.
- `live-ui-3` (`1a04857`): exit 65 — **UI 33/34 passed**; the one failure is the pre-existing
  Gyms model-picker case (`CoreLoopUITests.swift:252`, identical on main). **Now passing**
  (failed on main and in round 1): both `ExercisePresetUITests` (preset chips, stale-prefill
  clearing, freeze on the live screen) and `testCreatingAnExerciseMidWorkoutLogsASetAndReachesHistory`.
  Also passed: FloodlightLiveUITests 6/6, CoreLoop 8 of the other 9 (the ninth is the model picker above), Barbell 2/2, HeartRate 5/5,
  Dumbbell, WorkoutName 2/2, MachineDeletion 2/2, CodexScreenshot 3/3, RedesignScreenshot
  test02 default + AXL. Unit (`PreviousPerformanceTests`, `SetBadgeTests`, `NextSetTests`) 21/21.
- `live-ui-4` (with the AX band change): exit 0 — 9/9: FloodlightLiveUITests 7/7 (incl.
  `testAtAccessibilitySizesTheBestTakesTheRestTextsPlace`), RedesignScreenshot test02 AXL,
  CodexScreenshot AX workout.
- Captures (`../captures/03/`): `floodlight-03-live-{light-default,dark-default,light-axl}.png`,
  `floodlight-03-live-new-best-band.png` (dark, L03), `floodlight-03-live-new-best-axl.png`;
  `floodlight-03-live-empty.png` from round 1.

## Codex review 03b — response (round 2)

Report: [codex-review-03b.md](../reviews/codex-review-03b.md) — not clear; one medium. Round-1
findings 1–3, 5, 6 resolved; 4 implemented but:

- **The band could announce a revoked best (medium).** `refreshBadges()` now ends with
  `reconcileFreshBest()`: the band's set is re-judged (`freshBest(for:)`, the same outcome the
  celebration used) — gone, un-logged, made a warmup, corrected below the record or its whole
  exercise deleted → the band goes; still a record after a correction → its value/incumbent
  update. Same set id, so the original expiry stands (no second celebration).
- **`badgeInputs` claim (audit note).** Made complete for this workout: added the workout start,
  live exercise id, the frozen snapshot scope (`snapshotCapturedAt`, exercise / machine / tag /
  preset ids), and each set's `weightValue` / `weightUnit`. Finished history is deliberately
  not in it (it cannot change while the live screen is up; appear refreshes) — said in the comment.
- Test hook: `-uiTestLongCelebration` holds the band 30 s so a test can only see it go because
  it followed its set. Regressions: `testMakingAFreshBestAWarmupTakesTheBandAway`,
  `testCorrectingAFreshBestBelowTheRecordTakesTheBandAway`,
  `testCorrectingAFreshBestThatStaysARecordUpdatesTheBand` (each checks band and stickers).

Verification (round 3 fix): `live-build-5` exit 0; `live-ui-5` **exit 0** — UI 16/16:
FloodlightLiveUITests 10/10 (incl. the three band-follows-its-set regressions), both
ExercisePresetUITests, Barbell 2/2, CoreLoop core loop + swipe delete. Unit (`SetBadgeTests`,
`PreviousPerformanceTests`) all passed.
