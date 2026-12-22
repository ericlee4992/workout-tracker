# Machine updates 05 · Independent review, round 1

Reviewed `2e2478e1..e58c98ba` on `ericlee4992/machine-05-machine-photos`. App paths are relative to `WorkoutTracker/`.

## Findings

1. **P1 — Both system permission messages still promise the photo is never saved.** `WorkoutTracker.xcodeproj/project.pbxproj:640,643,675,678`, `Features/Gyms/Scan/ScanSteps.swift:98–99`. Both Debug and Release set the camera and library purpose strings to end with “the app does not save it.” A first-time scanner can read the new consent and then see the opposite promise in the camera prompt. I verified both stale values in my built app’s Info.plist. The replacement picker also saves locally without AI. Update both keys in both configurations to distinguish AI identification from local retention, check the generated Info.plist values and extend the consent regression beyond the SwiftUI text. The old D34 comment in `Features/Gyms/LabelCameraView.swift:45–46` should limit its claim to what the camera component itself writes.

2. **P1 — Removing or replacing a photo can leave the original bytes permanently in the store.** `Domain/MachinePhotos.swift:38–71`, `WorkoutTrackerTests/MachinePhotoTests.swift:221–239`. The first save commits the unlink with the old JPEG intact. If the second save fails, `try?` returns success. Termination before another successful save loses the pending deletion. A crash between the two commits has the same effect. The machine no longer points to the old row, so neither Remove Photo nor the cascade can reach it. The existing failure test explicitly saves the same context again, masking this path. I ran the production `MachinePhotos` and `MachinePhoto` code with a minimal SwiftData owner, injected a second-save error and reopened a disposable SQLite store without another save. Remove left one unlinked row with the original bytes. Replace left two rows, one unlinked with the original bytes. Prefer one atomic change. If retaining two saves for screen refresh, clear the old row’s data in the first transaction and restore it with the link on first-save failure. Ensure cleanup can finish after relaunch. Test both operations with a failed second save, discard the context without another save and verify from a fresh one that the old bytes are gone.

3. **P2 — A failed JPEG encode silently creates a machine without a photo.** `Features/Gyms/IdentifyEquipmentSheet.swift:225–233,364–372`, `Features/Gyms/MachineDetailView.swift:390–396`. The result’s create closure passes `shown.flatMap(EquipmentPhoto.keepable)` to the same optional parameter used for typed machines. If JPEG encoding returns nil, Add succeeds without the promised photo and this machine has no Photo row to correct it. As replacement already does, guard the encoding inside the create closure and report a retryable failure before saving. Keep the check inside the closure so retrying hand-back of an already saved machine still skips creation. Inject a failed encoder and assert no new machine, exercise or photo, then one successful retry.

4. **P3 — The replacement UI test passes for a no-op.** `WorkoutTrackerUITests/MachinePhotoUITests.swift:99–111`. The Photo row already exists before the tap, and doing nothing also raises no alert. The domain test exercises replacement directly, so it cannot catch a disconnected button or stale thumbnail. Assert a change in the displayed fixture image after Choose Photo, using a test-only image identifier or comparing the stable thumbnail region, then verify it persists on reopening.

5. **P3 — Neither AccessibilityL consent capture shows the changed disclosure.** `WorkoutTrackerUITests/MachinePhotoUITests.swift:36–38,175–180`, `captures/05/t05-8-consent-{light,dark}-axl.png`. Both show only the full-photo and catalog facts above the pinned Allow button. The new retention sentence is below the visible content. Scroll until the entire text frame is above the bar, assert its bounds and capture again in both appearances. My light AccessibilityL rerun showed the same omission. The default captures show the new fact.

6. **P2 — The existing Equipment captures fail in both AccessibilityL appearances.** `WorkoutTrackerUITests/MachineRowOrderUITests.swift:193–205` at the reviewed tip. In both failure recordings the station wraps, and the fixed drags alternate between hiding “Hammer Strength” behind the bar and pushing “Leg Extension / Hammer” below the viewport. Both rows are present. Show each in order at AccessibilityL with its own visibility assertion and capture, retaining the joint check at default size. The author has since made this change in `7b1fffe6`. Rerun both failed captures before clearance.

7. **P3 — The subsequent ticket evidence overcounts the guard run.** `work-record/machine-updates/issues/05-machine-photos.md:107`, first bullet under Evidence added in `7b1fffe6`. Both the test log and `t05-guard.xcresult` show 60/60 across seven suites. Correct 61/61 to 60/60.

## Other checks

- **Migration.** I read the committed fixture in immutable mode. SQLite integrity passed. Its metadata hashes reproduce the build 23 fingerprint pinned at `6534e3ae` (`7084bb11…`). It has 2,126 rows in 24 entity tables, 15 machines (one archived, three with categories), eight workouts (one live), 31 entries and 73 sets. This verifies format and contents independently of the stated creation process. The comparison uses the original column list, type, quoted value and bytes in primary-key order, excluding Core Data’s `Z_ENT` and bookkeeping. The build 22 wrapper still excludes only the removed notes table. The fixture does not exercise nonempty rows in every table.
- **Storage.** The optional inverse, owner cascade, inline bytes and registration are additive. `StoreGate` calls `SafetyCopyLaunch.run` before opening the normal store. A failed copy gates the open. D10 archive and model correction preserve the relationship. Actual deletion cascades while history survives. There is no general orphan-photo recovery. The cache uses the photo UUID and pixel bucket. Replacements get a new UUID.
- **Scan and privacy.** Camera capture uses the preview crop, library input the selected image. Retake cancels and clears the request and photo, and stale answers are gated by request and session. Scan Another resets the attempt. New Machine and Ask AI share the scan commit path. Creation saves machine, exercises and photo together. A saved attempt bypasses creation on retry. Only the scan input is submitted for identification. I found no path from the stored JPEG or replacement to AI, feedback or export. Feedback attachments are explicitly user-selected. The v19 flag is true or absent and v18 can decode without it.
- **Consent.** D103’s choice to reuse the existing permission for unchanged AI transmission is consistent with the implementation. Returning users who saw the old no-retention promise won’t see the new disclosure. I recommend the proposed one-time notice before saving their next scan. The privacy page change is source only. The statement about removal depends on fixing finding 2.
- **Screens.** I inspected all 32 committed captures. The photo and symbol occupy matching squares, the setup row and confirmation wrap at AccessibilityL, and the menu has a label and hint. The thumbnails are decorative. The workout sheets and gym list top-align at accessibility sizes. Template and Deleted Machines still center the tile vertically in their inner stacks. The committed captures do not show those two lists or the Equipment sheet.

## Verification

I waited for `/tmp/machine-updates/runs/t05-scope.done`, checked that the app, project and tests matched `e58c98ba`, then prepared WT-Redesign-2 (iOS 27.3). Simulator preparation and `git diff --check 2e2478e1..e58c98ba` exited 0. Full plan with focused selections, two UI workers, `/tmp/wt-05-codex`. No skipped tests.

| Independent run | Result | Exit | Bundle |
| --- | --- | --- | --- |
| build-for-testing | Succeeded | 0 | `/tmp/wt-machine-05-codex-build.xcresult` |
| Photo migration (3), life (10), kept copy (3), export (2), format guard (5), safety copies (31), notes migration (6), machine draft (28), export (23), export fidelity (15) | 126/126 | 0 | `/tmp/wt-machine-05-codex-unit.xcresult` |
| MachinePhotoUITests including captures (8), MachineListUITests (11) | 19/19 | 0 | `/tmp/wt-machine-05-codex-ui.xcresult` |

The UI bundle recorded an invalid-frame warning in the scanned-machine removal and last-machine deletion tests. Both passed. This warning also appeared in ticket 04.

I inspected the author’s bundles and numeric status files under `/tmp/machine-updates/runs/`. No skips.

| Author’s bundle | Passed | Exit |
| --- | --- | --- |
| `t05-guard.xcresult` | 60/60 | 0 |
| `t05-unit.xcresult` | 1,533/1,533 | 0 |
| `t05-ui1.xcresult` | 5/5 including warm-up | 0 |
| `t05-cap1.xcresult` | 4/4 | 0 |
| `t05-ui-scope.xcresult` | 127/130 | 65 |

The third failure alongside finding 6 was `FloodlightExercisesUITests/testMachinePageExerciseRowOpensTheExercise`, the same query timeout recorded on the earlier baseline. It remains separately deferred. During my run the author advanced the branch to `7b1fffe6` and began correcting the permission strings and adding an Info.plist test. Those changes postdate the reviewed build and require verification.

- **Verified** — Independent build, 126 unit tests, 19 UI tests, fixture inspection, privacy strings in the built app, failed-delete probes, author’s bundles, failure recordings and committed captures.
- **Not verified** — Subsequent author fixes, real camera or library interaction, spoken VoiceOver, phone, server tests or deployed privacy text. No Gate S, phone backup, installation or deployment performed.
- **Known flaky** — None established in the focused run. Treat the two failed row captures as reproducible until rerun.

Verdict: not clear
