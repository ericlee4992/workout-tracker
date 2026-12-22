# Machine updates 03 · Independent review, round 1

Reviewed `0c47d33d..ecfb3cd3` on `ericlee4992/machine-03-cleaner-pages` against D96, D98, D99, D101 and both drawings. App paths below are relative to `WorkoutTracker/Features/Gyms/`.

## Findings

1. **P2 — A previous choice silently returns when a shared name is retyped.** `MachineDraftFields.swift:387–399`, `WorkoutTracker/Domain/MachineDraft.swift:77–89`. Choose the Shoulders version of “Press”, clear the field, then retype “Press” intending to choose the Chest version. The binding changed only the string. The old ID becomes valid again, both options disappear, and Add can use the previous choice. On New Machine the first row has no ✕ and an existing name now has no status, so there is no visible way to correct the choice there. Invalidate the ID when the normalized text departs from the picked name, keeping cosmetic edits intact. Test pick → clear → retype → choose the other ID on both pages.

2. **P2 — A scan can display another exercise’s body part.** `MachineDraftFields.swift:173–178,218–219`, `IdentifyEquipmentSheet.swift:187–190`. The match uses the current text but the tag and offers look up the first option with the resulting UUID alone. With “A Press” (Chest) and “Z Row” (Back) sharing a UUID, typing “Z Row” shows Chest when A sorts first. Reversing the options shows Back. Shared UUIDs are a supported store case (`WorkoutTrackerTests/MachineRowTextTests.swift:149–163,178–201`). Resolve the exact name and ID together for display. Use the existing deterministic tie-breaker for identical name/ID pairs and avoid repeated IDs in the chip list. Check both fetch orders and retain the existing distinct-ID chooser tests.

3. **P2 — Small text shrinks rows below the 44 pt minimum.** `MachineDraftFields.swift:34,91,263,299,345`. The minimum itself scales down. An isolated SwiftUI sizing check on iOS 27.3 at a 335 pt card width measured the add row at 35, 40 and 42 pt for Extra Small, Small and Medium. The exercise and Model rows measured 40, 42 and 43 pt. Clamp the scaled height with `max(44, scaledHeight)` for all four row types and test below the default text size.

4. **P2 — Retake is still available while editing at accessibility sizes.** `Scan/ScanResultStep.swift:60,70,100–104`, `IdentifyEquipmentSheet.swift:255–260`. Only the pinned version checks focus. A user editing the Model can reach the accessibility version at the end of the scroll and discard the edited draft while the keyboard is up. Also, if a previously unidentified scan was saved but hand-back failed, the locked hero still says “Fill it in, or retake the photo” although neither action is available. Use the same unlocked, unfocused condition for both buttons and omit the edit/retake instruction when locked. Check existence with focus, reachability after keyboard dismissal and the locked retry state.

5. **P3 — The checked-in dark captures show an earlier design.** `work-record/machine-updates/issues/03-cleaner-pages.md:88–97`, `WorkoutTrackerUITests/NewMachineUITests.swift:251–259`. Only the light captures were refreshed after `0ef06efb`. The dark filled form still shows “Chest” under an existing name, the dark station omits “Up to 6”, and the dark AccessibilityL hero stacks the photo above the title. Both final test bundles show the corrected design. Replace the dark set from a final run. At AccessibilityL the one swipe also stops before the last two category buttons and Retake. Scroll until Retake is hittable and capture that state too.

## Other checks

- All five routes reach `IdentifyEquipmentSheet` and its single result step. The station answer requires the Terra fixture, which also requires the reset flag. The proposed IDs do not enter a production answer.
- The title uses the current trimmed Model except for the explicit unidentified case. An empty answer remains unidentified when a seed or subsequent typing supplies the Model. A generic proposal with no Model asks for it. The catalog warning still depends on the current link. A user-made exercise without a body area gets no invented tag.
- Removing the only filled scan row replaces it with one empty row and breaks the link for a catalog exercise. Removal and editing use row IDs. Add checks capacity at render and on tap. Blank rows occupy slots and longer catalog lists retain their capacity. The saved-attempt lock, retry and isolated creation paths remain in place.
- The category buttons toggle in place, expose full labels and the selected trait, and retain the Category header. The layout wraps before calling `levelled` when the total is too wide. That helper preserves intrinsic widths on an overfull input and cannot alone guarantee the requested sum. With stand-in ideal sizes, 19,450 arrangements produced no overlapping or out-of-bounds frames.
- The changed assertions reflect the removed copy. The tests still verify the actual logged exercise and machine, the new-name status, the scan’s body area and the hero’s model, category and gym. The new six-row test should also tap ✕ and assert that the disabled Add button re-enables, then re-disables after adding a row.

## Verification

WT-Redesign-2, iOS 27.3, Full plan with focused selections, `/tmp/wt-03-codex`, diagnostics collection disabled. Simulator preparation and `git diff --check 0c47d33d..HEAD` exited 0.

| Independent run | Result | Exit | Result bundle |
| --- | --- | --- | --- |
| build-for-testing | Succeeded | 0 | `/tmp/wt-machine-03-codex-build.xcresult` |
| MachineDraftTests | 25/25 | 0 | `/tmp/wt-machine-03-codex-unit.xcresult` |
| NewMachine (14), FloodlightScan (21) | 35/35 | 0 | `/tmp/wt-machine-03-codex-ui.xcresult` |
| AskAI scan during routine setup at default and AccessibilityL | 2/2 | 0 | `/tmp/wt-machine-03-codex-routine.xcresult` |

I checked the author’s status files, UI selection and result bundles in `/tmp/machine-updates/runs/`. The Unit plan passed 1496/1496 in `t03-unit1.xcresult`, exit 0. The eight selected UI classes or parts thereof passed 62/62 in `t03-ui1.xcresult`, exit 0. No failures or skips. I compared the two drawings, all 28 checked-in captures and final test attachments, including the dark screens in finding 5.

The isolated Swift checks used the checkout’s matching, editing, removal and category layout logic. The simulator sizing check used offscreen SwiftUI equivalents of the relevant row modifiers across Dynamic Type sizes. These checks exited 0. They do not constitute end-to-end UI tests of the findings.

- **Verified** — Independent build, 25 unit tests and 37 UI tests passed with no skips.
- **Not verified** — Spoken VoiceOver output, a physical camera, real AI replies, a live failed hand-back or every device and text-size combination.
- **Known flaky** — None observed in the reviewed selection.

Verdict: not clear
