# Codex review 01 — Scan Machine without the permission page

Reviewed `8296886e..98d6e7d8` on `ericlee4992/scan-no-consent`. The scan flow implements D105. I found no regression in camera routing, sign-in, routine consent or storage. The help text and review record need corrections.

## Findings

1. **P2 — The revised help directs people to reinstall to reset a switch.** `server/src/pages.ts:223–225` and `:103–105`. Someone who previously allowed routine details and now wants to stop sending them is told to decline a prompt or reinstall. Deleting the app to do that removes on-device data, including workout and food history, as the same page explains at line 72. The equipment step always renders the “Allow sending routine details to OpenAI” switch, even when enabled (`WorkoutTracker/Features/Templates/AIRoutine/AIEquipmentStep.swift:207–234`). Remove the inherited reinstall advice from both revised paragraphs. Tell people to leave that switch off or turn it off in Ask AI for Templates. Keep the directions to type machines in and the explanation of when a scan sends.

2. **P3 — The new decision overstates when the gym list leaves the phone.** `docs/DECISIONS.md:383`, `docs/SPEC.md:63–64`. D105 includes New Machine among the entry points and says the list goes with the photo when D104 is on. With recognition enabled and machines present, scanning from New Machine still defaults to `.off` (`WorkoutTracker/Features/Gyms/NewMachineForm.swift:97–102`, `IdentifyEquipmentSheet.swift:89–93,114,403–411,460–461`). Only matching scans send a nonempty list. Qualify the statement for the workout, gym and Ask AI matching paths, and explicitly exempt New Machine. Keep the machine-list disclosure in the 06 draft until recognition ships.

3. **P3 — Two instructions still require approval of the removed page.** `work-record/machine-updates/issues/06-recognise-machine.md:34,56`. Following the deployment checklist still sends the next implementer to get consent wording approved, contrary to the updated status at line 7 and the measurement instructions. Mark those two requirements superseded by D105 or limit them to privacy-page approval. Historical runs and review notes can stay as written.

4. **P3 — The evidence reverses the bypass condition.** `work-record/scan-no-consent/issues/01-remove-scan-permission-page.md:80–82,124,135–138`. Reproducing the Terra tests *without* `-uiTestTerraNeedsConsent` would let the old fixture bypass the page and falsely pass a camera check. Say that **with** the flag the old page would block the shutter. Distinguish the returning-user YES/NO case from the NO/NO simulation and the bypassed Machines-tab capture. The New Machine captures have only default and AccessibilityL variants in the author’s attachment manifest, with no separate dark run. Limit the dark-theme claim accordingly. Scope `b4c20583` to the app and UI tests, since the revised server page first appears in `ca852e6e`.

## Checks against the brief

- All five sheet callers converge on the same step selection. A normal appearance calls `start()`, as do reset and sign-in dismissal. Sign-in wins while signed out. “Not this one” restores the previous answer and choices locally, skipping sign-in without resending. A retake clears `resumed`. Both photo callbacks use the same client guard. With no token there is no production client and no upload. The fixture substitutes a viewfinder, so I checked the real camera’s `started` condition in source.
- Searched app, tests, scripts and docs for all nine removed identifiers and keys. No executable app read, write or remaining gate uses either old preference. Resetting only the live routine key is correct. The routine switch, generation guard, cancellation and fixture bypass remain in place. `AskAIUITests` checks that the switch stays off and generation unavailable after scan cancellation and failure. I inspected the unchanged on/off assertions in `FloodlightAIRoutineUITests`.
- By inspection of `8296886e`, the dedicated Ask AI, gym, workout and signed-in Floodlight checks would fail before the shutter appeared. The old workout gate also required list permission for a returning photo consenter. The non-fixture signed-out Floodlight scan would encounter consent before sign-in. The separate Machines-tab screenshot at `MachineRecognitionUITests.swift:273–288` and signed-out AI-access capture use the bypass. The dedicated workout test covers both buttons with the bypass disabled. NO/NO simulates the old defaults’ Boolean values, not physical absence of the keys. I did not run the new tests against the base.
- Inspected all ten committed Default and AccessibilityL captures. The camera and sign-in controls are visible. The README, D56/D59/D60/D103/D104 amendments, deferred fallback, pending deployment, measurement guide and 06 privacy draft reflect the decision. The server source preserves 05’s local-copy wording and the effective date. Recognition defaults off, so the current page correctly omits the list. Nothing was deployed.

## Verification

Prepared WT-Redesign-2 (`EB4328A1-87BD-4850-A3B2-A6E604701F1C`, iOS 27.3) with `scripts/prepare-test-simulator.sh`, exit 0. Used `/tmp/wt-scan-no-consent-codex` for derived data. Logs, exit records and result bundles are in `/tmp/scan-no-consent-review.ZTs4CX/`. Read the build result, both test summaries and test trees with `xcresulttool`.

| Independent run | Result | Exit |
|---|---|---|
| `xcodebuild build-for-testing`, Full | Succeeded, 0 errors, 39 warnings, `build.xcresult` | 0 |
| `test-without-building`, Unit | 1,578/1,578, zero skipped, `unit.xcresult` | 0 |
| `test-without-building`, Full, five classes, parallel YES, two workers | 79/79, zero skipped, `ui.xcresult` | 0 |
| Server `npm run typecheck` | Passed | 0 |
| Server `npm test` | Vitest 365/365 in 11 files, Node 21/21 | 0 |
| `git diff --check 8296886e..98d6e7d8` | Clean | 0 |

UI counts were FloodlightScan 21, MachineRecognition 13, FloodlightAIAccess 6, MachinePhoto 8 and AskAI 31. All five StoreFormatGuard tests passed, including `theStoredStructureIsTheApprovedOne()`. The fingerprint remains `3ce4f9264ad072bec5a1d22768c279c435acc6c732bb26c1ac7fc55a192e0166`.

Independently read the author’s `/tmp/scan-no-consent/{unit,ui}.xcresult` summaries and test trees, `status`, build and server logs and attachment manifest. WT-Floodlight passed 1,578/1,578 and 79/79, both recorded exits 0. The logs show a successful build and 365 + 21 server passes. Both UI bundles contain 16 invalid-frame warnings without source locations. I could not attribute them to this change.

**Verified** — Simulator build, Unit, five focused UI classes, server typecheck and tests, captures and source review.

**Not verified** — Physical camera or phone, live accounts or service, deployed pages, and UI classes outside the requested five.

**Known flaky** — No failures or retries observed in this run.

Verdict: not clear
