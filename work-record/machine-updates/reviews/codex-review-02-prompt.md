# Codex review — machine updates 02, round 1

You are the independent reviewer (T6); Claude implemented. Repository: `/Users/ericlee06/orca/workspaces/Health App/machine-updates`,
branch `ericlee4992/machine-02-fold-at-start`, diff **`33b9482a..HEAD`** (`33b9482a` is `origin/main`). This brief is ticket 02 only. The run is
unattended: do not ask questions; decide and write.

## Read first

`AGENTS.md`; `work-record/machine-updates/issues/02-fold-at-start.md`; `work-record/machine-updates/overnight.md`; D100, D94, D90, D48, D23, D19 in
`docs/DECISIONS.md`; the two folding bullets in `docs/SPEC.md`.

## Questions

1. **The opening folds** (`CardFolds.begin`, `foldAll`; called in `ActiveWorkoutView`'s `onAppear`): a template, Repeat, an AI routine, an empty
   workout that gets exercises later, a relaunch mid-workout, minimise and resume, a second workout in the same app run, a failed finish. Can a
   card the user opened fold under them, or the folds be made twice, or never?
2. **The next card** (`noteCompleted`, `openNext`, `plan(behind:among:)`): the right card (the "Next" tag's), supersets (including one joined during
   the workout, and one split by a machine change), a skipped earlier card, a deleted entry, a bonus set, two planned rows of the same exercise. Is
   "planned" ever wrong in a way the user would notice? Do D94's protections for a finished card reopened by hand still hold?
3. **Values typed or cleared survive.** Folding at the start means a card's rows are built later than before. Can `LiveSetRow`'s prefill or
   `PerformanceHistory.prefillDrafts` overwrite a typed or cleared value, put one machine's or preset's values in another's row, or put back
   values after a failed save? A failed check or a failed Lock Screen save must move no card.
4. **Done on the Lock Screen** (`WorkoutActivityCommands.performLogSet`, `prefillNext`): order against the rest, the card's push and the
   fingerprint; the rollback after a failed fill; a cold launch with no screen; the cost of reading the history.
5. **The scroll** (`revealEntryID`, `showRevealed`): waiting for the app to be active and out of cardio focus, cancelled and repeated reveals, a
   stale one that scrolls the user away later, Reduce Motion, AccessibilityL.
6. **The List inside a `ScrollViewReader`:** drag to reorder, the keyboard, the sheets and the rest slab unchanged.
7. **Product choices made without the user** (the ticket's *Decisions made while building*): do they stay inside what the ticket and the user's
   words allow? Is anything else in D94 changed without being said?
8. **Tests:** the ticket lists every changed expectation. Is any of them a weaker check? Is a rule untested?
9. **Claims:** D100, D94's note, SPEC, README, the ticket and doc comments against the code.

## Run

- Unit: `CardFoldsTests`, `WorkoutActivityContentTests`, and any other suite you judge affected.
- UI, round 1: `FoldCardUITests`, `LivePrefillUITests`, `NoMachineNotesUITests`. `FloodlightSystemUITests.testRealLiveActivityDoneLogsTheSet` only right after
  restarting the simulator (the ticket's *Known flaky* says why).
- On **WT-Redesign-2** (`EB4328A1-87BD-4850-A3B2-A6E604701F1C`), `-derivedDataPath /tmp/wt-machine-codex`, `-collect-test-diagnostics never`; run
  `scripts/prepare-test-simulator.sh EB4328A1-87BD-4850-A3B2-A6E604701F1C` first. Leave WT-Floodlight and WT-iPhone27 alone. The author runs nothing
  heavy while you work. Keep the derived data for the next tickets.
- The author's results are in the ticket under *Evidence*: inspect them.

## Rules

Change nothing but the report. No phone, Apple account, backups, deploys or desktop control. No test may be weakened.

## Report

`work-record/machine-updates/codex-review-02.md`: numbered findings with severity P0–P3, file:line, the failure scenario and a suggested fix; what you ran, with counts
and exit codes; a last line that is exactly `Verdict: clear` or `Verdict: not clear`.
