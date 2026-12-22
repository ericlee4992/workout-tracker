# Codex review — agent-skills 06 (round 1): the after-upload hook, the sync check, the Fable cross-check

Implementer: Claude (Opus 5.5). Repository: `/Users/ericlee06/.paseo/worktrees/1qmeipq9/release-cross-check`, branch
`ericlee4992/release-cross-check`. **Diff range: `87ff4a87..HEAD`** (the tip named in the send line). No app code, no
stored format, no server change: shell scripts, a Claude Code settings file and agent-facing docs.

## Read first

- AGENTS.md (Workflow and verification; the self-check list — especially *errors read as absence*, *claims*).
- The ticket: `work-record/agent-skills/issues/06-after-upload-cross-check.md` — the user's request and choices
  (Fable reports, the release session fixes; the hook fires only after a **successful** upload), the design, the
  acceptance criteria, what the hook payload was verified to carry, and the evidence.
- `.claude/skills/testflight-release/SKILL.md` (steps 9–11), `docs/agents/release-cross-check.md`,
  `scripts/testflight.sh` (what `upload` prints and its exit codes).
- The reference release: `work-record/release/0.2.0-build-22.md`, and the trial Fable report
  `work-record/release/fable-crosscheck-0.2.0-build-22.md`.

## Questions

1. **Hook trigger** (`scripts/hooks/after-testflight-upload.sh`, `.claude/settings.json`). Can it add the checklist
   after an upload that did **not** succeed (a failed upload inside a pipeline or a `;` list, `|| true`, a timeout or
   interrupt, the output truncated or saved to a file), or stay silent after one that did (`bash scripts/testflight.sh
   upload`, `./scripts/…`, `cd "…/release-build" && scripts/testflight.sh upload …`, an absolute path with a space)?
   Is the `$CLAUDE_PROJECT_DIR` quoting right for the home checkout's path (`…/Health App`)? Does anything make it
   block or slow ordinary Bash calls (every Bash call runs it)?
2. **Sync check correctness** (`scripts/release-sync-check.sh`). Any check that can pass while the thing it checks is
   wrong (*errors read as absence*: a git or gh failure that reads as ok, an unset variable, an empty list counted as
   clean)? The shipped commit must come only from the archive name — is there a way it picks the wrong commit
   (*the wrong record*)? Is reading records from `origin/main` the right source, and is the STATE rule (the Updated
   line before "Before that"; one of the first three RESUME HERE bullets) strict enough to catch the stale cases the
   ticket's Background describes, without failing a correct handoff? CI: newest-first logic, cancelled runs,
   in-progress runs.
3. **Read-only.** Confirm the sync check and the hook change nothing (the only network write would be `git fetch`).
4. **Tests.** Do `scripts/hooks/test-after-testflight-upload.sh` (with `scripts/hooks/fixtures/`) and
   `scripts/test-release-sync-check.sh` test what they claim? A case that passes for the wrong reason? A fixture that
   leaks personal paths or ids (the repository is public)? A missing case for a fix you would expect?
5. **Docs consistency** (*claims*). testflight-release steps 9–11, release-cross-check.md, tools-paseo, tools-buzz,
   DEVELOPMENT → TestFlight build checklist, README layout, AGENTS.md's TestFlight line: do they agree with each other
   and with the scripts (names, paths, what the hook sees, where it does not fire, the Fable settings `claude/
   claude-fable-5-2`, `auto`, `high`)? Do relative links resolve? Is the Fable brief's scope safe (read-only but its
   report; no phone, accounts, uploads, deploys) and complete enough to catch the build-21/22 handoff gaps the
   ticket names?
6. **The trial.** Does the committed Fable report show a real run against build 22's records (commands and
   outputs), and were its findings handled as the brief says (fixed, or answered with evidence)?

## What to run

No Xcode build or simulator: nothing under `WorkoutTracker*`, `Config`, `server` changed (`git diff --stat
87ff4a87..HEAD` shows it). Run:
- `scripts/hooks/test-after-testflight-upload.sh` and `scripts/test-release-sync-check.sh` (exit codes, counts);
- `scripts/release-sync-check.sh 0.2.0 22` (read-only; it fetches and calls `gh run list`);
- feed the hook payloads of your own for question 1 (`… < payload.json`);
- `scripts/check-secrets.sh --all`; `git diff --check 87ff4a87..HEAD`.

## Rules

Modify nothing but the report. No commits or pushes. No phone, Apple account, App Store Connect, uploads, deploys,
backups or desktop control; do not run `scripts/testflight.sh upload` or `archive`.

## Report

`work-record/agent-skills/codex-review-06.md`: numbered findings with severity P0–P3, file:line, the failure scenario
and a suggested fix; what you ran, with counts and exit codes; the last line exactly `Verdict: clear` or
`Verdict: not clear`.
