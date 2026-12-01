Release review for Stacked 0.2.0 (20) (AGENTS.md T6; the `testflight-release` skill, step 6). Repository
/Users/ericlee06/.paseo/worktrees/1qmeipq9/release-0-2-0-20, branch `ericlee4992/release-0.2.0-20` off `main` 9c49d134.
Diff: `git diff 9c49d134..HEAD` — it must change only the build number (WorkoutTracker.xcodeproj/project.pbxproj) and
this release's records under work-record/release/; confirm that from the diff and report anything else as a finding.
Contents since build 19: `git diff eeebc939..9c49d134` (live-workout 05 — reviewed clear by you in
work-record/live-workout-fixes/codex-review-05d.md; the rest is records).

Read first: AGENTS.md; the release record work-record/release/0.2.0-build-20.md; the last record
work-record/release/0.2.0-build-19.md; the ticket work-record/live-workout-fixes/issues/05-fold-exercise-card.md;
DECISIONS D94; DEVELOPMENT → *Container backup and restore* (Gate S).

Check:
1. CURRENT_PROJECT_VERSION 20 at every occurrence (10) and MARKETING_VERSION unchanged 0.2.0; app and widget agree
   (also in the built products' Info.plist).
2. Contents: every app change in `git diff --stat eeebc939..9c49d134 -- WorkoutTracker WorkoutTrackerWidget
   WorkoutTrackerWatch Config server` belongs to the ticket the record lists, and the record's file list is accurate.
3. Stored format: the record says none since build 19 (`StoreFormatGuardTests.approvedFingerprint` 802d4257… in
   both) and that nothing rewrites stored rows or preferences on first launch. Look for it, don't assume.
4. Gate S statement: the phone has build 17 (8812bfda, STATE); build 20 carries build 19's format change → Gate S
   before the phone installs 20. Is the record's statement right?
5. Server: the record says nothing under server/ changed since build 19. Confirm.
6. The What to Test note (verbatim in the record, one line by the user's choice) says nothing the code doesn't do. No
   What's New, as the user chose: WhatsNew.entries unchanged since build 19.
7. No secrets or personal data in the records.

What to run: build the app and run the Unit plan (`-testPlan Unit`) on your simulator only — WT-Redesign-2
EB4328A1-87BD-4850-A3B2-A6E604701F1C, `-derivedDataPath /tmp/wt-r20-codex` — and check the built app and widget
versions. No UI tests (the release branch changes the build number only). Inspect the author's evidence:
build/results/r20-unitplan.xcresult (1389/1389, exit 0) and GitHub Tests 46569691863 / Server 46569691826 on 9c49d134
(`gh run view <id>`).

Rules: modify nothing but the report; no phone, Apple account, backups, deploys, uploads or desktop control.
Write work-record/release/codex-review-0.2.0-build-20.md with numbered findings (P0–P3, file:line, scenario, suggested
fix), what you ran with exit codes, then a last line that is exactly "Verdict: clear" or "Verdict: not clear". Then
reply in the task's thread mentioning the implementer.
