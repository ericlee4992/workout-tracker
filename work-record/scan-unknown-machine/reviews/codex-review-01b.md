# scan-unknown-machine 01 — Codex review, round 1b

Reviewed the fix diff `05f8dc33..6db4b068`, delivered at `e885cd60275a436293e897d7385a92fcb55719b8` on `ericlee4992/simple-unknown-machine`. The delivery commit adds only the round-1b brief. The checkout was clean at that exact commit. The ordinary independent build/tests use an unmodified archive at `/tmp/wt-scan-review-e885cd60`; the failure-injection fixture is a separate copy. Only this report is changed in the repository.

## Findings

No new findings. All three P2 findings from round 1 are cleared.

## Previous findings

1. **Failed workout insertion:** `WorkoutSession.addEntry` now detaches and deletes its inserted set and entry on a thrown save, including the workout, exercise, machine and preset inverses. It does not roll back unrelated context changes. The new regression verifies no pending entry/set or workout inverse residue, preservation of a pending workout note, and exactly one entry/set/machine after retry. Other production callers retain the default real save; the machine-first wrapper, template/repeat flows and exercise-first add remain source-compatible.
2. **Editable stale retry:** logging errors are now handled by `AddByMachineSheet`; the nonthrowing callback lets the saved machine's creation sheets close, then presents the failure on the Machines list. A resolution failure keeps the saved attempt, disables the form's inputs/scanning/unit or the scan result's inputs/retake, and offers Try Again. Cancelling a scan with a saved attempt also closes New Machine, avoiding its older draft. Independent fault-path UI verification is recorded below.
3. **Catalog truncation:** inherited model lists are no longer capped at six; capacity grows to their full size. The new eight-exercise persistence test passes. Repeating the real-catalog diagnostic against this revision confirms that all 13 previously affected models retain every seven/eight exercise row, `canSave == true`, and `linkHolds == true`. Unmatched AI proposals remain capped at six.

## Independent verification

Prepared WT-Redesign-2 (`EB4328A1-87BD-4850-A3B2-A6E604701F1C`) with `scripts/prepare-test-simulator.sh`, exit 0. Xcode 27.2; ordinary derived data `/tmp/wt-scan-unknown-codex`. Test counts and failures are read from the actual xcresult summaries, alongside shell exit files.

| Check | Result | Evidence |
|---|---|---|
| Pinned `build-for-testing`, Full plan | Passed, exit 0 | `/tmp/wt-scan-review-b-build.log`, `.exit` |
| Pinned Unit plan, serial | 1433/1433, no failures/skips, exit 0 | `/tmp/wt-scan-review-b-unit.xcresult`, `/tmp/wt-scan-review-b-unit.log`, `.exit` |
| Pinned NewMachineUITests, serial | 10/10, no failures/skips, exit 0 | `/tmp/wt-scan-review-b-ui.xcresult`, `/tmp/wt-scan-review-b-ui.log`, `.exit` |
| Real-catalog pure-logic diagnostic | All 13 oversized shipped models preserve their complete list and link, exit 0 | `/tmp/wt-scan-review-b-catalog.swift`, `.log`, `.exit` |
| `git diff --check 05f8dc33 e885cd60` | Passed, exit 0 | Diff checked |
| `python3 scripts/test-plans.py --check` | Passed, exit 0 | Pinned plan mapping checked |

The catalog diagnostic executes the pinned pure production logic with value stubs for persistence types, as in round 1; it is not a persistence/UI test. The Unit plan includes the new real SwiftData persistence regression.

## Independent failure-path UI checks

A separate archive at `/tmp/wt-scan-review-b-fault` adds only two one-shot throwing hooks (immediately before the workout save, or at the start of `MachineCreation.resolve`), a `ReviewFaults` helper and four XCTest methods. The production views are unchanged. Preparation script: `/tmp/wt-scan-review-b-instrument.py`. Both fixture builds succeeded, exit 0 (`/tmp/wt-scan-review-b-fault-build.log` and `/tmp/wt-scan-review-b-fault-build2.log`, with corresponding `.exit` files); the second incorporates a test-only scrolling correction made before running the tests.

The four named checks ran serially on the same simulator under the GymsExercises plan, **4/4 passed**, zero failures/skips, **exit 0**: `/tmp/wt-scan-review-b-fault-ui.xcresult`, `/tmp/wt-scan-review-b-fault-ui.log`, `/tmp/wt-scan-review-b-fault-ui.exit`.

| Diagnostic test in NewMachineUITests | Observed behavior |
|---|---|
| `testReviewTypedLogFailureAlertAndRetry` | Saved machine's form closes; failure alert appears; tapping the saved machine adds exactly one workout entry |
| `testReviewScanLogFailureAlertAndRetry` | Scan and parent form both close; failure alert appears; tapping the saved machine adds exactly one workout entry |
| `testReviewTypedResolveFailureLocksThenRetries` | Exercise/Model and scan control disabled; command says Try Again; retry succeeds with one workout entry |
| `testReviewScanResolveFailureLocksAndCancelClosesParent` | Exercise/Model disabled; retake absent; command says Try Again; Cancel closes both scan and parent; saved machine remains selectable and logs once |

Screenshots are attached to that xcresult and exported to `/tmp/wt-scan-review-b-fault-captures/` with `manifest.json`. Visually inspected the scan-log failure alert and the locked typed form. This independently exercises the new UI recovery branches; it is a simulator fault-injection fixture, not a real disk-full/fetch-failure experiment. These extra tests live outside the repository and therefore are not part of its continuing regression suite.

The fixture build reused `/tmp/wt-scan-unknown-codex` **after** the unmodified pinned build and tests. That derived-data directory now contains the diagnostic binary; rebuild from the branch before using it for further ordinary `test-without-building` runs. The unmodified pinned source archive and its xcresults remain separate and unchanged.

## Author evidence inspected

Actual xcresult summaries: `build/unit3.xcresult` passed 1433/1433, zero failures/skips; `build/ui-b.xcresult` passed 12/12, zero failures/skips. Those UI results include NewMachineUITests and the two FloodlightScan tests named in the brief. The author's shell exit-0 claims are in the ticket; the independently executed commands have their own `.exit` files.

## Verification boundary

Verified: pinned build-for-testing — exit 0; Unit — 1433/1433, exit 0, `/tmp/wt-scan-review-b-unit.xcresult`; NewMachineUITests — 10/10, exit 0, `/tmp/wt-scan-review-b-ui.xcresult`; independent failure-injection UI fixture — 4/4, exit 0, `/tmp/wt-scan-review-b-fault-ui.xcresult`; complete-list checks for all 13 affected catalog models and plan/diff checks — exit 0.

Not verified: actual storage exhaustion or an actual failed fetch in the app, physical-device/CloudKit behavior, live server recognition, VoiceOver by ear, and AccessibilityL variants of the injected failure cases. The normal UI suite covers default and AccessibilityL creation/scan flows. Server tests were not rerun because this fix diff does not change the server; round 1's 79/79 evidence remains applicable. No phone, Apple-account, personal-backup, deploy or desktop-control actions were performed.

Known flaky: none observed in this round's independent runs.

Verdict: clear
