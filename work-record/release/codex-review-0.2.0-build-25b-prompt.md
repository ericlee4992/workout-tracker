# Codex release review — Stacked 0.2.0 (25), round 2

Same rules, repository and checks as `work-record/release/codex-review-0.2.0-build-25-prompt.md`. Your round 1 report:
`work-record/release/codex-review-0.2.0-build-25.md` (not clear, two P2 and one P3).

Diff since the reviewed `f1333a0a`: `git diff f1333a0a..HEAD` — records only (no app, server or test code).

Findings → answers:
1. and 2. (P2, an open workout crossing the update) → not fixed in this build, **by the user's decision** (2026-12-25). They were told that both need a workout started on build 24
   and unfinished when 25 first opens, that one tap could then log a weight that is wrong by half, and that finishing or cancelling the workout before installing avoids both.
   They chose "Release now, fix later" over fixing first. The build goes to the Developer group only, which is the user's own phone. Recorded as
   `work-record/gym-logging/issues/04-workout-open-across-the-update.md`, to be fixed before Friends get a build, and in the record, STATE and deferred work. Check that the ticket and
   the record state both faults, when they happen and how to avoid them correctly, and that no way into either fault exists without such a workout (that would be a new finding).
3. (P3, first launch) → the record's *First launch* paragraph rewritten: the app reopens the workout by itself, which suggestions go, the way given to other open sets, bars taken
   off, the next card after Done, and *One side*.

Runs due: none (no code changed; round 1's Unit plan 1703/1703 stands).

Write `work-record/release/codex-review-0.2.0-build-25b.md` in the same format, last line exactly `Verdict: clear` or `Verdict: not clear`.
