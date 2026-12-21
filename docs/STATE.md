# Current project state

Updated **2026-12-21: Scan Machine no longer has a permission page (D105, [scan-no-consent 01](../work-record/scan-no-consent/issues/01-remove-scan-permission-page.md); merged, in no build yet, its privacy-page words not deployed). The six overnight machine updates are all merged, in no build yet: 01–05 on (05 changes the
stored format and the privacy page's source, not deployed), 06 built but OFF until the user measures it with gym photos,
approves its words and deploys the server; the phone has 0.2.0 (23) installed; agent work is back on Orca; the docs were brought in line with
the app ([docs-review 01](../work-record/docs-review/issues/01-docs-match-the-app.md)).** The state before this rewrite
is kept byte for byte: [STATE 2026-12-20](archive/STATE-2026-12-20-before-docs-consistency.md). Verify Git on resume.

## RESUME HERE (2026-12-21)

- **Done: [scan-no-consent 01](../work-record/scan-no-consent/issues/01-remove-scan-permission-page.md)** (D105, the
  user's option 1): Scan Machine goes straight to sign-in or the camera from every entry point; the routine planner's
  switch is unchanged. Codex round 2 clear; in `main`, in no build yet. **For the user:** the privacy page's new words
  (`server/src/pages.ts`: a scan sends its photo with no prompt; only the template builder asks) wait for approval and
  a deploy, together with 05's, **before** a build with D105 reaches testers. If Apple's review flags Guideline 5.1.2(i),
  the fallback is one line on the camera page ([deferred work](../work-record/deferred-work.md)). Worktree
  `~/orca/workspaces/Health App/scan-no-consent` can be removed from the home checkout.
- **Shipped: [0.2.0 (23)](../work-record/release/0.2.0-build-23.md)** — uploaded 2026-12-05 from `main` `6534e3ae`
  (My Settings removed, D97; one-exercise machines read exercise first, D98). **Installed on the user's phone** (the
  user, 2026-12-20). App code on `main` since then: machine updates 01–06 (06 off) and scan-no-consent 01 (D105). Next build number: **24**. **`main` changes the
  stored format** (05: `7084bb11…` → `3ce4f926…`).
- **Done overnight: [machine updates](../work-record/machine-updates/spec.md)** — the user's six requests of 2026-12-20, tickets 01–06 in
  order, one session each, built overnight on the user's go. **Merged, in no build yet: [01](../work-record/machine-updates/issues/01-quick-fixes.md)** (D99: Machines tab first, Add Machine… on top, the scanned
  photo is what the camera showed) **, [02](../work-record/machine-updates/issues/02-fold-at-start.md)** (D100: a workout opens on one card, finishing one opens the next) **, [03](../work-record/machine-updates/issues/03-cleaner-pages.md)** (D101: the scan's result and New Machine redrawn — plain rows, smaller text, the category as five buttons) **, [04](../work-record/machine-updates/issues/04-machine-list.md)** (D102: every machine list by body part, with search) **and [05](../work-record/machine-updates/issues/05-machine-photos.md)** (D103: a scanned machine keeps a small photo on the phone — a stored-format change; the privacy page's new words are in `server/src/pages.ts`, not deployed) **and [06](../work-record/machine-updates/issues/06-recognise-machine.md)** (D104: a scan recognises a machine the gym has and logs it when both the AI and the phone's own reading are sure — **built, merged and OFF** (`MachineRecognition.isOn = false`); next for the user: [measure with gym photos](../work-record/machine-updates/measure-06.md), approve the privacy words (D105 removed its consent page), deploy, turn on). **[Morning report](../work-record/machine-updates/report-2026-12-20.md)**: what was built, decisions, roadblocks, the workflow
  check and what is left for the user; details in the [overnight log](../work-record/machine-updates/overnight.md). The worktree was removed after the run (branches kept).
- **This Mac can test again** (2026-12-20): Xcode 27.3 had removed every simulator runtime; iOS 27.3 is installed and the
  five test simulators were upgraded in place, IDs unchanged. Unit plan with ticket 06's final code: 1578/1578, exit 0
  (`/tmp/machine-updates/runs/t06-scope-unit.xcresult`); its UI scope 97/98 + 40/40. One UI test,
  `testMachinePageExerciseRowOpensTheExercise`, fails on build 23's code too (a possible hang, [deferred work](../work-record/deferred-work.md)).
- **Waiting on the user (build 23):** when wanted, **Friends** → Builds → + → 23 with the What to Test note in the release
  record (outside testers had build 20 when last recorded, 2026-11-30; builds 21 and 22 were never given to a group).

## Phone facts

- iPhone 15 Pro Max, iOS 27.2.1 (2026-12-03), UDID `00008130-001E10C01E62001C`, bundle `com.ericlee4992.workouttracker`.
- **Installed: TestFlight 0.2.0 (23)**, commit `6534e3ae`, stored format `7084bb11…`
  (`StoreFormatGuardTests.build23Fingerprint`; `approvedFingerprint` is now 05's `3ce4f926…`). **This is the baseline for the next release's Gate S question:** Gate S
  is needed only if a build changes the stored format from `7084bb11…` or rewrites stored rows or preferences on first
  launch — **the next build does** (machine updates 05: `3ce4f926…`, additive, and a launch sweep that deletes only emptied
  machine-photo rows; the user waived the backup for the overnight build work, not for installing). It came from build 20 (`7dc623f3`, `802d4257…`); the user backed up before
  installing 23 (said 2026-12-20; how and where was not). Whether one was taken before build 20 was never said.
- Latest backup of the app's data with a recorded place on this Mac: `~/WorkoutTracker-Backups/2026-10-13-testflight/`
  (the app's container, 31 workouts, 411 sets). The later ones the user reported (before builds 17 and 23) have no
  recorded location.

## Server

- https://stacked-server.stacked-server.workers.dev, version `48018d36` (2026-12-04, from `e6baf839`); **`server/src` is ahead
  of it:** machine updates 06 added the scan's optional machine list (D104; harmless to older apps, needed before
  recognition is turned on); 05 changed the privacy page's words (machine photos) and scan-no-consent 01 (D105: the scan asks no permission), not deployed — the user approves them, sets
  `POLICY_EFFECTIVE_DATE` and deploys; migrations to 0009; privacy page effective November 15, 2026 (checked live 2026-12-20).
- **Database exports on this Mac: none.** The five past their 30 days were deleted 2026-12-20 on the user's go (D61):
  `2026-10-15-rehearsal`, `2026-10-15-pre-08-deploy`, `2026-10-17-pre-15-migration`, `2026-11-11-release-r`,
  `2026-11-12-n14-ai-goals`. They were 8–36 days late. A new export gets its delete-by date **in this section**, and a
  session that finds one past its date raises it first.
- No feedback downloads kept (`server/.feedback` is empty); while one exists, `node scripts/feedback.mjs prune` at least
  every 15 days. Workers Free stays until a CPU-limit failure is seen (server/README).

## Checkouts and simulators

- Home checkout `~/orca/projects/Health App`: clean `main`. Archive checkout `~/orca/workspaces/Health App/release-build`:
  detached at `6534e3ae`. Parked: `~/orca/workspaces/Health App/public-beta` (`ericlee4992/beta-18-exercise-media`,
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
