# Codex review — machine updates 02, round 4

Same rules as [round 1's brief](codex-review-02-prompt.md): you change nothing but the report, run unattended, use WT-Redesign-2 and
`/tmp/wt-machine-codex`, no second heavy run. Diff since the reviewed commit: **`9eae5a0d..HEAD`**.

Your [round 3 report](codex-review-02c.md): all four findings accepted; each with its fix and test is in the ticket (`issues/02-fold-at-start.md`,
*Codex round 3*). Please check those four fixes, what they touch (`LiveSetRow`'s commit and refresh, `PerformanceHistory.applyPrefill`,
`CardFolds.BarChoice` / `noteAdded`), and the claims. One choice to judge: a set changed to a type with no history at all keeps its numbers, as before this
ticket; only a history the bar cannot carry empties it.

Say for each finding whether it is **new in this ticket, made easier to hit by it, or older and independent of it**, so that an older and independent one can be
recorded in deferred work instead of growing this ticket further.

Due: the affected unit suites; UI `LivePrefillUITests`, `FoldCardUITests`, `BarbellUITests`. The author's runs: the ticket, *Evidence, round 4*.

Report: `work-record/machine-updates/codex-review-02d.md`, same format, last line exactly `Verdict: clear` or `Verdict: not clear`.
