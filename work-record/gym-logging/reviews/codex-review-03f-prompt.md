# Codex review — gym logging 03, round 6

Same rules, simulator, derived data and report format as `codex-review-03-prompt.md`. Previous report: `codex-review-03e.md` (two findings, reviewed at `3c490d1c`).
**Diff range: `3c490d1c..HEAD`** (the tip named in the message that sent you here). The ticket, *Codex round 5*, has each finding, its fix and tests.

**Finding 1** is fixed another way than you suggested. `chooseWeightEntry` no longer rolls back: it saves what was pending, and on a refusal assigns every open set's earlier values again (`DraftValues`,
all ten fields), as `saveValues` does; your round 4 control found that path intact. The assignment also overwrites what the backing context kept. Compared with a second context there is no merge
into the screen's context to get right. `aSwitchTheStoreRefusesIsNeverWritten` refuses inside the real save (the store made read-only as the backing context is about to save), then saves a sibling's
reps or the notes with no fetch in between, and reads with another container. It failed on `3c490d1c` with your result and passes now.

**Not changed:** the automatic row with every set logged. It is `saveNewSet`'s, the same as Add Set and a bar on `main`, loses nothing, and is item 2 of refused saves 01. If you hold it blocks this ticket, say why
it differs from Add Set.

Please look at:

1. Your refusal probes for the switch again: both ways, old and known numbers, mixed cards, bars left from a rack, a second refusal, then later saves of a sibling, the notes and the gym. Can the values assigned
   again overwrite anything the user changed in between?
2. Is every field `PlateLoading.choose` and `settle` can change among those put back?
3. **Finding 2**: SPEC, the comments and refused saves 01.

What to run: build; the affected unit tests; UI `PlatesPerSideUITests`.

Write `work-record/gym-logging/reviews/codex-review-03f.md`; its last line is exactly `Verdict: clear` or `Verdict: not clear`.
