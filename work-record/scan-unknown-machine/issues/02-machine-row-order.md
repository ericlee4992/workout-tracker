# 02 — Machine rows: exercise on top, model underneath (one-exercise machines)

Status: **ready-for-agent — after machine-settings 02 is merged** (built in order). Claude implements; Codex
(`codex/gpt-6.2-astra`) reviews (T6).
Type: task (display; no stored-format change expected)
Driver: Paseo
Worktree: a new branch `ericlee4992/machine-row-order` off `origin/main` once machine-settings 02 is merged — in the
same Paseo workspace (`~/.paseo/worktrees/1qmeipq9/remove-my-settings`, `wks_ada8d733d3c546b6`) or a new one.
Decision: a new D-number that **reopens part of D96** (how a model-less machine reads in lists and on the card).

## The user's request (2026-12-04, their words, with screenshots)

> Also when i add machine, In the equipment page it shows the brand name and exercise name below brand name, but if you
> look at others it should be opposite. You can see that previoulsy added machines have Exercise name, then the
> specific brand below the exercise name.

Their screenshots (Equipment sheet and Add Exercise → Machines at Noyes Fitness Center): catalog machines read
"Hack Squat / Precor Discovery Plate Loaded Hack Squat (DPL0603)"; machines added the D96 way read "Hammer / Leg
Extension" and "Nautilius / Incline Chest Press"; the workout card's machine pill for Incline Chest Press shows only
"Nautilius", while Hack Squat's shows "Hack Squat / Precor …". A catalog multi-station reads "Resolute Multi-Stations
(RMS) / Precor Resolute Multi-Stations (RMS)" and tapping it lists the station's exercises.

The user then asked how cable stations (several exercises) would work. Agreed rule (2026-12-04):
- **One exercise** (a model-less machine — D96's `label` is the Model): **the exercise's name on top, the Model
  underneath** — in every machine list (`MachinePickerSheet` "Equipment", `AddByMachineSheet` "Add Exercise →
  Machines", `TemplateMachinesTab`, `GymDetailView`) and in the workout card's machine pill (like Hack Squat's).
- **Several exercises** (a cable station or multi-station added the D96 way): **unchanged** — the Model on top, its
  exercises listed underneath (that list tells two "Hammer Strength" stations apart, D96); tapping lists the
  exercises.
- Catalog-linked machines: unchanged.

## Where it lives (found 2026-12-04; verify)

`MachineSubtitle` in `Domain/MachineDraft.swift` (`text(label:modelName:exerciseNames:)`, `text(for:…)`) and the row
views that print `machine.label` above it: `MachinePickerSheet.machineRow`, `AddByMachineSheet` (~146),
`TemplateMachinesTab`, `GymDetailView`; the card's machine pill in `ExerciseEntryCard`; the machine page title
(`MachineDetailView`) — decide whether the page title follows (say so in the ticket). Accessibility identifiers that
use `machine.label` (`machineOption.<label>`) must keep working for existing UI tests or be updated with them.

## Acceptance criteria

1. A one-exercise model-less machine reads "<exercise> / <Model>" everywhere listed above; a several-exercise one and
   every catalog-linked machine read exactly as before (tests over `MachineSubtitle`/the new title helper for: one
   exercise, several, catalog-linked, catalog name equal to label, no exercises).
2. VoiceOver labels follow the visible order; AccessibilityL rows stack and do not truncate the exercise name.
3. Pure display: no stored data is rewritten (D96's `label` stays the Model); no stored-format change.
4. Real Default + AccessibilityL captures of the Equipment sheet, Add Exercise → Machines and the card pill, with a
   one-exercise D96 machine, a several-exercise one and a catalog one side by side — shown to the user before merge.
5. Verification per DEVELOPMENT → Verification scope; Codex review clear.

## Not in scope

Scanned names that read oddly in the user's list ("MPRECOR Leg Extension", "PRECOR PRECOR USA") — data the scans
saved; editable on Edit Machine. Mentioned to the user, not filed.
