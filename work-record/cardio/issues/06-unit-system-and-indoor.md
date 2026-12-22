# 06 — App unit system and clean automatic indoor metrics

Type: task
Status: resolved — merged and installed. That install's launch was never confirmed; later builds have replaced it

User request 2026-09-19: remove the Phone motion estimate section during device-tracked indoor
runs; show no such source/estimate detail. Rename app unit choices to Metric / U.S. customary
and make the preference affect cardio too. Reopens D15/D54 presentation and T7 unit defaults.

## Behavior / decisions

- Automatic indoor readings stay in the main distance/pace metrics. Hide the duplicate live
  distance/source editor once automatic distance arrives. Manual entry remains available
  when there is no automatic distance, and for an explicit manual value; saved-workout
  correction remains available. No technical automatic indoor-source captions in live or
  saved cards. Keep source evidence, sensor priority/fallback and normalized measurements.
- App unit system: Metric → kg/km and pace per km / speed km/h; U.S. customary → lb/mi and
  pace per mi / speed mi/h. Existing kg/lb preference maps directly; no stored field/schema
  change. Machine/gym overrides remain lifting-only, per T7.
- User explicitly chose **new cardio activities only, preserving existing workout units**: apply to newly started cardio segments;
  active/saved segments keep their unit snapshot. No stored entered values rewritten.
- Compatible-device status is established by actual distance arrival, not an HR connection.
  No display claim that a particular hardware device supplied every distance sample.

## Composition / copy

In live automatically measured indoor cardio the user reads progress and pauses in one tap;
the eye lands on timer, with distance/pace underneath and Pause at the thumb. No duplicate
source/estimate row. In manual/no-distance indoor cardio the Enter distance action remains.
In Settings the user chooses one unit system; the App unit preference row keeps its native
menu affordance and selected value. Visible choices Metric / U.S. customary are user-requested.

```
Settings: App unit preference  Metric / U.S. customary >
          existing rest / prompts / zones / scanner / export rows
Indoor:   header / activity / TIMER
          Distance + pace / HR + calories / optional current pace
          Add actions / pinned Pause + End
          (Enter distance only when manual input is needed)
```

Tells: extra containers absent; caption chips absent; all-caps proliferation absent; existing
middle-dot details deliberate; excess accents absent; duplicate equal-weight blocks removed;
website hero absent; unnecessary above-fold detail removed; disguised controls absent;
default-only layout absent (existing AXL stacks, paired captures). Existing tokens and copy
stay except user-requested unit labels, removal of technical source captions and deletion of
obsolete motion-error manual-entry instruction when its live editor may be hidden.

## Verification

Mapping/default persistence tests, existing cardio/recording/export/bootstrap tests; UI flow
changes both unit choices then starts cardio; no-source row for automatic HK and phone-motion
fixtures; manual fallback/editor remains. Real Settings and indoor default/AccessibilityL
captures, build, full local unit/UI gates, independent Claude code/visual review before merge.
No schema migration; data/export semantics remain frozen/as entered.

Base main **e457493**, branch `ericlee4992/cardio-units-and-sources`. Implementation is
complete; the progress entries below preserve the original run history.

## Progress

Detached runner PID **74033**, implementation worktree
`/Users/ericlee06/orca/workspaces/Health App/cardio-units-and-sources`; artifacts under
`work-record/ui-redesign/results/cardio-units/`: `run-focused.sh`, build/units/focused
`.log` and `-exit.txt`, unit/focused `.xcresult`. Build, full units (752 expected),
9 focused indoor/Settings UI tests run serially. Full UI gate expected85 after new tests.

## Initial review and tests

Build passed; product **d4de3d8**. Claude code review clear to proceed, no schema/data/new-only
defect. F1 deliberately accept: a real automatic zero is a measurement (not missing data),
so it also hides the duplicate row. Small/zero readings can be corrected after End; no
threshold falsely treats real low movement as absent. Nil distance still offers Enter
distance; manual overrides remain editable live. This follows user's request to omit the
section during automatic tracking. F2 removal of No distance source caption deliberate:
Enter distance itself is sufficient. F3 renamed saved-editor test accurately and restored
Measured-line assertion; manual live clear-and-resume measurement is not newly tested;
existing domain clear-override tests remain. Old editor captures are historical, not current.
F4 D15 now points to D52/T7 and this ticket.

Initial full-unit log: 752 tests, new AppUnitSystemTests passed; known load-sensitive
HeartRateMonitorTests.samplesArriveAndBecomeTheCurrentReading and
CodexReviewRegressionTests.theFeedStateNamesTheSourceOfTheReadingShown failed under the
full run. Follow DEVELOPMENT: rerun affected cases, then full suite serially; preserve
initial log/result. No feature change inferred from these failures.

Initial run printed 752-test failure summary at194 seconds, but xcodebuild remained waiting
without finalizing for over2minutes after the app process exited. Sent INT to exact
xcodebuild PID74706; interrupted result/exit retained (not a pass). Retry runner PID **87396**
waits for that exit, then `timing-rerun` (both affected classes plus new AppUnitSystemTests),
`units-rerun` (full), `focused` (9). Logs/exits/results in same directory.

INT left Xcode's DVTOperation cancellation assertion stuck; exact PID74706 was verified
and sent TERM. This is runner cleanup, not an app-code fix. The retry remains serialized
behind its recorded exit; no simultaneous simulator run.

Targeted retry passed31 tests (both timing suites + AppUnitSystemTests). Full retry again
failed only the same2 timing cases (750/752 passed), exit65; actual log shows samples arrived
but wall-clock staleness changed their state after90seconds of concurrent suite load.
Per DEVELOPMENT, added a clock dependency to HeartRateMonitor, defaulting to Date.now for
all existing callers, and fixed the two tests to use constant clocks. Added one clock-advance
regression to prove automatic liveness expiry still works. Do not replace the state assertion
with a manual refresh that could mask an ingest/source bug. Scope expansion is testability
only; production clock and liveness rules unchanged. Full unit count now753 expected.

Stable runner PID **96967**: `run-stable.sh`, stable-build, stable-timing(32 expected),
stable-units(753 expected), focused(9); matching logs/exits/xcresults under same artifacts.

Product/tests **dc08ea8**: stable-build exit 0; stable-timing **32/32 passed** and
stable-units **753/753 passed**, zero failed/skipped, exit 0. Actual xcresult summaries
inspected and saved beside bundles. Prior failed runs remain recorded, superseded by this
passing controlled-clock run. Claude clock re-review clear. Focused UI still running.

Initial focused UI: 8/9 passed, one AXL Settings-flow failure at the speed label after an
unconditional full swipe. Exported failure hierarchy is already on the prior ended run card,
with the active cycle above the viewport: the test overshot. Settings Metric/U.S. customary
captures themselves show whole native labels at both sizes. Single-case reproduction runner
PID9686 uses original built test (`unit-ui-repro`); fix is test-only small-step scrolling
until mi/h is visible above pinned controls. Product code and passing753-unit input unchanged.

Single-case original harness reproduced the failure. Corrected Settings pair runner PID
**12881**, `run-settings-final.sh`, `settings-final` log/exit/xcresult. Other7 CardioUITests
passed with unchanged code; full85 gate remains.

Corrected Settings AXL case passed; default then failed while requesting Resume with the
Settings page still open and Metric selected (failure hierarchy), before any speed assertion.
The helper now waits for the menu to close and the selected value to be reflected before
navigating, skips reselecting the current value, and waits for Resume after navigation.
No product-code change; rerun both Settings flows for stability and final captures.

Settings verified pair passed **2/2**, exit 0, after menu-selection/dismissal and Resume
waits. Initial7 Cardio cases passed with identical product code. Final selected21 captures
under `../screenshots/units-and-indoor/`: latest Settings pair and U.S. live pair from
settings-verified; passed indoor/source/saved captures from focused. Parent opened Settings
(default/AXL) and phone-motion live/details pairs plus U.S. live pair. Full UI85 next.
The product and unit-test code remains dc08ea8; later edits are UI test navigation/records.

Full UI85 runner PID **30336**, `run-full-ui.sh`, `full-ui.log`, `full-ui-exit.txt`,
`full-ui.xcresult`, tested tip **cda7fd4**. App/unit-test code same dc08ea8.
Final Settings and cleaned-up indoor capture links shown user; installation explicitly requested.

## Final full-suite verification — 2026-09-20

Full UI **85/85 passed**, 0 failed/skipped, **exit 0**, TEST SUCCEEDED; actual xcresult
summary inspected. Test execution finished00:54 EDT (3066s); driver finalized00:58.
Xcode was waiting on its optional `simctl diagnose` child after all tests passed, confirmed
by process sample `full-ui-driver-sample.txt`; stopped only collector PID73305. The parent
xcodebuild30363 then finalized normally at exit0, preserving the complete result bundle.
No test cancellation/skipping; auxiliary simulator diagnostics may be incomplete. 24 known
non-failing invalid-frame warnings remain, origin uninvestigated. Full runner30336 complete.

Tested full-UI code **cda7fd4**, current records **a262e77**; product and unit-test code
**dc08ea8** has stable units753/753 and targeted32/32 at exit0. UI source changes since
dc08ea8 only stabilize test menu/scroll navigation. Archived STATE, relative links and
unchanged full-UI input checked. Await final independent artifact clearance, then merge/install.

Final independent [Claude review](../reviews/claude-units-review.md), authored46ad211, is
**CLEAR TO MERGE** after direct artifact inspection. Main fast-forward/push with this
records-only checkpoint; user explicitly requested install once complete and confirmed
phone unlocked/awake. Fresh signed build/install and launch verification follow.

## Installation — 2026-09-20

Merged/pushed main **8c71d27**. Fresh signed build from clean main8c71d27 (product/unit-test
code **dc08ea8**, full-UI tested **cda7fd4**) at `/tmp/wt-cardio-units-device-20260920`,
build exit0. Verified fresh debug dylib and new AppUnitSystem symbol, app/widget identities,
signatures and team X68M8SR6NA. Profiles remain September24 07:16:18 /07:16:20 UTC.
No model/schema change or history rewrite; prior private backup retained, no new backup claimed.

Installed **2026-09-20 01:04 EDT**, devicectl **exit0 / success**, installation UUID
`93A9DA94-2585-4C10-BA40-D0659559BDA4`, same bundle ID and container retained. User had confirmed
unlocked/awake, but subsequent remote launch was refused as **Locked** (CoreDevice10002 /
FBSOpenApplicationErrorDomain7), exit1. Process list contained no running app afterward.
Installed successfully; launch remains unverified, not an app-crash diagnosis. Asked user
to open WorkoutTracker manually. No reinstall needed solely for this lock error.

Evidence: main `work-record/ui-redesign/results/cardio-units-install/`: build script/log/exit,
binary-verification.json, install/launch logs/JSON/exits and processes.json. Build runner82268
finished. No test/build process remains. Physical acceptance remains ticket02.

## Fresh-session checkpoint — 2026-09-20

Main **6102b5d** contains this feature, installation records and the user-approved T8 targeted
verification policy. Product/test/config trees match installed main **8c71d27**. Re-read actual
stable-build/timing/units, settings-verified and full-ui exits: all 0; summaries show32/753/2/85
passed respectively, no failed/skipped tests. Initial focused exit65 remains preserved; its7
Cardio cases passed, followed by the corrected Settings pair and final full85 pass.
Install exit0/success and launch exit1/Locked rechecked. No active build/test job. No additional
app build/tests/device operation for this docs-only handoff. Launch/history and physical
acceptance remain [ticket02](02-device-acceptance.md); new session starts from STATE.
