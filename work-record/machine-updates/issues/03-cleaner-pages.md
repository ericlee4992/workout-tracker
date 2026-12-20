# 03 — The scan result and Add Machine pages, redrawn

Type: feature
Status: ready-for-agent — the user's go 2026-12-20 ([overnight rules](../overnight.md))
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
