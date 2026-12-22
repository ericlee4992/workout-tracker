# Codex review — machine updates 02, round 2

Same rules as [round 1's brief](codex-review-02-prompt.md): you change nothing but the report, run unattended, use WT-Redesign-2 and
`/tmp/wt-machine-codex`, no second heavy run. Diff since the reviewed commit: **`c0f6e6e3..HEAD`**.

Your [round 1 report](codex-review-02.md): all eight findings accepted. Each with its fix and test is in the ticket
(`issues/02-fold-at-start.md`, *Codex round 1*). Please check:

1. **The bar and the empty drafts** (`PerformanceHistory.applyPrefill`, `emptyDrafts`, `prefillDrafts`): the "already inherited" early return
   compares reps, weight and unit. Can it keep a value that should have been replaced (a set type, preset or machine change)? Is a draft that
   the rows would fill now left empty for good?
2. **Emptying on an equipment change** (`WorkoutSession.chooseEquipment`): what the row shows afterwards, typed values, a half-typed field,
   choosing the same machine again.
3. **The plan handed over by a split** (`WorkoutSession.split`): the slots after sets were deleted or added, a second split, a failed save, and
   every reader of `plannedRepsBySet` (export, the card's Target line, template drift, Repeat, Save as Template).
4. **Folds kept after the runtime ends** (`WorkoutHeartRateCoordinator.releaseAlarm`, `CardFolds`): anything that relied on the clearing; a
   finished, cancelled or replaced workout.
5. **The scroll** (findings 6 and 7), and the claims in D100, SPEC and the ticket against the code.

Due: the affected unit suites (`CardFoldsTests`, `WorkoutActivityContentTests`, `PreviousPerformanceTests`, and the bar, preset, dumbbell and
session suites). UI: a fix changed row filling and one UI test, so `FoldCardUITests`, `LivePrefillUITests` and `BarbellUITests`. The author's
final run of the whole scope is in the ticket under *Evidence, round 2*.

Report: `work-record/machine-updates/codex-review-02b.md`, same format, last line exactly `Verdict: clear` or `Verdict: not clear`.
