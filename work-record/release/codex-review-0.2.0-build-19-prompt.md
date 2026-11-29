Release review for Stacked 0.2.0 (19) (AGENTS.md T6; the `testflight-release` skill, step 6). Repository
/Users/ericlee06/.paseo/worktrees/1qmeipq9/release-0-2-0-19, branch `ericlee4992/release-0.2.0-19` off `main` e5256a99.
Diff: `git diff e5256a99..HEAD` — it must change only the build number (WorkoutTracker.xcodeproj/project.pbxproj) and
this release's records under work-record/release/; confirm that from the diff and report anything else as a finding.
Contents since build 18: `git diff a5534e4a..e5256a99` (tester-feedback 03, 04, 05 — each reviewed clear by you in
work-record/tester-feedback/codex-review-03b.md, -04.md, -05.md; the rest is records and agent tooling).

Read first: AGENTS.md; the release record work-record/release/0.2.0-build-19.md; the last record
work-record/release/0.2.0-build-18.md; the three tickets under work-record/tester-feedback/issues/ (03, 04, 05);
DECISIONS D93; DEVELOPMENT → *Container backup and restore* (Gate S).

Check:
1. CURRENT_PROJECT_VERSION 19 at every occurrence (10) and MARKETING_VERSION unchanged 0.2.0; app and widget agree
   (also in the built products' Info.plist).
2. Contents: every app change in `git diff --stat a5534e4a..e5256a99 -- WorkoutTracker WorkoutTrackerWidget
   WorkoutTrackerWatch Config server` belongs to a ticket the record lists, and the record's file lists are accurate.
3. Stored format: `StoreFormatGuardTests.approvedFingerprint` changed 016aa14c… → 802d4257… (tester-feedback 04) since
   build 18; nothing else in the diff rewrites stored rows or preferences on first launch (look for it, don't assume).
4. Gate S statement: the phone has build 17 (8812bfda, STATE); build 19 crosses 04's format change → Gate S before the
   phone installs 19. Is the record's statement right?
5. Server: the record says no deploy — the server changes are scripts run from the Mac, their tests/README, and a
   comment in server/src/pages.ts. Confirm nothing the deployed Worker runs (server/src, wrangler config) changed in
   behaviour.
6. The What to Test note (verbatim in the record) says nothing the code doesn't do: a crash after finishing a workout
   or deleting an exercise fixed (05); adding an exercise you already have to a machine, "try Face Pull at a cable
   station" (04, D93). No What's New, as the user chose: WhatsNew.entries unchanged since build 18.
7. No secrets or personal data in the records.

What to run — **the user's explicit decision for this release: build, do not rerun tests.** Build the app
(`xcodebuild build`, scheme WorkoutTracker, only simulator WT-Redesign-2 EB4328A1-87BD-4850-A3B2-A6E604701F1C,
`-derivedDataPath /tmp/wt-r19-codex`) and check the built app and widget versions. Do not run the Unit plan or UI tests.
Inspect the existing evidence instead: the tester-feedback 05 ticket's merged-code Unit plan 1370/1370 on 33de3f7e
(`build/results/tf05-merged-unit.xcresult` in /Users/ericlee06/.paseo/worktrees/1qmeipq9/set-complete-crash if it is
still there; say if it isn't), and GitHub Tests 46242096427 and Server 46242096384 on e5256a99
(`gh run view <id>`). Say in your report that tests were not rerun, per the user.

Rules: modify nothing but the report; no phone, Apple account, backups, deploys, uploads or desktop control.
Write work-record/release/codex-review-0.2.0-build-19.md with numbered findings (P0–P3, file:line, scenario, suggested
fix), what you ran with exit codes, then a last line that is exactly "Verdict: clear" or "Verdict: not clear".
