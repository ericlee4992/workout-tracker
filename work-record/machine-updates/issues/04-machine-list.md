# 04 — Machine lists by body part, with search

Type: feature
Status: done — merged to `main` 2026-12-20 overnight (D102), Codex clear in round 3; the user's go 2026-12-20 ([overnight rules](../overnight.md))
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

## Built (2026-12-20, overnight; D102)

Branch `ericlee4992/machine-04-machine-list` from `origin/main` `ab009927`. Codex: the one terminal of the run,
`term_881d4a0b-cd31-4274-ad51-4dbc03025af4`. No drawing covered these lists: they keep the app's current rows; group headers
are the Exercises tab's (a sheet's `LookSectionLabel` with the body part's colour) and the gym page's own `GymGroupHeader`.

- **`Domain/MachineList.swift`** — one place for all four lists: `MachineGroup` (Chest … Core, Cable & multi-use, Other; Core
  is a group here, not a sixth `MuscleFamily`, which drives the template icons, week widget and rings), `MachineListEntry` (a
  machine's group and search words, from the exercises its tap offers — `offeredExerciseIDs` with the every-station links, read
  through `ExerciseByID`), `MachineList.sections` / `.filter` (the list's own order, D98, inside a group), `MachineSearch` and
  `MachineList.prefill`. `EquipmentCategory.shortLabel` moved to Domain so search reads it.
- **The lists:** `AddByMachineSheet` (search text owned by `AddExerciseSheet`), `MachinePickerSheet` ("For <exercise>" on
  top, then the groups, free weights filtered by the same text), `TemplateMachinesTab` (text owned by `TemplateExercisePicker`)
  and `GymDetailView` (body part the default when no grouping was stored; per-group numbers are that group's exercises; the
  search also narrows Exercise and A–Z). Each reads the every-station links with one `@Query`, builds entries once per body.
- **Shared pieces** (`MachineListPieces.swift`): `MachineSearchRow`/`MachineSearchField` (`machineSearch`),
  `MachineGroupLabel` (`machineGroup.<title>`; the Equipment sheet's own is `machineGroup.suggested`), `MachineNoMatchText`
  (`machineNoMatch`), `MachineFormPrefill` (reads the catalog's makers once, on the tap). `MachineEditorSheet`/`NewMachineForm`
  take `initialModel`.
- **Fixture:** `-uiTestDesignManyMachines` — fifteen more catalog machines at Iron Temple from six makers (a cable station, a
  Smith rack, a cable lat pulldown) and "Grip Station" (Other).
- `CatalogBrowsing.machineSections(_, by: .bodyArea)` (a station under every area) has no caller now; kept, still covered by
  `CatalogBrowsingTests`.

## Evidence

Scope (DEVELOPMENT → Verification scope, "New feature", chosen once): the Unit plan, and every UI test that opens one of the
four lists or the gym page's rows — whole classes MachineList, TemplateMachines, MachineRowOrder, MachineDeletion,
NoMachineNotes, MachineLink, FloodlightGyms, GymsFlows, NewMachine, and the tests of FloodlightLive (9), FloodlightScan
(12), AskAI (15), CoreLoop (6), ExercisePreset (3), FloodlightExercises (1) and LivePrefill (1) that reach them (found by
the lists' identifiers, through helpers): 116 tests, listed in `/tmp/machine-updates/runs/t04-ui-selection.txt`. WT-Floodlight,
iOS 27.3, two workers. Not run: the Review plan's screenshot suites (CodexScreenshot, RedesignScreenshot).

- **First full run** (`t04-ui1`, app code `d10aef19`): 105/116. The 11 failures were tests written for the flat A–Z list
  or helpers that close a sheet; nine were fixed in the tests here: MachineRowOrder (5: the Equipment
  sheet now puts "Machine Shoulder Press / Nautilus" on top under "For …", and Add Exercise reads Back before Legs);
  TemplateMachines' station pick (its loop swiped down until Pec Deck showed, which closed the sheet once Pec Deck sat
  under Cable & multi-use); MachineLink's AccessibilityL capture (Cable Station is near the end now: smaller drags, more of
  them); two MachineList tests (a tap on the search under the gym page's bar did not focus it). Rerun `t04-ui-fix1`: 12/14.
- **The two left:** `FloodlightScanUITests.testEditingTheScannedModelSavesItAsTypedWithoutTheLink` passed once alone
  (`t04-ui-fix2`, which as a whole failed 1/2) — not a flake, as first written here: it opens Add at the end of the gym
  page and only scrolled down, while its new machine now sits under Chest near the top (Codex round 1 #8; fixed in the test). `FloodlightExercisesUITests.testMachinePageExerciseRowOpensTheExercise`
  **fails the same way on `main` `ab009927`** (`t04-main-exercises`): the app stops going idle after opening an exercise
  from a machine page — recorded in [deferred work](../../deferred-work.md), not caused by this ticket.

(Superseded by the evidence after Codex round 1, below.)

### Codex round 1 — not clear (9 findings)

[codex-review-04.md](../reviews/codex-review-04.md), on `72c16d75`. Codex ran: build, 137 unit tests, MachineList UI with captures +
TemplateMachines 13/13 — exit 0; the scan test alone 0/1. Each finding, its fix and its test (fixes in `07baebc8`):

1. **P2 — a hidden search still filtered and prefilled** (a template switched to a gym with no machines; the last machine
   deleted while searching). The text is cleared when its field goes away (every list) and when a template switches gym; a
   prefill needs a visible "No machines match". Tests: `testATemplatesSearchBelongsToItsGym`,
   `testDeletingTheLastMachineWhileSearchingClearsTheSearch`.
2. **P2 — plurals and typos let in unrelated machines in a small list** ("press" → Cybex *Prest*ige, "toes" → "to…"). A
   plural never cuts a word's own s (-ss, -us, -is) nor below three letters; a typo is measured against **whole** words only
   (the start of a longer word with one letter changed is another word). Test: `inASmallListAFallbackNeverFindsAnUnrelatedMachine`
   (the Prestige Row alone, Torso Rotation alone, and the whole catalog without its "press" machines).
3. **P2 — "hammerstrength" searched but filled Exercise.** Makers are recognised written together, as search reads them;
   the Equipment sheet uses the prefill's exercise when the card has none. Test: `theTypedTextGoesWhereItBelongs` (four makers).
4. **P2 — search hid "Log as Dumbbell Bench Press instead".** The dumbbell slot matches its counterpart's name too, read from
   the exercises already loaded (no fetch in the row any more). Test: `testSearchKeepsTheDumbbellCounterpart`.
5. **P2 — the D19 lock note went with the free weights.** It is its own section now. Test: the Equipment-sheet test checks it
   after a search that hides every free weight.
6. **P2 — unnamed bests under Cable & multi-use and Other.** Those rows show their last use only; a body part's rows keep that
   body part's best. Test: `testGymPageGroupsByBodyPartByDefault` (Cable Station: no best, its clock; Chest Press 2: a best).
7. **P2 — repeated work while typing.** The gym page resolves the exercises once per evaluation, works out each group's
   exercises once (not per row), and keeps its visits with the history-derived `use` (not per keystroke); the Equipment sheet
   builds each entry once for the search and the groups. Left as before, and cheap: `historySignature` (one string per finished
   workout, what the page has always compared to rebuild its history).
8. **P2 — the scan test and the claims.** The test goes back to the top before looking down; the Evidence above is corrected.
9. **P3 — the AccessibilityL "groups" capture showed the end.** It reaches the search (the grouping is a menu at that size).

Round 1's fixes, the same scope again in full on the fixed code (`07baebc8`; test-only and doc commits since), plus the three new
UI tests and DumbbellCounterpartUITests (its row changed): 120 tests, `/tmp/machine-updates/runs/t04-ui-selection-final.txt`.
Captures in `captures/04` replaced from this run.

```
Verified: Unit plan — 1513/1513, exit 0, /tmp/machine-updates/runs/t04-unit2.xcresult (07baebc8)
Verified: UI scope — 119/120, /tmp/machine-updates/runs/t04-ui2.xcresult (07baebc8, exit 65 for the one below); MachineListUITests 11/11, DumbbellCounterpartUITests and the scan test passed
Verified: MachineListTests 14/14 (t04-unit-r1c), including the small-list near misses
Not verified: FloodlightExercisesUITests.testMachinePageExerciseRowOpensTheExercise — fails the same way on main ab009927 (t04-main-exercises; a hang, deferred work); VoiceOver's spoken order of the group headers; the phone
Known flaky: none seen in this run
```

### Codex round 2 — not clear (3 findings)

[codex-review-04b.md](../reviews/codex-review-04b.md), on `f9ca8d48`, by a new Codex session, `term_d43be881-4545-4046-95f2-3b641f26c6ab`
(the first reached its context limit). Round 1's nine fixes confirmed. Codex ran: build, 75 unit tests, 13 UI tests — exit 0.

1. **P2 — the dumbbell button could log another row than the one the sheet named** (two rows sharing the counterpart's id:
   the sheet resolves through `ExerciseByID`, the tap took the first fetched). `switchToDumbbellCounterpart` resolves the
   same way. Test: `DumbbellExercisesTests.aSharedCounterpartIdSwitchesToTheRowTheSheetNames` (a lower and a higher name).
2. **P2 — an inferred singular still matched the start of a word** ("legs" → Legend Fitness, "plates" → Platform). A
   singular counts only as a whole word or two written together. Test: the two single-machine cases in
   `inASmallListAFallbackNeverFindsAnUnrelatedMachine`; the catalog's "rows", "presses", "curls" tests still pass.
3. **P3 — the last-machine test would pass with the old code** ("chest" fills nothing anyway). It now searches "chest
   press", checks New Machine opens empty, saves another machine and checks the search is empty and the row shows.

Fix check: Unit plan 1514/1514, exit 0 (`t04-unit3`); MachineListUITests + DumbbellCounterpartUITests 12/12, passed (`t04-ui3`).

**Final evidence, by commit.** Round 2's fixes (`197395b1`) changed `MachineSearch.matches` (inferred singulars) and
`WorkoutSession.switchToDumbbellCounterpart`. The only UI tests that reach either (`machineSearch`, `logAsCounterpart`) are
MachineListUITests and DumbbellCounterpartUITests, so those two were rerun on `197395b1`, not the hour-long scope.

```
Verified: Unit plan — 1514/1514, exit 0, /tmp/machine-updates/runs/t04-unit3.xcresult (197395b1, the final app code)
Verified: MachineListUITests + DumbbellCounterpartUITests — 12/12, /tmp/machine-updates/runs/t04-ui3.xcresult (197395b1)
Verified: the whole UI scope — 119/120, /tmp/machine-updates/runs/t04-ui2.xcresult (07baebc8: round 1's fixes, before round 2's two small changes)
Not verified: the whole UI scope on 197395b1; FloodlightExercisesUITests.testMachinePageExerciseRowOpensTheExercise (fails the same on main ab009927, which already holds tickets 01–03 — not compared with build 23's 6534e3ae); VoiceOver's spoken order of the group headers; the phone
Known flaky: none seen in the final runs
```


### Codex round 3 — clear

[codex-review-04c.md](../reviews/codex-review-04c.md), on `197395b1`: round 2's three findings resolved, no new ones. Codex ran:
build, MachineListTests + DumbbellExercisesTests 34/34, the deletion test + DumbbellCounterpartUITests 2/2 — exit 0. It noted
an "Invalid frame dimension" runtime warning in New Machine and scan flows that predates this diff (also in `t04-ui2`); not
isolated.

## Left for the user

- Look at the lists ([captures](../captures/04/)): grouped Chest … Core, Cable & multi-use, Other; search on top. New wording:
  "Search machines", "No machines match “…”", "For <exercise>" (the Equipment sheet), "Cable & multi-use", "Other".
- On the phone: type "chest", "nautilus", "hammer" in Add Exercise → Machines at your gym.
- Not done here, said so: rows keep their current text size (D101's smaller rows were for New Machine and the scan page);
  VoiceOver's spoken order of the headers was not listened to.
