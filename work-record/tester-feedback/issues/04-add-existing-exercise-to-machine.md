# 04 — Add an existing exercise to a machine

Status: **in progress** — the user picked (D93, 2026-11-29); real build next. UI-first; Claude implements, Codex reviews (T6).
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
- Codex review clear (`review-round` skill; report `work-record/tester-feedback/codex-review-04.md`). README if the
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
