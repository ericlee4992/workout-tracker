# 04 — Add an existing exercise to a machine

Status: **done** — D93, Codex clear (round 1), merged 2026-11-29. UI-first; Claude implements, Codex reviews (T6).
Type: task
Driver: Paseo
Worktree: `~/.paseo/worktrees/1qmeipq9/machine-link-exercise` (Paseo workspace `wks_cb49d01bb0845e35`), branch
`ericlee4992/machine-link-exercise` off `origin/main` `2c9024f2`.

## The user's feedback (TestFlight, build 18, 2026-11-27 23:59 and 11-28 00:19 EST)

> When I try to add this exercise to a cable machine, i can't add it.
> Again, im trying to add new exercise to a cable station, but it says this

Both screenshots (local copies, git-ignored: `build/captures/tf04/testflight-external-rotation.jpg`,
`testflight-face-pull.jpg`) show the **New Exercise** sheet with Add disabled and the error line
"“External Rotation” is already an exercise." / "“Face Pull” is already an exercise."

## Today (from a first read — verify)

- At a station, the Machines tab's exercise list (`WorkoutTracker/Features/ActiveWorkout/AddByMachineSheet.swift`,
  `body` ~:180–220) shows only the station's linked exercises; full-catalog search is off when `choice.linked != nil`
  (`FullCatalogSearch`). Its only way out is "New Exercise…" → `NewExerciseSheet(initialName:linkTo:)`.
- `NewExerciseSheet` (`WorkoutTracker/Features/Exercises/NewExerciseSheet.swift:99`) refuses a name that already
  exists (decision 4 in its doc comment) — correctly, since a duplicate would split history (D23/D36).
- So there is no way to attach an exercise that already exists to a station. Find every place a machine's exercise
  list is shown or edited (Add Exercise → Machines tab, the machine page, Add Machine…), not only this one.
- Decisions to read first: D7 (models map to exercises; stations prompt), D24 + D27 (seeded catalog rows; a
  user-created exercise may be linked to a seeded model and reconciliation **merges** — but D27 keeps only user-added
  links to `isSeeded == false` exercises, so a link from a seeded model to a *seeded* exercise such as Face Pull would
  be dropped on the next catalog bump; check this and, if so, the fix needs an explicit amendment of D27, recorded
  with its reason), D65 (one Add Exercise; Machines tab), D91 (My settings per machine × exercise).

## Change

Let the user attach an existing exercise to a machine/station (and, where it makes sense, from the New Exercise
sheet's "already an exercise" state, offer to use that exercise instead of a dead end).

UI-first — show the user real Default and AccessibilityL captures of 2–3 options before wiring, and let them pick
(for example: a "Link Existing Exercise…" row under the station's list that opens the catalog picker; turning the
"already an exercise" error into a "Use “Face Pull” at this station" button; both). Match the app's current screens
(AGENTS.md design rule), not the ios-design skill. Record the user's choice as a new D-number.

## Acceptance

- At a station (seeded and user-created models), an existing seeded or user-created exercise can be linked, and is
  then offered there next time (persisted; survives relaunch and a catalog reconciliation run).
- No duplicate exercise is ever created; history is not split.
- Unlinking/editing behaves per the existing rules; export/import (D28) round-trips the link.
- VoiceOver names the controls; AccessibilityL stacks without truncation.
- Unit tests for the domain/reconciliation part; a UI test for the link flow; existing machine/exercise tests pass
  (scope per DEVELOPMENT → Verification scope).
- Codex review clear (`review-round` skill; report `work-record/tester-feedback/reviews/codex-review-04.md`). README if the
  machine description there changes. Add this ticket's row to `work-record/tester-feedback/README.md`.
- If it changes the stored format, Gate S applies before the phone installs the build (DEVELOPMENT).

## Comments

### 2026-11-29 — findings (Claude)

- **Every place a machine's exercise list is read:** `MachineInstance.supportedExerciseIDs` (`Domain/Models.swift`,
  the model's `exerciseIDs`, else the machine's `recognizedExerciseIDs`) feeds the Machines tab's station list
  (`AddByMachineSheet.select` → `MachineExerciseList`), the template Machines tab (`TemplateMachinesTab`, the same
  `MachineExerciseList`), the machine page's Exercises (`MachineDetailView`), template/AI-routine machine matching
  (`WorkoutTemplates`, `AIRoutine`, `AIRoutineSheet`, `TemplateDetailView`), the gym page's grouping
  (`CatalogBrowsing`), an exercise's machines (`ExerciseOverview`) and model correction (`MachineModelCorrectionSheet`).
  A link that joins `supportedExerciseIDs` reaches all of them.
- **One-exercise machines** auto-fill (D7) and never show a list, so only the machine page can add a second
  exercise to them; once a second is added, the machine asks which (D7's station prompt).
- **The tester's case:** the Cable Station is a catalog model (Life Fitness Dual Adjustable Pulley: crossover,
  pulldown, low row, pushdown, curl). Face Pull and External Rotation are not catalog exercises (the catalog has 90),
  so the tester had made them earlier — today's `createExercise(linkedTo:)` path only runs for a *new* name.
- **D27 check (as the ticket asked):** confirmed. `CatalogSeeder.merged` keeps only links to `isSeeded == false`
  exercises; a link from a catalog model to a *catalog* exercise (e.g. Lateral Raise) would be dropped at the next
  catalog bump, and nothing stored can tell it from a link the catalog itself removed. So covering catalog exercises
  needs a stored marker either way → **a stored-format change and Gate S**, whichever scope the user picks.
- **Export (D28):** there is no JSON import in the app (export only; restore is the safety copy, which copies the
  store). "Round-trips" therefore means the export carries the link and the safety copy keeps it.

### 2026-11-29 — prototype (UI-first), waiting for the user

Throwaway, in the app, links in memory only (no schema change): `WorkoutTracker/Features/ActiveWorkout/MachineLinkPrototype.swift`
behind `-uiTestReset -machineLinkPrototype` with `-uiTestDesignSample -uiTestDesignLive -uiTestDesignGyms`. Hooks,
each marked `PROTOTYPE (tester-feedback 04)` and a no-op without the flag: `AddByMachineSheet` (select, station rows,
option A's row, B's search, C's machine), `NewExerciseSheet` (C's button), `MachineDetailView` (Exercises section,
capture scroll), `ActiveWorkoutView` (switcher), `WorkoutTrackerApp` (seed; root host for captures).

Sample: Iron Temple's Cable Station; user-made "Face Pull" and "External Rotation"; External Rotation (user-made) and
Lateral Raise (catalog) start added to the station; Face Pull is left to try.

- **A** — "Add Existing Exercise…" under the station's list (above New Exercise…) → "Add to Cable Station", a
  searchable list of every exercise by body area, the station's own ticked and dimmed; a tap adds it to the machine
  and to the workout in one step.
- **B** — the station's list gets the search field; a search shows "On Cable Station" matches, then "Other
  exercises" with a ⊕; a tap adds it to the machine and the workout.
- **C** (with A or B) — New Exercise's "“Face Pull” is already an exercise." gets "Use “Face Pull” at Cable Station"
  (the exact row the name matched), which adds it to the machine and the workout.
- **Every option:** the machine page's Exercises gets "Add Exercise…" (the same list), the rows the user added say
  "Added by you" and have "Remove from Cable Station" (long press); catalog rows stay as they are (D24).
- **Scope** (switcher): "Offered on Cable Station from now on." vs "Offered on every Life Fitness Dual Adjustable
  Pulley, at any gym, from now on."

**Captures:** [`../captures/04-prototype/`](../captures/04-prototype/) — `1-station-A`, `2-picker-A`, `3-search-B`,
`4-taken-C`, `5-page-station`, `6-page-single`, each light/dark × default/axl, and `7-picker-model-scope`.

### 2026-11-29 — the user's pick

After the prototype, in conversation:
- Why not just allow the duplicate name? Explained: a second "Face Pull" would split history (D23/D36); the machine
  already separates numbers per machine (D1/D8 layers), so the existing exercise added to the station is what keeps
  "Face Pull on this Cable Station" apart without losing the combined view.
- The user: "a cable machine is likely universal even though different brands. the only difference would be weight
  feels. The exercise lists would be similar right?" — the catalog agrees: 141 of its 163 cable models serve the same
  five exercises; the rest are single-purpose (pulldown, row). Weight feel is handled by per-machine history.
- **Scope (the user: "yes"):** an exercise added at a cable station is offered on **every cable station, at any gym**;
  numbers stay per machine. Single-purpose cable machines, other machines and model-less machines: that machine only.
- **Entry point (the user: "typing in new exercise is enough"):** no "Add Existing Exercise…" list, no station search.
  In New Exercise, a name that already exists turns the dead end into using that exercise at the machine (option C).
  The machine page's "Add Exercise…" (needed for one-exercise machines) opens the same New Exercise typing.
- **Follow-up answers (the user: "yes", 2026-11-29):** (1) a brand-new exercise typed at a machine follows the same
  rule (cable station → every cable station; elsewhere → that machine) instead of joining the model's list;
  (2) the stored-format change is approved (Gate S before the phone installs the build); (3) "cable station" = a
  machine whose model is cable-type and whose own list includes Cable Crossover (144 of the catalog's 163 cable models;
  pulldown/row combos and single-purpose cable machines are not; a custom model counts when typed cable with Cable
  Crossover). Machines with no list of their own (they show the full catalog) get no links and no "Add Exercise…".

### 2026-11-29 — built (Claude), ready for Codex round 1

Prototype removed (kept at tag `design/machine-link-prototype`, `84a2c845`; `rg MachineLinkPrototype` finds nothing).

- **Domain** (`Domain/MachineExerciseLinks.swift`): `MachineExerciseLink` (`exerciseID`, `everyCableStation`,
  `isRemoved`, `createdAt`, `updatedAt`, `machine`) — explicit scope per row; a machine's own links cascade from
  `MachineInstance.exerciseLinks`, the shared ones have no machine and an orphaned machine link never widens.
  Canonical row per scope × exercise (latest `updatedAt`, then `id`); removal marks the row (MachineSettingsNote's
  rule) so a failed save is undone exactly and a removal beats an older sync duplicate; re-adding revives the row.
  `CableStation.contains` (cable-type model whose own list has Cable Crossover `5EED0001-…-016`).
  `MachineInstance.offeredExerciseIDs(stationWide:)` = own list + added (empty when the machine has no list).
- **Read path:** `WorkoutSession.exercisesFor` (Machines tab and template Machines tab), the machine page (Exercises
  and its My settings rows), the exercise page's machines (`ExerciseOverview.machineUses`), the gym page's grouping
  (`MachineBrowseRow`). Unchanged on purpose: the AI routine inventory and AI-plan machine matching (`AIRoutine`,
  `AIRoutineSheet`, `WorkoutTemplates.resolvedMachine`, `TemplateDetailView`'s AI warning) — no new data reaches an AI
  prompt; model correction and the scan (model's own list); the machine page's usual-preset rule (own list, so an
  added exercise does not hide a chosen usual preset).
- **New Exercise** (`NewExerciseSheet`): `machine:` replaces `linkTo:`; a taken name keeps the error and Add off and,
  at a machine with a list, shows "Use “<exact name>” at <machine>" (or "Use “…”" when already offered) per exact
  match (a button each if a rename/sync left two). A new name: `createExercise(offeredAt:)` creates and links in one
  save; a failed save undoes exactly that (no `rollback()`), and the sheet stays open with an error line.
- **Machine page:** Exercises lists own then added ("Added by you"), long press / VoiceOver action "Remove from Every
  Cable Station" or "Remove from <machine>", then "Add Exercise…" → New Exercise at the machine. A failed remove
  alerts.
- **Export v16:** `machineExerciseLinks` (every row as stored, removed too) + count; a link's exercise counts as
  referenced (D28). CSV unchanged. Safety copy copies the store.
- **Stored format:** `StoreFormatGuardTests.approvedFingerprint` `802d4257…` (from `016aa14c…`, builds 17–18, now
  `build18Fingerprint`); fixture `Fixtures/Build18.store` (design sample + Gyms + History + Live + My settings, written
  in `016aa14c…` format before the change) + `MachineExerciseLinksMigrationTests`. **Gate S before the phone installs
  the build that carries it.**
- **Docs:** D93, SPEC (machine section + export), README (Gyms and machines), AGENTS.md delete rules.
- **UI test fixture:** `-uiTestDesignMachineLinks` (the user's own Face Pull and External Rotation).

**Verification scope** (DEVELOPMENT, "New feature" + persistence): the new unit suites, the format guard, the
neighbouring creation/migration suites, the new UI class with captures; the Unit plan and the Workout plan's machine
classes before merge.

**Verified**
- `xcodebuild build` exit 0 (WT-iPhone27).
- Unit (`build/results/tf04-unit1.xcresult`): MachineExerciseLinksTests, MachineExerciseLinksMigrationTests,
  StoreFormatGuardTests, MidWorkoutExerciseCreationTests, MachineSettingsMigrationTests — 34 tests, 33 passed, 1 failed
  = the guard before the new fingerprint was pinned (expected; it printed `802d4257…`, then pinned).
- UI (`build/results/tf04-ui1.xcresult`, exit 65): MachineLinkUITests 6/7 passed; `testAOneExerciseMachineTakesASecondOnItsOwn`
  failed at launch ("the live workout opens", cold first launch without the warm-up). Rerun with `AAAWarmUpUITests`
  first (`build/results/tf04-ui2.xcresult`): 2/2 passed, exit 0.
- Captures: [`../captures/04/`](../captures/04/) — `tf04-new-exercise-use`, `tf04-page-station`, `tf04-page-remove`,
  each light/dark × default/axl, and `sheet-*.png`.

**Not verified:** the Unit plan as a whole and the rest of the Workout plan (next, before merge); a real catalog
version bump on a phone; CloudKit sync of duplicates (unit-tested by inserting rows).
**Known flaky:** the first UI test of a run without the warm-up can miss the 20 s live-workout wait.

### Codex round 1 — clear

[Report](../reviews/codex-review-04.md) (Codex agent `1a10f20e-…`, reviewed `2c9024f2..4a5761ed`): no findings. Codex ran its
own build (exit 0), the ten named Unit suites 131/131 (exit 0) and `AAAWarmUpUITests` + MachineLinkUITests' three
behaviour tests 4/4 (exit 0) on WT-Redesign-2; capture tests excluded, captures inspected. Its "not verified": no full
Unit/Workout plan, no failure-injection test for `createExercise(offeredAt:)`'s cleanup (source-reviewed), no live
CloudKit sync, no runtime VoiceOver/Reduce Motion pass.

### Done — merged 2026-11-29

Unit plan (`build/results/tf04-unitplan.xcresult`): **1365/1365 passed**, exit 0 — after Codex's clear, on the
reviewed code. `main` had moved (tester-feedback 03: server scripts and docs only); merged into the branch (STATE and
the README table resolved), then `main` fast-forwarded.

**Verified:** build exit 0; Unit plan 1365/1365; MachineLinkUITests 7/7 (`tf04-ui1` 6/7 + the cold-launch one rerun
after the warm-up in `tf04-ui2`); Codex's independent 131/131 unit + 4/4 UI.
**Not verified:** the rest of the Workout UI plan (only MachineLinkUITests in it was touched; the shared views changed
are the station list, New Exercise and the machine page, which it drives); a phone install (needs Gate S first); a real
catalog bump on a device; CloudKit sync of duplicate rows (unit-tested); a failure-injection test of
`createExercise(offeredAt:)`'s cleanup (source-reviewed by Codex).
**Known flaky:** the first UI test of a run without `AAAWarmUpUITests` can miss the 20 s live-workout wait.
**CI:** GitHub Tests 46237379756 on `main` `d59cf832`: success.
