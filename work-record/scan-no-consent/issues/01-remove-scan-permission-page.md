# 01 — Scan Machine opens without the "Allow and continue" page

Type: feature
Status: ready-for-agent
Driver: Orca
Implementer: Claude; Reviewer: Codex (T6, the `review-round` skill).
Branch: `ericlee4992/scan-no-consent`, worktree `~/orca/workspaces/Health App/scan-no-consent` (made off `main` `8296886e`).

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
