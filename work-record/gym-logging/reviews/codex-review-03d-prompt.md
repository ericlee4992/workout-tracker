# Codex review — gym logging 03, round 4

Same rules, simulator, derived data and report format as `codex-review-03-prompt.md`. Previous report: `codex-review-03c.md` (four findings, reviewed at `0cb56615`).
**Diff range: `0cb56615..HEAD`** (the tip named in the message that sent you here). Findings → fixes → tests, and what the rule costs, are in the ticket, *Codex round 3*.

The rule changed instead of being patched: **a set's `weightEntry` is decided once, as it is logged** (`toggleCompletion`: kept on a plate-loaded machine without a bar, else nil). Finish does not
touch it. The mark on open sets is unchanged. `isUnknown` no longer excepts a bar. Two places differ from what your report suggested:

- *"Keep the valid old-bar history case"*: not kept. The logged row cannot say whether its bar was picked for an old number, so after a rack becomes plate-loaded nothing of its bar sets is suggested. The
  user chose no suggestion for numbers of unknown meaning; the loss is a grey number after a category edit.
- *Fresh input when a bar is picked over an unmarked weight*: not required, for the reason in the ticket. The total stays as typed and stays unmarked.

Please look hardest at:

1. **Finish** (`WorkoutSession.finish` through `saveWhole`; `startWorkout`, `resumableWorkout`, `TemplateDriftService.resolve`, both catches in `ActiveWorkoutView`): your refused-save probe on all paths with
   a later unrelated save and a fresh read; cardio, sensor samples and a workout discarded as empty restored too. `finishInPlace` must insert nothing. The rest is ended and saved first, on purpose.
2. **The rule**: can a logged set's way still change after logging, or a set reach a suggestion, a carry or One side without a known number? Un-complete and recheck after a category edit, both ways.
3. **Your round 3 probes** rerun against this tip, with the save counts.
4. **Claims**: D108, SPEC, the ticket and comments against the code. The older gaps in Cancel and the template update are recorded in `work-record/deferred-work.md`, outside this ticket.

What to run: build; the affected unit tests; UI `PlatesPerSideUITests`, `BarbellUITests`, `FloodlightFinishUITests` (Finish's screen code changed).

Write `work-record/gym-logging/reviews/codex-review-03d.md`; its last line is exactly `Verdict: clear` or `Verdict: not clear`.
