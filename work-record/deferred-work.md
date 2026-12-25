# Deferred work and outstanding device feedback

Audited 2026-12-20 ([docs-review 01](docs-review/issues/01-docs-match-the-app.md)): the open items of the old, long STATE
moved here, and rows the app has outgrown were corrected. The current next action and installed build live in
[STATE](../docs/STATE.md).

These are unresolved or deferred items, not instructions to start them all. Confirm current
reproduction and scope before implementation; detailed history is in the linked records.

| Area | Remaining work or evidence | Record |
|---|---|---|
| AI device trial | The user reported Scan Machine and Ask AI for Templates working on the phone (said 2026-12-21, build not given). Not confirmed one by one: a new template showing at once; scanning from inside Ask AI's setup, with the answers kept after it; what the scan proposes for a label and for a whole machine on real equipment; a look that old history is intact | [AI acceptance](ai-gym/issues/06-device-acceptance.md), [delivered follow-up](ai-gym/issues/07-template-visibility-and-scanning.md) |
| Cardio hardware | Pause and reconnect, accuracy by phone position, background GPS, mixed sessions and real sensors on a phone | [Cardio acceptance](cardio/issues/02-device-acceptance.md) |
| Scanner | The on-device label reader, its matcher and New Model's suggestions were removed (D88), so the old read-quality, brand-prior, alias and exercise-proposal items are closed. Open: framing, sharpness and speed feedback on Scan Machine from a real gym | [Scanner record](scanner-accuracy/) |
| Machine picker | Model-less machine did not push an exercise picker in the simulator; confirm on the phone before opening a fix. Get delete/restore feedback at the gym | [Machine deletion](machine-deletion/issues/01-delete-machines.md) |
| Real-workout UX | Questions only gym use answers. While loading a bar, does the user think in plates per side or in total? In bar mode, does the "= 135 lb" caption make PREVIOUS (a total) and the field (plates) read as one number? Is a bar the user owns missing from `BarbellMath.presets`? Can the preset chips be reached one-handed mid-set? Does the export look right over the real history in a spreadsheet? | Asked 2026-08-22; [original](../docs/archive/STATE-2026-09-17-before-codex-setup.md#what-to-do-next-in-priority-order) |
| Real history / summary | Real hour-long heart-rate graph density/range, variation naming, history edits/deletes, load-type correction, calendar, workout naming, and the moved session’s “Reclassified from …” line; new summary/zone/template flows on the phone | [Milestone 9](milestone-9-history-and-summary/), [finish graph](finish-graph-and-plain-numbers/) |
| Bar/stack calculation | Milestone 6's plate loading math and selectorized stack increments | [SPEC](../docs/SPEC.md) |
| Supersets | Deliberate within-group reordering; grouping in History; stronger D48 invariant test derived through production operations | [Supersets ticket](milestone-8-history-and-charts/issues/04-supersets.md) |
| Coverage / catalog | Drag is confirmed on phone but lacks a drag UI test; milestone-8 load-type catalog audit remains undone | [History ticket](milestone-8-history-and-charts/issues/03-edit-history.md), [load-type ticket](milestone-8-history-and-charts/issues/02-load-type-editable.md) |
| Picked bar after a relaunch | A bar the user picks (or no bar) is remembered while the app runs (D100). After the app is closed it is kept only while last time's numbers are still the ones in the set; keeping it longer needs a stored field (a stored-format change) | [machine-updates 02](machine-updates/issues/02-fold-at-start.md) |
| Migration / restore | Prior legacy and installed-era synthetic migrations passed; September 18 actual-store migration passed 10 checks across 13 tables. September 22 on-phone comparison preserved all existing values across 15 tables. Future schema changes need a fixture matching the then-installed schema. Visual history confirmation and backup restore remain unverified | [Cardio acceptance](cardio/issues/02-device-acceptance.md), [AI verification](ai-gym/issues/05-verification-review.md), [AI acceptance](ai-gym/issues/06-device-acceptance.md) |
| Heart-rate verification | DOB setup toggle lacks UI coverage; revised zone boundaries need current gym feedback; recovery-vs-cap sound distinction and background early-recovery behavior remain unverified. Live AirPods HR, zones, screen-off timed beep, and HR rest timer have been confirmed | Rest rule: D43; zones: D45; what was confirmed 2026-08-24/25: [original](../docs/archive/STATE-2026-09-17-before-codex-setup.md#what-to-do-next-in-priority-order) |
| Watch experiment | Wear the watch with no companion installed and inspect the source label before investing in it. Pairing, streaming, rest mirroring, and phone-triggered wake remain unverified; revisit D41 only with evidence | [Watch ticket](milestone-7-heart-rate/issues/04-watch-companion.md) |
| Catalog gaps | Atlantis dealer-only coverage; Titan/Sorinex gaps; Life Fitness Signature Series | [Catalog sources](../docs/catalog-sources/README.md) |
| App Store / collaborators | The paid program, privacy policy, usage strings and uploads are in place since the beta. Left: the App Store launch itself ([ticket 09](public-beta/issues/09-app-store-launch.md)). Reopen D5/T6 deliberately if a human collaborator joins; branch protection and review policy then need a decision | [DECISIONS](../docs/DECISIONS.md) |
| Scan Food camera | A camera session that stops by itself while focusing gives no message; the sheet may have to be closed and opened again (older than D99; Scan Machine gives up after ten seconds) | [machine-updates 01](machine-updates/issues/01-quick-fixes.md) |
| CI | The hosted unit run works (first green 2026-11-14). Left: move off the `xcode-27` preview label once GitHub ships a GA image with Xcode 27; timing tests can fail on a slow runner (three on 2026-12-05, green on the rerun) | [DEVELOPMENT](../docs/DEVELOPMENT.md#ci-tooling-and-time-based-behavior) |
| Product, not planned | Assisted machines: is a belt weight or bodyweight input needed? Reading our own JSON export back in (it is written to allow it). iCloud sync. Sets timed by duration outside cardio. RPE. Merging duplicate catalog entries. A set way to curate the catalog | [Old list in DECISIONS](../docs/archive/DECISIONS-2026-12-21-deferred-and-reviews.md) |
| Plates on one side, on the phone | At the gym: the box, the switch and "45/side" on a real plate-loaded machine; the Lock Screen's Done there; VoiceOver by ear. Choices made in review that the user has not seen on a screen: a set logged on other equipment is an old number (never suggested) if its machine is made Plate-loaded later, bar sets too; a machine made Plate-loaded during a workout opens on Total when a weight was already typed or logged there | [gym logging 03](gym-logging/issues/03-plates-per-side.md) |
| Refused saves | When the phone refuses a save, a later one can still write that change (Finish, a new workout or set, the card's other changes), and a refused Finish stops the recording. App-wide, older than gym logging 03; needs its own ticket's work | [refused saves 01](refused-saves/issues/01-a-refused-save-changes-nothing.md) |
| Old numbers on plate-loaded machines | A workout started on build 24 or older and unfinished when 25 opens can still offer old numbers there; so can, for reps only, a new workout in which a logged set's weight is emptied and the machine is made Plate-loaded. Before Friends get a build | [gym logging 04](gym-logging/issues/04-workout-open-across-the-update.md) |
| Agents' tools | The backup export comparison treats newer dates as text; the secret scanner does not know the food keys | [Tool fixes](tool-fixes/issues/) |

## Phone checks nobody has reported yet

Covered by tests only, or not at all. Any of them can be tried on build 25 (uploaded 2026-12-25 and on the user's phone since that day), unless the row says otherwise.

| Check | From |
|---|---|
| **Machine recognition (D104, on since D106; build 25, Developer group only until the user says it works):** at the gym, scan machines you have from the workout's camera button and from Add Exercise → Add Machine… (logged, "Scanned · …" with Not this one), one you don't (the new-machine page), and from a gym's page (Already at …). Note which **logged**, which **asked** and which were **wrong**; too many that ask is a follow-up ticket with those cases | [gym logging 01](gym-logging/issues/01-turn-on-recognition.md) |
| **From build 25:** last time's numbers in grey: readable in the gym and with Increase Contrast on, the check logs them, typing replaces them; VoiceOver by ear | [gym logging 02](gym-logging/issues/02-grey-prefill.md) |
| **From build 25:** a weight nobody edited stays the same after its box is tapped and left, in a workout and in History's set editor; the "Couldn't Save" alert | [weight precision 01](weight-precision/issues/01-keep-unedited-weights.md) |
| **From build 24:** type "chest", "nautilus" and "hammer" in Add Exercise → Machines at a real gym (D102) | [machine-updates 04](machine-updates/issues/04-machine-list.md) |
| A workout with no lag while typing, scrolling and adding exercises (P1 acceptance 1–2) | [P1](performance/issues/01-workout-lag.md) |
| Completing sets in a workout from a template with rest times, then Finish / Delete Exercise / Cancel: no crash | [tester feedback 05](tester-feedback/issues/05-set-complete-crash.md) |
| Scan Machine started from New Machine, signed in: all three answers filled in (the user confirmed "a machine scan", not where it was started) | [scan-unknown-machine 01](scan-unknown-machine/issues/01-name-it-on-the-spot.md) |
| **Apple Health with body weight and food (since build 10):** the permission sheets; an edited entry is replaced in Health, not doubled; a deleted one disappears there | [N9](nutrition/issues/09-body-weight-health.md) |
| Presets added mid-workout; folding a card; the Lock Screen's Done finishing an exercise | [presets 05](exercise-presets/issues/05-presets-in-the-workout.md), [live-workout 05](live-workout-fixes/issues/05-fold-exercise-card.md), [04](live-workout-fixes/issues/04-log-set-from-lock-screen.md) |
| The live chart by machine; saving a food from Today's log; picking a day on Today | [live-workout 03](live-workout-fixes/issues/03-chart-from-workout.md), [N15](nutrition/issues/15-save-any-food.md), [N16](nutrition/issues/16-pick-a-day-on-today.md) |
| The first signed-in Generate Goals; a Korean search (김치찌개) and a Korean barcode | [N14](nutrition/issues/14-ai-goals.md), [N12](nutrition/issues/12-korean-food-database.md) |
| The Lock Screen card going away after a cancelled workout; the cardio-only clock on it; its other controls (+15s, Skip, cardio Pause / Resume) | [beta 21](public-beta/issues/21-live-activity-after-cancel.md), [17](public-beta/issues/17-cardio-pause-clock.md) |
| **From build 24:** the scanned photo is exactly what Scan Machine's camera showed, sharp enough to read a label, and its buttons are readable over a bright gym (D99; the simulator has no camera) | [machine-updates 01](machine-updates/issues/01-quick-fixes.md) |
| **From build 24:** a template starts on one open card; logging an exercise's last set, in the app and from the Lock Screen, opens the next one, filled in and in view (D100) | [machine-updates 02](machine-updates/issues/02-fold-at-start.md) |
| **From build 24:** the scan's result and New Machine read like the drawing within 2–3 seconds on the phone — short rows, the body part on each exercise line, the five category buttons — at the phone's own text size; VoiceOver reads the full category names (D101) | [machine-updates 03](machine-updates/issues/03-cleaner-pages.md) |
| **From build 24 — which changes the stored format (`7084bb11…` → `3ce4f926…`):** scan a machine and add it; its photo shows in every machine list and on its page, where Choose Photo / Take Photo (the real camera, not tested) / Remove Photo… work; the camera and library permission prompts read the new words (D103) | [machine-updates 05](machine-updates/issues/05-machine-photos.md) |
| Add Gym… from Train; Add Exercise's Machines / Exercises tabs in a workout and in a template; the rest of build 9's checks | [tester feedback 02](tester-feedback/issues/02-add-gym-from-train.md), [beta 22](public-beta/issues/22-one-add-exercise-button.md), [23](public-beta/issues/23-template-machines-tab.md) |
| Deleting an account: that Apple's "Apps using Apple ID" list drops the app (never separately confirmed) | [beta 03](public-beta/issues/03-server-and-apple-sign-in.md) |
| VoiceOver by ear and Reduce Motion anywhere; real GPS on the cardio screens; a restore from a backup on a phone; a non-US region | old STATE |

**The user reported on 2026-12-21 that these work** (on the phone, signed in; when and on which build was not said): online food search, a new barcode, a food scan, a machine scan, Ask AI for
Templates.

App Store Connect → App Privacy: confirm sex, age and weight are declared for App Functionality (N14 sends them).

## New wording the user has not looked at

Not blocking; each ticket lists its strings and the decisions its author made: N1 (4 strings), N5, N7, N8, N9/N9b, N10,
N13, N14 ([nutrition tickets](nutrition/issues/)), live-workout 03 (VoiceOver strings), [machine-updates 03](machine-updates/issues/03-cleaner-pages.md) (the redrawn pages' words; the overnight log lists them), [machine-updates 04](machine-updates/issues/04-machine-list.md) (the machine lists' search and group words), [machine-updates 05](machine-updates/issues/05-machine-photos.md) (the consent fact, the Photo row and its alerts, the new camera and library prompts; and two questions: may a machine without a photo add one, and a one-time line for testers who agreed to the old consent — moot since D105 removed that page), [machine-updates 06](machine-updates/issues/06-recognise-machine.md) (every recognition string, shown since D106 — the overnight log lists them), and the camera/photo permission
wording in [copy 01](copy/issues/01-no-ai-wording.md).

## Tests known to flake or fail

As last recorded; on iOS 27.3 only the classes named in [machine-updates 01](machine-updates/issues/01-quick-fixes.md) have run, with no flake seen. Rerun alone before treating one as a defect.

- **Failed on `main` in October, last word not recorded:** `FloodlightHistoryUITests`
  light/dark captures ("a multi-day series draws", likely date-dependent).
- **Under parallel load:** `GymsFlowsUITests.testMachinePageEditsApplyAndDeleteCloses`, `AskAIUITests` goal typing,
  `FloodlightAIRoutineUITests.testBackKeepsInputsAndLeavingTheWeekAsksFirst`, `LogFoodFlowUITests` "2 servings",
  `FloodlightLiveUITests.testMakingAFreshBestAWarmupTakesTheBandAway`,
  `ExercisePresetUITests.testChangingPresetClearsPrefilledInputsBeforeTheyCanBeLogged` (once, a tap right after the keyboard),
  `FloodlightFinishUITests.testCaptureReceiptLightAccessibility` (once, 2026-12-20: its swipes did not reach the exercises),
  the warm-up launch, and a Log food capture that lands on Today.
- **Flaky on GitHub (three times, 2026-12-24 and 25): `AccountTests`' tests that send a stubbed request**, "unreachable": `updateSendsOnlyWhatChangesAndNullRemovesTraining` (36 s in 51599088412, a
  diagnostic run with extra tests; 45 s in 51778609179) and `deletionReadsAppleRevocationCautiously` (48 s in 51781052445). `AccountClient` gives up after 30 s, and all 1703 tests start at once
  on a runner that was about twice as slow as in a green run (median test 163–192 s, against 76 s in 51705435023 on the same app code). Not the app: the failure moves between the
  two. **Likely to come back as tests are added:** give the stubbed session a longer or no real-time limit (test code only; needs its own reviewed change).
- **Flaky (2026-12-24, gym logging 02):** `FloodlightSystemUITests.testRealLiveActivityDoneLogsTheSet` and `…EndsWhenTheWorkoutIsCancelled` fail when
  the simulator's Home Screen stops answering ("App animations complete notification not received", 60 s a step): the rest has run out before the test looks.
  Old and new code alike, on a freshly restarted simulator too; count that line in the log before reading a failure as the app's.
- **Flaky once (2026-12-23, gym logging 01):** `TemplateMachinesUITests/testThePickAtAccessibilitySize` swipes down up to eight times
  to find Biceps Curl; past the top of the list the next swipe closed the picker, and the row was then looked for on Train
  (`/tmp/gym01/ui-r6.xcresult`, two workers). 5/5 alone and its class serially, same build. Fix in the test: stop at the top of the list.
- **Fails on `main` too, on iOS 27.3 (found 2026-12-20, machine updates 04):**
  `FloodlightExercisesUITests.testMachinePageExerciseRowOpensTheExercise` — after a tap on a machine page's exercise row (Gyms →
  Iron Temple → Chest Press 2 → Seated Chest Press) the app's event loop never goes idle and every query times out (line 375,
  "Timed out while evaluating UI query"; the spindump has no samples). Same on `main` `ab009927`
  (`/tmp/machine-updates/runs/t04-main-exercises.xcresult`) and on the ticket 04 branch. `ab009927` already holds machine
  updates 01–03. **It fails on build 23's code too** (the coordinator, 2026-12-20, recorded by machine updates 05): `6534e3ae`,
  `/tmp/b23-exercises.xcresult`, the same "Timed out while evaluating UI query" — so it predates tonight's tickets, and the
  phone's build has the same code; likely iOS 27.3 or a real hang there. **Possibly a real hang** opening an exercise from a
  machine page: worth a look on the phone and a diagnosis.
- **Under parallel load (2026-12-20):** `FloodlightScanUITests.testEditingTheScannedModelSavesItAsTypedWithoutTheLink` did not find the
  saved row twice in a two-worker run, and passed alone.
- **The real Lock Screen card on iOS 27.3:** `FloodlightSystemUITests.testRealLiveActivityDoneLogsTheSet` and
  `…EndsWhenTheWorkoutIsCancelled`: XCTest sometimes waits 60 s at a time for the Lock Screen's animations, and the sample's two-minute rest
  runs out ("the card's Skip", "started its rest"). Restart the simulator and run them alone
  ([machine-updates 02](machine-updates/issues/02-fold-at-start.md)).
- **On GitHub's slow runner only:** `WorkoutActivityContentTests.theTickRunsTheScreensCheckWhileTheScreenOwnsTheWorkout` counts
  real-time ticks; it failed the Tests run on 2026-12-05 and again on 2026-12-20, with no app change either time (1436/1436
  here the same day). Worth a controlled clock before it hides a real failure.
- **History:** `AskAIUITests.testEditingGeneratedWeekKeepsRowsAndSavesOnlyOnce` failed in October and passed in nutrition
  N3's run. Invalid-frame warnings in UI runs do not fail them.
- [dev-speed 02](dev-speed/issues/02-ui-test-launch-unfinished-workout.md): a UI-test launch that finds an unfinished workout.

## Release and server tooling not yet seen working

- **Machine recognition's accuracy has not been measured.** It was turned on without the photo test (D106, the user's
  choice); the gym check above stands in for it. The tool ([measure-06](machine-updates/measure-06.md)) has run only on
  synthetic inputs.

- `server/scripts/feedback.mjs` against the production database since its refactor (tester feedback 03).
- Orca putting a workspace to sleep with a real session in it.
- A Gate S wizard was proposed (agent-skills 02) and never built; worth it before the next stored-format change (build
  24's and build 25's went out with Gate S skipped by the user).
- **If Apple's review flags Guideline 5.1.2(i) (D105)** — sharing personal data with a third-party AI without asking
  first — on a Beta App Review or the App Store review: the fallback is the user's option 2, one line of small text on
  the Scan Machine camera page saying the photo goes to OpenAI (scan-no-consent 01).

## Parked: exercise media

Branch `ericlee4992/beta-18-exercise-media`, worktree `public-beta`; its records are on that branch only
(`work-record/exercise-media/`: ticket 03 and `research/diy-animation-summary.md`). It waits for the user to choose:
make the animations (Blender, starting with three exercises) or buy clips; whether to buy the $18.10 pilot as the
benchmark; whether private motion capture may be used as motion data; and how realistic the figure should look.

## Follow-ups to propose

- **Known gap:** while a workout is minimised, the Lock Screen card's heart rate gets no recurring update (beta 01b, R3-P1).
- `LiveSetRow` / `MachinePickerSheet` hardening against deleted rows, and a UI fixture with planned rest (tester feedback 05).
- Scan-unknown-machine 01's failure paths (a failed workout log, a saved-but-unopened machine) and presets 05's "Couldn't
  Save" alert and re-asked question are proven only by the reviewer's fixtures outside the repo.
- A UI test for Ask AI's Add Gym…; a pre-seeded UI-test store to save each launch's ~4 s.
- `ExerciseProgressView`'s metric pills carry `.accessibilityLabel("Metric")`, hiding each option's name from VoiceOver.
- Training Profile's Weight field sits half under the number pad; a long workout title truncates beside Cancel.
- A client disconnect can leave an AI slot held for the day and the request unlogged (beta 08).
- "Invalid frame dimension (negative or non-finite)" runtime warning in `MachinePhotoUITests.testAScannedMachineKeepsItsPhotoUntilItIsRemoved`
  and ticket 04's last-machine deletion test (both pass; source not isolated; codex-review-05b).
- `scripts/sim-ui.sh` taps did nothing in one session (2026-11-20; snapshots worked).
- A read-only `swiftui-pro` / `swiftdata-pro` check of the existing app, findings into a ticket.

## Notes not yet in the guides

For DEVELOPMENT (or tools-buzz), as one agent-skills ticket:

- **UI tests:** read counts from the xcresult, not a log grep; a sheet over a form with the same accessibility
  identifiers makes `firstMatch` hit the hidden form (give each screen its own prefix); a plain-style List button whose
  label has a Spacer needs `.contentShape(Rectangle())`; the live List is lazy (an index means another row after a
  scroll), a slow swipe over a set row is its swipe-to-delete, and a tap right after the keyboard opens can land on a
  moved row; type into a prefilled field with a tap at its trailing edge and assert the value.
- **Dialogs:** an alert set from inside another one's button is lost; queue it until the dismissal. A small host app
  around the real card, linking the app's debug dylib, checks dialog flows a UI test cannot reach.
- **Runs:** a background wait on a test run must match only the `** TEST … **` line; the unit runner sometimes "hung
  before establishing connection" until `scripts/prepare-test-simulator.sh` ran again; a throwaway capture UI test beats
  `scripts/sim-ui.sh` for a flow of ten steps.
- **Buzz:** the implementer cannot read the reviewer's session scope (the user or dispatcher confirms it); posts can fail
  for minutes (retry); a release needs its own worktree; re-ping a reviewer that has not started in ~15 minutes.

Resolved items must not be revived from old handoffs: chart preset scoping
was fixed, the template caption was accepted, the rest-bar wrap was fixed in ticket 16, and
App Store icon groundwork is already shipped. Queued-alarm ducking is deliberately absent.
