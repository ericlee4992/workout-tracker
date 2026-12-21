# Codex review — machine updates 04, round 1

Implementer: Claude. Reviewer: you (Codex), independently (T6). Repository:
`/Users/ericlee06/orca/workspaces/Health App/machine-updates`. Branch `ericlee4992/machine-04-machine-list`.
**Diff range: `ab009927..HEAD`** (the tip named in the message that sent you here).

## Read first

- `AGENTS.md` (the self-check list and "What the reviewer reruns").
- The ticket: `work-record/machine-updates/issues/04-machine-list.md` (rules, Built, Evidence).
- `docs/DECISIONS.md` **D102** (new) and D93 (cable stations, every-station links), D98 (row order, one-exercise rows), D23
  (display only), D96/D101 (New Machine).
- `docs/SPEC.md`: the "Machine lists (D102)" bullet under Add Exercise.
- `work-record/machine-updates/overnight.md` → Decisions, the 04 lines (two made with Fable: cable machines by their
  exercise, where a no-match search's text goes).

## What changed

Every list of a gym's machines — Add Exercise → Machines (`AddByMachineSheet`), the Equipment sheet (`MachinePickerSheet`), a
template's Machines tab (`TemplateMachinesTab`) and the gym page (`GymDetailView`) — is grouped Chest … Core, Cable &
multi-use, Other, with a search on top. One domain file does the grouping and search: `WorkoutTracker/Domain/MachineList.swift`.
Shared views: `Features/ActiveWorkout/MachineListPieces.swift`. New Machine takes `initialModel`. Fixture
`-uiTestDesignManyMachines` (`DesignSampleFixture`). Tests: `WorkoutTrackerTests/MachineListTests.swift` (on the bundled seeded
catalog), `WorkoutTrackerUITests/MachineListUITests.swift`.

## Review questions

1. **One machine, one group, the same on every screen.** `MachineGroup.of(isCableStation:category:muscleGroups:)` and
   `MachineListEntry.init(_ machine:…)`. Does each list build its entries from the exercises a tap on the machine offers
   (`offeredExerciseIDs(stationWide:)` with the every-station links, resolved through `ExerciseByID` as the row text and the
   tap are)? Can a machine land in different groups on two screens, appear twice, or vanish (a machine with no exercises, a
   deleted model, an exercise id with no row, an exercise with an unknown `muscleGroup`)? Is the station rule's precedence right
   (a D93 station with only Cable Crossover → Cable & multi-use)?
2. **Search precision on real names.** `MachineSearch`: start-of-word matching, joined neighbours ("pull up" → "pullup"),
   plurals and typos only when the word matches nothing as typed *in that list*. Try your own near misses against the seeded
   catalog (`SeedCatalog.bundled()`): anything unrelated that a typo or plural lets in? Anything the user's words ("chest",
   "back", "nautilus", "hammer strength") miss? Is the "exact somewhere" check computed over the whole list in every caller
   (the Equipment sheet splits its list — `MachinePickerSheet` — check it searches once before splitting)?
3. **The gym page.** `GymDetailView.machineSections` / `exerciseIDs(of:)`: Body area is now the D102 groups and the default
   only when nothing is stored (`machineBrowseGrouping == nil`); a stored Exercise or A–Z must stay, and nothing stored may
   change (the format guard stays `7084bb11…`). Are the per-group numbers (best, last used) right for Arms (biceps + triceps +
   forearms) and absent for Cable & multi-use / Other? Does the search narrow Exercise and A–Z correctly?
4. **The Equipment sheet.** "For <exercise>" lists the machines offering the card's exercise, not repeated below; a deleted
   entry, an entry without an exercise, a frozen entry (D19). Free weights filtered by the same text (`plainMatch`), and the
   dumbbell counterpart row (`logAsCounterpart`, D51) — can a search hide or show it wrongly?
5. **Nothing found → Add Machine….** `MachineFormPrefill.make` / `MachineList.prefill`: only when the search found nothing;
   a maker (one, typos forgiven) → Model with the catalog's spelling; body-part/category words → nothing; else Exercise; the
   Equipment sheet keeps its own exercise. Can a prefill survive into a later, unrelated Add Machine… (state that leaks), or
   fill a field the user did not mean? A failed catalog read fills nothing.
6. **State across tab switches and sheets.** The search text is owned by `AddExerciseSheet` and `TemplateExercisePicker` so a
   Machines ⇄ Exercises switch keeps it. Anything else lost or kept wrongly (the template's gym switch, Cancel)?
7. **Cost per render.** No fetch per row; entries are built once per body evaluation. Anything per keystroke that scales with
   history or the whole catalog (the 1877-model maker read happens only on the Add Machine… tap)?
8. **Screens.** Captures in `work-record/machine-updates/captures/04/` (default and AccessibilityL, light and dark, long list):
   headers, the empty-search line, AccessibilityL wrapping. Anything truncated that is needed, any Reduce Motion issue?
9. **Claims.** D102, SPEC, README, the ticket and doc comments against the code.

## What to run

Build, and run the affected unit tests yourself: `MachineListTests`, `CatalogBrowsingTests`, `MachineDraftTests`,
`StoreFormatGuardTests`. Round 1 UI: `MachineListUITests` (the four functional tests; the four capture tests if time allows)
and `TemplateMachinesUITests`. Use **WT-Redesign-2** (`EB4328A1-87BD-4850-A3B2-A6E604701F1C`) with `-derivedDataPath
/tmp/wt-04-codex`; leave WT-Floodlight and WT-iPhone27 alone. Run `scripts/prepare-test-simulator.sh EB4328A1-87BD-4850-A3B2-A6E604701F1C` first.

Author's evidence to inspect (exit codes, counts, failures): `/tmp/machine-updates/runs/t04-unit1.xcresult` (Unit plan) and
`/tmp/machine-updates/runs/t04-ui1.xcresult` (the UI scope listed in `/tmp/machine-updates/runs/t04-ui-selection.txt`: 105/116),
`t04-ui-fix1.xcresult` (the 11 failures after test-only fixes: 12/14), `t04-ui-fix2.xcresult` and `t04-main-exercises.xcresult`
(one failure reproduced on `main`), and the ticket's Evidence block. Judge whether the test changes in MachineRowOrder,
TemplateMachines and MachineLink keep what each test checked (no assertion weakened), and whether the main-only hang is really
unrelated.

## Rules

Modify nothing but the report. No phone, Apple account, backups, deploys or desktop control.

## Report

`work-record/machine-updates/codex-review-04.md`: numbered findings with severity P0–P3, file:line, the failure scenario
and a suggested fix; what you ran, with counts and exit codes; the last line exactly `Verdict: clear` or `Verdict: not clear`.
