# Current project state

Updated **2026-12-24: [gym logging 02](../work-record/gym-logging/issues/02-grey-prefill.md), last time's numbers in grey, is Codex clear in round 5 and
merged to `main` with weight precision 01, but **GitHub's Tests run on `main` is red**: a real fault, fixed on the branch, in Codex round 6; [03, plates per side](../work-record/gym-logging/issues/03-plates-per-side.md), waits.
02 changes the stored format (the user's go), so the next release needs Gate S.** TestFlight
[0.2.0 (24)](../work-record/release/0.2.0-build-24.md) was uploaded 2026-12-21 from `main` `8889ed13` (server then `debd2262`), with recognition OFF.
The state before the 2026-12-20 rewrite is kept byte for byte:
[STATE 2026-12-20](archive/STATE-2026-12-20-before-docs-consistency.md). Verify Git on resume.

## RESUME HERE (2026-12-24)

- **Open: `main` is red on GitHub** (runs 51596005428, 51599069938): before iOS 27.3 a refused Add Set made the card lose its workout, in memory only.
  Fixed on `ericlee4992/gym-02-grey-prefill` (`9cc55d43`; green on GitHub's 27.0–27.2), Codex round 6 under way. Then merge, and 03. The 02 ticket, *GitHub's run*.
- **Now: [gym logging](../work-record/gym-logging/spec.md)**, worktree `~/orca/workspaces/Health App/gym-logging`, three tickets in
  order: 01 recognition on, **done** (in no released build yet); **02 grey prefill, done** and merged 2026-12-24, with [weights saved
  unchanged](../work-record/weight-precision/issues/01-keep-unedited-weights.md); **03 plates per side: after the red run is settled**, on `ericlee4992/gym-03-plates-per-side` from `origin/main`.
  **Build 25 goes to the Developer group only** until the user says recognition works at the gym.
- **The next release (25) needs Gate S:** 02 adds two fields to each set (`3ce4f926…` → `3720bc50…`, additive; the user, 2026-12-24: "Yes, store it"),
  and 03 probably one more. The user was told they will be asked about a phone backup before build 25: ask, do not assume the earlier skip.

- **Documentation corrections done** ([docs-review 03](../work-record/docs-review/issues/03-corrections.md), Codex clear in round 3). New places: review
  files are in each feature's `reviews/` folder; the Floodlight pictures are under the tag `design/floodlight-reference-2026-12-21`.
- **Ready to start, the user's call:** [export dates](../work-record/tool-fixes/issues/01-export-comparison-dates.md), [secret scanner](../work-record/tool-fixes/issues/02-secret-scanner-food-keys.md).
- **Shipped: [0.2.0 (24)](../work-record/release/0.2.0-build-24.md)** — uploaded 2026-12-21 11:50 PST from `main`
  `8889ed13` (archive `/tmp/stacked-release-0.2.0-24/Stacked-0.2.0-24-8889ed13.xcarchive`), the first upload with the
  App Store Connect API key; Codex release review clear in round 2; no What's New. **Stored format changes**
  (`7084bb11…` → `3ce4f926…`, 05's machine photos, plus a launch sweep of emptied photo rows). **Gate S: needed for
  the phone (on 23) and skipped by the user** ("Skip it — rely on the app's own safety copy", 2026-12-21).
  Next build number: **25**. **After-upload check done:** sync check clean, Fable cross-check clear in round 2,
  GitHub Tests 50886623099 green on `9300e926`.
- **Waiting on the user (build 24):** after Apple's processing (10–30 min), **Developer** → Builds → + → 24 → Add,
  then install and try the machine changes (the record's *Next*). **Friends** when wanted: Builds → + → 24 → Next →
  the What to Test note in the record → Submit for Review. Friends last had build 20 (2026-11-30); 21–23 were never
  given to them, so 24 also deletes their My Settings notes (D97), which the record states. If Beta App Review flags
  Guideline 5.1.2(i) (D105), the fallback is one line on the camera page ([deferred work](../work-record/deferred-work.md)).
- **In build 24: [machine updates](../work-record/machine-updates/spec.md)** — the user's six requests of 2026-12-20, built
  overnight: [01](../work-record/machine-updates/issues/01-quick-fixes.md) (D99: Machines tab first, Add Machine… on top, the
  scanned photo is what the camera showed), [02](../work-record/machine-updates/issues/02-fold-at-start.md) (D100: a workout
  opens on one card, finishing one opens the next), [03](../work-record/machine-updates/issues/03-cleaner-pages.md) (D101:
  the scan's result and New Machine redrawn), [04](../work-record/machine-updates/issues/04-machine-list.md) (D102: machine
  lists by body part, with search), [05](../work-record/machine-updates/issues/05-machine-photos.md) (D103: a scanned machine
  keeps a small photo), and [scan-no-consent 01](../work-record/scan-no-consent/issues/01-remove-scan-permission-page.md)
  (D105). **[06](../work-record/machine-updates/issues/06-recognise-machine.md)** (D104: a scan recognises a machine the gym has)
  is in the build but **OFF** (`MachineRecognition.isOn = false`); the user chose to turn it on without the photo test
  (gym logging 01). [Morning report](../work-record/machine-updates/report-2026-12-20.md);
  [overnight log](../work-record/machine-updates/overnight.md). Phone checks for 01–05 are open in their tickets.
- **Previous: [0.2.0 (23)](../work-record/release/0.2.0-build-23.md)** — uploaded 2026-12-05 from `6534e3ae`; installed
  on the user's phone (the user, 2026-12-20); never given to Friends (build 24 replaces that step).
- **This Mac can test again** (2026-12-20): Xcode 27.3 had removed every simulator runtime; iOS 27.3 is installed and the
  five test simulators were upgraded in place, IDs unchanged. Release 24's Unit plan: 1578/1578, exit 0
  (`/tmp/wt-rel24-unit.xcresult`). One UI test, `testMachinePageExerciseRowOpensTheExercise`, fails on build 23's code
  too (a possible hang, [deferred work](../work-record/deferred-work.md)).

## Phone facts

- iPhone 15 Pro Max, iOS 27.2.1 (2026-12-03), hardware ID in `~/.config/workouttracker/phone.env` on this Mac (taken out of the current
  records; old archive files still have it), bundle `com.ericlee4992.workouttracker`.
- **Installed: TestFlight 0.2.0 (23)**, commit `6534e3ae`, stored format `7084bb11…`
  (`StoreFormatGuardTests.build23Fingerprint`). **Build 24** (`8889ed13`, `3ce4f926…`, additive, plus a launch sweep
  that deletes only emptied machine-photo rows) **needs Gate S, and the user skipped it** for installing 24 (2026-12-21:
  "Skip it — rely on the app's own safety copy"; N1's copy runs on the first open). Once the user says 24 is installed,
  this line becomes 24 / `3ce4f926…`, the next release's Gate S baseline. Build 23 came from build 20 (`7dc623f3`,
  `802d4257…`); the user backed up before installing 23 (said 2026-12-20; how and where was not).
- Latest backup of the app's data with a recorded place on this Mac: `~/WorkoutTracker-Backups/2026-10-13-testflight/`
  (the app's container; its counts matched the phone's). The later ones the user reported (before builds 17 and 23) have no
  recorded location.

## Server

- https://stacked-server.stacked-server.workers.dev, version `2d6b03af` (deployed 2026-12-23 from `a895aae1`): the machine
  list's privacy words (D104, D106), effective **December 23, 2026** (approved by the user, checked live the same day), on top of 05's
  and D105's. It takes the scan's optional machine list; no released app sends one yet (build 25 will). Migrations to 0009.
- **Database exports on this Mac: none.** The five past their 30 days were deleted 2026-12-20 on the user's go (D61):
  `2026-10-15-rehearsal`, `2026-10-15-pre-08-deploy`, `2026-10-17-pre-15-migration`, `2026-11-11-release-r`,
  `2026-11-12-n14-ai-goals`. They were 8–36 days late. A new export gets its delete-by date **in this section**, and a
  session that finds one past its date raises it first.
- No feedback downloads kept (`server/.feedback` is empty); while one exists, `node scripts/feedback.mjs prune` at least
  every 15 days. Workers Free stays until a CPU-limit failure is seen (server/README).

## Checkouts and simulators

- Home checkout `~/orca/projects/Health App`: clean `main`. Archive checkout `~/orca/workspaces/Health App/release-build`:
  detached at `8889ed13` (build 24). Release worktree `~/orca/workspaces/Health App/release-0.2.0-24`
  (`ericlee4992/release-0.2.0-24`, merged): remove it from another checkout once build 24's checks are clear; the
  scan-no-consent worktree was removed 2026-12-21 (branch `ericlee4992/scan-no-consent` kept, merged). Parked: `~/orca/workspaces/Health App/public-beta` (`ericlee4992/beta-18-exercise-media`,
  exercise media, ticket 18 — keep; what it waits for is in [deferred work](../work-record/deferred-work.md)).
  Docs audit: `~/orca/workspaces/Health App/docs-audit` (`ericlee4992/docs-corrections`, merged): remove it once its session is closed.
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
