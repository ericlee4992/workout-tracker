# Exercise-presets 05 · Independent review, round 2

Reviewed `44928712..e41526b6` on `ericlee4992/presets-in-workout`. The post-Finish regression test passes. Two separate simulator probes reproduced a changed bar being overwritten and a deleted preset causing a new entry under None.

## Findings

1. **P2 · Answering Yes can undo a bar the user just selected.** `WorkoutTracker/Domain/WorkoutSession.swift:432` treats `prefilledAt` as evidence that every field is still inherited. A compatible same-unit bar selection or an explicit clear leaves the marker set at line 790. In a simulator probe using the built app and an in-memory store, I logged 135 lb on a 45 lb bar, added a draft and chose a 35 lb bar for it. Adoption succeeded and line 441 put the draft back on 45 lb. The total stayed at 135 lb, so the displayed plates per side changed from 50 lb to 45 lb. Preserve deliberate bar choices, including No bar, when reseeding. Test both cases alongside the existing inherited-weight and typed-reps cases.

2. **P2 · Selectorized does not establish that handles are fixed.** `WorkoutTracker/Domain/PresetSuggestions.swift:83` hides attachments for every selectorized model. The bundled Body-Solid S2CC Series II Cable Column serves Triceps Pushdown and Machine Biceps Curl. Its generated category is selectorized (`WorkoutTracker/Resources/SeedCatalog.json:559`), while the catalog source explicitly identifies it as a cable column (`docs/catalog-sources/group1-lifefitness-hammerstrength-precor-cybex-nautilus-startrac-bodysolid.md:599`). The Panatta 1MTH114 Adjustable cable station at catalog line 1022 is a second example. Scanning either hides Rope under More for a pushdown. Prefer reliable model-specific cable evidence when available, retain the fixed-handle Iso-Lateral Row behavior, and keep More available for ambiguous models. Test a real cable column and a real fixed-handle row. Change the blanket assertion at `WorkoutTrackerTests/PresetSuggestionsTests.swift:203` and the corresponding claim in D95. The 91 selectorized pulldown and 52 row counts describe loading type, not how many accept attachments.

3. **P2 · A delayed selection of a deleted preset can split a valid card to None.** `WorkoutTracker/Domain/WorkoutSession.swift:381` resolves the optional preset before checking entry liveness. A nonnil target whose exercise relationship is gone resolves to nil, the same value as a deliberate tap on None. On a frozen named entry, I deleted and saved the pending target, then delivered the choice to the built service. It returned a different entry with no preset and increased the workout from one entry to two. Guard the entry and workout before reading their relationships. Reject a detached nonnil target before reading it or applying the choice, including on Yes. Retain the explicit None action. Add a delete-and-save regression for a pending target and assert that the entry and set counts stay fixed.

4. **P2 · A failed adoption still gives the user no recovery message.** `WorkoutTracker/Features/ActiveWorkout/ExerciseEntryCard.swift:356` catches the restored domain error with only `assertionFailure`. After Yes, a debug build traps and a release build closes the question with the sets still under None. The sheet now correctly withholds its add callback when insertion fails, and the domain rollback test passes. Surface the adoption error on the card, retain enough information to retry safely, and test the visible failure and retry. Also check the selection path after adding to a draft card or answering No. Those paths still save directly after mutating the entry or inserting a split (`WorkoutSession.swift:390` and the final save in `split`), with no local undo if that save throws. Preserve unrelated pending edits when recovering. Also cover the sheet's failed insert so a later unrelated save cannot persist the failed addition and no selection callback fires.

5. **P3 · The History assertion does not identify the two recorded sets.** `WorkoutTrackerUITests/ExercisePresetUITests.swift:161` checks for the preset label and any text containing “75”. That passes if the first 70 × 8 set was lost or if the second set has the wrong rep count. Keep the new second-set interaction. Assert two completed rows with the exact weight and reps under Neutral grip. The detail already exposes `historySetLine` for each row at `WorkoutTracker/Features/History/WorkoutDetailView.swift:406`.

6. **P3 · The suggestion cache omits inputs that determine “Your names”.** `WorkoutTracker/Features/Exercises/ExercisePresetsSheet.swift:55` records other presets’ owner IDs. Lines 70–71 also classify them using each owner's name, tags and muscle group. If an owner changes from a row to a leg movement while the sheet remains alive, its custom name stays in the old group until reopening. Keep observation of the classification inputs in a view independent of the text field, or include the complete clues in the cache key. Test that editing an existing owner changes the offers without changing its ID. The previous quadratic computation is fixed. Building the current key for 2,000 loaded presets took about 5 ms per warm pass on the simulator, excluding rendering.

## Round-1 disposition

| # | Status | What changed |
|---|---|---|
| 1 | Post-Finish split resolved. Related stale-target case open. | The finished-workout guard prevents new entries. Finding 3 covers a deleted target in an ongoing workout. |
| 2 | Partial | The Hammer Strength Iso-Lateral Row now omits attachments from the first groups. Finding 2 covers the selectorized cable column. |
| 3 | Resolved | More stays collapsed when no group fits and opens on tap. |
| 4 | Partial | Yes retains ordinary same-entry carry and typed weights/reps. Finding 1 covers a manual bar change. |
| 5 | Resolved | Regression cases cover Flies, Crunches, Rear Delt and Cable Leg Curl without muscle metadata. |
| 6 | Partial | The UI test now logs the second set after creation. Finding 5 covers the remaining History assertion. |
| 7 | Resolved | SPEC documents the confirmed exception to splitting. D95 distinguishes cancelling adoption from undoing preset creation. Its equipment claim is covered by finding 2. |
| 8 | Partial | The sheet keeps the typed name on insert failure and withholds success. Adoption restores the snapshot and draft fields before rethrowing. Finding 4 covers error feedback and verification. |
| 9 | Resolved | The supplied AccessibilityL captures show the complete long name in the confirmation dialog and on a two-line chip. Children that fit keep their original measurement and placement proposals. |
| 10 | Performance issue resolved. Cache invalidation partial. | The matcher now deduplicates by normalized key and caches group calculations by clues. Finding 6 covers the sheet's dependency list. |

**Handoff note.** `docs/STATE.md:11` still sends a resuming agent to round 1. Update that first action when recording this verdict so it agrees with the header.

## Verification

| Independent run on WT-Redesign-2 | Result | Exit |
|---|---|---:|
| Prepare simulator and build for testing, Full plan | Build succeeded | 0 |
| Unit plan | 1,409 passed, 0 failed, 0 skipped. Includes the preset suites and stored-format guard. | 0 |
| ExercisePresetUITests, serial | 4 passed, 0 failed, 0 skipped | 0 |
| In-memory bar-change and deleted-target probes against the built app's domain code | Both reproduced the state changes in findings 1 and 3 | 0 each |

Derived data was at `/tmp/wt-presets05-codex`. The independent result bundles, logs and temporary probe sources are in `/tmp/exercise-presets05-round2.P00vEW/`. The bar probe used an inert notification scheduler. A separate deleted-entry probe returned safely. Finding 3 concerns a live entry with a deleted target preset.

I verified the independent counts with `xcresulttool` and inspected the author's four bundles under `build/results/`. The Unit bundle passed 1,409/1,409. The first UI bundle passed 3/4 with the documented History label-count failure. Its corrected rerun passed 1/1. The adjacent UI bundle passed 20/20. Accessibility evidence came from the supplied long-name screenshots and source inspection. Save-error feedback was reviewed in source and the adoption rollback in the Unit plan.

Verdict: not clear
