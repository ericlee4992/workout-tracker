# Machine updates 03 · Independent review, round 2

Reviewed `ecfb3cd3..3171c8c8` on `ericlee4992/machine-03-cleaner-pages` against the [round 1 report](codex-review-03.md). App and test sources are unchanged since `d0d40ebb`.

## Findings

1. **P2 — The body-part lookup still depends on fetch order when both UUID and name match.** `WorkoutTracker/Domain/MachineDraft.swift:109–113` and `WorkoutTracker/Features/Gyms/MachineDraftFields.swift:220–226`. With two rows named Press sharing an ID, one Chest and one Back, the comparison of name and UUID ties on both fields. I ran the checkout’s matcher and tag logic with the options in both orders. Reversing them changed Chest to Back, including when a second distinct ID was also offered and the shared ID was chosen. The new test gives the tied rows the same body part, so it cannot detect this. The machine list and tap already break this tie by persistent ID (`MachineDraft.swift:373–394`, `WorkoutTrackerTests/MachineRowTextTests.swift:181–201`). Resolve identical name/ID pairs by that rule before discarding SwiftData identity when building options. Preserve distinct names for the shared-ID case fixed this round. Reuse the same selection for tags and chips. Test conflicting body parts in both orders against the persistent row a tap would use.

2. **P3 — The evidence overstates the scope and capture coverage.** `work-record/machine-updates/issues/03-cleaner-pages.md:93–95,128–133` and `WorkoutTrackerUITests/NewMachineUITests.swift:293–302`. The 64-test result contains the listed classes, but “every UI test” includes the two routine-setup scans at `WorkoutTrackerUITests/AskAIUITests.swift:222–251`, absent from this run. Those passed separately on the round 1 commit. Also, each default-size station pair is byte-identical. Only AccessibilityL shows two scroll positions. Describe the selected tests and qualify the two-position claim, or capture a distinct lower position at default size as well.

## Other checks

- Round 1 #1 is resolved. Clearing and retyping a shared name returned “Choose one” in my Swift check. Cosmetic edits keep the pick, and the binding still targets the row UUID. For #2, different names sharing an ID now return their own body parts in both orders. Exact repeated IDs no longer generate duplicate chips.
- Round 1 #3 is resolved. I repeated the offscreen SwiftUI sizing check on WT-Redesign-2 with the updated floor. The add, exercise and Model rows all measured 44 pt at Extra Small, Small and Medium, and at least 44 pt through the remaining sizes. Unit uses the same floor.
- Round 1 #4 is resolved. Both Retake locations check focus and lock state. The unidentified locked hero drops the edit and retake instructions. The failure flag is behind the reset-gated Terra fixture and throws after creation, exercising the saved-attempt path.
- Round 1 #5’s stale dark images and missing AccessibilityL endpoint are fixed. I inspected all 28 images and matched each byte for byte to its attachment in `t03-ui2.xcresult`. Both AccessibilityL station endpoints show all five categories and Retake. The four capture tests now exercise removal and the capacity limit.

## Evidence

WT-Redesign-2, iOS 27.3, Full plan with focused selections, `/tmp/wt-03-codex`, diagnostics collection disabled. Simulator preparation and `git diff --check ecfb3cd3..HEAD` exited 0.

| Independent run | Result | Exit | Result bundle |
| --- | --- | --- | --- |
| build-for-testing | Succeeded | 0 | `/tmp/wt-machine-03b-codex-build.xcresult` |
| MachineDraft (27), MachineRowText (13) | 40/40 | 0 | `/tmp/wt-machine-03b-codex-unit.xcresult` |
| NewMachineUITests | 16/16 | 0 | `/tmp/wt-machine-03b-codex-ui.xcresult` |

I checked the author’s status files and result bundles in `/tmp/machine-updates/runs/`. The focused `t03-fix1` passed 30/30, `t03-unit2` passed 1498/1498 and `t03-ui2` passed 64/64, all exit 0 with no skips.

- **Verified** — Independent build, 40 unit tests and 16 UI tests passed without skips. The isolated matching and sizing checks exited 0.
- **Not verified** — Spoken VoiceOver, a physical camera, live AI, actual storage failure or end-to-end UI reproduction of the conflicting UUID/name case.
- **Known flaky** — None observed.

Verdict: not clear
