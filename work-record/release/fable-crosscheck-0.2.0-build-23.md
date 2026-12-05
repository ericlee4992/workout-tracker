# Fable cross-check — Stacked 0.2.0 (23)

## Round 1

Checked the published state: `origin/main` = `3c3a5bac3a5a41745832bc970347f45dcd13ca41` (fetched 2026-12-05 09:27 EST).
Run from the worktree `~/.paseo/worktrees/1qmeipq9/remove-my-settings`, branch `ericlee4992/release-0.2.0-23`, HEAD
`3c3a5bac` (as expected; `git diff --stat origin/main HEAD` is empty). STATE and README were read with
`git show origin/main:<path>`; line numbers below are the published files'. Cross-checker: Fable agent
`61d28b34-7f1d-47f4-ad4a-860bc6fb6dbc`.

`scripts/release-sync-check.sh 0.2.0 23` — exit 0, no FAIL, two WARN (GitHub Tests 47530556471 and Server 47530556557
on `3c3a5bac` were still running; both finished green later — see CI below). Its last line:

```
SYNC CHECK: clean (0.2.0 (23); 2 warning(s))
```

### Findings

Five findings. None is about the build itself: the shipped commit, the archive, the build number, the stored format,
Gate S, the server statement, the What to Test note and the record's counts all match the evidence. All five are in
STATE and README: lines written before build 23's handoff that it left reading as current.

**1. STATE lists two Paseo workspaces as open that are gone, and omits an agent that is open.**

- Claims:
  - `docs/STATE.md:71–75` "**Still open (Paseo):** the task worktree
    `~/.paseo/worktrees/1qmeipq9/simple-unknown-machine` (workspace `wks_68165e2c84ed3823`, clean, on
    `ericlee4992/release-0.2.0-22` = `main`) with its Codex reviewer agent `29bb162e-6f6d-43cb-84ec-bfcf4632b162`
    (codex/gpt-6-astra) and a "Test progress" terminal — archive the workspace when the user agrees", and
    `docs/STATE.md:78–79` "that task's implementer agent `8d3e91eb-…` (idle) in `wks_68165e2c84ed3823` — archive with
    the user's go".
  - `docs/STATE.md:50–54` "Worktree `~/.paseo/worktrees/1qmeipq9/agents-md-trim` (Paseo `wks_87f0e0c962efc164`) … **Open
    (the user's go):** archive the workspaces `wks_87f0e0c962efc164` (agent-skills 07) and `wks_afdf97e117f40a52`
    (agent-skills 06) with their agents; branches kept."
  - `docs/STATE.md:80–81` "the Paseo items still open are only the ones named in this bullet and agent-skills 06's
    workspace above."
  - `docs/STATE.md:30–31` "**Open (the user's go):** archive the Paseo workspace `wks_ada8d733d3c546b6` (its Codex agent
    `417ed00b`, "Test progress" terminal); branches kept."
- Evidence:
  - `paseo workspace ls --background | grep 'Health App'` → three rows only:

    ```
    wks_ada8d733d3c546b6  Health App  Remove My Settings + machine row order         worktree  …/1qmeipq9/remove-my-settings
    wks_afdf97e117f40a52  Health App  After-upload sync check + Fable cross-check    worktree  …/1qmeipq9/release-cross-check
    wks_daa99c939467928c  Health App  Simplify unmatched machine and exercise entry  local     /Users/…/orca/projects/Health App
    ```

  - `ls ~/.paseo/worktrees/1qmeipq9/` → `release-cross-check`, `remove-my-settings`. `git worktree list` has no
    `simple-unknown-machine` or `agents-md-trim` row.
  - `paseo inspect` → `29bb162e` closed, `Archived true`; `8d3e91eb` closed, `Archived true` (STATE says idle);
    `8f45f6b8` (Codex, agent-skills 07) and `0e0b6b85` (Codex, reviewer model, same worktree) closed, `Archived true`.
  - `paseo ls` → `4bc5c09c-a05b-4bac-97ea-24e2a1a89eef` "machine-settings 02 → scan-unknown-machine 02"
    (claude-opus-5-5), idle, `Archived false`, cwd the release worktree: the session that implemented both tickets
    and ran the release. `git show origin/main:docs/STATE.md | grep -c 4bc5c09` → 0.
  - `paseo terminal ls` → `2e6db788  Test progress  …/remove-my-settings  wks_ada8d733d3c546b6` (the one terminal; the
    build-22 workspace's is gone with it).
- Why it misleads: a session given the user's go calls `archive_workspace` on two IDs that no longer exist, or reports
  two cleanups to the user as still waiting on them. The sentence at line 80 then gives a wrong count both ways: it
  names a workspace that is gone and leaves out `wks_ada8d733d3c546b6`, the one that holds the release branch. This is
  the class of build 22's findings 1 and 2.
- Suggested fix: one current list in the first bullet, and cut the stale ones. Open Paseo items for this project, all
  on the user's go, branches kept: `wks_ada8d733d3c546b6` (worktree `~/.paseo/worktrees/1qmeipq9/remove-my-settings`,
  on `ericlee4992/release-0.2.0-23`; Codex `417ed00b-…`, the release session `4bc5c09c-…`, the Fable cross-checker
  `61d28b34-…`, the "Test progress" terminal), `wks_afdf97e117f40a52` (agent-skills 06) and the home-checkout
  workspace `wks_daa99c939467928c`. Say that `wks_68165e2c84ed3823` and `wks_87f0e0c962efc164` are gone (not in the
  listing, their worktrees removed, their agents archived). Name the branches kept from this workspace: `ericlee4992/remove-my-settings`,
  `ericlee4992/machine-row-order`, `ericlee4992/release-0.2.0-23`.

**2. The "Start here" bullet still gives build 22's checkout and CI facts as the current ones.**

- Claims, all in the bullet headed "**Start here (checked 2026-12-04, handoff after build 22; …)**":
  - `docs/STATE.md:81–82` "The release archive checkout `~/orca/workspaces/Health App/release-build` is detached at
    build 22's commit `dd385f1f`."
  - `docs/STATE.md:68–71` "nothing is in progress. … GitHub Tests 47452264222 and Server 47452264258 are green on
    `31cae5b4` (records only after it; app code = build 22's `dd385f1f`)."
  - `docs/STATE.md:72–73` "`ericlee4992/release-0.2.0-22` = `main`".
- Evidence:
  - `git -C ~/orca/workspaces/"Health App"/release-build rev-parse HEAD` → `6534e3aed40886a30c49aafdbc4e696b41090e0a`
    (detached; `git worktree list` → `release-build  6534e3ae (detached HEAD)`).
  - `git log --oneline 31cae5b4..origin/main -- WorkoutTracker | wc -l` → 4 (`1609dbe7`, `e7833689`, `818544a4`,
    `9a228995`): app code changed after `31cae5b4`, so "records only after it" no longer holds, and the two run IDs
    are no longer the newest green runs on `main` (see CI below).
  - `git rev-parse origin/ericlee4992/release-0.2.0-22` → `87ff4a87`; `git rev-parse origin/main` → `3c3a5bac`.
  - `docs/STATE.md:29–30` (the first bullet) says "**In progress (Claude):** testflight-release step 11".
- Why it misleads: the bullet is headed "Start here" and AGENTS.md sends a resuming session to verify STATE's claims.
  It finds `release-build` at a commit STATE does not name there and cannot tell from this bullet whether the checkout
  was moved on purpose; or it takes `dd385f1f` as the last shipped commit and `31cae5b4` as the last green app code
  when it works out the next release's diff and Gate S question. "Nothing is in progress" two bullets under "In
  progress" leaves it to guess which is newer.
- Suggested fix: rewrite the bullet for build 23 — `release-build` detached at build 23's commit `6534e3ae`; the home
  checkout on `main`; the CI runs for the current tip once they finish (see CI below); drop "nothing is in progress"
  until step 11 is done; drop "= `main`" from the build-22 branch. Or retitle it "History — checked 2026-12-04, after
  build 22" and move the facts that still hold (the parked `public-beta` worktree, the older branches and tags) into
  the first bullet.

**3. README's status line stops at build 22, while README already describes build 23's app.**

- Claim: `README.md:197–199` "**Status:** TestFlight beta for invited testers (since October 2026); testers have build
  0.2.0 (20) as of 2026-11-30. Builds 21 (presets added during a workout) and 22 (a new machine as exercise, model and
  category; Add and Log) are uploaded and not yet in a tester group."
- Evidence: `git diff -U0 dd385f1f origin/main -- README.md` (build 22's commit to now) removes "**My settings** keeps
  your own note per machine and exercise — seat 4, pins at 2, "hurt my elbow at 4" — on the workout card under the
  machine, editable there or on the machine's page." `git show origin/main:README.md | grep -c -i 'my settings'` → 0.
  `git show origin/main:README.md | grep -c '(23)\|build 23'` → 0. The release record:77 says build 23 was uploaded and
  "Not added to any group".
- Why it misleads: README is the public front page and AGENTS.md's source for release status. Testers on build 20
  still have My Settings and their notes; README no longer mentions the feature and does not say that the build
  removing it (and deleting the notes) is uploaded but not with them. A session answering "what do testers have?" or
  "has the My Settings removal shipped?" from README gets no answer or the wrong one. This is the class of build 22's
  finding 3.
- Suggested fix: add build 23 to the status line — for example "Builds 21 (…), 22 (…) and 23 (My Settings removed with
  its saved notes; a typed one-exercise machine lists the exercise first) are uploaded and not yet in a tester group"
  — and update it when the user adds a build to a group.

**4. Build 22's "tell me" step and two open items were not carried over to build 23.**

- Claims:
  - `docs/STATE.md:92–93` (now under "History — superseded by build 23") "Say when the phone has 22 (the next Gate S
    baseline, format `a9e75644…`)." The first bullet's steps for 23 (`docs/STATE.md:28–29`) and the record's
    (`work-record/release/0.2.0-build-23.md:78–82`) have no such line.
  - `docs/STATE.md:102` "**Open:** a real signed-in scan (first on the phone with 22)".
  - `docs/STATE.md:41–42` "**Gate S before the phone installs the next build** (and the next release record says so)".
    Neither ticket bullet (`docs/STATE.md:33–45`) says which build carries it; the build-21 and build-22 tickets'
    bullets say "Shipped in 0.2.0 (21)" / "Shipped in 0.2.0 (22)" (`docs/STATE.md:100`, `:121`).
- Evidence: `git show origin/main:docs/STATE.md | grep -n -i 'say when\|phone has 2[23]\|with 22'` → lines 92 and 102
  only. `docs/STATE.md:88` says build 22 "was never added to a group; the steps above for 23 replace these", so the
  phone goes from 20 to 23 and never has 22. `git grep -h 'approvedFingerprint =' 6534e3ae -- WorkoutTrackerTests` →
  `7084bb11…`: the baseline to report is build 23's.
- Why it misleads: the Phone facts bullet (`docs/STATE.md:124–130`) is the baseline for the next release's Gate S
  question and is only as good as the user's report. With the "say when" step filed under history, nothing current
  asks for it, and the next release compares against build 20 after the phone has moved. "First on the phone with
  22" names a build the phone will never have. "The next build", read after build 23's upload, is build 24.
- Suggested fix: add to the first bullet's steps "Say when the phone has 23 (the next Gate S baseline, format
  `7084bb11…`)"; change line 102 to "with 23"; change line 41 to "before the phone installs build 23" and add
  "**Shipped in 0.2.0 (23)**" to both ticket bullets.

**5. "Not yet seen: the hook firing on a real upload (the next release)" — build 23 was that release.**

- Claim: `docs/STATE.md:67` "Not yet seen: the hook firing on a real upload (the next release)."
- Evidence: the release record:76–77 shows the real upload ("**Upload succeeded 2026-12-05 09:25 EST**"). STATE and
  the record say nothing about the hook. The release agent's own account, not independent evidence — `paseo logs
  4bc5c09 | grep -n -i hook` → "The upload went through, even though the hook flagged my appended echo" and "the hook
  only flagged it because I added a timestamp echo"; the command was `scripts/testflight.sh upload …; echo "finished
  …"`, which `scripts/hooks/after-testflight-upload.sh:97–103` treats as a compound command (the conditional
  reminder, not the full checklist).
- Why it misleads: the open item now points at build 24. A session there waits to see the hook for the first time,
  when it has already fired once, in its weaker form; and what build 23 showed (an appended `echo` turns the checklist
  into the reminder) is recorded nowhere.
- Suggested fix: replace the sentence with what happened on build 23's upload, as the release session saw it — the
  hook fired; which message; that the upload must run as its own foreground command for the full checklist — and say
  whether the full checklist is still unseen.

### Not counted as findings (no wrong action follows; fix if you are editing anyway)

- `docs/STATE.md:22` the heading is still "## RESUME HERE (2026-12-04)"; its first two bullets are dated 2026-12-05
  (`git log -S'## RESUME HERE (2026-12-04)' -- docs/STATE.md` → last changed in `880f6b81`, 2026-12-04).
- Neither the record nor STATE names a GitHub run at or after the shipped commit; the record names Tests 47497275155
  on `71efc836` (the same app code before the build number), which is true. Build 22's STATE named its runs. The runs to add: Tests `47530556471` and Server `47530556557`,
  both success on `3c3a5bac` (see CI below).
- `work-record/release/0.2.0-build-23.md:73–75` keeps "waiting for the user to sign in again … then the upload
  reruns" in the present tense; the next bullet resolves it. It cites `/tmp/stacked-release-0.2.0-23/upload.log` for
  the failed attempt, but the rerun overwrote that file: it starts at 09:24:01 and holds only the successful run.
- "Unit plan on the release branch" (record:52): the result bundle ran 08:52:43–08:54:30 EST
  (`xcrun xcresulttool get test-results summary --path /tmp/wt-rel23-unit.xcresult`), before the branch's first commit
  `3a266df5` (09:02:45 EST), so it cannot be tied to a commit from here. Codex's own run on `50e779bb` (1,436/1,436)
  is tied to one.
- The Fable agent ID is not in the release record yet (release-cross-check → "Record its agent ID in the release
  record"). The agent was started after `3c3a5bac`; its ID is at the top of this report.
- `work-record/release/0.2.0-build-22.md:60–64` still ends with "Next (the user): … **Developer** → Builds → + → 22 →
  Add → install", with no line that build 23 supersedes it. STATE:88 says so, and STATE is where a session reads the
  current steps.
- `docs/STATE.md:237` and `:252` describe build 17 and machine-settings 01 (My settings, `MachineSettingsNote`) with no
  note that D97 removed them. Both are dated history, DECISIONS marks D91 reopened by D97, and the top of STATE says
  My Settings is removed.
- `docs/STATE.md:36` says "rows sharing an exercise id resolve one way everywhere (`ExerciseByID`)" and the record:20
  says "`WorkoutSession.exercisesFor` (the shared id resolver)". Both names exist in the diff; they are the same fix
  seen from two files.

### Checked and consistent

- **Sync check:** `scripts/release-sync-check.sh 0.2.0 23` → 21 `ok`, 2 `WARN`, 0 `FAIL`, exit 0.
- **Commits:** `git log -1 --format='%H %ci %s' <sha>` for every SHA in the record and STATE's first bullets —
  `6534e3ae` (release review clear, round 3; 09:14:48 EST), `71efc836`, `dd385f1f`, `1609dbe7`, `e7833689`, `818544a4`,
  `9a228995`, `50e779bb`, `2567ffdf`, `8bf8946e`, `7dc623f3`, `31cae5b4`, `4409b73c` — each exists and is what the text
  says. Shipped commit `6534e3ae` = the archive's name = `git -C …/release-build rev-parse HEAD` (detached, no tracked
  changes); `git merge-base --is-ancestor 6534e3ae origin/main` → yes. `git diff --stat 6534e3ae..origin/main` →
  `docs/STATE.md` and the release record only. The release branch's merge-base with `71efc836` is `71efc836`.
- **Record's contents:** `git diff --stat dd385f1f..71efc836 -- WorkoutTracker WorkoutTrackerWidget WorkoutTrackerWatch
  Config server` → 15 files; `git log --oneline` over the same range and paths → exactly the four app commits named.
  `git diff --stat 71efc836..6534e3ae` → `project.pbxproj` and release records only. `git grep -c
  'CURRENT_PROJECT_VERSION = 23' 6534e3ae` → 10 of 10; `MARKETING_VERSION = 0.2.0` → 10. `git diff dd385f1f..6534e3ae
  -- WorkoutTracker/Domain/WhatsNew.swift` → empty. D97 and D98 are in `docs/DECISIONS.md` (326, 334);
  `ExportSnapshot.currentSchemaVersion = 18`; `Fixtures/Build22.store` and `MachineNotesRemovalMigrationTests` exist at
  `6534e3ae`.
- **Archive and upload:** `PlistBuddy` on the archive → app and widget `0.2.0 (23)`, team `X68M8SR6NA`, `WTServerURL`
  `https://stacked-server.stacked-server.workers.dev`, `WTGoogleClientID` present. `tail upload.log` → "Upload
  succeeded." at 2026-12-05 09:25:33, "** EXPORT SUCCEEDED **".
- **Evidence block:** `/tmp/wt-rel23-unit.xcresult` → Passed, 1436/1436, 0 failed, 0 skipped. The tickets' numbers in
  the record match the tickets: machine-settings 02 — 1421/1421, 12/12, NoMachineNotesUITests 7/7, 56/57 (lines 105,
  108, 139, 157); scan-unknown-machine 02 — 1436/1436, 8/8, 79/80, 38/39, 16/16 (lines 109, 146–148, 170–171). STATE's
  round counts match the tickets' headings (3 P2 + 1 P3, 1 P2 + 2 P3; 4 P2 + 2 P3, 2 P2). Both tickets say done,
  merged, Codex `417ed00b` clear in round 3.
- **Release review:** the three reports end `Verdict: not clear`, `not clear`, `clear` on `50e779bb`, `2567ffdf`,
  `8bf8946e`, as the record says. `git diff --stat 50e779bb..6534e3ae` (the commit Codex built and tested in round 1
  to the shipped commit) → six files, all under `work-record/release/`: what shipped is the code that was reviewed.
- **Branches, tags, worktrees:** `git branch -a` → every branch STATE's top names exists locally and on origin, and
  `git merge-base --is-ancestor origin/<branch> origin/main` holds for each (`remove-my-settings` `02cf518b`,
  `machine-row-order` `71efc836`, `release-0.2.0-23` `3c3a5bac`, `release-cross-check`, `agents-md-trim`,
  `simple-unknown-machine`, `release-0.2.0-22`, `presets-in-workout`, `release-0.2.0-21`, `handoff-2026-12-04`).
  `git tag` → `design/presets-in-workout-prototype` (`751c952e`) and `design/scan-unknown-machine-prototype`.
  `git worktree list` → home checkout on `main` at `3c3a5bac` (clean), this worktree, `release-cross-check` (clean),
  the parked `public-beta` on `ericlee4992/beta-18-exercise-media`, `release-build`. The gaps are findings 1 and 2.
- **Paseo:** `wks_ada8d733d3c546b6`, `wks_afdf97e117f40a52` and `wks_daa99c939467928c` exist as STATE describes; Codex
  `417ed00b-3004-41d7-9257-7dd1632afe00` is idle in the release workspace; `f34e6028-…` is closed; the agent-skills 06
  agents (`e7444683`, `08a454fa`, `50a811fa`, `fa40b445`) are closed, not archived. The gaps are finding 1.
- **CI:** `gh run view 47497275155` → Tests, `71efc836`, completed, success (the record's claim). `47452264222` /
  `47452264258` → Tests / Server, `31cae5b4`, success (STATE:71; true, no longer the newest). At or after the shipped
  commit: Server `47529430331` on `6534e3ae`, `47530520341` on `9f2fcb4b` and `47530556557` on `3c3a5bac` — all
  success. Tests `47529430425` on `6534e3ae` and `47530520204` on `9f2fcb4b` — **cancelled**, each replaced by the
  next push (`.github/workflows/tests.yml:21–23`, `cancel-in-progress: true`). Tests `47530556471` on `3c3a5bac`
  (`gh run view 47530556471 --json headSha,status,conclusion`) → completed, **success**, 09:46 EST: the one finished
  Tests run at or after the shipped commit, on the same app code (`git diff --stat 6534e3ae..3c3a5bac` → STATE and the
  record only). The next push to `main` starts another; a push after that one cancels it while it runs.
- **Gate S and the stored format:** `git grep -h 'approvedFingerprint =' <commit> -- WorkoutTrackerTests` →
  `7dc623f3` (build 20, the phone) `802d4257…`; `dd385f1f` (build 22) `a9e75644…`; `6534e3ae` (build 23)
  `7084bb11…`. The record's "Gate S for the phone: yes" and STATE's `802d4257…` → `7084bb11…` match.
- **Server:** `git diff --stat dd385f1f..6534e3ae -- server` → empty; "Server: no change" holds for the repository.
- **What to Test note:** `git grep -n 'Build 23 removes My Settings' origin/main` → the record:42 only; STATE points to
  the record and does not repeat it. Round 3's report describes the same wording ("now lists the exercise first").
- **The user's next steps:** the record:78–82 and STATE:28–29 agree (processing → Gate S → Developer → Builds → + → 23
  → Add → install; Friends when wanted with the note). Build 22's steps are headed "History — superseded by build
  23" (`docs/STATE.md:88`). The gap is finding 4.
- **Nothing dropped:** `git log -1 --format=%H origin/main -- work-record/release/0.2.0-build-22.md` → `a90289f5`;
  `git diff -U0 a90289f5 origin/main -- docs/STATE.md | grep '^-'` → the old Updated line, agent-skills 06 "In
  progress" (now "Done"), the "Waiting on the user — build 22" heading (now history) and the Graft index bullet
  (agent-skills 07 removed Graft; STATE:46–50 says so). No unresolved item was removed.
- **Links:** every relative link resolved with `git cat-file -e origin/main:<path>` — the record 6 of 6, STATE 101 of
  101 (the sync script reports the same).

### Not checked

- **App Store Connect:** that Apple received and is processing build 23, that it is in no group, that build 22 "was
  never added to a group" — the local `upload.log` is the only evidence read. Out of scope.
- **The phone:** that it has build 20, and Gate S. STATE cites the user (2026-12-03).
- **The server:** that the deployed version is still `48018d36` — a Workers version ID, not a Git commit
  (`git cat-file -t 48018d36` fails; build 22's record:26 gives the full ID). Only the repository's `server/` diff was
  checked.
- **The first upload's exit 2:** the log of the failed attempt was overwritten by the rerun.
- **Xcode's account state** and the proposed App Store Connect API key.
- **The hook's output on build 23's upload:** read only from the release agent's log (finding 5), not reproduced.

Round 1 verdict: not clear (five findings).

## Round 2

Checked `a273afedb39eb34c027de178e0447d8f22ac1a72` — `origin/main`, this worktree's HEAD and
`ericlee4992/release-0.2.0-23` (local and origin) are all that commit; the working tree was clean; the home checkout
is on `main` at `a273afed`, clean. `git diff --stat 3c3a5bac origin/main` → README, STATE, the build 22 and build 23
records and this report (byte for byte what round 1 wrote). Line numbers below are the published files' at `a273afed`.

`scripts/release-sync-check.sh 0.2.0 23` — exit 0, 22 `ok`, no FAIL, two WARN (Tests 47532571425 and Server
47532571435 on `a273afed` still running; both finished green later — see CI below). Its last line:

```
SYNC CHECK: clean (0.2.0 (23); 2 warning(s))
```

No new finding. All five round 1 findings are fixed.

### Round 1 findings

1. **Paseo items — fixed.** `docs/STATE.md:76–83` lists the open ones: `wks_ada8d733d3c546b6` (worktree
   `~/.paseo/worktrees/1qmeipq9/remove-my-settings`, on `ericlee4992/release-0.2.0-23`) with `4bc5c09c-…`,
   `417ed00b-3004-41d7-9257-7dd1632afe00`, `61d28b34-7f1d-47f4-ad4a-860bc6fb6dbc` and the "Test progress" terminal;
   `wks_afdf97e117f40a52` (its agents closed); `wks_daa99c939467928c` (its agent `f34e6028-…` closed). It says
   `wks_68165e2c84ed3823` and `wks_87f0e0c962efc164` are archived, and `docs/STATE.md:54–55` no longer asks for the
   agent-skills 07 workspace to be archived. Evidence: `paseo workspace ls --background | grep 'Health App'` → those
   three and no other; `paseo ls` → the unarchived Health App agents are `4bc5c09` (idle), `417ed00` (idle), `61d28b3`
   (running, this check), `f34e602` (closed) and agent-skills 06's four (`e744468`, `08a454f`, `50a811f`, `fa40b44`,
   all closed) — each named or covered; `paseo terminal ls` → "Test progress" in `wks_ada8d733d3c546b6` only. The first
   bullet's shorter note (`docs/STATE.md:31–32`) agrees with the list.
2. **"Start here" — fixed.** `docs/STATE.md:71–89` is rewritten for build 23. Each fact against the evidence:
   - "`release-build` is detached at `6534e3ae`" — `git -C ~/orca/workspaces/"Health App"/release-build rev-parse
     --short HEAD` → `6534e3ae`, detached.
   - "App code on `main` = build 23's shipped commit `6534e3ae` (records only after it)" — `git diff --stat
     6534e3ae..origin/main` → README, STATE and three files under `work-record/release/`; the same diff limited to the
     app, test, `Config`, `server`, `scripts` and `.github` folders is empty.
   - "GitHub Tests 47530556471 and Server 47530556557 green on `3c3a5bac` (the runs on `6534e3ae` and `9f2fcb4b` were
     cancelled by the next push)" — `gh run view` → both completed, success, `3c3a5bac`; Tests `47529430425` and
     `47530520204` cancelled. (Server on those two commits succeeded; only the Tests runs were cancelled.)
   - "nothing is in progress but the after-upload check above; build 23 waits on the user" — agrees with the first
     bullet (`docs/STATE.md:28–31`).
   - "Branches kept (all merged)" — `git merge-base --is-ancestor origin/ericlee4992/<b> origin/main` holds for all
     eight named; both tags exist (`design/presets-in-workout-prototype` → `751c952e`).
   - The stale lines are gone: `git show origin/main:docs/STATE.md | grep -n 'dd385f1f\|31cae5b4\|simple-unknown-machine'`
     → only build 22's own history lines (19, 97) and the list of archived workspaces and kept branches.
3. **README status — fixed.** `README.md:197–200`: "Builds 21 (presets added during a workout), 22 (a new machine as
   exercise, model and category; Add and Log) and 23 (My Settings removed; a typed one-exercise machine lists its
   exercise first) are uploaded and not yet in a tester group." Agrees with the record:80 and STATE:5.
4. **Build 22's steps carried over — fixed.** `docs/STATE.md:29–30` "Say when the phone has 23 (the next Gate S
   baseline, format `7084bb11…`)" (`approvedFingerprint` at `6534e3ae` → `7084bb11…`, round 1); `docs/STATE.md:42`
   "Gate S before the phone installs the next build — build 23"; `docs/STATE.md:104` "first on the phone with 23 — 22
   was never installed". The one "Say when the phone has 22" left (`docs/STATE.md:94`) is under "History — superseded
   by build 23".
5. **The hook item — fixed.** `docs/STATE.md:68–70`: "**Seen on build 23's upload (2026-12-05), in its weaker form:**
   the upload command had a timestamp `echo` appended, so the hook said it could not tell the `UPLOAD OK` line was this
   upload's and still pointed to steps 10–11. Its full form needs the upload run as its own command; not yet seen."
   The wording matches the hook's conditional message (`scripts/hooks/after-testflight-upload.sh:101–108`: "the hook
   cannot tell whether that line came from this upload … Run the upload as its own command next time"). That it fired
   is still the release session's own account.

Also fixed from the "not counted" list:

- The record's first upload attempt is in the past tense and says the rerun overwrote its log
  (`0.2.0-build-23.md:75–78`).
- The Unit plan line says it ran on the working tree before the branch's first commit and names Codex's run on
  `50e779bb` (`0.2.0-build-23.md:52–54`). `git show --stat 3a266df5` → `project.pbxproj` and the record only, as it
  says; Codex's round 1 report gives 1,436/1,436, exit 0 on `50e779bb`.
- The record names this agent (`0.2.0-build-23.md:86–88`); "round 2 pending" there is for the release session to
  replace with this round's verdict.
- Build 22's record ends "**Superseded (2026-12-05):** build 22 was never added to a group; 0.2.0 (23) replaces the
  steps above" (`0.2.0-build-22.md:65–66`).
- STATE:254 marks machine-settings 01 "(history: My settings was removed by machine-settings 02, D97, 2026-12-04)".
- STATE:74–75 now names the CI runs at or after the shipped commit.

### Not counted (unchanged from round 1; no wrong action follows)

- `docs/STATE.md:22` the heading is still "## RESUME HERE (2026-12-04)"; the bullets under it are dated 2026-12-05.
- `docs/STATE.md:34–39` scan-unknown-machine 02's bullet does not say which build carries it; the Updated line
  (`docs/STATE.md:3–5`), README and the record do.

### Checked and consistent (the fixes and what they touched)

- **Sync check:** above — 22 `ok`, 0 `FAIL`.
- **Commits and checkouts:** `git rev-parse origin/main` = this worktree's HEAD = `origin/ericlee4992/release-0.2.0-23`
  = the home checkout's HEAD = `a273afed`; `git worktree list` → the five rows of round 1, `release-build` at
  `6534e3ae`; `git merge-base --is-ancestor 6534e3ae origin/main` → yes. The archive
  `/tmp/stacked-release-0.2.0-23/Stacked-0.2.0-23-6534e3ae.xcarchive` exists (the sync check).
- **Stored format, Gate S, server:** no file outside README, STATE and `work-record/release/` changed since
  `3c3a5bac`, so round 1's results stand.
- **What to Test note:** `git grep -n 'Build 23 removes My Settings' origin/main` → the record:42 and this report's
  quotation of the grep; the text is unchanged.
- **The user's next steps:** the record:81–85 and STATE:28–30 agree; STATE adds "Say when the phone has 23". Build 22's
  steps are marked superseded in STATE (90) and in its record (65–66).
- **Nothing dropped:** `git diff -U0 3c3a5bac origin/main -- docs/STATE.md | grep '^-'` → the lines rewritten above. The
  items the old "Start here" bullet carried are all in the new one (the home checkout, the parked `public-beta`
  worktree, the kept branches and tags, "every older archive note is done", "Next product work is the user's to
  pick") or resolved there (the two archived workspaces and their agents).
- **Links:** `git cat-file -e origin/main:<path>` for every relative link — build 23's record 7 of 7, build 22's record
  4 of 4, STATE 101 of 101, README 4 of 4.
- **CI:** Tests `47530556471` and Server `47530556557` on `3c3a5bac` — success (as STATE:74–75 says). On `a273afed`
  (records and README only after `3c3a5bac`): Tests `47532571425` and Server `47532571435`
  (`gh run view <id> --json headSha,status,conclusion`) → both completed, **success** (Tests at 10:07 EST). These are
  the newest runs on `main`; STATE names the `3c3a5bac` pair, which is true as written.

### Not checked

Unchanged from round 1: App Store Connect (processing, groups), the phone, the live server deployment, Xcode's
account state, and the hook's output on the upload (read from the release agent's log only).

Round 2 verdict: clear, once Tests 47532571425 and Server 47532571435 on `a273afed` had finished green. The copy of
this section committed in `a36dd7a5` was taken while that wait was on: it reads `CI-A273-PENDING` and
`Verdict: not clear`. No finding was open in either copy.

## Round 3

Checked `a36dd7a5964119687365f93eae7808d8d0af03cd` — `origin/main`, this worktree's HEAD,
`origin/ericlee4992/release-0.2.0-23` and the home checkout (on `main`, clean) are all that commit.
`git diff --stat a273afed origin/main` → `docs/STATE.md` (one line), the build 23 record (its Fable line) and this
report. Line numbers below are the published files' at `a36dd7a5`.

`scripts/release-sync-check.sh 0.2.0 23` — exit 1, 21 `ok`, 1 FAIL, 2 WARN. Its last line:

```
SYNC CHECK: 1 problem(s), 2 warning(s) — fix, push, run again
```

The FAIL is "the release worktree has uncommitted changes" and is this report: `git status --short` → ` M
work-record/release/fable-crosscheck-0.2.0-build-23.md` and nothing else (round 2's finished CI line, not yet
committed, and this section). It is not a finding; the check is clean again once this file is committed, as it was in
rounds 1 and 2. The two WARN are the runs on `a36dd7a5`, still going (see CI below).

No new finding. Nothing from rounds 1 and 2 has come back.

### The fixes since round 2

- **Round 2's CI line.** `gh run view 47532571425 --json headSha,status,conclusion` → Tests, `a273afed`, completed,
  success; `gh run view 47532571435 …` → Server, `a273afed`, completed, success. The round 2 section above now says so
  (the committed copy had the placeholder; see the note under round 2).
- **RESUME HERE's heading.** `docs/STATE.md:22` "## RESUME HERE (2026-12-05)" — matches its first bullets' dates.
- **The record's Fable line.** `work-record/release/0.2.0-build-23.md:86–90`: round 1 not clear with five findings,
  fixed; round 2 on `a273afed` "all five fixed, no new finding", the two run IDs green; "round 3 pending". The agent
  ID, the run IDs and the counts match this report. "Round 3 pending" is for the release session to replace with this
  round's verdict.

### Round 1 findings — still fixed

`git diff a273afed origin/main -- docs/STATE.md` changes only the heading on line 22, and README is unchanged, so the
texts checked in round 2 stand. The evidence was read again:

1. **Paseo items.** `paseo workspace ls --background | grep 'Health App'` → `wks_ada8d733d3c546b6`,
   `wks_afdf97e117f40a52`, `wks_daa99c939467928c` and no other; `paseo ls` → `4bc5c09` (running — the release session,
   at work on these rounds), `417ed00` (idle), `61d28b3` (this check), `f34e602` and agent-skills 06's four (closed);
   `paseo terminal ls` → "Test progress" in `wks_ada8d733d3c546b6`. All as `docs/STATE.md:76–83` lists them.
2. **"Start here".** `release-build` → `6534e3ae`, detached; `git diff --stat 6534e3ae..origin/main` → README, STATE
   and three files under `work-record/release/`, nothing in the app, test, `Config`, `server`, `scripts` or `.github`
   folders; Tests 47530556471 and Server 47530556557 on `3c3a5bac` → success, as `docs/STATE.md:74–75` says.
3. **README status.** Unchanged since round 2 (`git diff --stat a273afed origin/main -- README.md` → empty).
4. **Build 23's steps.** `docs/STATE.md:29–30`, `:42` and `:104` unchanged since round 2.
5. **The hook item.** `docs/STATE.md:68–70` unchanged since round 2.

### Not counted (no wrong action follows)

- `docs/STATE.md:34–39` scan-unknown-machine 02's bullet does not say which build carries it; the Updated line, README
  and the record do. Unchanged from round 2.
- `work-record/release/0.2.0-build-23.md:89–90` says round 2 was "held open only for the CI runs on `a273afed` … and
  RESUME HERE's date". The date was a "not counted" item in rounds 1 and 2; only the CI wait held the verdict. The
  sentence goes when the line is rewritten for this round.
- `docs/STATE.md:74` names the `3c3a5bac` runs; `a273afed`'s (Tests 47532571425, Server 47532571435) are newer and
  green on the same app code. Both statements are true; the newer pair is in the record:89.

### Checked and consistent

- **Commits and checkouts:** `git rev-parse` → `origin/main` = HEAD = `origin/ericlee4992/release-0.2.0-23` = the home
  checkout = `a36dd7a5`; `git worktree list` → the same five rows as round 1, `release-build` at `6534e3ae`;
  `git merge-base --is-ancestor 6534e3ae origin/main` → yes.
- **Stored format, Gate S, server, What to Test note, the user's next steps, nothing dropped:** no file outside STATE's
  heading line, the record's Fable line and this report changed since `a273afed`, so round 2's results stand.
- **Links:** `git cat-file -e origin/main:<path>` for every relative link — the record 7 of 7, STATE 101 of 101; this
  report has none.
- **CI:** the newest finished runs at or after the shipped commit are Tests 47532571425 and Server 47532571435 on
  `a273afed` — both success, on the shipped app code. Tests 47534425244 and Server 47534425246 on `a36dd7a5` (records
  only after `a273afed`) were in progress when read (10:09 EST, started 10:08). The push that commits this report
  starts another pair and cancels the Tests run if it is still going.

### Not checked

- The outcome of the runs on `a36dd7a5` and of any later push: still running. The release session watches Tests on
  `main` (testflight-release step 10) and the sync check warns until a run finishes.
- Unchanged from round 1: App Store Connect (processing, groups), the phone, the live server deployment, Xcode's
  account state, and the hook's output on the upload (read from the release agent's log only).

Verdict: clear
