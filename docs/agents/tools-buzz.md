# Agent tooling: Buzz (per task, alongside Paseo)

Since 2026-11-29 the user can start a task from a Buzz conversation instead of Paseo. A task started in Buzz follows
this file; every other task follows [tools-paseo](tools-paseo.md), which stays the default. The rest of the workflow
(AGENTS.md, STATE, the ticket, `review-round`, `testflight-release`, the verification scope) is the same for both:
only the steps below differ. Read the Buzz guide (`buzz_help`) and the `paseo` skill for tool details.

## Agents and the task's conversation

- Buzz runs its agents on this Mac, inside the Buzz desktop app: they answer only while the Mac is awake and Buzz is
  open. The user's agents here (Buzz → Agents): **Mac-fable** (Claude Code, Fable) and **Mac-opus** (Claude Code,
  Opus) implement; **Mac-astra** (Codex, `gpt-6.2-astra`, high) reviews; **Mac-sol** (Codex) is the spare reviewer.
  T6 is unchanged: when a ticket names Codex as implementer, a Claude agent reviews.
- **One Buzz thread per task**, in the user's "Stacked" workspace (its folder is the home checkout). The thread is
  what the user watches: post progress there for agents and mention the user only for a result, a blocker or a
  decision they must make (picked up, each round's verdict, merged, blocked). The thread is not the record: STATE and
  the ticket are. Put the thread's Buzz link in the ticket.
- The implementer and the reviewer must be members of the task's conversation, or a mention cannot reach them. Make
  them the Stacked workspace's default agents (Buzz → Workspace settings), or add them before the first review round.

## Worktrees and handoff

- The worktree is still a **Paseo workspace**, created with the `paseo` CLI from the home checkout, so the task
  appears in Paseo too and can be continued there: `paseo workspace create --isolation worktree --project <id>
  --mode branch-off --new-branch ericlee4992/<task> --base origin/main --worktree-slug <task> --title "<title>"
  --no-background --json` (`<id>`: the home checkout's project in `paseo project ls`). It returns the workspace ID and
  path (`~/.paseo/worktrees/…/<task>`); record both in the ticket and STATE. Do not use Buzz's "Work in a new
  worktree" setting for this repository: it would put the worktree outside Paseo's layout and its archive.
- A Buzz agent starts in its own folder (`~/.buzz`), not the worktree: run every command in the worktree
  (`cd <path> && …` or `git -C <path>`), and never edit the home checkout. Given a task in a home-checkout
  conversation, the agent creates the worktree and continues the task itself in the same thread (the thread is what
  the user opens), or hands it to another agent there with a brief.
- Once the branch is merged and its record written, `paseo workspace archive <workspace-id>`: Paseo removes the
  worktree it created; the branch stays.
- **Switching between Buzz and Paseo:** one driver per task at a time. The chat does not carry over (a Paseo agent
  cannot read the Buzz thread, nor the reverse), so switch through the handoff in AGENTS.md: commit and push, update
  STATE and the ticket's handoff, then start the other side with the resume prompt in the same worktree.

## Codex reviewer

- The reviewer is **Mac-astra** in the task's thread. Keep **one reviewer per ticket**: send every round to the same
  agent in the same thread; with Buzz's "One session per thread" setting, that thread is its one Codex session. Use
  Mac-sol only when Mac-astra is unavailable, stuck or near its context limit, and record the change in STATE.
- Send (`review-round` step 4): mention the reviewer in the thread, for agents, with the one line naming the brief,
  the branch and its pushed SHA, and the report path. The reviewer writes the report and replies mentioning the
  implementer when it ends with the `Verdict:` line.
- Completion: the report file's `Verdict:` line is the result, read by the implementer; the reviewer's reply is a
  hint. Do not wait with a sleeping command or a background until-loop (this replaces `review-round` step 5's
  watch): end the turn, and the reply's mention wakes the implementer. The user must not have to relay results.
- A reviewer that hit a permission or sandbox limit says so in its reply; the implementer reads it and asks the user
  only for a decision the user must make.

## Test progress tab

The tab lives in the task's Paseo workspace, as in [tools-paseo](tools-paseo.md): check `paseo terminal ls --workspace
<workspace-id>` and reuse an idle "Test progress" terminal; create one only when none exists or it is busy
(`paseo terminal create --workspace <workspace-id> --name "Test progress" --json`). Then `paseo terminal send-keys
<terminal-id> 'bash scripts/test-progress.sh <log> <count> "<title>"' Enter` — by ID (or its prefix from `ls`):
sending by the terminal's name did not resolve (2026-11-29). Tell the user it is there, and post the final counts in
the thread.
