# Agent-skills 05 — independent review, round 2

Reviewed `1c7c8f5e..346cb27e` on `ericlee4992/buzz-tooling`.

## Findings

1. **P2 — Switching drivers discards a reachable reviewer.** `docs/agents/tools-buzz.md:51` treats every host switch as the previous reviewer being gone. This ticket is a counterexample. Its Buzz implementer is already using the same Paseo reviewer for both rounds, and line 59 explicitly provides that fallback. A Paseo-to-Buzz switch could therefore replace a healthy session in the same worktree in violation of AGENTS.md. Look up the recorded reviewer first, keep it when reachable, and reuse an existing session on return. A genuinely unreachable reviewer fits the exception. A preference for a new reviewer on every switch would require a user decision. Also point to the switching checklist from the Paseo guide’s handoff section so the outgoing Paseo driver knows to update the ticket before transfer.
2. **P2 — The new thread lacks a reliable route to its checkout.** `docs/agents/tools-buzz.md:33` tells the originator to send the ticket path. A repo-relative path from the default Buzz folder cannot open a ticket that exists only on the task branch. The worktree path inside that ticket cannot help the recipient find it. The same ambiguity applies to the reviewer at line 62. Send the worktree-qualified ticket or brief path in each dispatch and have the recipient verify its checkout and branch before reading or writing the report. The originating session now has the correct stopping point.
3. **P3 — The privacy check matches its own evidence line.** `work-record/agent-skills/issues/05-buzz-tooling.md:76` adds the literal local login and a prefix of the private channel identifier while reporting that neither was added. A scan of added lines across the full branch finds that very line. Describe the patterns generically, rerun the check against additions, and record the result. The full Buzz URI and absolute brief path have been removed from the tip. The original URI is still present in the already-pushed round-one commit.

## Checks and scope

- The starting tree was clean. Local HEAD and the remote task branch both resolved to `346cb27e`. Inspected the fix diff, the preceding report, the ticket and its evidence, and the STATE header and first resume item. The four routing references agree on the current driver. Reviewer selection after transfer remains open as described above.
- Round-one findings 3, 4 and 6 are addressed. The file watch tests the final verdict line and the guide preserves the no-concurrent-builds rule. The ticket records the author's observed Claude wake-up. The guide requires checking the selected reviewer's session scope and provides a Paseo fallback. The ticket now records verification, limitations, the implementation SHA and the reviewer ID.
- Both `git diff --check 1c7c8f5e..HEAD` and `git diff --check bbd0faba..HEAD` exited 0. A local Markdown file-target scan of the nine branch-changed files resolved all 106 links counted after excluding inline code. Installed Paseo help checks for workspace create/archive and terminal create/ls/send-keys exited 0.
- Docs-only scope. No app build or tests ran. An end-to-end Buzz review, its permissions, and actual reviewer session scope remain unverified.

Verdict: not clear
