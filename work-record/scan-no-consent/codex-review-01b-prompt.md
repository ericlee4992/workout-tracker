# Codex review 01b — fix round for scan-no-consent 01

Same rules as `work-record/scan-no-consent/codex-review-01-prompt.md`. Your round-1 report is
`work-record/scan-no-consent/codex-review-01.md`.

**Diff since the reviewed commit: `98d6e7d8..e286bceb`.** It changes docs and the text of `server/src/pages.ts`
only. No app or test code changed.

## Findings and fixes

1. **P2 reinstall advice** → `server/src/pages.ts`.
   - The AI paragraph now reads: "Only building a week of templates asks your permission first: its “Allow sending
     routine details to OpenAI” switch stays as you set it, and you can turn it off there at any time."
   - The "Your data" bullet now reads: "leave Ask AI for Templates’ “Allow sending routine details to OpenAI” switch
     off (or turn it off)".
   - Neither mentions reinstalling any more.
2. **P3 machine list overstated** → `docs/DECISIONS.md` D105 and `docs/SPEC.md` (around line 63). Only matching scans
   send the list: a workout's Scan Machine, Add Exercise → Machines, a gym's page and Ask AI's equipment step. New
   Machine's own scan never does.
3. **P3 06 to-dos** → `work-record/machine-updates/issues/06-recognise-machine.md` lines 34 and 56. The consent half is
   struck through and marked "removed by D105".
4. **P3 evidence** → the ticket's UI tests bullet and Evidence section. The Evidence now:
   - says the tests run **with** `-uiTestTerraNeedsConsent`;
   - separates the NO/NO simulation, the YES/NO returning user and the two bypassed captures;
   - limits the dark-theme claim;
   - names `ca852e6e` for the server run.

   The round is recorded under "Codex round 1" in the ticket.

## Runs due

This round changed no app or test code, so the app build, Unit and UI tests are not due: say so in your report.

- Server: `cd server && npm run typecheck && npm test`.
- `git diff --check 98d6e7d8..e286bceb`.
- Check that the new `pages.ts` words match `AIEquipmentStep`'s switch: does it really persist, and can it be turned
  off there?

Write `work-record/scan-no-consent/codex-review-01b.md`. Its last line must be exactly `Verdict: clear` or
`Verdict: not clear`.
