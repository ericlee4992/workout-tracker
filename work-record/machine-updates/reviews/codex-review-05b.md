# Machine updates 05 · Independent review, round 2

Reviewed `e58c98ba..a0242c69` on `ericlee4992/machine-05-machine-photos`. App paths are relative to `WorkoutTracker/`.

## Findings

No new findings. All seven round 1 findings are resolved.

1. **Permission messages.** Both project configurations now describe local retention for the camera and library. I checked the two values in the built Debug app’s Info.plist. The camera component’s comment now distinguishes capture from storage by its callers.
2. **Removal and replacement.** `Domain/MachinePhotos.swift` clears the previous row’s data in the same save that changes the link. I repeated the round 1 probe using the production photo code with a minimal SwiftData owner and disposable SQLite stores. For both operations, a failed first save restored the original data and both sides of the relationship, including after a subsequent save and reopen. With the second save forced to fail, I discarded the context without saving again and reopened the store. Zero rows contained the old bytes. Remove left no current photo and Replace kept the new bytes. The sweep deleted one empty orphan, then zero on a second pass. It preserved both an unlinked row with bytes and a linked row with nil data. `App/WorkoutTrackerApp.swift:56–59` runs it during store preparation.
3. **Encoding failure.** `Features/Gyms/IdentifyEquipmentSheet.swift:230–233` calls the throwing encoder inside the creation closure. A failed encoding leaves no machine, exercise or photo, and retry succeeds. A saved attempt skips the closure when retrying hand-back.
4. **Replacement test.** The test now waits for a different photo row marker and confirms it after reopening the page. The marker requires a fixture flag plus the UI-test reset argument. It is empty in normal use.
5. **Consent captures.** I inspected the four updated consent images. The full retention fact is visible above Allow in light and dark at both default and AccessibilityL sizes.
6. **Equipment captures.** Both previously failing tests passed. The author’s light and dark AccessibilityL attachments show Hammer Strength and Leg Extension / Hammer clearly in separate shots. The default-size joint assertion remains.
7. **Evidence.** The ticket now records 60/60 for the original guard run, matching the bundle’s test count.

## Verification

WT-Redesign-2, iOS 27.3, Full plan with focused selections, `/tmp/wt-05-codex`. Simulator preparation and `git diff --check e58c98ba..a0242c69` exited 0. I checked suite counts, failures and skips in the result bundles. No tests failed or were skipped.

| Independent run | Result | Exit | Bundle |
| --- | --- | --- | --- |
| build-for-testing | Succeeded | 0 | `/tmp/wt-machine-05b-codex-build.xcresult` |
| Photo migration (3), life (11), kept copy (4), export (2), BackgroundModes (5), MachineDraft (28), StoreFormatGuard (5) | 58/58 | 0 | `/tmp/wt-machine-05b-codex-unit.xcresult` |
| MachinePhotoUITests (8) and both MachineRowOrder AccessibilityL captures | 10/10 | 0 | `/tmp/wt-machine-05b-codex-ui.xcresult` |

**Author’s evidence.** In `/tmp/machine-updates/runs/`, `t05-fix1.xcresult` passed 58/58 and `t05-ui-fix1.xcresult` passed 11/11 including the warm-up. Both status files record exit 0. `t05-server.log` shows 341/341 Vitest and 21/21 Node tests passing. The ticket records server exit 0. I found no separate numeric exit in that log.

**Runtime warning.** Both UI bundles report “Invalid frame dimension (negative or non-finite)” in `testAScannedMachineKeepsItsPhotoUntilItIsRemoved`. It also appeared in round 1. The test passed in both reruns. I did not isolate the source.

- **Verified** — Independent build, 58 unit tests, 10 UI tests, on-disk failure and recovery probes, updated captures and author’s test evidence.
- **Not verified** — Physical phone, real camera or library, spoken VoiceOver, deployed privacy page, or the separately deferred exercise-page timeout. The deletion check covers stored rows. It makes no claim about SQLite free pages or WAL contents.
- **Known flaky** — None observed in the focused runs.

Verdict: clear
