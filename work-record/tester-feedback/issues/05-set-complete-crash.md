# 05 — Crash after completing a set (TestFlight crash report, build 10)

Status: **done 2026-11-29 — Codex clear (round 1), merged into `main`.**
Type: research
Driver: Paseo
Worktree: `~/.paseo/worktrees/1qmeipq9/set-complete-crash` (Paseo workspace `wks_dfb3503463a391fa`), branch
`ericlee4992/set-complete-crash` off `origin/main` `2c9024f2`; rebased 2026-11-29 onto `e574451a` (tester-feedback 03, docs/tooling only) and force-pushed. The probes ran against the app code at `ef0a5938`, which `e574451a` does not change.

## The report (TestFlight crash feedback, build 10, 2026-11-12 02:07 EST, the user's own phone, iOS 27.0)

> After pressing set complete for an exercise, app crashed

Full crash log (git-ignored local copy): `build/captures/tf05/testflight-crash-build10.ips`. The crashing thread:

```
0  libswiftCore   _assertionFailure(_:_:file:line:flags:)
1  SwiftData      _KKMDBackingData.getValue<A>(forKey:)
3  SwiftData      PersistentModel.getValue<A>(forKey:)
4  WorkoutTracker ExerciseEntry.plannedRepsBySet.getter
5  WorkoutTracker closure #1 in ExerciseEntryCard.body.getter (ExerciseEntryCard.swift:48)
```

EXC_BREAKPOINT in SwiftData's backing-data getter: typically a model read after it was deleted, or after its context
was reset/rolled back (a stale `ExerciseEntry` still drawn by `ExerciseEntryCard`).

## Questions

1. What did "complete set" do in build 10 (find its commit: `work-record/release/` records each build's `main` SHA)
   that could delete, replace or roll back an `ExerciseEntry` while its card is on screen? Candidates to check: a
   rollback after a failed save, an entry replaced/merged on completion, the Lock Screen / Live Activity "Done" path,
   superset or drop-set handling, an undo.
2. Is it still possible on today's `main`? Compare the path between build 10 and `main`; try to reproduce on the
   simulator (`scripts/sim-ui.sh`, DEVELOPMENT → Simulator screen control) and/or with a unit test that deletes or
   rolls back an entry while a card reads it.
3. Is there a guard pattern the app already uses elsewhere for deleted models (e.g. `isDeleted`/`modelContext == nil`
   checks, identity-keyed `ForEach`)? Prefer the existing pattern.

## Output

Append findings under `## Findings` with evidence (file:line on both commits, the repro steps or test, and its
result). If the crash is still live, propose the fix (and its regression test) and stop for the user's go; if it was
already fixed, cite the fixing commit and close this ticket. Add this ticket's row to
`work-record/tester-feedback/README.md`.

## Findings (2026-11-29, Claude)

**Short answer:** the crash is **still live on `main`**. The cause is not in "complete set" itself. The workout screen
redraws the card of an exercise that has just been **deleted and saved**, and reads its planned reps. After the save
SwiftData has already detached that entry, so the read traps. Reproduced on the iOS 27.0 simulator with the same
frames as the TestFlight report. A guard the app already uses for food entries (`isLive`) stops it.

### What the crash is (the trapping read)

- Build 10 is `main` `e48ca60` (work-record/nutrition/issues/11-combined-release.md, items 7–9). Crashing read:
  `ExerciseEntryCard.swift:48` at `e48ca60` = `ExerciseEntryCard.swift:52` on `main`, unchanged:
  `if entry.plannedRestSeconds != nil, !entry.plannedRepsBySet.isEmpty`. The `plannedRestSeconds` read succeeded and
  was non-nil, so the entry came from a template with a rest time, an AI routine or Repeat
  (`WorkoutTemplates.swift:177-178`, `:226-227` at `e48ca60`).
- SwiftData's message (the TestFlight log has no message; the simulator's has it): `SwiftData/BackingData.swift:293:
  Fatal error: This backing data was detached from a context without resolving attribute faults … -
  \ExerciseEntry.plannedRepsBySet`.
- **Why the existing guards miss it:** after `context.delete(entry)` **and `save()`**, the entry reports
  `isDeleted == false` and `modelContext == nil` (probes p1, p3, p7, p8). The card's guards check only `isDeleted`:
  `orderedSets`/`loadType` at `e48ca60` `:26`/`:33`, `main` `:30`/`:37`. The title row, the Target line, the
  equipment row and `selectedPresetID` check nothing.
- Only the `[Int?]` attribute traps. Scalars and relationships already read are still returned from the detached
  entry (p1–p9: `exercise?.name`, `snapshotExerciseName` and `plannedRestSeconds` all read fine). An entry **without**
  a planned rest skips the `plannedRepsBySet` read, and deleting it does not crash (h5). That explains why no test
  caught it: `TemplateFixture` has no rest times.

### What deletes an entry while its card is on screen (question 1)

"Complete set" does not. At `e48ca60`, `LiveSetRow.toggleCompletion` → `WorkoutSession.toggleCompletion`
(`WorkoutSession.swift:833-849`) stamps the set, snapshots and upserts memory, then saves. `ActiveWorkoutView`'s
`completionChanged` (`:168-171`) only updates the rest timer and the new-best band. Ruled out at `e48ca60`:
- the rest timer and heart-rate rest (`updateRest`, `evaluateHeartRateRest`, `refreshRest`: no deletes);
- the Live Activity commands (`WorkoutActivityCommands`: +15 s / Skip; Lock Screen **Done** arrived in build 16,
  live-workout 04);
- supersets, and preset or equipment splits (`split`, `WorkoutSession.swift:441-510`: inserts, never deletes);
- rollback (the only `rollback()` is `AIRoutinePersistence`'s own context; no `reset()` anywhere);
- a second context (only startup recovery and the AI routine save use one, with no live entries).

The only deletes of an `ExerciseEntry` from the main context while the workout screen is up:
1. **Finish** — `finishInPlace` deletes every entry with no completed set (`e48ca60` `WorkoutSession.swift:157-168`;
   `main` `:151-170`, `context.delete(entry)` at `:166`). This also covers the template-drift resolution, which
   finishes through it: `TemplateDrift.swift:216-223` at `e48ca60` is `apply` then `WorkoutSession.finish`.
2. **Delete Exercise** from the card's "…" menu — `deleteEntry` (`e48ca60` `:302-310`; `main` `:304-312`).
3. Cancel workout, or Finish with nothing logged (the workout is deleted and its entries cascade); h7 and h8 trap too.

Also ruled out: a delete left unsaved and then committed by the completion's save (h6).

Most likely (inferred, not proven): the user completed a set and then tapped **Finish** (or **Delete Exercise**). The
workout came from a template or AI routine with rest times, and some exercises were never started. Finish deleted
those entries and saved, and a card still in the List redrew before the List dropped it.

### Reproduction (question 2) — iOS 27.0 simulator (24A434; the phone was 27.0 24A437), Xcode 27.2, `main` code

Scratch probes, not committed. Copies are in `build/captures/tf05/probes/` (git-ignored), with logs, xcresults and
crash reports in `build/captures/tf05/`. Each probe ran alone (`-only-testing:…/<probe>()`, `test-without-building`,
derived data `build/dd-tf05`); marker log `build/captures/tf05/probe.log`.

| Probe | What | Result |
|---|---|---|
| p1, p3 | entry deleted (or workout cascade-deleted) + saved, planned reps read before | `isDeleted=false`, context nil; no trap |
| p2 | deleted, not saved | `isDeleted=true`; no trap |
| p4, p5 | rollback of an inserted entry / of an edit | no trap |
| p6 | `[8,8]`, `[8,nil]`, `[nil]`, `[nil,nil,12]`, same context and reopened store | all decode; **array decoding ruled out** |
| p7 | an untouched planned entry dropped by `finish`, then read | **trap** at `plannedRepsBySet` (exit 65) |
| p8 | template start → completion → `deleteEntry`, no read in between | **trap**, same message |
| p9 | planned reps read, a later save, then delete | no trap. A read before the delete can avoid the trap here, but h2 trapped on a card that had drawn, so the exact condition for the attribute fault is not established |
| h1 | the real `ExerciseEntryCard`s in a plain `List` (as `ActiveWorkoutView` lays them out), 8 planned exercises, complete a set, `finish` | **trap** — `ExerciseEntryCard.body` `:52` → `plannedRepsBySet.getter` (`sim-repro-h1-finish.ips`) |
| h2 | same, Delete Exercise on an on-screen entry | **trap**, same frames (`sim-repro-h2-delete-entry.ips`) |
| h3 | delete an off-screen (never drawn) entry | no trap |
| h4 | delete one set of an on-screen entry | no trap |
| h5 | delete an on-screen entry **without** planned rest | no trap |
| h6 | `context.delete` an on-screen entry **unsaved**, then complete another set (its save commits the delete) | no trap: "complete set" committing a pending delete is ruled out |
| h7 | Cancel workout (cascade) with the List up | **trap**, `plannedRepsBySet` |
| h8 | Finish with nothing completed (the workout is discarded, cascade) | **trap**, `plannedRepsBySet` |
| h1, h2 with a scratch guard | card body draws nothing when `entry.isDeleted \|\| entry.modelContext == nil` | **no trap** (exit 0); guard reverted |

The simulator stacks match the TestFlight one frame for frame: `_assertionFailure` ← SwiftData ×3 ←
`ExerciseEntry.plannedRepsBySet.getter` (macro line 9) ← `closure #1 in ExerciseEntryCard.body.getter` ← `VStack.init`
← `ExerciseEntryCard.body.getter`.

**Not reproduced:** the full `ActiveWorkoutView` with a tap on Finish or Delete Exercise, in the app or with
`scripts/sim-ui.sh` (no fixture has a template with rest times). In the app, Finish also dismisses the cover. h1/h2
drive the same data calls under the same cards in a List.

### Existing guard pattern (question 3)

- `FoodLog.swift:561` — `private extension PersistentModel { var isLive: Bool { modelContext != nil && !isDeleted } }`,
  commented "after a save, a deleted model leaves its context". `FoodSaving.swift:148` has the same as a function.
- `ActiveWorkoutView.swift:730`, `:877` (`main`) guard the workout with `!workout.isDeleted, workout.modelContext != nil`.
- Workout entries use `isDeleted` alone, which is false again after the save.

### Proposed fix (for the user's go — nothing changed yet)

1. Make `isLive` shared: move `FoodLog.swift`'s private extension into the domain layer (e.g. `Domain/Models.swift`)
   as an internal `PersistentModel` extension, and use it from FoodLog/FoodSaving too.
2. `ExerciseEntryCard`: `body` draws nothing (a zero-height clear view) unless `entry.isLive`. Replace the card's
   `entry.isDeleted` checks (`orderedSets`, `loadType`, `orderedPresets`, `supersetLabel`, `groupWithNext`, `ungroup`, the My settings lookups at `:344`/`:351`)
   with `isLive`. This covers the Target line, the title, the equipment row and the presets in one place.
3. `ActiveWorkoutView.entries` returns `[]` unless `workout.isLive`, and keeps only `isLive` entries; the
   `badgeInputs`/`activityState` loops use `isLive`. That way no other read of a dead entry happens in the same pass,
   including after a cascade (Cancel, discarded Finish: h7, h8).
4. **Regression test** (unit, hosted): h1 and h2 as kept tests — the real `ExerciseEntryCard`s in a `List` for a
   template workout with rest times; complete a set; then (a) `finish`, (b) `deleteEntry` on an on-screen card, (c) `cancel`, (d) Finish with nothing logged.
   Each must survive a short run of the run loop. Plus a domain test that a deleted-and-saved entry is `!isLive`
   while `isDeleted` is false. Without the fix the hosted tests trap the test process; that is the red step.
5. Scope: targeted unit suites (the new tests + `WorkoutSessionTests`-area suites + Food suites touched by the move),
   then the Workout UI plan's focused classes for Finish/Delete Exercise. Codex review per T6.

Out of this fix, noted for later: `MachinePickerSheet(entry:)`, the My settings sheet and `LiveSetRow` hold models
the same way (`LiveSetRow` checks `set.isDeleted` only). No crash was found there (h4), but it is the same shape.

### For the user

- **What did you tap right after completing that set (Nov 12, about 02:06)?** Finish, or Delete Exercise on an
  exercise? Was it a template or AI routine with rest times? If History shows that workout as finished around 02:06,
  with the untouched exercises missing, it was Finish. If the app offered to resume the workout after the crash, it
  was Delete Exercise. Either way the same fix covers it.
- Go / no-go on the fix above.

Verified: probes p1–p10 and h1–h8 on WT-Floodlight (iOS 27.0), each its own process, exit codes as tabled; the
scratch guard turns h1 and h2 from exit 65 into exit 0. The working tree is clean (probes moved to git-ignored
`build/captures/tf05/probes/`).
Not verified: the full workout screen with a real Finish / Delete Exercise / Cancel tap (Finish and Cancel also dismiss the cover there); the user's exact action; a device run.
Known flaky: none seen.

## The user's answers (2026-11-29)

1. What was tapped right after the set: "i dont remember". The fix covers Finish, Delete Exercise and Cancel alike.
2. The fix: "go".

## Fix (2026-11-29, Claude) — commit `d4cf8c5a`

- `Domain/ModelLiveness.swift` (new): `extension PersistentModel { var isLive: Bool { modelContext != nil &&
  !isDeleted } }`, moved out of `FoodLog.swift`, where it was private. `FoodSaving` drops its own copy of the function
  and uses it.
- `ExerciseEntryCard`: `body` draws the card only while `entry.isLive`, otherwise a zero-height clear view. Every
  `entry.isDeleted` / `workout.isDeleted` / `machine.isDeleted` check in the card is now `isLive`: `orderedSets`,
  `loadType`, `orderedPresets`, `supersetLabel`, `groupWithNext`, `ungroup`, `mySettingsMachine`, `mySettingsRow`.
- `ActiveWorkoutView`: `entries` is `[]` unless `workout.isLive`, and otherwise only the `isLive` entries. Every
  `isDeleted` check on the workout, entries, sets, gym and recent exercises is `isLive`. In
  `pushActivityState`/`reopenActivity`, `!isDeleted, modelContext != nil` became `isLive`, with the same meaning.
  Before a save these behave exactly as before (`isLive == !isDeleted` while the model is in its context). They
  differ only for a model whose delete has been saved, which `isDeleted` called "live" (and for a never-inserted
  model, which none of these screens holds — Codex round 1, question 4).
- Not changed (out of scope, as the findings say): `LiveSetRow` (`set.isDeleted`), `MachinePickerSheet(entry:)`, the
  My settings sheet. No crash was found there (h4).

**Regression tests** — `WorkoutTrackerTests/DeletedEntryCardTests.swift` (serialized, on-disk store, the real
`ExerciseEntryCard`s hosted in a `List` in a window):
`aDeletedEntryIsNotLiveBeforeOrAfterTheSave`, `finishingDropsUntouchedPlannedExercisesWithoutCrashing`,
`deletingAnOnScreenPlannedExerciseDoesNotCrash`, `cancellingAPlannedWorkoutDoesNotCrash`,
`finishingWithNothingLoggedDiscardsWithoutCrashing`.
- **Red** before the card/screen change (the shared `isLive` already in place so the tests compile): the 4 hosted
  tests each exit 65 with `Fatal error: This backing data was detached … - \ExerciseEntry.plannedRepsBySet`; the
  `isLive` test passes (`build/captures/tf05/red-*.log`, `red-*.xcresult`).
- **Green** with the fix: 5/5, exit 0, `build/results/tf05-green.xcresult`.

**Scope** (DEVELOPMENT → Verification scope: the shared domain check has food callers → the Unit plan whole; the
workout screen's lifecycle → the Workout area's classes for logging, Finish, the live screen and the card's My
settings line):
- Unit plan: 1350/1350, exit 0, `build/results/tf05-unit.xcresult`.
- UI: `AAAWarmUpUITests`, `CoreLoopUITests`, `FloodlightFinishUITests`, `FloodlightLiveUITests`, `MySettingsUITests`
  (Workout plan, 2 parallel workers): 44/47, exit 65, `build/results/tf05-ui.xcresult`. Three failures, each in a
  parallel run only: `MySettingsUITests/testCaptureLightAccessibility` ("Cable Station's page"),
  `FloodlightFinishUITests/testCaptureReceiptDarkAccessibility` ("the exercises are reachable"),
  `CoreLoopUITests/testCoreLoopFromEmptyStoreToOneTapRepeatSet` (keyboard bar unit switch kg ≠ lb). Rerun alone,
  serially, as DEVELOPMENT says: **3/3, exit 0**, `build/results/tf05-ui-rerun.xcresult`.

Verified: `DeletedEntryCardTests` 5/5, exit 0 (`tf05-green.xcresult`; red before the fix, `red-*.log`); Unit plan
1350/1350, exit 0 (`tf05-unit.xcresult`); Workout UI classes 44/47 in parallel, the 3 failures 3/3 serially, exit 0
(`tf05-ui.xcresult`, `tf05-ui-rerun.xcresult`).
Not verified: a real tap on Finish / Delete Exercise / Cancel for a workout with rest times on the full screen (no
UI fixture has planned rest; the hosted tests drive the same calls under the real cards); a device run.
Known flaky: the three UI tests above, under 2-worker parallel load only (they pass serially); no follow-up yet.

### Codex round 1 — clear (no findings)

[Report](../reviews/codex-review-05.md), reviewed `4b14df26..8b355803`. No P0–P3 findings. Codex ran its own build (exit 0), the
Unit plan 1350/1350 exit 0 (`build/results/tf05-codex-unit.xcresult`) and the five UI classes with 2 workers 47/47
exit 0 (`build/results/tf05-codex-ui.xcresult`); the author's three parallel flakes did not recur. Its exit files and
xcresult counts were checked by Claude. Notes it raised, not blockers: `entries` filters after `orderedEntries` sorts
and `WorkoutSession.nextSet(in:)` reads the workout directly, so `isLive` is not a guard on every workout read; the
hosted tests use a fixed 1.5 s settle and do not assert that a card rendered; follow-up hardening candidates are
`LiveSetRow` (`set.isDeleted`), `MachinePickerSheet(entry:)`, a one-exercise Delete Exercise case, and a UI fixture
with planned rest for a real full-screen tap.

Sent:

Brief `work-record/tester-feedback/reviews/codex-review-05-prompt.md`, branch tip `5388b430`; reviewer: Paseo Codex agent
`1bb959ae-b99d-47ad-b8d8-16a67a749043` in this workspace. Report: `work-record/tester-feedback/reviews/codex-review-05.md`.

### Merge (2026-11-29)

`main` had moved on to tester-feedback 04 (`30a58baa`: machine–exercise links, stored-format change `802d4257…`).
Merged into this branch as `663ea43f`. Only STATE and the tester-feedback list conflicted, and both entries were
kept. 04 touches none of this fix's files (the card, `ActiveWorkoutView`, FoodLog/FoodSaving), and it declares no
`isLive`. On the merged code: Unit plan **1370/1370, exit 0** (`build/results/tf05-merged-unit.xcresult`; 04's 1365
plus `DeletedEntryCardTests` 5). The UI classes were not rerun: the merge changed no workout-screen code, and
04's own UI runs cover its screens. This fix adds no stored-format change; 04's Gate S applies to the next build.
`main` fast-forwarded to `33de3f7e` and pushed; GitHub Tests 46240390662 on `main` `33de3f7e`: green.

## Comments
