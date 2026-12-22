# Exercise-presets 05 · Codex review round 1

Reviewed `9da77103..44928712` on `ericlee4992/presets-in-workout`. Two cases matter most before merging. A delayed preset selection can write to finished history, and a scanned fixed-handle row offers cable attachments because the exercise’s generic equipment tags override the selected machine in practice.

## Spec and behavior

1. **P2 · A pending choice can add a draft to a finished workout.** `WorkoutTracker/Features/ActiveWorkout/ExerciseEntryCard.swift:93` checks only that the entry is attached. Finish keeps entries with completed sets. If Finish occurs before the add sheet’s dismissal, the adoption predicate rejects the finished entry and `choose` falls through to `choosePreset`. Tapping No at line 109 also calls that service directly. Its split at `WorkoutTracker/Domain/WorkoutSession.swift:492` inserts an entry and, after Finish removed the old drafts, a fresh set into the saved workout. Require a live entry with a live, unfinished parent and a still-valid selection when the action is applied. Test Finish between selection and dismissal or confirmation, then refetch and assert unchanged entry and set counts.

2. **P2 · Scanning a fixed-handle machine can put Rope and V-bar first.** `WorkoutTracker/Domain/PresetSuggestions.swift:75` treats an exercise’s generic cable tag as sufficient even when the selected model identifies different equipment. The bundled Hammer Strength Iso-Lateral Row maps to Seated Row, tagged both machine and cable. The actual matcher returns Attachment, Grip, Arms for both this plate-loaded model and a cable station. The catalog sweep at `WorkoutTrackerTests/PresetSuggestionsTests.swift:142` checks only the positive cable case. Give the active equipment priority over generic capability tags, retain a fallback for unknown equipment, and test this real model alongside a cable station serving the same exercise.

3. **P2 · Exercises with no fitting suggestions open with every suggestion visible.** `WorkoutTracker/Features/Exercises/ExercisePresetsSheet.swift:289` treats an empty primary list as permission to expand More. Crunch and Grip Trainer immediately show grips, attachments and foot positions. An exercise that has already used all its fitting names has the same problem. Keep More collapsed until tapped in both cases. Verify the initial and expanded states in the sheet. The domain test alone cannot see this behavior.

4. **P2 · Yes clears a valid same-workout prefill.** `WorkoutTracker/Domain/WorkoutSession.swift:417` clears every untouched draft with `prefilledAt`. Log 70 × 8 under None, add a set, then adopt a new preset. The draft loses the 70 × 8 it inherited from the very set just adopted. Doing the same steps with Add Set immediately after Yes retains the values. B1’s within-entry carry and cross-workout prefill share this flag (line 580). Recompute eligible inherited drafts using the adopted entry’s own completed work, keep user edits, and discard stale values from prior None history. Cover both orderings. The assertion in `WorkoutTrackerTests/ExercisePresetTests.swift:531` currently expects the loss.

5. **P2 · Some user-entered exercise names still choose the wrong groups.** `WorkoutTracker/Domain/PresetSuggestions.swift:103` misses “Rear Delt” without “Fly”. The singularization at line 193 turns “Flies” into “flie” and “Crunches” into “crunche”. Direct calls produced Grip and Arms for “Dumbbell Flies”, “Rear Delt” and “Crunches”. A separate fallback at line 121 appends handles to “Cable Leg Curl” when the optional muscle group is absent, even though the movement was already recognized as a leg curl. Cover the common aliases and plurals explicitly, and use the recognized leg/stance group when suppressing attachments. Add table cases with optional metadata missing.

6. **P3 · The new UI test ends before logging a set under the selected preset.** `WorkoutTrackerUITests/ExercisePresetUITests.swift:138` finishes immediately after adoption. It verifies the pre-existing set moved, but a regression affecting the next set would still pass. Add and complete a distinguishable second set after selection and verify both values under the preset in History. This covers the ticket’s explicit post-creation logging requirement.

7. **P3 · The product specification still promises every post-log switch splits the entry.** `docs/SPEC.md:34` contradicts the new D95 Yes path. Document the confirmed None-to-preset exception and link D95. Also clarify D95’s “Cancel changes nothing” wording for the confirmation dialog. When the user has already added a preset, Cancel keeps that preset available and leaves the entry’s prior assignment in place.

## Standards and reliability

8. **P2 · A failed save can look like a successful add or adoption.** `WorkoutTracker/Features/Exercises/ExercisePresetsSheet.swift:344` clears the field, signals success, hands back the inserted preset and dismisses after a helper that consumes the save error in release. `WorkoutTracker/Domain/WorkoutSession.swift:413` changes the relation, snapshot and draft values before a throwing save, and its caller handles the failure only with an assertion. A failed write can therefore change the displayed record group or leave changes for an unrelated later save. Complete the handoff only after persistence succeeds. Restore this operation’s pending changes on failure, preserve unrelated pending edits, and allow retry. Test insertion and adoption with a failing save.

9. **P2 · A single long preset can overflow the card at AccessibilityL.** `WorkoutTracker/Features/ActiveWorkout/ExerciseEntryCard.swift:296` wraps between chips, but `WrapLayout.swift:29` measures each child at its unconstrained width and `Features/Design/Look/Lists.swift:164` limits its text to one line. A user-entered name wider than the card extends past the available width with no horizontal scrolling at this size. The new “Your names” chips have the same constraint. Bound oversized chips to the available width and allow their labels to wrap. Verify with a long custom name. The supplied capture confirms that three short labels wrap correctly.

10. **P2 · Typing can repeatedly recompute suggestions across the whole preset collection.** `WorkoutTracker/Features/Exercises/ExercisePresetsSheet.swift:57` sorts and resolves all presets from the form body, which also observes the text field. `WorkoutTracker/Domain/PresetSuggestions.swift:136` repeatedly normalizes and scans the growing list of names. A local optimized Swift probe of the pure suggestion step took 24 ms for 100 distinct related presets and 308 ms for 400, excluding SwiftData access, sorting and rendering. Compute offers independently of text edits and deduplicate with a set of normalized names. Preserve deterministic display order and refresh on relevant preset or equipment edits.

## Other checks

- Adoption on the normal Yes path updates the live relation and frozen ID/name together. The frozen ID protects a named preset after deletion, and validation checks exercise ownership. Records, History, receipt and export consume the snapshot. The row’s prefill task observes the live preset ID, badge invalidation includes both IDs, and the Live Activity cache includes the badge inputs. The within-workout draft behavior is covered in finding 4.
- Swipe dismissal without an add leaves no pending choice. The folded card unfolds to reach its menu, and the shared sheet presentation survives a fold. Yes keeps the original superset entry. A normal No split carries a genuine superset group to the new adjacent entry.
- Inspected the final menu, sheet and AccessibilityL captures. The regular-size chip row still scrolls. The More action respects Reduce Motion. Empty, emoji-only and punctuation-only exercise names completed the matcher probe. The diff contains no stored-model edits, and the prototype symbol is absent from production sources.

## Verification

| Independent check on WT-Redesign-2 | Result | Exit |
|---|---|---:|
| Simulator preparation, then `build-for-testing` with Full, derived data at `/tmp/wt-presets05-codex` | Build succeeded | 0 |
| Unit plan | 1,403 passed, 0 failed or skipped. Includes ExercisePresetTests, PresetSuggestionsTests and StoreFormatGuardTests. | 0 |
| ExercisePresetUITests, serial | 3 passed, 0 failed or skipped. Includes add and adopt through History. | 0 |

Reviewer artifacts are in `/tmp/exercise-presets05-round1.EY45kO/` (`unit.xcresult`, `ui.xcresult`, build and run logs, and the matcher probe output). Counts were checked with `xcresulttool`. I also inspected the author's `build/results/ps05-unit2.xcresult` (1,403/1,403), `ps05-ui.xcresult` (22/23, the card-title count assertion), and `ps05-ui2.xcresult` (3/3 after that assertion changed).

The post-Finish and failed-save scenarios were traced in source. AccessibilityL evidence is the supplied short-name capture plus layout inspection. VoiceOver by ear, the full UI suite and a physical device were outside this run.

Verdict: not clear
