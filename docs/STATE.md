# Current project state

Updated **2026-12-25: TestFlight [0.2.0 (25)](../work-record/release/0.2.0-build-25.md) was uploaded** at 03:33 PST from `main` `0fca534d` (gym logging 01–03, weight precision
01), for the **Developer group only**. It is on the user's phone (the user, the same day).
The state before the 2026-12-20 rewrite is kept byte for byte:
[STATE 2026-12-20](archive/STATE-2026-12-20-before-docs-consistency.md); the one before release 25 shortened it: [STATE 2026-12-24](archive/STATE-2026-12-24-before-release-25.md).
Verify Git on resume.

## RESUME HERE (2026-12-25)

- **Shipped: [0.2.0 (25)](../work-record/release/0.2.0-build-25.md)**, archive `/tmp/stacked-release-0.2.0-25/Stacked-0.2.0-25-0fca534d.xcarchive`; Codex release review clear in round 3; no
  What's New; server already current. **Stored format changes** (`3ce4f926…` → `9ff1c53b…`). **Gate S: needed and skipped by the user** (2026-12-24). Next build number: **26**.
  GitHub Tests on the shipped code: success (51781052445 on `ac60d2ad`, attempt 2; two earlier runs failed on stubbed account requests that outlast 30 s on a slow runner,
  [deferred work](../work-record/deferred-work.md)). **After-upload check done:** sync check clean, Fable cross-check clear in round 3. No task is running.
- **Waiting on the user (build 25, installed 2026-12-25):** at the gym, scan machines the gym already has and note which
  machines **logged**, which **asked** and which were **wrong**. **Friends do not get a build until the user says recognition works at the gym.**
- **Open, best before Friends get a build: [refused saves 01](../work-record/refused-saves/issues/01-a-refused-save-changes-nothing.md)** — when the phone refuses a save, a
  later one can still write that change. Older than gym logging, app-wide, not started; the user chose to release 25 without it (2026-12-24).
- **Open too, before Friends: [gym logging 04](../work-record/gym-logging/issues/04-workout-open-across-the-update.md)** — a workout left unfinished across the update to 25 can still offer old
  numbers on a plate-loaded machine, and old reps can stay in a new workout when a machine is made Plate-loaded during it (the release review; the user, told of both,
  2026-12-25: "Release now, fix later", "Still release now"). Whether a workout was open when 25 was installed is not known.
- **iOS before 27.3 behaves differently, and only 27.3 is installed here:** GitHub's run on `main` found a fault in gym logging 02 that no local run could (its ticket,
  *GitHub's run*); fixed and merged. Never `rollback()` a new row that is linked to others.
- **Documentation corrections done** ([docs-review 03](../work-record/docs-review/issues/03-corrections.md), Codex clear in round 3). New places: review
  files are in each feature's `reviews/` folder; the Floodlight pictures are under the tag `design/floodlight-reference-2026-12-21`.
- **Ready to start, the user's call:** [export dates](../work-record/tool-fixes/issues/01-export-comparison-dates.md), [secret scanner](../work-record/tool-fixes/issues/02-secret-scanner-food-keys.md).
- **Friends (outside testers)** last had build 20 (2026-11-30); 21–25 were never given to them. The next build they get deletes their My Settings
  notes (D97), and Apple's review may flag Guideline 5.1.2(i) (D105; the fallback is in [deferred work](../work-record/deferred-work.md)).
- **Phone checks** for builds 24 (machine updates 01–05) and 25 are open in [deferred work](../work-record/deferred-work.md); build 24's [spec](../work-record/machine-updates/spec.md) and
  [morning report](../work-record/machine-updates/report-2026-12-20.md) say what that one changed.

## Phone facts

- iPhone 15 Pro Max, iOS 27.2.1 (2026-12-03), hardware ID in `~/.config/workouttracker/phone.env` on this Mac (taken out of the current
  records; old archive files still have it), bundle `com.ericlee4992.workouttracker`.
- **Installed: TestFlight 0.2.0 (25)** (the user, 2026-12-25: "it's on my phone"), commit `0fca534d`, stored format `9ff1c53b…`
  (`StoreFormatGuardTests.approvedFingerprint` until the format changes again): the next release's Gate S baseline. Installed over 24 (`8889ed13`, `3ce4f926…`) with Gate S
  skipped by the user (2026-12-24: "Skip the backup"); N1's safety copy runs on the first open and is lost if the app is deleted. The user backed up before installing 23 (said
  2026-12-20; how and where was not).
- Latest backup of the app's data with a recorded place on this Mac: `~/WorkoutTracker-Backups/2026-10-13-testflight/`
  (the app's container; its counts matched the phone's). The later ones the user reported (before builds 17 and 23) have no
  recorded location.

## Server

- https://stacked-server.stacked-server.workers.dev, version `2d6b03af` (deployed 2026-12-23 from `a895aae1`): the machine
  list's privacy words (D104, D106), effective **December 23, 2026** (approved by the user, checked live the same day), on top of 05's
  and D105's. It takes the scan's optional machine list; build 25 is the first app that sends one. Migrations to 0009.
- **Database exports on this Mac: none.** The five past their 30 days were deleted 2026-12-20 on the user's go (D61):
  `2026-10-15-rehearsal`, `2026-10-15-pre-08-deploy`, `2026-10-17-pre-15-migration`, `2026-11-11-release-r`,
  `2026-11-12-n14-ai-goals`. They were 8–36 days late. A new export gets its delete-by date **in this section**, and a
  session that finds one past its date raises it first.
- No feedback downloads kept (`server/.feedback` is empty); while one exists, `node scripts/feedback.mjs prune` at least
  every 15 days. Workers Free stays until a CPU-limit failure is seen (server/README).

## Checkouts and simulators

- Home checkout `~/orca/projects/Health App`: clean `main`. Archive checkout `~/orca/workspaces/Health App/release-build`:
  detached at `0fca534d` (build 25). Release worktree `~/orca/workspaces/Health App/release-0.2.0-25`
  (`ericlee4992/release-0.2.0-25`): remove it from another checkout once build 25's checks are clear. `~/orca/workspaces/Health App/gym-logging`
  (`ericlee4992/gym-03-plates-per-side`, merged): can be removed. Parked: `~/orca/workspaces/Health App/public-beta` (`ericlee4992/beta-18-exercise-media`,
  exercise media, ticket 18 — keep; what it waits for is in [deferred work](../work-record/deferred-work.md)).
  The Paseo worktrees were removed 2026-12-20 (branches kept). Paseo's own workspace list was not checked: it is not
  running.
- Simulators, all on iOS 27.3: **WT-Floodlight** `9E822EF6-DC67-4958-AEA2-D53D2D36D674`
  (the author's runs), **WT-iPhone27** `47D21838-69A6-4BCB-AE90-B0D9C0AAA70B`, **WT-Redesign-2**
  `EB4328A1-87BD-4850-A3B2-A6E604701F1C` (the reviewer's), **WT-Onboarding** `2CEC4AD8-F702-421F-B3B2-D68C302A3453`
  (sample data only), **WT-Backup-01** `A3D88C6F-6426-427A-9A0E-CF11A93798B1` (Gate S round trips; erase after every use).
  The iOS 26.5 ones (WT-iPhone, WT-iPhone15ProMax) have no runtime, so nothing checks the app below iOS 27 locally.
- Branches deliberately not in `main`: `ericlee4992/beta-18-exercise-media` and `ericlee4992/beta-22-wip` (ask before
  deleting the second), `ericlee4992/UI_design` and `ericlee4992/redesign-visual-proposal` (prototypes),
  `ui-redesign-16-active-workout` (a docs note), origin's `cardio-design-prototype`, `finish-summary-second-pass` and
  `review-cardio-implementation` (September records), and local-only record branches (`review-*`, `cardio-api-research`,
  `ai-template-followup-review`, `redesign-prototype`; not on origin). Besides these, only a ticket's own active branch is unmerged.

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
