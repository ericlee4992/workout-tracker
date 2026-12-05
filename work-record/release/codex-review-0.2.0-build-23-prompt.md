# Codex release review — Stacked 0.2.0 (23)

You are the independent reviewer (T6) of a TestFlight release. Repository:
`/Users/ericlee06/.paseo/worktrees/1qmeipq9/remove-my-settings`, branch `ericlee4992/release-0.2.0-23` at `3a266df5`
(off `main` `71efc836`). Last build: 0.2.0 (22) from `dd385f1f`.

Read first: `AGENTS.md`; the release record `work-record/release/0.2.0-build-23.md`; the two tickets it links
(machine-settings 02, scan-unknown-machine 02) and your own reports on them (`work-record/machine-settings/codex-review-02c.md`,
`work-record/scan-unknown-machine/codex-review-02c.md`); `docs/DEVELOPMENT.md` → "When a backup is required" (Gate S).

Check:
1. The build number: `CURRENT_PROJECT_VERSION` 23 and `MARKETING_VERSION` 0.2.0 in every target and setting
   (`WorkoutTracker.xcodeproj/project.pbxproj`), app and widget agreeing in a built product.
2. The record against the diff since the last build (`git diff dd385f1f..HEAD`): every app change belongs to a listed
   ticket; the release branch itself changes only the build number and records (`git diff 71efc836..HEAD`).
3. Stored format and Gate S: `a9e75644…` → `7084bb11…`; the phone has build 20 (`802d4257…`, STATE) → Gate S; nothing
   else rewrites the store or preferences on first launch (look for repairs, backfills, seeding touched since `dd385f1f`).
4. Server: no change under `server/` since `dd385f1f`.
5. The What to Test note says nothing the code doesn't do.

Run: build and the Unit plan on WT-Redesign-2 (`EB4328A1-87BD-4850-A3B2-A6E604701F1C`), `-derivedDataPath /tmp/wt-rel23-codex`.
Author's evidence: `/tmp/wt-rel23-unit.xcresult` (1436/1436).

Rules: modify nothing but the report; no phone, Apple account, archive, upload, deploy, push or desktop control.

Write `work-record/release/codex-review-0.2.0-build-23.md`: numbered findings (P0–P3, file:line, scenario, fix), what
you ran with counts and exit codes, and the last line exactly `Verdict: clear` or `Verdict: not clear`.
