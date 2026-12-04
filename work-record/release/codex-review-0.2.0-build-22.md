# Release review — Stacked 0.2.0 (22)

Reviewed `ericlee4992/release-0.2.0-22` at `94f4cedec7c387c7765213702cda3016186c363a`, following the release brief and step 6 of the TestFlight release skill. The checkout was clean at that commit. Independent compilation/testing uses an unmodified archive at `/tmp/wt-r22-review-94f4cede` and fresh release-review derived data `/tmp/wt-r22-codex`; it does not reuse the previous review's fault-injection binary. Only this report is changed in the repository.

## Findings

No findings.

## Release checks

- **Versions:** parsed the project configuration and checked all five targets × Debug/Release: app, widget, watch, unit tests and UI tests all specify `MARKETING_VERSION = 0.2.0` and `CURRENT_PROJECT_VERSION = 22` (ten of each). After the independent build, both `WorkoutTracker.app/Info.plist` and its embedded `PlugIns/WorkoutTrackerWidget.appex/Info.plist` report `CFBundleShortVersionString = 0.2.0` and `CFBundleVersion = 22`; assertions passed, exit 0.
- **Release diff:** `2e176ec4..94f4cede` contains only the ten `21 → 22` project settings, `0.2.0-build-22.md`, and this review's brief.
- **Contents:** the 24 app/server files changed since shipped build 21 (`4409b73c..2e176ec4`) match scan-unknown-machine 01's recorded scope. The app, widget, watch, Config, server and both test source trees at this release tip are identical to the independently cleared code tip `6db4b068` (`git diff --exit-code`, exit 0). The release includes all three fixes cleared in `work-record/scan-unknown-machine/codex-review-01b.md`.
- **Format and Gate S:** build 20 (`7dc623f3`, the phone baseline in STATE) and build 21 have fingerprint `802d4257d0b153e813d31eb79556246bb6b0c963cadc008c75ec5a0277a66854`; this build has `a9e7564439424e33f9a4bf97d3be9082298b5e13f8f37786037db97d9bfb0b0d`. The new optional `MachineInstance.equipmentType` is the additive format change. **Gate S is required before the phone installs build 22.** The existing StoreGate/N1 path attempts the safety copy before opening an incompatible store. Launch preparation, catalog seeding/resources and Config are unchanged since both build 20 and build 21; no additional application-driven row or preference rewrite is introduced. This does not mean that the store format itself remains unchanged.
- **Server:** the entire `server/` tree is identical to deployment-source commit `e6baf839` (exit 0). Read-only `wrangler deployments list --name stacked-server` reports the latest deployment at `2026-12-04T17:22:54.301Z`, serving **100%** version `48018d36-2ffd-4141-856f-96aecf0dc98a`, matching the record. The production `/v1/health` endpoint returned HTTP 200 and `{"ok":true}`. No deployment was performed.
- **Release wording:** the short What to Test note describes the implemented scan/manual creation flow and existing feedback entry point. No new What's New entry was added: `WorkoutTracker/Domain/WhatsNew.swift` is unchanged since build 21, consistent with the recorded user choice.
- **CI:** independently read GitHub Tests run [47410819424](https://github.com/ericlee4992/workout-tracker/actions/runs/47410819424): completed, success, SHA `2e176ec421ce3be186e2af3742d9282622abd600`. The release changes only its build number and records after that app code.

## Verification

Prepared WT-Redesign-2 (`EB4328A1-87BD-4850-A3B2-A6E604701F1C`) with `scripts/prepare-test-simulator.sh`, exit 0. The build and tests use the pinned archive, `-derivedDataPath /tmp/wt-r22-codex`, and the Unit plan.

- Release-only whitespace check: `git diff --check 2e176ec4 94f4cede` — exit 0.
- Additional whole-since-build-21 whitespace check: `git diff --check 4409b73c 94f4cede` — exit 2, solely for an extra blank line at EOF in the already-existing build-21 release record (`work-record/release/0.2.0-build-21.md:62`). That file is not changed by this release branch; this is not a release finding.
- Inspected the author's `build/r22-unit.xcresult`: 1433/1433 passed, no failures/skips. Independent result below is separate from that evidence.

Independent commands:

- `xcodebuild -project WorkoutTracker.xcodeproj -scheme WorkoutTracker -sdk iphonesimulator -configuration Debug -destination 'platform=iOS Simulator,id=EB4328A1-87BD-4850-A3B2-A6E604701F1C' -derivedDataPath /tmp/wt-r22-codex -testPlan Unit build-for-testing` — **passed, exit 0**; `/tmp/wt-r22-codex-build.log`, `/tmp/wt-r22-codex-build.exit`.
- `xcodebuild test-without-building -project WorkoutTracker.xcodeproj -scheme WorkoutTracker -testPlan Unit -destination 'platform=iOS Simulator,id=EB4328A1-87BD-4850-A3B2-A6E604701F1C' -derivedDataPath /tmp/wt-r22-codex -parallel-testing-enabled NO -resultBundlePath /tmp/wt-r22-codex-unit.xcresult` — **1433/1433 passed, zero failed/skipped, exit 0**; `/tmp/wt-r22-codex-unit.log`, `/tmp/wt-r22-codex-unit.exit`. Counts and failures read with `xcresulttool get test-results summary`.
- Version/configuration assertions, cleared-code equality, deployed-source equality, read-only deployment listing, health request and GitHub run inspection — **exit 0**.

Verified: fresh pinned build — exit 0; app/widget 0.2.0 (22); Unit — 1433/1433, exit 0, `/tmp/wt-r22-codex-unit.xcresult`; release diff, contents, format/Gate S, deployed version, note/What's New and CI as recorded above.

Not verified: signed Release archive, signing/export/upload, physical phone or watch installation, and a live signed-in scan. UI tests were not repeated on the release branch because its product code is identical to the cleared feature tip and no What's New was added; that feature review's 10 ordinary UI tests and four failure-injection checks remain separate evidence. No phone, Apple-account, personal-backup, deployment, upload or desktop-control actions were performed.

Known flaky: none observed in this release-review run.

Verdict: clear
