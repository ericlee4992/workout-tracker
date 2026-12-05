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

Verdict: not clear
