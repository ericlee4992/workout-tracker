# Stacked 0.2.0 (25) — independent release review, round 3

Reviewed `aeeafdb2..7dfe5fd1` on `ericlee4992/release-0.2.0-25`. **No new release blocker.** The release record now documents the user's December 25 decision to proceed after learning that the reps issue can also occur in a new workout. Both faults remain open under [gym logging 04](../gym-logging/issues/04-workout-open-across-the-update.md) for correction before Friends receive a build.

## Findings and follow-up

1. **Round 2 P2 — Deferral now covers both orders of the category change.** `work-record/release/0.2.0-build-25.md:14–15,99–114` and `work-record/gym-logging/issues/04-workout-open-across-the-update.md:11–31` distinguish the mixed legacy pair from the reps-only carry. Finishing or cancelling before installation avoids the legacy drafts. In a fresh workout, clearing a checked weight and changing the machine to Plate-loaded can still carry suggested reps whether Add Set comes before or after the category change. Entering just the weight can log those reps. The weight follows the selected mode. STATE, the gym logging spec and deferred work now cover both situations.

   Ticket 04 names the shared check in Add Set and preset adoption and includes both intact-weight controls. For the single-field case at lines 37–39, retain round 2's distinction in the regression tests. Overwriting a carried 60 with 75 before reclassification kept 10 as a **suggestion**. Editing only reps to 9 instead preserved 9 and removed the inherited weight. The first case still has a source marker, unlike the mixed build 24 pair. This was already observed in round 2.

2. **First-launch wording — Corrected.** `work-record/release/0.2.0-build-25.md:52–61` agrees with `WorkoutTracker/Domain/WeightEntry.swift:100–119,136–145`. Automatic recovery can settle open drafts immediately. A retained unknown weight keeps a nil mode and makes the card read Total. Explicitly choosing One side can empty that weight. Settlement excludes logged rows. I found no new automatic rewrite of typed set totals, reps or preferences.

## Release checks

The seven files changed this round are records. All production, project and test files match round 1. The original 49 app and server paths still total 1,851 additions and 612 deletions. All ten version settings and both built simulator plists agree on 0.2.0 (25). The original migration and scan privacy checks stand. The server tree matches the recorded deployment source `a895aae1`. Gate S remains required and explicitly skipped for the phone on build 24. Developer only, the approved What to Test text and the separate refused-saves decision are unchanged.

## Verification

| Check | Result | Exit |
| --- | --- | --- |
| Whitespace from `aeeafdb2`, `b6a2d6f3` and `8889ed13`, code comparison from `f1333a0a`, server comparison from `a895aae1` | Passed | 0 each |
| Local Markdown destinations in the seven changed files | 108 checked, none missing | 0 |
| Round 1 build result and plists rechecked | 0 errors, 18 warnings, `/tmp/wt-rel25-codex-build.xcresult` | 0 |
| Independent Unit summary rechecked | 1,703/1,703, 0 failed, 0 skipped, `/tmp/wt-rel25-codex-test.xcresult` | 0 |
| Author's Unit summary and status rechecked | 1,703/1,703, 0 failed, 0 skipped, `/tmp/wt-rel25-unit.xcresult` | 0 |

- **Verified** — Record changes, links, source comparisons, version metadata and prior evidence. Build and Unit exits above are from the original runs.
- **Not verified** — No new build or test run was due. No physical phone, live recognition, deployment, archive or upload check this round.
- **Known flaky** — Neither Unit run had failures or skips. The deferred UI hangs were outside this review.

Verdict: clear
