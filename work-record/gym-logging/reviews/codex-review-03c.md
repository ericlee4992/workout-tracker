# Gym logging 03 · Independent review, round 3

Reviewed `8dc6fe81..0cb56615` on `ericlee4992/gym-03-plates-per-side`. All four round 2 reproductions now pass. The remaining risks concern a refused Finish, old values routed through a bar, and the distinction between a temporary total and a recorded plate-machine choice. Paths beginning with `Domain/` or `Features/` are relative to `WorkoutTracker/`.

## Findings

1. **P1 — A rejected Finish can be committed by an unrelated save.** `Domain/WorkoutSession.swift:73–82,90–99,111–114,151–189`, `Features/ActiveWorkout/ActiveWorkoutView.swift:897–926,956–958`. I logged one selectorized set and left a second draft open. I let the rest save succeed, then made the isolated test store read-only when it received the final save. Finish threw. A fresh container still saw an active workout, the `.total` marker and both rows. The live context had already set `finishedAt`, stripped the marker and removed the draft. After restoring write access, saving only a note persisted the rejected Finish and draft deletion. Starting a replacement workout gave the same result. The screen's catch cannot reopen the activity with the in-memory finish stamp still present, and in release it falls through to reporting the default discarded outcome. The cleanup failure predates this diff. It now also loses the information needed to recognize a typed total.

   Preserve pending work first and make the finish mutations recoverable as a unit. Restore the running state, drafts and markers on refusal and return from the UI catch with a retryable error. Cover direct Finish, template resolution and stray replacement, including a subsequent unrelated save and fresh read. Keep the earlier-runtime restriction on rolling back linked insertions in mind for the replacement path. A store read-only from launch fails at the first rest save and misses this case.

2. **P1 — Picking a bar can turn an unknown weight into a one-side suggestion without retyping.** `Domain/WeightEntry.swift:84–88`, `Domain/WorkoutSession.swift:796–829,1018–1040`. I used a temporary build 24 fixture copy with the Incline prefill timestamp removed before migration to represent an entered 60 lb × 10. Move it to a rack, pick a 40 lb bar without editing the weight and log it. Change that rack's category to Plate-loaded, then Add Set and choose One side. The old 60 is now a grey **30 per side × 10**. The source still had nil `weightEntry`. The bar alone bypasses the unknown check and `wasOnBar` gives the copy a known-total mark. Correcting only reps also reproduced it. Clearing the bar before logging kept the new row empty. Typing 10 plates on the 40 lb bar legitimately produced a known 60. I also tested the production workout screen with a synthetic unlabelled 60 and the standard 45 lb bar. The box read 7.5. After logging, changing the category in the test host and tapping One side with all rows logged, the new row said “Plates per side, from the set before”, showed 30 and had an enabled check.

   Distinguish a weight actually entered on a bar from a newly attached bar over an ambiguous draft. Guard the transition before attaching the bar, preserving entered reps and requiring fresh weight input where needed. Keep the valid old-bar history case. Exercise the switch's automatic Add Set, a normal carry and preset adoption after reclassification. D108 promises that moving equipment alone cannot establish what an old number meant.

3. **P2 — A temporary bar marker can leak into history, both exports and the next workout's default.** `Domain/WorkoutSession.swift:184–188,891–894,1056–1061`, `Domain/ExportCollector.swift:517–532`, `Domain/WeightEntry.swift:168–177`. Log 45 per end on a 45 lb bar at a rack, then change its category to Plate-loaded before Finish. The running JSON and CSV omit the temporary marker. After Finish both contain `total` alongside a 45 lb bar on the 135 lb set. The next card starts on Total at 135. Changing the category just after Finish instead leaves the marker nil and defaults to 67.5 per side. No plate-machine choice was made in either run. The cleanup decides by the current machine category and skips the entire entry. The export checks for a bar only while the workout is live.

   Base retention and remembered choices on how the set was actually logged. At minimum exclude bar rows from persistence of the temporary total, from `lastUsed` and from the exported mode even after Finish. Check the converse too. A plate-machine set explicitly logged as Total lost its mode when the machine became selectorized before Finish, while one entered per side retained it. Test both orderings around Finish and compare stored rows, exports and the next card.

4. **P3 — Screenless prefill still saves a settled, unchanged total.** `Domain/WeightEntry.swift:99–106,121–129`, `Domain/PreviousPerformance.swift:321–329`, `Features/ActiveWorkout/WorkoutActivityCommands.swift:209–217`. I used Done on the preceding exercise. The next card had a typed total, one empty sibling and no matching history. On both selectorized and rack equipment, I observed three `ModelContext.didSave` events. After completion and rest, the third wrote the unchanged set. The same card without the empty sibling, and the plate-loaded control with one, each saved twice. The non-plate branch assigns `.total` to itself before the settled guard. Skip equal assignments or return early when already settled. Count saves through the command handler. The visible row's guarded `settleWeightEntry` already avoided the write.

## Earlier findings and review checks

- **Known versus unknown.** Migrated 60 × 10 stayed unlabelled and displayed 60 through the selectorized detour, direct move, split, failure/retry and category change. Selecting One side removed only the old weight and retained 10 reps on reopen. A 110 total typed on this build survived the category round trip and read 55 per side. The unit-only and preset controls retained unknown status. Unchecking and rechecking an unlabelled 45 did not seed it into the next workout. Add Set, switch and preset controls without the bar excursion stayed empty.
- **Commands and saves.** Screenless build 24 migration withheld Done on old grey pairs, including the completely filled two-row card. The typed control still logged 60 × 10 unlabelled. A refused Add Set restored the three existing pairs and left no extra row on disk. Stale Done was refused both when settlement failed and after a successful retry. All 486 undo steps across 162 combinations kept one mode and the correct totals in fresh contexts. In 36 settlement cases, a second guarded settle changed nothing. Selectorized, bar and plate Done controls logged 45, 135 and 90 respectively. The four full-app undo and typing probes passed. Undo during a 47.5 edit preserved 95 total after relaunch. The Live Activity host accepted the newly published command after a mode switch and the no-switch control. The isolated production screen retained the old 60 on the direct and indirect equipment routes, kept 10 reps when clearing the old weight, and saved a pending 45 per side as 90 before opening an unknown row.
- **Finish and exports.** Ordinary Finish stripped the temporary mark on free weights, selectorized, assisted and rack sets, including the bar. Both a new start and recovery correctly cleaned up a stray on success. One-side rows kept their totals and modes. JSON v20 round-tripped, the v19-shaped control decoded, and the CSV control was 52 columns wide.
- **Breakdowns.** All 1,206 original checks and all 240 targeted binary rounding boundaries now agreed. The same 64.085 lb total printed as 32.045 × 2 = 64.09 lb and 45 + 9.545 × 2 = 64.09 lb.

## Verification

WT-Redesign-2, iOS 27.3, derived data `/tmp/wt-gym03-codex`. I checked exit files, logs and xcresult summaries. No skipped tests. Bundle names expand to `/tmp/wt-gym03c-codex-<name>.xcresult`.

| Independent run | Result | Exit | Bundle |
| --- | --- | --- | --- |
| Simulator preparation, both diff whitespace checks, test-plan consistency | Passed | 0 each | — |
| Build for testing | 0 errors, 25 warnings | 0 | `build` |
| Unit plan, 49 selected suites | 679/679 | 0 | `unit` |
| PlatesPerSide 10, GreyPrefill 18, Barbell 3, two workers | 31/31 | 0 | `ui` |
| Full-app mixed undo, switch, typing and relaunch | 4/4 | 0 | `mixed` |
| Live Activity with silent presenter | 2/2 | 0 | `activity` |
| Old rows, equipment, reps and typing | 4/4 | 0 | `old_ui` |
| Old number via rack, category change and One side | 0/1, finding 2 | 65 | `rack_ui` |

Supplemental runners were serial and outside the checkout. I removed their simulator hosts. The nine round 2 diagnostic probes completed with exit 0. See `/tmp/wt-gym03c-codex-run-*.log`. Additional observations are in `/tmp/wt-gym03c-codex-{fail,finishcontrol,rack,rackcontrols,settle,prefill}.log`. These six completed with exit 0 and report observations rather than pass/fail assertions. I used isolated temporary stores only. An earlier SQLite trigger caused a Core Data abort and a lock attempt stalled, so I stopped that probe. Neither was used as evidence of app behavior. The final refusal test used the persistent store's read-only flag at the final save and independent reads before and after the subsequent edit.

**Author evidence inspected.** `/tmp/wt-gym03-u8-{A,B}.xcresult` passed 825/825 and 872/872, 1,697 distinct tests. `/tmp/wt-gym03-ui5-{1,2}.xcresult` passed 25/25 and 23/23. The logs show success and the ticket reports exit 0 for all four. Separate numeric author statuses were unavailable.

[GitHub run 51686106736](https://github.com/ericlee4992/workout-tracker/actions/runs/51686106736) finished successfully at `0cb56615`, with 1,697/1,697 tests passing. No flaky project failure observed locally.

**Not verified** on a phone, with VoiceOver audio or through a physical Lock Screen.

Verdict: not clear
