# Codex review 03b (round 2) — fix round

Same rules, reading and report format as `work-record/tester-feedback/codex-review-03-prompt.md` (no live App Store
Connect calls, no production D1, modify nothing but the report).

Previous report: `work-record/tester-feedback/codex-review-03.md` (not clear, 1 × P3).

**Diff since the reviewed commit:** `53aa85eb..1a0b34e1` (`1a2680ec` and `b9112460` are the brief and records only).

| Finding | Fix | Regression test |
|---|---|---|
| #1 P3 `.jpeg` names did not round-trip | `server/scripts/testflight-feedback-lib.mjs` `screenshotFileName`: `image/jpg` (case-insensitive) and a `.jpeg` path → `jpg`; `submissionIdOfDownload` also accepts `jpeg` | `server/scripts/testflight-feedback.node-test.mjs` "every screenshot name made round-trips and is deleted once gone, whatever the type and URL" (8 types × 7 URLs) |

**Runs due:** `cd server && npm run test:scripts`, `npm test`, `npm run typecheck` (no UI, no build: no app change).
Author's results: test:scripts 21/21; npm test exit 0 (vitest 10 files 341/341, node 21/21); typecheck exit 0.

Write `work-record/tester-feedback/codex-review-03b.md`, ending with exactly `Verdict: clear` or `Verdict: not clear`.
