# 05 — Add presets during a workout, with suggestions that fit the exercise

Status: **ready** — UI-first; Claude implements, Codex reviews (T6).
Type: task
Driver: Buzz
Implementer: Mac-fable (Buzz). Reviewer: Mac-astra (Buzz), one reviewer for every round.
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
- Codex review clear (`review-round` via Mac-astra in the thread; reports `work-record/exercise-presets/codex-review-05*.md`).
  README updated if the presets description changes.

## Comments
