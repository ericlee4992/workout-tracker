# Scan unknown machine 02 — independent review, round 2

Reviewed `5d39ea73..c434fe6f` on `ericlee4992/machine-row-order`. Two cases still allow a machine to resolve to different exercise records.

## Findings

1. **P2 — Reopening the same store can change which exercise a tap selects.** `WorkoutTracker/Domain/MachineDraft.swift:365` breaks equal-name ties using `String(describing: persistentModelID)`. That string contains a process-dependent object-ID value before the stable store URI. I saved two exercises named “Press” with the same UUID, one weighted and one assisted, and called `WorkoutSession.exercisesFor(machine:)` from ten fresh simulator processes against the same file. Seven selected the weighted row and three selected the assisted row. The native `PersistentIdentifier` comparison selected the same row all ten times. Use `candidate.persistentModelID < held.persistentModelID` for the tie. Add a regression with equal names and UUIDs that asserts the selected persistent record against the native minimum.
2. **P2 — The gym can group a machine under the wrong body area.** `WorkoutTracker/Features/Gyms/GymDetailView.swift:285` builds section metadata from the first row in its query, while the tap uses `ExerciseByID.resolve`. In a hosted test with equal-name, equal-UUID records, the production gym screen placed “Press 1 / Hammer” under **Chest**, but the tap selected the **Back** exercise in the same process. Build the section metadata and the section’s history-ID filter from the same resolved records used for the row and tap. Add a Body area grouping regression that checks the heading against the selected exercise’s muscle group.

## Round-one rechecks

- With Leg Extension and a deleted exercise ID on Hammer, both the list and tap resolved only Leg Extension. With “A Press” and “Z Press” sharing one ID, the gym title, both sheet lookups, and tap all selected A Press.
- The original hosted card test passed. With a different exercise on the entry, it showed “Atlas Press / Hammer”, then “Orion Press / Nautilus” after the rename and switch. Adding a dangling ID kept “Orion Press / Nautilus”.
- The two catalog machines labeled “Press” retained the same incoming order, Z Press then A Press. The new sort uses the input index when the displayed titles tie.
- With `-uiTestReset -uiTestDesignSample -uiTestDesignTypedMachines` present, `seed(launchVariants: false)` added zero typed machines.
- Both checked-in AccessibilityL Equipment captures now show Hammer Strength with its exercises, Leg Extension over Hammer, and catalog machines together. The separate Nautilus captures show the full exercise title wrapped above the model.

## Verification

Independent runs used WT-Redesign-2 (`EB4328A1-87BD-4850-A3B2-A6E604701F1C`) and the app built in `/tmp/wt-sum02-codex`. Result bundles, logs and scratch probes are under `/tmp/wt-sum02b-review.qJYSjR/`.

| Independent check | Result |
| --- | --- |
| Simulator preparation, build, test-plan consistency, and diff whitespace checks | All exited 0 |
| Full Unit plan | 1,435/1,435 passed, zero skips, exit 0. `unit.xcresult` |
| Serial UI run | `MachineRowOrderUITests` 8/8 and `NewMachineUITests` 10/10 passed, zero skips, exit 0. `ui.xcresult` |
| SwiftData rechecks and ten fresh-process reads of a single on-disk store | Exited 0. Selection outcomes are in `probe.log` and `tie-1.log` through `tie-10.log`. |
| Original hosted card test and a separately hosted gym test with differently named records (“Press 2” / “Press 10”) | 2/2 passed, exit 0. The rendered gym grouped this distinct-name case correctly. `card-probe.xcresult` |
| Hosted gym test with equal-name records and conflicting body areas | 0/1 passed, exit 65. The captured screen and selected record reproduce finding 2. `equal-group.xcresult` |

**Verified** — Inspected the author’s bundles. `/tmp/wt-mro-t2.xcresult` passed 1,435/1,435 and `/tmp/wt-mro-ui11.xcresult` passed 8/8. The broader UI run passed 38/39 and exited 65 in `/tmp/wt-mro-ui12.xcresult`.

**Not verified** — Physical-device behavior and VoiceOver by ear.

**Known flaky** — The author’s broader run failed in `FloodlightLiveUITests.testCaptureLiveChartLightAccessibility` while waiting for the variation picker. Both isolated repetitions passed in `/tmp/wt-mro-ui13.xcresult`.

Verdict: not clear
