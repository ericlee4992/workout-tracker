# Overnight run, 2026-12-20

The user went to sleep and asked for all six tickets, one after another, without stopping. Their words:

> keep going through the tickets, making sure each one is properly cleared by review before moving on to next. Don't stop,
> unless there's absolutely something you need my approval/decision on. For most things, you can make your own decisions, or
> consult Fable. […] ignore all the backup stuff. no need for that. […] make sure handoff is clear and docs are always updated, so
> that when we start new session we don't lose information. And if context hits around 70-80% on any session, check the handoff
> and memory is clear, then clear session and work.

They want a report in the morning: important decisions, roadblocks and how they were solved, and whether the workflow was kept.

## Rules for every session tonight

1. **The coordinator** (the session that planned these tickets) starts each session and waits for it. Never start the next
   ticket yourself. Build only your ticket.
2. **Merging is approved** for a ticket whose required tests pass and whose Codex review's last line is `Verdict: clear`:
   `--ff-only` into `main` from the home checkout, pushed, remote checked. Nothing is merged without that line.
3. **Decide yourself**, and write each choice that matters in *Decisions* below with the reason. For a hard product or design
   choice, ask Fable (a `fable` subagent, with the files to read), then decide. Stay inside what the user picked.
4. **Screens** are still captured first (default and AccessibilityL, light and dark) and compared with the drawing the user
   chose; save them under `captures/<NN>/` for the morning. Do not wait for the user to look.
5. **No Gate S and no phone backup steps** (the user). The app's own safety copy, the migration tests and the format guard stay:
   they protect testers and are part of the product.
6. **Not tonight — left ready for the user:** a server deploy, publishing the privacy page, a TestFlight build, anything in App
   Store Connect, anything on the phone, and spending on new accounts or services. Build so that `main` works with the server as
   it is deployed now. Draft the words and list the step under *For the user*.
7. **Never weaken a test, skip a review finding, or call something checked that was not.** A finding you reject goes back to
   Codex with the reason.
8. **If stuck** after real attempts: narrow the ticket and record what is left, or stop with `BLOCKED` and the reason.
   A usage limit is not a blocker: note the reset time, and wait.
9. **Heavy runs:** one at a time on this Mac, two UI workers at most, none while Codex builds or tests. Use your own derived data
   path (`/tmp/wt-dd-machine`) so builds are reused.
10. **Context:** at about 70% of your context, stop starting new work: commit, push, and write a *Handoff* section at the end of
    the ticket (branch and commit, what is done and tested, what is next, the open findings, Codex's handle, anything learned),
    then end with `HANDOFF`. The coordinator starts a fresh session from it. Checkpoint before that anyway, after every step that
    would hurt to lose.
11. **At the end:** the ticket's Status and evidence, SPEC, DECISIONS (a D-number), README if behaviour changed, STATE, this log
    and the next ticket's notes are updated, reviewed with the ticket and merged. Then write the last line of your work to
    `/tmp/machine-updates/<NN>.status`: `DONE <merge commit>`, `HANDOFF <commit>` or `BLOCKED <reason>`, and stop. That file is how
    the coordinator knows; write it only when nothing is left running.

12. **GitHub's Tests run:** read a red one. `theTickRunsTheScreensCheckWhileTheScreenOwnsTheWorkout` is a known flake on its slow
    runner ([deferred work](../deferred-work.md)): rerun once, record it, carry on. Any other failure is yours to explain.

## Coordinator (one session; replaceable)

Resume prompt, in any session on this Mac: "You are the coordinator of the overnight machine updates. Read
`/Users/ericlee06/orca/workspaces/Health App/machine-updates/work-record/machine-updates/overnight.md` and continue."

1. **Where things stand:** `git log --oneline -5 origin/main`, the tickets' Status lines, `/tmp/machine-updates/*.status`,
   `/tmp/machine-updates/coordinator.md` (session IDs), and `orca agent list --json`.
2. **Start a ticket:** remove its old status file, then `orca agent launch --agent claude --worktree "path:<this worktree>" --prompt
   "<spec.md's prompt + the overnight line>" --json`; record the ID. Check within three minutes that it is running commands.
3. **Watch:** every few minutes, the status file, the agent's state and the branch's last commit. `done` without a status file means
   it stopped early: read its last reply (`orca agent read`), and answer with `orca agent send`: decide by the rules and go on.
   Working but no commit and no change for an hour: look before touching it.
4. **DONE** → check for yourself: the review file's last line, the test counts in the ticket, `origin/main` holds the commit, the docs
   in rule 11. Then the next ticket. **HANDOFF** → a fresh session on the same ticket, told to start from the Handoff section.
   **BLOCKED** → try to clear it; if it needs the user, skip to the next ticket that does not depend on it (06 needs 05).
5. **Codex:** one terminal in this worktree for all six; its handle goes in `coordinator.md` and the ticket. Since 04 round 2
   (the first passed 70% of its context): **`term_d43be881-4545-4046-95f2-3b641f26c6ab`**.
6. **Morning report:** `work-record/machine-updates/report-2026-12-20.md` — what was built, decisions, roadblocks, whether the workflow was
   kept (checked against Git and the review files, not the sessions' word), what is left for the user.

## Progress

| Ticket | Session | Result |
|---|---|---|
| 01 | `term_e3d083c8…`, 02:59 | **Done:** Codex clear in round 2, `codex-review-01b.md` (round 1: 3 findings, all fixed), merged; unit 1451/1451, affected UI green; phone check open |
| 02 | `term_fb95f5bd…`, 07:34 | **Done:** Codex clear in round 5, `codex-review-02e.md` (rounds 1–4: 8, 5, 4 and 1 findings, all fixed with tests), merged; unit 1494/1494, affected UI green; phone check open |
| 03 | `term_2579a12b…`, 13:27 | **Done:** Codex clear in round 3, `codex-review-03c.md` (rounds 1–2: 5 and 2 findings, all fixed, code ones with tests), merged; unit 1499/1499, the UI scope 64/64; captures in `captures/03` |
| 04 | `term_b0e7684d…`, 16:25 | **Done:** Codex clear in round 3, `codex-review-04c.md` (rounds 1–2: 9 and 3 findings, all fixed, code ones with tests; round 2 by a new Codex, `term_d43be881…`, the first past 70%), merged; unit 1514/1514, UI scope 119/120 (the one fails on `main` too) |
| 05 | `term_1915c2b8…`, 21:57 | **Done:** Codex clear in round 2, `codex-review-05b.md` (round 1: 7 findings — two P1: the permission prompts still said photos aren't kept, a removed photo's bytes could stay in an unlinked row — all fixed with tests), merged; on the final code unit 1536/1536, UI scope 129/130 (the 1 known from build 23) |
| 06 | `term_f69cb5b0…`, 01:40 | **Built and merged, OFF until measured:** Codex clear in round 3, `codex-review-06c.md` (rounds 1–2: 13 and 7 findings — wrong-log paths in the rule, scope checks on It's new, an exact Not this one, the measuring tool's honesty — all fixed with tests); on the final code unit 1578/1578, UI scope 97/98 (the known one) + 40/40; server 365/365; not deployed, nothing measured |

## Decisions

(ticket — what was decided — why)

- **01 — A gym with no machines yet still opens on Machines.** Add Machine… is the first thing there. Only "no gym" opens on
  Exercises; for a template that means no gym exists at all.
- **01 — The picture while the AI looks, and beside an error, is shown whole, in its own tall shape, without brackets.** Filling a
  wider frame would cut its top and bottom, which is what the user complained about. Scan Food's is unchanged.
- **01 — The white buttons over the camera got a dark shade of their own**, because nothing dims the picture any more and a white gym
  wall would hide them.
- **01 — The gym page keeps its Add Machine… where it is**: the ticket names three lists, and 04 works on that page.
- **02 — When its turn comes, a card opens even if the user folded it** (with Fable). Folding it means "not now": the app gets to a skipped
  exercise only after everything below it is done, and otherwise a card only peeked at would stay shut.
- **02 — An exercise added by hand during the workout does not jump to the next one** (with Fable). It starts with one set, so every set would count
  as its last, and Add Set would scroll away each time.
- **02 — Done on the Lock Screen fills in last time's weight and reps for the next exercise.** Only an open card did that before, so with folded cards
  the Lock Screen would have lost its Done button at every new exercise.
- **02 — Choosing another machine before logging a set empties last time's numbers from the old machine.** An older fault that the folding made
  easier to hit. Sets the user edited are kept.
- **02 — Tapping a field and leaving it without typing no longer saves it.** Saving it turned last time's number into a "typed" one (which a machine change then
  kept) and could write a rounded weight back. Typing, even the same number, still saves.
- **02 — A bar the user picks is remembered while the app runs** (the stored format must not change in this ticket). After the app is closed it is kept only while
  last time's numbers are still the ones in the set.
- **03 — The scan page's title follows the Model as edited; "Not identified" stays while the scan found nothing.** So the title and the Model row
  never disagree, and an empty scan still says so (the ticket's rule).
- **03 — New Machine marks only a name that needs a choice** ("New exercise", or several sharing a name), not an existing one's body part (with Fable:
  the drawing's filled row has no such line, and it made the row two lines tall). The scan page shows the body part on each line, as drawn.
- **03 — At six exercises, Add exercise stays dimmed with "Up to 6"** (with Fable): the drawing shows it after six exercises; the limit of six stands.
- **03 — The other scan steps keep "Take another photo"**; only the result page says "Retake photo", as drawn.
- **04 — A single-purpose cable machine goes by its exercise** (with Fable): a cable lat pulldown is under Back. Only a cable *station*
  (D93's: cable-type and lists Cable Crossover) or a machine spanning body parts is Cable & multi-use. The ticket said "a cable-type
  machine"; the user said "cable and multi-use stations", and 15 seeded pulldowns, rows and pushdowns would have left Back and Arms.
- **04 — Core is a machine group, not a sixth `MuscleFamily`.** The five families drive the template icons, the week widget and the
  rings; adding Core there would have changed those screens.
- **04 — Search matches from the start of a word; typos only in words of five letters or more, and only when the word matches nothing as
  typed.** Checked on the whole seeded catalog: substrings found "lat" in "Plate-loaded", and one-letter typos on short words mix up
  back/rack/hack, row/bow/low, dip/hip. Four-letter words forgive two swapped letters ("bakc").
- **04 — A search that found nothing opens Add Machine… with the text where it belongs** (with Fable): a maker in Model, a body-part or
  category word nowhere, anything else in Exercise (the Equipment sheet keeps its exercise).
- **04 — The Equipment sheet's "machines for this exercise" did not exist; built** as "For <exercise>" on top, not repeated below.
- **04 — On the gym page, Cable & multi-use and Other rows show their last use, not a best** (Codex round 1): a best there would be
  one of several exercises', unnamed. A body part's rows show that body part's best.
- **04 — The gym page's Body area grouping became the new groups and its default**; a stored Exercise or A–Z choice stays (nothing stored
  changes). The search keeps its text across a Machines ⇄ Exercises switch, in a workout and in a template.- **05 — Every machine row gets a 40 pt tile: the photo, or the category symbol** (with Fable), in all four lists, so titles line
  up; the gym page's tile was already there.
- **05 — Only a machine with a photo has the Photo row** (Take Photo, Choose Photo, Remove Photo…; with Fable). A machine typed
  in or added before cannot add a photo: the ticket says it shows its symbol "until it is scanned". Left to the user.
- **05 — People who already agreed to the scan's consent are not asked again** (with Fable): the consent is about sending to
  OpenAI, which is unchanged; the kept copy never leaves the phone.
- **05 — A deleted machine keeps its photo**: deleting archives it (D10) and Restore brings it back "as it was"; the privacy
  text says so.
- **05 — The kept copy is at most 600 px** (about 40–80 KB): the page shows 60 pt (180 px at 3×), and 06's choice list a little more.
- **06 — Built, merged, and OFF** (with Fable): `MachineRecognition.isOn = false` until the user has measured it on their
  gym photos, approved the words and deployed — off, the app is exactly as before (no list sent, no new buttons).
- **06 — "Sure" uses the text the phone reads itself** (Vision, on the phone; the advisor): the AI's own text fields saw the
  machine list and could echo it. Also: every proposed exercise must be on the machine (Fable), a library photo never logs
  itself, a machine already on a card opens that card.
- **06 — After a sure scan the sheet closes and the card says "Scanned · <machine>" with Not this one** until its first set
  (Fable), instead of a confirmation step: zero extra taps; Not this one deletes exactly that entry.
- **06 — A second consent key** for the machine list (Fable): people who agreed to the photo see the new fact once; Ask AI's
  setup is not re-asked.
- **06 — The privacy page's words are drafted, not put in `pages.ts`** (it must match the app that ships; the list is not sent
  while off).

## Roadblocks

(ticket — what happened — how it was solved, or what is left)

- **01 — No UI test had run on iOS 27.3.** 62 tests of the affected screens were run on the unchanged code first: all passed, so later
  failures are the change's own.
- **01 — Codex's first round found three real faults:** a late photo could be taken for the next tap, Scan Food's label photo had become
  a square, and a gym deleted during a workout still took new machines. All fixed with a test each; round 2 clear.
- **02 — Codex found two faults that could have logged wrong numbers**, both in sets filled from last time: the bar the user picked could be replaced, and
  one machine's numbers could be logged on another. Both partly older than tonight. Fixed with tests; the review took five rounds, and rounds 2–5 were about that
  older prefill and bar behaviour, which the folding brought out (cards' rows are now built later and more often).
- **02 — Two Lock Screen tests looked broken, and it took a side-by-side run with the old code to see why.** The simulator's Lock Screen sometimes stalls for a
  minute at a time (the old code fails the same way), but one test also failed because the app now scrolls, which is right; that test was updated.
- **03 — Codex's first round found four real faults in the redrawn pages**, none of them data loss: a pick among two exercises sharing a name came back after the
  name was cleared and retyped, a body part could be read off the wrong row when two rows share an id, rows fell under 44 pt at small text sizes, and Retake
  could throw away answers being typed at large text. Fixed with tests; round 2 found one more case of the shared-id lookup (same id and same name), fixed the
  same way the machine lists already settle it; round 3 clear.

- **04 — A first UI run that ran nothing and said "exit 0".** The 116 test names went to `xcodebuild` as one word (zsh does not split a
  variable); the xcresult had 0 tests. Rerun through a bash script; counts read from the xcresult every time since.
- **04 — 11 older tests assumed the flat A–Z list** (rows on screen without scrolling, or a scroll-up loop that closed the sheet once the
  row was further down). Fixed in the tests; one more, `testMachinePageExerciseRowOpensTheExercise`, **fails on `main` too** — the
  app stops going idle after opening an exercise from a machine page. Recorded in deferred work as a possible real hang. **The
  coordinator then ran it on build 23's code (`6534e3ae`, `/tmp/b23-exercises.xcresult`): it fails there too**, so it predates
  tonight and the phone's installed build has the same code (recorded by 05).
- **04 — Codex took three rounds** (9, then 3 findings, then clear): a search whose field had gone could still filter or fill New
  Machine; plurals and typos let unrelated machines into a short list ("press" → Cybex Prestige, "legs" → Legend Fitness); a maker
  typed as one word went to Exercise; the search hid the dumbbell swap and the "equipment locks" note; unnamed bests on stations;
  repeated work per keystroke; the dumbbell button could take another row than the sheet named. All fixed with tests. The first
  Codex passed 70% of its context in round 1; round 2 and 3 went to a new one (`term_d43be881…`).- **05 — The first fixture run read the wrong file.** With `-uiTestReset` the app writes `Caches/UITestStore/UITestStore.store`,
  not `default.store`, so the first copy was an old store; found because the counts were wrong (no live workout).
- **05 — Codex's round 1 found two P1s:** the system camera/library prompts still said "the app does not save it" (already
  untrue for meals), and a failed second save — or the app stopping between the two — could leave a removed photo's bytes
  in a row nothing could reach. Fixed: new prompt words; the bytes are cleared in the first save, and a launch sweep deletes
  an emptied row left behind. Round 2 clear.
- **05 — The UI scope took about an hour on two workers** (130 tests); Codex was sent round 1 during it, told to review
  first and run nothing until the run's done file existed, which kept the two heavy runs apart.
- **05 — A photo replaced in a separate context did not show on the open machine page** (a unit test caught it). Replace and
  remove now work in the page's own context, in two saves, so a failure undoes exactly without `rollback()`.
- **06 — The first rule let a maker alone be "sure"** while another machine of that maker was at the gym (a test of the
  ticket's "fits that machine and no other" caught it), then the fix stopped a fully read model ("Hammer Strength
  Iso-Lateral Row") because a machine typed as just "Hammer Strength" also fit. Settled: a less specific fit does not
  count against the pick; a machine whose words include all of the pick's does.
- **06 — The line saying why the list opened never showed**: Add Exercise's sheet content read a stale value. The line now
  travels in the opening itself (`.sheet(item:)`), found with an on-screen readout in one UI run.
- **06 — Codex took three rounds (13, 7, then clear)**, nearly all on how a wrong automatic log could still happen: a weight
  stack's numbers, a maker read but ignored, a cleaned answer upgraded to "certain", duplicate ids, a new machine that
  failed its own Add and Log (another context), and a measuring tool whose rescore could resend photos or hide a wrong
  match. Each fixed with a test; the whole scope ran again after each round.
- **06 — The live schema check needed a free port**: `wrangler dev`'s default range was taken by another app on this Mac
  (its 403 was not the server's); run on 127.0.0.1:8871.

## For the user

- **Check on the phone (01):** scan a machine: the picture shown next should be exactly what the camera showed, and the buttons over
  the camera easy to see in a bright gym. The simulator has no camera, so only a drawn stand-in was tested.
- **Check on the phone (02):** start a template: the first exercise open, the rest folded. Log its last set, in the app and then once from the Lock Screen: the
  next exercise opens, filled in and in view.
- **New wording (02):** if choosing equipment cannot be saved: "Couldn't Save — The equipment wasn't changed. Try again."
- **Look at (04):** every machine list grouped by body part with a search on top — Add Exercise → Machines, the Equipment sheet,
  a template's Machines tab, the gym page (where stations and "Other" rows now show only their last use, no best). Captures in `work-record/machine-updates/captures/04/`. Try "chest", "nautilus", "hammer".
- **New wording (04):** "Search machines"; "No machines match “…”"; "For <exercise>" atop the Equipment sheet; groups "Cable &
  multi-use" and "Other".
- **Possible hang (found by 04; also on `main` and on build 23's own code, `6534e3ae`):** opening an exercise from a machine page
  (Gyms → gym → machine → an exercise) stopped the app answering in the simulator. Build 23 — on your phone — has the same code,
  so it is worth trying there; recorded in deferred work.
- **Look at (03):** scan a cable station and add a machine by hand: the two pages should read like the drawing you picked — short rows, the body part on
  each exercise line, the category as five buttons. Captures in `work-record/machine-updates/captures/03/`.
- **New wording (03):** "Retake photo"; "Or type it in"; "Model not read" / "Type it in below" (a scan that saw the exercise but no maker); "Up to 6" beside a
  dimmed Add exercise; "<N> exercises are called “<name>” — choose one" on New Machine; category words Pin stack, Plates, Cable, Rack, Bodyweight.
- Ticket 06's accuracy has not been measured on real machines: the gym photos (two angles of about ten machines) are still needed
  before the automatic match can be trusted.
- **Look at (05):** scan a machine and add it: its photo shows in the lists (Add Exercise → Machines, the Equipment sheet, a
  template's Machines tab, the gym page) and on its page, where Photo → Choose Photo / Take Photo / Remove Photo… change it.
  Captures in `work-record/machine-updates/captures/05/`. Machines added before keep their symbol.
- **New wording (05), in the app now:** the camera prompt "Photograph equipment, a meal or a food label. With your
  permission, AI features send the photo through Stacked’s server to OpenAI. A machine you add or a meal you log keeps its
  photo on this iPhone." and the photo-library prompt "Choose a photo of equipment, a meal or a food label. …" (both said
  "the app does not save it", untrue for meals since D82); "The photo couldn’t be kept. Try again, or retake it."; the consent's fact "A small copy stays on this iPhone if you add the machine. Stacked’s
  server keeps none." (was "Photo not saved by the app or Stacked’s server"); the machine page's "Photo" row; menu "Take
  Photo", "Choose Photo", "Remove Photo…"; "Remove photo of <machine>?" / "The machine goes back to its category symbol. The
  photo can’t be restored." / "Remove Photo"; failures "Couldn’t Save" / "The photo wasn’t changed. Try again." / "The photo
  wasn’t removed. Try again."
- **Privacy page (05), changed in `server/src/pages.ts`, not deployed — approve, set `POLICY_EFFECTIVE_DATE`, then deploy:**
  Camera and photos now reads "… A meal photo you log is kept in the app on your iPhone with its entry, so your log can show
  it, and is deleted with the entry. When you add a machine from a photo (Scan Machine), a small copy of that photo, without
  its location or camera details, is kept in the app on your iPhone with the machine, so your lists of machines can show it;
  it shows whatever was in frame, which may include other people. You can replace or remove it on the machine’s page.
  Deleting a machine keeps its photo with it, so the machine can be restored as it was, until you remove the photo. Other
  photos are not kept. …"; the export item says "meal and machine photos themselves are not included".
- **Note for the privacy words (05):** a deleted machine keeps its photo (so Restore brings it back), and there is no way to remove
  that photo without restoring the machine first (Gyms → gym → Deleted Machines → Restore, then Remove Photo…).
- **To decide (05):** may a machine without a photo (typed in, or added before) add one from the camera or library on its
  page? And Fable's idea for testers who agreed to the old consent: a one-time line on their next scan result, "A small copy
  of this photo is kept on this iPhone with the machine. Remove it on the machine’s page." — not built.
- **Scan a machine you have (06) — built, merged, OFF; nothing was measured.** Before it is turned on: (1) **your photos** —
  two angles of about ten machines you have and a few you don't, run with `work-record/machine-updates/measure-06.md`
  (the tool is ready; it needs a copy of the app's data and a local server); the bar is zero wrong automatic logs;
  (2) **approve the words** below (the consent wording is moot: D105, 2026-12-21, removed the scan's permission page; the privacy page's draft stays); (3) set `POLICY_EFFECTIVE_DATE`, **deploy the server** (it already accepts the list;
  the app before 06 is unaffected); (4) set `MachineRecognition.isOn = true` in a build, add a line to README, then check
  on the phone: scan a machine you have during a workout (it logs, the card says "Scanned · …" with Not this one), one
  you don't (the new-machine page), and one from a gym's page (Already at …).
- **New wording (06), in the app but shown only when on:** "Scan Machine" beside Add Exercise and beside Add Machine…;
  ~~consent "Send equipment photos and this gym’s machines to OpenAI?", the fact "Your machines at this gym: names, models,
  categories and exercises", "Allow and continue"~~ (removed 2026-12-21, D105); the card's "Scanned · <machine>" / "Not this one"; "Which machine is
  this?" / "Pick it, or add it as new." (or "Find it at <gym>, or add it as new."), "All machines at <gym>", "It’s new";
  "Already at <gym>" / "This machine is in your list." / "Open Machine"; "Pick from Machines"; "Sign in to scan machines.
  Pick yours below.", "Couldn’t reach the server, so nothing was scanned. Pick the machine below.", "You’ve used today’s
  scans. Pick the machine below.", "The scan didn’t work. Pick the machine below."; "That machine isn’t at <gym> any
  more, or the workout changed. Nothing was logged."; "The machine was saved, but the workout changed meanwhile, so it
  wasn’t logged."; added in the review rounds: "Couldn’t Take It Out" / "The exercise is still in the workout. Try
  again."; "<machine>’s exercises couldn’t be read. Try again."; "The workout changed meanwhile. Nothing was saved.";
  "The machine was saved, but its exercise is gone, so it wasn’t logged."; "The machine was saved but couldn’t be added
  to the workout. Try again."
- **Privacy page (06), drafted — approved by the user 2026-12-23 and added by [gym logging 01](../gym-logging/issues/01-turn-on-recognition.md):** in *What is sent*, replace "for machine
  identification, the photo (re-encoded on your iPhone without its location or camera details) and the app’s list of
  exercises;" with "for machine identification, the photo (re-encoded on your iPhone without its location or camera
  details), the app’s list of exercises and, so that a machine you already have can be recognised, the machines at that
  gym — each one’s name, model, category and exercises, whether you typed them or they came from the app’s catalog; not
  the gym’s name, the machines’ photos or your history on them;". To know when approving: names you typed (a machine's,
  or your own exercises') go to OpenAI as you wrote them.
- **Stored format (05):** the next build changes it (`7084bb11…` → `3ce4f926…`); the app's safety copy runs first. You waived
  the phone backup for tonight; Gate S is yours to decide before installing.
