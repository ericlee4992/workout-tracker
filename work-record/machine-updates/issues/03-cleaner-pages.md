# 03 — The scan result and Add Machine pages, redrawn

Type: feature
Status: done — merged 2026-12-20 (branch `ericlee4992/machine-03-cleaner-pages`, Codex clear in round 3; [overnight rules](../overnight.md)); D101. Phone look open (overnight log, For the user)
Driver: Orca
Implementer: Claude; Reviewer: Codex.
Spec: [machine updates](../spec.md)
Design: [combined](../captures/00-options/machine-pages-final-e57.png) — the user's picks, 2026-12-20.

## What changes (amends how D96's three answers look, not what they mean)

- **After a scan:** a small photo beside the model and category; Exercises as one line each (name, body part, ✕) with Add
  exercise at the end; then Model and Category. "Retake photo" under the main button.
- **Every scan uses this page** (the user, 2026-12-20: "make sure this new design applies for any scan, not just for cable
  machine scans"): one exercise, several, and not identified ([drawn](../captures/00-options/scan-any-machine-a83.png)), and
  wherever a scan starts — a workout, a gym's page, a template, the Equipment sheet, Ask AI's equipment step.
- **Add Machine:** Scan Machine as the black button, then "Or type it in": Exercise, Another exercise, Model, Category, Unit in
  one list.
- **Category on both pages:** five buttons in one row, picked in place: Pin stack, Plates, Cable, Rack, Bodyweight. Tapping
  the picked one clears it. The full names stay for VoiceOver and on the machine's own page.
- **Smaller text:** 15 pt rows and 13 pt labels, instead of 20 pt headings and fields.

## Must survive

Every D96 rule the old page showed: an existing exercise is used, never copied; a new name says "New exercise" and offers
close names; several exercises with one name are each offered; "Already at <gym>" (until ticket 06); answers locked after a
save that could not be handed back; a failed save keeps everything; not identified still says so. "Your exercise …" under each
row goes: the body part on the line already says it.

## Care

Rows are at least 44 pt tall (the drawing's are 38). At the large text sizes rows stack, and the category buttons wrap.

## Done when

The user has seen the real screens, default and AccessibilityL, light and dark; the D96 unit and UI tests pass, updated for the
new layout; Codex clear.

## Notes from ticket 01

- The photo reaching the result page is already cut to what the camera showed (tall, about 1:2). `ScanPhotoTile` fills its frame, so a
  small square shows the photo's middle.
- The simulator's scan shows a drawn machine (`ScanFixture.scene`) through the same path as the real camera.
- `ScanPhotoHero(whole: true)` is Scan Machine's; Scan Food uses the same view without it.

## Notes from ticket 02

- A workout with several exercises opens on one card (D100): a UI test that needs another exercise's rows calls `app.openCard("<name>")` first
  (`LiveWorkoutHelpers`). The live sample opens on the Seated Chest Press.
- Choosing equipment before a set is logged empties the sets filled from the old machine's history; an edited set is kept whole.
- The two real Lock Screen card tests (`FloodlightSystemUITests`) need the simulator restarted first on iOS 27.3 ([deferred work](../../deferred-work.md)).
- Check which classes a run really contained in its xcresult, not in the command: a selection edited by script once missed a class.

## Built (2026-12-20, overnight; D101)

Branch `ericlee4992/machine-03-cleaner-pages` from `origin/main` `0c47d33d`. Codex: the one terminal of the run,
`term_881d4a0b-cd31-4274-ad51-4dbc03025af4`.

- **`MachineDraftFields`** (shared by both pages) is now plain rows in grouped cards with two arrangements: `.scan`
  (an Exercises card — name, body part / "New exercise" / "Choose one", ✕; Add exercise — and a Machine card with Model
  and Category) and `.form` (one card: Exercise, Another exercise, Model, Category, Unit). The body part comes from the
  exact match of the row's text as it stands (`MachineDraft.match` → that id), never a first match or an older choice.
- **Category:** `CategoryButton` (glyph over `EquipmentCategory.shortLabel`; VoiceOver reads `label`) in
  `CategoryButtonsLayout`: one row when they fit, the narrow ones raised to one width (`levelled`), otherwise wrapped.
  `TypeChip`, the full `label` and the machine page's own picker are unchanged.
- **`ScanResultStep`:** a 52 pt photo beside the title (the Model as it stands; "Not identified"; "Model not read") and
  the category · gym; "Already at …" kept; "Retake photo" (a quiet line, `scanRescan`) under the main button.
- **`NewMachineForm`:** Scan Machine as the `PrimaryButton`, "Or type it in", the fields with the Unit row.
- **Every scan** already lands on `ScanResultStep` (`IdentifyEquipmentSheet`, which a workout, a gym, a template, the
  Equipment sheet and Ask AI all open); nothing else shows a scan's answers (`ScanExercisePicker` is the machine page's
  "Change exercises").
- **Test fixture:** `-uiTestTerraStation`, a cable station with six seeded exercises (the drawing's), so the
  several-exercise page is tested and captured.
- Accessibility identifiers are unchanged, so the other UI tests needed only their text checks: "Your exercise" →
  the body part ("Chest"); "Check what it read" → the Model, category and gym in the title; New Machine's existing name
  → no "New exercise" line (and it is logged under the existing exercise's own name). The "In your workout: …" check
  went with the line; the logged card still checks the machine's name.
- **README** was read and needs no change: its text (a new machine is what you do on it, who makes it and its category)
  still holds, and none of its screenshots shows these two pages.

### Decisions (overnight, with Fable)

- **The title follows the Model as edited**, so the two never disagree; "Not identified" stays while the scan found
  nothing, even after typing (the ticket: "not identified still says so"). A generic answer (an exercise, no maker)
  says "Model not read — Type it in below".
- **New Machine marks only a name that needs a choice** ("New exercise", or how many share it). An existing name has no
  line: the drawing's filled row has none, and a body-part line made the row two lines tall (Fable).
- **At six exercises Add exercise stays, dimmed, with "Up to 6"**: the drawing shows it after six, and D56's limit of six
  stands, so the page says why it does nothing (Fable).
- **The photo stays beside the title at large text** so the first exercises are still on the first screen (Fable).
- **The other scan steps keep "Take another photo"** (identifying, error): the ticket redraws the result page only.

### Screens

[captures/03](../captures/03/): New Machine empty, filled, a new name; the scan of a cable station (at AccessibilityL
also its end, with Retake; at the default size the whole page fits, so its two shots are the same), one exercise, nothing identified — light and dark, default and AccessibilityL
(`NewMachineUITests.testCaptureMachinePages*`). Compared side by side with the two drawings; Fable's second opinion:
every page reads within 2–3 seconds except New Machine with a new name, which was then changed (the line now sits
left-aligned above its offers, and existing names have no line).

## Review

### Codex round 1 — not clear (5 findings)

[codex-review-03.md](../reviews/codex-review-03.md), on `ecfb3cd3`. Codex ran: build, MachineDraftTests 25/25, NewMachine +
FloodlightScan 35/35, AskAI's routine scans 2/2 — all exit 0.

1. **P2 — a pick among exercises sharing a name came back after clearing and retyping it.** Fix: `MachineDraft.rename`
   drops the pick whenever the name stops saying it (case, accents and spacing aside); both pages type through it.
   Test: `aRetypedSharedNameAsksAgainButACosmeticEditKeepsThePick`.
2. **P2 — the body part was looked up by id alone**, so two options sharing an id could show the other's. Fix:
   `MachineDraft.matchedOption` (id and name, the same order as `match`); the chooser's chips the same way; one id
   under one name twice is one exercise, and close names are one chip per exercise. Test:
   `aSharedIDShowsTheTypedNamesOwnBodyPart` (both orders).
3. **P2 — rows under 44 pt at the small text sizes** (the scaled minimum shrank). Fix: `rowHeight = max(44, scaled)` for
   every row. Checked by reading: the minimum can no longer go below 44; not measured on screen at the small sizes.
4. **P2 — Retake was reachable while typing at accessibility sizes, and a locked unidentified hero still said "Fill it
   in, or retake the photo".** Fix: one `canRetake` (no field focused, not locked) for both places; locked, the hero
   says only the gym. Tests: `testRetakeIsHiddenWhileTypingAtAccessibilitySize`, `testLockedAnswersOfferNoRetake` (a
   test-only `-uiTestTerraHandBackFails` makes the hand-back fail after the save).
5. **P3 — the dark captures showed the earlier design; AccessibilityL never reached Retake.** Fix: the capture test now
   checks Add exercise at six (off, "Up to 6"; ✕ frees a place, a new line fills it), scrolls to Retake at
   AccessibilityL, and every capture is replaced from the final run.

Fix check: MachineDraftTests + the two new UI tests + the AccessibilityL capture — 30/30, exit 0,
`/tmp/machine-updates/runs/t03-fix1.xcresult`.

## Evidence

Scope (DEVELOPMENT → Verification scope, chosen once): the Unit plan, and these UI tests of New Machine and the scan's
result — NewMachine, FloodlightScan, MachineDeletion, ExercisePreset (whole classes), AskAI's 14 scan tests,
TemplateMachines' station pick (2), FloodlightGyms' editor captures (4) and CoreLoop's gym-settings test; selection in
`/tmp/machine-updates/runs/t03-ui-selection.txt`, the classes checked in the xcresult. WT-Floodlight, iOS 27.3. Not
run: the Review plan's screenshot suites (CodexScreenshot, RedesignScreenshot), which type into the same fields the
scope already types into, and AskAI's two scans during routine setup (`AskAIUITests` 222–251; Codex ran them on
`ecfb3cd3`: 2/2, exit 0). First run on `ecfb3cd3`: Unit 1496/1496, UI 62/62, both exit 0 (`t03-unit1`, `t03-ui1`).

```
Verified: Unit plan — 1498/1498, exit 0, /tmp/machine-updates/runs/t03-unit2.xcresult (d0d40ebb, round 1's fixes)
Verified: the UI scope above — 64/64, exit 0, /tmp/machine-updates/runs/t03-ui2.xcresult (d0d40ebb, round 1's fixes); captures/03 is from this run
Verified: Unit plan — 1499/1499, exit 0, /tmp/machine-updates/runs/t03-unit3.xcresult (c950389c, the final app code)
Verified: the UI scope above — 64/64, exit 0, /tmp/machine-updates/runs/t03-ui3.xcresult (c950389c, the final app code)
Not verified: VoiceOver's spoken output; rows at the small text sizes measured on screen (the 44 pt floor is read from the code); a real camera and real AI answers (the fixtures stand in)
Known flaky: none seen
```

### Codex round 2 — not clear (2 findings)

[codex-review-03b.md](../reviews/codex-review-03b.md), on `3171c8c8`. Round 1's five fixes confirmed (Codex measured the rows at
44 pt from Extra Small up). Codex ran: build, MachineDraft + MachineRowText 40/40, NewMachineUITests 16/16 — exit 0.

1. **P2 — rows sharing an id *and* a name with different body parts still showed whichever the fetch returned first.**
   Fix: `ExerciseNameOption.options(from:)` builds both pages' options, one per id and name, keeping the row `ExerciseByID`
   picks (lowest persistent id) — the row a machine tap adds. Test: `rowsSharingAnIDAndANameShowTheRowATapAdds` (both
   insertion orders × both fetch orders, with a second "Press" and the shared one picked).
2. **P3 — the evidence said "every UI test" and "two scroll positions".** Fix: the Evidence names the selection (and
   AskAI's two routine-setup scans, which Codex ran); Screens says the default-size station page fits whole, so its two
   shots are alike.

Fix check: MachineDraftTests + MachineRowTextTests + two NewMachine UI tests — 43/43, exit 0, `t03-fix2.xcresult`; Unit
plan 1499/1499, exit 0, `t03-unit3.xcresult`.

### Codex round 3 — clear

[codex-review-03c.md](../reviews/codex-review-03c.md), on `c950389c`: both round 2 findings resolved, no new ones. Codex ran:
build, MachineDraft + MachineRowText 41/41, exit 0, and inspected `t03-fix2` and `t03-unit3`. The full UI scope was then
run once on that code: 64/64, exit 0 (`t03-ui3.xcresult`).
