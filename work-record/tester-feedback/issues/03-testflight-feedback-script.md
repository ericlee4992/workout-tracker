# 03 — Read TestFlight feedback from the command line

Status: **ready** — Claude implements, Codex reviews (T6).
Type: task
Driver: Paseo
Worktree: `~/.paseo/worktrees/1qmeipq9/testflight-feedback` (Paseo workspace `wks_9fd426c595850813`), branch
`ericlee4992/testflight-feedback` off `origin/main` `2c9024f2`.

## The user's request (2026-11-29)

The user asked to check the app's feedback. In-app feedback (Profile → Send Feedback) is already read with
`server/scripts/feedback.mjs`. TestFlight's own feedback (screenshot feedback and crash reports sent from TestFlight)
lives in App Store Connect; the user created an App Store Connect API key so agents can read it too, and asked for a
proper script next to `feedback.mjs` so both inboxes are checked the same way.

## Today

- The key is on this Mac only, outside the repo: `~/.appstoreconnect/private_keys/AuthKey_<KeyID>.p8` (mode 600),
  role Developer (read-only for our use). The Key ID and Issuer ID were given to the dispatching agent in chat; they
  are **not** to be committed (public repo). Read them from the environment (`ASC_KEY_ID`, `ASC_ISSUER_ID`) or a
  small config file outside the repo (e.g. `~/.appstoreconnect/stacked.json`) — pick one, document it in
  server/README, and fail with a clear message when missing. Ask the user (through the session that dispatched you,
  or in the brief's reply) for the two IDs if you need them to run it; do not search chat logs for them.
- A throwaway prototype that already works (ES256 JWT with Node's built-in `crypto`, no dependencies) is at
  `~/.buzz/.scratch/asc/asc.mjs`; read it, do not copy it blindly. Verified 2026-11-29 against the live API:
  - `GET /v1/apps?fields[apps]=name,bundleId` → app `6822152192`, `com.ericlee4992.workouttracker`.
  - `GET /v1/apps/{id}/betaFeedbackScreenshotSubmissions?include=build,tester` → 2 items (build 18, 11/27–28).
  - `GET /v1/apps/{id}/betaFeedbackCrashSubmissions?include=build,tester` → 1 item (build 10, 11/12).
  - `GET /v1/betaFeedbackCrashSubmissions/{id}/crashLog` → `data.attributes.logText` (the .ips text).
  - Screenshot URLs in `attributes.screenshots[].url` are pre-signed and expire (`expirationDate`, about a week).
- A developer-forum report (May 2026, unconfirmed by Apple) says these endpoints sometimes stop returning new
  submissions; the README should tell the reader to compare with App Store Connect → TestFlight → Feedback when in
  doubt.

## Change

`server/scripts/testflight-feedback.mjs`, modelled on `feedback.mjs` (its style, its argument parsing helper if it
fits, its README section):
- `list [--limit N]` — screenshot and crash submissions merged, newest first: ID, time (New York), kind
  (screenshot/crash), build number, tester name, device and iOS, the comment's first line, 📎 when screenshots exist.
  Follow `links.next` pagination up to the limit.
- `show <id>` — the whole comment and details.
- `screenshot <id>` — download its screenshots to `server/.feedback/` (git-ignored; the same 15-day clean-up and
  30-day promise as `feedback.mjs` apply — reuse or share that pruning, don't invent a second policy).
- `crashlog <id>` — print or save the crash log text (same folder and clean-up).
- Read-only: no delete, no writes to App Store Connect.
- Unit-test the pure parts (JWT claims/header shape, merging/sorting, argument parsing) the way
  `feedback-args.node-test.mjs` is tested; no network in tests.
- server/README → a "Reading TestFlight feedback" subsection next to "Reading feedback" (key location, the two IDs'
  source, commands, the forum caveat). AGENTS.md's tester-data rule still applies to the repo.

## Acceptance

- Running `list`, `show`, `screenshot`, `crashlog` against the live API gives the 3 known items (run it; record exit
  codes and counts, not tester details, in this ticket).
- No key material, Key ID or Issuer ID in the repo or the commit history.
- Node tests pass; `server` vitest unaffected.
- Codex review clear (`review-round` skill; report `work-record/tester-feedback/codex-review-03.md`).
- Add this ticket's row to `work-record/tester-feedback/README.md`; update STATE at checkpoints.

## Comments
