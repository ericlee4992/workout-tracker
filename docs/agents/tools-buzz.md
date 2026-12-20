# Agent tooling: Buzz (per task, alongside Orca)

Since 2026-11-29 the user can drive a task from a Buzz conversation. A task **currently driven from Buzz** follows this
file; any other follows [tools-orca](tools-orca.md), the default. The ticket's `Driver:` line (Buzz or Orca) says which.
The rest of the workflow (AGENTS.md, STATE, the ticket, `review-round`, `testflight-release`, the verification scope) is
the same for both: only the steps below differ. Read the Buzz guide (`buzz_help`) and the `orca-cli` skill for tool
details. **The Orca steps here replaced Paseo's on 2026-12-20 and no Buzz task has used them yet:** if the `orca` CLI
cannot be reached from a Buzz agent, stop and tell the user, and correct this file with what worked.

## Agents and the task's thread

- Buzz runs its agents on this Mac, inside the Buzz desktop app: they answer only while the Mac is awake and Buzz is
  open. The user's agents here (Buzz → Agents): **Mac-fable** (Claude Code, Fable) and **Mac-opus** (Claude Code,
  Opus) implement; **Mac-astra** (Codex, `gpt-6.2-astra`, high) reviews; **Mac-sol** (Codex) is the spare reviewer.
  T6 is unchanged: when a ticket names Codex as implementer, a Claude agent reviews.
- **One Buzz thread per task**, in the user's "Stacked" workspace; its first message names the ticket number (for
  example "agent-skills 05"). The thread is what the user watches: post progress there for agents and mention the
  user only for a result, a blocker or a decision they must make (picked up, each round's verdict, merged, blocked).
  The thread is not the record: STATE and the ticket are, and anything a resuming agent needs goes there. Do not put
  Buzz links or conversation IDs in the repository (it is public); the ticket number ties the thread to the work.
- The implementer and the reviewer must be members of the task's conversation, or a mention cannot reach them. Make
  them the Stacked workspace's default agents (Buzz → Workspace settings), or add them before the first review round.

## Worktrees and handoff

- The worktree is an **Orca worktree**, created from the home checkout as in
  [tools-orca → Worktrees and handoff](tools-orca.md#worktrees-and-handoff), so the task appears in Orca too and can be
  continued there. Use the plain create command, **without `--agent` or `--prompt`**: the Buzz thread is the one dispatch,
  and an agent started by Orca would be a second implementer. Record its path in the ticket and STATE. Do not use Buzz's "Work in a new worktree" setting for this
  repository: it would put the worktree outside Orca's layout.
- **A Buzz session in the home checkout hands off and stops**, as AGENTS.md requires: it creates the worktree, writes
  the brief into the ticket (task, worktree path, branch, `Driver: Buzz`), commits and pushes it on the task branch,
  starts the task's thread by mentioning the implementer there (or, to implement itself, through Buzz's self-handoff
  into that thread), tells the user which thread to open, and stops. Reading files and answering questions there are
  fine.
- Buzz agents run in their Workspace folder (`~/.buzz` by default), not in the worktree, and the ticket exists only on
  the task branch. So **every dispatch names the worktree** — its absolute path, the branch and the expected commit —
  and gives file paths inside it (`<worktree>/work-record/…`). The recipient first checks `git -C <worktree>
  branch --show-current` and `git -C <worktree> rev-parse HEAD` against the dispatch, then runs every command there
  (`cd <worktree> && …` or `git -C <worktree>`), and never edits the home checkout.
- Once the branch is merged and its record written, remove the worktree as tools-orca says; the branch stays.

## Switching between Buzz and Orca

One driver per task at a time; the chat does not carry over (an Orca agent cannot read the Buzz thread, nor the
reverse). Before handing over:

1. Finish the open review round (its report ends in a `Verdict:` line), or stop it and say so in the ticket.
2. Checkpoint as AGENTS.md requires (commit, push, STATE, the ticket's handoff) and record in the ticket: the new
   `Driver:`, the current round and its brief and report paths, and the reviewer used so far (agent name, or Orca
   session ID or terminal handle, and host).
3. Start the other side with the resume prompt in the same worktree. It follows its own tooling file from then on,
   but **keeps the recorded reviewer when it can reach it** (AGENTS.md's one Codex session per ticket): an Orca
   reviewer is reachable from either side with the command in [tools-orca](tools-orca.md#codex-reviewer); a Buzz reviewer is reachable only from Buzz. Only an unreachable reviewer is AGENTS.md's
   "gone" case: then start the new side's reviewer and give it the previous reports. Switching back to a host whose
   reviewer is still recorded and reachable reuses it.

## Codex reviewer

- The reviewer is **Mac-astra** in the task's thread. Keep **one reviewer per ticket**: send every round to the same
  agent in the same thread. **Before the first round, confirm the reviewer's session scope is "One session per
  thread"** (its Buzz settings; ask the user if you cannot read it): otherwise two tickets' reviews may share one
  context. If it cannot be confirmed, run that round with the Orca reviewer ([tools-orca](tools-orca.md#codex-reviewer)) and
  say so in the ticket. The same check applies to a Claude reviewer on a Codex-implemented ticket. Use Mac-sol only
  when Mac-astra is unavailable, stuck or near its context limit, and record the change in STATE.
- Send (`review-round` step 4): mention the reviewer in the thread, for agents, with the one line naming the
  worktree's absolute path, the brief and report paths inside it, the branch and its pushed SHA (the reviewer checks
  them as above). A Buzz reviewer writes the report and then replies in the thread mentioning the implementer.
- An **Orca reviewer** (the fallback above, or one kept after a switch) cannot see the thread: send to it and read its screen as in [tools-orca](tools-orca.md#codex-reviewer). The implementer posts the round's
  result or blocker in the thread itself.
- Wait (`review-round` step 5, unchanged): watch the report with a background until-loop on its last line
  (`^Verdict: (clear|not clear)$`), so a missed reply cannot stall the round; the reply's mention is a hint. A Claude
  Code agent in Buzz is woken when the background command ends (used for this file's own rounds). The loop also
  ends after a set time (for example 30 minutes without a report), so a blocked reviewer cannot hold it forever; then
  check the reviewer (its reply in the thread, or its Orca terminal) and start a new watch. While the reviewer builds
  and tests, run no builds or tests of your own. The report's `Verdict:` line is the result, read by the
  implementer; the user must not have to relay it.
- A reviewer that hit a permission or sandbox limit says so (a Buzz reviewer in its reply, an Orca reviewer on its
  screen); the implementer reads it and asks the user only for a decision the user must make.

## Fable release cross-check

After a TestFlight upload driven from Buzz, step 11 of `testflight-release` sends the brief in
[release-cross-check](release-cross-check.md) to **Mac-fable** in the release's thread (one per release, every re-check
in the same thread) and waits on the report's `Verdict:` line as for the Codex reviewer above. Buzz agents run in
`~/.buzz`, outside the repository, so the project's after-upload hook does not reach them: step 11 is done from the
skill.

## Test progress tab

The tab lives in the task's Orca worktree, as in [tools-orca](tools-orca.md#test-progress-tab). Tell the user it is there,
and post the final counts in the thread.
