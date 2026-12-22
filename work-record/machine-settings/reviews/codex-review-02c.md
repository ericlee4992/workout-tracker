# Machine settings 02 — independent review, round 3

Reviewed `3b9e76f5..17c9fa1c` on `ericlee4992/remove-my-settings`. All three round-2 findings are resolved. No new findings.

1. **Unreadable table (P2), resolved.** The row reader now requires `SQLITE_DONE` after the last row. I reran the revised helper against the damaged round-2 fixture on WT-Redesign-2. It threw an error that identified `ZSAVEDFOOD` and included SQLite’s malformed-database diagnostic. The unchanged migrated fixture compared equal.
2. **Text after NUL (P3), resolved.** The comparison now includes a hex encoding of the complete text bytes. Appending U+0000 and a suffix to “Pec Deck” produced a difference in `ZMACHINEINSTANCE` alone. The probe also detected a deleted exercise entry, a changed machine label, and a cleared template-item relationship in their respective tables.
3. **Screenshot record (P3), resolved.** Direct byte comparisons confirmed the corrected ticket wording. Both AccessibilityL pairs and the light/default pair differ. The dark/default pair is identical and shows Setup and Exercises together.

## Verification

- **Verified** — Simulator preparation and `xcodebuild build` exited 0 on WT-Redesign-2 (`EB4328A1-87BD-4850-A3B2-A6E604701F1C`), using `-derivedDataPath /tmp/wt-ms02-codex`. The three requested suites passed 12/12 with zero skips, exit 0, including both new regression tests. Result bundle: `/tmp/wt-ms02c-review.EzAlfa/unit.xcresult`. The six-case simulator probe and `git diff --check` also exited 0.
- **Author evidence** — Inspected `/tmp/wt-rms-t5.xcresult` (12/12 passed) and the mutation log `/tmp/wt-rms-mut.log`. Restoring the old comparator caused exactly the two new regressions to fail. No UI behavior or UI test code changed, so I inspected the previous UI result instead of rerunning it. `/tmp/wt-rms-ui4.xcresult` records 7/7 passed, zero skips, and the build log ends in test success.
- **Not verified** — Physical-device migration and restore. Gate S remains due before installation on the phone.
- **Known flaky** — No failures or retries in the independent run. The earlier keyboard flake is recorded in the ticket.

Verdict: clear
