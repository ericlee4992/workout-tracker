# Tester feedback (next update)

Changes the user asked for on 2026-11-14 (01–02) and 2026-11-28 (04) from testers' feedback, for the next TestFlight update. Built in order,
each UI-first, implemented by Claude and reviewed by Codex to "clear" before the next starts (T6). Version number,
What's New and the What to Test note are the user's decisions.

03 (2026-11-29) is developer tooling, not an app change: a script that reads TestFlight's own feedback next to
`server/scripts/feedback.mjs`.

| # | Ticket | Status |
|---|---|---|
| 01 | [One machine scan: remove "Read label on device"](issues/01-one-machine-scan.md) | done — Codex clear, merged (privacy page deploy waits for the user) |
| 02 | [Add a gym from the Train screen](issues/02-add-gym-from-train.md) | done — option C (D89), Codex clear, merged |
| 03 | [Read TestFlight feedback from the command line](issues/03-testflight-feedback-script.md) | done — Codex clear (round 2), merged |
| 04 | [Add an existing exercise to a machine](issues/04-add-existing-exercise-to-machine.md) | done — D93, Codex clear, merged (stored-format change → Gate S) |
| 05 | [Crash after completing a set (build 10)](issues/05-set-complete-crash.md) | done — still live in build 18, fixed: Codex clear (round 1), merged |
