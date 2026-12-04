# 01 — An unidentified scan: name the exercise, name the machine, pick a category, done

Status: **done** — D96, Codex clear (round 2), merged 2026-12-04. UI-first; Claude implements, Codex reviews (T6).
Type: task
Driver: Paseo
Worktree: `~/.paseo/worktrees/1qmeipq9/simple-unknown-machine` (Paseo workspace `wks_68165e2c84ed3823`), branch
`ericlee4992/simple-unknown-machine` off `origin/main` `2c72a0fe`.
Decision: **D96** (to be written once the user has answered the questions below).

## The user's request (2026-12-04, their words, lightly trimmed)

> Right now, mid-workout, when you tap 'add exercise' and 'add new machine,' you go to scan the machine. If you scan it
> and the result comes back as 'machine not found' (meaning it doesn't identify the manufacturer), it takes you to a
> page where you can enter a name, but it's unclear what that name is for: are you entering the name of the exercise or
> the manufacturer? Then it takes you to a catalog modal, and if you press that, it opens a list of a bunch of different
> models where you can add a new model if none match. This whole process is just too complicated.
>
> I want it to work like this: after scanning, if the machine and manufacturer are identified, that's great. But if the
> manufacturer or exercise isn't identified, you should be able to just name the exercise, name the machine, and choose
> a category right there on the spot, like in the catalog modal, and that's it.

## Current flow (captured 2026-12-04, `main` `2c72a0fe`, WT-iPhone27, fixture `-uiTestTerraUncertain`)

Captures in [`../captures/`](../captures/) (`current-NN-…-default.png` and `-axl.png`), made by
`WorkoutTrackerUITests/UnknownMachineCaptureUITests.swift` (capture only).

| # | Screen | Code | What the user meets |
|---|---|---|---|
| 01 | Add Exercise → **Machines** tab | `AddByMachineSheet` | "Add Machine…" under the gym's machines |
| 02 | **New Machine** form | `MachineEditorSheet` | Label "(e.g. “Chest press by the window”)", **Catalog model: None**, Scan Machine, Choose exercises, Default unit |
| 03–04 | Scan → **result, unidentified** | `ScanResultStep` (fill-form mode) | "Generic" / "Machine" / "Saved as this gym's machine, with no model claimed."; "Couldn't identify this equipment…"; one **Name** field, placeholder "Machine name"; **Exercises → Change exercises**; "Use This Machine" disabled until both are filled |
| 05 | **Change exercises** | `ScanExercisePicker` | the whole exercise list, 0/6 — pick existing exercises only |
| 06 | back on **New Machine** | `MachineEditorSheet` | the name and exercise filled in, **Catalog model: None** still asks to be answered |
| 07 | **Catalog Model** | `ModelPickerView` | ~1,900 models by manufacturer, type chips, "New Model…" |
| 08 | **New Model** | `AddModelSheet` | Manufacturer (Required), Model (Required), **Equipment type** chips, Exercises (link at least one) |

After that: **Add** on New Machine → back to the Machines list → tap the new machine → (one exercise) it is added to the
workout. So naming an unknown machine mid-workout today is 5 screens and ~10 taps, and "Name" never says whether it is
the machine or the exercise; a new exercise cannot be made on this path at all (only picked).

Not captured yet: the **generic** answer (default fixture: the AI's name "Chest press" and one exercise proposed) —
the prototype round shows it.

## Target

The **Final design (D96)** section at the end of this file (after the user's six prototype rounds). The first draft
here ("the identified path stays as it is") was superseded by round 6: every scan now lands on the one editable screen.

## Decisions it touches

- **D56** (AI-first recognition; "ambiguous/blank identity becomes a model-less gym machine, with instance-local
  confirmed exercises"; at most six) — kept: still no fabricated model. The exercise can now be a new one.
- **D59** (gym page / routine Scan adds directly; the form's scan fills the form) — may change: mid-workout "that's it".
- **D88** (Catalog model is the manual / signed-out path) — unchanged; the form keeps it.
- **D24** (seeded rows not user-editable; user models need maker + model + ≥1 exercise) — unchanged.
- **D93** (an existing name is used, not duplicated; links at a machine) — reused for the exercise field.
- **D3** (a typed name is the user's) — the machine name.
- **D7** (machine-first logging) — a one-exercise machine fills the exercise in.
- **D10/D23** (snapshots, history keyed by exact entries) — nothing rewritten.

## Questions for the user (the prototype round)

1. **What "category" is.** The catalog modal's chips are the *equipment type* (Selectorized, Plate-loaded, Cable &
   functional, Rack/Smith & bench, Bodyweight station). Today only a catalog *model* has a type, so an unidentified
   machine would need a new stored field → a **stored-format change and Gate S** before the phone installs it. The
   alternative is the exercise's *body area* (Chest, Back, …), which a new exercise has anyway — no format change.
2. **Where "that's it" lands.** Mid-workout: does the button save the machine **and start logging** the exercise in
   the workout (skipping New Machine, the Machines list and the tap on the new machine), or return to the form?
3. **One exercise or several.** One field, or "+ Another exercise" (a cable station serves several)?
4. **Maker read but no exercise / no model match.** Keep optional Maker and Model fields on this screen, or drop them?
5. **Scope.** The same result screen serves the gym page's Scan Machine, AI routine setup and every New Machine form
   (mid-workout ×2, Templates' machines tab, gym page). Proposed: the new screen everywhere the result appears.

## Constraints for the build (self-check list)

- **One save:** a new exercise and the machine are saved together; Cancel anywhere leaves no exercise and no machine
  behind; a failed save keeps everything typed (GymCreation/GymAddAttempt is the precedent: a retry resolves the same
  rows, never a second exercise or machine).
- **No duplicates by first match:** the exercise field matches with `ExerciseNames.comparable` like New Exercise;
  two exercises sharing a name each get their own choice (D93), never "the first".
- Empty names: the button stays off until the exercise and machine names are non-empty (trimmed). A machine name may
  default from the exercise name (to settle in the prototype).
- AccessibilityL stacks the fields and chips; Reduce Motion; VoiceOver labels for each field.
- CloudKit-compatible storage (optional attribute, default nil) if question 1 needs a field; migration + backup steps,
  the `StoreFormatGuardTests` fingerprint, export (D28) and the safety copy carry it.

## Acceptance criteria

- **Every scan** (catalog match, maker read, generic, uncertain, several) lands on one screen: Exercise (+ Another
  exercise), Model (required), Category (optional), each labelled; the AI's answer fills them; nothing else to choose.
- **New Machine** (new machines, every entry point): Scan Machine on top, Exercise, Model, Category, Default unit; no
  Catalog model row. Edit Machine unchanged.
- An existing exercise's name (any case/spacing) is that exact exercise, never a copy; two exercises sharing a name are
  each offered, never "the first"; two rows with the same new name make one exercise.
- The machine and any new exercise are saved in **one save**; a failed save keeps everything typed and a retry never
  makes a second machine or exercise; Cancel (form or scan) leaves nothing.
- **Add and Log** (Add Exercise → Machines only) adds the first exercise to the workout on the new machine.
- **Silent catalog link** only when the AI's maker + model resolve to exactly one **seeded** catalog row and Model is
  still the text the scan filled in; the rows then show that model's exercises; removing one of them drops the link,
  adding one links it at this machine (D93). Otherwise no model.
- Category is stored on the machine (new optional field), exported, and shown where a machine's type is shown.
- Machine lists show a model-less machine's exercises under its name; a label equal to its model's name is not repeated.
- Unit tests for the domain rules and the migration (fixture `Build21.store`, `802d4257…`); focused UI tests for the
  form and the scan (Default + AccessibilityL captures); the existing UI tests that add machines updated.
- New exercises made here: load type **weighted**, no body area, no equipment tags (as New Exercise's defaults).

## Test scope (DEVELOPMENT → Verification scope)

Persistence + shared add-machine flow: the **Unit** plan, plus the UI classes that add machines —
FloodlightScanUITests, AskAIUITests, CoreLoopUITests, MachineDeletionUITests, FloodlightGymsUITests,
ExercisePresetUITests, FloodlightAIAccessUITests, CodexScreenshotUITests, RedesignScreenshotUITests — and the new
class. Full UI suite not planned (no release; the impact is bounded by these callers).

## Progress

- 2026-12-04: traced the path; captured the current flow (Default + AccessibilityL); ticket written. Next: prototype.
- 2026-12-04: **prototype** — throwaway `WorkoutTracker/Features/Gyms/Scan/UnknownMachinePrototype.swift` behind
  `-unknownMachinePrototype` (hook in `ScanResultStep.body`, marked `PROTOTYPE (scan-unknown-machine 01)`); nothing
  saves. One screen for the not-identified outcomes: "Not identified" beside the photo; **Exercise** ("What you do on
  it": an existing name shows "Your exercise “…”", a new one "New exercise" with close names offered); **Machine**
  ("How it shows in your gym", follows the exercise name until typed); **Category**; Add Machine. The "Prototype"
  capsule switches Category (equipment type / body area), one or several exercises, and optional maker/model fields.
  Captures in `../captures/prototype/` (Default + AccessibilityL; `proto-07/08` the AI's guess prefilled). Capture
  test passes (exit 0, 2/2). Waiting on the user's answers.
- 2026-12-04 — **the user's answers** (prototype round 1): Category = **equipment type** ("Equipment Type. but for
  'selectorized,' use 'Cable Station'" — wording to confirm: rename the label on this screen only or everywhere, and
  how it sits beside "Cable & functional"); after Add, mid-workout = **save and log it**; exercises = **one, + Another
  exercise**; maker/model fields = **left out**. "Before building, I want to try in simulator myself first" — so no
  build until the user has tried the prototype (running on WT-iPhone27 with the not-identified fixture). Gate S will
  apply (a new optional field on the machine).
- 2026-12-04 — **the user, round 2:** "for exercise, you're supposed to enter exercise name (like chest press, shoulder
  press, leg press, etc) … For Machine, call it 'Model'. Basically people would want to add the manufacturer name (e.g.
  Nautilus, Hammer Strength, Panatta) to make the same chest press distinguishable." Prototype updated: the second field
  is **Model** ("Who makes it — tells it apart", placeholder "e.g. Hammer Strength, Nautilus, Panatta"), it no longer
  copies the exercise name, and a line shows the gym list's name: "Saved at Iron Temple as “Hammer Strength Chest
  Press”" (model + exercise; just the exercise when Model is empty). Captures `proto-09/10` (Default + AccessibilityL),
  capture tests exit 0 (2/2). Open: is Model required; the saved name; "Selectorized → Cable Station" wording; prefill
  Model with a maker the AI read. Seen in the captures, to fix in the build: the keyboard's "Done" stays on screen after
  the keyboard is dismissed (AccessibilityL) — check it on the real screen.
- 2026-12-04 — **the user, round 3:** Model **required**; "doesn't the model name appear below the exercise name?" —
  checked: the workout card shows the exercise, then the equipment row = the machine's label
  (`ExerciseEntry.equipmentDisplayLabel`) over its catalog model, so the machine's name is **the model alone**
  ("Hammer Strength"), not "Hammer Strength Chest Press"; prefill Model with a maker the AI read — **yes**; the
  "Selectorized → Cable Station" wording — **dropped**. Prototype updated (Add off until Exercise and Model are filled;
  "In your workout: Chest Press, on Hammer Strength"). Consequence to handle in the build: the Machines lists
  (`AddByMachineSheet`, `MachinePickerSheet`, gym page, Templates' machines tab) show the label over "No model", so
  two "Hammer Strength" machines would read the same — show a model-less machine's exercises there instead.
  The user also asked how the scan works and whether New Machine's "Catalog model" is still needed. Open, blocking the
  build: shared model vs named only (storage); Add Machine… straight to the scan; what to show when the scan can't run.
- 2026-12-04 — **the user, round 4:** Add Machine… — "Keep the current form, in case someone maybe doesnt scan the machine
  and just want to enter info themself. but lets keep it simple. Keep Scan Machine on top, but also make field for
  entering exercise and model. and the unit as now."; when the scan can't run — "Refer previous answer" (fill the form
  by hand); two gyms' "Hammer Strength" — **no, just a name** (the machine's label + a new optional category field →
  Gate S; D56's no-fabricated-model stays). Prototype: New Machine (`MachineEditorSheet`, new machine only) is now
  Scan Machine on top, Exercise, Model, Category, Default unit, "Add and Log". Captures `form-01…03` (Default +
  AccessibilityL), capture tests exit 0 (2/2). Open: Category on the form; the Catalog model row removed; after an
  unidentified scan from the form, back to the form with what was read.
- 2026-12-04 — **the user, round 5:** Catalog model row on New Machine — **remove it**; Category on the form — **yes,
  optional**; an unidentified scan started from the form — **the scan's own screen** (it saves and logs from there).

## Settled design (D96 draft) — superseded in part by round 6 below

- **New Machine** (every New Machine form, new machines only): Scan Machine on top, **Exercise**, **Model** (required;
  "who makes it"), **Category** (equipment type, optional), **Default unit**; no Catalog model row. Mid-workout the
  button is **Add and Log** (save the machine and the exercise in one save, then log it in the workout); elsewhere Add.
  Editing an existing machine keeps today's Edit Machine form.
- **Scan, identified** (catalog match / new model): unchanged — fills the form (form) or adds directly (gym page).
- **Scan, not identified** (generic / uncertain / several): one screen — Exercise (+ Another exercise), Model
  (required; prefilled with a maker the AI read), Category; mid-workout it **saves and logs** from there.
- **Exercise field:** an existing name (`ExerciseNames.comparable`) is that exercise, never a copy (D93); a new name
  makes one exercise in the same save; close names offered.
- **Model** = the machine's label (shown under the exercise on the workout card). Not a shared model (the user: "just a
  name"); D56's no-fabricated-model rule stands. Machine lists show a model-less machine's exercises under its name.
- **Category** = a new optional `MachineInstance` field (equipment type) → stored-format change → **Gate S**.
- Catalog model remains reachable via "Correct Model…" on a machine's page; an identified scan still links it.
- 2026-12-04 — **the user, round 6:** "we possibly can't have all the machines in the world in the catalog, so
  wouldnt it be better to just have the model fill out the exercise and model … itself? And if it looks wrong user can
  just edit it." Answers: catalog — **link silently** when the AI's maker + model exactly match one catalog row (D1
  fallback, a station's exercise list), dropped if the user edits Model; category — **the AI guesses it** (server
  schema + instructions change → server deploy, installed builds ignore the extra field).

## Final design (D96)

- **Every scan** lands on ONE editable result screen — Exercise (+ Another exercise), Model (required), Category —
  filled in by the AI; the matched / several / new-model / generic result screens and the "Use generic identity" toggle
  go. Model is prefilled with what the AI read ("Life Fitness Insignia Series Chest Press", or just the maker), the
  exercise with its first proposed exercise, the category with its guess. The button saves (gym page: "Add to <gym>";
  from a workout's New Machine: **Add and Log** — machine + new exercise in one save, then logged in the workout).
- **Silent catalog link:** when the AI's maker + model resolve to exactly one catalog row and Model is still the text
  the scan filled in, the machine is linked to that row (its exercises, D24; D1/D8 model layer). Anything else —
  edited Model, no match, several — saves no model (D56's no-fabricated-model rule stands; no user-space "new model"
  from a scan any more).
- **New Machine** (by hand): Scan Machine on top, Exercise, Model (required), Category (optional), Default unit; no
  Catalog model row; Add / Add and Log. Edit Machine is unchanged; "Correct Model…" still picks from the catalog.
- **Exercise field:** an existing name is that exercise (never a copy, D93); a new name makes one in the same save.
- **Model** = the machine's label; **Category** = new optional `MachineInstance` field → stored-format change → Gate S.
- Machine lists show a model-less machine's exercises under its name (two "Hammer Strength" rows read apart).

## Build (2026-12-04)

Commits on the branch: `25bacc94` stored field + migration + export v17 · `587ac6d7` `MachineDraft` / `MachineCreation`
(domain) · `8a1ab4ab` `MachineDraftFields`, `NewMachineForm`, the scan's one result screen, Add and Log, machine rows,
prototype removed · `e6baf839` server scan answer `equipmentType` + brand under generic, dead code removed.

- **Domain:** `WorkoutTracker/Domain/MachineDraft.swift` — `MachineDraft` (rows, model, category, `CatalogLink`),
  `MachineDraft.match` (`ExerciseNames.comparable`; several → the user chooses), `MachineDraft.from(answer:)`,
  `catalogMatch` (seeded only), `linkHolds`, `MachineCreation.create/resolve` (isolated context, one save, rollback on
  failure), `MachineAddAttempt` (create once; a failed hand-back or log reuses the machine), `MachineSubtitle`.
- **Stored format:** `MachineInstance.equipmentType: EquipmentCategory?` (+ `shownEquipmentType`); pin
  `a9e7564439424e33f9a4bf97d3be9082298b5e13f8f37786037db97d9bfb0b0d` (from `802d4257…`, now `build21Fingerprint`);
  fixture `WorkoutTrackerTests/Fixtures/Build21.store` (design sample + Gyms + History + Live + My settings, written by
  this branch's pre-change build, verified `802d4257…`); `MachineCategoryMigrationTests`. Export v17
  `machines[].equipmentType`. **Gate S before the phone installs the build that carries it.**
- **Screens:** `MachineDraftFields` (shared; ids `machine…` on New Machine, `scanned…` on the scan), `NewMachineForm`
  (Scan Machine, the answers, unit; Add / Add and Log), `ScanResultStep` (one screen; "Check what it read" / "Not
  identified"; duplicate line when linked), `IdentifyEquipmentSheet` (fill-form mode gone; saves itself; `onAdded`),
  `MachineEditorSheet` (edit only + Category picker), `AddByMachineSheet` (Add and Log), `MachinePickerSheet` (starts
  with the entry's exercise), rows via `MachineSubtitle`, `shownEquipmentType` for tiles/tags, "Type it in instead".
- **Server:** `SCAN_SCHEMA.equipmentType` (enum + unknown), instructions keep a readable brand under generic.
  **Not deployed** — needs the user's go (`cd server && npm run deploy`); builds before it ignore the field, and the app
  treats a missing/unknown type as no guess.
- **Removed:** the prototype (tag `design/scan-unknown-machine-prototype`), `ScanMachine.confirmed/prefilledLabel/
  reconciledLabel/canConfirm/model(for:)/add`, `MachineLabelDefaults` (+ tests), `EquipmentIdentification.labelWasEdited`,
  the capture-only `UnknownMachineCaptureUITests`.

### Evidence so far

```
Verified: Unit plan — 1430/1430, exit 0, build/unit.xcresult (worktree, git-ignored)
Verified: NewMachineUITests — 10/10 (build/nm1.xcresult 4/4 of the typed tests; build/nm2.xcresult 6/6 after the scan-id fix, exit 0)
Verified: server test/ai.test.ts — 79/79
Not verified: the 9 existing UI classes that add machines (being updated); a real scan against the server (needs the deploy); VoiceOver by ear
Known flaky: none seen
```
Captures: `../captures/build/` (Default + AccessibilityL: New Machine empty/filled/logged; scan identified/not identified).
- 2026-12-04 — **server deployed** on the user's go ("I give you a go for the server deploy"): server tests vitest
  341/341 (10 files) + node 21/21; `npm run deploy` → `stacked-server`, version `48018d36-2ffd-4141-856f-96aecf0dc98a`,
  from `e6baf839`'s `server/`; `GET /v1/health` 200, unsigned `POST /v1/ai/scan-machine` 401. Builds already installed
  ignore the new `equipmentType`; their `validated` still clears a maker under generic. Not verified: a real signed-in
  scan against it (the app build carrying D96 isn't installed anywhere yet).
- 2026-12-04 — **the user: "when everything is clear, release on testflight"** → after Codex clear and the ff-merge,
  the `testflight-release` skill (version / What's New / What to Test are the user's to confirm; Gate S applies).

### Self-check (before Codex round 1) — `12b61f12`

- *The wrong record / duplicates:* New Machine and the scan opened from it now share ONE `MachineAddAttempt`
  (`IdentifyEquipmentSheet.sharedAttempt`): a machine the scan saved but could not log, followed by Cancel and the
  form's Add, is that same machine — never a second. The attempt is no longer reset on retake/new answer (only after
  the Added step's "Scan another machine").
- *Claims / errors:* `MachineCreation.failureText` — "The machine was saved but couldn't be added to the workout. Try
  again." once saved; never "couldn't be saved" for a saved machine (test `aFailureAfterTheSaveSaysTheMachineWasSaved`).
- *Per-row work:* the exercise-name lookup for machine rows is built once per screen (Add by Machine, Equipment,
  Templates' machines tab, the gym page).
- *Matches that ignore fields:* the scan's "Already at …" line follows `linkHolds` (Model and the model's exercises),
  not Model alone (`MachineDraft.existingIDs`).
- *Consistency:* a machine the user categorized Rack/Smith offers the bar like a catalog rack (`WorkoutSession.offersBar`
  → `shownEquipmentType`; BarbellLoggingTests).
- *Screens (found by the UI-test update):* a machine row in Add Exercise → Machines and in the entry's Equipment sheet
  answered taps on its text only (plain button, a Spacer, no content shape) — pre-existing, exposed because a model-less
  row's subtitle is now a short exercise name; both rows now have `.contentShape(Rectangle())`.
- **The 9 UI classes that add machines** were updated to D96 (a helper agent; every change reviewed): adding a machine
  types Exercise + a Model equal to the label the test expects; CoreLoop's catalog-picker test reaches the picker
  through Correct Model and now commits the pick; ExercisePreset sets the usual preset on Edit Machine;
  FloodlightScan's outcome captures assert each fixture's prefill (NewModel, Ambiguous: no duplicate line, Generic:
  Model empty and Add off, Uncertain: "Not identified", signed out: "Type it in instead" → New Machine);
  `testEditingMakerAndModelKeepsTheFieldsAndTheNameFollows` → `testEditingTheScannedModelSavesItAsTypedWithoutTheLink`;
  the generic-toggle and scan exercise-picker captures removed with their screens.

### Evidence for Codex round 1 (tip after `12b61f12`)

```
Verified: Unit plan — 1431/1431, exit 0, build/unit2.xcresult
Verified: UI rerun after the self-check fixes — NewMachineUITests, CoreLoopUITests, MachineDeletionUITests, ExercisePresetUITests, CodexScreenshotUITests, RedesignScreenshotUITests, FloodlightScanUITests/testCaptureOutcomesLightAccessibility — 50/51, build/ui-rerun.xcresult; the 1 failure (ExercisePresetUITests.testChangingPresetClearsPrefilledInputsBeforeTheyCanBeLogged, definePresets: "preset.Narrow grip" not found after typing — the Exercises tab's preset sheet, untouched here) passed on a rerun of the class: 4/4, exit 0, build/ui-preset1.xcresult
Verified: helper-agent runs on the same test code before the row content-shape fix — AskAIUITests 31/31 (build/ui-AskAIUITests.xcresult), FloodlightGymsUITests 12/12, FloodlightAIAccessUITests 6/6, FloodlightScanUITests 19/20 + the failing capture passed alone (build/ui-FloodlightScanUITests*.xcresult)
Verified: server — vitest 341/341, node 21/21; deployed version 48018d36 (health 200)
Not verified: a real signed-in scan on device/simulator against the deployed server; VoiceOver by ear; FloodlightScan/AskAI/Gyms not rerun after the row content-shape fix (their rows are not the changed ones)
Known flaky: ExercisePresetUITests.testChangingPresetClearsPrefilledInputsBeforeTheyCanBeLogged — a tap right after the keyboard opens (STATE's known pitfall) — none filed
```

### Codex round 1 — not clear (3 × P2)

Report: [codex-review-01.md](../codex-review-01.md) (reviewer `29bb162e`; its runs: Unit 1431/1431, UI 12/12, server 79/79).

1. **A failed workout log left a pending entry** (Add and Log: `WorkoutSession.addEntry` inserted entry + set, the
   save threw, nothing removed them; a retry logged twice). **Fix:** `addEntry` undoes exactly its own insertion on a
   failed save (unlinks and deletes the set and entry; never `rollback()`), with an injectable `save` for the test.
   **Test:** `MachineDraftTests.aFailedWorkoutLogLeavesNoEntryAndARetryAddsOne` (no entry/set pending after the
   failure, an unrelated pending workout edit kept, the retry adds one entry and one set; one machine).
2. **Edits after a post-save failure were ignored** (the attempt reused the saved machine while the fields stayed
   editable; the scan's retake and the form's older draft too). **Fix (design):** a failed workout log no longer keeps
   anything open — the machine is saved, the screens close, and Add Exercise → Machines says "“Hammer Strength” was
   saved, but Chest Press couldn’t be added to the workout. Tap the machine to add it." (an alert after the sheets
   close; the machine is in the list). `onAdded` no longer throws. The only remaining post-save failure — the saved
   machine cannot be handed back (`MachineCreation.resolve`) — **locks** the answers on New Machine and on the scan
   (fields, Scan Machine row, unit and "Take another photo" disabled/hidden) and the command reads **Try Again**
   (same machine); a scan in that state closes New Machine with it, so the form never retries with different answers.
   **Test:** the attempt semantics stay covered (`anAttemptCreatesOnceThoughWhatFollowsFails`); the locked screens are
   not reachable without injecting a fetch failure in the app — stated, not claimed.
3. **Catalog models with more than six exercises lost their link** (13 shipped models). **Fix:**
   `MachineDraft.exerciseCapacity` = max(6, the linked model's list); `from` shows a linked model's whole list; the AI's
   own proposals stay at six. **Test:** `aCatalogModelWithEightExercisesKeepsThemAllAndItsLink` (8 rows, link holds,
   saved machine on the model supporting all 8; proposals capped at 6).

Verification of the fixes: Unit plan 1433/1433, exit 0 (`build/unit3.xcresult`); UI below.
UI: NewMachineUITests + FloodlightScanUITests/testEditingTheScannedModelSavesItAsTypedWithoutTheLink +
/testScanMachineAddsTheMachineDirectly — 12/12, exit 0 (`build/ui-b.xcresult`).

### Codex round 2 — clear

Report: [codex-review-01b.md](../codex-review-01b.md) (reviewer `29bb162e`, round 1b brief). All three round-1
findings cleared, no new findings. Its runs: build exit 0; Unit 1433/1433; NewMachineUITests 10/10; a real-catalog
diagnostic (all 13 seven/eight-exercise models keep their list and link); and a failure-injection fixture outside the
repo (throwing hooks before the workout save and in `MachineCreation.resolve`) — 4/4: a failed log closes the form(s)
and shows the alert, the saved machine logs once on tap; a resolve failure locks the answers with Try Again and Cancel
closes the parent. Not verified (theirs and ours): a real storage/fetch failure, device/CloudKit, a live signed-in scan,
VoiceOver by ear.

**Status: done — Codex clear (round 2); ff-merged to `main`.** Gate S before the phone installs the build carrying it.
