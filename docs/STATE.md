# Current project state

Updated **2026-12-20: the phone has 0.2.0 (23) installed; agent work is back on Orca; the docs were brought in line with
the app ([docs-review 01](../work-record/docs-review/issues/01-docs-match-the-app.md)).** The state before this rewrite
is kept byte for byte: [STATE 2026-12-20](archive/STATE-2026-12-20-before-docs-consistency.md). Verify Git on resume.

## RESUME HERE (2026-12-20)

- **Shipped: [0.2.0 (23)](../work-record/release/0.2.0-build-23.md)** — uploaded 2026-12-05 from `main` `6534e3ae`
  (My Settings removed, D97; one-exercise machines read exercise first, D98). **Installed on the user's phone** (the
  user, 2026-12-20). Every commit on `main` after it is records or tooling, not app code. Next build number: **24**.
- **Next: the user's list of app updates** (announced 2026-12-20, not given yet). One ticket each, built in order, each
  reviewed to clear before the next. One candidate is already filed:
  [tester feedback 06](../work-record/tester-feedback/issues/06-why-new-best.md)
  (why a set says "New best").
- **Blocker for app work: this Mac has no iOS Simulator runtime** (found 2026-12-20; `xcrun simctl list runtimes` is
  empty; Xcode was updated to 27.3 on 2026-12-16). `xcodebuild build` works; no local unit test, UI test or screenshot
  can run, and local tests are the merge gate. The simulators below still exist but are "unavailable". Installing iOS
  27.3 (`xcodebuild -downloadPlatform iOS`) needs the user's go and then new simulators; the old ones need the iOS 27.0
  runtime back.
- **Waiting on the user (build 23):** when wanted, **Friends** → Builds → + → 23 with the What to Test note in the release record
  (outside testers had build 20 when last recorded, 2026-11-30; builds 21 and 22 were never given to a group).
- **Paseo leftovers:** two finished worktrees under `~/.paseo/worktrees/1qmeipq9/` — `remove-my-settings` (branch
  `ericlee4992/asc-key-upload`) and `release-cross-check` (its own branch), both clean and merged. Their workspaces
  (`wks_ada8d733d3c546b6`, `wks_afdf97e117f40a52`) and `wks_daa99c939467928c` (the home checkout) could not be checked:
  Paseo is not running. Remove the two worktrees with the user's go; branches stay.

## Phone facts

- iPhone 15 Pro Max, iOS 27.2.1 (2026-12-03), UDID `00008130-001E10C01E62001C`, bundle `com.ericlee4992.workouttracker`.
- **Installed: TestFlight 0.2.0 (23)**, commit `6534e3ae`, stored format `7084bb11…`
  (`StoreFormatGuardTests.approvedFingerprint`). **This is the baseline for the next release's Gate S question:** Gate S
  is needed only if a build changes the stored format from `7084bb11…` or rewrites stored rows or preferences on first
  launch. It came from build 20 (`7dc623f3`, `802d4257…`); whether a Gate S backup was taken first was not said (the
  app's own safety copy, N1, runs before an update first opens the data).
- Latest container backup on the Mac: `~/WorkoutTracker-Backups/2026-10-13-testflight/` (31 workouts, 411 sets).
  Nothing newer is recorded.

## Server

- https://stacked-server.stacked-server.workers.dev, version `48018d36` (2026-12-04, from `e6baf839`, the newest commit
  under `server/src`); migrations to 0009; privacy page effective November 15, 2026 (checked live 2026-12-20).
- **Database exports on this Mac: none.** The five past their 30 days were deleted 2026-12-20 on the user's go (D61):
  `2026-10-15-rehearsal`, `2026-10-15-pre-08-deploy`, `2026-10-17-pre-15-migration`, `2026-11-11-release-r`,
  `2026-11-12-n14-ai-goals`. They were 8–36 days late. A new export gets its delete-by date **in this section**, and a
  session that finds one past its date raises it first.
- No feedback downloads kept (`server/.feedback` is empty); while one exists, `node scripts/feedback.mjs prune` at least
  every 15 days. Workers Free stays until a CPU-limit failure is seen (server/README).

## Checkouts and simulators

- Home checkout `~/orca/projects/Health App`: clean `main`. Archive checkout `~/orca/workspaces/Health App/release-build`:
  detached at `6534e3ae`. Parked: `~/orca/workspaces/Health App/public-beta` (`ericlee4992/beta-18-exercise-media`,
  exercise media, ticket 18 — keep).
- Simulators, all unavailable until a runtime is installed (above): **WT-Floodlight** `9E822EF6-DC67-4958-AEA2-D53D2D36D674`
  (the author's runs), **WT-iPhone27** `47D21838-69A6-4BCB-AE90-B0D9C0AAA70B`, **WT-Redesign-2**
  `EB4328A1-87BD-4850-A3B2-A6E604701F1C` (the reviewer's), **WT-Onboarding** `2CEC4AD8-F702-421F-B3B2-D68C302A3453`
  (sample data only), **WT-Backup-01** `A3D88C6F-6426-427A-9A0E-CF11A93798B1` (Gate S round trips; erase after every use).
  New ones mean new IDs in `scripts/prepare-test-simulator.sh`, `scripts/explore.sh`, DEVELOPMENT and the
  `review-round` skill.
- Branches deliberately not in `main`: `ericlee4992/beta-18-exercise-media` and `ericlee4992/beta-22-wip` (ask before
  deleting the second), `ericlee4992/UI_design` and `ericlee4992/redesign-visual-proposal` (prototypes),
  `ui-redesign-16-active-workout` (a docs note), origin's `cardio-design-prototype`, `finish-summary-second-pass` and
  `review-cardio-implementation` (September records), and local-only record branches (`review-*`, `cardio-api-research`,
  `ai-template-followup-review`, `redesign-prototype`; not on origin). Nothing else is unmerged.

## Still open

- **Phone checks, flaky tests, follow-ups and notes for the guides:** [deferred work](../work-record/deferred-work.md),
  which took over every open item from the old STATE.
- **Product ideas:** [what other apps lack](../work-record/research/2026-11-13-competitor-gaps.md) — still unbuilt from
  its first proposals: the oil-or-sauce question after a meal photo, the "It's taken" swap, a beginner machine card.
- **After the beta:** [App Store launch](../work-record/public-beta/issues/09-app-store-launch.md) and
  [marketing website](../work-record/public-beta/issues/12-marketing-website.md) (a domain also allows Google's branding
  check).
- **Own models:** a separate private repo, `github.com/ericlee4992/stacked-ml` (`~/orca/projects/stacked-ml`), set up on
  the user's Windows laptop; its docs/STATE.md "For the app repo" lists anything needed here.
- **For the user to decide, not blocking:** the 10 project skill copies that differ from the `mattpocock-skills`
  plugin's, and the user-level `orchestration` skill's
  reviewer rule against this project's one Codex session (agent-skills 04); the new strings and own decisions listed in the tickets named in deferred work.
