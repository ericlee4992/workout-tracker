# 02 — Machine rows: exercise on top, model underneath (one-exercise machines)

Status: **done** — Claude implemented (branch `ericlee4992/machine-row-order` off `main` `02cf518b`); Codex
(`codex/gpt-6.2-astra`, agent `417ed00b`) clear in round 3; merged into `main` 2026-12-05.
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

## Progress

- 2026-12-05: implemented (Claude) on `ericlee4992/machine-row-order`, after machine-settings 02 merged (`02cf518b`).

## Resolution (implementer's notes)

- **Rule (D98)** — `MachineRowText` in `Domain/MachineDraft.swift`: a machine with **no catalog model** that offers
  **exactly one exercise that still exists** reads that exercise over its Model; anything else reads as before
  (`MachineSubtitle`, unchanged). "Offers" = `offeredExerciseIDs(stationWide: [])` — its own list plus its own D93
  links; a model-less machine is never a cable station (`CableStation.contains` requires a model), so no station-wide
  links apply. This is the list `WorkoutSession.exercisesFor(machine:)` resolves, so a one-exercise row is exactly a row
  that adds its exercise on a tap. An exercise named like the Model is not repeated. `MachineSubtitle.text(for:)` (no
  callers left) removed.
- **One own + one added exercise** reads as a station (Model on top, its own list under it), per the agreed rule
  "several → unchanged"; the added exercise is listed on the machine page, as today. Unit case
  `oneOwnPlusOneAddedIsSeveral` and the real-machine test with a link.
- **Where:** `MachinePickerSheet` (Equipment), `AddByMachineSheet` (Add Exercise → Machines), `TemplateMachinesTab`
  (VoiceOver label in the shown order for the D98 case; others keep `machine.label`), `GymDetailView` (the Model line
  in the secondary colour, like a catalog model), and the card pill (`ExerciseEntryCard.machineRow`). The pill uses the
  machine's own one exercise, not the entry's (an entry can sit on any machine): the entry's exercise when it is that
  one, else one fetch per machine change (`.task(id:)`, cached in `@State`); a failed or empty fetch leaves the pill as
  before (the Model alone).
- **Order:** the four lists sort by the line each row shows (`MachineRowText.sorted`, same `<` comparison as
  `Gym.activeMachines`, then the second line, then id) — "Leg Extension / Hammer" sits under L. With no D98 row the
  order is unchanged (unit-tested). The gym list's A–Z mode follows; its Exercise and Body-area groupings are by the
  machine's exercises as before.
- **Not changed (decided):** the machine page title and Name field (the machine's name, `label` = the Model, editable
  there); History, charts and the finish summary (frozen D23 labels); Templates' equipment caption, New Exercise's
  "Use … at <machine>", deletion/restore rows, Correct Model, the scan's result — all name the machine by its label.
  Accessibility identifiers stay on `machine.label` (`machineOption.<label>`, `machineRow.<label>`).
- **Fixture:** `-uiTestDesignTypedMachines` (guarded by `fixtureIsEnabled` through `DesignSampleFixture.isEnabled`):
  "Hammer" (Leg Extension), "Nautilus" (Machine Shoulder Press; the live shoulder press is put on it), "Hammer
  Strength" (Lat Pulldown, Seated Row) — no model, with a category, as New Machine saves them.
- **Tests:** `MachineRowTextTests` (one, several, catalog, catalog name = label, none, exercise = Model, own+added,
  missing exercise, real machines incl. a link, the sort, agreement with `exercisesFor`); `MachineRowOrderUITests`
  (Add Exercise → Machines: Hammer reads Leg Extension over Hammer, the station and a catalog row as before, a tap adds
  Leg Extension; the Equipment sheet's row — texts below the sheet's bar only; the gym list; the pill's VoiceOver label
  in order; captures).
- **Captures:** [`captures/02/`](../captures/02/) — `sum02-add-machines-*` and `-more-*` (Add Exercise → Machines),
  `sum02-equipment-*` and `-more-*` (Equipment sheet), `sum02-card-pill-*`; light/dark × Default/AccessibilityL.
- **Docs:** D98 (D96's row rule amended, marked), SPEC (machine section). README unchanged (it does not describe how
  rows read).

## Verification (2026-12-05, WT-Floodlight `9E822EF6…`, build `/tmp/wt-rms-dd`)

Scope (DEVELOPMENT: display change on shared rows + a domain rule): the Unit plan whole; `MachineRowOrderUITests`;
every UI class that opens a changed list or the pill — CoreLoop, ExercisePreset, FloodlightGyms, GymsFlows,
MachineDeletion, MachineLink, NewMachine, TemplateMachines, FloodlightScan — and AskAI's ten scan-identity tests that
check the gym's machine rows.

```
Verified: Unit plan — 1432/1432, exit 0, /tmp/wt-mro-unit.xcresult
Verified: MachineRowOrderUITests — 7/7, exit 0, /tmp/wt-mro-ui7.xcresult (captures in captures/02/)
Verified: the UI scope above (2 parallel workers) — 79/80, exit 65, /tmp/wt-mro-ui8.xcresult; the one failure rerun
  alone 2/2 passed, exit 0, /tmp/wt-mro-ui9.xcresult
Not verified: VoiceOver by ear (labels checked by test: the pill's reads exercise then Model; list rows read their
  texts in order); a real D96 machine on the phone
Known flaky: FloodlightGymsUITests.testCaptureEditorsDarkDefault — "This screen should be searchable" in the catalog
  model picker (Correct Model…, unchanged here) under parallel load; passes alone; not filed
```

### Codex round 1 — not clear (4 × P2, 2 × P3)

[Report](../reviews/codex-review-02.md) (agent `417ed00b`; its runs: Unit 1432/1432, MachineRowOrder 7/7 + NewMachine 10/10,
exit 0; a SwiftData probe and a hosted card test reproduced findings 1–5). Fixes:

1. **P2 — the pill counted stored ids before resolving them.** `MachineRowText.singleOfferedID` is gone; the pill is now
   `EquipmentPill` (`ExerciseEntryCard.swift`), whose `@Query` fetches exactly the machine's offered ids and runs the
   lists' rule (`MachineRowText.make`) on what resolves — a dangling id does not count. Test
   `aDanglingIDDoesNotMakeASecondExercise` (row and tap agree on one).
2. **P2 — a stale cached name after switching machines.** No cache: the pill's query observes the exercises, so a rename
   shows at once and a switch re-queries. UI test `testSwitchingTheMachineRereadsThePill` (the shoulder press moved to
   Hammer reads "Leg Extension, Hammer", nothing of the old pill).
3. **P2 — rows sharing an id named differently per screen.** `ExerciseByID.resolve/names` (lowest name, then lowest
   persistent id, whatever the fetch order) feeds all four lists, the pill and `WorkoutSession.exercisesFor`. Test
   `rowsSharingAnIDResolveTheSameWay` (both insertion orders; the tap adds the row the list names).
4. **P2 — same-named machines could reorder.** `MachineRowText.sorted` breaks equal top lines by incoming order
   (`Gym.activeMachines`'), not subtitle/id. Test `sameNamedMachinesKeepTheirOrder` (both orders kept).
5. **P3 — the fixture ignored `launchVariants`.** Gated `launchVariants && typedMachinesIsEnabled`. Not unit-tested:
   the fixture reads the process's launch arguments, which a unit test cannot set; the line is the same gate every
   other variant uses.
6. **P3 — AccessibilityL Equipment captures missed the station.** The capture now drags either way until "Hammer
   Strength" and "Leg Extension / Hammer" are both in the sheet (asserted), shoots `sum02-equipment-more-*`, then
   `sum02-equipment-nautilus-*` for "Machine Shoulder Press / Nautilus"; all retaken. Also: the catalog check in the
   Add Exercise test now asserts "Leg Press" over its model, not presence only.

Verification of the round-1 fixes (WT-Floodlight):

```
Verified: Unit plan — 1435/1435, exit 0, /tmp/wt-mro-t2.xcresult (with the three new regression tests)
Verified: MachineRowOrderUITests — 8/8, exit 0, /tmp/wt-mro-ui11.xcresult (captures retaken)
Verified: NewMachine, CoreLoop, FloodlightLive UI classes (every card shows the new EquipmentPill; 2 workers) —
  38/39, exit 65, /tmp/wt-mro-ui12.xcresult; the failure rerun alone 2/2 passed, exit 0, /tmp/wt-mro-ui13.xcresult
Not verified: a rename seen live by a UI test (the pill's query observes the exercises; no cache is left to go stale);
  the fixture's launchVariants gate by a test (launch arguments cannot be set in a unit test)
Known flaky: FloodlightLiveUITests.testCaptureLiveChartLightAccessibility — the chart sheet's variation picker did
  not appear within 5 s under parallel load (FloodlightLiveUITests.swift:291, the chart, not the pill); passes alone
```

### Codex round 2 — not clear (2 × P2)

[Report](../reviews/codex-review-02b.md) (its runs: Unit 1435/1435, MachineRowOrder + NewMachine 18/18, exit 0; its hosted
card probe — rename, switch, dangling id — passed; round-1 fixes 1–6 confirmed). Fixes:

1. **P2 — the equal-name tie was not stable across launches** (`String(describing: persistentModelID)` carries a
   per-process part; Codex saw 7/3 over ten launches). `ExerciseByID` now compares `PersistentIdentifier`s natively.
   Test `rowsSharingANameAndAnIDResolveStablyAndGroupWhereTheTapGoes` (both insertion orders: the resolved row and the
   tap's row are the native minimum). A same-process test cannot reproduce a per-launch difference; the fix follows
   Codex's ten-launch probe, which the native comparison passed 10/10.
2. **P2 — the gym list grouped a machine from the raw query.** `GymDetailView` builds its rows' exercises, groups and
   the sections' history filter from `resolvedExercises` (`ExerciseByID`), the same rows the machine row and a tap use.
   The same test checks `MachineBrowseRow`'s body area against the tapped row's (the view wiring itself is the one line
   that passes `resolvedExercises`).

Verification: build exit 0; Unit plan 1436/1436, exit 0, `/tmp/wt-mro-t3.xcresult`; FloodlightGyms + GymsFlows UI
classes 16/16, exit 0, `/tmp/wt-mro-ui14.xcresult`.

### Codex round 3 — clear

[Report](../reviews/codex-review-02c.md): both round-2 findings resolved at `9a228995` — ten launches selected the same record;
a hosted gym screen grouped the machine under the tapped row's body area in both save orders; `MachineRowTextTests`
13/13 (exit 0); the author's Unit and gym UI results inspected. Not verified: VoiceOver by ear, a real D96 machine on
the phone. No stored-format change: no Gate S for this ticket (machine-settings 02's Gate S stands).
