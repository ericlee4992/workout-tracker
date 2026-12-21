# Codex review — machine updates 06, round 1

Implementer: Claude. Reviewer: you (Codex), independently (T6). Repository:
`/Users/ericlee06/orca/workspaces/Health App/machine-updates`. Branch `ericlee4992/machine-06-recognise-machine`.
**Diff range: `8d336f53..HEAD`** (the tip named in the message that sent you here). **A wrong automatic log puts sets in
another machine's history (D1, D23): look hardest there.** No stored-format change (the format guard is untouched).

## Read first

- `AGENTS.md` (the self-check list and "What the reviewer reruns").
- The ticket: `work-record/machine-updates/issues/06-recognise-machine.md` — *Care*, *Tonight's end state* (built with the
  server NOT deployed, strict "sure", a measuring tool, no invented accuracy), *Build plan and decisions*, *Test scope*,
  *Evidence*.
- `docs/DECISIONS.md` **D104** (new); D1, D7, D10, D19, D23, D93, D96, D99, D101, D103.
- `docs/SPEC.md`: the "Recognising a machine you already have (D104…)" bullet.
- `work-record/machine-updates/measure-06.md` (the measuring steps) and `overnight.md` → *For the user* (the 06 items: the
  drafted consent and privacy words).

## What changed

- **Server** `server/src/ai.ts`: `scanMachines` (optional `machines` input), `MATCH_INSTRUCTIONS`, `SCAN_MATCH_SCHEMA`
  (`equipment_match`), `cleanMatch`; tests `server/test/scan-match.test.ts`.
- **Rule** `WorkoutTracker/Domain/MachineRecognition.swift` (`Request.make`, `Reply.read`, `decide`, `isOnlyFit`,
  `isContained`, `contradicts`, `genericWords`, `cleaned`, the off switch `isOn`/`isEnabled`),
  `MachineRecognitionStore.swift` (`candidates(at:in:)`, `Scope`, `usableMachine`), `PhotoText.swift` (Vision),
  `EquipmentIdentification.swift` (optional match fields), `AIServerClient.scanBody(…, machines:)`.
- **Runtime note** `Domain/ScanMatchNotes.swift`, `WorkoutHeartRateCoordinator.scanNotes`, `CardFolds.reveal`.
- **Sheet** `Features/Gyms/IdentifyEquipmentSheet.swift` (recognition: `identify`, `decide`, `offerOthers`, `use`, `log`,
  `notThisOne`, `begin(resume)`, the 400 retry without the list, the fixture branch), `Scan/ScanMatchSteps.swift`
  (choices, found), `Scan/ScanMatching.swift` (`ScanMatching`, fallback lines, `ScanMatchFixture`, launches),
  `Scan/ScanSteps.swift` (consent fact, manual titles), `TerraAccess.machineListConsentKey`.
- **Wiring** `ActiveWorkout/ActiveWorkoutView.swift` (Scan Machine, the card's Not this one, Add Exercise now
  `.sheet(item:)` with its line), `LiveWorkoutPieces.swift` (`LiveAddBlock`), `ExerciseEntryCard.swift` (`scannedRow`),
  `AddExerciseSheet.swift` (`AddMachineRow(onScan:)`), `AddByMachineSheet.swift` (its scan, the line,
  `MachineExerciseList(onNotThisOne:)`), `Gyms/GymDetailView.swift` (`.find`, Open Machine), `Templates/AIRoutineSheet.swift`
  (`.find`).
- **Tests** `WorkoutTrackerTests/MachineRecognitionTests.swift`, `MachineRecognitionMeasurement.swift` (the measuring
  tool — skipped unless `MEASURE_DIR`; and `PhotoTextTests`), `WorkoutTrackerUITests/MachineRecognitionUITests.swift`.

## Review questions

1. **Can a scan log on the wrong machine?** Walk `MachineRecognition.decide` adversarially: two machines of one maker, a
   machine typed as only its maker, identical labels, a catalog-linked machine whose label differs from its model, a
   station whose exercises overlap another machine's, numbers-only words ("900", "2"), accents and hyphens, a new
   machine of a maker the gym has, a reply that is "certain" but names a number this request never sent, a machine
   deleted or moved between request and answer, a machine added meanwhile that also fits. Is `isOnlyFit` (a strictly
   less specific fit does not count against the pick) safe, or can it let a wrong machine through? Is the "evidence"
   truly independent of the AI (only `PhotoText`; the AI's `manufacturer` used only to block)?
2. **The right record at every write.** The number → machine map is the request's own (`Request.machineIDs`); every write
   re-checks `usableMachine` (same workout, still running, same gym, gym and machine not archived): the reply, a choice,
   a station's pick, It's new → Add and Log (`commit`'s `then`). Any path that logs into another workout, a finished one,
   or at a gym changed meanwhile? Not this one: deletes exactly the scanned entry (by ID) and only while
   `snapshotCapturedAt == nil` (D19 — the note hides once frozen, or when the card's machine changes); could it delete
   anything else, or leave a note on another entry? A one-exercise machine already on a card: opens it — could it open
   the wrong card?
3. **Errors read as absence; the deployed server.** A store that can't be read → empty choices, never "new"; a reply
   without match fields (the server as deployed) → today's result page; a 400 with the list → asked once more without
   it (no attempt spent — check `reserve` is after `prepare`). Signed out / offline / limit / other failures go where
   D104 says, with the right lines.
4. **Privacy.** With `isOn = false` (as shipped): nothing new leaves the phone and no new button shows — check every entry
   point (gym page, Ask AI, Machines tab, workout). On: what goes in `machines` (names, catalog model, category, exercise
   names; no gym name, photos, history), the server's JSON framing and checks (a typed name cannot break out or become
   instructions; nothing logged), the second consent key (earlier consents see the new fact once), and whether the
   drafted words in `overnight.md` match the code.
5. **Server.** `scanMachines`/`cleanMatch`/schema: strictness (OpenAI strict mode accepted it in a live smoke check —
   ticket *Evidence*), limits, the plain scan byte for byte without the list, old apps unaffected.
6. **Screens.** Choices and found steps, the card line, Scan Machine beside Add Exercise and Add Machine…: AccessibilityL
   (stacked, nothing needed truncated), VoiceOver, Reduce Motion, 44 pt targets. Captures:
   `work-record/machine-updates/captures/06/`. The approved drawings are for the result page (unchanged); the new screens
   follow the result page's look (no drawing exists for them).
7. **The measuring tool** (`MachineRecognitionMeasurement`, `measure-06.md`): does it measure what the app does (same
   re-encode, same list builder, same rule), keep the user's store and photos out of the repository, and never claim an
   accuracy it did not measure?

## What to run

Per AGENTS.md "What the reviewer reruns": build, the affected unit tests (`MachineRecognitionTests`,
`MachineRecognitionStoreTests`, `PhotoTextTests`, `AIServerClientTests`, and any you judge affected), the server tests
(`cd server && npm test`), and round 1's UI class `MachineRecognitionUITests`. Use **WT-Redesign-2**
(`EB4328A1-87BD-4850-A3B2-A6E604701F1C`) with `-derivedDataPath /tmp/wt-06-codex`. **Run nothing until
`/tmp/machine-updates/runs/t06-scope.done` exists** — the author's scope run is going and the Mac takes one heavy run at a
time; read and review meanwhile. Then inspect the author's results too (paths in the ticket's *Evidence*).

## Rules

Modify nothing but the report. No phone, Apple account, backups, deploys, OpenAI calls or desktop control.

## Report

Write `work-record/machine-updates/codex-review-06.md`: numbered findings with severity P0–P3, file:line, the failure
scenario and a suggested fix; what you ran, with counts and exit codes; the last line exactly `Verdict: clear` or
`Verdict: not clear`.
