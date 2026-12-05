# Fable cross-check — Stacked 0.2.0 (22)

## Round 1

Checked the published state: `origin/main` = `87ff4a87f919bec634ed2c7b3968a841aec81c47` (fetched 2026-12-04 20:43 EST).
Run from the worktree `~/.paseo/worktrees/1qmeipq9/release-cross-check`, branch `ericlee4992/release-cross-check`,
HEAD `6976e359` (as expected). STATE, README and the records were read with `git show origin/main:<path>`; line numbers
below are the published files'. The release record, its review report and the ticket are identical on this branch and
on `origin/main` (`git diff --stat origin/main HEAD` lists none of them).

`scripts/release-sync-check.sh 0.2.0 22` — exit 0, no FAIL, one WARN (GitHub Tests 47461619605 on `87ff4a87` was
still in progress when it ran; it finished green later — see CI below). Its last line:

```
SYNC CHECK: clean (0.2.0 (22); 1 warning(s))
```

### Findings

Three findings. None is about the build itself: the shipped commit, the archive, the stored format, Gate S, the server
statement and the CI run IDs all match the evidence.

**1. Ten "Cleanup (the user's go)" notes read as pending; the sentence that said they were done was dropped.**
Inherited — dropped at the build-21 handoff, after build 21's record commit; build 22's STATE did not restore it.

- Claim: `docs/STATE.md:117` "**Cleanup (the user's go):** archive the Paseo workspace `wks_abf0f0ecb87deb12`
  (`~/.paseo/worktrees/1qmeipq9/release-0-2-0-19`) and its Codex agent `1b2e62ee-…` (branch kept)." The same kind of
  note is at lines 129, 140, 152, 159, 165, 185, 191, 208 and 274 (workspaces `wks_dfb3503463a391fa`,
  `wks_cb49d01bb0845e35`, `wks_9fd426c595850813`, `wks_587d7deb1c93c6d3`, today-pick-day, machine-settings,
  tester-feedback, lock-screen-log-set, N12, N13, workout-chart-machines).
- Evidence:
  - `paseo workspace ls --background | grep 'Health App'` → only `wks_68165e2c84ed3823`, `wks_afdf97e117f40a52`,
    `wks_daa99c939467928c`. `ls ~/.paseo/worktrees/1qmeipq9/` → `release-cross-check`, `simple-unknown-machine`.
    `paseo inspect <id>` for the twelve Codex agents those notes name (`1b2e62e`, `1bb959a`, `1a10f20`, `a2317ae`,
    `658d8eb`, `7b92d3a`, `4442d01`, `4ba7c5c`, `d1f3aad`, `562c6d7`, `006b23e`, `edd217f`) → `Archived true` each.
    The cleanups are done.
  - STATE at build 21's record commit (`git log -1 --format=%H origin/main -- work-record/release/0.2.0-build-21.md`
    → `2ccb6691`) said so: "No task worktree exists (`~/.paseo/worktrees/1qmeipq9/` is empty; `paseo workspace ls`
    lists none for this project), so every "Cleanup (the user's go): archive the Paseo workspace …" note further down
    is already done for the workspace; the branches are kept."
  - `git log -S'note further down is already' origin/main -- docs/STATE.md` → removed in `880f6b81` ("STATE: handoff
    after build 21"). `git show origin/main:docs/STATE.md | grep -c 'further down is already'` → 0.
  - The current catch-all does not cover them: `docs/STATE.md:67–68` lists "phone checks of builds 12–18, App Privacy,
    dated chores, follow-ups to propose" as not re-checked, and line 62 covers the Gate S and "phone has build 17"
    lines only.
- Why it misleads: a fresh session reads ten open cleanup steps under RESUME HERE, reports them to the user as waiting
  on their go, or calls `archive_workspace` on IDs and paths that no longer exist.
- Suggested fix: put one sentence back in the Start here bullet — every "Cleanup (the user's go)" note below is done
  (workspaces and worktrees gone, Codex agents archived, branches kept); the only Paseo items left are the ones named
  in this bullet. Or delete the ten notes.

**2. A Paseo workspace on the home checkout, and two agents, are not in STATE's list of what is still open.**
Introduced by build 22's handoff.

- Claim: `docs/STATE.md:10–13` "**Still open (Paseo):** the task worktree
  `~/.paseo/worktrees/1qmeipq9/simple-unknown-machine` (workspace `wks_68165e2c84ed3823`, clean, on
  `ericlee4992/release-0.2.0-22` = `main`) with its Codex reviewer agent `29bb162e-6f6d-43cb-84ec-bfcf4632b162`
  (codex/gpt-6-astra) and a "Test progress" terminal — archive the workspace when the user agrees".
- Evidence: `paseo workspace ls` →

  ```
  wks_68165e2c84ed3823  Health App  Simple add for an unidentified machine         worktree  …/1qmeipq9/simple-unknown-machine
  wks_afdf97e117f40a52  Health App  After-upload sync check + Fable cross-check    worktree  …/1qmeipq9/release-cross-check
  wks_daa99c939467928c  Health App  Simplify unmatched machine and exercise entry  local     /Users/…/orca/projects/Health App
  ```

  `paseo ls` → `f34e602 "I have an update for the app."` closed, cwd `~/orca/projects/Health App`
  (`paseo inspect f34e602` → `Archived false`); `8d3e91e "Simple add for an unidentified machine"` idle, cwd the task
  worktree (`Archived false`) — the release session itself; `paseo inspect 8d3e91e` → `ParentAgentId f34e6028-…`, so
  the home-checkout agent is the one that started it. `git show origin/main:docs/STATE.md | grep -c
  wks_daa99c939467928c` → 0. (`wks_afdf97e117f40a52` is agent-skills 06, started after this STATE — see Not counted.)
- Why it misleads: everything named in the list checks out, but the list is not complete. A session that archives the
  one workspace then writes "no Paseo workspace is open for this project" (the previous handoff's wording, `2c72a0fe`),
  which is false; or it finds a workspace named after this task on the home checkout — the checkout that must stay on
  a clean `main` — and cannot tell from STATE whether work is parked there.
- Suggested fix: add to the Start here bullet: the home-checkout workspace `wks_daa99c939467928c` ("Simplify unmatched
  machine and exercise entry", local, the session that handed the task off; its agent `f34e6028-…` is closed) and the
  implementer agent `8d3e91eb-…` (idle) in the task workspace — both to archive with the user's go.

**3. README's status line says build 20 "includes everything described above"; README now describes builds 21 and 22.**
Started with build 21's ticket (presets mid-workout); build 22's ticket added the larger part. Outside the areas the
brief lists, found while checking the record's "records (… README, STATE)" line.

- Claim: `README.md:198–199` "**Status:** TestFlight beta for invited testers (since October 2026); testers have build
  0.2.0 (20) as of 2026-11-30, which includes everything described above."
- Evidence: `git diff -U0 7dc623f3 origin/main -- README.md` (build 20's commit to now) adds, with no label:
  `README.md:41–43` "A new machine is what you do on it, who makes it … In a workout, **Add and Log** saves it and
  starts logging on it" (D96, commit `e80a88e3`, shipped in build 22) and `README.md:51–52` "presets (grips, stances,
  attachments — added from the card's menu mid-workout, with suggestions that fit the exercise)" (D95, commit
  `44928712`, shipped in build 21). STATE: build 22 "not added to any group" (`docs/STATE.md:3`) and "Build 21 was
  never added to a group" (`docs/STATE.md:26`). STATE:66–67 records the convention: the "not yet in TestFlight" labels
  were removed "because testers have build 20".
- Why it misleads: README is the public front page and AGENTS.md's source for release status. A session answering
  "what do testers have?" from it, or writing the next What to Test note, treats the new-machine form and mid-workout
  presets as already with testers.
- Suggested fix: reword the status line — testers have 0.2.0 (20); builds 21 (presets added during a workout) and 22
  (the new-machine form, Add and Log) are uploaded and not yet in a tester group — or label those two passages, and
  update it again when the user adds 22 to a group.

### Not counted as findings (no wrong action follows; fix if you are editing anyway)

- `work-record/scan-unknown-machine/issues/01-name-it-on-the-spot.md:8` still says "Decision: **D96** (to be written
  once the user has answered the questions below)". D96 is written (`docs/DECISIONS.md:318`) and the ticket's line 3
  says "done — D96".
- `work-record/release/0.2.0-build-22.md:55–57` keeps "waiting on the user to sign in again … then the upload reruns"
  in the present tense; the next bullet (line 58) resolves it. Build 21's record wrote the same event in the past tense.
- `docs/STATE.md:161` is headed "**Still open — 0.2.0 (18)**" with "The user's steps: processing → Developer →
  install"; the phone and testers have build 20 (`docs/STATE.md:57–63`), and line 67–68 says builds 12–18's phone
  checks were not re-checked.
- "Unit plan on the release branch" (record:39): the result bundle ran 18:42:11–18:44:27 EST, before the branch's
  first commit `4a1edca7` (18:44:48 EST), so it cannot be tied to a commit from here. Codex's own run on `94f4cede`
  (1433/1433) is tied to one.
- `docs/STATE.md:17` says the parked `public-beta` worktree has "its bullet below". RESUME HERE (lines 6–277) has no
  such bullet; the branch is named only in the superseded history (`grep -n -i 'public-beta\|exercise.media'` → lines
  475–478, 507, 710–711).
- Published STATE says "nothing is in progress" while the workspace `wks_afdf97e117f40a52` and branch
  `ericlee4992/release-cross-check` (agent-skills 06, pushed, `6976e359`) exist. They started after `87ff4a87`, and
  the branch's own STATE carries the bullet — the brief's stated exception.

### Checked and consistent

- Sync check: `scripts/release-sync-check.sh 0.2.0 22` → 22 ok, 1 WARN, 0 FAIL, exit 0.
- Shipped commit: archive name `Stacked-0.2.0-22-dd385f1f.xcarchive` (record:54, STATE:28) = `git -C
  ~/orca/workspaces/"Health App"/release-build rev-parse HEAD` → `dd385f1f…`, detached, no tracked changes;
  `git merge-base --is-ancestor dd385f1f origin/main` → yes. `git diff --stat dd385f1f origin/main` → only
  `docs/STATE.md` and the release record.
- Build number on the artifact: `PlistBuddy -c 'Print :ApplicationProperties' …xcarchive/Info.plist` →
  `CFBundleShortVersionString = 0.2.0`, `CFBundleVersion = 22`; created 18:55:12 EST.
  `git show dd385f1f:WorkoutTracker.xcodeproj/project.pbxproj | grep -E 'CURRENT_PROJECT_VERSION|MARKETING_VERSION' |
  sort | uniq -c` → 10 × `22`, 10 × `0.2.0`.
- Upload time: `tail /tmp/stacked-release-0.2.0-22/upload.log` → "2026-12-04 19:08:57 … Upload succeeded",
  "** EXPORT SUCCEEDED **" (record:58, STATE:3 and :27 say 19:08 EST).
- Every SHA named: `git log -1 --format='%h %ci %s'` for `2e176ec4`, `4409b73c`, `94f4cede`, `dd385f1f`, `e6baf839`,
  `6db4b068`, `31cae5b4`, `4f8f57a9`, `7dc623f3`, `751c952e` — each exists, is on `origin/main`, and is what the text
  says (e.g. `dd385f1f` "release 0.2.0 (22): release review clear"; `2e176ec4` is the release branch's base).
- "`main` is the commit carrying this STATE": `git rev-parse origin/main` → `87ff4a87` ("STATE: main tip wording").
  Home checkout: `git -C ~/orca/projects/"Health App"` → branch `main`, HEAD `87ff4a87`, `status --short` empty.
- Worktrees: `git worktree list` → home (`main`), `simple-unknown-machine` on `ericlee4992/release-0.2.0-22` at
  `87ff4a87` (clean), `public-beta` on `ericlee4992/beta-18-exercise-media` (`81c58c89`, 23 commits not on main), `release-build` detached at `dd385f1f`, and this worktree. No stash (`git stash list`).
- Branches and tags: `ericlee4992/simple-unknown-machine` (`2e176ec4`), `release-0.2.0-22` (`87ff4a87`),
  `presets-in-workout`, `release-0.2.0-21`, `handoff-2026-12-04` — local = origin, each an ancestor of `origin/main`.
  `git rev-parse 'design/presets-in-workout-prototype^{commit}'` → `751c952e`; `design/scan-unknown-machine-prototype`
  → `62337517`; both on origin (`git ls-remote --tags origin`). The only recent branch not merged into main is this one.
- Paseo items STATE names: `paseo workspace ls` → `wks_68165e2c84ed3823` at the task worktree; `paseo inspect 29bb162`
  → id `29bb162e-6f6d-43cb-84ec-bfcf4632b162`, codex / gpt-6-astra, `Status closed`, `Archived false` (published
  tools-paseo:13 starts a new reviewer only when the old one "is archived, stuck in an error, …"); `paseo terminal ls --all` → "Test progress" in that workspace.
- CI: `gh run view <id> --json headSha,status,conclusion` → Tests 47452264222 and Server 47452264258: completed,
  success, `31cae5b4` (STATE:10); Tests 47410819424: success, `2e176ec4` (record:42); Tests 47299329553 and Server
  47299329541: success, `4f8f57a9` (STATE:48). `git diff --stat 31cae5b4 origin/main` → `docs/STATE.md` only, so
  "records only after it" holds. Newest runs on main, both on the tip `87ff4a87`: Server 47461619696 success; Tests
  47461619605 `completed`, `success` (read at 01:52 UTC, after the sync check's WARN). The Tests runs on `dd385f1f`
  and `c68ea9e5` were cancelled by later pushes.
- Stored format and Gate S: `git show <c>:WorkoutTrackerTests/StoreFormatGuardTests.swift | grep approvedFingerprint`
  → `802d4257d0b1…` at `7dc623f3` (build 20, on the phone per STATE:57) and at `4409b73c` (build 21); `a9e756443942…`
  at `dd385f1f`. Gate S: yes, as the record (:24–25), the review report and STATE (:3, :21–26) all say.
  `WorkoutTrackerTests/Fixtures/Build21.store` and `MachineCategoryMigrationTests.swift` exist at `dd385f1f`;
  `ExportSnapshot.currentSchemaVersion = 17`.
- Server: `git diff --stat 4409b73c dd385f1f -- server` → `server/src/ai.ts`, `server/test/ai.test.ts` (as record:18);
  `git diff --stat e6baf839 dd385f1f -- server` → empty (the shipped tree's `server/` is the deploy source the record
  names).
- Contents: `git diff --stat 4409b73c..2e176ec4 -- WorkoutTracker WorkoutTrackerWidget WorkoutTrackerWatch Config
  server` → 24 files; `git diff --stat 2e176ec4 dd385f1f` → `project.pbxproj` and three release records;
  `git diff --stat 6db4b068 dd385f1f -- <app, server and test trees>` → empty; `WhatsNew.swift` unchanged since
  `4409b73c`.
- Tests: `xcrun xcresulttool get test-results summary --path …/simple-unknown-machine/build/r22-unit.xcresult` →
  Passed, 1433 total, 1433 passed, 0 failed, 0 skipped.
- Reviews: `tail -1` of `codex-review-0.2.0-build-22.md` → "Verdict: clear" (on `94f4cede`, no findings);
  `scan-unknown-machine/codex-review-01.md` → "Verdict: not clear" (3 × P2), `codex-review-01b.md` → "Verdict: clear"
  — as STATE:32 and the ticket say.
- What to Test: `git grep -n -E 'What to Test|Build 22:' origin/main -- 'work-record/release/*22*'
  work-record/scan-unknown-machine docs/STATE.md` → the text exists once, record:33; the review brief, the report and
  STATE refer to it and do not restate it.
- The user's next steps: record:60–64 and STATE:21–26 give the same order (processing → Gate S before installing 22 →
  Developer → Builds → + → 22 → Add → install → Add Exercise → Machines → Add Machine… → Add and Log; Friends later with
  the note). The labels exist at `dd385f1f` (`git grep -n -E '"Add Machine…"|"Add and Log"|"Scan Machine"|"Machines"'
  dd385f1f -- WorkoutTracker`). Build 21's step is closed in STATE:26 ("22 supersedes it"); builds 19/20's by STATE:62.
- Nothing dropped: `git diff -U0 2ccb6691 origin/main -- docs/STATE.md`, and a word-by-word `diff` of the Updated
  paragraph (lines 3–4), which only loses "Earlier 2026-12-04: exercise-presets 05 merged" (kept at STATE:51) — build 21's "add 21 to Developer" is answered
  at STATE:26; exercise-presets 05's open items are kept (STATE:55–56); phone facts, open-for-the-user, dated chores
  and follow-ups are unchanged. The one dropped statement is finding 1.
- Links: the sync check → "0.2.0-build-22.md: all 3 relative links resolve", "docs/STATE.md: all 90 relative links
  resolve" (on `origin/main`).

### Not checked

- App Store Connect: that Apple finished processing build 22, that neither 21 nor 22 is in a group, and the What to
  Test text as entered there — no access by scope.
- The phone: that it has build 20 and its stored format — the user's statement (2026-12-03), not checkable from here.
- The live server: that version `48018d36` serves 100% and `/v1/health` answers 200 — Codex's read-only listing in the
  review report is the only evidence; nothing on the server by scope.
- Xcode's App Store Connect sign-in state (the cause of the first upload's exit 2) — by scope.
- A live signed-in scan, VoiceOver, and UI tests on the release branch — the record lists them as not verified; not
  rerun here.

Round 1 verdict: not clear

## Round 2

Checked `a90289f599af886cf4a42dd1d3951d22e8714122` — `ericlee4992/release-cross-check`, local = origin, working tree
clean. `origin/main` is unchanged at `87ff4a87`. Because the fixes are only on this branch (the trial), STATE, README
and the records were read with `git show HEAD:<path>`; line numbers below are that commit's.

`scripts/release-sync-check.sh 0.2.0 22` against `origin/main` (unchanged records): exit 0, last line
`SYNC CHECK: clean (0.2.0 (22); 0 warning(s))`. Against this branch's records
(`RELEASE_CHECK_REF=HEAD RELEASE_CHECK_NO_FETCH=1 scripts/release-sync-check.sh 0.2.0 22`): exit 1, 21 ok, 2 FAIL, last
line:

```
SYNC CHECK: 2 problem(s), 0 warning(s) — fix, push, run again
```

One FAIL is the trial itself ("the home checkout is at 87ff4a87, HEAD is a90289f5" — the branch is not merged yet) and
is not a finding. The other is finding 4.

### Round 1 findings

1. **Cleanup notes — fixed.** `docs/STATE.md:30–32`: "Every "Cleanup (the user's go): archive the Paseo workspace …"
   note further down is already done (those workspaces and worktrees are gone and their Codex agents archived — checked
   2026-12-04; branches kept): the Paseo items still open are only the ones named in this bullet and the agent-skills
   06 one." Evidence: `paseo workspace ls --background | grep 'Health App'` → the three workspaces STATE names and no
   other; `ls ~/.paseo/worktrees/1qmeipq9/` → two directories; the twelve agents `Archived true` (round 1);
   `git rev-parse origin/ericlee4992/<b>` resolves for `release-0.2.0-19`, `set-complete-crash`,
   `machine-link-exercise`, `testflight-feedback`, `buzz-tooling`, `today-pick-day`, `my-settings`,
   `lock-screen-log-set`, `nutrition-12-korean-db`, `workout-chart-machines`.
2. **Unlisted Paseo items — fixed.** `docs/STATE.md:27–30` names `wks_daa99c939467928c` ("Simplify unmatched machine
   and exercise entry", local, agent `f34e6028-…` closed) and the implementer `8d3e91eb-…` (idle) in
   `wks_68165e2c84ed3823`. `paseo ls` → the unarchived Health App agents are exactly `f34e602` (closed), `8d3e91e`
   (idle), `29bb162` (closed), and agent-skills 06's two (`fa40b44`, and this cross-checker `08a454f`);
   `paseo terminal ls --all` → "Test progress" in `wks_68165e2c84ed3823`. Every one is named in STATE:10–18 or :19–32.
3. **README status — fixed.** `README.md:198–200`: "testers have build 0.2.0 (20) as of 2026-11-30. Builds 21 (presets
   added during a workout) and 22 (a new machine as exercise, model and category; Add and Log) are uploaded and not yet
   in a tester group." Agrees with `docs/STATE.md:39–44` and the two release records.

Also fixed from the "not counted" list: the ticket's line 8 now reads "Decision: **D96** (written;
`docs/DECISIONS.md`)"; the record's first upload attempt is in the past tense (`0.2.0-build-22.md:55–57`); STATE:34–35
says the parked `public-beta` branch "is described only in the superseded history further down — search `beta-18`"
(`git show HEAD:docs/STATE.md | grep -c 'beta-18'` → 3). Left as they were, with the reason recorded in the
agent-skills 06 ticket: the "Still open — 0.2.0 (18)" heading and the Unit result that predates the branch's first
commit. Neither is a finding.

### Finding (new, from the fix)

**4. The rewritten Updated paragraph makes the sync check fail on this branch's STATE; it will fail on `main` after
the merge.** Introduced by `a90289f5`.

- Claim: `docs/STATE.md:13–14` "**Implemented and tested** (hook 10/10, sync check 17/17, `release-sync-check.sh 0.2.0
  22` clean, …)"; the agent-skills 06 ticket's evidence says the same ("SYNC CHECK: clean").
- Evidence: the command above, against `HEAD`:

  ```
  FAIL STATE's Updated line does not name build 22: Updated **2026-12-04 (agent-skills 06 in progress on its branch — the after-upload hook, sync check and Fable…
  ```

  The paragraph does name the build — joined, its part before "Before that" is "Updated **2026-12-04 (agent-skills 06
  in progress on its branch — the after-upload hook, sync check and Fable cross-check; the newest upload is still
  0.2.0 (22), waiting on the user).**" — but it is now wrapped over four physical lines (STATE:3–6) and "0.2.0 (22)" is
  on the second. `scripts/release-sync-check.sh:154` reads one line: `updated=$(grep -m1 '^Updated ' <<< "$state_text")`
  (`git show HEAD:docs/STATE.md | grep -m1 '^Updated ' | grep -c -E '\(22\)|[Bb]uild 22'` → 0). On `origin/main` the
  whole paragraph up to "Before that" was one physical line, so the check passed. The script's own tests use a
  one-line `Updated` fixture (`scripts/test-release-sync-check.sh:16`), so 17/17 does not cover a wrapped paragraph.
- Why it misleads: once this branch is fast-forwarded into `main`, a session that runs step 11 for build 22 gets
  "SYNC CHECK: 1 problem(s)" where STATE and the ticket say "clean", and is told to fix a STATE that already names the
  build. The next release's STATE will hit the same thing whenever the paragraph wraps before the build number.
- Suggested fix: make the script read the whole paragraph — from the `^Updated ` line to the first blank line, joined —
  before cutting at "Before that", and add a test with the build named on the paragraph's second line. (Putting
  "0.2.0 (22)" on the first physical line also passes, but leaves the trap for the next release.) Then rerun the
  check against `HEAD` and update the "clean" wording if the output differs.

### Checked and consistent (the fixes and what they touched)

- Branch and commit: `git branch --show-current` → `ericlee4992/release-cross-check`; `git rev-parse HEAD
  origin/ericlee4992/release-cross-check` → `a90289f5` twice; `git status --short` empty. `git diff --stat 6976e359
  HEAD` → STATE, README, the build-22 record, the scan-unknown-machine ticket, the agent-skills 06 ticket and brief,
  the `testflight-release` skill and this report; no app, server or test file.
- This report's round 1 is committed as written: `git diff --stat HEAD -- work-record/release/
  fable-crosscheck-0.2.0-build-22.md` was empty before this section was added.
- STATE top (AGENTS.md's rule): the Updated paragraph (STATE:3–5) and the first RESUME HERE bullet (STATE:10–18) both
  say agent-skills 06 is in progress on its branch; the build-22 handoff text follows "Before that" with "nothing
  **was** in progress". The Waiting-on-the-user bullet for build 22 (STATE:39–44) is unchanged.
- agent-skills 06 bullet (STATE:10–18): worktree, workspace `wks_afdf97e117f40a52` and branch match `git worktree list`
  and `paseo workspace ls`; `paseo inspect 08a454f` → id `08a454fa-8402-4cfd-a2cd-500d28a679aa`, `claude-fable-5-2`,
  mode `auto`, thinking high; the brief `work-record/agent-skills/codex-review-06-prompt.md` exists;
  `scripts/hooks/test-after-testflight-upload.sh` → 10 ok, exit 0; `scripts/test-release-sync-check.sh` → 17 ok, exit
  0 (both work in a `mktemp` directory). "Round 1 not clear, 3 record findings fixed" matches this file.
- Checkouts, unchanged since round 1: home `main` at `87ff4a87`, clean; `release-build` detached at `dd385f1f`;
  `simple-unknown-machine` on `ericlee4992/release-0.2.0-22` at `87ff4a87`; `public-beta` at `81c58c89`.
- CI on main, unchanged tip: the sync check → "GitHub Tests 47461619605 on 87ff4a87: success", "GitHub Server
  47461619696 on 87ff4a87: success". STATE:22's runs on `31cae5b4` were verified in round 1.
- Links: the sync check against `HEAD` → "0.2.0-build-22.md: all 3 relative links resolve", "docs/STATE.md: all 91
  relative links resolve" (one more than round 1: the agent-skills 06 ticket). The ticket's link to this report
  (`../../release/fable-crosscheck-0.2.0-build-22.md`) resolves. README's fix changed no link.
- The record, apart from the tense fix, and the What to Test note (record:33) are unchanged:
  `git diff 6976e359 HEAD -- work-record/release/0.2.0-build-22.md` → that one bullet.

### Not checked

- "`main` is the commit carrying this STATE" (STATE:20) and the home-checkout line are true only after the
  fast-forward; on this branch they describe the state the merge will produce. Run the sync check once more after it.
- "Hook proven end to end in a fresh session" (STATE:14) — the ticket's evidence; not rerun (it starts a nested
  Claude session).
- App Store Connect, the phone, the live server and Xcode's sign-in: as in round 1, by scope.

Round 2 verdict: not clear

## Round 3

Checked `338924c68e5eba15e50a3666f5171c36a3735b2f` — `ericlee4992/release-cross-check`, local = origin, working tree
clean; `origin/main` unchanged at `87ff4a87`. As in round 2, STATE and the records were read with
`git show HEAD:<path>`. `git diff --stat a90289f5 HEAD` → STATE, the two sync-check scripts, the agent-skills 06 ticket
and this report (rounds 1–2 committed as written: no removed line).

### Finding 4 — fixed

- The fix: `scripts/release-sync-check.sh:155` now builds the Updated text with
  `awk '/^Updated /{on=1} on && /^$/{exit} on{printf "%s ", $0}'` — the paragraph from `Updated ` to the first blank
  line, joined — and then cuts at "Before that".
- Against this branch's records (`RELEASE_CHECK_REF=HEAD RELEASE_CHECK_NO_FETCH=1 scripts/release-sync-check.sh 0.2.0
  22`): 21 ok, 1 FAIL, exit 1. The line that failed in round 2 now reads
  `ok   STATE's Updated line (before "Before that") names build 22`. The one FAIL is "the home checkout is at 87ff4a87,
  HEAD is 338924c6" — the unmerged trial branch, not a finding. Last line:
  `SYNC CHECK: 1 problem(s), 0 warning(s) — fix, push, run again`.
- Against `origin/main` (`scripts/release-sync-check.sh 0.2.0 22`): 22 ok, exit 0, last line
  `SYNC CHECK: clean (0.2.0 (22); 0 warning(s))` — the one-line paragraph there still passes.
- Tests: `scripts/test-release-sync-check.sh` → 19 ok, exit 0, including the two new cases
  (`scripts/test-release-sync-check.sh:94` "build 22 on the Updated paragraph's second line" expects exit 0;
  `:99` "build 22 only after a wrapped "Before that"" expects exit 1 with the "does not name build 22" message).
  `scripts/hooks/test-after-testflight-upload.sh` → 10 ok, exit 0.

No new finding.

### Not counted

- The join puts one space between lines, so "Before that" split by a wrap is still found. If the line ending in
  "Before" also has a trailing space, the joined text has two spaces, the cut does not happen and the older part of the
  paragraph is searched too (tried with `printf 'Updated **x.** Before \nthat: 0.2.0 (22).\n'` through the same `awk`
  and cut). It needs trailing whitespace at exactly that wrap and a newest part that does not name the build; STATE's
  paragraph has no trailing space (`… | grep -c ' $'` → 0). Collapsing runs of spaces after the join would close it.

### Checked and consistent (what the fix touched)

- STATE's agent-skills 06 bullet (`docs/STATE.md:10–19`): "hook 10/10, sync check 19/19, `release-sync-check.sh 0.2.0
  22` clean" (line 14) matches the runs above — clean against `origin/main`; against `HEAD` only the home-checkout
  FAIL that the fast-forward removes. "Round 1 not clear (3 record findings, fixed), round 2 not clear (… fixed with 2
  tests) … round 3 next" (lines 16–18) matches this file.
- The agent-skills 06 ticket: its evidence line now says 19/19 and names the two wrapped-paragraph cases; its "Round 2
  — not clear (1 new finding, in the script)" section describes finding 4 and the fix as they are.
- Rounds 1–2 fixes are untouched: `git diff a90289f5 HEAD -- README.md work-record/release/0.2.0-build-22.md
  work-record/scan-unknown-machine` is empty; STATE's only changes are in that bullet (lines 14 and 16–18).
- Links: the check against `HEAD` → "0.2.0-build-22.md: all 3 relative links resolve", "docs/STATE.md: all 91
  relative links resolve".
- Unchanged since round 2: home checkout `main` at `87ff4a87`; `release-build` detached at `dd385f1f`;
  `paseo workspace ls --background` → the same three Health App workspaces; `paseo ls` → the same five unarchived
  agents; CI on `87ff4a87` — Tests 47461619605 and Server 47461619696 success.

### Not checked

- The state after the fast-forward ("`main` is the commit carrying this STATE", the home checkout at the new tip):
  run `scripts/release-sync-check.sh 0.2.0 22` once more after the merge; it should end "SYNC CHECK: clean".
- The nested-session hook proof, App Store Connect, the phone, the live server and Xcode's sign-in: as in rounds 1–2.

Verdict: clear
