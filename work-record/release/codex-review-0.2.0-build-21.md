# Release review · Stacked 0.2.0 (21)

Reviewed `e4b1416f5843989ae712c59854b19978bfffa122` on `ericlee4992/release-0.2.0-21`. The pushed branch matched the reviewed checkout.

## Findings

1. **No P0–P3 findings.** The local release review is clear. At report time GitHub Tests was still running on the feature merge `4f8f57a9`. Its success remains the agreed condition for uploading. Server CI passed on that same commit. [Tests run 47299329553](https://github.com/ericlee4992/workout-tracker/actions/runs/47299329553) · [Server run 47299329541](https://github.com/ericlee4992/workout-tracker/actions/runs/47299329541)

## Release checks

- **Version and scope.** Compared with `4f8f57a9`, the branch adds the release record and review brief. The project file is byte-for-byte the base file after replacing its ten build-20 settings with 21. All ten marketing-version settings remain 0.2.0. I read `CFBundleShortVersionString` and `CFBundleVersion` from the built app and its embedded widget. Both report **0.2.0 (21)**.
- **Contents.** The build-20 record identifies `7dc623f3` as its archive commit. The eight changed production paths since then exactly match the release record’s exercise-presets 05 list. The app, widget, Watch, configuration and server trees match those at the cleared feature commit `1501990e`. The widget, Watch, configuration and server also match build 20. No server deployment is due. [Feature review](../exercise-presets/reviews/codex-review-05f.md)
- **Storage and Gate S.** The stored-format guard and approved fingerprint `802d4257…` match build 20, and the guard passed in my Unit run. The model, catalog, export, migration and app-startup code are unchanged. The new sheet appearance code caches suggestions in view state. The changed persistent writes follow user actions on presets and workouts. I found no new first-launch rewrite of existing rows or preferences. STATE and the build-20 record identify build 20 as installed on the phone, so **Gate S is unnecessary for this update**.
- **Tester text and privacy.** The one-line What to Test note matches the approved text, the card’s ⋯ → Add Preset… action, the exercise and machine inputs to suggestions, and Profile → Send Feedback. `WhatsNew.entries` is unchanged. The two record links resolve. The new records contain release and simulator identifiers and the worktree path. I found no credentials, private tester contact details or health data.

## Verification

| Check | Result | Exit |
|---|---|---:|
| Independent build for testing on WT-Redesign-2 | Passed | 0 |
| Built app and embedded widget Info.plist checks | Both 0.2.0 (21) | 0 |
| Independent Unit plan | 1,418/1,418 across 145 suites, zero skipped | 0 |
| Author’s `build/results/r21-unitplan.xcresult` | 1,418/1,418, zero skipped. The author’s log also reports success. | 0 per release record |
| `scripts/check-secrets.sh --all` and `git diff --check 4f8f57a9..e4b1416f` | Both passed | 0 each |

Independent build and test logs and `unit.xcresult` are in `/tmp/stacked-r21-review.t9sMLf/`. Review scope was the simulator build and Unit plan. Archive signing, upload and distribution are later release steps.

Verdict: clear
