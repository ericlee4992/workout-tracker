# Codex review 03 (round 1) — read TestFlight feedback from the command line

You are the independent reviewer (T6). Claude implemented. Repository:
`/Users/ericlee06/.paseo/worktrees/1qmeipq9/testflight-feedback`, branch `ericlee4992/testflight-feedback`.
**Diff range: `2c9024f2..53aa85eb`** (`52240ebc` is the ticket itself; `53aa85eb` the implementation and records).

## Read first

- `AGENTS.md` — especially the self-check list (*privacy and data safety*, *errors read as absence*, *the wrong
  record*, *claims*) and the repository-is-public rule.
- The ticket: `work-record/tester-feedback/issues/03-testflight-feedback-script.md` (request, change, acceptance, and
  the implementation notes and evidence at the end).
- `server/README.md` → *Reading feedback* and the new *Reading TestFlight feedback*.
- The privacy promise behind the download clean-up: `server/src/pages.ts` (header comment; the policy text is
  unchanged) and public beta ticket 08's 30-day rule as `feedback.mjs` implemented it (`git show 2c9024f2:server/scripts/feedback.mjs`).

This is developer tooling under `server/scripts/`; no app (Swift) code, no stored format, no server endpoint changed.

## Review questions

1. **Shared clean-up and `feedback.mjs` regression** (`server/scripts/feedback-downloads.mjs`, `feedback.mjs`
   `pruneDownloads`). Is the refactor behaviour-identical for in-app downloads (15 days inclusive, always first, then
   the D1 check in production only, kept when the query fails)? Does skipping `testflight-*` names in the D1 check
   open a hole — could an in-app copy ever be named `testflight-…` (R2 keys are `feedback/<uuid>.<ext>`,
   `server/src/feedback.ts:157`) and so escape the "feedback is gone" deletion? Is the 30-day promise still kept for
   both kinds of copy?
2. **"Gone" deletion of TestFlight copies** (`testflight-feedback.mjs` `pruneGone`, `fetchKind`, `fetchEverything`;
   lib `goneDownloads`, `submissionsFromPage`). Can any failure — network, non-200, a 200 without `data`, a partial
   fetch (`--limit`), the page guard, a missing config — be read as "no submissions" and delete copies? Is `complete`
   right in every loop exit?
3. **The wrong record.** The single-resource endpoints return 200 for an ID of the *other* kind, relabelled (ticket,
   *Findings during implementation*). Check that every command takes the kind only from the list the ID is in
   (`lookUp`, `findSubmission`), that build and tester come from the submission's own relationship by exact type and
   ID (`submissionsFromPage`), and that the merge/sort is deterministic (`compareNewestFirst`).
4. **Token and network safety.** The bearer token is only ever sent to `https://api.appstoreconnect.apple.com`
   (`api`, `nextPageUrl`); screenshot downloads are fetched without it (`downloadScreenshots`: https, `*.apple.com`,
   `redirect: "error"`). Is the ES256 token right (`tokenParts`, `signToken`: header, claims, ≤ 20 min, raw r‖s
   signature) and refreshed before expiry (`bearer`)? Is any request not a GET?
5. **No IDs or key material in the repo.** Confirm no Key ID, Issuer ID or `.p8` content in the diff or the
   branch's history, and that error messages never print config values or the token (`checkConfig`, `loadConfig`).
   You may read `~/.appstoreconnect/stacked.json` to grep for its values; do not print them in the report. (The app's
   Apple ID was already on `main` before this task; the ticket says so — not a finding for this diff.)
6. **Inputs.** IDs may start with `-` (`parseArgs`); malformed IDs never reach a URL path or a file name; download
   names round-trip (`screenshotFileName`, `crashLogFileName`, `submissionIdOfDownload`); files are written mode 600
   in a 700 folder that is git-ignored (`server/.gitignore`).
7. **Claims.** Do server/README, the scripts' header comments, `pages.ts`'s comment and the ticket's evidence say
   exactly what the code does (exit codes, what is kept/deleted, "read-only")?
8. Anything else in the defect classes of AGENTS.md's self-check that applies.

## What to run

- `cd server && npm ci` (if `node_modules` is missing), then **`npm run test:scripts`** and **`npm test`** (vitest +
  node tests) and `npm run typecheck`; report counts and exit codes. Add a throwaway test of your own outside the repo
  if a question needs one.
- Offline checks of the scripts are fine (e.g. `HOME=<empty temp dir> node scripts/testflight-feedback.mjs list` for
  the missing-config path; `node scripts/feedback.mjs prune --local`).
- **Do not call the live App Store Connect API with the real config** (it is the user's Apple account) and do not
  run `feedback.mjs` against production (`--remote`, the default without `--local`). Inspect the author's live
  evidence in the ticket instead and say so. No build, simulator or UI tests are due: there is no app change.

## Evidence to inspect

The ticket's *Evidence* section: live exit codes and counts for `list`, `list --limit 2`, `show` × 3, `screenshot`
× 2, `crashlog` (saved and `--print`), the wrong-kind / unknown / malformed / usage paths, `prune` with fake gone
files, no-config, a wrong issuer (401), a forced page size of 1 (pagination), and the test counts.

## Rules

Modify nothing but the report. No phone, Apple account (beyond reading the config file for question 5), backups,
deploys or desktop control. Tester data: do not copy any into the report.

## Report

Write `work-record/tester-feedback/codex-review-03.md`: numbered findings, each with severity P0–P3, file:line, the
failure scenario and a suggested fix; then what you ran, with counts and exit codes. The last line must be exactly
`Verdict: clear` or `Verdict: not clear`.
