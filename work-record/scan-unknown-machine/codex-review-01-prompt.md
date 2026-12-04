# Codex review — scan-unknown-machine 01 (D96), round 1

You are the independent reviewer (T6). Claude implemented. Repository: `/Users/ericlee06/.paseo/worktrees/1qmeipq9/simple-unknown-machine`,
branch `ericlee4992/simple-unknown-machine`, diff range **`2c72a0fe..TIP`** (TIP = the sha in the message that sent you
this file; `git diff 2c72a0fe..<sha>`). The commits before `25bacc94` are the ticket, captures and a throwaway prototype
(removed later in the range; its tag `design/scan-unknown-machine-prototype` is history only).

## Read first

- `AGENTS.md` (self-check classes; "What the reviewer reruns").
- The ticket `work-record/scan-unknown-machine/issues/01-name-it-on-the-spot.md` — the user's words, six prototype
  rounds, **Final design (D96)**, acceptance criteria, build record, evidence.
- `docs/DECISIONS.md` **D96** (end of file) and what it reopens: D56, D59, D88, D3; also D1/D8 (model layer), D24
  (catalog rows own their exercise lists), D93 (machine exercise links; existing name = that exercise), D23/D36.
- `docs/SPEC.md` — the "A new machine (D96)" and "AI equipment recognition" bullets; the `MachineInstance` model line.

## Review questions (data safety and stored format first)

1. **Stored format / Gate S.** `MachineInstance.equipmentType: EquipmentCategory?` (`WorkoutTracker/Domain/Models.swift`).
   Is it additive and CloudKit-compatible? `StoreFormatGuardTests` (new pin `a9e75644…`, `build21Fingerprint`),
   `Fixtures/Build21.store` (taken from this branch's pre-change build; the test checks its hashes = `802d4257…`) and
   `MachineCategoryMigrationTests` — do they prove a 0.2.0 (21) store opens with every row and that the safety copy
   triggers? Export v17 `machines[].equipmentType` (`ExportSnapshot`, `ExportCollector`) — complete, and does a v16
   file still decode?
2. **One save, no duplicates, nothing left behind** (`WorkoutTracker/Domain/MachineDraft.swift` → `MachineCreation`,
   `MachineAddAttempt`; callers `NewMachineForm.add`, `IdentifyEquipmentSheet.commit`). Scenarios: a failed save
   leaves no machine/exercise and keeps every typed answer; a retry makes exactly one; the save succeeds but the
   hand-back or the workout log (`AddByMachineSheet`'s `onAdded` → `WorkoutSession.addEntry`) fails → Add again must
   reuse the SAME machine — including when the scan (opened from New Machine) saved it and the user then cancels the
   scan and taps the form's Add (`sharedAttempt`). Cancel on New Machine or the scan saves nothing. Is the isolated
   context + rollback sound (compare `GymCreation`)?
3. **The exact exercise** (`MachineDraft.match`, `existingIDs`, `MachineCreation.create`). An existing name in any
   case/spacing/accents is that exercise; two exercises sharing a name must be chosen (never the first); a chosen id
   behind an edited name is ignored; two rows with one new name make one exercise; deleted rows excluded. New exercises
   are weighted, no body area — acceptable vs `EquipmentLifecycle.createExercise` (which this bypasses — check nothing
   else that path does is lost).
4. **The silent catalog link** (`MachineDraft.from`, `catalogMatch`, `linkHolds`; `create`). Only one SEEDED model,
   only while Model is as filled in and every model exercise is still listed; extra exercises go through
   `MachineExerciseLinking.insertLink` (D93 scope, cable stations). Could a user-made model, a movement-only name, an
   ambiguous match, or an edited Model ever link? Does a linked model with an empty exercise list behave?
5. **The AI answer** (`EquipmentIdentification.validated`, the `equipmentType` field; server `server/src/ai.ts`
   `SCAN_SCHEMA` + instructions; `server/test/ai.test.ts`). An unknown/absent type is no guess; a brand read under
   generic is kept only with visible text and never under uncertain; nothing new reaches OpenAI or the server beyond
   D56/D60 (privacy). Server not deployed — does the app work unchanged against the deployed (old) server?
6. **Screens** (`MachineDraftFields`, `NewMachineForm`, `Scan/ScanResultStep`, `IdentifyEquipmentSheet`,
   `MachineEditorSheet` edit-only + Category, `AddByMachineSheet`, `MachinePickerSheet`, machine rows via
   `MachineSubtitle`, `shownEquipmentType` in tiles/tags/the card and `WorkoutSession.offersBar`). AccessibilityL
   stacking, Reduce Motion, VoiceOver labels, Add disabled until Exercise + Model; state lost on a tab/sheet switch;
   per-row work in lists (the name lookup is built once per screen).
7. **Removed behaviour.** Fill-form mode, the outcome screens, `ScanMachine.confirmed/add/…`, `MachineLabelDefaults`,
   `labelWasEdited` — any remaining caller, doc comment or test that still describes them? AI routine setup
   (`AIRoutineSheet`) and the gym page still work with `IdentifyEquipmentSheet(addingTo:…)`?
8. **Claims.** README, D96, SPEC, ticket, doc comments — anything that says more than the code does?

## What to run (AGENTS.md "What the reviewer reruns")

Your simulator: **WT-Redesign-2** (`EB4328A1-87BD-4850-A3B2-A6E604701F1C`), `-derivedDataPath /tmp/wt-scan-unknown-codex`;
`scripts/prepare-test-simulator.sh EB4328A1-87BD-4850-A3B2-A6E604701F1C` first. Build; run the **Unit** plan (or at
least MachineDraftTests, MachineCategoryMigrationTests, StoreFormatGuardTests, AIGymTests, ScanMachineTests,
BarbellLoggingTests, the Export* tests); round 1 UI: **NewMachineUITests** (and FloodlightScanUITests if time allows).
Server: `cd server && npx vitest run test/ai.test.ts`. Author evidence to inspect: the ticket's evidence block
(xcresults under the worktree's `build/`).

## Rules

Modify nothing but your report. No phone, Apple account, backups, deploys (no `npm run deploy`) or desktop control.

## Report

Write `work-record/scan-unknown-machine/codex-review-01.md`: numbered findings with severity P0–P3, file:line, the
failure scenario and a suggested fix; what you ran with counts and exit codes; the last line exactly `Verdict: clear`
or `Verdict: not clear`.
