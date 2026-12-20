# 04 — Machine lists by body part, with search

Type: feature
Status: ready-for-agent — the user's go 2026-12-20 ([overnight rules](../overnight.md))
Driver: Orca
Implementer: Claude; Reviewer: Codex.
Spec: [machine updates](../spec.md)

## What changes

- **Groups:** Chest, Back, Shoulders, Arms, Legs, Core, then **Cable & multi-use**. Inside a group, the order each list has
  now (D98). No recently used section.
- **Search** at the top: body part, brand, model, exercise, category and the machine's own name. Part of a word is enough, words
  in any order, a small typo forgiven. "chest", "nautilus" and "hammer" each find the relevant machines.
- **Everywhere machines are listed:** Add Exercise → Machines, the Equipment sheet, a template's Machines tab, and the gym page,
  which already has its own grouping menu (body part becomes its default).

## Rules

- A machine goes by its exercises: all in one body part → that group; a cable-type machine, or several body parts →
  Cable & multi-use. One machine is in one group, once.
- Biceps, triceps and forearms are Arms; quads, hamstrings, glutes, hips and calves are Legs (`MuscleFamily`). Core has no
  family today and needs one here.
- **Other**, last and only when needed: a machine whose exercises have no body part (names the user typed, D96), or one of
  Neck or Full Body. Not asked for by the user, but without it those machines would vanish from the list.
- While searching, groups stay and empty ones hide. Nothing found offers Add Machine… with the typed text.
- The Equipment sheet's suggested machines for the exercise stay on top.

## Care

No history or catalog fetch per row. A typo must not bring in unrelated machines ("row" against "bow"): test real names.

## Done when

Unit tests for grouping and search on the seeded brands and exercises; UI tests on each list; captures with a long list; the
user has seen it; Codex clear.

## Notes from ticket 01

- Add Machine… is `AddMachineRow` (its own section) in `AddByMachineSheet` and `MachinePickerSheet`, and a button under the gym menu in
  `TemplateMachinesTab`. Search goes with it at the top; `assertAddMachineIsOnTop` (UI test helper) guards that it stays above the list.
- Machine rows have the identifier `machineOption.<label>` in all three lists now (the Equipment sheet had none).
- The gym page still has its Add Machine… where it was.

## Notes from ticket 03

- Category has short words now — Pin stack, Plates, Cable, Rack, Bodyweight (`EquipmentCategory.shortLabel`); `label` keeps
  the full names (Selectorized … Bodyweight station). Search by category should find both ("plates" and "plate-loaded").
- `CategoryButton` and `CategoryButtonsLayout` (in `MachineDraftFields.swift`) are the five buttons picked in place, if a list
  wants them.
- `-uiTestTerraStation` scans a cable station with six seeded exercises in four body parts: a ready Cable & multi-use
  machine for a test (scan it from the gym, then open a list).
- The user said the fonts on the machine pages were too big; D101 set those pages to 15 pt rows and 13 pt labels (Dynamic
  Type subheadline and footnote). Rows in these lists may want to match.
