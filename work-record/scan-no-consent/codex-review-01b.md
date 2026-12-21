# Codex review 01b — Scan Machine

Reviewed `98d6e7d8..e286bceb` on `ericlee4992/scan-no-consent`. The only addition through HEAD `75cec43e` is the review brief. All four round-one findings are resolved. No new findings.

## Findings rechecked

1. **P2 resolved.** `server/src/pages.ts:103–106,224–226` now names the switch and removes both references to reinstalling. `AIRoutineSheet.swift:29,151` persists the choice in `@AppStorage` under `openai.routineConsent.v1` and passes a writable binding. `AIEquipmentStep.swift:207–231` shows the toggle in both states. Only the explanatory text depends on it being off. `AIRoutineComponents.swift:493–494` toggles it both ways, including with Reduce Motion. The reset and preset in `WorkoutTrackerApp.swift:16–17,144–147` are fixture-only.
2. **P3 resolved.** `docs/DECISIONS.md:383` and `docs/SPEC.md:63–64` distinguish matching scans from New Machine. The latter uses the default `.off` even when recognition is enabled. The shipped configuration still omits the machine list.
3. **P3 resolved.** `work-record/machine-updates/issues/06-recognise-machine.md:34,56` marks both consent wording requirements superseded by D105. Privacy wording approval remains pending.
4. **P3 resolved.** The ticket’s progress and evidence now explain the bypass flag, NO/NO simulation, YES/NO returning user and two bypassed captures. The theme coverage and server source revision match the round-one evidence.

## Verification

- `git diff --check 98d6e7d8..e286bceb` passed, exit 0.
- In `server/`, `npm run typecheck` passed, exit 0. `npm test` passed, exit 0. Vitest passed 365/365 across 11 files and Node passed 21/21. Log at `/tmp/scan-no-consent-review.ZTs4CX/server-b.log`.
- No app or test code changed. The app build, Unit and UI reruns were outside this round’s scope. I rechecked the author’s `/tmp/scan-no-consent/status` and both `xcresulttool` summaries. Unit passed 1,578/1,578 and the five UI classes passed 79/79, both exit 0, zero failures or skips.

**Verified** — All four fixes, server checks and prior app test evidence.

**Not verified** — Live deployment or physical device. Neither was part of this round.

**Known flaky** — None observed.

Verdict: clear
