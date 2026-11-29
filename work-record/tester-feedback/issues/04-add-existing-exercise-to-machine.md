# 04 — Add an existing exercise to a machine

Status: **ready** — UI-first; Claude implements, Codex reviews (T6).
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
