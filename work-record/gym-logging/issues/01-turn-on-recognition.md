# 01 — Scan a machine you already have, from the workout page: turn it on

Status: **done 2026-12-23** — merged into `main`; Codex clear in round 4; server `2d6b03af` deployed and its privacy page checked live before the merge; in TestFlight 0.2.0 (25), uploaded 2026-12-25, Developer group only
Type: feature (turn-on)
Driver: Orca
Implementer: Claude; Reviewer: Codex, `term_c3c1869e-3d8e-44f6-b504-d082e1d6f4c0` (one session for all the gym-logging tickets).
Spec: [gym logging](../spec.md) (requests 3 and 4). Built in [machine-updates 06](../../machine-updates/issues/06-recognise-machine.md). Decisions: D101, D104, D105.

## The problem

The user scanned the same machine twice and got the new-machine page both times. Nothing is broken: `MachineRecognition.isOn = false`
(`Domain/MachineRecognition.swift`) in every build so far, so no machine list is sent, nothing is matched and the workout page's
Scan Machine button is hidden. Turning it on alone does **not** fix the way they scanned:

- **Add Exercise → Add Machine… → Scan Machine never matches**, on or off: `NewMachineForm.swift:97` opens the scan with the default
  `matching: .off` (D104: "New Machine's own scan still adds").

## What changes

1. Recognition on, for everyone who has the build.
2. **New Machine's scan, opened from a running workout, recognises too**, with the outcomes Scan Machine has: sure → logged, and the
   sheets close; not sure → the choices; new → the page as today, with what was typed kept. This reopens D104's "New Machine's own
   scan still adds" for the workout. From a template, a gym's page or the Equipment sheet it stays as it is, unless it is as simple
   there to show "Already at <gym>"; say which in the decision.
3. The workout page's **Scan Machine** beside Add Exercise appears (request 4). A workout with no gym has no machine list and shows
   no button today: check what a user who only scans sees then, and propose the smallest honest answer.

## Decision to record

A new D-number that reopens D104's "OFF until measured" and ticket 06's bar (zero wrong matches on the user's photos): the user chose
"On, my phone first" on 2026-12-23, with the gym visit in place of the photo test. Do not loosen the "sure" rule in this ticket.

## Order (the app must never send the list before the privacy page says so)

1. Build and test on the branch; Codex clear.
2. D104's approved words in `server/src/pages.ts`, exactly; `POLICY_EFFECTIVE_DATE` = the deploy day; server tests; deploy; check the
   live page. The user approved the words and the deploy on 2026-12-23. If a word must differ, ask again.
3. Only then merge the turned-on app to `main`.

STATE and the next release record say: build 25 is for the Developer group only until the user says it works at the gym.

## Tell the user (do not promise "always logs")

By the rule as built, a machine is logged by itself only when the phone can read its identifying words in the photo. It asks instead
(one tap on a short list) when the machine is named only by its exercise or category ("Leg Press"), when its name is only a maker
that another machine there also has, when the photo came from the library, or when the machine has no exercises of its own. Say
this in plain words, with an example.

For the gym check, ask the user to note which machines logged, which asked and which were wrong. If too many ask, that is a follow-up
ticket with those cases as its evidence.

## Done when

- The user's own path has a UI test: in a workout, add a machine by scanning it, scan it again from **both** Scan Machine and Add
  Exercise → Add Machine… → Scan Machine; it is logged, not offered as new. A station and a "not sure" from the second path too.
- Tests that relied on "off" by default are found and fixed for the right reason; `-machineRecognition` is removed or, if kept, sits
  behind `WorkoutTrackerStore.fixtureIsEnabled` ([deferred work](../../deferred-work.md)).
- The server is deployed and the live page checked; README has its line; deferred work's turn-on item is updated and its phone check open.
- Codex clear; merged; STATE current.

## Progress

### Session 1 (2026-12-23), stopped at the user's request (context filling up)

**Written (app and UI tests; builds):**

- `MachineRecognition.isOn = true`; `isEnabled` and `-machineRecognition` are gone (nothing reads the flag any more).
- New Machine opened from a workout's Add Exercise → Machines passes a `WorkoutMachineScan` (`ScanMatching.swift`) through
  `MachineEditorSheet` → `NewMachineForm`; its scan runs with `matching: .log(workout)`. Logged, found on a card, or "All machines":
  the scan and the form close (`closeAfterScan`); logged or found closes Add Exercise too. A new machine is logged by the scan itself
  (`logNew`, which re-checks the workout and gym), not by the form's `onAdded`, so it is logged once.
- When that scan cannot help (signed out, offline, limit, failed) the way out stays "Type it in instead", back to the form
  (`picksFromList` in `IdentifyEquipmentSheet`); the workout's own Scan Machine still goes to the machine list.
- `ScanMatchNote` carries `seed` and `defaultUnit`: It's new after Not this one keeps what was typed in New Machine.
- A gym's page, a template, Ask AI's manual form and the Equipment sheet are unchanged: New Machine's scan there still adds.
- No gym: a workout's gym is only picked before it starts, so there is no Scan Machine. An empty workout with no gym says "To scan
  machines, pick your gym before you start a workout." until it has an exercise (`saysWhyNoScan`). **The user, 2026-12-23: "keep it".**
- **The workout's Scan Machine is a round camera button with no text** (the user, 2026-12-23: "can we just make it a small camera button with
  no text"): beside Add Exercise and as tall, like Today's Scan food; VoiceOver says "Scan Machine". At the accessibility sizes it sits
  beside Add Cardio, since Add Exercise's words need the whole row. Add Exercise → Machines keeps its "Scan Machine" words.
- The same machine scanned again while it is already on a card **opens that card**, no second entry (D104, `cardToOpen`): tell the user,
  since "twice in a row" is exactly that case.
- `MachineRecognitionUITests`: the "off" test replaced; new tests for the user's path from both places, a station, not sure, new with
  typed answers kept, Not this one, offline, a gym's page, no gym; captures split into four tests, named `gym01-…`.

**Test tools:** `/tmp/gym01/run.sh <name> <sim id> <tests…>` runs built tests (`-derivedDataPath /tmp/wt-gym01`; `build-for-testing` first
after any edit) and writes `/tmp/gym01/<name>.{log,status,xcresult}`. `MachineRecognitionUITests` **24/24** with
the camera button (`all1` 12/12, `all2` 12/12, both exit 0), all four capture looks in it (`captures/01/`). **Not run yet:** unit tests and
every other class.

### Session 2 (2026-12-23)

- **Privacy page** (`server/src/pages.ts`): D104's approved words exactly, checked against the overnight log with line wrapping aside.
  They contradicted *What stays on your iPhone* ("machines … I don't receive it"; "The one exception is the goal setup"), so the user
  was asked and approved a second change the same day ("Yes, publish both"): "There are two exceptions. The first is …" and "The
  second is Scan Machine: when a scan looks for a machine you already have, the list of machines at that gym is sent with the photo,
  also described there." Date: December 23, 2026, the planned deploy day. `server/test/auth.test.ts` holds both. Deployed 2026-12-23 (below).
- **Docs:** D106 (D104 and D105 point to it), SPEC, README (says it is in no released build yet; its pictures do not show the changed
  row), deferred work (the turn-on item, the flag, the gym check), `measure-06.md` (no longer a gate), machine updates' spec and 06.
- **Self-check:** two comments corrected (`recognising` still said "off until the user turns recognition on"); no behaviour changed.

**Test scope** (DEVELOPMENT → Verification scope: a feature turned on, reached from several screens): the Unit plan; the GymsExercises plan
(every scan and machine-list class); and, for the workout's add block, Add Exercise and Ask AI's scan, `FloodlightAIRoutineUITests`,
`TemplateMachinesUITests`, `FloodlightLiveUITests`, `NoMachineNotesUITests`, `CoreLoopUITests`, `LiveRecentUITests`, `MachineRowOrderUITests`,
`MachineLinkUITests`, `FoldCardUITests`; the server's tests whole. Script: `/tmp/gym01/scope.sh <tag>`.

**Evidence:**

- Unit plan **1578/1578**, exit 0 (`/tmp/gym01/unit-r0.xcresult`).
- Server: 365/365 vitest and 21 script tests, exit 0; `tsc --noEmit` exit 0 (`/tmp/gym01/server.log`).
- GymsExercises plan **108/109**, exit 65 (`/tmp/gym01/gyms-r0.xcresult`): the one failure is the known
  `FloodlightExercisesUITests/testMachinePageExerciseRowOpensTheExercise` ("Timed out while evaluating UI query"), which fails on
  build 23's code too (deferred work).
- Workout classes, `FloodlightAIRoutineUITests` and `TemplateMachinesUITests` **94/94**, exit 0 (`/tmp/gym01/workout-r0.xcresult`).

```
Verified: Unit plan 1578/1578, exit 0; GymsExercises 108/109, exit 65 (the known failure only); the nine named classes 94/94, exit 0;
  server 365/365 + 21, exit 0 (paths above)
Not verified: accuracy on real machines (never measured; the user's gym check stands in for it), the phone, the live privacy page
Known flaky: testMachinePageExerciseRowOpensTheExercise, a possible hang (deferred work)
```

### Codex round 1 — not clear (7 findings), [report](../reviews/codex-review-01.md)

1. **P1 a scan could open a deleted machine's card** (two machine rows sharing an id) → `cardToOpen` compares the rows themselves;
   `MachineRecognition.sharedIDs` makes an id any other row has, deleted ones too, never sure and never a choice, when sent and when
   answered. `aDeletedTwinsCardNeverOpens`.
2. **P2 Add and Log could save at another gym sharing the id** → `MachineCreation.create(…, gymRow:)` saves at the gym on screen, or
   refuses before anything is saved; `workoutStillHolds` (now used by every check) and `logNew` compare the gym row.
   `aSharedGymIDNeverSavesAtTheOtherGym`, `aSharedGymIDIsNotTheWorkoutsGym` (both insertion orders).
3. **P2 a scan could undo typing** → `MachineDraft.filling(from:openedWith:)`: in a workout's New Machine an answer the user changed wins
   over the scan's, the scan fills the rest; the catalog link is judged at the save as before. The card's note keeps what the form
   opened with. `whatTheUserTypedWinsOverTheScan`, `testTypedAnswersWinOverTheScans` (new page and after Not this one).
   Own decision: an answer only a search filled in is the scan's to improve ("Life Fitness" → the full model). Outside a workout
   the scan still wins over the form, as before this ticket.
4. **P3 All machines could show an empty search** → going to the list from a scan clears the search; Cancel and tab switches keep it.
   `testAllMachinesClearsTheSearch` (both ways in).
5. **P3 the camera was 43 pt at the smallest text** → never under 44, and neither is the outlined capsule beside it
   (`SecondaryButtonStyle`, app-wide; only the smallest sizes change). `testTheCameraIsNeverUnder44PointsWhileResting`.
6. **P3 STATE and `measure-06.md` contradicted the pending deploy** → both say it is waiting.
7. **P3 SPEC and README described the old flow** → a match's outcomes, the one retry without the list, the station and open-card cases,
   and what a signed-out user does.

Also from the report: `testAMachineAlreadyOnACardIsNotLoggedTwice` now starts with the card folded and checks that it opens.

Focused run before the scope: `MachineDraftTests`, `MachineRecognitionTests`, `MachineRecognitionStoreTests` 69/69, exit 0
(`/tmp/gym01/fu-r1.xcresult`); the four new or changed UI tests 4/4, exit 0 (`/tmp/gym01/fui-r1.xcresult`), before the unit check was
added to `testTypedAnswersWinOverTheScans`.

**Scope on the fixes (`0c2be04d`):**

```
Verified: Unit plan 1582/1582, exit 0 (/tmp/gym01/unit-r2.xcresult); GymsExercises 111/112, exit 65, the known failure only
  (/tmp/gym01/gyms-r2.xcresult; MachineRecognitionUITests 27/27 in it, the unit check included); the nine named classes 94/94, exit 0
  (/tmp/gym01/workout-r2.xcresult); server unchanged since its run above
Not verified: accuracy on real machines, the phone, the live privacy page
Known flaky: FloodlightExercisesUITests/testMachinePageExerciseRowOpensTheExercise, a possible hang (deferred work)
```

### Codex round 2 — not clear (6 findings), [report](../reviews/codex-review-01b.md)

Findings 1–4 need two records sharing an id, or one replaced while a scan is open; how often that happens is not known.

1. **P1 a station pick could log on another machine with the same id** → the scan's scope keeps the rows of the gym, the workout and each
   machine it saw; `usableMachine` takes only that row, and only while no other live row in the store has the id. Used by every choice,
   station pick and Open Machine (now checked at the tap); the gym page opens by row. `aReplacedMachineIsNeverPicked`.
2. **P2 a typed exercise could log a differently named one with its id** → refused with the reason before anything is saved
   (`MachineCreationError.mixedUp`), wherever a new machine is added; the exercise used after a save is the one a tap uses.
   `anExerciseMixedUpWithAnotherIsRefused` (both insertion orders, through the logged entry's name and load type).
3. **P2 Not this one could delete another card with the same id** → the note belongs to the rows of the card, its machine and its workout.
   `aCardSharingTheIDNeverGetsTheNote`.
4. **P2 a gym gone from the store fell back to its twin** → no fallback when the row is given; the scope compares the gym row.
   `aSharedGymIDNeverSavesAtTheOtherGym`, `aSharedGymIDIsNotTheWorkoutsGym` (both extended).
5. **P3 the gym page's All machines kept its search** → cleared; Cancel keeps it. `testTheGymPagesAllMachinesClearsTheSearch`.
6. **P3 the measuring tool built its own list** → `MachineRecognition.request(at:in:)` for both. `theRequestLeavesOutSharedIDs`.

Also, from the self-check and the advisor: `usableMachine` throws when the store cannot be read ("couldn't be read. Try again."), never read
as "gone"; the choices are drawn from the loaded list and every tap reads the store. **Row identifiers change at a record's first save:**
every gym, workout (a template's and Repeat's too), machine and entry is saved explicitly before a scan can see it (`GymCreation.create`,
`WorkoutSession.startWorkout`, `MachineCreation.create`, `WorkoutSession.addEntry`).

**What the scan path still finds by id, and why that is safe:** the request's numbers, the choices and `excluded` (an id two rows have is
never sent, chosen or sure, and every use goes through `usableMachine`); `MachineCreation.resolve` and `logNew` (looked up by id, then
compared with the saved rows: round 3); a tap's exercises (`ExerciseByID`, the row a tap uses); `CardFolds` (which card looks folded;
nothing is saved by it).

Focused run on the final code: `MachineDraftTests`, `MachineRecognitionTests`, `MachineRecognitionStoreTests` and
`MachineRecognitionMeasurementScoringTests` 75/75, exit 0 (`/tmp/gym01/fu-r4b.xcresult`); five UI tests on the changed paths 5/5, exit 0
(`/tmp/gym01/fui-r4b.xcresult`).

**Scope on round 2's fixes (`ff26926c`):**

```
Verified: Unit plan 1586/1586, exit 0 (/tmp/gym01/unit-r5.xcresult); GymsExercises 112/113, exit 65, the known failure only
  (/tmp/gym01/gyms-r5.xcresult; MachineRecognitionUITests 28/28 in it); the nine named classes 94/94, exit 0
  (/tmp/gym01/workout-r5.xcresult); server unchanged since its run above
Not verified: accuracy on real machines, the phone, the live privacy page
Known flaky: FloodlightExercisesUITests/testMachinePageExerciseRowOpensTheExercise, a possible hang (deferred work)
```

### Codex round 3 — not clear (2 findings), [report](../reviews/codex-review-01c.md)

1. **P2 Try Again after a failed log could use another exercise or machine that had come to share the id** → `MachineCreation.Created` keeps
   the saved rows; `resolve` and `logNew` accept only those, say the machine was saved, log nothing, and keep the attempt.
   `tryAgainNeverLogsAnotherExerciseOrMachine`, `tryAgainLogsTheSavedMachineOnce`.
2. **P3 D106 said more exercises are refused than are** → Codex's wording.

**Checks on round 3's fixes (`d086dcf2`)**, picked for what changed (saving a new machine and Try Again): the whole Unit plan and every UI class
that adds a machine.

```
Verified: Unit plan 1588/1588, exit 0 (/tmp/gym01/unit-r6.xcresult); 13 UI classes 190/191, exit 65 (/tmp/gym01/ui-r6.xcresult;
  MachineRecognitionUITests 28/28 in it). The one failure, TemplateMachinesUITests/testThePickAtAccessibilitySize, then passed 5/5 alone
  (/tmp/gym01/pick-r6.xcresult) and its class passed one test at a time (/tmp/gym01/template-serial-r6.xcresult), exit 0 both, same build
Not verified: accuracy on real machines, the phone, the live privacy page
Known flaky: testThePickAtAccessibilitySize (looking for a row it swipes down past the top, which can close the sheet; deferred work);
  FloodlightExercisesUITests/testMachinePageExerciseRowOpensTheExercise, a possible hang (deferred work; not in this run)
```

### Codex round 4 — **clear**, [report](../reviews/codex-review-01d.md)

No new findings. It asked for the template class to be rerun serially before the merge: done, above.

### Deployed, then merged (2026-12-23)

- `npm run deploy` from `a895aae1` (clean, pushed; `server/` as Codex reviewed it; no migrations): version
  `2d6b03af-51f8-46a2-ba0f-15bd56649789`. Before it `tsc` 0, vitest 365/365 and 21 script tests.
- **Live page checked** (https://stacked-server.stacked-server.workers.dev/privacy, 200): "Effective December 23, 2026"; D104's words about
  the machine list; "There are two exceptions. … The second is Scan Machine: …"; the old "one exception" sentence gone. A scan
  without a sign-in is still refused (401).
- Then fast-forwarded into `main`.

**Left for the user:** try it at the gym with build 25 (Developer group only) and note which machines logged, asked or were wrong.
**Next:** [02 grey prefill](02-grey-prefill.md), in its own session.
