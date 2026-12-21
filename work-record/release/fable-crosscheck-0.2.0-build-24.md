# Fable cross-check — Stacked 0.2.0 (24)

## Round 1

Checked the published state: `origin/main` = `89b6c6411ee9386f39ad5e12368804afbda9e1ce` (fetched 2026-12-21 11:52 PST).
Run from the worktree `~/orca/workspaces/Health App/release-0.2.0-24`, branch `ericlee4992/release-0.2.0-24`, HEAD
`89b6c641` (as expected; `git diff --stat origin/main HEAD` is empty). STATE, the record, the tickets and deferred work
were read with `git show origin/main:<path>`; line numbers below are the published files'. Cross-checker: Fable agent
`orca_session_id:9601df6b-b8d7-4768-acc1-300fdc2eee26` (Orca terminal `term_84bceaff-854b-48f8-ba42-cb813c5345c3`).

`scripts/release-sync-check.sh 0.2.0 24` — exit 0: 21 `ok`, 2 `WARN`, 0 `FAIL`. The two warnings were GitHub Tests
50885039297 and Server 50885039399 on `89b6c641`, still running at 11:52 (see CI below). Its last line:

```
SYNC CHECK: clean (0.2.0 (24); 2 warning(s))
```

### Findings

Four findings. None is about the build itself: the shipped commit, the archive, the build number, the stored format,
the Gate S decision, the server statement, the live privacy page, the What to Test note and the record's counts all
match the evidence. All four are lines written before the deploy and the upload that still read as current, or
something in progress that no record names.

**1. STATE offers a worktree for removal that is already gone.**

- Claim: `docs/STATE.md:72–73` "the scan-no-consent worktree `~/orca/workspaces/Health App/scan-no-consent` (merged)
  can be removed too."
- Evidence: `git worktree list` → four entries: the home checkout, `public-beta`, `release-0.2.0-24`, `release-build`.
  `ls -d ~/orca/workspaces/"Health App"/*` → `public-beta`, `release-0.2.0-24`, `release-build`. `orca worktree list` →
  the same four for Health App. `orca agent list` → the home-checkout session's last reply: "The scan session has
  finished and I've removed its workspace; the branch is still saved on GitHub." The branch is kept and merged:
  `ericlee4992/scan-no-consent` = `origin/ericlee4992/scan-no-consent` = `48e36b27`.
- Why it misleads: a resuming session is told to do a removal that was done, and looks for a checkout that is not
  there. The same place is named as current in two more lines: the record `work-record/release/0.2.0-build-24.md:113–114`
  "a new session in this worktree: the previous one is in the scan-no-consent worktree", and
  `work-record/scan-no-consent/issues/01-remove-scan-permission-page.md:7` "worktree
  `~/orca/workspaces/Health App/scan-no-consent`".
- Fix: STATE:72–73 → "the scan-no-consent worktree was removed 2026-12-21 (branch kept)". Record:114 → "the previous
  one was in the scan-no-consent worktree, since removed". Ticket line 7 → add "(removed 2026-12-21; branch kept)".

**2. Deferred work still lists the deploy, the first API-key upload and the build-24 phone checks as not done.**

`docs/STATE.md:90–91` makes [deferred work](../deferred-work.md) the list of open items ("which took over every open
item from the old STATE"), and STATE:22 and :40 send the reader there. The release commits did not touch it
(`git diff --stat 48e36b27..origin/main -- work-record/deferred-work.md` → empty). Four entries are now wrong:

- `work-record/deferred-work.md:111–115` "The privacy page source is ahead of the deployed page — machine updates 05
  (machine photos) and scan-no-consent 01 (D105 …): approve the words, set `POLICY_EFFECTIVE_DATE`, deploy … Deploy
  before a build with D105 reaches testers, so the page stops saying the scan asks first."
  Evidence: STATE:57–60 and the record:128–131 say the user approved the words and the server was deployed from
  `8889ed13`; `git show 8889ed13:server/src/pages.ts | grep POLICY_EFFECTIVE_DATE` → `"December 21, 2026"`;
  `curl -s https://stacked-server.stacked-server.workers.dev/privacy` → 200, "Effective December 21, 2026", "Only
  building a week of templates asks your permission first", the machine-photo words. A session working from this
  entry would ask the user to approve words they approved and plan a deploy that happened.
- `work-record/deferred-work.md:104`, under "Release and server tooling not yet seen working": "The first real upload
  with the App Store Connect API key (agent-skills 08): build 24's."
  Evidence: the record:135–137 "Upload succeeded 2026-12-21 11:50 PST … the first upload signed in with the App Store
  Connect API key"; `/tmp/stacked-release-0.2.0-24/upload.log:70` "Upload succeeded." It has been seen working.
- `work-record/deferred-work.md:109–110` "A Gate S wizard was proposed (agent-skills 02) and never built; worth it
  before the next stored-format change (machine updates 05 is one: `main` now carries it)."
  Evidence: that change shipped in build 24 and the user skipped Gate S for it (record:62–66). "The next stored-format
  change" is no longer 05.
- `work-record/deferred-work.md:33` "Any of them can be tried on build 23, unless the row says otherwise." and
  `:45–48`, four rows that start "**Not in build 23:**" (machine updates 01, 02, 03 and 05; :48 adds "and it changes
  the stored format").
  Evidence: these are in build 24 (record:17–33); STATE:34 says "Phone checks for 01–05 are open in their tickets".
  Nothing in the table says which build to try them on, and after the user installs 24 the intro line is wrong for
  the phone.
- Fix: remove :111–115 (or replace it with one line: "D104's privacy words for the machine list are drafted, not in
  `pages.ts`", which STATE:60 already says); remove :104; :109–110 → "worth it before the next stored-format change
  (build 24's went out with Gate S skipped by the user)"; :33 → "…can be tried on build 24 (rows marked 'From build
  24' need it)", and :45–48 → "**From build 24:**".

**3. Seven records the release lists still say "in no build", "not deployed" or "the next release's".**

The brief asks for every ticket the record lists; their Status lines are what a session opening the ticket reads
first.

- `work-record/machine-updates/issues/01-quick-fixes.md:4` and `…/02-fold-at-start.md:4`: "merged into `main` …; in
  no build yet; a phone check is open".
- `work-record/scan-no-consent/issues/01-remove-scan-permission-page.md:4`: "Status: **done** — Codex round 2 clear,
  merged into `main` 2026-12-21 (not in a build; privacy words not deployed)".
- `work-record/machine-updates/issues/05-machine-photos.md:4`: "The privacy page's new words are in the source, **not
  deployed**." and `:8–9`: "The user waived the phone backup for it (2026-12-20: "ignore all the backup stuff"), so
  no Gate S." The record:65–66 says the opposite of the second: "The overnight waiver of 2026-12-20 covered building,
  not installing; this decision covers installing build 24" — Gate S was needed and the user skipped it on 2026-12-21.
- `work-record/machine-updates/issues/06-recognise-machine.md:4–5`: "Status: **built — measure before deploy** (merged
  into `main`, recognition OFF …; server not deployed; no accuracy measured)". The server's `machines` input is
  deployed (STATE:31, :59; the record:128); what is left to deploy is D104's privacy words.
- `work-record/machine-updates/spec.md:34–35`: the Server column reads "privacy text (not deployed)" for 05 and
  "**deploy + privacy text** (not deployed)" for 06.
- `work-record/agent-skills/issues/08-asc-key-upload.md:3–4`: "The first real upload with the key is the next
  release's."
- Evidence: the record:17–43 lists all of these as build 24's contents; `git diff --stat 48e36b27..origin/main` →
  README, `project.pbxproj`, `server/src/pages.ts`, STATE and the five release files only, so no ticket was touched.
  These lines were true until the deploy and the upload; each now states the opposite of the record.
- Why it misleads: a session picking up 06 ("measure, approve, deploy, turn on") reads that the server has not been
  deployed and that 05's words are unpublished; one checking 05's Gate S reads "no Gate S"; one looking for where
  01, 02 or D105 shipped reads "in no build".
- Fix: one clause each. 01, 02: "in build 24 (2026-12-21); a phone check is open". Scan-no-consent 01: "in build 24;
  privacy words deployed 2026-12-21". 05:4: "…deployed 2026-12-21 (effective December 21, 2026); in build 24";
  05:8–9: add "For installing build 24 Gate S was needed and the user skipped it (2026-12-21, release record)".
  06:4–5: "in build 24, OFF; the server's input deployed 2026-12-21 (inert); left: measuring, D104's privacy words
  and their deploy, turning it on". Spec:34–35: "privacy text (deployed 2026-12-21)" and "input deployed 2026-12-21;
  D104's privacy words not yet". Agent-skills 08: "The first real upload with the key was build 24's (2026-12-21,
  exit 0)."

**4. The after-upload check is in progress and no record says so; no Tests run has finished on the shipped code.**

- Claims: `docs/STATE.md:5–6` "Next: the user's App Store Connect steps" and STATE:18 "**Waiting on the user (build
  24)**" are the only next steps given. STATE:72 mentions "once build 24's checks are clear" without saying which
  checks or that one is running. The record's *Build and upload* (`0.2.0-build-24.md:113–144`) ends at the user's
  steps and has no cross-check line; its only CI line is :105 "GitHub Tests 50875900164 on main 48e36b27 —
  completed, success (before this branch)".
- Evidence:
  - `git grep -n -i 'fable\|cross-check' origin/main -- docs/STATE.md work-record/release/0.2.0-build-24.md` → no
    match. `docs/agents/release-cross-check.md` ("Starting the agent"): "Record its agent ID in the release record."
    `orca agent list` → "Health App › release-0.2.0-24 · claude terminal · working … Fable crosscheck 0.2.0 build 24"
    (this agent), and the release session, also working.
  - `gh run list --branch main --limit 12` → Tests **50884024148** on `8889ed13`: completed, **cancelled**
    (`gh run view 50884024148 --json jobs` → `unit-tests` cancelled at 19:52:07Z; `.github/workflows/tests.yml:21–23`
    cancels a run when a newer push arrives, and `89b6c641` was pushed at 19:51Z). Tests **50885039297** on
    `89b6c641`: `in_progress` at 11:56 PST. Server 50884024090 on `8889ed13` and Server 50885039399 on `89b6c641`:
    success. The sync check's last `ok` line reports only the Server run.
- Why it misleads: if the release session ended now, a resuming session would read "nothing left but the user's
  steps": it would not know testflight-release step 11 is open, which agent holds it, or that the only GitHub Tests
  result for build 24's code is the one on `48e36b27` — before the build number and the privacy date changed. A red
  Tests run "is a real failure: read it" (AGENTS.md), and nothing points at the run to read.
- Fix: in the record's *Build and upload*, add the Fable line now ("Fable cross-check
  (`orca_session_id:9601df6b-b8d7-4768-acc1-300fdc2eee26`, report): round 1 not clear, 4 records findings") and the
  CI line once 50885039297 ends ("GitHub Tests 50885039297 and Server 50885039399 on `89b6c641` — …; Tests
  50884024148 on `8889ed13` was cancelled by that push"). In STATE's first bullet, name step 11 as open until this
  report ends `Verdict: clear`. If the fixes are pushed, the runs to quote are the ones on the new tip.

### Not counted as findings (no wrong action follows; fix if you are editing anyway)

- The record:106–107 "Not verified: … the server deploy (step 7 → before step 9)" stands twenty lines above :128–131,
  which records the deploy and its live check. The block was written before the deploy; "(since done: Build and
  upload)" would close it.
- `work-record/release/0.2.0-build-23.md:92–93` "**Friends** is still open: no record says build 23 was given to
  outside testers." STATE:35–36 and build 24's record:143–144 say build 24 replaces that step.
- STATE at build 23's record commit (`c2616112`, line 27) said "Whether one was taken before build 20 was never
  said." The sentence is gone from STATE:49–50. It is about a backup before a build two installs back; nothing is
  waiting on it.
- `work-record/machine-updates/spec.md:4` names the worktree `~/orca/workspaces/Health App/machine-updates`, removed
  after the overnight run (STATE said so before this release). `report-2026-12-20.md:9–13` says "next build" for
  01–05: a dated report.
- The release worktree has four live Orca terminals (`orca terminal list --json`): the release session
  `term_7a990eca…`, "Test progress" `term_920d6329…`, the Codex reviewer `term_7e5acfd0…` (the ID the record:113
  gives) and this one. STATE:71–72 says to remove the worktree once the checks are clear; they close with it.
- Orca's comment on the home checkout still reads "Handoff ready: main 5a894da pushed; AI installed; … signing
  expires Sep 24" (`orca worktree list`). STATE does not cite it; it is months old.
- Local `ericlee4992/beta-22-wip` is an ancestor of `origin/main`, while `origin/ericlee4992/beta-22-wip` is not
  (local is "ahead 4, behind 2" of it). STATE:82–83 lists the branch as not in `main` and says to ask before deleting
  it; unchanged since before build 23.
- `~/.paseo/worktrees/` still has two empty directories (`0iy09ltb`, `1qmeipq9`); `git worktree list` has no Paseo
  entry, as STATE:75 says.

### Checked and consistent

- **Sync check:** `scripts/release-sync-check.sh 0.2.0 24` → 21 `ok`, 2 `WARN`, 0 `FAIL`, exit 0.
- **Commits:** `git log -1 --format='%H %ad %s' <sha>` for every SHA in the record and STATE's top bullets —
  `48e36b27` (scan-no-consent 01's merge record, the branch point: `git log -1 --format=%p 4ebfd066` → `48e36b27`),
  `4ebfd066`, `544357f5` (review brief), `472310d6` (round 1 fixes), `8889ed13` (round 2 clear, 11:46 PST),
  `89b6c641` (the upload record, 11:51 PST), `6534e3ae` (build 23), `7dc623f3` (build 20), `e6baf839` (the commit
  behind the old deploy) all exist and are what the text says. Shipped commit `8889ed13` = the archive's name =
  `git -C ~/orca/workspaces/"Health App"/release-build rev-parse HEAD` (detached, no tracked changes) =
  an ancestor of `origin/main` (`git merge-base --is-ancestor`). `git diff --stat 8889ed13..origin/main` → README,
  STATE and the record only, so `main`'s app and server code is the shipped build's. Home checkout: `main`, clean, at
  `89b6c641`.
- **Record's contents:** `git diff --stat 6534e3ae..48e36b27 -- WorkoutTracker WorkoutTrackerWidget
  WorkoutTrackerWatch Config server` → 56 files, 4116 insertions, 824 deletions (the record:13–14).
  `git show 8889ed13:WorkoutTracker.xcodeproj/project.pbxproj | grep -E 'CURRENT_PROJECT_VERSION|MARKETING_VERSION' |
  sort | uniq -c` → 10 × 24, 10 × 0.2.0. `git show 8889ed13:WorkoutTracker/Domain/MachineRecognition.swift` line 25 →
  `static let isOn = false`.
- **Archive and upload:** `PlistBuddy` on the archive → app and widget `0.2.0 (24)`, team `X68M8SR6NA`, `WTServerURL`
  = the production server, `WTGoogleClientID` present; archive created 11:48:30 PST. `archive.log:7` "ARCHIVE OK".
  `upload.log` (modified 11:50:42 PST) → "Upload succeeded." and "** EXPORT SUCCEEDED **" — the record's and STATE's
  11:50 PST.
- **Evidence block:** `xcrun xcresulttool get test-results summary --path /tmp/wt-rel24-unit.xcresult` → Passed,
  1578 total, 1578 passed, 0 failed, 0 skipped; `unit.log` ends "** TEST SUCCEEDED **", "XCODEBUILD EXIT 0".
  `/tmp/stacked-release-0.2.0-24/server-vitest.log` → 11 files, 365 passed (365). STATE:38–39 gives the same counts.
- **Release review:** `codex-review-0.2.0-build-24.md` reviews `544357f5` and ends `Verdict: not clear` (two P3);
  `codex-review-0.2.0-build-24b.md` reviews `544357f5..472310d6` and ends `Verdict: clear` — the record:113–126.
  `orca terminal list --json` → `term_7e5acfd0-d4ca-4c2d-9c53-17d901f86d37` "Write codex review 0.2.0-24" in this
  worktree.
- **Branches, tags, worktrees:** `git branch -r --no-merged origin/main` → exactly the eight STATE:82–85 names
  (`UI_design`, `beta-18-exercise-media`, `beta-22-wip`, `cardio-design-prototype`, `finish-summary-second-pass`,
  `redesign-visual-proposal`, `review-cardio-implementation`, `ui-redesign-16-active-workout`);
  `git branch --no-merged origin/main` → those plus the local-only `review-*`, `cardio-api-research`,
  `ai-template-followup-review`, `redesign-prototype` STATE:85–86 names. `ericlee4992/release-0.2.0-24` is pushed and
  merged. `git tag` → only `design/*` tags; STATE names none. `git worktree list` → the home checkout, `public-beta`
  (`ericlee4992/beta-18-exercise-media`), this worktree, `release-build` (detached `8889ed13`) — STATE:70–74, except
  finding 1. `orca worktree list` → the same four.
- **CI:** `gh run view 50875900164 --json headSha,status,conclusion` → Tests, `48e36b27`, completed, success (the
  record:105). Server 50884024090 on `8889ed13` and Server 50885039399 on `89b6c641` → success. Tests: finding 4.
- **Gate S and the stored format:** `git show <commit>:WorkoutTrackerTests/StoreFormatGuardTests.swift | grep
  Fingerprint` → `approvedFingerprint` `7084bb11…` at `6534e3ae` (build 23, on the phone per STATE:45), `3ce4f926…` at
  `8889ed13`, where `build23Fingerprint` is `7084bb11…`; `802d4257…` at `7dc623f3` (build 20) and `a9e75644…` at
  `dd385f1f` (build 22), the Friends chain in the record:68–70. Gate S is recorded as needed and as skipped by the
  user's decision, with the same quote, in the record:6–7 and :62–66 and in STATE:15–16 and :46–48; no line claims a
  backup exists.
- **Server:** `git diff --stat 6534e3ae..8889ed13 -- server` = `git diff --stat e6baf839..8889ed13 -- server` →
  `ai.ts`, `pages.ts`, `test/scan-match.test.ts`, `README.md` (the record:74–78); `git ls-tree 8889ed13
  server/migrations/` ends at 0009. Live, 2026-12-21 11:53 PST: `/privacy` → 200, "Effective December 21, 2026", the
  photo words and D105's sentence; `/support` → "add machines by typing them in rather than scanning"; an unsigned
  `POST /v1/ai/scan-machine` → 401 (the record:129–131).
- **What to Test note:** `git grep -n 'Build 24 reorganises' origin/main` → the record:86 only; STATE:20 and the
  record:142 point to it. That the user kept the wording knowingly is recorded at the record:88–91.
- **The user's next steps:** the record:138–144 and STATE:18–22 agree (processing → Developer → Builds → + → 24 →
  Add → install without a separate backup → try the machine changes; Friends when wanted, with the note; the D105
  fallback in deferred work, which has it at :116–118). README:200–205 agrees: newest build 24, the phone on 23,
  outside testers on 20. No build-23 step is left as current in STATE (STATE:35–36).
- **Nothing dropped:** `git log -1 --format=%H -- work-record/release/0.2.0-build-23.md` → `c2616112`. Its STATE's
  open items: "the user's list of app updates" → machine updates 01–06, in build 24 (STATE:23–34); "UI tests have not
  been run on iOS 27.3" → run by the tickets, the one failure at STATE:39–40; Friends for build 23 → STATE:35–36;
  *Server*, *Checkouts and simulators* and *Still open* → carried over, the five *Still open* bullets word for word.
  `git diff 8889ed13..origin/main -- docs/STATE.md` → the pre-upload bullets (D105's words awaiting approval, 05 and
  06 "in no build yet", the server "ahead of" the deploy) are each replaced by their outcome.
- **Links:** `git cat-file -e origin/main:<path>` for every relative link — the record 20 of 20, STATE 18 unique
  targets of 18 (the sync check counts 22 links, all resolving). STATE is 101 lines, 9,306 bytes.

### Not checked

- **App Store Connect:** that Apple received and is processing build 24 and that it is in no group. Out of scope.
- **The phone:** that it still has build 23, and anything about its data. STATE cites the user (2026-12-20).
- **The server's deployed version:** `debd2262-a72b-454b-92cd-9c3c0053b385`, "replacing `48018d36`", and that the
  deploy came before the upload — Workers version IDs and times need the Cloudflare account. Only the live pages
  were read, at 11:53 PST, after both.
- **The upload's exit code and its "UPLOAD OK" line:** `scripts/testflight.sh:261` prints that line to the terminal,
  not to `upload.log`; the log has xcodebuild's "Upload succeeded." That the API key was what signed in is the
  record's statement.
- **The user's words:** the approval, "Publish, Dec 21", "Skip it — rely on the app's own safety copy" and the kept
  What to Test note come from chats this agent cannot read; checked only that each is recorded as the user's and
  quoted the same everywhere. The note's content was not judged (the brief).
- **Codex's own runs:** `/tmp/wt-rel24-codex-unit.xcresult` exists; its logs were not reread.
- **UI tests:** none were run for the release branch (the record says so) and none here.
- **GitHub Tests 50885039297 on `89b6c641`:** still running when this round was written (finding 4).

Verdict: not clear
