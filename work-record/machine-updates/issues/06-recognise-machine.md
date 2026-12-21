# 06 — Scan a machine you already have: it logs

Type: feature
Status: **in progress** — branch `ericlee4992/machine-06-recognise-machine` (from `origin/main` `8d336f53`), the user's go
2026-12-20 ([overnight rules](../overnight.md)). Codex reviewer: `term_d43be881-4545-4046-95f2-3b641f26c6ab`.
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
- The gym list is new data leaving the phone: privacy page and consent wording, approved by the user, before the deploy. Older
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
- For the user: the photos, the privacy and consent words, then the deploy.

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
- **Consent:** a second key, `openai.machineListConsent.v1`, so people who agreed before see the new fact once; drafted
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
  (`/tmp/machine-updates/runs/t06-scope-unit.xcresult`); GymsExercises plan **97/98**, exit 65 — the one is
  `FloodlightExercisesUITests/testMachinePageExerciseRowOpensTheExercise` ("Timed out while evaluating UI query"), the
  known possible hang that fails on build 23's code too (deferred work) (`t06-scope-ui.xcresult`); Workout classes
  CoreLoop, LiveRecent, MachineRowOrder, MachineLink, FoldCard **40/40**, exit 0 (`t06-scope-ui2.xcresult`). Server
  `npm test`: 364/364 vitest + 21 script tests, exit 0.
