# 06 — After a TestFlight upload: a sync check and a Fable cross-check, triggered by a hook

Status: **ready-for-agent** — brief below. Claude implements; Codex reviews (T6).
Type: task
Driver: Paseo
Worktree: `~/.paseo/worktrees/1qmeipq9/release-cross-check` (Paseo workspace `wks_afdf97e117f40a52`), branch
`ericlee4992/release-cross-check` off `origin/main` `87ff4a87`.

## The user's request (2026-12-04, their words)

> also, can we add a hook so that whenever we upload a build to testflight, you automatically check that everything
> is up to date and also cross check with Fable.

Their choices (asked in the session that shipped 0.2.0 (22)):
- **Fable's role: "Report; I fix"** — a Fable 5.2 agent writes a report of mismatches; the release session (the author
  of the records) fixes them and Fable re-checks until clear, like a review round. Fable modifies nothing but its report.
- **Trigger: "After a successful upload"** — the hook fires when `scripts/testflight.sh upload` exits 0 ("UPLOAD OK" /
  "Upload succeeded"); a failed upload (e.g. exit 2, the expired App Store Connect session) does not trigger it.

## Background

- Precedent: after build 21 a Fable agent (Buzz's Mac-fable) cross-checked the handoff and found real gaps (commit
  `2c72a0fe`: "handoff cross-check fixes (Mac-fable) — CI commit named, all worktrees and branches listed, prototype
  tag"). After build 22 the release session itself found a stale "Before this task" bullet, a release-checkout commit
  from the previous build and a superseded "add build 21" step in STATE (`c68ea9e5`). That is what this check is for.
- **Timing constraint:** at the moment the upload succeeds, the records are not yet written (testflight-release step
  10: the record's upload line, STATE's top, `main` fast-forward, GitHub Tests). So the hook must not run the
  cross-check itself at that moment; it injects the after-upload checklist into the session, which does step 10 and
  then the check (deterministic script, then Fable).
- Paseo can start a Fable agent: provider `claude`, model `claude-fable-5-2` (`list_models claude`).

## Design (proposed by the release session — confirm or improve while implementing)

1. **Hook** — project-level `.claude/settings.json` (checked in; the user's `~/.claude/settings.json` holds unrelated
   Orca hooks — do not touch it): a `PostToolUse` hook on `Bash` running `scripts/hooks/after-testflight-upload.sh`.
   It reads the hook's JSON on stdin; only when the command ran `testflight.sh upload` and succeeded (read the hook
   payload's exit status/output — verify what Claude Code's PostToolUse payload actually carries for Bash; DEVELOPMENT
   or the `update-config` skill may help) does it print the JSON that adds context (`hookSpecificOutput.additionalContext`)
   naming the checklist: finish step 10, run the sync check, start the Fable cross-check. Silent (exit 0, no output)
   for every other command. Fast; no network.
2. **`scripts/release-sync-check.sh <version> <build>`** — deterministic, read-only, exit non-zero with a list of
   problems:
   - `origin/main` = the release branch tip = the home checkout's `HEAD`; the home checkout and the release worktree
     are clean;
   - the release record `work-record/release/<version>-build-<build>.md` exists and has an "Upload succeeded" line;
   - STATE's *Updated* line and its first RESUME HERE bullets name build `<build>` (and no newer "waiting on the user —
     build N-1" step is left un-superseded — at least warn);
   - the archive checkout `~/orca/workspaces/Health App/release-build` is detached at the commit the record names;
   - the archive named in the record exists (warn only — `/tmp` is not durable);
   - GitHub Tests and Server on `main` (`gh run list`): the latest run on the record's shipped commit or later is
     green, or still running (then say so);
   - relative links in STATE and the record resolve.
   Unit-testable parts in a small test (a shell test with fixtures, or `node --test` like the server scripts) — choose
   the lightest that fits the repo.
3. **Fable cross-check** — a brief template (e.g. `docs/agents/release-cross-check.md` or inside the skill) for a Paseo
   agent `claude` / `claude-fable-5-2` (thinking high), started in the release worktree's workspace with
   `notifyOnFinish`: read STATE as a fresh session would, the release record, the shipped tickets and the last record;
   compare every claim with Git (branches, tags, worktrees, `git worktree list`, `paseo workspace ls`), the files, CI
   and the archive checkout; write `work-record/release/fable-crosscheck-<version>-build-<build>.md` with numbered
   findings and a last line `Verdict: clear` / `Verdict: not clear`; modify nothing else; no phone, account, upload,
   deploy or desktop control. Reuse one Fable agent per release; the release session fixes and re-sends until clear.
4. **Skill + docs** — `.claude/skills/testflight-release/SKILL.md` gets a step 11 (after "Record and hand over"):
   the sync check, then the Fable cross-check, fixes, re-check, the verdict written into the release record; "Done
   when" lines as in the other steps. `docs/agents/tools-paseo.md` (and `tools-buzz.md`: Mac-fable there) names the
   Fable agent; DEVELOPMENT's tooling section mentions the hook. AGENTS.md only if a rule changes (follow the
   `writing-for-agents` skill for agent-facing text).

## Acceptance criteria

- The hook adds the checklist after a successful `scripts/testflight.sh upload` and stays silent for anything else,
  including a failed upload — shown by feeding the hook script recorded payloads (success, exit 2, an unrelated
  command) in a test.
- `scripts/release-sync-check.sh 0.2.0 22` run against the current repository reports clean (build 22 is the shipped
  reference); a deliberately stale case (e.g. a fixture STATE naming build 21) fails with a clear message.
- The Fable brief is a file the skill points to; one trial run against build 22's records (the agent's real report
  committed) — the user sees it work once.
- The testflight-release skill, tools-paseo/tools-buzz and DEVELOPMENT describe the new step consistently.
- Codex review clear (one visible Codex agent in this workspace, review-round skill); docs-only parts need
  consistency/link checks; script tests run and recorded.

## Progress

- 2026-12-04: ticket written by the session that shipped 0.2.0 (22) (worktree `simple-unknown-machine`); implementer
  started in this workspace.
