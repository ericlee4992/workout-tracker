# Codex review — gym logging 03, round 3

Same rules, simulator, derived data and report format as `codex-review-03-prompt.md`. Previous report: `codex-review-03b.md` (four findings, reviewed at `8dc6fe81`).
**Diff range: `8dc6fe81..HEAD`** (the tip named in the message that sent you here). Findings → fixes → tests are in the ticket, *Codex round 2*. None is disputed.

The change behind findings 1 and 2: a weight typed on **any** equipment in a running workout is marked `weightEntry = .total` as it is typed
(`WorkoutSession.markTypedTotal`), so an unmarked number is unknown wherever the set goes. `finishInPlace` removes the mark from sets of equipment that does not ask. Please look hardest at:

1. **Known and unknown.** Can an unknown number still gain the mark without a weight being typed (bars, prefill, Add Set, presets, undo, unit switch, dumbbell counterpart)?
   Can one typed on this build lose it and be emptied? A suggestion from unmarked history that is logged and un-completed stays unknown on purpose.
2. **What is stored.** After Finish, is the mark gone from every set of a machine that is not plate-loaded, a bar set included, and kept on every one-side set? A failed Finish. A stray workout
   finished by the next start. Does the mark in a running workout change anything outside plate-loaded machines: fingerprints, the Lock Screen, prefill, both exports?
3. **`settle` / `isSettled`** agree for equipment that does not ask, and a settled card writes nothing.
4. **Findings 3 and 4**, and your round 2 probes rerun against this tip.

What to run: build; the affected unit tests; UI `PlatesPerSideUITests`, `GreyPrefillUITests`, `BarbellUITests` (UI behaviour changed for old sets).

Write `work-record/gym-logging/reviews/codex-review-03c.md`; its last line is exactly `Verdict: clear` or `Verdict: not clear`.
