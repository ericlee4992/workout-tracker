# Scan unknown machine 02 — independent review, round 1

Reviewed `02cf518b..5d39ea73` on `ericlee4992/machine-row-order` against D98 and ticket 02.

## Findings

1. **P2 — The pill counts stored IDs before resolving them.** `WorkoutTracker/Domain/MachineDraft.swift:340` requires exactly one stored ID, while the list and the tap count surviving exercises. In a SwiftData simulator probe, Hammer referenced Leg Extension and a second exercise I deleted. The row read “Leg Extension / Hammer” and tapping resolved only Leg Extension. The pill’s guard returned nil, leaving it labeled only “Hammer”. Resolve the offered IDs before deciding whether the pill has a single exercise. Cover a live entry on this machine with one surviving and one dangling ID.
2. **P2 — Switching machines can carry a stale exercise name onto the new pill.** `WorkoutTracker/Features/ActiveWorkout/ExerciseEntryCard.swift:632` reads a cached string, and the task at line 621 is keyed only by the offered exercise UUID. I mounted the production card for a different exercise, confirmed “Atlas Press / Hammer”, renamed Atlas Press to Orion Press, then selected Nautilus, which offers the same UUID. The card rendered “Atlas Press / Nautilus”. Its machine line updated while its exercise line kept the old name. Read the live exercise name through an observed record or a shared, observed exercise lookup. Cover a rename while the card stays mounted and the entry’s own exercise differs.
3. **P2 — Conflicting exercise rows with the same UUID produce different titles across screens.** `WorkoutTracker/Features/Gyms/GymDetailView.swift:21` takes the first exercise in name order. The sheets take the first unsorted row, and `WorkoutSession.exercisesFor(machine:)` takes the first match from its own fetch. The schema permits repeated UUIDs. With two saved rows named “Z Press” and “A Press” sharing one UUID, my probe reproduced “A Press” in the gym lookup, “Z Press” in the sheets, and “Z Press” from the tap. Use a shared, deterministic rule for resolving conflicting records in the lists, pill and tap path. Test both insertion orders. Repeated IDs within a machine’s list already deduplicate correctly.
4. **P2 — Same-label catalog machines can change order.** `WorkoutTracker/Domain/MachineDraft.swift:351` breaks title ties by subtitle and then UUID, even when the list contains no D98 rows. Two catalog machines labeled “Press” appeared in the previous `gym.activeMachines` order as “Z Press”, “A Press”. The new sort reversed them. This matters when someone distinguishes two same-named stations by their second lines. Preserve incoming order for equal displayed titles, or preserve the previous ordering explicitly for lists without D98 rows. Add a same-label regression with distinguishable subtitles.
5. **P3 — The typed-machine fixture bypasses the guided tour’s opt-out.** `WorkoutTracker/Domain/DesignSampleFixture.swift:312` omits `launchVariants` from its condition. With the reset, design-sample, and typed-machine flags enabled, calling `seed(launchVariants: false)` created Hammer, Nautilus and Hammer Strength in the base sample. The guided tour calls that path to get its base world. Gate the addition on `launchVariants && typedMachinesIsEnabled` and cover the opt-out with the flags present. The UI-test reset gate still protects the user’s store.
6. **P3 — The AccessibilityL Equipment captures skip the model-less station.** `WorkoutTrackerUITests/MachineRowOrderUITests.swift:160` scrolls to Nautilus. In both checked-in appearances, the first Equipment image shows the head of the list and the second starts around Lat Pulldown. Neither shows the “Hammer Strength / Lat Pulldown, Seated Row” station alongside “Leg Extension / Hammer” and a catalog row, as requested in acceptance criterion 4. Frame the Hammer Strength through Leg Extension rows, verify that their labels are visible inside the sheet, and retake those two captures. The Add Exercise AccessibilityL captures already show that comparison.

## Other review checks

- The four lists use the shared row rule. A model-less machine cannot satisfy `CableStation.contains`, so passing an empty station-wide list there is valid. Distinct exercise IDs with the same name still represent two exercises. D93 additions participate in the count. The gym’s Exercise and Body area groups still come from the offered exercises, and the full-catalog chooser keeps its existing search behavior. On a failed tap-time fetch, both existing selection handlers still convert the error to an empty list and open the full chooser (`AddByMachineSheet.swift:168` and `TemplateMachinesTab.swift:113`).
- The checked-in captures show the intended visual and spoken order for the standard one-exercise fixture, including a wrapping “Machine Shoulder Press” title at AccessibilityL. The explicit template-row label speaks both lines for D98 rows. The Equipment UI test bounds the lower label to the sheet, but finds the upper label app-wide by coordinates (`MachineRowOrderUITests.swift:101`). A query scoped to the machine’s row would prove both labels belong to it. Its catalog assertion at line 122 checks presence only.
- Production changes read existing values. The schema, stored machine labels, frozen snapshots, and History writers are unchanged. The machine page, scan confirmation and template captions still name the physical machine as the ticket specifies. Ask AI’s informational saved-machine strip also displays label-only chips (`AIEquipmentStep.swift:97`), outside the four row lists named by D98.

## Verification

Independent runs used WT-Redesign-2 (`EB4328A1-87BD-4850-A3B2-A6E604701F1C`) and the app built in `/tmp/wt-sum02-codex`. Logs, exit-code files and result bundles are under `/tmp/wt-sum02-review.ZaBzna/`.

| Independent check | Result |
| --- | --- |
| Simulator preparation and `xcodebuild build` | Both exited 0 |
| Full Unit plan | 1,432/1,432 passed, zero skips, exit 0. `unit.xcresult` |
| Serial UI run | `MachineRowOrderUITests` 7/7 and `NewMachineUITests` 10/10 passed, zero skips, exit 0. `ui.xcresult` |
| Supplemental SwiftData probe | Exit 0. Reproduced findings 1, 3, 4 and 5. `probe.log` |
| Supplemental hosted card test against the reviewed app | 1 test failed on 2 assertions, exit 65. The rendered card kept the old name after a rename and switch, then showed only the Model after adding a dangling ID. All three screenshots are in `card-probe.xcresult`. |
| Test-plan consistency and `git diff --check 02cf518b..5d39ea73` | Both exited 0 |

**Verified** — Inspected the author’s four result bundles. `/tmp/wt-mro-unit.xcresult` passed 1,432/1,432 and `/tmp/wt-mro-ui7.xcresult` passed 7/7. The broader run, `/tmp/wt-mro-ui8.xcresult`, passed 79/80 and exited 65.

**Not verified** — VoiceOver by ear and physical-device use.

**Known flaky** — The author’s broader run failed in `FloodlightGymsUITests.testCaptureEditorsDarkDefault` at the catalog picker’s search assertion. Its two isolated repetitions passed in `/tmp/wt-mro-ui9.xcresult`.

Verdict: not clear
