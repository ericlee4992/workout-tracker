# Release review — Stacked 0.2.0 (19)

Reviewed 2026-11-29 by Codex. Branch `ericlee4992/release-0.2.0-19`, HEAD
`4918d727574cf9231800525e65f9f34677c00cc9`; working tree clean at review start.
Release diff: `e5256a99..4918d727`. Contents since build 18: `a5534e4a..e5256a99`.
Followed the supplied brief and the user's explicit exception: **build, do not rerun tests**.
Only this report was changed in the repository.

## Findings

No P0–P3 findings requiring changes.

## Release checks

1. **Diff and versions:** the release diff contains exactly `project.pbxproj`, the build-19 release record and its
   review brief. All ten `CURRENT_PROJECT_VERSION` values change 18 → 19; all ten `MARKETING_VERSION` values remain
   `0.2.0`. The independently built app and its embedded widget both report **0.2.0 (19)**.
2. **Contents:** all 19 changed app files and eight server files are accounted for by tester-feedback 03, 04 and 05
   in the release record. Read their tickets and clear review reports (`03b`, `04`, `05`), and inspected the app
   source diff. The record's app file list matches. Widget, Watch and Config have no content changes since build 18.
3. **Stored format and first launch:** the approved fingerprint changes from
   `016aa14c5d14bc707a3b7019c7c692484efd1560fd9889908774c9a8bd53c06b` to
   `802d4257d0b153e813d31eb79556246bb6b0c963cadc008c75ec5a0277a66854`.
   The additive model is `MachineExerciseLink`, with an optional machine relationship and machine-owned cascade
   links; it is registered in `WorkoutTrackerStore.modelTypes`. Inspected all changed domain code for launch-time
   writes: the extra sample exercises require the existing test-fixture flags; link creation/removal is driven by
   user actions; export v16 reads the additional rows; the shared food liveness check preserves its prior semantics.
   No additional production first-launch row/preference rewrite was introduced. App startup, catalog reconciliation
   and the safety-copy implementation are unchanged. The migration tests check the build-18 fixture fingerprint,
   safety-copy detection, representative entity counts and persistence of a new link; they do not compare every
   stored field.
4. **Gate S:** correct. The recorded installed build is 17 (`8812bfda`), with the same format as build 18. Build 19
   crosses tester-feedback 04's format change. DEVELOPMENT therefore requires Gate S **before the phone installs
   build 19**. Existing N1 safety-copy detection covers a model-metadata mismatch; this review did not perform Gate S.
5. **Server:** no deploy is needed for these changes. The only `server/src` diff is a comment in `pages.ts`; Worker
   configuration is unchanged. Remaining server edits are Mac feedback scripts, their tests, package test commands
   and README. No deployed Worker behavior changes.
6. **Release note:** the bounded crash claim matches the card's liveness guard before reading the deleted entry,
   including its planned reps, and the corresponding workout-screen guards. D93's exact-name Use action links the
   existing exercise; cable-station additions are offered across eligible cable stations. The note does not promise
   duplicate creation or merged per-machine history. `WhatsNew.swift` is byte-for-byte unchanged since build 18.
7. **Records:** no credentials, tester identifiers, private feedback attachments or personal health data found in
   the new release records. The secret scan is clean; relative Markdown links resolve.

## Independent verification

- `scripts/prepare-test-simulator.sh EB4328A1-87BD-4850-A3B2-A6E604701F1C`: exit **0**;
  WT-Redesign-2 only.
- `xcodebuild build -project WorkoutTracker.xcodeproj -scheme WorkoutTracker -destination
  'platform=iOS Simulator,id=EB4328A1-87BD-4850-A3B2-A6E604701F1C' -derivedDataPath /tmp/wt-r19-codex`:
  exit **0**, **BUILD SUCCEEDED**. Log `/tmp/wt-r19-codex-build.log`; exit file
  `/tmp/wt-r19-codex-build.exit`.
- Python/plistlib assertions on the built app's `Info.plist` and
  `WorkoutTracker.app/PlugIns/WorkoutTrackerWidget.appex/Info.plist`: exit **0**, both **0.2.0 (19)**.
  Product root: `/tmp/wt-r19-codex/Build/Products/Debug-iphonesimulator/`.
- Source version-count, unchanged-file, release-inventory and relative-link assertions: exit **0**.
- `git diff --check e5256a99..4918d727`: exit **0**.
- `scripts/check-secrets.sh --all`: exit **0**, clean.

The successful build still emits warnings in pre-existing code: Text concatenation in the widget, deprecated
window initialization, concurrency/import diagnostics and unused results. These are outside this release diff;
modernization was not made a release finding.

## Existing test evidence inspected

**No Unit, UI or server tests were rerun, per the user.**

- The requested local merged-code artifact is **absent**:
  `/Users/ericlee06/.paseo/worktrees/1qmeipq9/set-complete-crash/build/results/tf05-merged-unit.xcresult`.
  `xcresulttool get test-results summary` returned exit **64**, file/directory not found. The ticket records
  1370/1370, exit 0, on `33de3f7e`; that local artifact could not be independently inspected.
- `git diff --name-status 33de3f7e..e5256a99` shows only STATE and ticket-05 documentation changes, supporting the
  record's same-app-code claim.
- `gh run view 46242096427 --json ...` and `--log`: exit **0**. [Tests](https://github.com/ericlee4992/workout-tracker/actions/runs/46242096427)
  completed successfully on `e5256a995424d07cf005f1d0838bbecdb3bf4191`. The actual log reports **1370 tests in
  143 suites passed**, followed by **TEST SUCCEEDED**. Local log: `/tmp/wt-r19-ci-tests.log`.
- `gh run view 46242096384 --json ...` and `--log`: exit **0**. [Server](https://github.com/ericlee4992/workout-tracker/actions/runs/46242096384)
  completed successfully on the same SHA, including typecheck and secret checks. Actual log: **10/10 Vitest files,
  341/341 tests**, Node **21/21**, zero failures. Local log: `/tmp/wt-r19-ci-server.log`.

**Verified:** independent simulator build and app/widget versions; release scope, content inventory, format/Gate S
statement, no-deploy and no-What's-New claims; clean secret/whitespace checks; successful CI logs on the same app code.

**Not verified:** local merged-unit xcresult (missing); new test runs (explicitly skipped); archive, signing for
TestFlight, upload, Apple account, phone install/Gate S, live CloudKit or a new runtime UI pass. No phone, backup,
deployment, upload, desktop, commit, merge or push action was performed.

**Known flaky:** no tests ran in this review. Prior ticket evidence records the cold-launch MachineLink UI wait and
three workout/My settings UI failures under parallel load that passed on rerun; the inspected CI runs passed.

Verdict: clear
