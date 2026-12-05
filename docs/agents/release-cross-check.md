# Release cross-check by Fable (testflight-release step 11)

After every TestFlight upload, once step 10 has pushed the records and `scripts/release-sync-check.sh` is clean, a
Fable agent reads the release's records **as a fresh session would** and checks every claim against Git, the files,
CI and the checkouts (the user, 2026-12-04: "cross check with Fable"). Fable reports; the release session — the author
of the records — fixes; Fable re-checks until its report ends `Verdict: clear`. It is a review round for records:
the same rhythm as `review-round`, a different reviewer and a different brief.

## Starting the agent

- **Paseo** (the default): `create_agent` in the **release worktree's workspace** (the one holding the release branch),
  provider `claude/claude-fable-5-2`, `settings: { modeId: "auto", thinkingOptionId: "high" }`, title
  `Fable cross-check <version> (<build>)`, `notifyOnFinish` on, the brief below as `initialPrompt`. Check `list_models
  claude` if the model is gone. Record its agent ID in the release record.
- **Buzz** (a release driven from Buzz): mention **Mac-fable** in the release's thread with the same brief; it runs in
  `~/.buzz`, so the brief's first line names the worktree.
- **One Fable agent per release**: every re-check goes to the same agent (`send_agent_prompt`, or a reply in the
  thread). A new one only when it is gone, stuck, or in another workspace — then give it the earlier rounds.
- Completion: the finish notification says when to look; the result is the report's last line, read by you. The user
  must not have to relay it.

## Rounds

1. **Round 1:** send the brief, with `<…>` filled in.
2. Read the report. For each finding: fix the record, STATE, a ticket or the checkout it names — or answer in the
   report why the claim stands (a finding you reject gets one line of evidence, appended under the round). Commit and
   push the fixes **and the report itself** (Fable writes it; you commit it), fast-forward `main` from the home
   checkout as in step 7, rerun `scripts/release-sync-check.sh <version> <build>`.
3. **Round N:** `send_agent_prompt` to the same agent: "Round N: re-check after `<commit>`; the fixes: <one line each>.
   Append a `## Round N` section to the same report, check every earlier finding and anything the fixes touched, and
   end with the Verdict line."
4. Repeat until the last line is `Verdict: clear`. Then write into the release record's *Build and upload*: "Fable
   cross-check (`<agent ID>`, [report](fable-crosscheck-<version>-build-<build>.md)): **Verdict: clear** in round N",
   commit, push, fast-forward `main`, and tell the user.

## The brief (Round 1)

```text
Release cross-check — Stacked <version> (<build>). You are the cross-checker; the release session wrote the records
and will fix what you find.

Worktree: <absolute path of the release worktree>, branch <release branch>, expected HEAD <commit>. Check
`git -C <worktree> branch --show-current` and `git -C <worktree> rev-parse HEAD` first, then run every command there
(`cd <worktree> && …`). `git fetch` first; the published state is origin/main.
<Anything this release does differently, in one line each — for example a STATE bullet about another task.>

Your job: read the records as a fresh session would after this upload, and compare every claim they make with the
evidence. A claim is anything a later session would act on: a commit, branch, tag, worktree, workspace, run ID, file
path, build number, time, count, "waiting on the user" step, open item or "nothing is in progress".

Read, in this order:
1. AGENTS.md → "Start and resume"; docs/STATE.md as published (`git show origin/main:docs/STATE.md`) — the Updated
   line and RESUME HERE in full.
2. The release record work-record/release/<version>-build-<build>.md, its release review report
   (codex-review-<version>-build-<build>.md), the previous release record, and every ticket the record lists.

Check against the evidence:
- `scripts/release-sync-check.sh <version> <build>` — run it; quote its last line; every FAIL is a finding.
- Commits: every SHA in the record and in STATE's top bullets exists and is what the text says it is. The shipped
  commit = the archive name's commit = the archive checkout's HEAD (~/orca/workspaces/Health App/release-build,
  detached) = an ancestor of origin/main; "main = …" statements match `git rev-parse origin/main`.
- Branches, tags and worktrees STATE names match `git branch -a`, `git tag`, `git worktree list`; Paseo workspaces
  and agents it names match `paseo workspace ls` / `paseo ls` (read-only listings). Anything that exists and matters
  to a resuming session but is not listed is a finding too.
- CI: each run ID and conclusion named matches `gh run view <id> --json headSha,status,conclusion`; the newest
  Tests and Server runs on main at or after the shipped commit.
- Gate S and the stored format: the record's statement matches `StoreFormatGuardTests` (`approvedFingerprint`) at the
  shipped commit versus the commit of the build STATE says is on the phone; the server statement matches `git diff`
  under `server/` since the previous build.
- The What to Test note is the same text wherever it appears; the user's next steps in the record and STATE agree;
  no older build's "waiting on the user" step is left as if current.
- Nothing dropped: every unresolved item in STATE at the previous release's record commit
  (`git log -1 --format=%H -- work-record/release/<previous record>`) is still listed, or STATE says how it was
  resolved.
- Every relative link in STATE and the record resolves.

Write one file, work-record/release/fable-crosscheck-<version>-build-<build>.md:
- `# Fable cross-check — Stacked <version> (<build>)`, then `## Round 1` with the commit you checked.
- Numbered findings. Each: the claim (quoted, with file:line), the evidence (the command and the relevant output),
  why it misleads a resuming session, and the fix you suggest.
- "Checked and consistent": one line per area above, with the command that showed it.
- The last line of the file, alone: `Verdict: clear` (no findings) or `Verdict: not clear`.

Scope: read-only except that one report file. No commits, pushes or branch changes; no edits to other files; nothing
on the phone, in App Store Connect, Xcode accounts, the server or the desktop; no uploads, deploys or messages to
other agents. When a check needs one of those, list it under "Not checked" with the reason.
```
