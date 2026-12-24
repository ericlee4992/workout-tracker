# Codex review — gym logging 01, round 4

Same rules, simulator and report format as `work-record/gym-logging/reviews/codex-review-01-prompt.md`; derived data
`/tmp/wt-gym01-codex`. Your round 3 report: `codex-review-01c.md`. **Diff since the reviewed commit: `ff26926c..HEAD`** (the tip named in the
message that sent you here). The ticket's *Codex round 3* section lists both findings, their fixes and tests.

Check in particular:

1. **Finding 1.** `MachineCreation.Created` is built from the saved objects, after the save, in the isolated context; `resolve` compares the machine
   and every exercise row, `logNew` the machine and the first exercise. Both callers of `resolve` (New Machine, the scan's result page) and the
   log report it as saved, not logged. Can an ordinary Add or Try Again, with nothing changed, now be refused?
2. **Finding 2.** D106's sentence, and its new one about Try Again.

**Runs due:** build and the affected unit tests. No screen or UI test changed: inspect the author's UI run (every class that adds a machine,
`MachineRecognitionUITests` included) instead of repeating it, and say so. The server did not change. Do the reading first and **build and
test nothing until `/tmp/gym01/done-r6.status` exists**: the author's run is using the Mac. Then inspect `/tmp/gym01/{unit,ui}-r6.xcresult`.

Write `work-record/gym-logging/reviews/codex-review-01d.md`, ending with exactly `Verdict: clear` or `Verdict: not clear`.
