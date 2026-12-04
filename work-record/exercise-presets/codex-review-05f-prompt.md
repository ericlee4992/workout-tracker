# Codex review 05f — exercise-presets 05, fix round (round 6)

Same rules, simulator (WT-Redesign-2, `-derivedDataPath /tmp/wt-presets05-codex`) and report format as
[`codex-review-05-prompt.md`](codex-review-05-prompt.md). Previous report: [`codex-review-05e.md`](codex-review-05e.md)
(not clear, 1 finding). **Diff since the reviewed commit: `9ee6e21e..HEAD`** (check HEAD against the SHA in the
message that sent you here). Only `ExerciseEntryCard.swift` changed in the app.

## The finding → fix → check

1. The waiting question was an untracked task a newer choice could not supersede → it stays on the card, replaceable,
   until shown: `promptSettling` + an owned, cancellable `settleTask` cover the dismissal window; `prompt` queues into
   `nextPrompt` while a dialog is up or settling (newest wins); every `choose` starts with `cancelPendingPrompt()` (an
   explicit None clears it, also when already selected); `onDisappear` clears it; the window's end presents what
   `nextPrompt` holds then, re-checked by `present`.

   Checked with your round-5 fixtures (`rapid`, `wide`) and the original, copied and pointed at this build, on
   WT-iPhone27 — see the ticket's round-5 section for counts: with Reduce Motion all pass (wide three times); with
   normal motion `rapid` passes, and `testFreshQuestion`'s instant label read after the second Yes failed 2/2 while a
   4-second wait for the label passed 3/3. Please rerun your fixtures on your build of this commit, in both motion
   settings, and say whether that instant-read failure is the fixture racing the update or something in the card.

## What to run

Build; the Unit plan; `WorkoutTrackerUITests/ExercisePresetUITests` serially; your dialog fixtures. Author's evidence:
`build/results/ps05f-unit.xcresult` (1418/1418), `build/results/ps05f-ui.xcresult` (4/4).

## Report

`work-record/exercise-presets/codex-review-05f.md`: numbered findings P0–P3 (say whether round 5's finding is
resolved), what you ran with counts and exit codes, last line exactly `Verdict: clear` or `Verdict: not clear`. Then
reply in the Buzz thread mentioning Mac-opus.
