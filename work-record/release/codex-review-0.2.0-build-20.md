# Release review · Stacked 0.2.0 (20)

Reviewed `9cc58a77ae2aa9bf7993c56f51b5e9c342d2ff17` on `ericlee4992/release-0.2.0-20`. The pushed branch matched the worktree. No findings.

## Release checks

- Compared with merged commit `9c49d134`, the release branch changes ten `CURRENT_PROJECT_VERSION` settings from 19 to 20 and adds the build 20 record and review brief. All ten `MARKETING_VERSION` settings remain 0.2.0. The built app and its embedded widget both report **0.2.0 (20)** in their own Info.plists.
- Compared with the build 19 archive commit `eeebc939`, the six changed app files match the release record and the cleared live-workout 05 implementation at `2edccb4b`. The widget, Watch, Config and server trees match build 19. No server deploy is due.
- The storage fingerprint is `802d4257…` in builds 19 and 20. The fold and edit markers live in workout runtime memory. The changed save path runs when the user checks a set. I found no new first-launch rewrite of rows or preferences, schema migration or export change.
- STATE identifies build 17 (`8812bfda`, fingerprint `016aa14c…`) as installed on the phone. Updating it to build 20 crosses build 19’s storage-format change. **Gate S is required before installation on that phone.** The release record correctly places it at installation.
- The one-line tester note describes the chevron and tap-to-reopen actions implemented by `ExerciseEntryCard`. `WhatsNew.entries` matches build 19. The release record specifies Developer-only distribution, with group assignment left to the user. I found no credentials, private tester information or health data in the new records. Both relative release-record links resolve.

## Verification

| Check | Result | Exit |
|---|---|---:|
| Independent simulator build, WT-Redesign-2 | Passed | 0 |
| Independent full Unit plan | 1,389/1,389 across 144 suites, zero skipped | 0 |
| Author’s full Unit result, inspected in `build/results/r20-unitplan.xcresult` | 1,389/1,389, zero skipped | 0 per release record |
| `scripts/check-secrets.sh --all` and `git diff --check 9c49d134..HEAD` | Both passed | 0 each |

Independent logs and xcresult: `/tmp/wt-r20-review-1796097375717`. GitHub’s Tests and Server workflows both completed successfully on the exact merged commit `9c49d134e42fdfe49acd54d2c558bde55090b7df`. [Tests run 46569691863](https://github.com/ericlee4992/workout-tracker/actions/runs/46569691863) · [Server run 46569691826](https://github.com/ericlee4992/workout-tracker/actions/runs/46569691826)

The release review covered the simulator build and Unit plan. The latest focused UI run was 42/42 during feature review. Archive signing, TestFlight upload and phone installation are subsequent steps.

Verdict: clear
