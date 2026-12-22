# Codex review 01 — Scan Machine without the permission page (scan-no-consent 01)

You are the independent reviewer (T6). Claude implemented this ticket.

- Repository: `/Users/ericlee06/orca/workspaces/Health App/scan-no-consent` (an Orca worktree)
- Branch: `ericlee4992/scan-no-consent`
- **Diff to review: `8296886e..HEAD`.** `c656cd47` holds the ticket. `b4c20583` holds the code and UI tests. Later
  commits hold docs, evidence and captures.

## Read first

- `AGENTS.md`, in particular the self-check list and "What the reviewer reruns".
- The ticket: `work-record/scan-no-consent/issues/01-remove-scan-permission-page.md`, including its Progress and
  Evidence.
- `docs/DECISIONS.md`: the new **D105** (the last section), and the amendments it adds to D56, D59 (the Gyms and Scan
  bullet), D60, D103 and D104.
- `docs/SPEC.md` lines 9, 46–66 and 159.
- `server/src/pages.ts`, the "AI features" paragraph and the "Your data" bullets.

The user decided this themselves (option 1: remove the page completely), after being told about Apple's Guideline
5.1.2(i). Do not reopen that choice. Review whether the change does what D105 says, and only that.

## Review questions

1. **Every entry point goes straight to sign-in or the camera** (`WorkoutTracker/Features/Gyms/IdentifyEquipmentSheet.swift`
   `step`, `onAppear`, `reset`, `identify`, and the sign-in sheet's `onDismiss`). The entry points are: a gym's page,
   Ask AI's equipment step, New Machine's scan (from a workout, a template, the Equipment sheet), and, with
   `-machineRecognition`, a workout's Scan Machine and Add Exercise → Machines. Three things to check:
   - Is any path left where the camera never starts (`started` false) or a step is unreachable?
   - Does a resumed sheet (`resume`, Not this one) still skip sign-in exactly as before?
   - Does a signed-out library or camera photo still fail cleanly rather than sending?
2. **Nothing gated on the removed keys is left unreachable or always false.** Grep the app, tests, scripts and docs for
   `photoConsentKey`, `machineListConsentKey`, `openai.photoConsent`, `openai.machineListConsent`, `needsConsent`,
   `ScanConsentStep`, `allowAIPhotos`, `consentMachineList` and `-uiTestPhotoConsentGiven`.
3. **The routine planner's consent is untouched.** Check `TerraAccess.bypassesConsent`, `-uiTestTerraNeedsConsent`,
   `routineConsentKey`, `AIRoutineSheet` and `AIEquipmentStep`, and that the routine's UI tests still mean what they
   meant. Is it right that the UI-test reset still clears `routineConsentKey` and no longer clears the two old keys?
4. **The tests prove the page is gone, not merely that the bypass skipped it.** The new and changed tests run with
   `-uiTestTerraNeedsConsent`, and some also pass the old keys through the argument domain (`-openai.photoConsent.v1
   NO` and similar). Would each one have failed on `8296886e`? Check `AskAIUITests.noPermissionPage`,
   `MachineRecognitionUITests.testAWorkoutScanOpensTheCameraWithNoPermissionPage`,
   `MachinePhotoUITests.testTheGymPageScanOpensTheCamera`, `FloodlightScanUITests.captureScan` and
   `FloodlightAIAccessUITests.capture`. Did any assertion or coverage get weaker than D105 needs?
5. **Privacy words** (`server/src/pages.ts`, not deployed). Are they true for the app as it ships from this branch?
   - A machine photo goes when it is taken or chosen.
   - Only the template builder asks first.
   - Typing a machine in is the way to send nothing.
   - 05's machine-photo wording is intact.
   - `POLICY_EFFECTIVE_DATE` is untouched.

   One choice to check: D104's machine-list sentence stays in the 06 draft and is not added to `pages.ts`, because
   recognition is off. Do you agree?
6. **Docs say no more than the code does.** Check D105, the amendments, SPEC, README, deferred work (the 5.1.2(i)
   fallback, the pending deploy), the 06 ticket, measure-06, the overnight log's edits and the ticket's Progress and
   Evidence. Historical tickets are deliberately left as they were.
7. **Stored format.** There is no SwiftData change. Is the fingerprint still `3ce4f926…`
   (`StoreFormatGuardTests`, in the Unit plan)?

## What to run

Per AGENTS.md, round 1:

- Build the app and its tests, and run the **Unit plan**.
- Run the ticket's focused UI classes yourself: `FloodlightScanUITests`, `MachineRecognitionUITests`,
  `FloodlightAIAccessUITests`, `MachinePhotoUITests` and `AskAIUITests`, with `-parallel-testing-enabled YES
  -parallel-testing-worker-count 2`.
- Use the **WT-Redesign-2** simulator (`EB4328A1-87BD-4850-A3B2-A6E604701F1C`) with `-derivedDataPath
  /tmp/wt-scan-no-consent-codex`. Run `scripts/prepare-test-simulator.sh EB4328A1-87BD-4850-A3B2-A6E604701F1C` first.
- Server: `cd server && npm run typecheck && npm test`. `node_modules` is installed.

Claude runs nothing while you run. Read the real exit codes and the xcresult summaries (`xcrun xcresulttool get
test-results summary --path …`), not a log grep.

## The author's evidence

It is in the ticket's Evidence block, with xcresult paths under `/tmp/scan-no-consent/`. Inspect it.

## Rules

- Modify nothing but your report.
- No phone, Apple account, backups, deploys (`wrangler`, `npm run deploy`) or desktop control.

## Report

Write `work-record/scan-no-consent/codex-review-01.md`:

- Numbered findings, each with:
  - severity P0–P3;
  - `file:line`;
  - the failure scenario;
  - a suggested fix.
- What you ran, with counts and exit codes.
- A last line that is exactly `Verdict: clear` or `Verdict: not clear`.
