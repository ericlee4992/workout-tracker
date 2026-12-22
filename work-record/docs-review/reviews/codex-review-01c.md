# Docs review 01 — independent review, round 3

Reviewed `c2616112..cfdb2be9` on `ericlee4992/docs-consistency`. Claude implemented. Codex reviewed the nine changed files against the round 2 report.

## Findings

No open findings. All six round 2 findings are closed.

## Verification of the fixes

1. **Barcodes.** `docs/SPEC.md:9,102,135` agree. Sign-in gates the camera. A local match opens before the network call (`WorkoutTracker/Features/Food/Scan/FoodScanFlow.swift:92–96,145–155`, `WorkoutTracker/Domain/FoodDatabase.swift:384–391`).
2. **Frozen history.** `docs/SPEC.md:62,65` now include D10. The correction sheet defaults to future only and passes the chosen scope to `correctModel`. Only applying to past workouts rewrites the matching machine's snapshot model ID and name (`WorkoutTracker/Features/Gyms/MachineModelCorrectionSheet.swift:27,75,118`, `WorkoutTracker/Domain/EquipmentLifecycle.swift:176–195`).
3. **Approvals.** `docs/agents/tools-orca.md:21–25`, `docs/agents/tools-buzz.md:69–70` and review-round step 5 agree with the installed Orca guide. The implementer watches and alerts the user, who answers permission and trust menus. The truncated notice and subsequent reminder match the round 2 exchange.
4. **Backup scope.** `docs/STATE.md:23–30` now identifies the latest documented Mac location for an app container. Public-beta 01 lines 303–311 support the October path and counts. Build records 18, 20 and 23 support the distinction between the two reported backups and the unknown pre-20 backup.
5. **Entry editing.** `docs/SPEC.md:99–101` distinguishes the ordinary editor from the item editor for photos and descriptions. Checked the routing in `TodayView.swift:367`, the two editors in `TodayFood.swift` and `ScanEntryEditor.swift`, and the recalculation from item totals in `FoodScan.swift:155–172`.
6. **Buzz handoff.** `docs/agents/tools-buzz.md:26–35` explicitly omits the Orca agent launch and dispatches once through Buzz. The ordinary Orca handoff remains separate. Workspace Sleep is now under tooling in `work-record/deferred-work.md:75`.

## Checks and limits

- `git status --short --branch`, `git rev-parse HEAD '@{upstream}' main` and `git diff c2616112..HEAD` confirmed a clean starting tree and matching branch and upstream tip. `git diff --check c2616112..HEAD` and `git diff --quiet 673abc6d..HEAD -- 'WorkoutTracker*' server` both exited 0.
- Used `rg` and `sed` to compare the changed claims with the code, decisions and records above. Checked `orca skills get orca-cli` and `orca worktree create --help`. No live Buzz handoff or permission menu was exercised.
- `git show 673abc6d:docs/STATE.md | cmp - docs/archive/STATE-2026-12-20-before-docs-consistency.md` exited 0. A Python scan of changed Markdown since the base resolved 191 relative links including 17 anchors, excluding the preserved archive and literal release filename template.
- `RELEASE_CHECK_REF=HEAD RELEASE_CHECK_NO_FETCH=1 RELEASE_CHECK_NO_CI=1 scripts/release-sync-check.sh 0.2.0 23` passed both STATE checks and both link checks. Exit 1 came solely from the expected pre-merge difference between home main at `673abc6d` and the review branch at `cfdb2be9`. Warnings covered the missing temporary archive and skipped CI.
- `xcrun xcresulttool get test-results summary --path /tmp/wt-unit-2026-12-20.xcresult` exited 0. The existing Unit result showed 1,436 of 1,436 passed, zero failed or skipped and 55 non-failing runtime warnings. The matching log ends with TEST SUCCEEDED and EXIT 0. No build or tests rerun. No phone or backup access. Only this report was written.

Verdict: clear
