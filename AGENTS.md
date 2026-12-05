# Stacked (repository name: Workout Tracker) — agent guide

## Start and resume

1. Read [docs/STATE.md](docs/STATE.md) for the current task, next action, installed build, and open work. Check the
   actual branch, HEAD, and working-tree changes before editing.
2. Read the active ticket under `work-record/`. Before changing product behavior, read the relevant parts of
   [SPEC](docs/SPEC.md) and [DECISIONS](docs/DECISIONS.md). Reopen a locked decision explicitly when the user changes
   it; record the reason and affected decisions.
3. After context compaction or a handoff, reread STATE and the active ticket, then verify their claims against Git,
   files, and test artifacts. Distinguish planned, implemented, tested, merged, and installed; each needs its own
   evidence.

## Where information belongs

| Information | Source of truth |
|---|---|
| Durable engineering and session rules | This file; `CLAUDE.md` imports it |
| Current task, next action, live install, unresolved work | [STATE](docs/STATE.md) |
| Product behavior and decision rationale | [SPEC](docs/SPEC.md), [DECISIONS](docs/DECISIONS.md) |
| Acceptance criteria, progress, failed approaches, review findings, test evidence | The relevant ticket and review files in `work-record/` |
| Build, test, install, and troubleshooting procedures | [DEVELOPMENT](docs/DEVELOPMENT.md) |
| Previous handoffs | [Archive index](docs/archive/README.md); historical evidence, not current instructions |
| Public overview: what the app does, its release status, build steps, folder layout | [README](README.md) (and [server/README](server/README.md) for the server) |

The repository is public and its README is the front page: when a ticket changes what the app does, its release
status, the build/test steps or the folder layout, update README (and its screenshots when screens changed visibly) on
the same branch before merging. Keep personal details, tester data and secrets out of it.

Keep STATE as a short current handoff: update existing facts instead of prepending another session transcript. **Its
top says the newest state:** whenever STATE changes, rewrite the "Updated …" line under the title and the first RESUME
HERE bullets to match, then reread the top of the file before saying STATE is updated (a stale header after "STATE
updated" has happened twice). For a running task, put its process identity and log/result paths in the ticket and link
it from STATE. Preserve old handoffs in the archive when shortening STATE; keep every unresolved item in STATE or an
explicitly linked record.

Use one session per coherent task. Checkpoint continuously so any turn can be the session's last: after each ticket's
review clears, before each long build, test run or review, and before ending a session, commit and push, then update
STATE and the ticket's handoff (branch and commit, verified vs. pending, user decisions, next steps). When the user
asks to hand off, finish that checkpoint and reply with a one-paragraph resume prompt naming the checkout path — work
on a branch in another worktree keeps its STATE there, not in the main checkout.

## Code and data conventions

- Swift 5, SwiftUI, iOS 26+, iPhone portrait; no third-party runtime dependencies.
- `WorkoutTracker/Domain/` holds SwiftData models and pure logic, free of UI imports. Unit-test unit math, records,
  fallback selection, and other domain logic there.
- SwiftData stays CloudKit-compatible: UUID IDs, optional relationships, no `@Attribute(.unique)`.
- **Delete rules** — keep each relationship's rule in `Domain/Models.swift` and `Domain/Nutrition.swift`: catalog and
  context links into history (exercise, preset, machine, gym; a saved food behind an entry or a meal item) `.nullify`,
  so history survives; owned rows (workout → entries, cardio, sensor samples; machine → My settings notes, its own
  exercise links; entry → sets; template → items; exercise → presets; food entry → items, photo; saved meal → items)
  `.cascade`.
- Stored weights retain the entered `(value, unit)` plus `normalizedKg`. Display conversions are plain numbers (D52);
  never silently rewrite entered units or values.
- Record/volume calculations respect load type (assisted: lower is better), exclude warmups, and use frozen history
  where the decisions require it. State the consequence in comments when violating a rule would split history or lose
  data.
- Xcode uses filesystem-synchronized buildable folders. Add files beneath the existing source or test folder; no
  `project.pbxproj` registration is needed.

## Workflow and verification

- Claude implements and Codex independently reviews (T6); a ticket may name Codex as implementer, and then Claude
  reviews. The author does not supply the independent clearance. Each round follows the
  [`review-round`](.claude/skills/review-round/SKILL.md) skill.
- **Self-check before every review round.** Reread your own diff as a hostile reviewer for the defect classes Codex
  keeps finding here, fix what you find, then send it:
  - *the wrong record*: a name, snapshot or value looked up from "the first match" instead of the exact entry, set or
    workout it belongs to (D23); two records sharing an identity (same timestamp, same id);
  - *matches that ignore fields*: "same content" or dedupe checks that compare only some fields, so a richer or
    different row matches — and gets changed or deleted;
  - *stale or overridden values*: an older value overwriting a newer one; a derived value (a portion's grams, a
    default) silently replacing what the user edited; state that is not refreshed at a day or week boundary;
  - *state that leaks or is lost*: edits surviving Cancel or a failed save, choices lost on a tab switch, a draft
    (unfrozen) entry read as if frozen or the reverse, a first-use row with no name;
  - *privacy and data safety*: personal or Health data reaching an AI prompt or the server beyond what a decision
    allows (D85's goal setup sends its own answers — sex, age, height, the weight entered there — signed in; nothing
    read from Apple Health goes unless a decision says so); a safety copy, export or delete that misses a field or a
    relationship;
  - *errors read as absence*: a failed fetch or recovery treated as "nothing there";
  - *wiring*: internal functions and doc comments that disagree with their callers; a gated setting that cannot be
    reached; a mirrored message that is never sent — testing only the gate or the receiver misses these;
  - *screens*: AccessibilityL layouts (stack, never truncate what is needed), Reduce Motion, empty states;
    full-history fetches per row or per render;
  - *claims*: README, ticket and doc comments that say more than the code does; a regression test for each fix.
- **Agent tooling: Paseo** — follow [tools-paseo](docs/agents/tools-paseo.md) for the Codex reviewer, the test
  progress tab, worktrees and handoff. A task whose ticket says `Driver: Buzz` follows
  [tools-buzz](docs/agents/tools-buzz.md) instead; its worktree is still a Paseo workspace.
- Keep **one Codex session** for every review round and ticket, visible to the user. Start a new one only when it is
  gone, stuck in an approval/error state, near its context limit, or in another worktree.
- **Checkout layout** (the user, 2026-11-06): the home checkout `…/orca/projects/Health App` stays on a clean `main` —
  update it, work elsewhere. Each task gets its own worktree on a short-lived branch off `main`; once that branch is
  merged and its record written, remove the worktree (the branch is kept). `…/workspaces/Health App/release-build`
  stays as the detached archive checkout for TestFlight builds. A session started in the home checkout and given a
  task hands it off: it creates the task's worktree with an agent and a brief, tells the user which workspace to open,
  and stops; reading files and answering questions there are fine.
- Commit on the branch and push it. Once the required verification and review are clear, fast-forward `main` with `git
  merge --ff-only <branch>` and push `main`. The repository's established workflow does not require a PR. Confirm the
  remote contains the resulting tip.
- **Test scope:** pick it per [DEVELOPMENT — Verification scope](docs/DEVELOPMENT.md#verification-scope) (targeted
  checks for routine changes, a test plan or named tests per its tiers; docs-only work uses consistency/link checks; a
  device install alone needs no full UI run); this policy overrides blanket full-suite instructions in older tickets,
  specs or generic skills. Run `scripts/prepare-test-simulator.sh` first. Inspect actual exit codes and results, not
  another agent's summary, and end each ticket's evidence with its Verified / Not verified / Known flaky block. Code
  commits keep `xcodebuild build` green.
- **What the reviewer reruns:** Codex builds and runs the affected unit tests itself every round. It reruns UI tests
  in round 1 (the ticket's focused classes) and later only when a fix changes UI behaviour or UI test code; for a
  docs-only or non-UI fix round it inspects the author's xcresult (exit code, counts, failures) instead of repeating
  the run, and says so in its report.
- **Local verification is the gate; CI is a second check.** GitHub's Tests workflow runs the Unit test plan after each
  push to `main` (by hand: `gh workflow run tests.yml --ref <branch>`; details in DEVELOPMENT → CI). A red Tests run
  is a real failure: read it.
- **TestFlight builds:** the [`testflight-release`](.claude/skills/testflight-release/SKILL.md) skill, step by step;
  after every upload, step 11 (the sync check and the Fable cross-check) runs until clear. Whether to release, the
  version number, What's New and the What to Test note are the user's decisions.
- Before schema changes or device installation, follow DEVELOPMENT's migration, backup, signing, binary freshness, and
  launch checks. Current phone facts live only in STATE.

## Task-specific guides

- **Screen design, restyling, or review:** match the app's current screens — their colours, type, controls and
  patterns — not the ios-design skill (the user, 2026-11-13: it is outdated, still describing the Floodlight look that
  D67's Soft look replaced). Never cite the skill as a reason for a change or a finding; it stays for reference only.
  Show real default/AccessibilityL captures for UI decisions.
- **SwiftUI or SwiftData code, writing or reviewing:** the vendored `swiftui-pro` and `swiftdata-pro` skills apply;
  these project rules override them. Keep Swift 5 language mode and the existing concurrency style; layout targets
  iPhone portrait (iPad, iPhone Duo and resizability advice only when a ticket asks). Report modernisation and file
  splits as separate findings, outside the ticket's diff. Pinned source and update steps:
  [DEVELOPMENT](docs/DEVELOPMENT.md#vendored-agent-skills).
- **Looking at or driving the simulator's screen** (a prototype, a flow by hand): `scripts/sim-ui.sh`, per DEVELOPMENT
  → [Simulator screen control](docs/DEVELOPMENT.md#simulator-screen-control); builds and tests stay `xcodebuild`.
- **Ticket creation or updates:** [issue tracker](docs/agents/issue-tracker.md); **triage:**
  [triage labels](docs/agents/triage-labels.md).
- **Domain terminology or architectural decisions:** [domain guide](docs/agents/domain.md); the glossary is
  `CONTEXT.md` and the decision records are in `docs/adr/`.
- **Code navigation (Graft, optional):** `graft map`, `graft ask "<task or symbol>" --source`,
  `graft skeleton <file>`, `graft callers <symbol>` — only after `graft build` in this checkout (the index is per
  checkout and gitignored; with none, Graft prints "no graft/ here" and answers from another folder, often empty).
  Results are navigation candidates; the source, its callers, the tests and `rg` establish facts.
  [DEVELOPMENT](docs/DEVELOPMENT.md#graft-code-navigation).
