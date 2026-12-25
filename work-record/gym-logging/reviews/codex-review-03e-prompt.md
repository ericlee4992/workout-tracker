# Codex review — gym logging 03, round 5

Same rules, simulator, derived data and report format as `codex-review-03-prompt.md`. Previous report: `codex-review-03d.md` (five findings, reviewed at `38b1e025`).
**Diff range: `38b1e025..HEAD`** (the tip named in the message that sent you here); against `main`: `83766c36..HEAD`. The ticket, *Codex round 4*, has each finding, its fix and tests.

**Findings 3 and 5 are fixed. Findings 1, 2 and 4 are accepted as real, and moved out of this ticket** to `work-record/refused-saves/issues/01-a-refused-save-changes-nothing.md`, for your judgement:

- They are on `main` without this ticket (`83766c36`), and you found them in `saveWhole` and `saveNewSet` generally. The fix is a different write boundary for the whole workout screen, needing its own review.
- The user asked for this ticket only. Whether and when to do the other is theirs; they are told of it.
- Round 3's Finish change is taken back, so this branch makes neither worse. Please confirm: the Finish, start and recovery code and `ActiveWorkoutView`'s Finish equal `main`'s.
- If you hold that something in **this ticket's own diff against `main`** makes a refused save worse than on `main`, that is a finding here. The one effect I know of is named in the ticket.

Please look at:

1. **Finding 3**: your correction probes again (weight, unit picker, reps; rack, selectorized, free weight, assisted, plate-loaded), exports, Finish, category change, and the next card's check.
2. Whether a logged set's way can still change after logging by any path in the app, History's editor included.
3. The new ticket: is the gap described completely and correctly? The comment on `saveWhole` too.
4. **Claims**: D108, SPEC, the ticket and comments against the code.

What to run: build; the affected unit tests; UI `PlatesPerSideUITests`, `BarbellUITests`, `FloodlightFinishUITests`.

Write `work-record/gym-logging/reviews/codex-review-03e.md`; its last line is exactly `Verdict: clear` or `Verdict: not clear`.
