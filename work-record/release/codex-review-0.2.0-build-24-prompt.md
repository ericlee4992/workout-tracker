# Codex release review — Stacked 0.2.0 (24)

You are the independent reviewer (T6) of a TestFlight release. Repository:
`/Users/ericlee06/orca/workspaces/Health App/release-0.2.0-24`, branch `ericlee4992/release-0.2.0-24` at `4ebfd066`
(off `main` `48e36b27`). Last build: 0.2.0 (23) from `6534e3ae`. Claude prepared the release.

Read first: `AGENTS.md`; the release record `work-record/release/0.2.0-build-24.md`; the seven tickets it links
(machine updates 01–06, scan-no-consent 01) and your final reports on them (linked in the record); D99–D105 in
`docs/DECISIONS.md`; `docs/DEVELOPMENT.md` → "When a backup is required" (Gate S); `server/README.md` (deploy).

Check:
1. **The build number:** `CURRENT_PROJECT_VERSION` 24 and `MARKETING_VERSION` 0.2.0 in every target and setting
   (`WorkoutTracker.xcodeproj/project.pbxproj`), app and widget agreeing in a built product's Info.plist.
2. **The record against the diff:** `git diff 6534e3ae..HEAD -- WorkoutTracker WorkoutTrackerWidget WorkoutTrackerWatch
   Config server` — every app and server change belongs to a listed ticket, and each ticket ended with a clear
   verdict. The release branch itself (`git diff 48e36b27..HEAD`) changes only the build number,
   `POLICY_EFFECTIVE_DATE` and its comment, README's status line and records.
3. **Stored format and first launch:** `7084bb11…` → `3ce4f926…` (05's `MachinePhoto`); the launch sweep
   (`MachinePhotos.sweepEmptyOrphans` from `WorkoutTrackerApp.init`) deletes only rows with no machine and no bytes.
   Look for anything else since `6534e3ae` that rewrites stored rows or preferences on first launch (repairs,
   backfills, seeding, removed UserDefaults keys being deleted). The record says D105's keys stay unread, the folds
   and 06's notes are never stored — confirm.
4. **Gate S and testers:** the phone has build 23 (`7084bb11…`, STATE) → Gate S is needed; the user's recorded
   decision is to skip the backup. Outside testers jump 20 → 24 across three format changes (My Settings notes
   deleted, D97). Check the record states both correctly; the decisions themselves are the user's.
5. **Machine updates 06 is really off in this build:** `MachineRecognition.isOn = false`; with it off, no
   machine list goes in any scan request, no Scan Machine button beside Add Exercise or on Add Exercise → Machines,
   nothing logs itself (only `-machineRecognition` turns it on, a test argument). A path that sends the list or shows
   06's UI while off is a P1.
6. **Server and privacy page:** `server/src` since the deployed `48018d36` (from `e6baf839`): `ai.ts` without
   `machines` is byte for byte the old request; `pages.ts`'s words say exactly what build 24 does — a scanned
   machine's photo kept on the phone (D103), the scan asking no permission and only the routine planner's switch
   asking (D105), nothing about a machine list (off). The date is December 21, 2026 (the user approved it). No
   migration. The deploy happens after this review, from the merged commit, before the upload.
7. **The What to Test note** (verbatim in the record) must say nothing the build doesn't do. The user kept their
   wording knowingly: they were told the photo shows only for machines scanned from build 24 on and that the note
   omits D105, the search and the redrawn pages, and declined a revised note. Do not re-raise those points; report
   anything else in it that is untrue.

Run (by AGENTS.md's "What the reviewer reruns"; no UI tests — only the build number and records changed): build and
the Unit plan on WT-Redesign-2 (`EB4328A1-87BD-4850-A3B2-A6E604701F1C`), `-derivedDataPath /tmp/wt-rel24-codex`;
in `server/`: `npx tsc --noEmit` and `npx vitest run` (node_modules is installed).
Author's evidence: `/tmp/wt-rel24-unit.xcresult` (1578/1578, exit 0); `/tmp/stacked-release-0.2.0-24/server-vitest.log`
(365/365).

Rules: modify nothing but the report; no phone, Apple account, archive, upload, deploy, push or desktop control.

Write `work-record/release/codex-review-0.2.0-build-24.md`: numbered findings (P0–P3, file:line, scenario, fix), what
you ran with counts and exit codes, and the last line exactly `Verdict: clear` or `Verdict: not clear`.
