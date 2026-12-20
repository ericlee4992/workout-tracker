# Agent tooling: Orca (active since 2026-12-20)

Orca manages the agents, terminals and worktrees (the user, 2026-12-20; also until 2026-11-11, with Paseo in between —
[tools-paseo](tools-paseo.md), kept in case of a switch back). Read the `orca-cli` skill first: it loads the guide that
matches the installed Orca, and that guide wins where a command here has changed. A task driven from Buzz (its ticket says
`Driver: Buzz`) follows [tools-buzz](tools-buzz.md).

## Codex reviewer

- Keep **one Codex session** for every review round and ticket, where the user can see it. Find it first (`orca agent
  list --json`, `orca terminal list`); start another only when it is gone, stuck in an approval or interrupted state,
  near its context limit, or in another worktree. Record its ID or terminal handle in the ticket.
- Launch, in the task's worktree: `orca agent launch --agent codex --worktree "path:<worktree>" --surface terminal --prompt
  "Read and follow <brief> …" --json` (quoted: the paths contain "Health App"). The model comes from `~/.codex/config.toml` (the user's choice); don't pin one.
  `outcome.handle` is the terminal handle.
- Later rounds: `orca orchestration send --to <handle> --type dispatch --subject '<ticket> round <N>' --body '<the one
  line from review-round step 4>' --json`. Never type the brief into its terminal. Look at its screen after ~30 s: on
  2026-12-20 Orca's "you have a message" line arrived cut off and Codex ignored it; a second short message got through.
- Completion: watch the report file's last line (`^Verdict: (clear|not clear)$`), not `orca terminal wait --for
  tui-idle`, which never reported idle at Codex's prompt. The user must not have to relay results.
- Approvals: while waiting, also read the screen (`orca terminal read --terminal <handle> --screen`) for "Would you like
  to run", "Press enter to confirm", "Allow command", "Do you want to allow". Count a prompt as pending only if it comes
  after the last "You approved" / "You denied" / "Ran "; de-duplicate on its `Reason:` line. **The user answers
  it, not the agent** (Orca's guide reserves permission and trust menus for a person): tell them which tab is waiting and
  what the command does. With the user's current Codex settings no such prompts appear.

## Fable release cross-check

After a TestFlight upload (testflight-release step 11), in the release worktree: `orca agent launch --agent claude --model
claude-fable-5-2 --effort high --worktree "path:<worktree>" --prompt "<brief>" --json` — one per release, re-used for every
re-check (`orca agent send <id> "<text>" --json` for a chat, `orca orchestration send` as above for a terminal). Brief, rounds and report:
[release-cross-check](release-cross-check.md).

## Test progress tab

One reused Orca terminal titled "Test progress" per worktree: `orca terminal send --terminal <id> --text "bash
scripts/test-progress.sh <log> <count> \"<title>\"" --enter`. Create it (`orca terminal create --title "Test progress"`)
only when none exists or it is busy. Tell the user it is there.

## Worktrees and handoff

- Each task gets its own worktree off `main`: `orca worktree create --name <task> --no-parent --base-branch origin/main
  --json`. Orca places it at `~/orca/workspaces/Health App/<task>` on the branch `ericlee4992/<task>`.
- Once the branch is merged and its record written, remove the worktree **from another checkout** (it stops
  every session inside it): `orca worktree rm --worktree "path:<worktree>" --json`, then check the branch is still there — never `release-build`, the detached TestFlight archive checkout.
  Worktrees Paseo made (`~/.paseo/worktrees/…`) are removed with `git worktree remove <path>`.
- A session in the home checkout given a task adds `--agent claude --prompt "<brief>"` to the create command, tells the
  user which workspace to open, and stops (AGENTS.md → Checkout layout).
- Decline desktop control (`orca computer …`).
