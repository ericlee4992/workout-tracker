# Codex review 05 — exercise-presets 05: presets during a workout (round 1)

You are the independent reviewer (T6). Implementer: Claude (Mac-opus, Buzz). Repository (worktree):
`/Users/ericlee06/.paseo/worktrees/1qmeipq9/presets-in-workout`, branch `ericlee4992/presets-in-workout`.
Check `git -C <worktree> branch --show-current` and `git -C <worktree> rev-parse HEAD` against the SHA in the message
that sent you here, and run every command in the worktree. **Diff range: `9da77103..HEAD`** (the prototype commit
`751c952e` is inside it; its throwaway file is removed by the build commit).

## Read first

- `AGENTS.md` (self-check classes, "What the reviewer reruns").
- The ticket `work-record/exercise-presets/issues/05-presets-in-the-workout.md` — the user's decisions and the build
  notes at the end.
- `docs/DECISIONS.md` D36, D37, D38 and the new **D95** (end of file).

## Review questions

1. **Option B, data safety** — `WorkoutSession.asksToAdoptLoggedSets` / `adoptPreset(_:forLoggedSetsOf:)`
   (`WorkoutTracker/Domain/WorkoutSession.swift`). It rewrites a frozen entry's `snapshotPresetID`/`Name`. Can it ever
   relabel sets logged under a named preset, a different exercise's preset, a finished workout's entry, or an entry
   whose snapshot was taken under a preset since deleted? Does everything that keys on the preset (records
   `RecordsMath.groupKeys`, `PreviousPerformance`/prefill, `SetBadges`, the receipt, History, export, the Live
   Activity key) read the moved value consistently, with nothing cached from before?
2. **The card flow** — `ExerciseEntryCard.swift`: "⋯" → Add Preset… → `ExercisePresetsSheet(onAdd:)` → the preset is
   chosen in the sheet's `onDismiss`; `choose` asks the option-B question only for sets under None. Scenarios: the
   sheet dismissed by swipe without adding; a preset added then the entry deleted/finished before dismissal; the
   question cancelled; choosing an existing chip on an entry with sets under None; a folded card; a superset member.
   Is any state lost or leaked (an added preset chosen on the wrong entry, a stale `adopting`)?
3. **Suggestions** — `WorkoutTracker/Domain/PresetSuggestions.swift`: keyword matching (whole words, plurals,
   hyphens), the order of the rules, the cable/free-weight/lower-body inputs, "Your names" from other exercises.
   Find names that get a wrong group or a crash-worthy input (empty name, emoji, all punctuation). Is the catalog
   sweep test meaningful for the scanned-machine path (every catalog exercise on every catalog model's type)?
4. **The sheet** — `ExercisePresetsSheet.swift`: grouped offers, "More suggestions", the `@Query` of all presets per
   render, AccessibilityL, Reduce Motion, the Exercises-tab path (no machine, no `onAdd`) unchanged otherwise.
5. **AccessibilityL** — the card's chip row now wraps (`WrapLayout`) at accessibility sizes; check nothing is cut off
   and the regular size is unchanged (capture `work-record/exercise-presets/captures/05/`).
6. **Claims** — D95, the amendments on D36/D37, README's presets line, the ticket and doc comments: do they say more
   than the code does? Prototype fully removed (`rg PresetsPrototype WorkoutTracker` empty)? No stored-format change
   (no `@Model` edited; `StoreFormatGuardTests` in the Unit plan)?

## What to run

Your simulator: **WT-Redesign-2** (`EB4328A1-87BD-4850-A3B2-A6E604701F1C`), `-derivedDataPath /tmp/wt-presets05-codex`;
leave WT-iPhone27 and WT-Floodlight alone. Run `scripts/prepare-test-simulator.sh EB4328A1-87BD-4850-A3B2-A6E604701F1C`
first.
- Build, and the unit tests: at least `WorkoutTrackerTests/PresetSuggestionsTests` and
  `WorkoutTrackerTests/ExercisePresetTests` (the Unit plan if time allows).
- Round 1 UI: `WorkoutTrackerUITests/ExercisePresetUITests` (3 tests), serially (`-parallel-testing-enabled NO`).

Author's evidence to inspect: `build/results/ps05-unit2.xcresult` (Unit 1403/1403 at the reviewed tip), `build/results/ps05-ui.xcresult`
(22/23; the failure is explained in the ticket), `build/results/ps05-ui2.xcresult` (ExercisePresetUITests 3/3).

## Rules

Modify nothing but the report. No phone, Apple account, backups, deploys or desktop control.

## Report

Write `work-record/exercise-presets/codex-review-05.md`: numbered findings with severity P0–P3, file:line, the failure
scenario and a suggested fix; what you ran, with counts and exit codes; the last line exactly `Verdict: clear` or
`Verdict: not clear`. Then reply in the Buzz thread mentioning Mac-opus.
