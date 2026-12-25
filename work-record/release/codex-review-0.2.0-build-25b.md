# Stacked 0.2.0 (25) — independent release review, round 2

Reviewed `f1333a0a..aeeafdb2` on `ericlee4992/release-0.2.0-25`. The user's December 25 decision covers the two upgrade scenarios. **I reproduced the reps-only fault with a new workout on build 25 and an empty store.** Finishing or cancelling before installation avoids the legacy drafts but cannot prevent this case.

## Findings

1. **P2 — Changing a machine's category during a new workout can carry reps that D108 excludes.** `WorkoutTracker/Domain/WeightEntry.swift:86–95,114–119`, `WorkoutTracker/Domain/WorkoutSession.swift:792–821,884–888,1199–1205`, `work-record/gym-logging/issues/04-workout-open-across-the-update.md:10–18`, `work-record/release/0.2.0-build-25.md:100–108`.

   Start a weighted exercise on a Selectorized machine in build 25. Log 60 lb × 10, clear the checked row's weight and leave the field. Minimize the workout, edit the machine's category to Plate-loaded, resume and tap Add Set. The new draft had no weight, **10 suggested reps** from the preceding set and One side selected. I entered only 35. The Lock Screen content offered Done, and the completion service saved **70 lb × 10** in a fresh read. Adding the draft *before* the category change gave the same result. Neither path needed an upgrade, saved history or a failed write.

   D108 treats sets logged on other equipment as old when the machine becomes Plate-loaded. Logging on Selectorized drops the mode. Clearing a checked weight leaves its completion and reps intact. The carry check requires a weight to classify the source as unknown, so a source with only reps passes. Settlement also looks only for a suggested weight. With the original weight intact, both orders correctly left an empty draft and entering just 35 did not enable Done. The UI paths are `LiveSetRow.swift:319–351,494–504`, `GymDetailView.swift:282–285`, `MachineEditorSheet.swift:63–69,166–174` and `ExerciseEntryCard.swift:714–720`.

   **Fix.** On a weighted plate-loaded card, reject an unlabelled logged source even when it has only reps, including preset adoption at `WorkoutSession.swift:531–540`. Clear any still-suggested reps inherited from that source when the category changes after Add Set. Keep typed reps and valid plate suggestions. Test both orderings and the intact-weight controls. Widen ticket 04 and the release, STATE and deferred-work summaries. If deferring this case too, confirm the expanded scope with the user. Until fixed, avoid changing a machine to Plate-loaded mid-workout or explicitly enter both numbers after the change.

## Round 1 follow-up

- **Reps only.** The original upgrade example is accurate. The new finding changes its scope. I also observed that typing 75 over a carried weight before reclassification kept the suggested 10 beside it. The reps still had their own source marker.
- **Mixed legacy pair.** The ticket and record correctly explain how build 24 loses the other field's origin. I found no equivalent loss of that marker from editing one box in a fresh build 25 draft. `SetSuggestion.swift:55–68` records each source separately. Changing only reps to 9 before reclassification preserved 9 and removed the inherited 60. Ordinary history prefill rejects unlabelled plate sources at `PreviousPerformance.swift:217–219`. Repeat copies planned targets separately from the open boxes.
- **First launch.** The rewrite covers automatic recovery, clearing marked weights, removing obsolete bars, settlement of the next card after Done and the explicit One side choice. For precision at `0.2.0-build-25.md:58`, a retained unknown weight makes the card read Total while its own stored mode stays nil. Only the other open rows receive a mode.
- **Release scope.** The seven changed files are records only. Round 1's version, migration, scan privacy, server and What to Test checks stand. STATE and the record agree on build 24 installed, Gate S required and skipped by user decision, Developer only and the follow-up before Friends. No new refused-save issue surfaced.

## Verification

| Check | Result | Exit |
| --- | --- | --- |
| Whitespace checks from `f1333a0a`, `b6a2d6f3` and `8889ed13`, comparison outside docs and work-record since round 1, server comparison with `a895aae1` | Passed | 0 each |
| Local Markdown destinations in the seven changed files | 106 checked, none missing | 0 |
| Supplemental domain probe on WT-Redesign-2, iOS 27.3 | Six independent in-memory stores, two reps-only reproductions, two intact-weight controls and two single-field edits | 0 compile, 0 run |
| Round 1 simulator build, unchanged app | 0 errors, 18 warnings, `/tmp/wt-rel25-codex-build.xcresult` | 0 |
| Round 1 independent Unit summary rechecked | 1,703/1,703, 0 failed, 0 skipped, `/tmp/wt-rel25-codex-test.xcresult` | 0 |
| Author's Unit summary and status rechecked | 1,703/1,703, 0 failed, 0 skipped, `/tmp/wt-rel25-unit.xcresult` | 0 |

The probe linked the existing round 1 simulator module under `/tmp/wt-rel25-codex`. It used production session, settlement, activity-content and completion code with a silent notification scheduler. I set the category and saved as the editor does. I inspected Done availability and read completed rows through new contexts. No project rebuild or test-plan rerun was due.

- **Verified** — Records, links, prior results and the fresh-workout cases above.
- **Not verified** — UI taps, physical phone or live deployment. No UI or server suite run this round.
- **Known flaky** — No failures or skips in either recorded Unit run. The deferred UI hangs remain outside scope.

Verdict: not clear
