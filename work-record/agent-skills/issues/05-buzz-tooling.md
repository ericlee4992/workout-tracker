# 05 — Buzz tooling (tools-buzz.md)

Status: **in review — Codex round 1**
Type: task (agent instructions only)
Branch: `ericlee4992/buzz-tooling` off `origin/main` `bbd0faba`; Paseo workspace "Buzz tooling: tools-buzz.md"
(`wks_587d7deb1c93c6d3`, `~/.paseo/worktrees/1qmeipq9/buzz-tooling`). Implementer: Mac-opus (Claude Code, in Buzz).
Thread: [Buzz](buzz://message?channel=08060029-997c-4ddb-99e7-403291cc1963&id=e821050b71384f12ebdba5d637e1548cee68b97e23426ed85e2aa978039376e2).

## The user's request (2026-11-29)

Run development tasks from Buzz as well as Paseo, so the user can follow the agents' work there and be notified when
something is done, while keeping the whole workflow and switching between Buzz and Paseo freely. Write the Buzz
tooling file as a normal docs ticket.

## Change

1. `docs/agents/tools-buzz.md` (new) — the Buzz counterpart of [tools-paseo](../../../docs/agents/tools-paseo.md),
   with the same sections: the agents and the task's thread; worktrees (still created as Paseo workspaces with the
   `paseo` CLI, so every task also shows in Paseo; not Buzz's "Work in a new worktree"); switching between Buzz and
   Paseo through AGENTS.md's handoff; the Codex reviewer (Mac-astra in the task's thread, one per ticket, the report's
   `Verdict:` line as the result); the test progress tab (a Paseo terminal in the task's workspace).
2. `AGENTS.md` (*Agent tooling*) — Paseo stays the default; a task the user starts in Buzz follows tools-buzz.
3. `docs/DEVELOPMENT.md` (agent reviews line) and `docs/agents/tools-paseo.md` (intro) — point to tools-buzz.

Nothing about the product, the build or the tests changes; README is unaffected (no change to what the app does, its
release status, build steps or folder layout).

## Facts the file relies on (checked 2026-11-29)

- Buzz agents (`agent_read`): Mac-fable and Mac-opus are Claude Code; Mac-astra is Codex `gpt-6.2-astra`, effort
  high (configured); Mac-sol is Codex (`gpt-6.2-sol`, provider default). `~/.codex/config.toml` also names
  `gpt-6.2-astra`.
- `paseo workspace create … --json` returns `workspaceId` and `cwd` (used to create this ticket's workspace);
  `paseo workspace archive <workspace-id>` exists.
- `paseo terminal create --workspace <id> --name "Test progress" --json` returns the terminal's `id`;
  `paseo terminal send-keys <id> '<command>' Enter` ran the command (captured output); `send-keys "Test progress"` by
  name failed ("No terminal found") both from `/tmp` and from inside the worktree, so the file says to use the ID. The
  trial terminal was killed.
- Buzz guide (`buzz_help`): "Work in a new worktree" sets where a worktree goes and its base; agents work in their
  Workspace folder (`~/.buzz` by default); session scope "One session per thread" keeps each thread's context
  separate. Buzz's `send` tool refuses a mention of someone who is not a member of the conversation.

## Not verified

- A full Buzz review round (Mac-astra receiving a brief and replying with a verdict): this ticket's own review runs on
  Paseo (the active rules), so the first Buzz-run ticket is the pilot.
- Mac-astra's session scope and file permissions in Buzz (not shown by `agent_read`); the file asks for "One session
  per thread" and tells the reviewer to report a permission limit.

## Flagged, not changed

- `tools-paseo.md` still names the reviewer model `codex/gpt-6-astra`; `~/.codex/config.toml` now says
  `gpt-6.2-astra`. The file already says to check `list_models` if the model is gone.

## Verification (docs-only: consistency and links)

See the round brief for the exact commands and results.
