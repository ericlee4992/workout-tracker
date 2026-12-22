# 01 — Scan Machine opens without the "Allow and continue" page

Type: feature
Status: **done** — Codex round 2 clear, merged into `main` 2026-12-21 (in build 24, uploaded 2026-12-21; privacy words deployed 2026-12-21)
Driver: Orca
Implementer: Claude; Reviewer: Codex (T6, the `review-round` skill). Codex reviewer: `term_252e8915-f2d3-42fb-9e5b-600593fbc401` (new: the 06 one was in a removed worktree).
Branch: `ericlee4992/scan-no-consent`, worktree `~/orca/workspaces/Health App/scan-no-consent` (made off `main` `8296886e`; removed 2026-12-21, branch kept).

## The user's decision (2026-12-21)

Looking at the Scan Machine permission page ("Send equipment photos and this gym's machines to OpenAI?" →
**Allow and continue**), the user said: "we can just get rid of the allow and continue page because users of the app
would already be aware of the use of openai". They were given three choices: (1) remove it completely, (2) replace it
with one line of small text on the camera screen, (3) keep it. They were told about the risk first: Apple's App Review
Guideline 5.1.2(i) asks apps to disclose sharing personal data with third-party AI and get permission first, and a gym
photo can include people or screens; external TestFlight builds get Beta App Review and the App Store gets full review.
They chose **option 1**: "for the removing allow and continue page can we do option 1".

## What changes

- Tapping Scan Machine (every entry point: Machines tab, a gym's page, Add Exercise in a workout, New Machine's scan)
  goes straight to sign-in when signed out, otherwise straight to the camera. No permission page ever shows: not
  the first-time photo page (`TerraAccess.photoConsentKey`), and not D104's machine-list page
  (`machineListConsentKey`) when recognition is on.
- Remove `ScanConsentStep` and everything that exists only for it (the `.consent` step, `needsConsent`, the two
  `@AppStorage` flags in `IdentifyEquipmentSheet`, the scan's half of `bypassesConsent` and `-uiTestTerraNeedsConsent`,
  the launch-argument code in `WorkoutTrackerApp` that sets/clears those two keys). Check every caller and doc comment;
  nothing gated on these keys may be left unreachable or always-false.
- Old installs carry `openai.photoConsent.v1` / `openai.machineListConsent.v1` in UserDefaults: harmless; reading them
  is gone. Say so in a comment where the constants were.

## Not in scope (keep as they are)

- The AI routine planner's "Allow sending routine details to OpenAI" checkbox and `routineConsentKey` (the user was
  offered the same change and did not take it). Don't break the UI tests that use it.
- Sign-in, the camera, every page after the photo, the server's scan request. No SwiftData change: the stored-format
  fingerprint must stay `3ce4f926…`.

## Words the public reads

- `server/src/pages.ts`: the privacy/help text says "The training features ask your permission the first time and
  remember your answer" and "decline the AI features' permission prompts". Rewrite so it is true: a machine photo
  (and, once recognition is on, the gym's machine list) is sent when you take or choose the photo; only the routine
  planner asks first; to avoid sending, don't scan (add machines by typing). Keep the not-yet-deployed wording from
  machine updates 05 intact. **Do not deploy** — deploying is the user's call; record it as pending with 05's wording.
- The machine-updates 06 privacy **draft** (see `work-record/machine-updates/issues/06-recognise-machine.md` and
  `measure-06.md`) and the "approve the consent wording" to-do: drop the consent half, keep the privacy-page half.
- README, SPEC (the AI equipment recognition lines and D104's consent sentence), DECISIONS: add **D105** reopening D56's
  "after explicit photo consent", D59's "photo consent stays before the camera", D104's machine-list consent, and D60
  where it describes AI consent — with the user's words and the Apple-guideline risk they accepted. Mark the old
  lines amended, as D56 was by D103.
- Add a line to deferred work: if Apple's review flags 5.1.2(i), the fallback is option 2 (one line on the camera page).

## Done when

- Default and AccessibilityL captures, signed in: Scan Machine → camera, from the Machines tab and from a workout's
  Add Exercise; signed out: → sign-in. Saved under `work-record/scan-no-consent/captures/`.
- Tests: update the UI tests that tapped `allowAIPhotos` for the scan (FloodlightScanUITests, MachineRecognitionUITests,
  FloodlightAIAccessUITests, MachinePhotoUITests; AskAIUITests/FloodlightAIRoutineUITests only where they touch the
  scan) and add one that proves no consent page appears on a fresh install (the old key absent). Scope per
  DEVELOPMENT → Verification scope; `xcodebuild build` green; server tests if `pages.ts` changes have tests.
- Codex `Verdict: clear`, then `git merge --ff-only` into `main`, push, GitHub Tests/Server green, STATE updated
  (the pending deploy and the TestFlight note), this ticket's evidence block (Verified / Not verified / Known flaky).
- Then tell the user in plain language, and that the worktree can be removed from the home checkout.

## Comments

## Progress

Status: **review clear (round 2), merged into `main`.** Base `8296886e` (`main`); code `b4c20583`, docs on top.

- **Code.** `ScanConsentStep` (with its `ScanFactRow` and `ScanFlowConnector`, used nowhere else) is gone from
  `Scan/ScanSteps.swift`. In `IdentifyEquipmentSheet`: the `.consent` step, `needsConsent`, both `@AppStorage` flags, the
  `identify` guard and the `onChange(of: consent)` are gone, and `onAppear` always calls `start()`. The first step is now
  sign-in (signed out) or the camera. `TerraAccess` drops `photoConsentKey` and `machineListConsentKey`; a comment there
  says old installs keep the two keys, unread and harmless. `bypassesConsent` and `-uiTestTerraNeedsConsent` stay, but
  only for the routine planner's switch (`AIRoutineSheet`, the one caller). `WorkoutTrackerApp` no longer clears or sets
  the two keys (UI-test reset, the Settings fixture), and `-uiTestPhotoConsentGiven` is gone. The comments in
  `ScanPieces` and `MachineRecognition` are updated. No SwiftData change.
- **UI tests.** Each changed test (two captures excepted, see Evidence) now asserts the camera (or sign-in) comes first and that `allowAIPhotos` is absent, in
  the same launch setups where the page used to show (`-uiTestTerraNeedsConsent`, which turns the fixture's bypass off;
  the old tests asserted the page there):
  - `AskAIUITests`: `testPhotoConsent{Default,Accessibility}` → `testScanOpensTheCameraWithNoPermissionPage{Default,Accessibility}`.
    This is the fresh-install test: New Machine's scan, with both old keys read as `NO` through the argument domain.
    `testRoutineScannerConsentAndFailureKeepPreferences` → `testRoutineScannerOpensTheCameraAndFailureKeepsPreferences`,
    where the routine's own consent switch is still off.
  - `MachineRecognitionUITests`: `testTheConsentNamesTheMachineList` → `testAWorkoutScanOpensTheCameraWithNoPermissionPage`.
    It uses recognition on, `photoConsent YES` and `machineListConsent NO` (the returning user D104 asked again), and
    covers both workout entry points: beside Add Exercise, and Add Exercise → Machines. Its captures now show the camera
    from the workout and from the Machines tab.
  - `MachinePhotoUITests`: `testTheConsentSaysACopyStaysOnThePhone` → `testTheGymPageScanOpensTheCamera`. The capture
    "8-consent" is now "8-camera".
  - `FloodlightScanUITests`: the capture flow opens on the camera. The signed-out block no longer taps through an
    optional page.
  - `FloodlightAIAccessUITests`: "ai06-scan-consent" is now "ai06-scan-camera".
  - `FloodlightAIRoutineUITests` does not touch the scan, so it is unchanged.
- **Public words.** `server/src/pages.ts` (**not deployed**; 05's machine-photo wording is untouched, and so is
  `POLICY_EFFECTIVE_DATE`):
  - The AI paragraph now says: "Only building a week of templates asks your permission first … Identifying a machine
    has no separate prompt: the photo is sent when you take it or choose it, and you can always add a machine by typing
    it in instead."
  - The "Your data" bullet now says: "To stop sending data to OpenAI, add machines by typing them in rather than
    scanning them, leave Ask AI for Templates' “Allow sending routine details to OpenAI” switch off (or turn it off) …" — no reinstall advice (codex-review-01 #1).
  - D104's machine-list sentence is kept as the 06 draft, not in `pages.ts`, because recognition is off and the page
    must match what ships (D104).
- **Docs.**
  - D105 is added. D56, D59 (Scan), D60, D103 and D104 are each marked amended.
  - SPEC lines 9, 47–48, 63, 66 and 159 are updated, and README's two consent sentences.
  - The 06 ticket, measure-06 and the overnight log drop the consent half of "approve the words".
  - Deferred work gets the 5.1.2(i) fallback (option 2), the pending deploy with D105's words, and marks 05's one-time
    line for old consenters as moot.

### Verification scope (DEVELOPMENT → Verification scope)

A behaviour change in one flow (the scan sheet's first step) plus deleted UI. The scope is `xcodebuild
build-for-testing`, the Unit plan, and the five UI classes that touch the scan: `FloodlightScanUITests`,
`MachineRecognitionUITests`, `FloodlightAIAccessUITests`, `MachinePhotoUITests` and `AskAIUITests` (79 tests, 2
workers). `FloodlightAIRoutineUITests` is left out: it never opens the scan, and the routine-consent code it uses
(`bypassesConsent`, `AIRoutineSheet`) is unchanged. `AskAIUITests` covers that switch too. The server gets typecheck
and `npm test`, since `pages.ts` changed.

## Evidence

The app and UI test runs used `b4c20583` on WT-Floodlight, with derived data in `/tmp/wt-scan-no-consent`. The server run used `ca852e6e`'s `pages.ts`.

- `xcodebuild build-for-testing`: `** TEST BUILD SUCCEEDED **`, exit 0.
- Server: `npm run typecheck && npm test`, exit 0. Vitest ran 11 files and 365 tests; the node script tests passed
  21 of 21.
- Captures in [captures/](../captures/), light theme, Default and AccessibilityL, taken from the UI run's xcresult and
  downscaled:
  - The camera comes first from a workout's Scan Machine (`camera-from-workout-*`), from Add Exercise → Machines
    (`camera-from-machines-tab-*`), from a gym's page (`camera-from-gym-page-*`) and from New Machine on a fresh install
    (`camera-from-new-machine-fresh-install-*`).
  - Signed out, the sign-in step comes first (`signed-out-signin-*`).
  - Dark-theme versions exist in the xcresult for the workout, Machines-tab, gym-page and sign-in screens. New
    Machine's has only the default theme.
- The new and changed tests run **with** `-uiTestTerraNeedsConsent`, which turns off the fixture's consent bypass. In
  that setup the old code showed the page and blocked the shutter: the removed tests asserted exactly that. So the
  camera checks would fail on `8296886e`. This comes from reading the old code; the new tests were not run against it.
  - The two `AskAIUITests` fresh-install tests set both old keys to `NO` through the argument domain. That simulates
    the old default value; the keys are not physically absent.
  - `testAWorkoutScanOpensTheCameraWithNoPermissionPage` covers the returning user: photo `YES`, list `NO`.
  - The `camera-from-machines-tab-*` capture and the signed-out AI-access capture run with the bypass on. They show
    the screen but prove nothing about the page; the workout test checks that button with the bypass off.

```
Verified: Unit plan — 1578/1578, exit 0, /tmp/scan-no-consent/unit.xcresult
Verified: FloodlightScanUITests, MachineRecognitionUITests, FloodlightAIAccessUITests, MachinePhotoUITests, AskAIUITests (Full plan, -only-testing, 2 workers) — 79/79, exit 0, /tmp/scan-no-consent/ui.xcresult
Verified: server typecheck + npm test — 365/365 + 21/21, exit 0, /tmp/scan-no-consent/server.log
Not verified: the phone (no build with this change yet); the deployed privacy page (not deployed, the user's call); FloodlightAIRoutineUITests (does not open the scan; routine consent code unchanged)
Known flaky: none seen
```

### Codex round 1 — not clear (four documentation findings, no code)

Report: [codex-review-01](../reviews/codex-review-01.md). Codex's own runs: Unit 1578/1578, the five UI classes 79/79 and the
server 365 + 21, all exit 0.

1. **P2** `pages.ts` told people to reinstall to reset the routine permission, which would delete their data. Both
   paragraphs now point to the "Allow sending routine details to OpenAI" switch in Ask AI for Templates (left off, or
   turned off).
2. **P3** D105 and SPEC said the machine list goes with every scan. Both now say only matching scans send it (a
   workout's Scan Machine, Add Exercise → Machines, a gym's page, Ask AI's step), and New Machine's scan never does.
3. **P3** The 06 ticket's lines 34 and 56 still required consent wording. They are struck through and marked removed
   by D105.
4. **P3** The evidence had the bypass condition backwards. The Evidence now says the tests run **with**
   `-uiTestTerraNeedsConsent`. It also separates the NO/NO simulation, the returning-user YES/NO case and the two
   bypassed captures, limits the dark-theme claim, and dates the server run to `ca852e6e`.

Fix verification: the changes are docs and `pages.ts` text only. Server `npm run typecheck && npm test` passed, exit 0,
Vitest 365/365 and node 21/21 (`/tmp/scan-no-consent/server-b.log`). No app code changed, so the round-1 app runs
stand.

### Codex round 2 (01b) — clear

[codex-review-01b](../reviews/codex-review-01b.md): all four round-1 findings were resolved and nothing new was found. Codex's
checks:

- `git diff --check` passed, exit 0.
- Server typecheck and tests passed: 365/365 + 21/21, exit 0.
- It confirmed the routine switch persists (`@AppStorage`) and turns both ways in `AIEquipmentStep`.
- It reread the author's Unit (1578/1578) and UI (79/79) xcresults.

### Merge

`main` was fast-forwarded to `436c7c1c` (`git merge --ff-only`, from the home checkout) and pushed; the remote `main`
is at `436c7c1c`. GitHub ran on `436c7c1c`: Tests success (run 50872581892), Server success (run 50872581823).
Nothing was deployed and nothing is in a build.
