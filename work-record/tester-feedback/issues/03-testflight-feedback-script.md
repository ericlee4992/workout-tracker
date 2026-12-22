# 03 — Read TestFlight feedback from the command line

Status: **done** — Codex clear (round 2), merged into `main`. Claude implemented, Codex reviewed (T6).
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
  - `GET /v1/apps?fields[apps]=name,bundleId` → the app (`com.ericlee4992.workouttracker`; its ID is `appId` in the config).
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
- Codex review clear (`review-round` skill; report `work-record/tester-feedback/reviews/codex-review-03.md`).
- Add this ticket's row to `work-record/tester-feedback/README.md`; update STATE at checkpoints.

## Comments

### Progress — implementation (Claude, 2026-11-29)

**Config source (decided per the brief):** `~/.appstoreconnect/stacked.json` (mode 600, outside the repo) with
`keyId`, `issuerId`, `appId`; the key is `~/.appstoreconnect/private_keys/AuthKey_<keyId>.p8`. No environment
variables. Documented in server/README → *Reading TestFlight feedback*.

**Files:**
- `server/scripts/testflight-feedback.mjs` — the CLI: `list [--limit N]`, `show <id>`, `screenshot <id>`,
  `crashlog <id> [--print]`, `prune`. Only GET requests; the token is only sent to `api.appstoreconnect.apple.com`
  (next links on any other origin are refused; pre-signed screenshot links are fetched without it, `redirect: "error"`,
  https on `*.apple.com` only).
- `server/scripts/testflight-feedback-lib.mjs` — the pure parts (arguments, config check, token, page parsing,
  merge, lookup, download names, the "gone" filter, list formatting).
- `server/scripts/feedback-downloads.mjs` — the 15-day clean-up, now shared: `feedback.mjs` calls it instead of its
  own copy (same rule, same folder) and its D1 "feedback is gone" check skips `testflight-*` files (they are never in
  D1; without the skip it would delete every TestFlight download). The TestFlight script removes its own copies whose
  submission is in neither list, only after both lists were read to the end without error.
- `server/scripts/testflight-feedback.node-test.mjs` (20 tests), wired into `npm test` and `npm run test:scripts`.
- server/README (new subsection; the shared-clean-up sentence), `server/src/pages.ts` header comment (points to the
  shared module; the privacy text is unchanged).

**Findings during implementation (live API, 2026-11-29):**
- `GET /v1/betaFeedbackScreenshotSubmissions/{id}` and `…CrashSubmissions/{id}` both return 200 for an ID of the
  *other* kind, relabelled with the URL's type (a crash ID via the screenshot URL comes back with `screenshots: []`).
  So `show`/`screenshot`/`crashlog` find the ID in the app's two full lists (exact ID; one ID in both refused) and
  take the kind from the list it is in. `…/crashLog` of a screenshot ID is a 404.
- IDs are base64url-like (letters, digits, `_`, `-`; 23 characters seen) and may start with `-`: the ID is always the
  word after the command, never parsed as an option. Download names use `.` as the separator
  (`testflight-<id>.<n>.jpg`, `testflight-<id>.crash.ips`), which cannot occur in an ID.
- `sort=-createdDate` is accepted; the merge sorts locally anyway (ties by ID, unknown times last).

**Decisions made here (minor, the brief's latitude):** `crashlog` saves to `server/.feedback/` by default and
`--print` writes to stdout; partial screenshot downloads exit 1; a page without a `data` list is an error, never an
empty list.

**Not in the repo:** the Key ID, Issuer ID and key material — checked by reading the three values from the config at
run time and searching the working tree (tracked and untracked) and `origin/main..HEAD` history: none. The app ID was
already in `docs/STATE.md` and `work-record/public-beta/issues/01-paid-team-testflight.md` on `main` before this task,
and in this ticket's first commit `52240ebc`; this round removes it from the ticket text (history not rewritten — the
user's call).

### Evidence (2026-11-29, branch tip before the Codex brief)

Live runs against App Store Connect, output kept in `/tmp/tf-acc/` while testing and deleted afterwards (tester details not recorded):
- `list` → exit 0; 3 submissions (2 screenshot, build 18, 📎; 1 crash, build 10), newest first; footer from
  `meta.paging.total`. `list --limit 2` → exit 0, 2 entries.
- `show` × 3 → exit 0 each (7 lines; kind line, tester, build/device, details, screenshot/crash hint, comment).
- `screenshot` × 2 → exit 0; each saved one JPEG (1290×2796), mode `-rw-------`.
- `crashlog` → exit 0; 17,682 bytes saved, mode 600; `--print` → exit 0, byte-identical to the saved file.
- Wrong kind: `crashlog <screenshot id>` and `screenshot <crash id>` → exit 1 with a clear message; unknown ID →
  exit 1; malformed ID (`a/b`) → exit 2; unknown command → usage, exit 2.
- `prune` with two fake `testflight-FakeGone1.*` files and one unparsable `testflight-odd-name` → exit 0; the two
  fakes deleted ("its submission is gone"), the three real downloads and the odd name kept.
- No config (`HOME` pointed at an empty folder): `list` → exit 2 with the setup message; `prune` → exit 0, files kept.
- A wrong `issuerId` (temporary config, key folder symlinked, not copied) → 401 message, exit 1.
- `node scripts/feedback.mjs prune --local` → exit 0 (the refactored clean-up loads and runs).
- The test downloads were deleted afterwards: `server/.feedback/` is empty, so no prune date is due.

Tests: `npm run test:scripts` (both node test files: feedback-args 4 + testflight-feedback 16) → **20 pass, 0 fail**;
`npm test` exit 0 — vitest **10 files, 341/341**, then the node tests; `npm run typecheck` exit 0.

**Verified:** the four commands and `prune` against the live API (exit codes above); the shared clean-up's age rule
and the cross-script skip (unit test with a temp folder and `utimesSync`); token shape and signature (generated
P-256 key); server vitest unaffected.
**Not verified:** `feedback.mjs` against production D1 after the refactor (needs wrangler on the production account;
the changed code path is covered by the unit test and the `--local` smoke run); a real expired screenshot link (the
live links were valid).
**Pagination, live:** a throwaway copy in `/tmp` with the page size forced to 1 (removed afterwards) — `list` exit 0,
the same 3 entries in the same order as the one-page run, following `links.next`; `show` of the second screenshot
submission (on its list's second page) exit 0.
**Known flaky:** none.

### Codex round 1 — not clear (1 × P3)

Brief `work-record/tester-feedback/reviews/codex-review-03-prompt.md` (diff `2c9024f2..53aa85eb`), sent at `1a2680ec` to
Codex agent `a2317ae2-24fb-4217-81c4-6c778548a433` (Paseo workspace `wks_9fd426c595850813`). Report:
`work-record/tester-feedback/reviews/codex-review-03.md`.

[Report](../reviews/codex-review-03.md). Codex ran `npm run test:scripts` 20/20, `npm test` (vitest 341/341 + 20/20), typecheck
(all exit 0), and an offline harness (fetch replaced) for the clean-up's failure paths: copies kept on network failure,
503, a page without data, the page guard and a limited list; deleted only on complete empty lists. It inspected (did
not rerun) the live evidence.

1. **P3 — a `.jpeg` download name did not round-trip** (`image/jpg` or an unmapped type with a `.jpeg` URL gave
   `testflight-<id>.1.jpeg`, which `submissionIdOfDownload` did not read, so the "gone" clean-up kept it; the 15-day
   rule still removed it). **Fix (`1a0b34e1`):** `screenshotFileName` maps `image/jpg` (any case) and a `.jpeg`/`.JPEG`
   path to `jpg`; the parser also accepts `jpeg`. **Regression test:** "every screenshot name made round-trips and is
   deleted once gone, whatever the type and URL" — 8 content types × 7 URLs, each name parsed back and deleted when
   absent from the lists. `npm run test:scripts` **21/21**; `npm test` exit 0 (vitest 341/341 + 21/21); typecheck exit 0.

### Codex round 2 — clear

[Report](../reviews/codex-review-03b.md) (brief `codex-review-03b-prompt.md`, diff `53aa85eb..1a0b34e1`). No findings; #1
resolved. Codex reran `npm run test:scripts` 21/21, `npm test` exit 0 (vitest 10 files 341/341, node 21/21),
typecheck exit 0, `git diff --check` exit 0, and its round-1 `.jpeg` reproduction (now `….1.jpg`, round-trips).

**Final — Verified:** the four commands and `prune` live (round-1 evidence above); node tests 21/21; server vitest
341/341; typecheck; no Key ID, Issuer ID or key material in the tree or branch history (author and Codex scans).
**Not verified:** `feedback.mjs` against production D1 after the clean-up refactor; an expired live screenshot link.
**Known flaky:** none.
**Smoke on the final tip (`b8a52060`, after the round-1 fix):** `list` exit 0, 3 entries; `screenshot` exit 0, saved
`testflight-<id>.1.jpg`; the download deleted afterwards (`server/.feedback/` empty) and all temporary output in
`/tmp` removed. `scripts/check-secrets.sh --all` clean; Key ID and Issuer ID absent from the tree and
`origin/main..HEAD`.
