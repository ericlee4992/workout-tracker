# Fable cross-check — Stacked 0.2.0 (25)

## Round 1

Checked the published state: `origin/main` = `839dbcaf2d5f286f108d47659fa451649a850f64` (fetched 2026-12-25 03:41 PST).
Run from the worktree `~/orca/workspaces/Health App/release-0.2.0-25`, branch `ericlee4992/release-0.2.0-25`, HEAD
`839dbcaf` (as expected; equal to `origin/main`). Line numbers are the published files'. Cross-checker: Fable agent
`orca_session_id:a62fc0ba-58c0-445e-89f9-9635a7830897` (Orca terminal `term_1b76eab6-90cf-4094-b346-0848e9cf8fed`).

`scripts/release-sync-check.sh 0.2.0 25` — exit 0: 21 `ok`, 1 `WARN`, 0 `FAIL` (at 03:41; a run a few minutes earlier had
two warnings, and the Server run has finished since). The warning: "GitHub Tests 51778609179 on 839dbcaf is still
in_progress — look again". Its last line:

```
SYNC CHECK: clean (0.2.0 (25); 1 warning(s))
```

### Findings

Three findings, all in the records. None is about the build: the shipped commit, the archive, the build number, the
stored format, the Gate S decision, the server statement, the What to Test note and the record's counts match the
evidence.

**1. STATE says the record tells how far step 11 has got; the record does not mention step 11.**

- Claim: `docs/STATE.md:12` "After-upload check: step 11 is running (the record says how far)."
- Evidence: `git grep -n -i -E "step 1[01]|sync check|fable|cross-check" origin/main --
  work-record/release/0.2.0-build-25.md` → one hit, line 45, "after the upload (step 10)". *Build and upload* ends at
  line 126 with "Next (the user)". No sync-check result, no cross-check agent and no report link are in it.
  `docs/agents/release-cross-check.md:13`: "Record its agent ID in the release record." `orca agent list` → this agent
  is `orca_session_id:a62fc0ba-58c0-445e-89f9-9635a7830897`, "working", in the release worktree.
- Why it misleads: a session resuming now follows STATE to the record and finds nothing: it cannot tell whether the
  sync check ran, whether a cross-check agent exists, which one to send round 2 to, or where its report is. It would
  start a second agent (the guide allows one per release) or take step 11 as not started.
- Fix: add a line to the record's *Build and upload*, as build 24's record has (its lines 145–162): the sync check's
  result, the Fable agent's ID and terminal (above), the report's link and "round 1 **not clear**, 3 records findings".
  Keep STATE:12 as it is until the verdict is clear, then replace it with the outcome.

**2. No Tests run has finished on the shipped code, and the record names none at or after the shipped commit.**

- Claim: `work-record/release/0.2.0-build-25.md:88` "Verified: GitHub Tests 51705435023 on main b6a2d6f3 (iOS 27.2,
  before this branch) — completed, success" is the only run in the record; `docs/STATE.md:10–12` names none.
- Evidence: `gh run list --branch main --limit 12` and `gh run view <id> --json headSha,status,conclusion`, at 03:41 PST:

  | Run | Workflow | Commit | Result |
  |---|---|---|---|
  | 51705435023 | Tests | `b6a2d6f3` | completed, success (as the record says) |
  | 51778094739 | Tests | `0fca534d` (shipped) | completed, **cancelled** (by the next push, 4 minutes later) |
  | 51778094681 | Server | `0fca534d` | completed, success |
  | 51778609179 | Tests | `839dbcaf` | **in_progress** (started 03:34 PST; the last two took 20–22 minutes) |
  | 51778609172 | Server | `839dbcaf` | completed, success |

  `git diff --stat b6a2d6f3..0fca534d -- . ':!docs' ':!work-record'` → `project.pbxproj` (the build number) and
  README only, so the run on `b6a2d6f3` covers the same Swift code; `git diff --stat 0fca534d..839dbcaf` → nine files,
  records and README only, so 51778609179 tests the shipped code.
- Why it misleads: AGENTS.md calls a red Tests run "a real failure: read it", and step 10 ends with watching Tests on
  `main`. As published, nobody is named as watching 51778609179, and a reader of the record takes CI as settled. A
  later reader of the run list sees "cancelled" on the shipped commit with no explanation.
- Fix: when 51778609179 ends, add build 24's kind of CI line to the record (its lines 155–157): Tests 51778609179 and
  Server 51778609172 on `839dbcaf`, their conclusions, "the app code is the shipped build's", and that 51778094739 on
  `0fca534d` was cancelled by that push and is no test failure. The closing push starts another pair of runs; name
  the pair on the final tip in STATE's first bullet once they end. If 51778609179 fails, that is a finding of its own.

**3. STATE sends the builds' phone checks to deferred work; three of them are not there.**

- Claim: `docs/STATE.md:27` "**Phone checks** for builds 24 (machine updates 01–05) and 25 are open in
  [deferred work](../work-record/deferred-work.md)".
- Evidence: `git show b6a2d6f3:docs/STATE.md` line 46 said "Phone checks for 01–05 are open in their tickets"; this
  branch's shortening changed the place. `work-record/deferred-work.md` has rows for machine updates 01, 02, 03 and 05
  (lines 50–53), gym logging 01 (line 41) and gym logging 03 (line 30). `git grep -n -i -E "grey|machine-updates
  04|weight-precision" origin/main -- work-record/deferred-work.md` → only line 66, 04's new wording. `git diff
  b6a2d6f3..839dbcaf -- work-record/deferred-work.md` removes no phone-check row, so the three were never there. Still
  open in the tickets and in no deferred-work row:
  - machine updates 04 (build 24): `work-record/machine-updates/issues/04-machine-list.md:183` "On the phone: type
    "chest", "nautilus", "hammer" in Add Exercise → Machines at your gym"; its line 167 "Not verified: … the phone".
  - gym logging 02 (build 25): `work-record/gym-logging/issues/02-grey-prefill.md:224` "Not verified: on the phone; the
    grey under Increase Contrast on screen; VoiceOver by ear". The record's own *Next* (line 125) asks the user to
    "try the grey numbers".
  - weight precision 01 (build 25): `work-record/weight-precision/issues/01-keep-unedited-weights.md:119` "Not
    verified: on the phone; …".
- Why it misleads: when the user reports from the gym, a session closes the rows in deferred work and takes builds 24
  and 25 as checked on the phone, with the machine lists' search and the grey numbers never asked about. This is the
  one item the shortened STATE lost; everything else it removed is resolved or still listed (see *Nothing dropped*).
- Fix: add the three rows to deferred work's "Phone checks nobody has reported yet" (04 as "From build 24"; the grey
  numbers and an unedited weight in History's set editor as build 25's). Or make STATE:27 say which tickets still hold
  their own.

### Not counted as findings (no wrong action follows; fix if you are editing anyway)

- `0.2.0-build-25.md:4` "Their choices, the same day:" — the bullets under it are dated 2026-12-23 (Developer group
  only, line 7) and 2026-12-25 (gym logging 04, line 14). Each bullet carries its own date, so nothing is lost.
- `0.2.0-build-25.md:44–45` "This release branch adds: …" leaves out what rounds 1–3 added:
  `git diff --stat b6a2d6f3..839dbcaf` → 17 files, among them the new ticket gym logging 04, its row in the gym
  logging spec, deferred work, and the briefs and reports of rounds 2 and 3. The record names each of these further down.
- `work-record/gym-logging/spec.md:52–53` "After 03, stop: the release (build 25 …) is the user's to ask for" is the
  plan as written; the status line above it (line 3) is current. The same for three lines in the tickets, each under
  a current status line: `gym-logging/issues/01-turn-on-recognition.md:40` ("the next release record") and `:98`
  ("README (says it is in no released build yet…", in the list of what the ticket changed), and
  `03-plates-per-side.md:52` ("STATE saying the next release needs Gate S", under *Done when*).
- The shortened STATE was not copied to `docs/archive/` (AGENTS.md: "Preserve old handoffs in the archive when
  shortening STATE"; `git log -1 -- docs/archive` → `9bb7a543`, 2026-12-21). The removed bullets — Shipped 24, Waiting
  on the user (build 24), In build 24, Previous 23, This Mac can test again — are in build 24's record, the machine
  updates spec and `git show b6a2d6f3:docs/STATE.md`.
- `~/orca/workspaces/Health App/gym-logging` (STATE:58–59: "can be removed") still has four connected Orca terminals
  (`orca terminal list`): a shell, the Claude session, Codex `term_c3c1869e…` at 93% of its context, and a "Test
  progress" tab whose preview still reads "Codex Gym 03 round 6 UI — running". All its agents are "done" in `orca agent list`;
  removing the worktree ends them. Nothing is lost with it: `git -C <gym-logging> status --short` and `git -C
  <gym-logging> log origin/main..HEAD` are both empty.
- As in build 24's cross-check, unchanged: Orca's comment on the home checkout ("Handoff ready: main 5a894da … signing
  expires Sep 24"); local `ericlee4992/beta-22-wip` is "ahead 4, behind 2" of origin's; `tmp-main` is 419 behind
  `origin/main`; five merged local branches have no upstream (`ai-schema-baseline`, `readme-testers-build-20`,
  `release-0.2.0-20`, `state-after-build-20`, `state-phone-build-20`).
- This report is an untracked file until the release session commits it; the sync check's "the release worktree is
  clean" may fail until then.

### Checked and consistent

- **Sync check:** `scripts/release-sync-check.sh 0.2.0 25` → 21 `ok`, 1 `WARN`, 0 `FAIL`, exit 0 (finding 2 is the warning).
- **Commits:** `git log -1 --format='%h %ad %s' <sha>` for every SHA in the record and STATE's top bullets —
  `8889ed13` (build 24, release review round 2 clear), `b6a2d6f3` (the branch's base: `git merge-base b6a2d6f3
  origin/ericlee4992/release-0.2.0-25`), `9bb7a543` (docs audit 03; under `server/` only `README.md` and `src/env.ts`),
  `a895aae1` (gym logging 01 round 4, 2026-12-23, on `main`), `f1333a0a`, `aeeafdb2`, `7dfe5fd1` (the commits rounds
  1–3 reviewed, as each report's first line says), `0fca534d` ("Codex clear in round 3", 03:30 PST). Shipped commit
  `0fca534d` = the archive's name = `git -C ~/orca/workspaces/"Health App"/release-build rev-parse HEAD` (detached) =
  an ancestor of `origin/main` (`git merge-base --is-ancestor`). The home checkout is on `main` at `839dbcaf`, clean.
- **Record's contents:** `git diff --shortstat 8889ed13..b6a2d6f3 -- WorkoutTracker WorkoutTrackerWidget
  WorkoutTrackerWatch Config server` → 49 files, 1851+/612−. `git diff --stat 8889ed13..0fca534d --
  WorkoutTracker/Domain/WhatsNew.swift WorkoutTracker/App/WorkoutTrackerApp.swift` → empty (no What's New; startup
  code unchanged). `MachineRecognition.isOn = true` at `0fca534d`. D106–D108 are in DECISIONS.
- **Build number, archive and upload:** `git show 0fca534d:…/project.pbxproj | grep … | sort | uniq -c` → 10 ×
  `CURRENT_PROJECT_VERSION = 25`, 10 × `MARKETING_VERSION = 0.2.0`. `PlistBuddy` on the archive → app and widget
  (`….widget`) 0.2.0 (25), `WTServerURL` the production server of `Config/Shared.xcconfig`, `WTGoogleClientID`
  present, its team the one in `release-build`'s `Config/Local.xcconfig`; created 03:32:18 PST. `archive.log`: `** ARCHIVE SUCCEEDED **`. `upload.log:56` "2026-12-25 03:33:37 …
  Upload succeeded", then `** EXPORT SUCCEEDED **` — the record's and STATE's "03:33 PST".
- **Evidence block:** `xcrun xcresulttool get test-results summary --path /tmp/wt-rel25-unit.xcresult` → Passed,
  1703 total, 1703 passed, 0 failed, 0 skipped, WT-Floodlight on iOS 27.3; `unit.status` "exit 0"; `unit.log`
  "`** TEST SUCCEEDED **`".
- **Release review:** the three reports end `Verdict: not clear` (`f1333a0a`: 2 P2, 1 P3), `not clear` (`aeeafdb2`:
  1 P2) and `clear` (`7dfe5fd1`), as record:99–116 and STATE:10 say; `orca terminal list` → `term_1c399e80…` "Review
  build 25" in this worktree, and the gym-logging Codex at 93% ("nearly full"). The two faults, their steps and the
  user's two answers read the same in the record (14–15, 100–114), STATE:17–19, gym logging 04, its spec row and
  deferred work:32. Refused saves 01 is open in the record:12, STATE:15, its ticket and deferred work:31.
- **Branches, tags, worktrees:** `git worktree list` → five, the ones STATE:56–60 names (home, `gym-logging` at
  `b6a2d6f3`, `public-beta`, `release-0.2.0-25`, `release-build` detached at `0fca534d`); `orca worktree list` → the
  same five for Health App. `git branch -r --no-merged origin/main` → exactly the eight of STATE:68–71; `git branch
  --no-merged origin/main` adds only the local record branches STATE:71–72 names. Merged branches, kept
  (`git merge-base --is-ancestor`): `release-0.2.0-24`, `docs-corrections`, `docs-audit`, `scan-no-consent`,
  `gym-01-turn-on-recognition`, `gym-02-grey-prefill`, `gym-03-plates-per-side`.
  `git tag` has `design/floodlight-reference-2026-12-21`. `xcrun simctl list devices` → the five simulators of
  STATE:63–66 with those IDs on iOS 27.3, the two iOS 26.5 ones unavailable.
- **CI:** see finding 2; the one run the record names matches.
- **Gate S and the stored format:** `git show <commit>:WorkoutTrackerTests/StoreFormatGuardTests.swift | grep -n
  Fingerprint` → `approvedFingerprint` `3ce4f926…` at `8889ed13` (the build STATE:34 says is on the phone);
  at `0fca534d` `build24Fingerprint` = that value and `approvedFingerprint` `9ff1c53b…`. `Models.swift:609–616` at
  `0fca534d` has `weightSource`, `repsSource`, `weightEntry`, all optional; `Fixtures/Build24.store` and
  `SetNumberSourceMigrationTests.swift` exist. So "needed, and skipped by the user" stands in the record:63–65, STATE:11
  and STATE:35–36.
- **Server:** `git diff --stat a895aae1..0fca534d -- server` and `…839dbcaf` → empty; `git diff --shortstat
  8889ed13..a895aae1 -- server` → 4 files (gym logging 01's page and test, docs audit 03's README and comment). No
  deploy is due. The public page `/privacy` reads "Effective December 23, 2026" and names the machine list (read
  2026-12-25, a plain GET).
- **What to Test note:** `git grep -n "Build 25 lets you" origin/main` → the record:79 only; STATE and README do not
  repeat it.
- **The user's next steps:** the record:123–126 and STATE:13–14 agree (finish or cancel any open workout → processing →
  Developer → Builds → + → 25 → Add → install → the gym check; not for Friends). No build 24 step is left as current:
  STATE:34 has 24 installed (the user, 2026-12-24) and STATE:25 says Friends never had 21–25. README's status lines say
  the same and carry no personal detail.
- **Nothing dropped:** `git log -1 --format=%H -- work-record/release/0.2.0-build-24.md` → `7f048641`. Its STATE and
  STATE at `b6a2d6f3`, item by item: docs corrections in progress → done (STATE:22); the weight bug and the two tools →
  weight precision 01 in this build, tool fixes ready (STATE:24); Developer step for 24 → installed (STATE:34);
  Friends → STATE:13–14 and 25–26, with D97 and Guideline 5.1.2(i); 06 OFF and its measurement → on (D106), "not
  measured" in deferred work:113–115; the release needs Gate S, ask again → asked, skipped (2026-12-24); refused saves 01
  → STATE:15; the failing UI test → the record:94 and deferred work:89–97; the `release-0.2.0-24` and `docs-audit`
  worktrees → gone from `git worktree list`, branches kept; Phone facts, Server, simulators, the unmerged branches
  and *Still open* → unchanged or updated. The phone checks: finding 3.
- **Links:** `git cat-file -e origin/main:<path>` for every relative link — STATE 17 of 17, the record 18 of 18;
  also deferred work 63, gym logging 04, its spec, refused saves 01 and README: none missing.
- **STATE's size:** `git show origin/main:docs/STATE.md | wc -l -c` → 87 lines, 8,599 bytes (limits 120 and 12,000).

### Not checked

- **App Store Connect:** that Apple received and is processing build 25 and that it is in no group. Out of scope.
- **The phone:** that it has build 24 and no open workout. STATE cites the user (2026-12-24).
- **The server's deployed version** `2d6b03af` and that it was deployed from `a895aae1`: needs the Cloudflare
  account. Only the public privacy page was read.
- **The script's "ARCHIVE OK" and "UPLOAD OK" lines and the upload's exit code:** the script prints them to the
  terminal; the logs have xcodebuild's own "ARCHIVE SUCCEEDED" and "Upload succeeded".
- **The user's words:** the approval, "On, my phone first", "Not in this build", "Skip the backup", "Yes, store it",
  "Release now, fix later" and "Still release now" are in the sessions, not in files.
- **Codex's own runs:** `/tmp/wt-rel25-codex-build.xcresult` and `-test.xcresult` exist (23:44 and 23:46 PST,
  2026-12-24); they were not reread. That GitHub's runner was on iOS 27.2 for run 51705435023 was not read from its log.
- **Builds and tests:** none were run here, as asked; no UI tests ran for the release branch (the record says so).
- **GitHub Tests 51778609179 on `839dbcaf`:** still running when this round was written (finding 2).

Verdict: not clear
