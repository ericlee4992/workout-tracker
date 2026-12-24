# Codex review — gym logging 01, round 3

Same rules, simulator and report format as `work-record/gym-logging/reviews/codex-review-01-prompt.md`; derived data
`/tmp/wt-gym01-codex`. Your round 2 report: `codex-review-01b.md`. **Diff since the reviewed commit: `0c2be04d..HEAD`** (the tip named in the
message that sent you here). The ticket's *Codex round 2* section lists each finding, its fix and its test.

Check in particular:

1. **Finding 1.** `MachineRecognition.Scope` now holds rows (`gymRow`, `workoutRow`, `machineRows`); `see(_:)` adds machines first met when the
   answer arrives or the choices are offered, and never moves a known id. The ticket names
   the explicit save before each, and lists what is still found by id: is either list wrong or incomplete? `usableMachine` now throws on an
   unreadable store; `listedMachine` only draws the choices.
2. **Finding 2.** The refusal (`mixedUp`) also applies to New Machine outside a workout. Is any ordinary, unshared exercise refused?
3. **Finding 3.** `ScanMatchNotes` is keyed by the entry's row (set after `addEntry` saved it) and bound to the machine's and workout's rows.
4. **Finding 5.** The gym page now passes `onPickFromList` beside `onManual`: signed out, offline and failure must still go to typing.
5. **Findings 4, 6** and the claims in D106 and SPEC.

**Runs due:** build, the affected unit tests, and `MachineRecognitionUITests` (UI behaviour changed); the server did not change. Do the
reading first and **build and test nothing until `/tmp/gym01/workout-r5.status` exists**: the author's scope run is using the Mac. Then
inspect its results (`/tmp/gym01/{unit,gyms,workout}-r5.xcresult`).

Write `work-record/gym-logging/reviews/codex-review-01c.md`, ending with exactly `Verdict: clear` or `Verdict: not clear`.
