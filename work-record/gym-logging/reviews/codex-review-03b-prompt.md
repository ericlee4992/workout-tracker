# Codex review — gym logging 03, round 2

Same rules, simulator, derived data and report format as `codex-review-03-prompt.md`. Previous report: `codex-review-03.md` (eight findings, reviewed at `0599bf0f`).
**Diff range: `0599bf0f..HEAD`** (the tip named in the message that sent you here). Findings → fixes → tests are in the ticket, *Codex round 1*. None is disputed.

`PlateLoading` (`WorkoutTracker/Domain/WeightEntry.swift`) is rewritten around one rule: a card's open sets always read the same way, and a number whose meaning nobody knows
(`isUnknown`) stays without a way until a weight is typed over it. Please look hardest at:

1. **The rule itself.** Can two open sets still read differently, or `isSettled` say true when they do? Unchecking in every order, with typed and unsaved text in another
   row (`LiveSetRow.toggleCompletion` flushes first), after a relaunch.
2. **Unknown numbers.** Any path left that suggests, carries, halves, labels or logs one nobody typed. The deliberate choice: *One side* picked while such a number
   is open empties that box (D108), and typing a weight makes it known. Is anything the user typed lost another way?
3. **`isLoggable` now refuses `holdsOldSuggestion`.** Any caller that uses it for something else (finishing, pruning, the next set) and now behaves differently?
4. **Saves.** Unchecking goes through `saveWhole`; `saveNewSet` puts the other rows back after a failure; the settle before the Lock Screen's Done.
5. **Equipment.** `equipmentChanged(areTotals:)`: numbers typed on equipment that does not ask are known totals; from another plate-loaded machine an unknown one stays unknown.
6. **The breakdown** also changed for bars ("45 + 23.755 × 2 = 92.51 lb").
7. Your round 1 probes (mixed undo, activity host, build 24 commands), rerun against this tip.

What to run: build; the affected unit tests; UI `PlatesPerSideUITests`, `GreyPrefillUITests`, `BarbellUITests` (UI behaviour and UI test code changed).

Write `work-record/gym-logging/reviews/codex-review-03b.md`; its last line is exactly `Verdict: clear` or `Verdict: not clear`.
