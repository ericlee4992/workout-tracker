# Codex review — machine updates 02, round 3

Same rules as [round 1's brief](codex-review-02-prompt.md): you change nothing but the report, run unattended, use WT-Redesign-2 and
`/tmp/wt-machine-codex`, no second heavy run. Diff since the reviewed commit: **`3a2ee3c8..HEAD`**.

Your [round 2 report](codex-review-02b.md): all five findings accepted; each with its fix and test is in the ticket (`issues/02-fold-at-start.md`,
*Codex round 2*). Please check:

1. **The picked bar** (`CardFolds.noteBarChosen` / `choseBar`, `ExerciseEntryCard.chooseBar`, `PerformanceHistory.fill`, `LiveSetRow.loadPreviousAndPrefill`
   with `loadedFor`). One limit is known and left: after the app is closed the pick is only protected while the same numbers come back, since the
   stored format has nothing to remember it by and must not change in this ticket.
2. **The unchanged field** (`LiveSetRow.endsInCommit`): can a real edit go unsaved now? The check, bar mode, the unit switch, a fold or minimise while a
   field is in edit.
3. **Targets in a split**, and **the equipment change put back** (the in-place path; the sheet's alert).
4. **Claims:** D100, SPEC, the ticket.

Due: the affected unit suites. UI: a fix changed the set row, so `LivePrefillUITests`, `FoldCardUITests`, `BarbellUITests`. The author's runs are in the ticket
under *Evidence, round 3*.

Report: `work-record/machine-updates/codex-review-02c.md`, same format, last line exactly `Verdict: clear` or `Verdict: not clear`.
