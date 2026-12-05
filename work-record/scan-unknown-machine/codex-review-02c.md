# Scan unknown machine 02 — independent review, round 3

Reviewed `c434fe6f..9a228995` on `ericlee4992/machine-row-order`. Both round-two P2 findings are resolved. No new findings.

1. **Exercise selection is stable across launches.** `ExerciseByID.preferred` now compares SwiftData persistent identifiers directly when exercise names tie. I reopened the same on-disk fixture that produced the 7/3 split in round two. All ten fresh simulator processes selected the weighted Chest record for “Press”. It matched the native minimum every time.
2. **The Body area heading agrees with the selected record.** `GymDetailView` now uses `ExerciseByID.resolve` for the row title, section membership, and exercise IDs used to filter section history. I mounted the production screen with two “Press 1” records sharing a UUID. With Back saved first, the machine appeared under Back and the tap selected the assisted Back record. With Chest saved first, it appeared under Chest and the tap selected the weighted Chest record. Each capture contained only the expected body-area heading.

## Verification

Independent checks ran on WT-Redesign-2 (`EB4328A1-87BD-4850-A3B2-A6E604701F1C`) using the app built in `/tmp/wt-sum02-codex`. Logs and result bundles are under `/tmp/wt-sum02c-review.v7pWuA/`.

| Check | Result |
| --- | --- |
| Simulator preparation, `xcodebuild build`, and `git diff --check` | All exited 0 |
| `MachineRowTextTests` | 13/13 passed, zero skips, exit 0. The new equal-name regression passed for both insertion orders. `unit.xcresult` |
| Ten-launch selection probe | 10/10 launches selected the same persistent record, all exited 0. `tie-1.log` through `tie-10.log` |
| Original round-two hosted probe | Its fixture searched for a first-fetched row that disagreed with the resolver. All 96 pairs agreed, so setup stopped before rendering (exit 65, `group.xcresult`). |
| Hosted Body area probe with the records specified directly | Both save orders passed, 2/2, zero skips, exit 0. `body-area.xcresult` contains the screen captures. |

**Verified** — Inspected the author’s full Unit result (1,436/1,436, `/tmp/wt-mro-t3.xcresult`) and FloodlightGyms/GymsFlows UI result (16/16, `/tmp/wt-mro-ui14.xcresult`), both with zero failures or skips. The independent hosted check exercised the changed grouping path. The broader UI classes were not rerun this round.

**Not verified** — Physical-device behavior and VoiceOver by ear.

**Known flaky** — No intermittent failures observed in this round.

Verdict: clear
