# Codex review 03 — round 1

Reviewed `2c9024f2..53aa85eb` on `ericlee4992/testflight-feedback`. Checkout HEAD was
`b911246094536ff15202869cc3ca20b99d6c474f`; the two subsequent commits contain the brief and handoff records,
not implementation changes. Claude implemented; Codex independently reviewed. Only this report was modified.

## Findings

1. **P3 — Generated `.jpeg` names do not round-trip through the cleanup parser.**
   `server/scripts/testflight-feedback-lib.mjs:165–166,173`.
   When an accepted image response has a MIME type outside the three explicit mappings (for example `image/jpg`)
   and its URL ends in `.jpeg`, `screenshotFileName` produces `testflight-<id>.1.jpeg`. The parser accepts only
   `jpg|png|heic`, so `submissionIdOfDownload` returns null and `goneDownloads` keeps the copy even after both full
   lists confirm that its submission is gone. This contradicts the documented gone-submission cleanup and the
   filename round-trip requirement. The shared 15-day age cleanup still removes it; this does **not** break the
   30-day bound when the documented prune schedule is followed.

   Reproduced offline with synthetic inputs:
   `screenshotFileName('FakeID', 0, 'image/jpg', 'https://example.apple.com/image.jpeg')` →
   `testflight-FakeID.1.jpeg`; parsing returns null; filtering against an empty live-ID set returns no deletions.
   Normalize the URL-derived `jpeg` extension to `jpg`, or accept `jpeg` in the parser, and add a regression test
   asserting both round-trip identity and removal when absent from the full lists.

## Review observations

- The shared age cleanup preserves the original inclusive 15-day rule and runs before fetching data. Production
  D1 checking still retains files when its query fails and skips TestFlight copies. In-app R2 basenames are UUIDs
  (`server/src/feedback.ts:154–157`), so that skip does not exempt an in-app download.
- Lookup uses complete lists and exact submission IDs; related tester/build lookup uses exact type and ID.
  Sorting is deterministic. Invalid input IDs cannot reach a URL path or download name.
- Limited lists are not passed to gone-submission deletion as complete. A fresh full fetch is used when needed.
  Network/HTTP failures, missing data and the page guard retain unexpired copies.
- JWT signing uses ES256 with a 64-byte raw signature, a 15-minute lifetime and refresh after 10 minutes.
  Requests use GET. API URLs are origin checked; screenshot downloads omit authorization and reject redirects.
  Config parse/key-loading errors suppress sensitive values. Downloads are created with file mode 600 and folder
  mode 700 in the existing git-ignored location.
- A value-aware scan found no actual Key ID, Issuer ID or private-key content in tracked files or the patches and
  messages of all four branch commits. No values were printed. The pre-existing app ID is not a finding.

## Verification

- `npm run test:scripts`: exit **0**, **20/20** tests passed.
- `npm test`: exit **0**, Vitest **10/10 files, 341/341 tests**, followed by **20/20** Node tests.
- `npm run typecheck`: exit **0**.
- `git diff --check 2c9024f2..53aa85eb`: exit **0**.
- Independent throwaway harness `/tmp/tf-review-offline.mjs`: exit **0**. It copies the three modules outside the
  repository, generates a synthetic key/config and replaces fetch entirely (no live requests). Seven cases verified
  copy retention on network failure, HTTP 503, missing data, a repeating next link reaching the page guard, a limited
  list followed by full lookup, and a live ID; only successful complete empty lists removed the fake copy. Each CLI
  case exited **0**, as expected for cleanup. Missing-config `list` exited **2**.
- Separate synthetic `.jpeg` reproduction: exit **0**, demonstrated finding 1.
- Inspected the author's ticket evidence for live command counts, exit codes, pagination, wrong-kind handling,
  downloads and authentication failure. These are author-reported live results, not independently rerun here.

**Verified:** server tests/typecheck, offline cleanup control flow, pure parsing/signing/identity tests, credential
scan and the cleanup filename defect above.
**Not verified:** live App Store Connect calls, production D1, expired live screenshot links. No app build,
simulator, UI test, installation or deployment was due or performed; no Swift/app/server-endpoint change.
**Known flaky:** none observed.

Verdict: not clear
