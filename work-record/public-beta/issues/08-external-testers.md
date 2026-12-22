# 08 — External testers

Type: task
Status: **done 2026-10-17** — closed by the user; acceptance item 3 waived (see the last progress note)
Blocked by: 02, 04, 05, 06, 07
Implementer: Claude with the user; Reviewer: Codex for the privacy policy against the code and the server.
Branch: `ericlee4992/beta-08-external` off `main`.
Spec: [spec.md](../spec.md) → *Testers and distribution*. Decision: D60.

## Goal

The user's friends receive Stacked by email invitation through external TestFlight.

## Scope

- **Privacy policy** at the Worker's `/privacy` and a **support page** at `/support`: what the app keeps on the
  phone, what the server keeps (account, profile, training profile, AI usage counts, feedback), what goes to
  OpenAI and under what consent, HealthKit (read on the phone, never sent), deletion, contact. Checked against
  the code and the server by the reviewer; the user approves the wording.
- **App Privacy answers** in App Store Connect (draft in spec; confirm against the code).
- External group; beta app description using the tagline; feedback email; what-to-test notes; the build's
  Beta App Review; email invitations to the user's list of testers.
- Readiness pass before the first external build: DEVELOPMENT's escalation rule for a release candidate decides
  whether the full UI suite runs over 02–07 together; record the choice and results.
  **Includes the phone check of New Model → "Suggest exercises with AI"** (the `model-exercises` flow), which the
  user left out of build 4's check (2026-10-15: "include it as 08's final test"); confirm the request on the server.
- Server hygiene before strangers use it: AI limits verified in production, the off switch rehearsed, D1 backup
  (export) procedure written down.

## Acceptance

- [x] Policy and support pages live and approved by the user (2026-10-15, version `8e0434be`).
- [x] App Privacy answers saved; Beta App Review passed (build 5 approved, seen 2026-10-16; expires ~2027-01-14).
- [x] ~~At least one external tester installed the build, signed in, and sent feedback that reached the developer.~~
  **Waived by the user 2026-10-17:** feedback is general, ongoing input on the whole app, not a gate for this ticket.
  Met in part: an external (public-link) tester installed build 5 and, very likely, signed in with Apple; the feedback
  path itself was verified with the user's own feedback (build 2, ticket 07).

## Progress

### Privacy policy and App Privacy draft — 2026-10-03 (Claude)

[privacy-policy-draft.md](../privacy-policy-draft.md) on branch `ericlee4992/beta-08-privacy-draft`: the policy text
(phone-only data, the optional account and training profile, AI through the server to OpenAI, feedback, processors,
deletion, contact) and draft App Privacy answers, written from the code on `main` `7c70d14`. Sections that depend on
unbuilt work are marked *(after ticket NN)*. **Waiting on the user:** legal name, support email, effective date,
feedback retention, the age statement, and approval of the wording. Codex checks every statement against the code
and server before publishing. Open items listed at the end of the draft.

### Codex review 08 — response (round 1)

Report [codex-review-08.md](../reviews/codex-review-08.md) (HEAD `4cda004`): **not clear**, 17 findings (one P1); all taken in a
rewrite of the draft. The draft now states up front that it describes the external-test build (03/04/05/06/07 wired,
server deployed) and is not true of today's app. Corrections: Health reads named (heart rate, active/resting energy,
distances) and "never sent" narrowed to "not uploaded; leaves only if you send it" (#1); Apple Maps imagery requests for
a route's area disclosed as Apple's (#2, P1); the whole text scoped to the intended build, today's direct-to-OpenAI
flow recorded (#3); uninstall vs Health records, exports, backups and server data (#4); consent disclosures as a
release gate across all four surfaces and the consent-flag question (#5); height/weight declared as Health (#6);
Apple's collection/linkage definitions and OpenAI's 30-day abuse retention with the current link (#7); performance
diagnostics, Product Personalization, purpose names corrected, the address code and logs left open (#8); Cloudflare
logs 3 days Free / 7 Paid as placeholders pending a deployed check, no unverified "never what you sent" (#9); a
TestFlight section (#10); export formats (#11); deletion split into immediate live deletion, screenshot retries,
unlinked revocation retries and the iOS Settings remedy (#12); AI daily counts ~2–3 days and hourly clean-up (#13);
session expiry vs record removal (#14); manufacturer/model in the suggestion payload (#15); D1 Time Travel, backups
and downloaded screenshots (#16); release gates collected at the end (#17).

### Codex review 08b — response (round 2)

Report [codex-review-08b.md](../reviews/codex-review-08b.md) (HEAD `f9c70fb`): **not clear**, 4 findings (2 × P3, 2 × P2);
round 1 otherwise confirmed. Taken: the label reader vs AI identification (#1); "does not automatically include your
workout history or readings from Apple Health" instead of "Health data are not sent" (#2); a failed revocation's token
"kept separately from your deleted account record, solely to retry" — not "no longer linked to you" — and any failure,
not just Apple unreachable (#3); manual D1 exports' retention and the deletion of downloaded feedback copies (signed in
too) added to the deletion text as placeholders and to release gate 3 (#4).

### Codex review 08c — round 3: clear

Report [codex-review-08c.md](../reviews/codex-review-08c.md) (HEAD `d08306f`): **Verdict: clear** for the unpublished draft;
all four round-2 findings closed. Not a clearance of the release gates or of publication: the user's details and
decisions, the wired build, the deployed checks and the user's approval of the wording remain (draft → *Release gates*).

### Server hygiene: D1 backup procedure — 2026-10-15 (Claude)

Written in [server/README → Backups and restore](../../../server/README.md#backups-and-restore-ticket-08), with
`server/scripts/check-export.sh` (restores an export into a throwaway SQLite file; compares every table's row count
with production; integrity and foreign-key checks; read-only on production). Time Travel retention (7 days Free / 30
Paid) checked against Cloudflare's D1 docs. **Rehearsed:** `wrangler d1 export stacked --remote` →
`~/WorkoutTracker-Backups/server/2026-10-15-rehearsal/stacked.sql` (0600, 7,904 bytes, SHA-256 `d48c6cf5…e3e`, only the
user's own two accounts); the check passed (13 tables equal, integrity `ok`, exit 0); the same export with
`training_profiles` rows removed failed (exit 1). Not rehearsed: a Time Travel restore or a restore into a new remote
database (both replace or repoint live data; the user approves). **New for the user:** how long manual exports are
kept — the policy's deletion text depends on it.

**The user skipped (2026-10-15: "Skip both steps")** the production off-switch rehearsal and hitting the AI daily
limits on the live server; the server's unit tests cover both. Server hygiene is otherwise done.

### Privacy terms, pages and enforcement — 2026-10-15 (Claude)

**The user's answers (D61):** feedback kept 1 year; "not directed to children under 13"; manual exports kept 30 days;
**Workers Free for now** ("if something fails because of it, let me know" — check Workers metrics for exceeded-CPU
errors after the final test pass and report); support email the personal Gmail; effective date = the day it goes
live; legal name = the Apple Developer team's, read from build 4's provisioning profile: **Eunchan Lee**.

**Found:** a stored Workers Logs invocation record (dashboard, `PUT /v1/profile`, 2026-10-15 05:05) holds
`cf-connecting-ip`/`x-real-ip`, city, postcode, latitude/longitude, ISP, ASN, user agent and TLS fingerprints
(authorization masked). The server's own `ai request` line holds only flow/status/latency/tokens and script metadata.
Turned off invocation logs and traces (`wrangler.jsonc`) rather than disclose that.

**Built (not deployed):** one-year feedback expiry in the hourly `sweepFeedback` (≤ 1,000 rows a run, screenshots
queued due at once, same-run R2 delete; tests for the boundary, R2 failure and batching); `scripts/feedback.mjs`
deletes downloads older than 30 days or whose feedback is gone, keeps downloads only in `server/.feedback`, and gains
`delete <id>` for signed-out requests; server/README: export retention, re-deleting after a restore, the cron budget
(≤ 37 of Free's 50). `server/src/pages.ts`: the policy (from the cleared draft plus D61, Free-plan figures, logs) and a
support page; `npm run deploy` refuses while `POLICY_EFFECTIVE_DATE` is a placeholder. App: camera/photo usage strings
name Stacked's server; the Health read string names energy and distance and drops "never leaves it" (build 5).

**Verified:** server `vitest` 6 files / 224 tests passed; `tsc --noEmit` exit 0; `wrangler deploy --dry-run` accepted
the config; `npm run predeploy` exit 1 with the placeholder (as intended); `xcodebuild … iphonesimulator Debug build`
exit 0, built Info.plist carries the new strings. **Pending:** Codex review; the user's approval of the wording; deploy
(with the date) and confirm an hourly run; build 5; App Privacy answers; external group; Beta App Review; the final
test pass including New Model → Suggest exercises with AI.

### Codex review 08d — response (round 4)

Report [codex-review-08d.md](../reviews/codex-review-08d.md) (HEAD `6865caf`): **not clear**, 7 findings (5 × P2, 2 × P3); the
expiry's correctness/atomicity, the 37-statement budget, the log configuration and the console lines were confirmed.
Taken: download clean-up prunes by age first and independently of the database, keeps unexpired files when the
liveness query fails, has a `prune` command, and README makes "run it at least every 30 days while a download exists"
an operating rule; the policy now promises only "within 30 days" (#1). The restore promise is now honest — deleted data
may reappear; re-delete what can be identified and email testers about the rest — and README's procedure orders pause,
evidence export, restore into a new database, reconciliation of accounts/feedback/sessions/profiles/retention, check,
resume (#2). `--local` downloads in `server/.feedback-local` (#3). "Change or clear" → "change; deleting your account
removes it" (no clear action exists) (#4). New hourly `pruneSessions` (expired sessions; test) and sign-out wording
"if your iPhone can reach my server" (#5). Support page: "your account and the data linked to it", with the exceptions
pointed to (#6). Delete path: "in Settings, tap your name or email at the top, then Delete Account…" (#7). Also from the
notes: "about a year … hourly clean-up job (retries)", and logs described as diagnostic details with per-request
logging off. Server: 225 tests passed, `tsc` exit 0; `prune --local` removed only a file older than 30 days.

### Codex review 08e — response (round 5)

Report [codex-review-08e.md](../reviews/codex-review-08e.md) (HEAD `f14607e`): **not clear**; 08d #3–#7 closed, two open and
one new. Taken: downloads are pruned at 15 days or more (inclusive) and README requires `prune` at least every 15 days
while a download exists, so none outlives 30 (#1). Restore: delete every restored session (everyone signs in again),
take evidence twice (before the restore and immediately before switching), email testers about anything in the
unidentifiable gap; the policy adds "sign everyone out" (#2). D61 rewritten: the user's answers separated from Claude's
proposed terms (logs off, session prune, download and restore commitments, with what each narrowed and why), which
await the user's approval with the wording (#8). The 08d tally corrected to 5 × P2, 2 × P3. Verified: server 225
tests passed, `tsc` exit 0; `prune --local` removed files 15 and 20 days old and kept one 14 days old.

### Codex review 08f — round 6: clear

Report [codex-review-08f.md](../reviews/codex-review-08f.md) (HEAD `c7d47dd`): **Verdict: clear**, no open findings; 08e #1,
#2 and #8 closed. Clearance covers the source, wording and written procedures — not the user's approval, deployment,
the operating cadence, a rehearsed restore, build 5 or the App Privacy answers. **Next:** the user reads the pages
and approves the wording and Claude's proposed terms (D61); then, on the user's go-ahead, merge, set the date, deploy.

### Approval and release — 2026-10-15 (Claude)

**The user approved the wording and Claude's proposed terms ("Approve as written") and gave the go-ahead to merge and
deploy.** Pre-deploy export `~/WorkoutTracker-Backups/server/2026-10-15-pre-08-deploy/stacked.sql` (0600, 7,904 bytes,
SHA-256 `d48c6cf5…`, same as the rehearsal — no data change): `check-export.sh` OK (restores cleanly, counts match).
**Delete both exports (this and `2026-10-15-rehearsal`) by 2026-11-14** (D61). Effective date set to October 15,
2026; `npm run predeploy` passes; server 225 tests passed, `tsc` exit 0.
**Merged and deployed (the user's go-ahead):** `main` fast-forwarded to `0191b3f` and pushed (origin confirmed);
`npm run deploy` (predeploy guard passed) → version `8e0434be` at 2026-10-15 19:08 EDT, 100% (`wrangler deployments
list`). Live: `/privacy` 200 (effective October 15, 2026, Eunchan Lee, the email ×4, the age line, the delete path; no
brackets) and `/support` 200; `/v1/profile` without a token 401. For about a minute some requests got the old
version (edge propagation); then 20 of 20 served the new pages. `HEAD /support` returns 404 (only GET is routed) —
harmless for browsers. Policy acceptance item 1 met. **Hourly run confirmed:** Workers analytics (GraphQL
`workersInvocationsAdaptive`) shows 23:23 UTC (19:23 EDT) on `8e0434be`: 1 invocation, `success`, 0 errors, CPU P50
3.4 ms. The same query is in server/README for the Workers Free failure check.

### Build 5 — 2026-10-15 (Claude, the user's "yes")

Build number 5 committed and `main` fast-forwarded to `1ce3424` (pushed). Since build 4 (`5a4ca0c`) only
`project.pbxproj` changed (usage strings, build number): no stored-format change, no Gate S. `/tmp/wt-live02` had lost
its `.git` file (macOS temp clean-up), so the archive came from a new detached worktree
`/Users/ericlee06/orca/workspaces/Health App/release-build` at `1ce3424` with the identical `Config/Local.xcconfig`.
`xcodebuild … Release generic/platform=iOS archive` exit 0; the archive's app and widget are build 5, production
`WTServerURL`, `WTGoogleClientID`, the new camera/photo/Health strings, the font, team X68M8SR6NA. Upload
(`-exportArchive`, destination upload) exit 0, "Upload succeeded" 19:36 EDT. App Store Connect entries to paste:
[app-store-connect-08.md](../app-store-connect-08.md).

### App Store Connect — 2026-10-15 (Claude in Chrome with the user)

Build 5 installed on the user's phone ("Build 5 is in my phone"). The user accepted the updated Apple Developer Program
License Agreement. **Test Information** (TestFlight): Claude typed the fields from
[app-store-connect-08.md](../app-store-connect-08.md); the user added the phone number and saved. **App Privacy**
(Distribution): Claude entered the privacy URL and the 11 data types (each linked, not tracking; purposes as in the
file; the feedback limiter not declared — the user's choice); read back from the page; **the user published**.
**External group "Friends"** created; build 5 selected; the add-build dialog had "Sign-in required" ticked although the
Test Information page had it unticked — Claude unticked it; What to Test typed; "Automatically notify testers" on.
Submit for Review left to the user; **the user submitted it** — the Friends group showed build 0.1.0 (5) "Waiting for
Review" (2026-10-15). No testers invited yet.

**Google sign-in published (2026-10-15).** Google Auth Platform (project `stacked-511700`) → Branding: Claude entered
the home page `https://stacked-server.stacked-server.workers.dev/support` and privacy policy `…/privacy` (the user's
go-ahead); the user added authorised domain `stacked-server.workers.dev` (Claude's click was blocked by the permission
check), saved, and clicked **Publish app** → Audience shows **In production**, External. No logo, no terms link,
scopes unchanged (`openid email profile`). Branding shows "Your branding needs to be verified before it can be shown to
users" — not done: verification needs proof of owning the domain, which a `workers.dev` address likely can't give;
consequence is cosmetic (Google's screen may not show "Stacked"). To confirm with the first Google tester who is not a
listed test user.


**README brought up to date (2026-10-15/16, the user: "updating everything on my GitHub repo, such as README … so it
reflects current state").** README rewritten (Stacked, beta status, cardio, account/AI, feedback, privacy summary, server,
folder table, verification scope); server/README intro and package description; SPEC beta note; AGENTS.md now requires
README updates with user-visible changes. Screenshots `docs/readme/*.png` from 9 Floodlight capture UI tests (dark,
default size, sample data): FloodlightLive `testCaptureLiveDark`, FloodlightHistory/Gyms `…DarkDefault`, FloodlightWorkoutTab
`testCaptureDetailAndEditorDarkDefault`, FloodlightCardio `testLiveDark`/`testFinishedDark`, FloodlightFinish
`testCaptureReceiptDarkDefault`, FloodlightScan `testCaptureScanDarkDefault`, FloodlightAIRoutine
`testCaptureAIRoutineDarkDefault` — **TEST SUCCEEDED, 9 tests, 0 failures** (944 s). `name=WT-iPhone` failed
(it resolved to OS latest = 27.0; WT-iPhone runs 26.5): use `id=432F2F5D-E694-4140-99C2-B398DE9D360F`. Attachments via
`xcrun xcresulttool export attachments`; six chosen, halved. Codex review: round 1 `codex-review-readme.md` not clear (8 findings, all fixed in `ea6edf7`); round 2 `codex-review-readme-b.md` **clear**. The user: "do both" → `main` fast-forwarded to `8a94620` (2026-10-16); GitHub description and website (privacy page) set.

**Beta App Review passed (seen 2026-10-16).** App Store Connect → TestFlight → Friends: build 0.1.0 (5) status
**Testing**, "Expires in 90 days"; group still 0 testers. Next: invite testers (email or public link).

**Status check — 2026-10-17 05:30 EDT (Claude, read-only).** App Store Connect → TestFlight → Friends: **public link
on**, `https://testflight.apple.com/join/SWyzYCtB`, tester limit **20** (1 of 20 used). The one tester joined **through
the public link and is "Anonymous"** (Apple shows no name or email for public-link testers): iPhone 17 Pro Max,
iOS 27.0.1, installed 0.1.0 (5) on Oct 17, 1 session, no crashes, no TestFlight feedback (Screenshots: none) — not the
user's phone (iPhone 15 Pro Max), so an external tester; only the user can say whom they sent the link to. Friends
builds: **0.1.0 (6) "Testing", expires in 90 days** (submitted and through Beta App Review) and (5) "Testing".
Production D1 (counts and times only, no content read): a **new Apple-sign-in account created 2026-10-17 03:58 EDT**
(the third account; the user's are the Apple one of 10-14 and the Google one of 10-15) — most likely that tester
signing in — with 0 feedback and 0 AI requests. Feedback table: still only the user's build-2 row. AI requests: two
`routine-week`, one `scan-machine`, **no `model-exercises` yet**. So acceptance stands at: installed ✓, signed in
(probably — the account appeared ~the install day) ✓?, feedback ✗.
**Workers Free check (since 2026-10-15 23:00 UTC):** no `exceededCpu`; 116 `success` on `8e0434be` (CPU p50 3.1 ms,
p99 9.4 ms) and **1 `clientDisconnected`** at 2026-10-15 20:20:32 EDT (31.4 ms CPU, 1.48 s wall — the client hung up;
Cloudflare did not stop it for CPU). Also over 10 ms but successful: the 03:58 EDT sign-in (15.7 ms). The hourly job
rose from 3.4 ms (10-15) to 5–9.4 ms CPU. Reported to the user; re-check after the final test pass.

**Final test pass — release-candidate run (started 2026-10-17 05:33 EDT, Claude).** `main` fast-forwarded to
`d0ad275` (docs only; the user's "Yes, fast-forward"). Scope choice: build 6 is what external testers get, i.e. a
major release candidate → DEVELOPMENT's full UI suite (plus unit tests), over the 02–07 + 13 code together. Checkout
`d0ad275` (app code = build 6's `f5151c2`), WT-iPhone27 (iOS 27), software keyboard (`ConnectHardwareKeyboard` set to
false; **delete the key after the run** — it was unset), unit tests serial, then `WorkoutTrackerUITests` with 3
parallel workers. Detached PID **85237**; script/logs/results in `/private/tmp/claude-501/-Users-ericlee06-orca-workspaces-Health-App-public-beta/4d64fc4f-ce54-411a-8264-3205dc0deeab/scratchpad/rc08/` (`run.sh`, `unit.log/.status/.xcresult`,
`ui.log/.status/.xcresult`, `run.log`). Known failures on `main` before this run: AskAI drag-reorder,
FloodlightHistory light/dark `:100`, CoreLoop model-picker flake (STATE → Found 2026-10-02).
Phone part (the user): Goals keyboard on build 6; New Model → Suggest exercises with AI (confirm `model-exercises`
in D1); then the Workers Free re-check.

**Release-candidate run stopped (2026-10-17 ~05:37 EDT).** The user: "stop it. i don't think it's necessary." Claude had
started it without asking; stopped during the unit tests (process group 85237 terminated, no result recorded),
`ConnectHardwareKeyboard` deleted again (unset, as before), WT-iPhone27 shut down, derived data removed. **Decision: no
full UI suite for 08's readiness pass** — the per-ticket targeted runs (02–07, 13) stand; the pass is the phone checks.
The user on build 6: "the build 6 works well." Still open: New Model → Suggest exercises with AI (D1 had no
`model-exercises` request at 05:37 EDT), the Workers Free re-check, and the external tester's feedback.

**Suggest exercises with AI — server check (2026-10-17 05:41 EDT).** The user: "I tried suggest exercises with AI,
check the server." D1 shows **no `model-exercises` trace**: no `ai_requests` row and no `ai_usage` row for that flow
(a request reaching the OpenAI step always creates both, success or failure). Today's only AI request is a
`routine-week` (ok, 7.96 s) at 05:39:53 EDT from the Google account. A request refused before that step (401 signed
out, `ai_paused`, a 400 on the body) leaves no D1 trace, and Workers analytics has no path to tell. In the app the
button only appears once the New Model sheet has plate lines (after a scan), and asks for consent first. Asked the
user what the screen showed. **Found:** `ai_usage` 2026-10-15 `scan-machine` has `in_flight` 1 with 2 attempts and
only 1 logged request — matching the `clientDisconnected` invocation at 20:20 EDT that day: when the phone hangs up,
the Worker can stop before `proxyAI`'s `finally` (settle + log), leaving a held slot for the rest of that New York
day and no request row. Harmless at a limit of 60 (one slot) and gone the next day; a follow-up candidate
(`ctx.waitUntil` for settle/log), not a beta blocker.

**Suggest exercises with AI — confirmed (2026-10-17 05:42 EDT).** The user tried again: D1 `ai_requests`
**`model-exercises` ok at 05:42:36 EDT, 2.45 s**, 5,821 input / 110 output tokens, the Google account; `ai_usage` for
the day: 1 success, 1 attempt, 0 in flight. The earlier attempt did not reach the server (cause unknown; no trace).
**Workers Free re-check after the pass** (since 2026-10-15 23:00 UTC): `8e0434be` 131 `success` (CPU p50 3.0 ms, p99
9.4 ms, max 15.7 ms), 0 errors, no `exceededCpu`; still only the one `clientDisconnected` of 10-15 20:20 EDT. Nothing
for the user to act on. **Final test pass done** (phone: build 6 "works well", Goals keyboard, Suggest exercises with
AI; no full UI suite, the user's decision). **Remaining acceptance:** an external tester sends feedback that reaches
the developer (the anonymous public-link tester has an account but no feedback yet).

**Closed (2026-10-17).** The user: "for feedbacks, i'd rather it be like a general feedback for the whole app, not
specifically for this feedback. So you can close this ticket now." Acceptance item 3 is waived (above); the others are
met; the final test pass is done. Carried forward: the stuck-slot-on-disconnect follow-up candidate (05:41 note), the
D61 clean-up dates (exports by 2026-11-14; `feedback.mjs prune` every 15 days while a download exists), and the
user's idea of a place to track feedback (proposed as a new ticket).

## Comments
