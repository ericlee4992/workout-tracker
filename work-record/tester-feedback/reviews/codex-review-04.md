# Tester feedback 04 — independent Codex review, round 1

Reviewed 2026-11-29. Claude implemented; Codex reviewed. Branch `ericlee4992/machine-link-exercise`.
Requested diff: `2c9024f2..4a5761ed`; tested checkout: `052fa654ec65cf3b6fbc4bc433f8a192279f8057`.
The later commits add the review brief and STATE handoff, without changing product or test code. Working tree was clean at the start.

## Findings

No confirmed P0–P3 defect found in the reviewed change.

## Review coverage

- Read the ticket, D7/D23/D24/D27/D28/D36/D91/D93, relevant SPEC and migration/verification procedures, and the SwiftUI/SwiftData skills. Traced the changed source and callers, including the template Machines picker.
- The stored change is additive: defaults on scalar properties, optional relationships, no uniqueness constraint, and machine-owned links cascade. Shared links have no machine; orphaned machine links do not become shared. Model correction changes station eligibility without rewriting a link's stored scope. No new production launch rewrite was introduced.
- Canonical selection is per exercise within the explicit scope, with deterministic timestamp/UUID ordering. Removal keeps a tombstone; re-add revives the canonical row. Reviewed local undo for failed adds/removals and exercise creation; it does not call context rollback or discard unrelated pending edits.
- New Exercise matches the normalized typed name and captures each exact Exercise in its button action, keeps Add disabled for taken names, and leaves plain creation callers without a machine unchanged. Multiple matching rows get separate buttons rather than a first-match selection.
- Workout/template machine selection, machine-page exercises/settings, exercise-page machines, and gym grouping consume offered IDs. Model correction and usual-preset selection retain the own-list semantics. AI inventory and AI machine resolution remain on the own list; this change does not introduce link data into AI prompts. The new sheet does fetch shared link rows while constructing its Use buttons; this is not a history fetch, and I found no demonstrated performance regression.
- Catalog reconciliation remains unchanged. Its new regression actually bumps catalog version and removes a catalog-owned link while checking that the user's separate link survives.
- Export v16 includes every stored link field, removed rows, counts, and the referenced exercise. Optional additions preserve v15 decoding. The migration tests verify the build-18 fingerprint, safety-copy detection, representative row counts after opening, and saving/re-reading a new link. This is not an exhaustive field-by-field comparison of the fixture.
- Inspected supplied default and AccessibilityL captures of Use, the machine list, and removal. Use wraps without truncation; added rows and removal scope are visible. The new transition honors Reduce Motion and failed writes have error presentation. README/SPEC/D93 match the implemented feature; Gate S remains required before phone installation.

## Independent verification

Simulator: WT-Redesign-2 `EB4328A1-87BD-4850-A3B2-A6E604701F1C`; derived data `/tmp/wt-tf04-codex`. Ran `scripts/prepare-test-simulator.sh` first. No phone, account, backup, deployment, or desktop action performed.

- `xcodebuild build`: exit **0**, `/tmp/tf04-codex-build.log`; status `/tmp/tf04-codex-build.status`.
- Unit plan, serial, the ten suites requested in the brief: **131/131 passed**, 0 failed/skipped, exit **0**. `/tmp/tf04-codex-unit.xcresult`, `/tmp/tf04-codex-unit.log`, `/tmp/tf04-codex-unit.status`. Counts and failures read directly with `xcresulttool get test-results summary`.
- `git diff --check 2c9024f2..4a5761ed`: exit **0**.
- `python3 scripts/test-plans.py --check`: exit **0**.
- Test command script: `/tmp/tf04-codex-tests.sh`.

## Author evidence inspected

Read all three supplied xcresult summaries: `tf04-unit1` is **33/34**, its sole failure the expected pre-pin `PENDING` format fingerprint; `tf04-ui1` is **6/7**, its sole failure the cold-launch live-workout wait in `testAOneExerciseMachineTakesASecondOnItsOwn`; `tf04-ui2` is **2/2** with no failures. These earlier results do not substitute for the independent run above.

## Final evidence

**Verified:** independent build exit 0; the ten requested Unit suites **131/131**, exit 0; Workout plan's `AAAWarmUpUITests` plus all three behavior methods in `MachineLinkUITests` **4/4**, exit **0**, `/tmp/tf04-codex-ui.xcresult` (summary inspected directly), `/tmp/tf04-codex-ui.log`, `/tmp/tf04-codex-ui.status`; diff whitespace and test-plan consistency checks exit 0.

**Not verified:** the four `testCapture*` UI methods were explicitly excluded with `-skip-testing` (per the brief); supplied captures were inspected instead. The xcresult reports 0 skipped because those methods were excluded from selection. No full Unit/Workout plan, physical-device install/Gate S, live CloudKit sync, runtime Reduce Motion toggle, or human VoiceOver pass. Atomic exercise-creation failure cleanup was source-reviewed, not exercised by a failure-injection test in the selected suites. The author's broader pre-merge verification remains outstanding as recorded in the ticket.

**Known flaky:** author evidence contains the cold first-launch wait failure described above. No failure or runtime warning occurred in this independent UI run with warm-up.

Only this report was changed in the repository. No product changes, commits, merges, or pushes were made by the reviewer.

Verdict: clear
