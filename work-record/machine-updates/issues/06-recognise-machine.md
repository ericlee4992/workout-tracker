# 06 — Scan a machine you already have: it logs

Type: feature
Status: **built; turned on by [gym logging 01](../../gym-logging/issues/01-turn-on-recognition.md) (D106, 2026-12-23) without the measuring** — what follows is the state before that (merged into `main`, recognition OFF: `MachineRecognition.isOn = false`; in build 24,
OFF; the server's input deployed 2026-12-21, inert; no accuracy measured; left: measuring, D104's privacy words and their deploy, turning it on). Branch `ericlee4992/machine-06-recognise-machine` (from `origin/main` `8d336f53`), the
user's go 2026-12-20 ([overnight rules](../overnight.md)). Left for the user: [measuring](../measure-06.md) with their gym
photos, the privacy words (the consent page was removed 2026-12-21, D105, [scan-no-consent 01](../../scan-no-consent/issues/01-remove-scan-permission-page.md)), the deploy, then turning it on (overnight log → *For the user*). Codex reviewer: `term_d43be881-4545-4046-95f2-3b641f26c6ab`.
Driver: Orca
Implementer: Claude; Reviewer: Codex.
Spec: [machine updates](../spec.md)
Blocked by: 05 (its photos help when two machines look alike).

## What changes

- **Scan** sits next to Add Exercise on the workout screen and at the top of the Machines tab.
- The scan sends the photo **and the gym's machine list** (a number for each, its name, model, category and exercises) and asks
  whether it is one of them. This works for machines added long ago, without a saved photo.
- **Sure** → it is logged straight away, with a message naming the machine and **Not this one**. A station with several exercises
  opens its exercise list, as a tap does today.
- **Not sure** → the closest two or three, with photos where there are any, and **It's new**.
- **New** → ticket 03's page, as today.
- Outside a workout (a gym's page), a match opens the machine's page instead of adding it twice.

## Why not compare saved photos

Two machines of one brand look nearly alike, and one machine looks different from another angle. The list also covers every
machine the user has now. Saved photos are the tie-breaker, shown to the user.

## Care — a wrong match puts sets in another machine's history (D1, D23)

- "Sure" needs the AI's answer **and** the app's own check: the machine is at this gym, not deleted, and its exercises fit what
  was seen. Two machines that fit equally are never "sure".
- **Not this one** takes the exercise back out, and offers the other choices. Once a set is logged on it, D19 applies.
- The gym list is new data leaving the phone: privacy page ~~and consent wording~~ (consent removed by D105, 2026-12-21), approved by the user, before the deploy. Older
  app versions keep working (an extra, optional field). No photo but the one just taken is sent.
- The answer is tied to the workout and gym it was asked in: finished, changed or cancelled meanwhile → nothing is logged.
- Signed out or offline: the Machines list and its search, with a line saying why.

## Measure first

The user was asked for two photos from different angles of about ten machines they already have. Run them against their real
list before choosing what counts as sure: how often right, wrong, and unsure. **Zero wrong automatic matches** in that set is the
bar; more "not sure" is the acceptable cost. Photos stay out of the repository.

## Done when

Server tests; unit tests for every outcome; UI tests with fixtures; the measured results in this ticket; the user has tried it on
the phone; Codex clear.

**Tonight's end state** (the user is asleep, and the gym photos do not exist yet): Status **"built — measure before deploy"**, not done.
- Everything is built and tested with fixtures, and merged once Codex is clear. The server is **not deployed**, so on a phone every scan
  behaves as before: the app must handle the current server, which knows nothing of the machine list, without an error.
- "Sure" is strict: the AI names exactly one machine and says it is certain, **and** the app agrees on its own evidence (a readable brand or
  model that fits that machine and no other at the gym, and an exercise it has). Anything less goes to the choice list.
- A small measuring tool and its instructions are ready, so the user's photos can be run as soon as they exist. No made-up accuracy.
- For the user: the photos, the privacy ~~and consent~~ words (consent removed by D105, 2026-12-21), then the deploy.

## Notes from ticket 01

- "The top of the Machines tab": the order there is the Machines | Exercises switch, Add Machine…, then the list.
- The photo sent is the cut one (D99): measure with photos taken in the app, or cut the same way.

## Notes from ticket 05

- **A machine's photo** (D103): `machine.photo` (`MachinePhoto`, its JPEG in `data`, at most 600 px). Draw it with
  `MachineThumbnail(machine:size:)` (`Features/Gyms/MachinePhotoViews.swift`) — the photo or the category tile, decoded
  small and cached by photo id; the choice list can use it as it is. Only machines added from a scan since 05 have one.
- The scan's photo is kept only when the scan **adds** a machine (`MachineCreation.create(…, photo:)` from
  `IdentifyEquipmentSheet.commit`). Whether a scan that matches an existing machine without a photo gives it that photo is
  open: the user was asked whether a machine without a photo may add one (overnight log, *For the user*); until they say
  so, don't.
- Replace and remove go through `MachinePhotos(context:)` in the screen's own context (a change saved in another context
  was not seen by the page's machine).
- UI-test stand-ins: `-uiTestDesignMachinePhotos` (drawn photos on Iron Temple's Chest Press 2 and Lat Pulldown) and
  `-uiTestMachinePhotoPick`; both need `-uiTestReset`.
- **Codex reviewer:** `term_d43be881-4545-4046-95f2-3b641f26c6ab` (about 30% of its context used after 05's two rounds —
  check before use).

## Build plan and decisions (2026-12-21, overnight; with the advisor and Fable)

- **Off until the user turns it on** (with Fable): the list is new data going to OpenAI, and `main` may ship before the
  words are approved, so recognition is behind `MachineRecognition.isEnabled` (a constant, `false`; tests turn it on with
  `-machineRecognition`). Off: no list is sent, no new consent is asked, nothing is logged automatically — every scan is
  today's. The user turns it on after approving the words and deploying the server.
- **Server** (`server/src/ai.ts`): `machines` is optional (≤ 200; number = position; one-line name ≤ 100, model ≤ 150,
  category one of the app's or "", ≤ 12 exercise names), re-serialized as JSON data after the exercise list, with
  `MATCH_INSTRUCTIONS` and the `equipment_match` schema (`machineNumber`, `matchCertainty`, `alternativeNumbers`). Without
  it the request is byte for byte as before. Bad match fields are made consistent (`cleanMatch`), never `ai_invalid`.
- **The app cleans the list to those limits** (a refused field would fail the scan) and, if the server still refuses the
  request's shape (400), asks once more without the list (no attempt is spent: the server refuses before reserving one).
- **"Sure" (D104), all of:** the AI names one listed machine, says certain, gives no alternative; the photo is from the
  camera (a library photo never logs itself); that machine is still at this gym and not deleted, judged on the machines
  as they are when the answer arrives; **the text the phone itself reads in the photo** (Vision, on the phone — not the
  AI's `visibleText`, which saw the list and could echo it) contains every identifying word of that machine and of no
  other active machine there (a proposed exercise never breaks a tie); nothing read points at another machine; **every**
  exercise the AI proposes is offered on that machine (a maker read on a new machine of the same maker would otherwise
  pass); a machine with no exercises of its own is never sure. Identifying words: the name's, the catalog maker's and
  model's, minus every exercise name's words, category words and decorations, and bare numbers under three digits.
- **Not sure:** the AI's pick, its alternatives, then machines whose identifying words were all read — at most 3.
  Nothing → ticket 03's page, as today. A reply with no match fields (the server as deployed) → today's page.
- **Where a scan recognises:** the workout's new **Scan Machine** (beside Add Exercise) and the Machines tab's (beside
  Add Machine…) log; the gym page's Scan Machine and Ask AI's equipment step show "Already at <gym>" (Open Machine /
  Done, and Not this one). New Machine's own scan (also from a template and the Equipment sheet) stays "add a machine",
  with D101's "Already at <gym> as …".
- **Sure in a workout:** logged at once and the sheet closes; the new card says "Scanned · <machine>" with **Not this
  one** until its first set completes (D19's freeze) — kept with the workout's runtime like the card folds, never
  stored. A station opens its exercise list first (the pick is the confirmation). A machine already on a card in this
  workout is not logged twice: its card opens. **Not this one** deletes exactly that entry (by its ID, through
  `deleteEntry`) and opens the choices without it.
- **Choices:** "Which machine is this?" / "Pick it, or add it as new.", the rows as the machine lists draw them with
  56 pt photos, "All machines at <gym>", then It's new and Retake photo. Every tap checks again that the workout, gym and
  machine still hold (`MachineRecognition.usableMachine`).
- **Signed out:** the sign-in step, with "Pick from Machines". Offline or today's limit: the Machines list with a line
  saying why. Other failures: the error step with "Pick from Machines".
- **Consent (removed 2026-12-21 by D105, [scan-no-consent 01](../../scan-no-consent/issues/01-remove-scan-permission-page.md): no page asks first; the privacy draft stays):** a second key, `openai.machineListConsent.v1`, so people who agreed before see the new fact once; drafted
  words under *For the user*. A matched machine never takes the scan's photo (05's open question).

## Evidence (in progress)

- **Server tests:** `npx vitest run test/scan-match.test.ts test/ai.test.ts` — 102/102 (new `scan-match.test.ts`: the list
  as JSON data, byte-for-byte plain scan without it, every refused shape before any slot, bad match fields made
  consistent, nothing of the list logged); `tsc --noEmit` clean.
- **Live smoke check of the new schema (2026-12-21, not accuracy):** local `wrangler dev` on this branch with the
  developer's key (`.dev.vars` deleted after), drawn non-personal plates, a made-up list of three machines. OpenAI
  accepted `equipment_match` (strict). A "NAUTILUS / NITRO Chest Press" plate → `machineNumber 2` (Nautilus Nitro),
  `certain`, no alternatives; the same without the list → the plain answer with no match fields; a "MATRIX / VERSA
  Chest Press" plate → `0`, `none`, alternatives `[2]`. 2.3–2.8 s, 2.9–3.2k input tokens each (the list adds ~250).
- **Unit (rule):** `MachineRecognitionTests` + `MachineRecognitionStoreTests` 25/25
  (`/tmp/machine-updates/runs/t06-rule2.xcresult`).

## Test scope (chosen once, DEVELOPMENT → Verification scope: a new feature)

What the change can reach while recognition is **off** (the default): the scan sheet's internals (every Scan Machine:
gym page, New Machine, template, Equipment sheet, Ask AI), the workout's Add Exercise opening (now `.sheet(item:)`), the
add block and the card (inert without a note); **on**: the new class. So: the **Unit** plan whole (Domain change with
several callers); the **GymsExercises** plan whole (97: every scan, machine-list and machine-page class, with
`MachineRecognitionUITests`); and from Workout the classes that open Add Exercise in a running workout or drive its cards —
`CoreLoopUITests`, `LiveRecentUITests`, `MachineRowOrderUITests`, `MachineLinkUITests`, `FoldCardUITests` (40). Server:
`npm test` whole. Not in scope: `FloodlightAIRoutineUITests` (its scan is `.find`, inert while off) and the rest of
Workout (no change to their paths).
- **UI (new class, while building):** `MachineRecognitionUITests` 13/13 with the captures (`t06-ui6.xcresult`); captures in
  `captures/06/` (workout add block, the card's Scanned line, choices, choices after Not this one, found, the Machines
  tab, the consent — light/dark × Default/AccessibilityL).
- **Scope run on `537ce677` (the final code before review):** Unit plan **1564/1564**, exit 0
  (`/tmp/machine-updates/runs/t06-scope-unit-r0.xcresult`); GymsExercises plan **97/98**, exit 65 — the one is
  `FloodlightExercisesUITests/testMachinePageExerciseRowOpensTheExercise` ("Timed out while evaluating UI query"), the
  known possible hang that fails on build 23's code too (deferred work) (`t06-scope-ui-r0.xcresult`); Workout classes
  CoreLoop, LiveRecent, MachineRowOrder, MachineLink, FoldCard **40/40**, exit 0 (`t06-scope-ui2-r0.xcresult`). Server
  `npm test`: 364/364 vitest + 21 script tests, exit 0.

### Codex round 1 — not clear (13 findings), [report](../reviews/codex-review-06.md)

Fixed in `7280652f`, each with its regression test (`MachineRecognitionTests`, `MachineRecognitionStoreTests`,
`MachineRecognitionMeasurementScoringTests`, `server/test/scan-match.test.ts`, `MachineRecognitionUITests`):

1. **P1 a stack number broke a tie** → a bare number never identifies (`isIdentifying`); a hyphenated letters-and-digits
   code also counts whole ("MG-921" → `mg921`). `aStackNumberNeverBreaksATie` (both orders, "900", MG-921 still sure).
2. **P1 another maker ignored for typed machines** → a catalog maker read by the phone, or a maker the AI read, that is
   not in the machine's own words stops sure (`contradicts(…, makers:)`, `makers(in:)`). `anotherMakerReadStopsSure`
   (typed and linked).
3. **P1 cleaning upgraded to sure** → "certain" stays only with a given, empty alternatives list; any alternative (even an
   invalid number) or none given → likely, in `Reply.read` and `cleanMatch`.
   `certainWithAnInvalidOrMissingAlternativeIsNotSure`; server `cleanMatch` test.
4. **P1 It's new and Try Again skipped the scope** → `MachineRecognition.logNew` (used by `commit`'s `then`, so by Try
   Again too) checks the scan's workout and gym and the machine as it is (`usableMachine`) and logs its own first
   exercise; `commit` checks `workoutStillHolds` before anything is saved. `itsNewLogsOnlyWhileTheScopeHolds` (other
   workout, gym changed, finished, archived, moved, exercise gone).
5. **P2 a failed read opened an unrelated card** → a failed `exercisesFor` is said ("…’s exercises couldn’t be read"); a
   card opens only when exactly one live card is that machine with its one exercise (`cardToOpen`); a machine with no list
   gets the chooser. `onlyAnUnambiguousCardOpens`.
6. **P2 the note came back / outlived its use** → `ScanMatchNotes.prune` drops for good a note whose entry is gone,
   frozen or on another machine (run on every change of the entries' machine/freeze), `clear` on a successful finish or
   cancel; the tap re-checks the note. `aScanNoteNeverComesBack` (A → B → A, frozen, gone, finished).
7. **P2 a failed Not this one save proceeded** → `WorkoutSession.deleteEntryExactly` saves anything pending first, then
   saves the delete or rolls back exactly it; the card stays with "Couldn’t Take It Out". `notThisOnesDeleteIsExact`.
8. **P1 rescore could send again** → rescore is read-only: a missing reply, a changed photo (SHA-256) or another gym is an
   error, never a request; the scratch store is removed by a `defer`.
9. **P1 the measurement could erase a wrong match** → each reply is saved with its request (number map), candidates,
   photo hash and gym, and scored against them; duplicate names need `machineID`; the report counts the machines sent.
   `aSavedReplyIsScoredByItsOwnNumbering`.
10. **P2 a run that never matched could pass** → no known or no new photo, no machines sent, or a reply without match
    fields → "INVALID RUN — not eligible" in the report and the test fails; exercises in the app's order (by name); a new
    machine scored "new" counts as right.
11. **P2 duplicate ids** → never sure when two rows share the pick's id; `usableMachine` needs exactly one live row.
    `twoRowsSharingAnIdAreNeverSure` (both orders).
12. **P2 retry too broad** → only `.rejected("invalid_input")` (`isShapeRejection`). `onlyAShapeRefusalIsRetriedWithoutTheList`.
13. **P3 AccessibilityL consent capture** → the fact is scrolled into view above the pinned button and asserted, in the
    test (now a returning user: photo consent given, `-uiTestPhotoConsentGiven`) and the captures.

Also: `docs/DECISIONS.md`'s extra blank line at the end removed; D104 and SPEC say the round's rules; the workout screen's
scan modifiers moved to `ScanWiring` (the compiler could no longer type-check `body`).

**Scope run on `7280652f` (round 1's fixes):** Unit plan **1574/1574**, exit 0
(`/tmp/machine-updates/runs/t06-scope-unit-r1.xcresult`); GymsExercises **97/98**, exit 65 — only the known
`testMachinePageExerciseRowOpensTheExercise` (`t06-scope-ui-r1.xcresult`); Workout classes **40/40**, exit 0
(`t06-scope-ui2-r1.xcresult`); server 365/365 vitest, exit 0 (`t06-server2.log`). Captures in `captures/06/` re-taken from
this run (the AccessibilityL consent now shows the machine-list fact above the button).

### Codex round 2 — not clear (7 findings), [report](../reviews/codex-review-06b.md)

Fixed in `594b8d3b`, each with its regression test:

1. **P1 a new machine failed its own Add and Log check** (saved in another context, not yet in the gym's loaded list) →
   `logNew` fetches the machine by id in the logging context: exactly one live row, not archived, at the scan's gym.
   `itsNewLogsAMachineSavedInAnotherContext` (real `MachineCreation.create`, gym list primed first) and the UI test
   `testTheServerAsDeployedGivesTheNewMachinePageAndAddAndLogLogsIt` (types a Model, Add and Log → the card).
2. **P1 a maker-named custom exercise hid the maker** → makers are compared on their own words (`makerIdentity`:
   taglines and numbers out, never exercise words) against all of the machine's words. `aMakerInAnExerciseNameStillStopsSure`
   (typed and linked; phone-read and AI-read; Matrix, Life Fitness, Hammer Strength).
3. **P1 duplicate ids checked only at reply time** → `Request.ambiguousIDs`: an id two machines shared when the scan was
   sent is not sent, never sure and never a choice, whichever row goes later. `anIdSharedWhenSentStaysAmbiguous` (both
   orders).
4. **P1 rescore depended on today's store** → each saved reply keeps the gym's id, the generic words and the makers the rule
   used; rescore scores with those and refuses another gym id. `aSavedReplyIsScoredByItsOwnNumberingAndWords` (strict too).
5. **P2 the log could pick another row for the exercise id** → `ExerciseByID.resolve` (the row a tap uses).
6. **P2 notes outlived a finish from elsewhere** → `ScanMatchNotes.keepOnly` when another workout takes the runtime
   (`monitor(for:)`, "Finish It & Start New" in `WorkoutStartFlow`); a set logged from the Lock Screen drops its card's note
   (`WorkoutActivityCommands`); the screen reconciles on appear. `aScanNoteNeverComesBack` (keepOnly).
7. **P2 the report miscounted** → `MachineRecognitionMeasurement.report`: expected machines by name and id, only known
   photos in "among the choices"; `measure-06.md` documents `machineID`.
   `theReportCountsKnownChoicesAndNamesTheExpectedMachine`.

Unit (affected suites incl. WorkoutSession, CardFolds): 104/104, exit 0 (`t06-r2-unit.xcresult`). The scope runs again
on `594b8d3b`.

**Scope run on `594b8d3b` (round 2's fixes):** Unit plan **1578/1578**, exit 0
(`/tmp/machine-updates/runs/t06-scope-unit.xcresult`); GymsExercises **97/98**, exit 65 — only the known
`testMachinePageExerciseRowOpensTheExercise` (`t06-scope-ui.xcresult`; `MachineRecognitionUITests` 13/13 in it,
including the new Add and Log test); Workout classes **40/40**, exit 0 (`t06-scope-ui2.xcresult`).

### Codex round 3 — clear, [report](../reviews/codex-review-06c.md)

No new findings; every round 2 fix confirmed with its own probes (cross-context Add and Log, the 23 makers over 1,877
catalog models, a 151-row duplicate-id case, rescore with a changed vocabulary, the shared-id exercise rows), 177 + 65 unit
and 13 UI tests, exit 0. Codex: keep recognition off until the photos are measured, the words approved and the server
deployed.

## Verified / Not verified / Known flaky

- **Verified:** server 365/365 vitest + 21 script tests (exit 0); on the final code `594b8d3b` the Unit plan 1578/1578,
  GymsExercises 97/98 (the known one) and the Workout classes 40/40; `MachineRecognitionUITests` 13/13 (sure → logged with
  the card's line, Not this one, choices when the app disagrees, library photo, nothing read, the deployed server's reply
  → the new-machine page and Add and Log, a machine already on a card, offline → the list with its line, the Machines
  tab's scan, recognition off, the consent for a returning user, the gym page's Already at); captures in `captures/06/`;
  the live smoke check that OpenAI accepts the `equipment_match` schema (three calls on drawn plates, not accuracy);
  Codex's independent runs in three rounds.
- **Not verified:** **accuracy on real machines** (no photos yet — the tool is ready, nothing measured); the deployed
  server (not deployed); the phone (not installed); a real camera photo's text read by Vision on a phone (only the
  fixture's drawn plate in the simulator); spoken VoiceOver.
- **Known flaky / failing:** `FloodlightExercisesUITests/testMachinePageExerciseRowOpensTheExercise` fails on build 23's
  code too (deferred work, possible hang); not this ticket's.
- **Merged:** `main` fast-forwarded to `738cba29` (then this record's docs follow-up). GitHub on `738cba29`: **Tests**
  run 50818294891 success (the Unit plan, `PhotoTextTests`' Vision read included) and **Server** run 50818294861 success.
  No workflow deploys the server.
