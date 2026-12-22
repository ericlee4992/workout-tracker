# 05 — Buzz tooling (tools-buzz.md)

Status: **done — Codex clear (round 4), merged into `main`**; branch `ericlee4992/buzz-tooling` kept.
Type: task (agent instructions only)
Driver: Buzz (implementer Mac-opus, Claude Code in Buzz; the user's DM with Mac-opus). Reviews run on the Paseo
reviewer: Buzz's own review path is what this ticket adds, so the first Buzz-reviewed ticket is the pilot.
Branch: `ericlee4992/buzz-tooling` off `origin/main` `bbd0faba`; Paseo workspace "Buzz tooling: tools-buzz.md"
(`wks_587d7deb1c93c6d3`, `~/.paseo/worktrees/1qmeipq9/buzz-tooling`).
Reviewer: Paseo Codex agent `658d8ebd-dd66-49fa-8429-1a15efc5cc83` ("Codex review: agent-skills 05 Buzz tooling",
`codex/gpt-6.2-astra`, high, full access) in that workspace.

## The user's request (2026-11-29)

Run development tasks from Buzz as well as Paseo, so the user can follow the agents' work there and be notified when
something is done, while keeping the whole workflow and switching between Buzz and Paseo freely. Write the Buzz
tooling file as a normal docs ticket.

## Change

1. `docs/agents/tools-buzz.md` (new) — the Buzz counterpart of [tools-paseo](../../../docs/agents/tools-paseo.md),
   with the same sections: the agents and the task's thread (no Buzz links in the public repo); worktrees (still
   Paseo workspaces created with the `paseo` CLI, so every task also shows in Paseo; not Buzz's "Work in a new
   worktree"); the home-checkout handoff that stops; switching between Buzz and Paseo (one driver, a checklist, the
   ticket's `Driver:` line); the Codex reviewer (Mac-astra in the task's thread, its session scope confirmed first,
   `review-round` step 5's report watch kept); the test progress tab (a Paseo terminal in the task's workspace).
2. `AGENTS.md` (*Agent tooling*) — Paseo stays the default; a task whose ticket says `Driver: Buzz` follows
   tools-buzz.
3. `docs/DEVELOPMENT.md` (agent reviews line) and `docs/agents/tools-paseo.md` (intro) — point to tools-buzz the
   same way.

Nothing about the product, the build or the tests changes; README is unaffected (no change to what the app does, its
release status, build steps or folder layout).

## Facts the file relies on (checked 2026-11-29)

- Buzz agents (`agent_read`): Mac-fable and Mac-opus are Claude Code; Mac-astra is Codex `gpt-6.2-astra`, effort
  high (configured); Mac-sol is Codex (`gpt-6.2-sol`, provider default). `~/.codex/config.toml` also names
  `gpt-6.2-astra`.
- `paseo workspace create … --json` returns `workspaceId` and `cwd` (used to create this ticket's workspace);
  `paseo workspace archive <workspace-id>` exists.
- `paseo terminal create --workspace <id> --name "Test progress" --json` returned the terminal's `id`;
  `paseo terminal send-keys <id> '<command>' Enter` ran the command (captured output); `send-keys "Test progress"` by
  name failed ("No terminal found") both from `/tmp` and from inside the worktree, so the file says to use the ID
  (the help also advertises names; round 1's reviewer did not repeat the mutating trial). The trial terminal was
  killed.
- A Claude Code agent in Buzz is woken when its background command ends: round 1's report watch (a background
  until-loop on the `Verdict:` line) re-invoked Mac-opus when the report was written.
- Buzz guide (`buzz_help`): "Work in a new worktree" sets where a worktree goes and its base; agents work in their
  Workspace folder (`~/.buzz` by default); session scope "One session per thread" keeps each thread's context
  separate. Buzz's `send` tool refuses a mention of someone who is not a member of the conversation.

## Not verified

- A full Buzz review round (Mac-astra receiving a brief and replying with a verdict, and its mention waking the
  implementer): the first Buzz-reviewed ticket is the pilot.
- Mac-astra's session scope and file permissions in Buzz (not shown by `agent_read`); the file makes confirming the
  scope a prerequisite and falls back to the Paseo reviewer.

## Flagged, not changed

- `tools-paseo.md` still names the reviewer model `codex/gpt-6-astra`; `~/.codex/config.toml` now says
  `gpt-6.2-astra` (used for this ticket's reviewer). The file already says to check `list_models` if the model is gone.

## Verification (docs-only: consistency and links)

Round 1 (implementation `ea92a25d`, brief `1c7c8f5e`):
- Relative Markdown links in the five changed docs: 37 checked, 0 broken (a Python check of every `](path)` target).
- `git diff --check`: exit 0. Line length ≤ 120 in the new file and the ticket (the ticket's former Buzz link line
  was the only longer one; the link is gone).
- `paseo terminal` trial as above; `paseo terminal ls --workspace wks_587d7deb1c93c6d3` empty after the kill.

Round-1 fixes (before round 2):
- Relative Markdown links in the seven changed files (the five docs, the ticket, the brief): 107 checked, 0 broken
  (the one hit was the literal `](path)` in this section's text).
- `git diff --cached --check`: exit 0.
- A scan of the changed files for the local login name, Buzz URIs and the conversation's channel ID: only two older
  STATE lines that predate this branch (superseded by the round-2 check below, which this line failed).

### Codex round 1 — not clear (5 × P2, 1 × P3)

[Report](../reviews/codex-review-05.md). Fixes:

1. *P2, the home-checkout session keeps the task* — tools-buzz *Worktrees and handoff*: a Buzz session in the home
   checkout now writes the brief into the ticket, starts the task's thread (mentioning the implementer, or a
   self-handoff), tells the user which thread to open, and stops; the implementer runs every command in the
   worktree path from the ticket.
2. *P2, switching picks the wrong reviewer* — tooling is chosen by the ticket's `Driver:` line (the current driver),
   in tools-buzz and all three pointers; a new *Switching* checklist finishes or stops the open round and records the
   driver, round, brief/report paths and reviewer (name or Paseo ID, host) before handing over; the new side uses its
   own reviewer with the previous reports.
3. *P2, a missed mention stalls the round* — `review-round` step 5's background watch on the report's last line is
   kept (the mention is a hint), with its no-concurrent-builds rule; the wake-up is the one this ticket's round 1
   used.
4. *P2, a thread is not proof of a fresh reviewer session* — confirming the reviewer's "One session per thread" scope
   is a prerequisite before the first round, for whichever reviewer T6 names; if it cannot be confirmed, the round
   runs on the Paseo reviewer.
5. *P2, private identifiers in the public repo* — the instruction now forbids Buzz links and conversation IDs in the
   repository (the thread names the ticket number instead); the link is removed from this ticket; the round-1 brief's
   absolute path is now home-relative (`~/.paseo/…`).
6. *P3, missing evidence* — this Verification section and the Verified / Not verified / Known flaky block below;
   the header names the implementation branch, SHAs and the reviewer session.

### Codex round 2 — not clear (2 × P2, 1 × P3)

[Report](../reviews/codex-review-05b.md); round-1 findings 3, 4 and 6 confirmed closed. Fixes:

1. *P2, a switch discards a reachable reviewer* — *Switching* step 3 now keeps the recorded reviewer when the new
   driver can reach it (a Paseo reviewer from Buzz with `paseo send`, from Paseo with `send_agent_prompt`; a Buzz
   reviewer only from Buzz); only an unreachable one is the "gone" case; switching back reuses a reachable one. The
   Buzz send step covers a Paseo reviewer. tools-paseo's *Worktrees and handoff* now points to the checklist.
2. *P2, no route to the checkout* — every dispatch names the worktree's absolute path, the branch and the expected
   commit, with file paths inside it; the recipient checks branch and HEAD first. The originator commits and pushes
   the brief on the task branch before dispatching.
3. *P3, the privacy check matched its own evidence line* — the line now describes the patterns generically. Rerun on
   the branch's added lines (`git diff bbd0faba` with the fix-round changes staged, `+` lines only, patterns passed
   through shell variables): 0 matches. The round-1 commit `ea92a25d` (pushed) still contains the removed Buzz link;
   history is not rewritten — the user's call.

Round-2 fix checks: `git diff --cached --check` exit 0; relative links in the six changed docs (inline code excluded): 108 checked, 0 broken.

### Codex round 3 — not clear (1 × P2)

[Report](../reviews/codex-review-05c.md); all round-2 findings confirmed closed. Fix:

1. *P2, a blocked Paseo reviewer has no Buzz reply channel* — tools-buzz *Codex reviewer* now gives a Paseo reviewer
   its own return path: `paseo send --no-wait`, then status, replies and permission requests through `paseo inspect`,
   `paseo logs` and `paseo permit ls|allow|deny` (allow only what the brief invites; otherwise the user decides); the
   implementer posts the result or blocker in the thread. The report watch now also ends after a set time, so a
   blocked reviewer cannot hold it forever; the `Verdict:` line stays the completion signal. Commands checked with
   `paseo permit --help` (ls, allow, deny); `inspect`, `logs`, `send --no-wait` per round 3's help check.

### Codex round 4 — clear

[Report](../reviews/codex-review-05d.md): no findings (Paseo `send`/`inspect`/`logs`/`permit` help checked; `git diff --check`
clean; 109 relative links resolved). Merged into `main` by fast-forward.

### Verified / Not verified / Known flaky

- **Verified:** links and whitespace (above, rerun for round 2 below); the `paseo` commands the file names (help,
  and the terminal trial); the Buzz agents and models (`agent_read`); the background-watch wake-up (round 1).
- **Not verified:** a review round run in Buzz; Mac-astra's session scope and permissions.
- **Known flaky:** none (docs only).
