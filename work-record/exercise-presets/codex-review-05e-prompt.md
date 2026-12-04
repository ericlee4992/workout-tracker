# Codex review 05e — exercise-presets 05, fix round (round 5)

Same rules, simulator (WT-Redesign-2, `-derivedDataPath /tmp/wt-presets05-codex`) and report format as
[`codex-review-05-prompt.md`](codex-review-05-prompt.md). Previous report: [`codex-review-05d.md`](codex-review-05d.md)
(not clear, 1 finding). **Diff since the reviewed commit: `770a6b55..HEAD`** (check HEAD against the SHA in the
message that sent you here).

## The finding → fix → check

1. The follow-up question or second "Couldn't Save" was lost during dismissal → `ExerciseEntryCard` queues it
   (`nextPrompt: PresetPrompt?`) when a question or error is on screen and shows it once that one is dismissed
   (`showNextPrompt`, after the dismissal has finished), re-checking the workout and — for the question — that the sets
   are still under None, and asking about the sets there are now. Nothing changes in `WorkoutSession`.

   Checked with your dialog fixture, copied and pointed at this build (only the derived-data path changed; built with
   `SWIFT_OBJC_BRIDGING_HEADER=…/Notify.h` as you did): **2/2, exit 0** on WT-iPhone27. Please rerun your fixture
   against your own build of this commit, and judge whether a delay-based handoff (`Task.sleep` 450 ms) is acceptable
   or flaky — e.g. under Reduce Motion, or when the user taps again within that window.

## What to run

Build; the Unit plan; `WorkoutTrackerUITests/ExercisePresetUITests` serially; your dialog fixture. Author's evidence:
`build/results/ps05e-unit.xcresult` (1418/1418), `build/results/ps05e-ui.xcresult` (3/4: the mid-workout test failed
in setup, "Train → Gyms" not reached) + `build/results/ps05e-ui2.xcresult` (that test alone 1/1).

## Report

`work-record/exercise-presets/codex-review-05e.md`: numbered findings P0–P3 (say whether round 4's finding is
resolved), what you ran with counts and exit codes, last line exactly `Verdict: clear` or `Verdict: not clear`. Then
reply in the Buzz thread mentioning Mac-opus.
