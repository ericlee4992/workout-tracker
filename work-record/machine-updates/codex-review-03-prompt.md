# Codex review — machine updates 03 (round 1)

You are the independent reviewer (T6). Claude implemented. Repository:
`/Users/ericlee06/orca/workspaces/Health App/machine-updates`, branch `ericlee4992/machine-03-cleaner-pages`.
**Diff range: `0c47d33d..HEAD`** (the tip named in the message that sent you here).

## Read first

- `AGENTS.md` (workflow, self-check list, "What the reviewer reruns").
- The ticket: `work-record/machine-updates/issues/03-cleaner-pages.md` — "What changes", "Must survive", "Care",
  "Done when", and the "Built" section with its decisions.
- `docs/DECISIONS.md` **D101** (new) and **D96** (what the three answers mean; D101 must change only how they look),
  D98, D99; `docs/SPEC.md` § "A new machine (D96)".
- The user's drawings: `work-record/machine-updates/captures/00-options/machine-pages-final-e57.png` and
  `scan-any-machine-a83.png`; the real captures in `work-record/machine-updates/captures/03/`.

## Questions

1. **Nothing D96 meant is lost** (`WorkoutTracker/Features/Gyms/MachineDraftFields.swift`). Walk each "Must survive"
   rule against the new code: an existing exercise is used, never copied; a new name says "New exercise" and offers
   close names; several exercises with one name are each offered (and a pick sticks only while the name matches);
   "Already at <gym>"; answers locked after a save that could not be handed back (`locked` / `saved`); a failed save
   keeps everything; not identified still says so. Is any state now unreachable or unreadable?
2. **The wrong record.** The row's body-part tag (`tag(for:index:)`) and the form's status (`formStatus`) must come
   from the exact match of the row's current text, not a first name match or a stale `chosenID`. Check with two
   exercises sharing a name, a renamed row after a pick, and a user-made exercise with no body area.
3. **✕ and Add exercise.** ✕ now shows on the scan page's only filled row (`removeButton`): removing it must leave one
   empty row, drop the catalog link as D96 says (`linkHolds`), and never remove a different row. At the limit
   (`exerciseCapacity`, including a linked catalog model with more than six) Add exercise is shown disabled with
   "Up to N" — can it ever add past the limit, or be disabled below it?
4. **The hero title** (`WorkoutTracker/Features/Gyms/Scan/ScanResultStep.swift`, `notIdentified`, `heroTitle`,
   `heroDetail`): is "Not identified" shown exactly when the scan found nothing, including when New Machine's seed
   filled the Model? Can the title disagree with the Model row?
5. **Category buttons** (`CategoryButton`, `CategoryButtonsLayout`, `levelled`): tapping the picked one clears it;
   VoiceOver reads the full name with the selected trait and the "Category" header; the layout never overflows or
   overlaps at any Dynamic Type size (xxxLarge is not an accessibility size), and wraps by fit. Is `levelled` right
   for every input (all equal, one very wide, total wider than the space)?
6. **Large text and screens.** Rows at least 44 pt; at AccessibilityL rows stack and nothing needed is truncated
   (long Model names wrap); Retake photo reachable at accessibility sizes (end of the scroll) and hidden while typing
   and when locked; dark mode. Compare `captures/03` with the drawings: anything the user would read as wrong?
7. **Every scan uses this page**: confirm no other screen shows a scan's answers (a workout, a gym's page, a template,
   the Equipment sheet, Ask AI's equipment step all open `IdentifyEquipmentSheet`).
8. **Tests and claims.** The changed UI assertions (`NewMachineUITests`, `FloodlightScanUITests`) must be as strong as
   before, not weaker; the new `-uiTestTerraStation` fixture is test-only (`TerraAccess.fixture`). Do the ticket, D101
   and SPEC say more than the code does?

## What to run

Build, the affected unit tests (`WorkoutTrackerTests/MachineDraftTests`, or the Unit plan), and in round 1 the
focused UI classes: `NewMachineUITests` and `FloodlightScanUITests` (add others from the author's scope if you see
risk). Use **WT-Redesign-2** (`EB4328A1-87BD-4850-A3B2-A6E604701F1C`) with `-derivedDataPath /tmp/wt-03-codex`;
leave WT-Floodlight and WT-iPhone27 alone. On iOS 27.3 run `scripts/prepare-test-simulator.sh EB4328A1-87BD-4850-A3B2-A6E604701F1C` first.

The author's evidence (inspect it): `/tmp/machine-updates/runs/t03-unit1.xcresult` (Unit plan) and
`/tmp/machine-updates/runs/t03-ui1.xcresult` (the UI scope: NewMachine, FloodlightScan, MachineDeletion,
ExercisePreset, the scan tests of AskAI, TemplateMachines' station pick, FloodlightGyms' editor captures, CoreLoop's
gym settings test); its selection is in `/tmp/machine-updates/runs/t03-ui-selection.txt`.

## Rules

Modify nothing but the report. No phone, Apple account, backups, deploys or desktop control.

## Report

Write `work-record/machine-updates/codex-review-03.md`: numbered findings, each with severity P0–P3, file:line, the
failure scenario and a suggested fix; what you ran, with counts and exit codes; the last line exactly
`Verdict: clear` or `Verdict: not clear`.
