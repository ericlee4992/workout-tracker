Release review for Stacked 0.2.0 (21) (AGENTS.md T6; the `testflight-release` skill, step 6). Repository
/Users/ericlee06/.paseo/worktrees/1qmeipq9/release-0-2-0-21, branch `ericlee4992/release-0.2.0-21` off `main` 4f8f57a9.
Diff: `git diff 4f8f57a9..HEAD` — it must change only the build number (WorkoutTracker.xcodeproj/project.pbxproj) and
this release's records under work-record/release/; confirm that from the diff and report anything else as a finding.
Contents since build 20: `git diff 7dc623f3..4f8f57a9` (exercise-presets 05 — reviewed clear by you in
work-record/exercise-presets/codex-review-05f.md; the rest is records).

Read first: AGENTS.md; the release record work-record/release/0.2.0-build-21.md; the last record
work-record/release/0.2.0-build-20.md; the ticket work-record/exercise-presets/issues/05-presets-in-the-workout.md;
DECISIONS D95; DEVELOPMENT → *Container backup and restore* (Gate S).

Check:
1. CURRENT_PROJECT_VERSION 21 at every occurrence (10) and MARKETING_VERSION unchanged 0.2.0; app and widget agree
   (also in the built products' Info.plist).
2. Contents: every app change in `git diff --stat 7dc623f3..4f8f57a9 -- WorkoutTracker WorkoutTrackerWidget
   WorkoutTrackerWatch Config server` belongs to the ticket the record lists, and the record's file list is accurate.
3. Stored format: the record says none since build 20 (`StoreFormatGuardTests.approvedFingerprint` 802d4257…
   unchanged) and that nothing rewrites stored rows or preferences on first launch. Look for it, don't assume.
4. Gate S statement: the phone has build 20 (7dc623f3, STATE) → no Gate S for 21. Is the record's statement right?
5. Server: the record says nothing under server/ changed since build 20. Confirm.
6. The What to Test note (verbatim in the record, one line by the user's choice) says nothing the code doesn't do. No
   What's New, as the user chose: WhatsNew.entries unchanged since build 20.
7. No secrets or personal data in the records.

What to run: build the app and run the Unit plan (`-testPlan Unit`) on your simulator only — WT-Redesign-2
EB4328A1-87BD-4850-A3B2-A6E604701F1C, `-derivedDataPath /tmp/wt-r21-codex` — and check the built app and widget
versions. No UI tests (the release branch changes the build number only). Inspect the author's evidence:
build/results/r21-unitplan.xcresult (1418/1418, exit 0) and GitHub Tests / Server on 4f8f57a9 (`gh run list
--branch main`).

Rules: modify nothing but the report; no phone, Apple account, backups, deploys, uploads or desktop control.
Write work-record/release/codex-review-0.2.0-build-21.md with numbered findings (P0–P3, file:line, scenario, suggested
fix), what you ran with exit codes, then a last line that is exactly "Verdict: clear" or "Verdict: not clear". Then
reply in the task's thread mentioning the implementer.
