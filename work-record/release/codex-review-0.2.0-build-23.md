# Stacked 0.2.0 (23) — independent release review

Reviewed `ericlee4992/release-0.2.0-23` at `50e779bb`. It differs from the release-record commit `3a266df5` only by the review brief. All findings concern release wording.

## Findings

1. **P2 — The What to Test note gives an incorrect expectation for a catalog-matched scan.** `work-record/release/0.2.0-build-23.md:38` says a machine added with one exercise shows the exercise above the model. I ran the creation and row-display code against the bundled catalog. An exact scan match for Life Fitness Insignia Series Chest Press saved one exercise, Seated Chest Press, and displayed only the model name. A manually entered Hammer with that exercise displayed “Seated Chest Press” above “Hammer”. A tester following the scan path could report correct behavior as a bug. For the user’s approval, narrow the machine clause to “when you type one exercise and a different model name for a new machine, Equipment shows the exercise above the model.” The saved-note deletion and Profile → Send Feedback statements agree with the app.
2. **P3 — The release record says the machine page has no Setup rows.** `work-record/release/0.2.0-build-23.md:14` describes the removal too broadly. Setup still contains Name, Default unit and, for eligible machines, Usually. Change “no Setup rows” to “no My Settings rows in Setup.”
3. **P3 — The summary of other commits omits release tooling.** `work-record/release/0.2.0-build-23.md:22` classifies the remaining changes since build 22 as records and tests. The diff also adds the after-upload hook and `scripts/release-sync-check.sh`, updates the TestFlight workflow, and removes Graft configuration. Mention the repository tooling separately. The two listed product tickets account for every app change.

## Release checks

- All five Xcode targets have marketing version 0.2.0 and build 23 in both Debug and Release. I read `CFBundleShortVersionString` and `CFBundleVersion` from the built simulator app and its embedded widget. Both report **0.2.0 (23)**.
- Against build 22 (`dd385f1f`), the runtime diff comprises the 15 app files from the two independently cleared tickets. The server, widget, watch and Config trees are identical. Against `main` at `71efc836`, the only changes are the ten build-number settings, release record and brief. The app sources also match the cleared feature tip `9a228995`.
- The build-22 store fingerprint is `a9e75644…` and build 23’s is `7084bb11…`. The note entity and its inverse leave the schema. N1 checks the store before opening it for migration. The production launch gate, repairs, backfills, bundled catalog and reconciliation code are unchanged since build 22. The changed design sample is guarded by UI-test launch flags. Export v18 omits notes and the legacy decoder accepts older exports carrying them.
- STATE identifies build 20 (`802d4257…`) as the phone’s last confirmed installation. **Gate S remains due before the phone installs build 23.** No new What’s New entry was added. GitHub Tests run `47497275155` completed successfully on `main` at `71efc836`.

## Verification

**Verified** — Prepared WT-Redesign-2 (`EB4328A1-87BD-4850-A3B2-A6E604701F1C`) and ran `xcodebuild build` and the full Unit plan using `-derivedDataPath /tmp/wt-rel23-codex`. Preparation and build exited 0. Unit passed **1,436/1,436**, zero failures or skips, exit 0. Independent result: `/tmp/wt-rel23-review.WS9yRA/unit.xcresult`. The creation/display probe and `git diff --check 71efc836..50e779bb` also exited 0. I inspected the author’s `/tmp/wt-rel23-unit.xcresult` separately and confirmed 1,436/1,436 passed on WT-Floodlight.

**Not verified** — Signed archive, TestFlight upload, physical-device migration and current live server state. Version checks used the built simulator products. Gate S remains pending.

**Known flaky** — No failures or retries in the independent release run. Prior UI flakes and their isolated reruns are recorded in the two feature tickets.

Verdict: not clear
