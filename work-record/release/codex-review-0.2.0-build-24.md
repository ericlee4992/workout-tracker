# Stacked 0.2.0 (24) — independent release review

Reviewed `ericlee4992/release-0.2.0-24` at `544357f5`. Only the brief changed after `4ebfd066`. Both findings concern documentation. I found no release defect in the app or server within the requested scope.

## Findings

1. **P3 — The release record omits release tooling and lists a pending edit as complete.** `work-record/release/0.2.0-build-24.md:40–44` classifies the remaining commits since build 23 as records, tests and docs. Someone troubleshooting an upload would miss that [agent-skills 08](../agent-skills/issues/08-asc-key-upload.md) changed how `scripts/testflight.sh` authenticates and added exit 3 for a refused API key. [Agent-skills 09](../agent-skills/issues/09-state-size-check.md) added the STATE size warning to Git hooks and a CI check. Both final reports are clear. Also, `git diff 48e36b27..544357f5 -- docs/STATE.md` is empty. Add a repository tooling bullet for 08 and 09 and mark the STATE update as pending until it lands.
2. **P3 — The status paragraph describes defaults as unconditional.** `README.md:200–203` and `work-record/release/0.2.0-build-24.md:18–27`. A user who picked A–Z or Exercise on the gym page keeps that choice after upgrading (`WorkoutTracker/Features/Gyms/GymDetailView.swift:351–382`). A workout without a usable gym opens Add Exercise on Exercises (`Features/ActiveWorkout/AddExerciseSheet.swift:15–16,43`). A template starting with a superset opens its unfinished partners together (`Domain/CardFolds.swift:145–155`, covered by `aSupersetOpensTogetherAndMovesOnTogether`). Qualify the summaries to say Machines opens first with a gym, machine lists support body-part grouping and search, and planned workouts open on the next exercise or superset. The approved What to Test note says “Machines tab first” and makes no one-card guarantee. I found no additional false claim in that note.

## Release checks

- **Scope and versions.** The recorded pre-release diff from `6534e3ae` to `48e36b27` matches 56 files, 4,116 insertions and 824 deletions. All 52 app and four server paths trace to machine updates 01–06 and scan-no-consent 01, plus the release date and comment in `pages.ts`. All seven linked final reviews end clear. Widget, Watch, Config and What’s New sources are unchanged. The branch adds only the ten build-number edits, policy date and comment, README status, record and brief. All five targets in Debug and Release and the built simulator app and embedded widget plists agree on **0.2.0 (24)**.
- **Store and first launch.** The optional cascade relationship and `MachinePhoto` change `7084bb11…` to `3ce4f926…`. `StoreGate` attempts N1 before opening the store. The build-23 fixture retained all prior rows and columns. `WorkoutTrackerApp.prepare` calls the sweep after catalog reconciliation. `MachinePhotos.swift:77–84` requires both a nil machine and nil data. No additional upgrade repair, backfill, production seed change or preference rewrite surfaced. Both retired consent keys occur only in comments. Folds and scan notes live on the runtime coordinator. Draft prefills occur during workouts.
- **Gate S.** STATE records build 23 on the phone. Gate S applies and the record separately documents the user’s December 21 decision to skip the container backup for installation. Friends’ last recorded build 20 shares the tested build-21 format. The record correctly gives the three changes through builds 22, 23 and 24 and the loss of My Settings notes under D97.
- **Recognition and privacy.** `MachineRecognition.swift:25–26` defaults off with only the `-machineRecognition` argument enabling it. `ActiveWorkoutView.swift:218` and `AddByMachineSheet.swift:93` withhold the two actions. New Machine uses `.off`. Gym and planner scans pass through `IdentifyEquipmentSheet.swift:114,403–411,460–475`, which skips candidates and the matching decision while off. The client omits empty lists. No automatic log path was reachable. The December 21, 2026 privacy and support text describes local photo retention, sending on capture or selection and the routine-only switch. It makes no machine-list claim for scans. Export v19 omits image bytes. Profile → Send Feedback is wired and the app plist has a server URL.
- **Server.** Compared with `e6baf839` (recorded deployment `48018d36`), only `ai.ts`, `pages.ts`, the scan-match tests and endpoint documentation changed. Migrations still end at 0009. Deploying the merged revision after review and before upload remains pending.

## Verification

Independent runs used Xcode 27.3, WT-Redesign-2 on iOS 27.3 and `-derivedDataPath /tmp/wt-rel24-codex`.

| Check | Result | Exit |
| --- | --- | --- |
| `scripts/prepare-test-simulator.sh EB4328A1-87BD-4850-A3B2-A6E604701F1C` | Ready | 0 |
| `xcodebuild build` | Succeeded | 0 |
| `xcodebuild test -testPlan Unit` | 1,578/1,578 in 160 suites, zero failures or skips | 0 |
| Server `npx tsc --noEmit` | Passed | 0 |
| Server `npx vitest run` | 365/365 in 11 files | 0 |
| Offline comparison of `openAIRequestJSON` at `e6baf839` and HEAD without machines, using 1, 2, 90 and 300 exercises | 4/4 byte-identical, all `equipment_identity` | 0 |
| Release and product `git diff --check`, record links | Both clean, 16/16 links resolve | 0 |

**Verified** — I inspected `/tmp/wt-rel24-codex-unit.xcresult` and the author’s `/tmp/wt-rel24-unit.xcresult`. Both passed 1,578/1,578 with no skips. The author’s unit log ends in success and `/tmp/stacked-release-0.2.0-24/server-vitest.log` confirms 365/365. Independent logs are `/tmp/wt-rel24-codex-{build,unit,vitest}.log`. The independent bundle recorded 55 main-thread audio warnings. Both unit logs include SQLite warnings about temporary test stores removed while open, including the photo fixtures.

**Not verified** — No UI rerun per brief, physical-device migration, live server check, archive, deployment or upload. Phone and tester baselines come from the records.

**Known flaky** — No failures in these runs. The previously deferred UI timeout in `testMachinePageExerciseRowOpensTheExercise` remains outside this run.

Verdict: not clear
