# Current project state

Updated **2026-12-05 ([agent-skills 08](../work-record/agent-skills/issues/08-asc-key-upload.md) merged: TestFlight
archive and upload sign in with the user's Admin App Store Connect API key (`…L99U`, on this Mac only), so the Xcode
sign-in no longer stops uploads — Codex clear in round 5; live export check passed; the first real upload with it is
build 24's. Build 23 still waits on the user: Gate S, then Developer).** Before that: **2026-12-05 09:25 EST ([0.2.0 (23)](../work-record/release/0.2.0-build-23.md) uploaded — machine-settings 02
(My Settings removed, D97) and scan-unknown-machine 02 (one-exercise machines read exercise first, D98); release review
clear; no What's New; not in any group yet (the user's step). **Gate S before the phone (build 20) installs 23** —
format `802d4257…` → `7084bb11…`. After-upload check done: sync check clean, Fable cross-check clear.)** Before that: **2026-12-05 (both
next-update tickets merged).** Before that: **2026-12-04 (machine-settings 02 merged into `main` — My Settings and its notes removed, D97, format
`a9e75644…` → `7084bb11…` (**Gate S** before the phone installs the next build — that is build 23), export v18; Codex `417ed00b` clear in
round 3. Next: [scan-unknown-machine 02](../work-record/scan-unknown-machine/issues/02-machine-row-order.md) on branch
`ericlee4992/machine-row-order`; the newest upload is still 0.2.0 (22), waiting on the user).** Before that: **2026-12-04 (next update in progress: [machine-settings 02](../work-record/machine-settings/issues/02-remove-my-settings.md) —
remove My Settings and its stored notes, Gate S — then [scan-unknown-machine 02](../work-record/scan-unknown-machine/issues/02-machine-row-order.md) —
one-exercise machines read exercise over model; the newest upload is still 0.2.0 (22), waiting on the user).** Before
that: **2026-12-04 (Codex reviewers now run `codex/gpt-6.2-astra` — the user; tools-paseo updated. Earlier today:
agent-skills 07 merged — AGENTS.md trimmed 204 → 136 lines and Graft removed entirely, repo and user-level; nothing is
in progress; the newest upload is still 0.2.0 (22), waiting on the user).** Before that: **2026-12-04
(agent-skills 06 merged — after every TestFlight upload, step 11: a hook adds the checklist,
`scripts/release-sync-check.sh` and a Fable cross-check of the records; nothing is in progress; the newest upload is
still 0.2.0 (22), waiting on the user).** Before that: **2026-12-04 (handoff after
build 22): nothing was in progress.** [0.2.0 (22)](../work-record/release/0.2.0-build-22.md) was uploaded 19:08 EST — scan-unknown-machine 01 (D96: a new machine is Exercise, Model, Category, typed on New Machine or filled in by a scan and edited; Add and Log in a workout); release review clear; server deployed `48018d36`; no What's New; not added to any group (the user's step); GitHub Tests + Server green on `31cae5b4`. **Gate S before the phone installs 22** (format `802d4257…` → `a9e75644…`). Before that: **2026-12-04 (handoff): nothing is in progress.** [0.2.0 (21)](../work-record/release/0.2.0-build-21.md) was uploaded 2026-12-04 04:06 EST (shipped commit `4409b73c`; [exercise-presets 05](../work-record/exercise-presets/issues/05-presets-in-the-workout.md), presets during a workout, D95; no What's New; release review clear; GitHub Tests green on `4f8f57a9` — the same app code before the build number; **no Gate S** — the phone has build 20 and the stored format `802d4257…` is unchanged; not added to any TestFlight group — the user's step). `main` is clean, the home checkout matches it, no task worktree is open. Before that: **the phone has [0.2.0 (20)](../work-record/release/0.2.0-build-20.md) installed** (the user, 2026-12-03) **and so do the testers; nothing is in progress.** Build 20 was uploaded 2026-11-30 23:08 EST (shipped commit `7dc623f3`; live-workout 05, fold an exercise card; no What's New; release review clear; uploaded with no group; **the user, 2026-11-30 later: testers have build 20**). **Nothing is in progress: `main` is clean and the home checkout matches it; no Paseo worktree is open.** The Gate S that stood before the phone installed 19/20 is no longer pending: the phone is on 20 (stored format `802d4257…`); whether the backup was taken first was not said. Earlier 2026-11-30: [live-workout 05, fold an exercise card](../work-record/live-workout-fixes/issues/05-fold-exercise-card.md) — merged into `main` (D94; Codex clear round 4; Driver: Buzz; no stored-format change; shipped in build 20). Earlier 2026-11-29 16:40 EST: [0.2.0 (19)](../work-record/release/0.2.0-build-19.md) uploaded (`main` `eeebc939`; tester-feedback 04 + 05; no What's New; Codex release review clear; not in any group yet — Developer only for now, Friends later). **Gate S before the phone (build 17) installs 19** (format `802d4257…`). Earlier 2026-11-29: [tester-feedback 05, set-complete crash](../work-record/tester-feedback/issues/05-set-complete-crash.md) fixed and merged (Codex clear, round 1): the workout card and screen skip an exercise deleted+saved by Finish, Delete Exercise or Cancel (shared `isLive`); ships in build 19. Earlier 2026-11-29: [tester feedback 04, add an existing exercise to a machine](../work-record/tester-feedback/issues/04-add-existing-exercise-to-machine.md) merged (D93; Codex clear round 1; Unit plan 1365/1365): type an existing name in New Exercise at a machine → "Use “…” at <machine>"; added at a cable station → every cable station. Stored-format change `802d4257…` (the Gate S for build 19). Earlier 2026-11-29: [tester-feedback 03, TestFlight feedback script](../work-record/tester-feedback/issues/03-testflight-feedback-script.md) merged (Codex clear, round 2): `server/scripts/testflight-feedback.mjs` reads TestFlight's own feedback. Earlier 2026-11-29: [agent-skills 05, Buzz tooling](../work-record/agent-skills/issues/05-buzz-tooling.md) merged (Codex clear, round 4) — a task can also be driven from Buzz ([tools-buzz](agents/tools-buzz.md)); Paseo stays the default. Earlier 2026-11-21: [0.2.0 (18)](../work-record/release/0.2.0-build-18.md) uploaded 00:28 EST — N16 pick a day on Today; no Gate S (the phone has build 17, the user 2026-11-21); no What's New. Earlier 2026-11-20: N16 merged (D92, Codex clear). Earlier: the prompt audit fixes merged (agent-skills 04); `scripts/sim-ui.sh` (agent-skills 03); [0.2.0 (17)](../work-record/release/0.2.0-build-17.md) (My settings) uploaded 2026-11-18 — Gate S on the phone before it installs build 17. Earlier: 0.2.0 (13) N12 and (12) N13/N14. The previous STATE (Floodlight delivery, the Oct 10–11 free re-sign, the Oct 3 public-beta handoff) is
archived byte-for-byte: [STATE before TestFlight](archive/STATE-2026-10-13-before-testflight.md). Verify Git on resume.

## RESUME HERE (2026-12-05)

- **Done 2026-12-05: [agent-skills 08 — upload with an App Store Connect API key](../work-record/agent-skills/issues/08-asc-key-upload.md)**
  (the user: "set it up for the sign-in expiring problem"; Admin role, the user's choice). `scripts/testflight.sh`
  reads `uploadKeyId` from `~/.appstoreconnect/stacked.json` (the key in `~/.appstoreconnect/private_keys/`, mode 600 —
  outside the repo); `scripts/testflight.sh auth` says which sign-in is used; a refused key exits 3, a wrong set-up 1,
  never a fallback; logs mask the IDs. Test `scripts/test-testflight-auth.sh` 48/48. Codex `417ed00b` rounds 1–4 not
  clear (hardening: strict loader, masking, classifier, log writing), round 5 clear. Live: build 23's archive signed
  with the key (export only, nothing uploaded). Branch `ericlee4992/asc-key-upload` kept. GitHub Tests 47541600964 on `5c03175b`
  failed on attempt 1 (three timing tests on a slow runner; no app change) and passed on the rerun.
- **Uploaded 2026-12-05 09:25 EST — [0.2.0 (23)](../work-record/release/0.2.0-build-23.md)** (`main` `6534e3ae`;
  archive `/tmp/stacked-release-0.2.0-23/Stacked-0.2.0-23-6534e3ae.xcarchive`, `/tmp` — not durable). Release review
  Codex `417ed00b` clear in round 3 (wording only: the What to Test note, revised twice with the user's approval).
  The first upload hit an expired App Store Connect session (exit 2); the user signed in again and the rerun succeeded.
  **Waiting on the user:** Apple's processing → **Gate S** (back up the phone, on build 20, before it installs 23) →
  Developer → Builds → + → 23 → Add → install; Friends when wanted with the note in the record. Say when the phone
  has 23 (the next Gate S baseline, format `7084bb11…`). **After-upload check
  done** (step 11: sync check clean; Fable `61d28b34` clear in round 3). **Open (the user's go):** archive the Paseo workspace
  `wks_ada8d733d3c546b6` (its Codex agent `417ed00b`, "Test progress" terminal); branches kept. **Done 2026-12-05:**
  uploads sign in with an App Store Connect API key ([agent-skills 08](../work-record/agent-skills/issues/08-asc-key-upload.md)).
- **Done 2026-12-05: [scan-unknown-machine 02](../work-record/scan-unknown-machine/issues/02-machine-row-order.md)** —
  D98: a machine with no catalog model offering one exercise reads that exercise over its Model in Add Exercise →
  Machines, the Equipment sheet, Templates → Machines, the gym's list and the card pill; lists sort by the shown line;
  rows sharing an exercise id resolve one way everywhere (`ExerciseByID`). Codex `417ed00b` — rounds 1–2 not clear
  (4 P2 + 2 P3, then 2 P2), round 3 clear. Unit 1436/1436; UI scope 79/80 + fix runs (flakes rerun alone, recorded).
  Captures `work-record/scan-unknown-machine/captures/02/`. Merged into `main`. No stored-format change. Shipped in
  0.2.0 (23), with machine-settings 02.
- **Done 2026-12-04: [machine-settings 02](../work-record/machine-settings/issues/02-remove-my-settings.md)** — My
  Settings removed with its stored notes (the user chose deletion). D97 reopens D91. Stored-format change
  `a9e75644…` → `7084bb11…` → **Gate S before the phone installs the next build — build 23** (its release record says
  so); fixture `Build22.store` + `MachineNotesRemovalMigrationTests` (row-for-row); export v18 (older backups with
  notes still read). Codex `417ed00b` — rounds 1–2 not clear (3 P2 + 1 P3, then 1 P2 + 2 P3, all test/evidence
  fixes), round 3 clear. Unit 1421/1421 (before the round fixes; the changed suites 12/12 after). Merged into `main`
  (branch `ericlee4992/remove-my-settings` kept). Captures `work-record/machine-settings/captures/02/`.
- **Done 2026-12-04: [agent-skills 07](../work-record/agent-skills/issues/07-agents-md-trim.md)** — the user's AGENTS.md
  audit (option B: duplicates and stale lines cut, 204 → 136 lines) and **Graft removed completely** (the user: "lets
  just completely get rid of graft"): AGENTS.md's sections, `opencode.json`, `.ignore`, the `.gitignore` line; done
  outside the repo already — `npm uninstall -g @nanonets/graft`, Codex's Graft MCP entry and 4 hooks (backup
  `~/.codex/backup-before-graft-removal-2026-12-04/`), `~/graft`, every checkout's `graft/`. Worktree
  `~/.paseo/worktrees/1qmeipq9/agents-md-trim` (Paseo `wks_87f0e0c962efc164`), branch `ericlee4992/agents-md-trim`;
  Driver: Paseo; Fable advice `50a811fa-…`; Codex `8f45f6b8-a3a1-49ad-8197-3f5aab5cbb01` clear in round 1; merged into
  `main`. Leftover `graft mcp` processes stopped. Its workspace `wks_87f0e0c962efc164` is archived (gone from `paseo
  workspace ls`, checked 2026-12-05); agent-skills 06's workspace is still open (below); branches kept.
- **Done 2026-12-04: [agent-skills 06](../work-record/agent-skills/issues/06-after-upload-cross-check.md)** (the user,
  2026-12-04: a hook after a successful TestFlight upload, an up-to-date check and a Fable cross-check; Fable reports,
  the release session fixes). Merged into `main` (Driver: Paseo; Claude implemented; Codex
  `e7444683-adf5-4e51-afde-1589c7ad7ed1` reviewed — rounds 1–2 not clear, 4 + 1 × P2 fixed; round 3 clear). **From the
  next upload on:** testflight-release step 11 — `scripts/release-sync-check.sh <version> <build>`, then a Fable agent
  with the brief in [release-cross-check](agents/release-cross-check.md) until `Verdict: clear`. The project hook
  (`.claude/settings.json`) adds that checklist after a foreground `scripts/testflight.sh upload` that prints
  `UPLOAD OK`; **a Claude session loads it at start**, so sessions opened before this merge (and Buzz agents) do not
  have it — step 11 is in the skill either way. Trial on build 22: Fable `08a454fa-8402-4cfd-a2cd-500d28a679aa` clear
  in round 3 ([report](../work-record/release/fable-crosscheck-0.2.0-build-22.md)); its fixes are in this STATE and
  README. **Open (the user's go):** archive the workspace `wks_afdf97e117f40a52` (worktree
  `~/.paseo/worktrees/1qmeipq9/release-cross-check`, its Fable and Codex agents; branch
  `ericlee4992/release-cross-check` kept). **Seen on build 23's upload (2026-12-05), in its weaker form:** the upload
  command had a timestamp `echo` appended, so the hook said it could not tell the `UPLOAD OK` line was this upload's
  and still pointed to steps 10–11. Its full form needs the upload run as its own command; not yet seen.
- **Start here (checked 2026-12-05 after build 23's upload; corrected by its Fable cross-check):** nothing is in
  progress but the after-upload check above; build 23 waits on the user. `main` is the commit carrying this STATE
  (verify: `git fetch && git status`); the home checkout `~/orca/projects/Health App` is on a clean `main` at that tip.
  App code on `main` = build 23's shipped commit `6534e3ae` (records only after it). GitHub Tests 47530556471 and
  Server 47530556557 green on `3c3a5bac` (the runs on `6534e3ae` and `9f2fcb4b` were cancelled by the next push). The
  release archive checkout `~/orca/workspaces/Health App/release-build` is detached at `6534e3ae`. **Paseo, open (the
  user's go to archive):** `wks_ada8d733d3c546b6` (worktree `~/.paseo/worktrees/1qmeipq9/remove-my-settings`, on
  `ericlee4992/release-0.2.0-23` = `main`'s records) with the release session's own agent `4bc5c09c-…`, the Codex
  reviewer `417ed00b-3004-41d7-9257-7dd1632afe00`, the Fable cross-checker `61d28b34-7f1d-47f4-ad4a-860bc6fb6dbc` and a
  "Test progress" terminal; `wks_afdf97e117f40a52` (worktree `~/.paseo/worktrees/1qmeipq9/release-cross-check`,
  agent-skills 06; its agents closed); `wks_daa99c939467928c` (the home checkout, local; its agent `f34e6028-…`
  closed). `wks_68165e2c84ed3823` (simple-unknown-machine) and `wks_87f0e0c962efc164` (agents-md-trim) are archived
  (checked 2026-12-05 with `paseo workspace ls`); every older "archive the Paseo workspace …" note further down is done.
  `git worktree list` also shows the parked `~/orca/workspaces/Health App/public-beta` (branch
  `ericlee4992/beta-18-exercise-media`, keep; see `beta-18` in the history below). Branches kept (all merged):
  `ericlee4992/remove-my-settings`, `ericlee4992/machine-row-order`, `ericlee4992/release-0.2.0-23`,
  `ericlee4992/release-0.2.0-22`, `ericlee4992/simple-unknown-machine`, `ericlee4992/presets-in-workout`,
  `ericlee4992/release-0.2.0-21`, `ericlee4992/handoff-2026-12-04`; tags `design/scan-unknown-machine-prototype`,
  `design/presets-in-workout-prototype` (`751c952e`). **Next product work is the user's to pick.**
- **History — superseded by build 23 (22 was never added to a group; the steps above for 23 replace these). Was: waiting on the user — build 22:** Apple's processing → **Gate S** (back up the phone's data) **before** the phone
  installs 22 — keep 22 out of Developer or Automatic Updates off until then → **Developer** → Builds → + → 22 → Add →
  install → in a workout, Add Exercise → Machines → Add Machine…: type an exercise and a model, or Scan Machine and
  check what it read → Add and Log. **Friends** when wanted, with the What to Test note in the
  [release record](../work-record/release/0.2.0-build-22.md). Say when the phone has 22 (the next Gate S baseline,
  format `a9e75644…`). Build 21 was never added to a group; 22 supersedes it (21's steps below are history).
- **Uploaded 2026-12-04 19:08 EST — [0.2.0 (22)](../work-record/release/0.2.0-build-22.md)** (archive
  `/tmp/stacked-release-0.2.0-22/Stacked-0.2.0-22-dd385f1f.xcarchive`, `/tmp` — not durable). Release review clear
  (Codex `29bb162e`); Unit plan 1433/1433 on the release branch; the first upload hit an expired App Store Connect
  session (exit 2), the user signed in again and the rerun succeeded.
- **Done 2026-12-04: [scan-unknown-machine 01](../work-record/scan-unknown-machine/issues/01-name-it-on-the-spot.md)**
  (D96; Driver: Paseo; Claude implemented, Codex `29bb162e` reviewed — round 1 not clear, 3 × P2 fixed; round 2 clear).
  Shipped in 0.2.0 (22). Stored-format change: `MachineInstance.equipmentType` (pin `a9e75644…`, fixture
  `Build21.store`, export v17). Server deployed on the user's go (`48018d36`: the scan answer's `equipmentType`, a
  readable brand under generic). **Open:** a real signed-in scan (first on the phone with 23 — 22 was never installed); VoiceOver by ear; the
  failure paths (a failed workout log, a saved-but-unopened machine) are verified only by Codex's fault-injection
  fixture outside the repo, not by a repo test; `ExercisePresetUITests.testChangingPresetClearsPrefilledInputsBeforeTheyCanBeLogged`
  failed once in a batch (a tap right after the keyboard) and passed alone — not filed.
- **Notes from scan-unknown-machine 01, not yet in the guides** (propose with the Buzz notes below): `scripts/sim-ui.sh`
  at ~10 s a tap was too slow to walk a 10-step flow — a throwaway capture UI test was faster and gave Default +
  AccessibilityL; a sheet presented over a form with the same accessibility identifiers makes `firstMatch` hit the
  hidden form (give each screen its own id prefix); a background `until grep` for a test run must match only the
  `** TEST … **` end line (an `error:` alternation stopped at the first failing test); a plain-style list Button whose
  label has a Spacer is tappable only on its text without `.contentShape(Rectangle())`.
- **Uploaded 2026-12-04 04:06 EST — [0.2.0 (21)](../work-record/release/0.2.0-build-21.md)** (`main` `4409b73c`, archive
  `/tmp/stacked-release-0.2.0-21/Stacked-0.2.0-21-4409b73c.xcarchive`, `/tmp` — not durable): exercise-presets 05 (D95). No
  Gate S, no server deploy, no What's New. Release review clear (Mac-astra, Buzz); Unit plan 1418/1418; GitHub Tests
  47299329553 / Server 47299329541 green on `4f8f57a9` (the same app code, before the build number); the first upload
  hit an expired App Store Connect session (exit 2), the user signed in again and the rerun succeeded. Release workspace
  `wks_7c02fbff16f693d5` archived.
- **Done 2026-12-04: [exercise-presets 05](../work-record/exercise-presets/issues/05-presets-in-the-workout.md)** (D95;
  Driver: Buzz; implementer Mac-opus, reviewer Mac-astra) — Codex clear in round 6 (rounds 1–5 not clear: 10, 6, 5, 1, 1
  findings, all fixed; the ticket has each round). On the card: "⋯" → Add Preset…; suggestions by exercise and machine
  (`PresetSuggestions`); sets already logged under None can join a new preset (asked once). **Shipped in 0.2.0 (21).**
  Workspace `wks_94d0cf260ca02392` archived. **Open:** VoiceOver by ear; a try on the phone; the "Couldn't Save" alert
  and a re-asked question are verified only with the reviewer's dialog fixtures (outside the repo), not by a repo test.
- **Phone facts (the user, 2026-12-03): the phone has 0.2.0 (20) installed** — commit `7dc623f3`, stored format
  `802d4257…` (`StoreFormatGuardTests.approvedFingerprint`). It came from build 17 (`016aa14c…`), so it crossed
  build 19's format change; **whether Gate S was taken before that install was not said** (the app's own N1 safety
  copy runs before an update first opens the data). This is the baseline for the next release's Gate S question:
  Gate S is needed only if a build changes the stored format from `802d4257…` or rewrites stored rows or preferences
  on first launch. Every "Gate S before the phone installs 19/20" and "the phone has build 17" line below is history.
  Testers have build 20 too (the user, 2026-11-30).
- **Open for the user (nothing blocks new work):** on the phone, try the fold (D94) with VoiceOver by ear, and the
  Lock Screen's Done finishing an exercise — both are covered by tests only; say whether the Gate S backup was taken
  before build 20 was installed, if it matters to keep on record. README's "not yet in TestFlight" labels were
  removed 2026-11-30 because testers have build 20. Older open items (phone checks of builds 12–18, App Privacy,
  dated chores, follow-ups to propose) are in their own bullets further down and were not re-checked. **Next product
  work is the user's to pick** (candidates: the competitor-gaps research list and the follow-ups below).
- **Notes from the first Buzz-driven task, not yet written into the guides** (propose as an agent-skills ticket):
  the implementer cannot read the reviewer's Buzz session scope, so tools-buzz's check needs the user or the
  dispatcher to confirm it at dispatch; Buzz posts can fail for minutes ("identity service is unreachable") — keep
  working and retry; a release from Buzz needs its own worktree and the reviewer told the new path; the unit runner
  on WT-iPhone27 sometimes "hung before establishing connection" until `scripts/prepare-test-simulator.sh` was run
  again; in live-workout UI tests the List is lazy (an index means a different row after a scroll), a slow swipe over
  a set row is its swipe-to-delete, and a tap right after the keyboard opens can land on a row that scrolled under it.
  From exercise-presets 05 (2026-12-04): read UI counts from the xcresult (`xcrun xcresulttool get test-results
  summary`), not a log grep (a grep missed two runner-killed tests); typing into a prefilled field needs a tap at its
  trailing edge and a value assertion (a plain tap put digits before the value: "7570"); a SwiftUI alert/dialog set from
  inside another one's button is lost — queue it and present after the dismissal; Mac-astra's dialog fixture (a host
  app around the real card, linking the app's debug dylib) checks on-screen dialog flows a UI test cannot reach — worth
  a guide entry; if Mac-astra has not started ~15 min after a dispatch, re-ping it once.
- **Uploaded 2026-11-30 23:08 EST — [0.2.0 (20)](../work-record/release/0.2.0-build-20.md)** (`main` `7dc623f3`,
  archive `/tmp/stacked-release-0.2.0-20/Stacked-0.2.0-20-7dc623f3.xcarchive`): live-workout 05, fold an exercise card
  (D94); no What's New; a one-line What to Test note (in the record); no server deploy. Release review clear
  (Mac-astra, Buzz); Unit plan 1389/1389 on the release branch; GitHub Tests 46569691863 / Server 46569691826 green on
  `9c49d134` (the same app code). **Not added to any group** (the user: Developer only for now). **Gate S before the
  phone installs 20** — the phone has build 17 and builds 19–20 have the stored format `802d4257…`: keep 20 out of
  Developer (or Automatic Updates off) until the backup is done. **The user's steps:** processing → Gate S → Developer
  → install → try it → Friends later. Paseo workspaces `wks_c1d69ba2447659c0` (release-0-2-0-20) and `wks_10625ef00070d565`
  (fold-exercise-card) archived 2026-11-30 on the user's go; branches kept (their local `build/` results went with
  the worktrees).
- **Done 2026-11-30 — [live-workout 05, fold an exercise card](../work-record/live-workout-fixes/issues/05-fold-exercise-card.md)**
  (Driver: Buzz; implementer Mac-fable, reviewer Mac-astra; branch `ericlee4992/fold-exercise-card`; its worktree
  and Paseo workspace `wks_10625ef00070d565` are archived). Built:
  a chevron folds a card to its name and sets done ("Next" tag); a finished card folds itself when a set is logged in
  another exercise (the user's option A); folds live on the workout's runtime (through minimise, never stored — no
  Gate S). D94, SPEC, README updated; prototype at tag `design/fold-card-prototype`. Round 1 (Mac-astra, `…/codex-review-05.md`): not clear, three P2 —
  cleared values after a fold, a reopened card refolding, auto-fold after a failed save — all fixed with tests (the
  ticket's "Codex round 1"). Round 2 (`…/codex-review-05b.md`): not clear, 2 × P2 + 1 × P3 — a
  failed first save discarding another pending edit, an unfinished card reopened then finished staying open, the
  cleared-fields UI test — fixed ("Codex round 2"). Round 3 (`…/codex-review-05c.md`): not clear, 1 × P3 (an earlier
  auto-fold kept an unfinished reopen exempt) — fixed, one line. Verified: Unit plan 1389/1389; UI last run in round
  3 (Mac-astra 42/42). Round 4 (`…/codex-review-05d.md`): **clear**, no findings.
  **Merged into `main`** on the user's "merge" (the reviewer's Buzz session scope was not confirmed; the ticket says
  why that was accepted). Branch `ericlee4992/fold-exercise-card` kept. **Shipped in 0.2.0 (20).** **Left for the
  user:** VoiceOver by ear and the Lock Screen's Done on a phone.
- **Uploaded 2026-11-29 16:40 EST — [0.2.0 (19)](../work-record/release/0.2.0-build-19.md)** (`main` `eeebc939`,
  archive `/tmp/stacked-release-0.2.0-19/Stacked-0.2.0-19-eeebc939.xcarchive`): tester-feedback 05 crash fix and 04
  add an existing exercise to a machine (D93); no What's New; the user's What to Test note (in the record); no server
  deploy (03 is Mac scripts only). Codex release review clear (agent `1b2e62ee-…`), no tests rerun (the user's
  decision; CI Tests 46242096427 / Server 46242096384 green on the same app code). **Not added to any group** (the
  user: Developer only for now, Friends later). **Gate S before the phone installs 19** — the phone has build 17 and
  19 changes the stored format to `802d4257…`: keep 19 out of Developer (or Automatic Updates off) until the backup is
  done. **The user's steps:** processing → Gate S → Developer → install → try it → Friends later.
  GitHub Tests 46313521281 on `main` `c01292bd` green (the `eeebc939` run was cancelled when the later push replaced it).
  **Cleanup (the user's go):** archive the Paseo workspace `wks_abf0f0ecb87deb12`
  (`~/.paseo/worktrees/1qmeipq9/release-0-2-0-19`) and its Codex agent `1b2e62ee-…` (branch kept).
- **Done 2026-11-29 — [tester-feedback 05, crash after completing a set (build 10)](../work-record/tester-feedback/issues/05-set-complete-crash.md)**
  (Codex clear round 1, no findings; merged into `main`; branch `ericlee4992/set-complete-crash` kept). Cause: after
  Finish (it deletes untouched exercises), Delete Exercise or Cancel, the List redrew the card of the deleted+saved
  exercise and read `plannedRepsBySet`; SwiftData trapped. Only exercises with a planned rest (templates with rest
  times, AI routines, Repeat) were exposed; present through build 18. The user doesn't remember the tap. Fix: shared
  `isLive` (`Domain/ModelLiveness.swift`); the card draws nothing for a gone entry; `ActiveWorkoutView` uses `isLive`.
  `DeletedEntryCardTests` 5/5 (red before); Unit 1350/1350, merged with 04 1370/1370; Workout UI classes 47/47 (Codex);
  GitHub Tests 46240390662 on `main` `33de3f7e` green. Adds no stored-format change
  (04's Gate S still applies to the next build). **Not yet on a phone** — it ships in 0.2.0 (19), uploaded 2026-11-29. Follow-up candidates
  (the user to pick): `LiveSetRow`/`MachinePickerSheet` liveness hardening, a UI fixture with planned rest.
  **Cleanup (the user's go):** archive the Paseo workspace `wks_dfb3503463a391fa`
  (`~/.paseo/worktrees/1qmeipq9/set-complete-crash`) and its Codex agent `1bb959ae-…`.
- **Done 2026-11-29 — [tester feedback 04, add an existing exercise to a machine](../work-record/tester-feedback/issues/04-add-existing-exercise-to-machine.md)**
  (D93; Codex clear round 1, [report](../work-record/tester-feedback/codex-review-04.md); merged into `main`; branch
  `ericlee4992/machine-link-exercise` kept; prototype tag `design/machine-link-prototype`). In New Exercise opened from a
  machine, a name that already exists gets "Use “Face Pull” at Cable Station" (never a duplicate exercise); the
  machine page gets Add Exercise… and "Added by you" rows with remove. Added at a cable station (cable model whose own
  list has Cable Crossover) → every cable station at any gym; elsewhere → that machine. `MachineExerciseLink` rows,
  export v16. **Stored-format change** `802d4257…` (from `016aa14c…`, builds 17–18; fixture `Fixtures/Build18.store`)
  → **Gate S before the phone installs build 19**; ships in 0.2.0 (19), uploaded 2026-11-29.
  Verified: Unit plan 1365/1365 (`build/results/tf04-unitplan.xcresult`), MachineLinkUITests 7/7 (`tf04-ui1` + `tf04-ui2`); GitHub Tests 46237379756 on `main` `d59cf832` green.
  **Cleanup (the user's go):** archive the Paseo workspace `wks_cb49d01bb0845e35` (`~/.paseo/worktrees/1qmeipq9/machine-link-exercise`)
  and its Codex agent `1a10f20e-…`.
- **Done 2026-11-29 — [tester-feedback 03, read TestFlight feedback](../work-record/tester-feedback/issues/03-testflight-feedback-script.md)**
  (Codex clear round 2; merged; branch `ericlee4992/testflight-feedback` kept). `cd server && node
  scripts/testflight-feedback.mjs list | show <id> | screenshot <id> | crashlog <id> [--print] | prune` — read-only;
  config `~/.appstoreconnect/stacked.json` (`keyId`, `issuerId`, `appId`) + `~/.appstoreconnect/private_keys/AuthKey_<keyId>.p8`,
  outside the repo (server/README → *Reading TestFlight feedback*). The 15-day download clean-up is shared with
  `feedback.mjs` (`server/scripts/feedback-downloads.mjs`). Live: 3 known items (2 screenshot, 1 crash). No
  TestFlight downloads kept (no prune date due). GitHub Server 46232098095 and Tests 46232098067 on `main` `e574451a`
  green. Not verified: `feedback.mjs` against production D1 after the refactor.
  **For the user:** the app's Apple ID was already in the repo before this task (this file, public-beta 01) and in
  the ticket's first commit `52240ebc`; not a secret like the key, so history was not rewritten (the user's call).
  **Cleanup (the user's go):** archive the Paseo workspace `wks_9fd426c595850813` (`~/.paseo/worktrees/1qmeipq9/testflight-feedback`)
  and its Codex agent `a2317ae2-…`.
- **Done 2026-11-29 — [agent-skills 05, Buzz tooling](../work-record/agent-skills/issues/05-buzz-tooling.md)**
  (Codex clear round 4; merged; branch `ericlee4992/buzz-tooling` kept): [tools-buzz](agents/tools-buzz.md) — a task
  whose ticket says `Driver: Buzz` runs from a Buzz thread (Claude agents implement, Mac-astra reviews; the worktree
  is still a Paseo workspace). **Next (the user's go):** the first Buzz-driven ticket as the pilot (Buzz settings
  first: Mac-astra and the implementer as Stacked's default agents, Mac-astra's session scope "One session per
  thread"). **Cleanup (the user's go):** archive the Paseo workspace "Buzz tooling: tools-buzz.md"
  (`wks_587d7deb1c93c6d3`) and its Codex agent `658d8ebd-…`.
- **Still open — [0.2.0 (18)](../work-record/release/0.2.0-build-18.md) uploaded 2026-11-21 00:28 EST** (`main`
  `a5534e4a`; N16 pick a day on Today, D92; no What's New; the user's What to Test note; no server change; **no
  stored-format change, no Gate S** — the phone has build 17 installed (the user, 2026-11-21); Codex release review
  clear, Unit 1345/1345). **The user's steps:** processing → Developer → install → try picking a day and logging to it
  → Friends with the What to Test note → Submit. **Cleanup (the user's go):** archive the Paseo workspace
  `~/.paseo/worktrees/1qmeipq9/today-pick-day` and its Codex agent `7b92d3ab-…` (branches kept).
- **Done 2026-11-20 — [N16, pick a day on Today](../work-record/nutrition/issues/16-pick-a-day-on-today.md)** (D92;
  Codex clear round 2; merged; branch `ericlee4992/today-pick-day` kept; prototype tag `design/today-pick-day-prototype`).
  No stored-format change. `scripts/sim-ui.sh` taps did nothing that session (snapshots fine) — worth a look.
- **Was installed on the phone until build 20 replaced it (see Phone facts at the top)** (the user, 2026-11-21, after its Gate S): [0.2.0 (17)](../work-record/release/0.2.0-build-17.md)** — uploaded 2026-11-18 01:17 EST (`main` `8812bfda`; machine-settings 01 My settings, D91; stored-format change `016aa14c…`, the format build 18 keeps).
- **Done 2026-11-19 — [agent-skills 04, prompt audit fixes](../work-record/agent-skills/issues/04-prompt-audit-fixes.md)**
  (Codex clear; merged). Left for the user to decide: the 10 project skill copies that differ from the
  `mattpocock-skills` plugin's; the user-level `orchestration` skill's Orca reviewer rule vs this project's Paseo one.
- **Done 2026-11-19 — [agent-skills 03, simulator screen control](../work-record/agent-skills/issues/03-simulator-control.md)**
  (Codex clear round 4; merged; branch `ericlee4992/simulator-control` kept). `scripts/sim-ui.sh` drives the simulator's
  screen (snapshot → tap/type/swipe by accessibility identifier → screenshot) through MobileBuildMCP 2.7.1's CLI,
  installed user-local (`npm install -g mobilebuildmcp@2.7.1`) with telemetry off (`.mobilebuildmcp/config.yaml`); not
  registered as an MCP server. DEVELOPMENT → *Simulator screen control*. Limits: US-keyboard typing only, ~10–13 s per
  action. **Next (the user's go):** the Gate S wizard before the phone installs 0.2.0 (17).
- **Done 2026-11-18 — [agent-skills 02, workflow skills](../work-record/agent-skills/issues/02-workflow-skills.md)**
  (Codex clear round 2; merged; branch `ericlee4992/workflow-skills` kept): project skills `review-round` (one Codex
  review round, author's side) and `testflight-release` (every upload; replaces DEVELOPMENT's checklist, which now
  points to it). **Next in this line (the user's go):** a Gate S wizard (the `wizard` skill) — needed before the phone
  installs 0.2.0 (17).
- **Done 2026-11-17 — [machine-settings 01, My settings](../work-record/machine-settings/issues/01-my-settings.md): done, merged into `main`** (history: My settings was removed by machine-settings 02, D97, 2026-12-04) (branch `ericlee4992/my-settings` kept; prototype at tag `design/my-settings-prototype`). D91. `MachineSettingsNote` (cascade from `MachineInstance`), the card line / first-use chip / "⋯" item, machine page rows, export v15. **Verified:** Unit plan 1327/1327 (`build/results/unit-ms2.xcresult`), MySettingsUITests 9/9 (`ui-ms1`), the round-2 fix's suites 17/17 (`unit-ms3`); Codex rounds 1 (1 × P2, fixed) → 2 clear (`work-record/machine-settings/codex-review-01*.md`; Codex agent `4442d010-…`). **Stored-format change:** `approvedFingerprint` `016aa14c…` (from `9d83c203…`, builds 12–16) — **Gate S before the phone installs the next TestFlight build**; it ships in the next build (the user's call). **GitHub Tests 44241084942 on `main` `4c91d905` green.** **Next:** the user's TestFlight steps for 15–16; then the competitor-gaps list. **Cleanup (the user's go):** the Paseo workspace for `~/.paseo/worktrees/1qmeipq9/machine-settings` and Codex `4442d010-…` can be archived (branches kept).
- **Earlier — [0.2.0 (16)](../work-record/release/0.2.0-build-16.md) uploaded 2026-11-15 14:41 EST**
  (`main` `0449f245`; live-workout 04, D90; no What's New; no Gate S; no server change; Codex release review clear;
  the CI timing-test fix merged first, branch `ericlee4992/ci-timing-tests`). **The user's steps:** processing →
  Developer → install → try Done on the Lock Screen after a rest → Friends with the What to Test note (in the record) →
  Submit. GitHub Tests on `main` `f67efbed`: **43753859116 green**. Everything before machine-settings 01 is merged and pushed.
  **Cleanup (the user's go):** Paseo workspaces "Tester feedback: one scan + add gym"
  (`~/.paseo/worktrees/1qmeipq9/tester-feedback`, Codex `4ba7c5cd-…`) and "Log a set from the Lock Screen"
  (`~/.paseo/worktrees/1qmeipq9/lock-screen-log-set`, Codex `d1f3aad2-…`) can be archived (branches kept).
  **Next work (the user to pick):** a phone check of builds 15–16 first; then the competitor-gaps research list (below).
- **Done 2026-11-15 — [live-workout 04, log a set from the Lock Screen](../work-record/live-workout-fixes/issues/04-log-set-from-lock-screen.md)**
  (D90; Codex clear round 4; merged into `main`, branch `ericlee4992/lock-screen-log-set` kept). Once rest is over the
  Live Activity shows the current set ("Now") with Done; Done logs exactly the set shown (a fingerprint; a stale card
  logs nothing and refreshes) and starts its rest through the same path as the in-app check. Along the way: D48's
  superset rule moved into `RestTimerService.restAfterCompletionChange`; D43's heart-rate rest check moved into
  `WorkoutHeartRateCoordinator` (the screen claims/releases it; the runtime runs it minimised or cold, with its own
  tick); failed saves roll back. Unit 1312/1312; real Lock Screen Done test passes. **Not yet on a phone** — it ships
  in the next TestFlight build (the user's call). Workspace "Log a set from the Lock Screen" and its Codex agent
  `d1f3aad2-…` can be archived (the user's go).
- **[0.2.0 (15)](../work-record/release/0.2.0-build-15.md) uploaded 2026-11-15 01:18 EST**
  (`main` `ed8825ad` + records; tester feedback 01 + 02; no What's New; no Gate S; Codex release review clear). Server
  deployed the same night (privacy page effective November 15, 2026, checked live). **The user's steps:** processing →
  Developer → install → try Scan Machine in Add Machine and Add Gym… from Train → Friends with the What to Test note
  (in the record) → Submit. **Cleanup (the user's go):** the Paseo workspace "Tester feedback: one scan + add gym" and
  its Codex agent `4ba7c5cd-…` can be archived (branches kept).
- **Done 2026-11-15 — [tester feedback](../work-record/tester-feedback/README.md)** (worktree
  `~/.paseo/worktrees/1qmeipq9/tester-feedback`, Codex reviewer agent `4ba7c5cd-…` there; branches kept):
  [01 one machine scan](../work-record/tester-feedback/issues/01-one-machine-scan.md) (D88; Codex clear round 3; GitHub
  Tests on `main` 43674788460 green) — the machine form's one scan row "Scan Machine"; the on-device reader, New
  Model's "Suggest exercises", their tests, the corpus harness and CI's `STACKED_CI` skip removed.
  [02 add a gym from Train](../work-record/tester-feedback/issues/02-add-gym-from-train.md) (D89, option C; Codex clear
  round 4) — "Add Gym…" at the end of Train's gym menu, "Add Your Gym…" in place of the empty picker; the gym and its
  remembered selection are one rollback-safe save (`GymCreation`). Unit plan 1297/1297.
- **Follow-ups to propose:** the flaky `GymsFlowsUITests/testMachinePageEditsApplyAndDeleteCloses` (parallel load) and
  `AskAIUITests` goal typing under load; a UI test for Ask AI's Add Gym….
- **Done 2026-11-14 — [scanner 07](../work-record/scanner-accuracy/issues/07-remove-plate-ask-ai.md)** (merged into
  `main`; branch `ericlee4992/remove-ask-ai-plate` kept). The user asked whether machine scans all use GPT: Scan
  Machine sends one photo (label or whole machine) to the server's `scan-machine` flow on GPT-5.6 Terra; the machine
  form's "Read label on device" reads with Vision on the phone, no AI. At the user's request the unreachable plate
  "Ask AI" (Claude) and the direct Claude client were removed, and D56's model line corrected (D34, D53, D56, D79).
  Full Unit plan 1361/1361, label + suggestion UI tests 3/3; Codex clear round 1 (`work-record/scanner-accuracy/
  codex-review-07.md`). Not verified: a live signed-in "Suggest exercises" (the parse reads the same bytes).
- **Done 2026-11-14 — GitHub CI fixed + T6 default (merged, `main` `0a4bed76`; branch `ericlee4992/ci-and-t6` kept).**
  The Tests workflow, which never passed in 216 runs, now runs the Unit plan on GitHub's `xcode-27` image (Xcode 27.2;
  macos-26's Xcode 26.6 could not compile the app). Root cause of the old "hangs": `VNRecognizeTextRequest` never returns
  on the virtual Mac, so the 9 tests that run on-device text recognition are `.disabled(if: TestEnvironment.isCI)` there
  and run locally (the corpus harness still runs on CI in its Vision-free `SCANNER_LLM=1` mode; all of these were
  removed with the on-device reader in tester feedback 01). Per-test allowance
  600 s; a 12-minute stack-sample heartbeat goes into the `xcodebuild-log` artifact. Two live-activity tests had 90 s
  rests that ran out while they waited minutes for the main actor on the runner; they now use an hour (`f6d76f08`,
  test-only). README, AGENTS.md and DEVELOPMENT's CI note describe all this; DECISIONS T6 records the review default.
  **Verified:** Codex rounds 1 (3 findings, fixed) → 2 clear → 3 clear (`work-record/dev-speed/codex-review-ci*.md`);
  locally the Unit plan 1370/1370 and the affected suites per round (`build/results/`); GitHub runs 43592530127
  (branch) and **43593969132 (`main`, first green on main)**: 1370 tests, TEST SUCCEEDED. Gotchas: `gh run view --log`
  is empty while a run is in progress (use `gh api repos/ericlee4992/workout-tracker/actions/jobs/<id>/logs`); Swift
  Testing results only print at the end of the run on CI.
- **Shipped:** **0.2.0 (14) uploaded 2026-11-13 16:14 EST** (`main` `20634c0f`): [live-workout 03](../work-record/live-workout-fixes/issues/03-chart-from-workout.md)
  (the chart from a live exercise, by machine) + [N15](../work-record/nutrition/issues/15-save-any-food.md) (save any
  food you open); no What's New (the user), no Gate S; record `work-record/release/0.2.0-build-14.md`. **The user's
  next steps:** Developer → install → try the live chart and the food bookmark → Friends with the What to Test note →
  Submit. Builds 12 and 13 were uploaded before it (their records hold their own steps: build 12 needed **Gate S**
  on the phone before installing — N13/N14 changed the stored format; build 13 did not).
- **Done 2026-11-14 (from the user's `/insights` review; merged, `main` `d5abfdbf`):** `scripts/testflight.sh` (archive / check / upload — the
  export options are written fresh each run; exit 2 = Xcode signed out), DEVELOPMENT's TestFlight checklist steps 3–5,
  an AGENTS.md accuracy pass (implementer per ticket, a pre-review self-check list, the STATE-top rule, CI's real
  status, delete rules, the design rule) and this STATE top. Codex clear (round 3); merged into `main`. T6's default is
  now "Claude implements, Codex reviews" (the user, 2026-11-14).
- **Next product work (the user to pick):** [research on what other apps lack](../work-record/research/2026-11-13-competitor-gaps.md)
  (2026-11-13). Proposed first: machine setup memory (seat/pins, with a note), logging a set from the Lock Screen,
  an "oil or sauce?" question after a meal-photo estimate; then the "It's taken" swap and a beginner machine card.
- **Still unverified on a phone (the user's TestFlight installs):** P1 workout lag, acceptance 1–2
  ([ticket](../work-record/performance/issues/01-workout-lag.md)); the first signed-in Generate Goals request
  (N14, [build 12 record](../work-record/release/0.2.0-build-12.md) — **Gate S before installing build 12 or later**
  if the phone is on build 11 or older: builds 11 (N13) and 12 (N14) each changed the stored format; 13 and 14 did not); the first signed-in Korean search (김치찌개) and Korean barcode (N12,
  [build 13 record](../work-record/release/0.2.0-build-13.md)); live-workout 03 and N15 (build 14).
- **Open for the user (not blocking):** live-workout 03's VoiceOver strings ("Last time", "Same model at another gym",
  "Not on this machine", "Other equipment", "All machines", "Progress"); N13's and N14's strings and own decisions
  (their tickets); App Store Connect → App Privacy: sex / age / weight declared for App Functionality (N14).
- **Follow-ups to propose:** a dev-speed ticket for the flaky live "New best" band test waits
  (`testMakingAFreshBestAWarmupTakesTheBandAway`); [dev-speed 02](../work-record/dev-speed/issues/02-ui-test-launch-unfinished-workout.md);
  moving CI off the `xcode-27` preview label once GitHub ships a GA image with Xcode 27.
- **The user's rules from 2026-11-13:** match the app's current screens, not the outdated ios-design skill (AGENTS.md);
  no violet, icon-only bookmark; no link field for photo meals/items (content match, no Gate S).
- **Dated chores:** delete server D1 backups `~/WorkoutTracker-Backups/server/2026-11-11-release-r` by **2026-12-11** and
  `2026-11-12-n14-ai-goals` by **2026-12-12** (the privacy policy promises it).
- **Own models (separate, private repo `github.com/ericlee4992/stacked-ml`, local `~/orca/projects/stacked-ml`):** the
  user's RTX 5080 Windows laptop sets up the environment and runs/trains models there, starting with meal photos
  (compare local vision models with GPT first, distil only if needed). Its docs/STATE.md "For the app repo" lists
  anything that needs an app/server change (routing to a self-hosted model + privacy wording) — done from the Mac.
- **Cleanup (the user's go):** Paseo workspaces "N12 Korean food DB" (Codex agent `006b23e1-…`), "N13 goal setup"
  (`edd217f6-…`) and "Workout chart + save foods" (its worktree `~/.paseo/worktrees/1qmeipq9/workout-chart-machines`
  and Codex agent `562c6d70-…`; every branch in it is merged) can be archived. Branches are kept.

## History below (older NOW entries; superseded by RESUME HERE)

- **2026-11-13: RESUME HERE as it stood before the 2026-11-14 rewrite (superseded; kept verbatim):**
  - **0.2.0 (14) uploaded 2026-11-13 16:14 EST** (`main` `20634c0f`; live-workout 03 + N15; no What's New, no Gate S;
    release review clear; record `work-record/release/0.2.0-build-14.md`). **The user's next steps:** Developer → install →
    try the live chart and the food bookmark → Friends with the What to Test note → Submit. The Paseo workspace
    "Workout chart + save foods" and its Codex agent `562c6d70-…` can be archived (branches kept).
  - **Next tickets (the user, 2026-11-13), in order, in Paseo workspace "Workout chart + save foods"
    (`~/.paseo/worktrees/1qmeipq9/workout-chart-machines`):** 1) [live-workout 03 — the chart from a live workout, by
    machine](../work-record/live-workout-fixes/issues/03-chart-from-workout.md) (branch `ericlee4992/workout-chart-machines`);
    2) [N15 — save any food you open](../work-record/nutrition/issues/15-save-any-food.md). D87. Each UI-first, Codex clear,
    merged before the next. Release afterwards: the user's call.
    **Ticket 1 — DONE: Codex clear (round 3), merged into `main` 2026-11-13** (branch kept; Codex agent
    `562c6d70-3c94-4da0-9760-a287cdd9a84b` in this workspace — reuse it for N15). Open for the user: its new strings
    (ticket). Follow-up to propose: a dev-speed ticket for the flaky live "New best" band test waits. **N15 — DONE: Codex clear (round 3), TodayTrain 72/72, merged
    into `main` 2026-11-13** (branch kept). Both tickets of this workspace are merged; the workspace can be archived.
    The user's rules from this session: no link field for photo meals/items (content match, no Gate S); no violet,
    icon only; match the app's current screens, not the ios-design skill (AGENTS.md). Open for the user: live-workout
    03's new VoiceOver strings; a release (TestFlight) is the user's call. Follow-up to propose: a dev-speed ticket for
    the flaky live "New best" band test waits.
  - **N12 Korean food data — DONE: merged into `main` and server deployed 2026-11-13** (Codex clear, round 4; branch
    `ericlee4992/nutrition-12-korean-db` kept; [ticket](../work-record/nutrition/issues/12-korean-food-database.md), D86,
    review `work-record/nutrition/codex-review-n12.md`). Worker **`16f93322`** with secrets `MFDS_API_KEY` +
    `FOODSAFETY_API_KEY`; privacy "Effective November 13, 2026"; no migration. The user approved screens, strings and
    privacy wording. **0.2.0 (13) uploaded 2026-11-13 01:55 EST** (`main` `f6faa31f`, release review clear; record
    `work-record/release/0.2.0-build-13.md`; What's New "New: Korean foods"). **The user's next steps:** Developer →
    install (**no Gate S**) → signed in, a Korean search (김치찌개) and a Korean barcode (the first live N12 check) →
    Friends with the What to Test note → Submit. Follow-up:
    [dev-speed 02](../work-record/dev-speed/issues/02-ui-test-launch-unfinished-workout.md). Workspace "N12 Korean food
    DB" and its Codex agent `006b23e1-…` can be archived.
  - **Git:** `main` = N12 + the deploy date commit; home checkout updated.
  - **Shipped to TestFlight:** **0.2.0 (12)** uploaded 2026-11-12 17:55 EST = P1 workout lag + N13 goal setup + N14 AI
    goals (build 11 was uploaded earlier the same day; the user kept the version at 0.2.0 so external review is likely
    skipped). Records: `work-record/release/0.2.0-build-11.md`, `0.2.0-build-12.md`.
  - **Server:** deployed 2026-11-12 (Worker `4c9d03db`, migration 0009, privacy "Effective November 12, 2026").
  - **The user's next steps (not the agent's):** App Store Connect → build 12 to Developer → **Gate S on the phone before
    installing** (stored-format change since build 10: N13 + N14) → install and check Generate Goals signed in (the first
    live `nutrition-goals` request), What's New, a workout (P1's phone check: P1 acceptance 1–2) → Friends with the edited
    What to Test note → Submit.
  - **Next ticket (agent):** **0.2.2 = [N12 Korean food DB](../work-record/nutrition/issues/12-korean-food-database.md)**
    (needs the user's data.go.kr key) — in its own Paseo worktree off `main`; a new Codex reviewer agent there (the one in
    the N13 workspace, `edd217f6-…`, goes when that workspace is archived).
  - **Open for the user (not blocking):** N13's and N14's new strings and own decisions (their tickets); App Store Connect
    → App Privacy: sex / age / weight declared for App Functionality (N14).
  - **Dated chores:** delete server D1 backups `~/WorkoutTracker-Backups/server/2026-11-11-release-r` by **2026-12-11** and
    `2026-11-12-n14-ai-goals` by **2026-12-12** (the privacy policy promises it).
  - **Own models (separate, private repo `github.com/ericlee4992/stacked-ml`, local `~/orca/projects/stacked-ml`):** the
    user's RTX 5080 Windows laptop sets up the environment and runs/trains models there, starting with meal photos
    (compare local vision models with GPT first, distil only if needed). Its docs/STATE.md "For the app repo" lists
    anything that needs an app/server change (routing to a self-hosted model + privacy wording) — done from the Mac.
  - **Cleanup:** archive Paseo workspace "N13 goal setup" (`~/.paseo/worktrees/1qmeipq9/nutrition-13-goal-setup`); the
    P1 workspace was archived earlier. Branches are kept.

- **2026-11-12: N14 AI goals DONE — Codex clear (round 3), merged into `main`; server deployed.** [Ticket](../work-record/nutrition/issues/14-ai-goals.md),
  D85, review `work-record/nutrition/codex-review-n14.md`. Nutrition goals = numbers + Generate Goals; the plan from the
  server signed in (fallback: the calculation); `NutritionGoal.generated` (fingerprint `9d83c203…`, fixture
  `Build11.store`); Profile → Ask AI removed. Server: migration 0009, Worker `4c9d03db` (privacy "Effective November 12,
  2026" with the goal-setup exception); D1 backup `~/WorkoutTracker-Backups/server/2026-11-12-n14-ai-goals` (delete by
  2026-12-12). **0.2.0 (12) uploaded 2026-11-12 17:55 EST** (`main` `5058a16e`; record `work-record/release/0.2.0-build-12.md`) — next the user: Developer, **Gate S on the phone before installing**, Generate Goals signed in, then Friends. Not yet: a
  signed-in goal request from a device. For the user: N14's new strings (ticket). Branch kept; the worktree
  (`~/.paseo/worktrees/1qmeipq9/nutrition-13-goal-setup`, workspace "N13 goal setup") can be archived.
- **2026-11-12: N13 goal setup DONE — Codex clear (round 3), merged into `main`.** Branch
  `ericlee4992/nutrition-13-goal-setup` (kept); workspace "N13 goal setup" can be archived. D84 = the user's prototype
  answers. Stored-format change (NutritionGoal + desired weight + pace; fingerprint `d339bba6…`; fixture
  `Release020.store`). Evidence: Unit 1326/1326, UI 32/32 then 7/7 after fixes ([ticket](../work-record/nutrition/issues/13-goal-setup.md#progress),
  review `work-record/nutrition/codex-review-n13.md`). Codex agent `edd217f6-2a56-463d-abf4-8bbcf958a5af` (this
  workspace). **Next: 0.2.0 (11)** (P1 + N13; record `work-record/release/0.2.0-build-11.md`, branch
  `ericlee4992/release-0.2.0-11`) — **uploaded 2026-11-12 04:32 EST** (`main` `4be8a758`; release review clear) — next the user: Developer group, then Friends
  with the What to Test note;
  **Gate S on the user's phone before installing build 11** (stored-format change); then P1's phone check. For the user
  (not blocking): N13's new strings and own decisions (ticket).
- **2026-11-11 (late): tooling moved from Orca to Paseo** (the user; Orca may come back — its setup is kept in
  [tools-orca](agents/tools-orca.md), the active one is [tools-paseo](agents/tools-paseo.md)). Codex reviewer = a Paseo
  Codex agent, `gpt-6-astra` high, **full access** (the user). The Orca terminal IDs below are retired. **0.2.1 started:**
  P1 workout lag in Paseo workspace "P1 workout lag" (`wks_82b6a9c32a163410`,
  `~/.paseo/worktrees/1qmeipq9/perf-01-workout-lag`, branch `ericlee4992/perf-01-workout-lag` off `main` `97e63f9`);
  diagnose with measurements first, then N13. **P1 fixed on the branch (2026-11-11, `f379ba7`, pushed, not merged)**: the lag's
  causes and a typed-values-prefilled-over bug fixed; idle with heart rate 19.0 s of 20 s frozen → 2.3 s; Unit plan
  green (1,289). See the [ticket](../work-record/performance/issues/01-workout-lag.md#progress). Workout plan 73/74
  (the known flake passes alone). **Codex clear (rounds 1–2, `4c01a810`)** — Paseo Codex agent `2208216c-5a8a-48fa-ab89-876ff0ffdd22`
  (reuse it). **Merged to `main` 2026-11-12.** Phone check: the user tests it in the TestFlight build 0.2.0 (11) (planned as 0.2.1)
  (their choice) — P1 acceptance 1–2 stay open until then. Next: N13 goal setup on its own branch. Still the user's: release 0.2.0 (10) to Friends with the What to Test
  note, then the phone check.
- **Resume here (2026-11-11): R in progress** (branch `ericlee4992/release-r`; ticket
  `work-record/nutrition/issues/11-combined-release.md` → Progress has the checklist state, drafts and what waits for
  the user). Done: limits kept, full UI suite (381/386 + fixes), What's New (build 10) and What to Test approved,
  README, privacy/support copy (Codex clear), **server deployed 2026-11-11** (migrations 0007+0008, `USDA_API_KEY`,
  Worker `901eda5d`; backup in `~/WorkoutTracker-Backups/server/2026-11-11-release-r`, delete by 2026-12-11). Next:
  App Privacy done (Search History added). **Stacked 0.2.0 (10) uploaded 2026-11-11 20:07 EST** from `main` `e48ca60`.
  In Developer; **the user installed it and is testing** (2026-11-11) — Gate S was not taken first (the N1 safety copy
  covers the update; offer a container copy). Friends: the user, soon, with the What to Test note.
  **Next updates (the user, 2026-11-11):** **0.2.1** = [P1 workout lag](../work-record/performance/issues/01-workout-lag.md)
  ("the whole app lags during a workout": typing, scrolling, Add Exercise) then [N13 goal setup](../work-record/nutrition/issues/13-goal-setup.md)
  (required on first launch, no skip; asks sex and age too; reference screenshots local only in ~/Downloads);
  **0.2.2** = [N12 Korean food DB](../work-record/nutrition/issues/12-korean-food-database.md) (the user's data.go.kr key).
  **N8 DONE — Codex clear (round 5), merged into `main`.** N8 = barcode (Open Food
  Facts → USDA branded) + online search (USDA generic) through the server (`server/src/food.ts`, migration 0008, D1
  cache, per-account limit) and the app (Barcode mode, lookup screens, Log food "More foods", serving picker,
  credits). Live check done with the user's USDA key (temporary `server/.dev.vars`, deleted). **At R:** apply
  migration 0008 and set the Worker secret `USDA_API_KEY` (the user's; `npx wrangler secret put USDA_API_KEY`), deploy.
  5 Codex rounds (12 findings, all fixed: GTIN forms, ml vs g, logs, malformed replies, nutrient bounds, credits, the
  online row's check). Evidence, own decisions and new strings in the N8 ticket. Known flaky (parallel only, pass
  serially): `LogFoodFlowUITests` "2 servings", warm-up launch, a LogFood capture landing on Today.
  Codex terminal `term_df72a91c-b1a6-47a2-aedb-5b652fc9e0d0` (~context left: check before reuse).
  **For the user (not blocking):** N8's own decisions and new strings, the privacy draft's "Barcodes and food search"
  paragraph (N8 ticket); earlier tickets' items below.
  **C1 + N9b DONE: Codex clear (round 3), merged into `main`** (branch
  `ericlee4992/c1-n9b`). C1: no "AI" wording outside feature names (lines in `work-record/copy/issues/01-no-ai-wording.md`).
  N9b: Apple Health — Profile → Apple Health (read weight, read Burned, save weight, save food), reconcile sync by sync
  ids (`Domain/HealthNutritionSync.swift`, `Domain/HealthKitNutritionStore.swift`); 3 Codex rounds (T1 privacy: Ask AI
  prefills only an entered weight; S1–S7, R2-S1 fixed). Evidence and Verified / Not verified in the N9 ticket.
  **N10 DONE (2026-11-11): Codex clear (round 3), merged** — Progress body/food charts (Add Chart → Nutrition), History's
  food line → a day's food page (ticket `work-record/nutrition/issues/10-progress-history-nutrition.md`).
  **Next (the user, 2026-11-11):** N8 (barcode + online search by name, approved), then R. Codex terminal now
  `term_df72a91c-b1a6-47a2-aedb-5b652fc9e0d0` ("Review N10 round 2 (Codex)", ~78 % context left).
  **For the user (not blocking):** C1's camera/photo-library permission wording (left; proposal in C1's ticket); N9b's
  own decisions 1–5 and new strings (N9 ticket); N10's own decisions and new strings, incl. "N g under goal" for a past
  day's protein (N10 ticket). Known flaky:
  `FloodlightAIRoutineUITests.testBackKeepsInputsAndLeavingTheWeekAsksFirst` (Train tab, parallel run; serial passes).
  The user (2026-11-11) kept the review/test workflow as is (asked why rounds take long; no rule change).
  **N7 DONE (2026-11-10 night): Scan Food — Codex clear (round 4), merged.** D83 = the user's N7 answers (one entry
  named for the meal, name from the server, describe logged at once, both entry points, notification asked on the first
  scan, no consent screen, no "AI" wording, a library photo's own time). Data: `FoodPhoto` + `FoodEntryItem` (approved
  fingerprint `ad42bc46…`). Server `mealName` deploys at R. Evidence and Verified/Not verified in N7's ticket.
  **Open for the user (not blocking):** N7's new strings, own decisions and the privacy draft's food line (N7 ticket);
  older strings and own decisions in the N5 and N9 tickets.
  **Merged before N7** (each Codex-clear; the user's standing permission "merge whenever Codex clear"): N4 Log food
  (D81), N5 Today's food, N6 code (server food flows; D79 amended — training flows GPT-5.6 Terra, food flows GPT-6.1
  Terra; live check done; **deploy everything at R**), N9a Body weight.
  **Tools (Orca, retired 2026-11-11):** Codex reviews in terminal `term_20f2d1c6-628e-4ca8-9110-48b74ef8ec31` ("Review N7 round 2 (Codex)", this
  worktree, ~70 % context left; the older `term_3f1b832a…` is at 10 % — retired). Send the brief with `orca terminal
  send --terminal <id> --text … --enter --wait-submit 20`; watch the report file and approval prompts (not tui-idle).
  Test progress tab `term_ac1339dc-202d-4c10-bab3-b528de726cbd` (`bash scripts/test-progress.sh <log> <count> "<title>"`).
  2 parallel UI workers max; nothing runs while Codex runs. `server/node_modules` here is a symlink to the N6 worktree's
  (excluded via `.git/info/exclude`); N6's worktree `…/Health App/nutrition-06-server` is kept for the R deploy.
  Live AI checks: the dev key file and steps are in N6's ticket ("Live check") — copy into git-ignored `server/.dev.vars`,
  delete after, never print. Auto-handoff off (the user).
  **Goal:** the user's approved Soft redesign (Phase 1 — done) then nutrition (Phase 2), shipped to testers together as
  one release R (D76; no TestFlight build before R). Specs: [soft-redesign](../work-record/soft-redesign/spec.md),
  [nutrition](../work-record/nutrition/spec.md); decisions D67–D77. Workspace for both phases:
  `/Users/ericlee06/orca/workspaces/Health App/UI_design`. Prototype record: tag `design/soft-approved-2026-11-07`.
  **Git:** `main` = `origin/main` (see `git log`; N7 is the latest). Each ticket: a new branch off `main` in this worktree (Claude's
  own branches). The home checkout `…/orca/projects/Health App` is on clean `main`; fast-forward `main` there
  (`git -C "<home>" merge --ff-only <branch>` + push) — `main` cannot be checked out in this worktree.
  **Commands:** build `xcodebuild build-for-testing -project WorkoutTracker.xcodeproj -scheme WorkoutTracker -sdk
  iphonesimulator -destination 'platform=iOS Simulator,id=9E822EF6-DC67-4958-AEA2-D53D2D36D674' -derivedDataPath
  <scratch>/dd`; then `test-without-building … -testPlan Unit` (or `-only-testing:WorkoutTrackerTests/<Suite>`;
  `-test-iterations 10` for new suites); read results with `xcrun xcresulttool get test-results summary --path …`.
  **Done 2026-11-07/08:** S4 (History day journal; Progress Training charts + visible "…" menu; shared
  `refreshingNow`); the combined Phase 1 run (238/250 parallel → 3 S1–S4 test assumptions fixed; all ~777 captures
  checked); README refreshed; **S5 — Today's up next** (D77: learned split, "Not today", optional My Split in Train,
  rest days, no-templates last workout + Repeat, Start Lifting/Cardio on Train only; Codex clear round 3; merged). The
  user reviewed the app on the Simulator (WT-Floodlight, sample data) and found Profile ≠ prototype → **S6**.
  **Next, in order (the user's plan, 2026-11-08):**
  1. ~~Testing-workflow ticket~~ — **done 2026-11-09**: Codex clear (round 3), merged into `main`
     ([ticket](../work-record/dev-speed/issues/01-testing-workflow.md): before/after table, evidence). New workflow:
     `scripts/prepare-test-simulator.sh` first; scopes are test plans (DEVELOPMENT → Tiers and test plans);
     `scripts/explore.sh` for quick screenshots; reviewer rerun rule and reporting block in AGENTS.
  2. ~~N1 (safety copy)~~ — **done 2026-11-09**, merged `b911247` ([ticket](../work-record/nutrition/issues/01-safety-copy.md):
     files-only copy before a format change (store metadata vs model), newest 2 kept, restore at the next launch as a
     journaled swap with rollback, blocked open when a swap cannot be undone or a request cannot be withdrawn,
     full-screen waiting screen; 3 Codex rounds). Open for the user: 4 strings added after approval (in the ticket).
  3. ~~N2~~ — **done 2026-11-09**, merged `5f8ff92` → ~~S6~~ — **done 2026-11-09**, merged `6e53446` (D80) ([Profile like the prototype](../work-record/soft-redesign/issues/06-profile-layout.md): account card,
     grouped rows to sub-pages, Help; Goals & tracking filled by N3/N9 — confirm groups with the user) → N3 … N10 → R.
     Testing plan: per-ticket unit + UI + changed-screen captures; a core-flow check after N5 (ask); full suite at R (ask).
  **Open follow-ups:** Training Profile's Weight field sits half under the number pad (pre-existing); known failure
  `AskAIUITests/testEditingGeneratedWeekKeepsRowsAndSavesOnlyOnce`; candidate: a pre-seeded UI-test store to cut each
  launch's ~4 s (testing ticket, not done). The cardio-start flake and the clone keyboard failures are fixed by the
  testing-workflow ticket (`testGoalsNumberPadsHaveAppDone` passed in 2 parallel runs + Codex's serial run).
  **User preferences (memory):** every status update ends with a done / in progress / left board; multi-minute test
  runs show in ONE reused Orca tab "Test progress (Claude r2)" `term_ac1339dc-202d-4c10-bab3-b528de726cbd` (send
  `bash scripts/test-progress.sh <log> <count> "<title>"` to it; never open a new one); ask before runs over ~20 min;
  explain plainly; screenshots by SendUserFile **and** Preview.
  **Codex:** see Tools above (current terminal `term_20f2d1c6…`). If a Codex session asks approval for a
  simulator/orca command: read the `$ ` line, then send `--text "y"` alone; read any new script it runs before
  approving. It writes "Verdict: not clear" as a checkpoint while its UI run is going — act on the final report. Brief
  it to use WT-iPhone27 `47D21838-…`; Claude uses WT-Floodlight `9E822EF6-…`.
  **Gotchas (2026-11-09):** rebuild (`build-for-testing`) after any app OR test edit — `test-without-building` runs the
  old bundle; SwiftData has no public close, so file-level tests write stores via Core Data (`coordinator.remove`); a
  `fullScreenCover(isPresented: .constant(...))` dismissed another alert on the same view — use a real binding on a
  different view; XCUITest still lists a full-screen cover's presenter elements (assert not hittable, not "exists");
  a Codex session can die with API "Bad Request" on every request — open a fresh one (`orca agent launch --agent
  codex --surface terminal --prompt …`), point it at the saved `/tmp/codex-*` results; Codex's launch prompt may arrive
  late and twice (harmless); several waiters reading one xcresult at once collide — read it once.
  **Gotchas (2026-11-07/08):** run `scripts/prepare-test-simulator.sh` before a session's first test run (keeps the
  simulator booted — xcodebuild shuts down a simulator it booted — and keeps the keyboard up on parallel clones); this worktree has no `Config/Local.xcconfig` → Debug installs as
  `com.example.workouttracker`; the Simulator app is **DeviceHub** (`/Applications/Xcode.app/Contents/Applications/
  DeviceHub.app`); a manual launch needs `xcrun simctl privacy <dev> grant motion <bundle>` or an alert covers the screen;
  sample data: `xcrun simctl launch <dev> <bundle> -uiTestReset -uiTestDesignSample -uiTestDesignHistory
  -uiTestDesignGyms` (throwaway store; reopening from the home screen drops it); in 3-worker runs xcodebuild writes
  "Test case … passed" lines in batches as classes finish (the progress tab sits at 0 for a while); clones hit
  `kAXErrorServerNotFound`, keyboards not rising, dropped typing → rerun failures serially before diagnosing; compare
  against `main` (git archive into the scratchpad, build there) before blaming a branch; `.accessibilityIdentifier` on a
  container hides its children's ids; `openTrain` taps Train twice when a pushed page hides the switcher (pops it) —
  use one tab tap to return to a pushed page; UI tests start workouts via `app.trainStartButton(_:)`; the session
  scratchpad (derived data, captures, logs) is temporary — rebuild rather than rely on it.
- **Resume here (2026-11-06, handoff from the build 9 bug-fix session):** nothing in progress. Goal now: continue
  **exercise media** in the `public-beta` worktree ("Exercise media" entry below; ticket 03 + the DIY animation report's
  four open decisions). Next steps, in order: (1) the user closes the finished `beta-19-bug-fixes` worktree in Orca
  (merged; branch kept); (2) the user opens a new Claude tab in `…/workspaces/Health App/public-beta` — "Read STATE
  and continue the exercise media work"; that branch is a few docs-only commits behind `main` (merge it first);
  (3) the user's phone check of build 9 (cancel a workout → the Lock Screen card goes and stays gone, ticket 21;
  Add Exercise Exercises | Machines; template Machines tab); (4) ask before deleting `ericlee4992/beta-22-wip`.
  Gotchas: Codex's weekly limit was under 5% on 2026-10-23 (ask the user if reviews fail); serial unit runs on a
  freshly booted simulator are slow (`EquipmentLifecycleTests` 179 s on `main`) — warm the simulator or allow minutes;
  start UI runs with the warm-up (now `AAAWarmUpUITests`, in every test plan; testing ticket 01); never run one UI run per simulator
  alongside another heavy run (focus/launch flakes); never `pkill` broad xcodebuild patterns (other sessions'
  runs share the machine); `/private/tmp` scratch worktrees vanish — push WIP to a branch.
- **Agent skills (2026-10-31):** `swiftui-pro` and `swiftdata-pro` (Paul Hudson, MIT) vendored on branch
  `ericlee4992/swift-pro-skills` (checkout `…/Health App/swift-pro-skills`, off `main` `57a5764`); project
  overrides in AGENTS, pins in DEVELOPMENT. **Codex clear; merged to `main` `ac7d6fc`** (2026-10-31); skills load in new sessions. Optional next: a read-only swiftdata-pro/swiftui-pro check of the existing app, findings into a ticket (not started).
  [Ticket](../work-record/agent-skills/issues/01-vendor-swift-skills.md).
- **Done (2026-10-29): build 9 bug fixes** — checkout `…/Health App/beta-19-bug-fixes`, branch
  `ericlee4992/beta-19-bug-fixes` (pushed; **merged into `main`**; the session is finished). Tickets, each Codex-reviewed:
  [19 Add Chart by body area](../work-record/public-beta/issues/19-add-chart-body-areas.md) **clear** ·
  [20 delete one cardio](../work-record/public-beta/issues/20-delete-cardio-in-history.md) **clear** ·
  [21 Live Activity after cancel](../work-record/public-beta/issues/21-live-activity-after-cancel.md) **clear** (phone
  check with build 9) · [22 one Add Exercise (Exercises | Machines)](../work-record/public-beta/issues/22-one-add-exercise-button.md)
  **clear** (D65) · [23 template Exercises | Machines + Add Machine/Scan](../work-record/public-beta/issues/23-template-machines-tab.md)
  **clear** (D66), 2026-10-24. All five clear; **merged** (`main` `daa3cc6`, the user's go-ahead
  2026-10-24) and **build 9 uploaded 2026-10-24 02:25 EDT** from `main` `5ab7a16` (note approved; no What's New; no Gate
  S). **Build 9 added to Developer and Friends by the user (2026-10-29)** (note in
  [ticket 23](../work-record/public-beta/issues/23-template-machines-tab.md#build-9-tickets-1923--record)). Open: the
  user's phone check of build 9 (incl. ticket 21's Lock Screen card after a cancel); delete `ericlee4992/beta-22-wip`
  and this session's scratch checkouts (ask first).
  - Codex: one Orca terminal "Codex review 19-22" (`term_941e7732-91a5-4b1b-8749-651c3cf01354`); its **weekly limit is
    under 5%** (2026-10-23) — if it runs out, ask the user. Kept the current model when it offered gpt-6-luna.
  - Scratch: `ericlee4992/beta-22-wip` (pushed) holds the pre-merge history of 22/23 — delete after the merge (ask);
    its checkout `…/scratchpad/wt-22` is temporary.
  - Ticket 18 is reserved for the exercise-media session (`…/public-beta`, `ericlee4992/beta-18-exercise-media`).
- **Resume here (2026-10-18):** **Build 8 is live** (`main` **`7c81e28`**: tickets 16 Progress tab + 14 What's New + 17
  cardio-only pause clock, D64) — **Developer** and **Friends** both show it **Testing**; the phone has **0.1.0 (8)**
  and What's New appeared (the user). Friends: the approved note, testers notified; 3 testers (2 anonymous public-link
  on build 6, 2 of 20 limit). Build 7 was never given to testers. Build 9 uploaded 2026-10-24 (tickets 19–23); next build number **10**. Open:
  the Live Activity's cardio-only clock not checked on a device; ExerciseProgressView's metric-pill VoiceOver label
  (ticket 16). `main` was fast-forwarded to the branch's notes (the user, 2026-10-18), so `main` and
  `ericlee4992/beta-17-cardio-pause` are the same; start the next ticket on a new branch off `main`. [Ticket 17](../work-record/public-beta/issues/17-cardio-pause-clock.md).
- **Session 2026-10-17/18 summary:** done — 08 closed (tester feedback waived as a gate), 13 done, 15 feedback triage
  live (migration 0006; export `~/WorkoutTracker-Backups/server/2026-10-17-pre-15-migration` delete by 2026-11-16),
  16 Progress tab + 14 What's New merged (Codex clear; full unit 1041 pass; Progress 7/7, What's New 5/5, Settings+Tour
  20/20 UI), build 7 uploaded but skipped. **Gotchas:** watch Codex approvals by the prompt's `Reason:` line (identical
  "Yes, proceed" prompts otherwise get missed); a backgrounded xcodebuild reports the wrapper's exit — read
  `TEST SUCCEEDED/FAILED` in the log; App Store Connect session expired in Chrome (the user signs in); the iOS 27
  simulators are WT-Floodlight `9E822EF6-…` and WT-iPhone27 `47D21838-…` (run them in parallel for regression);
  UI tests: the first tests a fresh runner executes can fail with `kAXErrorServerNotFound` after a 60 s automation set-up (not the app) — put a short warm-up test first (ticket 17); rm with a variable path is blocked by the safety check — overwrite instead; ExerciseProgressView's metric pills carry
  `.accessibilityLabel("Metric")` that hides each option's name from VoiceOver (pre-existing, noted in ticket 16, not
  fixed). Next build number: **9**.
- **Ticket 13 (2026-10-17): merged and uploaded as TestFlight build 6** (`main` `f5151c2`). **Checked 05:30 EDT:**
  build 6 is in Developer and in Friends as **"Testing"** (submitted, through Beta App Review); the phone has
  **Stacked 0.1.0 (6)** (`devicectl`). The user: "the build 6 works well." **Ticket 13 done.**
  [Ticket 13](../work-record/public-beta/issues/13-goals-keyboard.md).
- **Friends (checked 2026-10-17 05:30 EDT):** public link **on** (`testflight.apple.com/join/SWyzYCtB`, limit 20);
  1 tester, **Anonymous via the public link** (iPhone 17 Pro Max, iOS 27.0.1; installed build 5 on Oct 17; no
  TestFlight feedback). D1: a new Apple account at 03:58 EDT (likely that tester), no feedback, no AI use. Workers
  Free: no `exceededCpu`; one `clientDisconnected` (10-15 20:20 EDT, 31 ms CPU); hourly job up to 9.4 ms. Details in
  [ticket 08](../work-record/public-beta/issues/08-external-testers.md).
- **08 final test pass done (2026-10-17):** build 6 "works well" (the user); `model-exercises` confirmed on the server
  (05:42 EDT, ok); Workers Free re-check clean (no `exceededCpu`); no full UI suite (the user: "not necessary").
  **Ticket 08 closed by the user 2026-10-17**: tester feedback is general, ongoing input, not a gate (item 3 waived).
  Follow-up candidate: a client disconnect can leave an AI slot held for the day and the request unlogged (ticket 08).

- **TestFlight 0.1.0 (5) from `1ce3424` uploaded 2026-10-15 19:36 EDT** (archive
  `scratchpad/tf/Stacked-0.1.0-5-1ce3424.xcarchive` of session 34187b7c; checked: build 5 incl. the widget, production
  `WTServerURL`, `WTGoogleClientID`, the new camera/photo/Health strings, the font, team X68M8SR6NA). Only
  `project.pbxproj` changed since build 4 — no Gate S. In "Developer"; **installed on the phone 2026-10-15**.
- **Archive checkout:** `/tmp/wt-live02` lost its `.git` file to macOS's temp clean-up (prunable; left untouched).
  Builds now archive from `/Users/ericlee06/orca/workspaces/Health App/release-build` (detached; `git checkout --detach
  <main commit>`; `Config/Local.xcconfig` copied in, identical to wt-live02's).
- **Production server version `8e0434be`** (deployed 2026-10-15 19:08 EDT from `0191b3f`): `/privacy` and
  `/support` live (effective October 15, 2026), invocation logs/traces off, one-year feedback expiry, hourly
  expired-session prune. No migration.
- **Data clean-up promises (D61):** delete `~/WorkoutTracker-Backups/server/2026-10-15-rehearsal` and
  `…/2026-10-15-pre-08-deploy` **by 2026-11-14**, and `…/2026-10-17-pre-15-migration` **by 2026-11-16** (exports: 30 days). While any download is in `server/.feedback`, run
  `node scripts/feedback.mjs prune` at least every 15 days (none downloaded so far).
- **Phone check of build 4 (2026-10-15):** the user: "I tried the features. they seem to work." Production D1 shows a
  Google identity (account `5efc7cb3…`, separate from the Apple one, by design) with a saved training profile
  (05, 09:05 UTC), one Ask AI week (`routine-week`, ok, 9.6 s) and one Scan Machine (`scan-machine`, ok, 3.9 s), no
  stuck in-flight slots. New Model → Suggest exercises with AI (`model-exercises`) was not tried; the user moved it
  to 08's final test pass.
- **08 progress (2026-10-15):** D1 backup procedure rehearsed; the user skipped the live off-switch and AI-limit
  checks; the user answered every privacy question and approved the pages and Claude's proposed terms (D61);
  deployed. **Workers Free for now** — tell the user if Free causes a failure (check Workers metrics for exceeded-CPU
  errors after the final test pass: server/README → Checking for Workers Free failures). [Ticket](../work-record/public-beta/issues/08-external-testers.md).
- **Branch for 08:** `ericlee4992/beta-08-testers` is merged into `main`; continue 08's remaining notes on the current
  branch (above) or a new short branch off `main`.
- **Codex:** one session for every review (AGENTS.md): Orca terminal **"Codex review"**
  (`term_be05cca0-da6f-4532-b4bd-c8cf220eebe8`). 08 pages and enforcement: rounds 4–6, **round 6 clear**
  (`work-record/public-beta/codex-review-08f.md`, HEAD `c7d47dd`). Ticket 13: Codex implemented (`915b84e`), Claude
  fixed the tests, Codex review round 2 **clear** (`codex-review-13b.md`). The session was resumed once with
  `codex resume 01a13ef3-f80c-70b1-ab14-220e750d8afb` after an interrupt closed it; reuse that terminal. Codex's
  sandbox cannot reach github.com (its pushes need approval); approve only commands within the task.
- **Next (08):** App Store Connect done 2026-10-15; the user submitted build 5 in external group "Friends" — **Beta
  App Review passed** (seen 2026-10-16). Invites: the user chose a **public link** (2026-10-16); Claude opened App
  Store Connect's Public Link dialog (Open to Anyone; a tester limit recommended, e.g. 20) — **not yet confirmed by the
  user**; check Friends → Testers → Public Link. On 2026-10-17 Friends showed **1 tester** (build 5: 2 invites,
  1 install) — find out who/how → final test pass incl. New Model → Suggest exercises with AI (confirm
  `model-exercises` on the server) → Workers Free check → acceptance: one external tester installs, signs in, sends
  feedback. Google sign-in **published (In production)** 2026-10-15 — any Google account can sign in; branding
  unverified (Google may not show the name Stacked on its sign-in screen).
- **Server:** https://stacked-server.stacked-server.workers.dev (version `8e0434be`, above; previously `0f2b49c4`).
  Secrets set by the user: APPLE_KEY_ID, APPLE_PRIVATE_KEY, TOKEN_ENC_KEY, OPENAI_API_KEY; `APPLE_TEAM_ID`
  `X68M8SR6NA` in `server/wrangler.jsonc`. The Sign in with Apple `.p8` is at `~/WorkoutTracker-Backups/keys/Auth.p8`
  (0600, never committed). Feedback: `node scripts/feedback.mjs list|show|screenshot|delete|prune`. Cloudflare blocks Python's default
  user agent (error 1010) — send a curl-like `User-Agent` from scripts.

## Agreed order to external testers (the user, 2026-10-13)

1. **06 app half** — AI through the server: remove the OpenAI key screen, sign-in required for AI, daily limits;
   then the deployed max-size-scan CPU check and the adversarial check. *(Merged 2026-10-14; phone smoke with build 3.)* [ticket](../work-record/public-beta/issues/06-ai-proxy.md)
2. **10** — GPT-6.1 Sol. *Closed 2026-10-14 without change: not cheaper per request, slower; the user kept Terra.* [ticket](../work-record/public-beta/issues/10-model-sol.md)
3. **05 rest** — Ask AI prefill + "Save to my training profile". *Merged; build 3 uploaded 2026-10-14.* [ticket](../work-record/public-beta/issues/05-profile.md)
4. **04** — Google sign-in. *Merged 2026-10-14 (Codex clear round 2); Google Cloud project Stacked set up; server
   deployed; Simulator sign-in/out/delete passed. Phone check with build 4.* [ticket](../work-record/public-beta/issues/04-google-sign-in.md)
5. **11** — automatic safety copy before a store-changing update. *Deferred by the user 2026-10-14: built with the
   first format change; `StoreFormatGuardTests` guards against an accidental one.* [ticket](../work-record/public-beta/issues/11-safety-copy.md)
6. **08** — external testers: privacy policy at `/privacy` and `/support`, App Privacy answers, external group, beta
   description, feedback email, Beta App Review, invites. *In progress: answers in (D61), pages built, in review.*
   A release-candidate test pass.

**README refresh (2026-10-16):** README, screenshots, server README, SPEC note, AGENTS rule — Codex **clear** (round 2);
the user's go-ahead ("do both"): `main` fast-forwarded to `8a94620`; GitHub description "Stacked: an iPhone gym log that
knows every machine at every gym. In TestFlight beta.", website = the privacy page.

**Next feature:** [14 In-app "What's New"](../work-record/public-beta/issues/14-whats-new.md) (needs-triage; before the first big update; D62 — every build also gets a What to Test note, DEVELOPMENT → TestFlight build checklist).
**Later (after the beta):** [09 App Store launch](../work-record/public-beta/issues/09-app-store-launch.md);
[12 marketing website](../work-record/public-beta/issues/12-marketing-website.md) (the user, 2026-10-15) — with a
domain of the user's own, which also allows Google branding verification.

## The phone

- iPhone 15 Pro Max, iOS 27.0, UDID `00008130-001E10C01E62001C`, bundle `com.ericlee4992.workouttracker`.
- **Installed: TestFlight Stacked 0.1.0 (8) = `main` `7c81e28`** (confirmed by `devicectl` 2026-10-18).
- **Previously: TestFlight Stacked 0.1.0 (6) = `main` `f5151c2`** (installed 2026-10-17).
- **Previously: TestFlight Stacked 0.1.0 (5) = `main` `1ce3424`** (uploaded 2026-10-15 19:36 EDT, installed 2026-10-15;
  only usage strings and the build number changed since build 4, no Gate S).
- **Previously: TestFlight Stacked 0.1.0 (4) = `main` `5a4ca0c`** (uploaded 2026-10-14 23:04 EDT, installed over build 2
  by 2026-10-15; build 3 = `1be0768` never installed). Uses AI through the server; no on-device OpenAI key.
- **Previously: TestFlight Stacked 0.1.0 (2) = `main` `5836b68`** (uploaded 2026-10-13 23:17 EDT, in place over build 1;
  Automatic Updates **off**). No Gate S before it — no store change in `936b18f..5836b68` (the backup rule below).
  The user verified real Apple sign-in and signed-in feedback ("I confirm 03 works"); account deletion/Apple
  revocation was not separately itemised. Still uses the on-device OpenAI key for AI until 06's app half ships.
- **Builds:** bump the build number (next **9**; 10 occurrences in `project.pbxproj`), archive from a recorded `main`
  commit in `…/Health App/release-build` (holds the paid-team `Config/Local.xcconfig`; `git checkout --detach <commit>` there),
  upload, add to internal group "Developer" by hand, the user installs from TestFlight. Auto-updates stay off.
- **Backups (the user, 2026-10-13: "yes skip the backup"):** Gate S only when an update changes what the phone stores
  — [DEVELOPMENT → When a backup is required](DEVELOPMENT.md). Otherwise check the diff against the installed commit
  and record it in the ticket. A direct USB copy of the TestFlight container worked once (2026-10-13); re-check before
  relying on it.
- **Latest backup:** `~/WorkoutTracker-Backups/2026-10-13-testflight/` (31 workouts, 411 sets; round trip exit 0).
  Captures need USB; the app stays closed; a failed process query proves nothing. Erase WT-Backup-01 after every use.
- Known: a long workout title truncates beside Cancel. Open: the minimized Live Activity's heart rate gets no
  recurring update (01b R3-P1); the home-screen widget was not checked on the TestFlight build.

## Tickets

| Ticket | State (evidence in each ticket) |
|---|---|
| 01 paid team + TestFlight | **Done** (App Store Connect "Stacked: Gym Log", Apple ID `6822152192`; group "Developer"). |
| 01b background mode | **Done**, merged. |
| 02 onboarding | **Done**, merged; on the phone. |
| 03 server + Sign in with Apple | **Done 2026-10-13**: deployed; app half Codex clear (round 3); build 2 verified by the user. |
| 04 Google sign-in | **Merged** `ba6cc20` (Codex clear); client ID configured, server deployed, Simulator passed; phone with build 4. |
| 05 profile | **Done in code** (merged `1be0768`, Codex clear); phone check with build 3. |
| 06 AI proxy | **Merged**; deployed checks done; build 3 uploaded — phone smoke next. |
| 07 feedback | **Done**; live since build 2. |
| 08 external testers | **Done 2026-10-17** (pages live, Beta App Review passed, public link, final pass; item 3 waived by the user). |
| 09 App Store | Not started. |
| 10 model Sol | **Closed, no change** (the user kept Terra after measurements). |
| 11 safety copy | **Scheduled as nutrition N1** (2026-11-07, D76); guard in `main`. |
| 13 Goals keyboard | **Done** — build 6, the user: "works well". |
| 14 What's New | **Done** — build 8; seen on the phone. |
| 15 feedback triage | **Done 2026-10-17** (Codex clear round 2; merged `07af7a6`; migration 0006 live). |
| 16 Progress tab | **Done** — build 8 (build 7 skipped for testers). |
| 17 cardio pause clock | **Done** — build 8 (Developer + Friends, 2026-10-18). |
| 19–23 build 9 bug fixes | **Done** — build 9 in Developer and Friends (2026-10-29); phone check open. |

## Working conventions (in force)

One branch per ticket off `main`; Claude implements, Codex reviews to "clear" in a visible Orca terminal
(`orca terminal create --worktree current --title … --command 'codex "$(cat <prompt>)"'`; watch the report file for the
`Verdict:` line, not Orca's idle state). The user's go-ahead before every merge (`git merge --ff-only`, push, confirm
the remote). `scripts/check-secrets.sh --staged` before every commit (public repo). Secrets are typed or piped by the
user locally, never in chat or the repo; never ask for the OpenAI key. Decline desktop control (`orca computer …`); the
user accepts legal terms and Claude never enters credentials. Multi-class UI runs use
`-parallel-testing-enabled YES -parallel-testing-worker-count 2` (the user, 2026-11-09; was 3), and never while the
reviewer's build/test run is going (or vice versa); unit tests serial; every run gets unique
log/status/result paths; read the results before recording them. Show screenshots in Preview and by file. At each
ticket's end: update STATE and the ticket and give the user a resume prompt.

Simulators: **WT-Floodlight** `9E822EF6-DC67-4958-AEA2-D53D2D36D674` (iOS 27; targeted runs), **WT-Onboarding**
`2CEC4AD8-F702-421F-B3B2-D68C302A3453` (sample data only), **WT-Backup-01** `A3D88C6F-6426-427A-9A0E-CF11A93798B1`
(Gate S round trips; erase after every use).

## Still waiting on the user / not yet exercised

- Visual acceptance of the Floodlight redesign on the phone. Not exercised anywhere: VoiceOver by a person, Reduce
  Motion at runtime, real GPS and sensors on the redesigned cardio screens, Lock Screen commands on a device, a restore
  from a backup on a phone, a non-US simulator region.
- Scratch to remove when no longer needed (ask first): `/tmp/wt-resign` (detached `b83cf39`); `/tmp/wt-live02` is the
  archive checkout — keep it. The Codex terminal "Review 03 app half" can be closed.

## Found 2026-10-02 (pre-existing, not caused by the public-beta work)

- **iOS CI ("Tests" workflow) fails on every `main` run since the Floodlight merge `4765b76` (2026-09-29):** the build
  stops compiling `WorkoutTracker/Features/ActiveWorkout/LiveSetRow.swift` on the `macos-26` runner (Xcode 26); the same
  code builds and tests locally on Xcode 27. A runner-image/SDK mismatch to look at with the deferred hosted-CI work.
  The new "Server" workflow (secret scan + server tests, Linux) passed on `e455222`.
- **`AskAIUITests.testEditingGeneratedWeekKeepsRowsAndSavesOnlyOnce` fails on `main`** (found 2026-10-14 in ticket 06's
  runs; fails identically on `0998e40`, 2 of 2): the reorder drag does not move the exercise ("the dragged exercise
  leads the session"). Same follow-up ticket as below.
- **Three UI tests fail on `main` too** (ticket 02's regression run): `FloodlightHistoryUITests` light/dark captures at
  `:100` ("a multi-day series draws", likely date-dependent since the month changed) and
  `CoreLoopUITests.testModelPickerFiltersAndSearchesDownToOneModel` (:274, the known model-picker flake). A small
  follow-up ticket.

## Still open from before the redesign (unchanged; details in the archived STATE)

- [AI ticket 06 — private device acceptance](../work-record/ai-gym/issues/06-device-acceptance.md): after the
  September 22 update, the phone checks were never reported. These cover all generated templates visible without a
  restart, Scan Machine inside template setup, preserved preferences and equipment, and old history visible. Also
  gym recognition and routine feedback. Do not ask for the OpenAI key in chat; the Mac credential
  `~/.config/workouttracker/openai.env` (0600) is not bundled.
- [Cardio hardware checks](../work-record/cardio/issues/02-device-acceptance.md): pause/reconnect, phone-position
  accuracy, background GPS, mixed sessions. The Watch companion has never been built or installed.
- [Deferred work](../work-record/deferred-work.md): scanner/picker, history/calculation, supersets, precision,
  migration/restore, HR, Watch, catalog, public launch and CI follow-ups. Non-failing invalid-frame warnings, the
  hosted CI runner hang, and actual Orca workspace Sleep also remain deferred.

## Other sessions and scratch state (do not clean without asking)

- **Checkouts after the 2026-11-06 clean-up** (the user's choice; layout rule in AGENTS.md → Checkout layout): the
  home checkout `…/orca/projects/Health App` is on `main` (switched 2026-11-06; it was on
  `ericlee4992/redesign-visual-proposal`, kept on origin); Orca worktrees `public-beta`
  (exercise media), `release-build` (detached, TestFlight archives) and `beta-19-bug-fixes` (finished — the user closes
  it in Orca). **Removed 2026-11-06 with `orca worktree rm` (branches kept, every one checked at its tip):**
  ai-schema-baseline, redesign-floodlight, ai-template-followup-review, redesign-prototype, review-finish-summary-order,
  review-session-handoff, cardio-api-research, review-ai-gym-code, review-ai-gym-spec, review-cardio-design,
  review-cardio-ui-refinements, review-cardio-units, review-compact-start-outdoor, review-handoff-sep20,
  review-start-capsules, review-verification-policy. Their never-committed files (Claude review reports; the
  `RedesignPrototype/` Simulator prototype of the Floodlight look) were first committed to their own branches —
  **local-only branches, not on origin**; the secret scan was clean. Earlier clean-up (2026-10-01): the eleven
  `/tmp/wt-floodlight/*` scratch checkouts and sixteen older worktrees; `/tmp/wt-floodlight/` kept `results/`,
  `shots/`, runner scripts and `dd-device/`. Simulators: **WT-Floodlight** `9E822EF6-DC67-4958-AEA2-D53D2D36D674`
  (iOS 27); WT-iPhone27 / WT-iPhone kept for regression and compatibility.
- **Branches on origin with commits not in `main`, all deliberately unmerged records** (nothing else is unmerged):
  `ericlee4992/redesign-visual-proposal` (4, the superseded 09-24 visual proposal, the main checkout's branch),
  `ericlee4992/cardio-design-prototype` (3, 09-17 cardio prototypes), `ericlee4992/finish-summary-second-pass` (3,
  09-17 finish-summary exploration), `ericlee4992/review-cardio-implementation` (3, 09-18 review records),
  `ui-redesign-16-active-workout` (1, a ticket-16 docs note). Every `redesign-floodlight*` branch is in `main`.
