# 05 — Add presets during a workout, with suggestions that fit the exercise

Status: **done** — Codex clear (round 6), merged into `main` 2026-12-04 (D95).
Type: task
Driver: Buzz
Implementer: Mac-opus (Buzz; the user, 2026-12-03: "use opus", replacing Mac-fable before any work). Reviewer: Mac-astra (Buzz), one reviewer for every round.
Worktree: `~/.paseo/worktrees/1qmeipq9/presets-in-workout` (Paseo workspace `wks_94d0cf260ca02392`), branch
`ericlee4992/presets-in-workout` off `origin/main` `aba9b118`.

## The user's request (2026-12-03)

> customization setting (ex. single vs double leg press, different grips for cables, etc).

After being shown that presets exist (D36–D38):

> the problem is that i cant add it mid workout. i dont wanna have to go through whole exercise list in home screen.
> Also it shows the presets that are [not] even relevant for the exercise. it just displays all the presets for all
> the exercise[s]. but it should be unique. for example, if the exercise is cable biceps curl, it should show
> different grip presets, and if its leg press, it should show single vs double, and the records should be saved
> differently based on different preset, even if same exercise

## Today (verify)

- Presets are user-created per exercise (`ExercisePreset`, `Exercise.presets`; D37) and split records, "last time"
  and prefill (D36); chosen at log time with the machine's usual one preselected (D38). Original work:
  `work-record/exercise-presets/` (spec + issues 01–04).
- They can only be **created** in Exercises → exercise → Setup → Presets (`ExerciseDetailView.swift` ~:405,
  `ExercisePresetsSheet.swift`). The live card (`ExerciseEntryCard.swift`, `presetRow` ~:259) shows chips only when
  the exercise already has presets — no way to add one there.
- The "Common" suggestions are one static list for every exercise (`Domain/ExercisePresets.swift:16`: wide / narrow /
  neutral / reverse grip, single arm, single leg, double leg, high / low pulley, feet high / low) — so leg press is
  offered grips and a curl is offered "Feet high". This is the "not relevant" the user means.
- Data available to tailor suggestions: `Exercise.equipmentTypeTags`, `muscleGroup`, `loadType`, the seeded catalog
  identity (`isSeeded`, catalog UUIDs), and the machine/model the entry is logged on (cable station, leg press…).

## The user's decisions (2026-12-03, Buzz)

- **Sets already logged (option B, reopens D36 narrowly):** when a preset is added or chosen on an entry that already
  has completed sets logged under "None", ask once — "Were the N sets already logged also <preset>?" **Yes** moves
  those sets (and the entry) to the preset, so their records count there; **No** keeps today's behaviour
  (`WorkoutSession.choosePreset` starts a new entry, D36). It is the user's own correction, never inferred. Only sets
  under "None" are offered; switching from one named preset to another keeps D36 (new entry). Record as an
  amendment to D36 with this reason. Records, "last time" and prefill must follow the moved sets (tests).
- **Records per preset (confirmed, D36 unchanged):** e.g. a cable curl with Straight bar vs EZ bar on the same station
  are separate at machine, model and exercise scope (`RecordsMath.groupKeys`); volume still sums all.
- **How suggestions are chosen** (recommended to the user; confirm the table in the thread with the prototype):
  suggestion *groups* — Single/Double (arm or leg), Grip (wide, narrow, neutral, reverse), Attachment (rope, straight
  bar, EZ bar, V-bar, single handle), Foot position (high, low, wide, narrow), Bench angle (flat, incline, decline).
  Pick the groups from clues, not catalog IDs (the catalog has "Machine Biceps Curl", no "Cable Biceps Curl"; user
  exercises have only name, tags, muscle group): the exercise's **name keywords** (curl, leg press, row, pulldown,
  press, extension, raise…) and **equipment tags**, plus the **machine the entry is on**
  (`EquipmentModel.equipmentType` — a cable station → Attachment + Grip). Names the user already used on other
  exercises in the same group rank first; free text always; the other groups one tap away ("More"). Pure,
  unit-tested domain logic; scanned machines and user exercises take the same path.

## Change

1. **Add (and pick) a preset from the live workout card**, without leaving the workout — including for an exercise
   that has none yet. The new preset is selected for the current entry; records stay split per preset (D36,
   unchanged — confirm with a test that a set logged under a preset created mid-workout is its own record scope).
2. **Suggestions that fit the exercise**: replace the one static list with suggestions chosen from the exercise
   (and, when logged on one, its machine) — e.g. leg press / leg extension / leg curl → Single leg, Double leg; cable
   curls / pushdowns / rows → grips and attachments (rope, straight bar, V-bar, single handle); presses → grips /
   incline settings, etc. Pure domain logic, unit-tested; an unknown exercise falls back to a short general list.
   Suggestions only — the user still decides (D37: nothing seeded as an actual preset).
3. Same tailored suggestions in the Exercises → Presets sheet.

UI-first: a throwaway prototype, then real Default and AccessibilityL captures posted **in the task's Buzz thread**
for the user to pick, e.g.: an "+ Add" chip at the end of the preset row vs. a "Variation" row that appears on every
card; what the card shows when the exercise has no presets yet (a quiet "+ Variation" chip? only in "⋯"?); whether
the sheet is a small inline field or the existing sheet. Match the app's current screens (AGENTS.md design rule).
Propose the suggestion table to the user in the thread too. Record the choices as a new D-number (amending D37's
"suggests common names" wording if needed).

Name: the user calls them "customization settings"; ask whether the UI word stays "Presets" or becomes e.g.
"Variations" (README and the Exercises screen use "presets").

## Acceptance

- During a workout, a preset can be added to any exercise from its card in a couple of taps and is selected for the
  current entry; it then appears in Exercises → Presets too. Cancel adds nothing.
- Suggestions differ by exercise per the agreed table; already-added names are not suggested again (case-insensitive,
  as today).
- Records, "last time" and prefill stay per preset (D36) — tests cover a preset created mid-workout.
- No stored-format change expected (presets already exist); if one becomes necessary, Gate S applies and the user is
  told before merging.
- VoiceOver names the controls; AccessibilityL stacks without truncation.
- Unit tests for the suggestion logic; a UI test for adding a preset mid-workout and logging a set under it; the
  existing preset and Workout UI classes pass (scope per DEVELOPMENT → Verification scope).
- Codex review clear (`review-round` via Mac-astra in the thread; reports `work-record/exercise-presets/reviews/codex-review-05*.md`).
  README updated if the presets description changes.

## Comments

### 2026-12-03 — prototype (UI-first), waiting for the user

Implementer Mac-opus. Throwaway hooks marked `PROTOTYPE (exercise-presets 05)` behind
`-uiTestReset -uiTestDesignSample -uiTestDesignLive -uiTestDesignGyms -presetsPrototype [-presetsPrototypeB]`
(`Features/ActiveWorkout/PresetsPrototype.swift`: Leg Press with two sets logged and no presets, Machine Biceps Curl on
the Cable Station with Straight bar / Rope, put first in Push Day). Kept for the build, not throwaway: the pure
`Domain/PresetSuggestions.swift` (groups from name keywords, tags, muscle group, the machine's `equipmentType`; the
user's names from similar exercises first; the rest under "More"), the grouped suggestions in `ExercisePresetsSheet`
(which the card opens, with `onAdd`), and `WorkoutSession.asksToAdoptLoggedSets` / `adoptPreset(_:forLoggedSetsOf:)`
(option B). Build exit 0 (WT-iPhone27, `build/dd-presets`). No tests yet.

Captures in [`../captures/05-prototype/`](../captures/05-prototype/): A, an "Add Preset" / "+ Add" chip on every card
(`card-A-*`); B, only "Add Preset…" in "⋯" (`card-B-menu`); the sheet for Leg Press and for the curl on a cable station
(`sheet-*`); the option-B question (`ask-logged-sets*`); the card after Yes (`after-yes`: the two sets read "First time"
under Single leg — records follow). AccessibilityL: `*-axl`. Found: at AccessibilityL the chip row scrolls sideways and
cuts "+ Add" off — the build should wrap the chips there.

Questions to the user: A or B; the suggestion table; "Presets" or "Variations".

### 2026-12-03 — the user's picks, then the build

The user (Buzz thread): **B** ("⋯" → Add Preset…, no chip on the card); asked whether a machine scanned mid-workout
gets fitting suggestions — yes: the rules read the exercise and the machine's `equipmentType`, however the machine was
added (all 1,877 catalog models but 4 have a type); the check found an unknown core name ("Ab Coaster") getting grips
and Grip Trainer / Jammer Press getting grips — fixed (nothing first); the table "looks ok"; the word stays
**Presets**. Recorded as **D95** (amends D36 narrowly and D37's suggestions wording).

Built (prototype removed: `rg PresetsPrototype WorkoutTracker` is empty; kept at tag `design/presets-in-workout-prototype`,
`751c952e`):
- `Domain/PresetSuggestions.swift` — pure; groups from name keywords (whole words, plurals and hyphens folded),
  tags, muscle group, the machine's type, the free-weight tag; "Your names" from similar exercises; the rest under
  More. `ExercisePresets.suggestions` (the static list) removed.
- `ExercisePresetsSheet` — the grouped suggestions and "More suggestions"; from a card it takes the machine's type and
  hands an added preset back (`onAdd`), then closes.
- `ExerciseEntryCard` — "⋯" → **Add Preset…** (`presetAddMenu`); the added preset is chosen when the sheet is gone;
  choosing or adding a preset on an entry whose logged sets are under None asks "Were the N sets already logged also
  <preset>?" (Yes / No / Cancel); the chip row wraps at accessibility sizes instead of scrolling.
- `WorkoutSession.asksToAdoptLoggedSets` / `adoptPreset(_:forLoggedSetsOf:)` — Yes files the entry and its snapshot
  under the preset, clears values carried from the None sets; refuses a draft, an entry already under a preset, a
  foreign preset.
- DECISIONS D95 (+ amendment notes on D36, D37); README's presets line.

Tests: `PresetSuggestionsTests` (the table; nothing-first movements; fallbacks; whole words; offers; "Your names";
every catalog exercise alone and on every catalog machine that serves it — the scanned-machine path);
`ExercisePresetTests` + a preset created mid-workout is its own record scope, Yes moves records and prefill, refusals
outside None, No splits; `ExercisePresetUITests.testAPresetAddedMidWorkoutIsSelectedAndCanTakeTheSetAlreadyLogged`.

Scope (DEVELOPMENT → Verification scope, "New feature"): the Unit plan; the preset UI classes and the card's other
menu/flow classes (`ExercisePresetUITests`, `FloodlightExercisesUITests/testPresetsAddRenameAndDeleteAfterConfirmation`,
`FoldCardUITests`, `MySettingsUITests`); captures of the changed screens. No stored-format change (no model edited), so
no Gate S.

Captures (real build): [`../captures/05/`](../captures/05/) — `card-menu` ("⋯" with Add Preset…), `sheet-chest-press`
(grip + arms first, More), `card-chips-wrap-axl` (the chip row wrapping at AccessibilityL).

**Verified**
- `build-for-testing` exit 0 (WT-iPhone27, `build/dd-presets`).
- Unit plan: 1403/1403, exit 0 — `build/results/ps05-unit.xcresult` (includes `PresetSuggestionsTests` and the new
  `ExercisePresetTests`; run before two later card-only edits: the `isLive` guard on the sheet's dismissal and the UI
  test's card count).
- Unit plan again at the reviewed tip (after the self-check added "only while the workout is unfinished" to
  `asksToAdoptLoggedSets`, with a test): 1403/1403, exit 0 — `build/results/ps05-unit2.xcresult`.
- UI, serial: 22/23 — `build/results/ps05-ui.xcresult`; the one failure was the new test's card count (it counted
  every "Seated Row" text, 3); fixed to count `entryTitle.*`, then `ExercisePresetUITests` 3/3, exit 0 —
  `build/results/ps05-ui2.xcresult` (rebuilt with both edits; the later domain-only guard is covered by the unit run).

**Not verified**: VoiceOver by ear; Reduce Motion on "More suggestions" (code path only); the full UI suite.
**Known flaky**: none seen.

### 2026-12-03 — Codex round 1: not clear (10 findings) → fixes

Report: [`../reviews/codex-review-05.md`](../reviews/codex-review-05.md) (Mac-astra; its build, Unit 1403/1403 and
ExercisePresetUITests 3/3 passed). Each finding → fix → test:

1. A late choice after Finish → `WorkoutSession.acceptsPresetChange` (live entry, live unfinished workout) guards
   `choosePreset`, `asksToAdoptLoggedSets` and the card's dismissal → `aPresetChoiceAfterFinishChangesNothing`.
2. Fixed-handle machines offered Rope / V-bar → the machine type outranks the exercise's tags (cable-type → attachments;
   selectorized, plate-loaded, bodyweight → none first; rack-or-Smith or untyped → the tags and name; a free-weight tag
   decides without a machine) → `theMachineTypeOutranksTheExercisesCableTag` (the real Hammer Strength Iso-Lateral
   Row) + the catalog sweep now asserts no attachments first on fixed-handle types. The UI test's Insignia Series Row
   (selectorized) now gets grips first (Neutral grip).
3. More opened by itself → stays collapsed until tapped → `ExercisePresetUITests.testMoreStaysClosedWhenNothingFitsFirst`
   (Abdominal Crunch).
4. Yes cleared a carried prefill → untouched inherited drafts are re-seeded from the adopted entry's last completed set
   (B1's carry); typed values kept → `yesFilesTheSetsAlreadyLoggedUnderTheNewPreset` (now expects 70 × 8 kept),
   `yesReseedsHistoryPrefilledDraftsFromTheAdoptedSetsAndKeepsTypedOnes`, and the UI test checks the next row reads 70.
5. Names → plurals ("flies" → fly, "-ches" → "-ch"), "rear delt" / "reverse fly" / "pec fly", and a recognised leg
   movement suppresses handles without a muscle group → `pluralsAliasesAndMissingMetadata`.
6. UI test → logs a different second set (75 × 6) under the new preset after Yes; the card count stays 1; History
   shows it.
7. SPEC → the None-to-preset exception and Add Preset… (links D95); D95's Cancel and late-choice wording clarified.
8. Failed saves → `adoptPreset` saves through the injectable `persist`, restores exactly what it changed and rethrows
   (`aFailedSaveUndoesTheAdoption`); the sheet hands the preset back, clears the field and plays the haptic only after
   the save succeeds, deletes its own insert on failure and shows "The preset couldn't be saved. Try again."
9. Long names at AccessibilityL → `WrapLayout` offers a child wider than the row the row's width; `Chip(wrapsTitle:)`
   (the card's preset chips at accessibility sizes) and `ExercisesSelectChip` let the label wrap → captures
   `captures/05/ask-long-name-axl.png`, `card-long-name-axl.png` ("Close neutral grip with the seat on notch four"
   wraps inside its chip; the carried 110 × 8 stayed after Yes).
10. Cost while typing → the sheet caches the offers and recomputes on preset/exercise changes only
    (`suggestionInputs`); `suggest` dedupes through a set of comparison keys and works out each other exercise's
    groups once → `manyNamesElsewhereStayCheap` (2,000 names < 1 s).

Round-2 evidence: `build-for-testing` exit 0; focused unit (PresetSuggestions + ExercisePreset) 37/37
(`build/results/ps05b-focus.xcresult`); **Unit plan 1409/1409, exit 0** (`build/results/ps05b-unit.xcresult`);
ExercisePresetUITests 4 tests: 3 passed + the mid-workout test failed only on a History name count (the detail repeats
the name), the assertion removed, then that test passed alone (`ps05b-ui.xcresult`, `ps05b-ui2.xcresult`); adjacent
UI (FoldCard, MySettings, Exercises presets) `ps05b-adjacent.xcresult` — 20/20, exit 0.


### 2026-12-04 — Codex round 2: not clear (6 findings) → fixes

Report: [`../reviews/codex-review-05b.md`](../reviews/codex-review-05b.md) (round 1 dispositions: 3, 5, 7, 9 resolved; the rest partial
→ the findings below). Each finding → fix → test:

1. Yes undid a bar the user picked → `adoptPreset` takes only weight and reps (same unit) from the adopted set; each
   row keeps its own bar and unit; a row in another unit is emptied → `yesKeepsTheBarTheUserPickedOrCleared` (a 15 kg
   bar picked, and a bar cleared, on a carried 60 kg draft).
2. "Selectorized" ≠ fixed handles → a model counts as a cable column when it is cable-type **or serves a cable-only
   exercise** (Triceps Pushdown, Cable Crossover — 34 models filed otherwise, e.g. Body-Solid S2CC, Panatta 1MTH114);
   plate-loaded and bodyweight without that → no attachments first (Iso-Lateral Row); selectorized, rack/Smith and
   untyped → the exercise's tags and name. The card passes the model's `exerciseIDs`; the sheet checks them
   (`PresetSuggestions.isCableOnly`) → `theMachineTypeOutranksTheExercisesCableTag` (both real columns offer Rope
   first; the Iso-Lateral Row does not) and the catalog sweep (columns → attachments; plate-loaded/bodyweight
   without → none). D95's claim rewritten. The UI test no longer asserts "no V-bar" on the selectorized Insignia Row.
3. A deleted preset pending read as None → `choosePreset` checks the entry and workout first, then refuses a preset
   that is not live or not this exercise's (`WorkoutSession.usablePreset`, liveness before any relationship read);
   the card's `choose` and `adoptPreset` use it; an explicit None still splits → `aDeletedPresetPendingIsRefusedNotReadAsNone`.
4. Failures had no message → the card runs every preset change through `ExerciseEntryCard.apply(_:to:session:)`,
   which reports `.failed`; the card shows "Couldn't Save — The preset change wasn't saved. Your sets are as they
   were." with Try Again. `choosePreset`'s draft path and `split` (shared with equipment changes) now save through
   `persist` and put back exactly what they changed (orders, superset groups, the moved rows and their values; the
   new entry and its set are detached and deleted), keeping unrelated pending edits → `everyCardPresetPathUndoesAFailedSaveAndRetries`
   (draft choose, split, Yes; an unrelated `notes` edit survives; each retried). The sheet's insert is
   `ExercisePresetsSheet.insertPreset(named:into:in:persist:)`, which deletes its own insert on failure →
   `aFailedPresetInsertLeavesNothingBehind`.
5. History check → exactly two `historySetLine` rows: "Set 1, 70 … × 8" and "Set 2, 75 … × 6".
6. Cache key → `ExercisePresetsSheet.suggestionInputs` includes each owner's name, tags and muscle group →
   `theSuggestionCacheKeyFollowsOwnersClues`.

Handoff note: STATE's first action now points at round 3.

Round-3 evidence: `build-for-testing` exit 0; **Unit plan 1414/1414, exit 0** (`build/results/ps05c-unit.xcresult`);
UI serial (ExercisePresetUITests 4 + Exercises presets + FoldCard + MySettings) `build/results/ps05c-ui.xcresult`:
**21/24** (corrected 2026-12-04: first recorded here as "20/21" from a log grep that missed two My Settings tests whose
runners were killed — Mac-astra's round-3 count from `xcresulttool`; both passed in its independent rerun) — the new
exact History check failed and, with the row labels added to its message, showed why: the second set
logged as "7570 lb × 68". A tap had left the cursor **before** the carried value, so the deletes did nothing and the
digits were prepended — round 2's "label contains 75" had passed on that wrong set (Mac-astra's #5 was right). A test
fault, not the app's: the test now taps the field's trailing edge and asserts the field holds only the new value
(`replace(_:with:)`). Then ExercisePresetUITests 4/4, exit 0 (`build/results/ps05c-ui2.xcresult`). (Two attempts
in between hit WT-iPhone27's "crashed with signal kill before establishing connection"; fixed by rebooting it.)

**Not verified:** the "Couldn't Save" alert on screen (a UI test cannot make a save fail; its outcome function is
unit-tested); VoiceOver by ear; the full UI suite. **Known flaky:** the WT-iPhone27 runner start above.

### 2026-12-04 — Codex round 3: not clear (5 findings) → fixes

Report: [`../reviews/codex-review-05c.md`](../reviews/codex-review-05c.md) (round 2: #3, #6 resolved; the rest narrowed to the
findings below; it read the finished test workout's store: exactly 70 lb × 8 and 75 lb × 6 under Neutral grip).

1. Yes put a 65 lb total on a 75 lb bar → `adoptPreset` carries the weight only when it fits the row's bar (the same
   rule as picking a bar), else leaves the row empty; `WorkoutSession.isLoggable(_:)` refuses any total lighter than
   its bar → `yesNeverLeavesATotalLighterThanTheRowsBar`.
2. None did nothing after the active preset was deleted → `choosePreset` compares with what the entry is filed under
   (the snapshot once frozen); the card keeps its chip row (None) while a deleted preset is the selection →
   `noneStillWorksAfterTheActivePresetIsDeleted` (with and without another preset).
3. A station's fixed bar got attachments (Hoist MotionCage pull-up, Mi7SMITH / H-8 Smith presses) → an exercise tagged
   only bodyweight / Smith / barbell / dumbbell is on the fixed part: the station's cable flag does not apply →
   `aStationsFixedPartsAreNotCables` and the catalog sweep (fixed-part exercises on any machine: no attachments first).
4. Try Again could adopt a set completed since → the question carries the completed set IDs it named
   (`AdoptQuestion`, `PresetChange.adopt(_:confirmedSetIDs:)`); `adoptPreset(…confirmedSetIDs:)` refuses a mismatch
   (`.refused`) and the card asks again about the current sets; Try Again on a choice goes back through `choose` →
   `yesCoversOnlyTheSetsTheQuestionNamed` (unchanged retry; retry after a completion).
5. History check → the first two comma-separated parts of each `historySetLine`, compared whole:
   `["Set 1, 70 lb × 8", "Set 2, 75 lb × 6"]`.

Round-4 evidence: `build-for-testing` exit 0; **Unit plan 1418/1418, exit 0** (`build/results/ps05d-unit.xcresult`);
UI serial: `build/results/ps05d-ui.xcresult` **24/25** (read with `xcresulttool`): ExercisePresetUITests 4/4 (the
exact History rows pass), Exercises presets, FoldCard, MySettings all pass; the one failure is
`DumbbellCounterpartUITests/testBenchPressOffersDumbbellBenchPressInsteadOfTheTag` — "Simulator device failed to launch
com.example.workouttracker" (no assertion reached); rerun alone 1/1, exit 0 (`build/results/ps05d-ui2.xcresult`).

**Not verified:** the "Couldn't Save" alert and a re-asked question on screen (unit-tested through
`ExerciseEntryCard.apply`; a UI test cannot make a save fail or complete a set from the Lock Screen mid-dialog);
VoiceOver by ear; the full UI suite. **Known flaky:** WT-iPhone27's app launch / runner start (above).

### 2026-12-04 — Codex round 4: not clear (1 finding) → fix

Report: [`../reviews/codex-review-05d.md`](../reviews/codex-review-05d.md) — round 3's #1, #2, #3, #5 resolved; #4 partial (the
service refuses a stale Yes, but the card never showed the updated question). Mac-astra checked the bar rule against
legitimate sets (bare and loaded bars in kg and lb, reps-only bodyweight, zero assistance / added weight): all complete.

1. The next question or error was lost during dismissal → the card queues it (`nextPrompt`, `PresetPrompt`) when a
   question or error is on screen and shows it once that one is dismissed (after the dismissal finishes), checked
   again then (workout still open; for the question, sets still under None — it asks about the sets there are now).
   Verified on screen with Mac-astra's fixture (a host app around the real `ExerciseEntryCard` from the compiled
   WorkoutTracker library; an external completion stands in for the Lock Screen's Done; a read-only store makes every
   save fail): on `770a6b55` 0/2 (its run), on this fix **2/2, exit 0** — the two-set question appears after the stale
   Yes and a fresh Yes files both sets; a second failed save leaves Try Again and Cancel on screen and the entry under
   None. The fixture lives outside the repository (it links the app's debug dylib by path): a copy pointed at this
   build is in the implementer's scratch; the reviewer's original is in its round-4 artifacts.

Round-5 evidence: `build-for-testing` exit 0; **Unit plan 1418/1418** (`build/results/ps05e-unit.xcresult`);
ExercisePresetUITests serial **3/4** (`build/results/ps05e-ui.xcresult`) — the mid-workout test failed in its setup
("Train → Gyms" not reached, before any preset code), then passed alone 1/1, exit 0 (`build/results/ps05e-ui2.xcresult`).
Counts read with `xcresulttool`.

### 2026-12-04 — Codex round 5: not clear (1 finding) → fix

Report: [`../reviews/codex-review-05e.md`](../reviews/codex-review-05e.md) — round 4's finding resolved (both cases, normal motion and
Reduce Motion). New: during the 450 ms hand-off the waiting question was an untracked task — a newer None was followed
by the old question; a newer Wide grip choice could be lost.

1. → The waiting prompt stays on the card and replaceable until it is shown: `promptSettling` marks the dismissal
   window (owned `settleTask`, cancelled and re-armed on each dismissal; returns if its sleep is cancelled); `prompt`
   queues into `nextPrompt` while a dialog is up **or settling**, so the newest request replaces an older one; every
   choice starts with `cancelPendingPrompt()` (an explicit None clears it, also when None is already selected); the
   card clears it on disappear; at the end of the window it presents whatever `nextPrompt` holds then, re-checked.

Checked with the reviewer's fixtures (its round-5 `rapid` = None during the window, `wide` = Wide grip during the
window, plus the original two), copied and pointed at this build, on WT-iPhone27:
- Reduce Motion on: original 2/2, rapid 3/3, wide 3/3; wide again twice: 3/3, 3/3.
- Normal motion: rapid 3/3; `testFreshQuestion` (in the original and wide copies) failed 2 of 2 — "filed" still read
  None when read the instant after the second Yes (log: the two-set question appeared at 30.02 s, Yes was synthesised at
  30.29 s, the label was read at 31.05 s). With the read changed to wait up to 4 s for the label, 3/3 passed. So the
  Yes is applied; the immediate read races the update. (The reviewer's own runs of that test passed on `9ee6e21e`.)

Round-6 evidence: `build-for-testing` exit 0; Unit plan 1418/1418 (`build/results/ps05f-unit.xcresult`);
ExercisePresetUITests serial 4/4, exit 0 (`build/results/ps05f-ui.xcresult`). Counts read with `xcresulttool`.

### 2026-12-04 — Codex round 6: **clear** → merged

Report: [`../reviews/codex-review-05f.md`](../reviews/codex-review-05f.md) — round 5's finding resolved in both motion settings (a
newer None suppressed the old question; a newer Wide grip replaced it and, confirmed, a fresh SwiftData context found
both sets under Wide grip). The reviewer's independent runs: build exit 0, Unit 1418/1418, ExercisePresetUITests 4/4,
its dialog fixtures 16/16 (original, rapid None, Wide grip; normal motion and Reduce Motion). On the author's two
normal-motion instant-label failures: it did not reproduce them (in its three runs the first read already said Close
grip, and a fresh store read found both sets there) and recommends the fixture's bounded label wait — a fixture timing
issue, no lost acceptance or delayed write. The fixtures live outside the repository; nothing in the app changed.

Merged: `main` fast-forwarded to the branch tip and pushed. No stored-format change (no `@Model` edited;
`StoreFormatGuardTests` in the Unit plan), so no Gate S for this change.

**Verified** (author, at `1501990e`): Unit plan 1418/1418 (`build/results/ps05f-unit.xcresult`); ExercisePresetUITests
4/4 (`build/results/ps05f-ui.xcresult`); earlier rounds' adjacent UI (FoldCard, MySettings, Exercises presets,
DumbbellCounterpart) per the sections above; the reviewer's runs above.
**Not verified:** VoiceOver by ear; the full UI suite; on a phone. **Known flaky:** WT-iPhone27's app launch and runner
start (seen in rounds 2–5, each passing on rerun).

