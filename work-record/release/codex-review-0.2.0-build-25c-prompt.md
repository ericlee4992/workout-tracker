# Codex release review — Stacked 0.2.0 (25), round 3

Same rules, repository and checks as `work-record/release/codex-review-0.2.0-build-25-prompt.md`. Your round 2 report:
`work-record/release/codex-review-0.2.0-build-25b.md` (not clear, one P2).

Diff since the reviewed `aeeafdb2`: `git diff aeeafdb2..HEAD` — records only (no app, server or test code).

1. (P2, reps only in a new workout) → not fixed in this build, **by the user's decision with the wider scope** (2026-12-25). They were told that the first answer had rested on a
   wrong claim, the steps the new case takes (a logged set's weight emptied, the category changed to Plate-loaded mid-workout, Add Set), that the grey reps would be logged if not
   changed, and that no weight goes wrong. They chose "Still release now" over fixing first. Ticket 04 is widened (both orders, the controls, preset adoption), and the record, the gym
   logging spec, STATE and deferred work name both cases.
2. The *First launch* precision → corrected: a weight the user entered whose meaning is unknown gets no way.

Runs due: none. Check that the widened wording is right and complete. The decision to release is the user's; `Verdict: clear` means the records state the known faults correctly and nothing
new stands against the build.

Write `work-record/release/codex-review-0.2.0-build-25c.md` in the same format, last line exactly `Verdict: clear` or `Verdict: not clear`.
