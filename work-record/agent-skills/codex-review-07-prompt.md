# Codex review — agent-skills 07 (round 1): AGENTS.md trim, Graft documentation

Implementer: Claude (Opus 5.5). Repository: `/Users/ericlee06/.paseo/worktrees/1qmeipq9/agents-md-trim`, branch
`ericlee4992/agents-md-trim`. **Diff range: `1eb22caa..HEAD`** (the tip named in the send line). Docs only:
`AGENTS.md`, `docs/DEVELOPMENT.md` (Graft section), the ticket, STATE.

## Read first

- The ticket `work-record/agent-skills/issues/07-agents-md-trim.md`: the user's request ("150-200 lines is good …
  any unnecessary things we can take out?"), their choice (option B), the list of what was cut / moved / kept and why,
  and what was checked about Graft.
- `git show 1eb22caa:AGENTS.md` (the old file) beside the new one.

## Questions

1. **Nothing load-bearing lost.** Compare old and new AGENTS.md rule by rule. Every removed sentence must be either
   stated elsewhere (name the file and line) or genuinely stale/no-op. Pay most attention to: the self-check list
   (incl. the new *wiring* class folded in from "Before closing a feature…"), "What the reviewer reruns", one Codex
   session, Checkout layout, ff-only merge, test scope (its "overrides older tickets, specs or generic skills"
   sentence), STATE-top rule and checkpoint items, delete rules, README privacy, schema/backup, the user-decision
   sentences, the T6 roles.
2. **References still resolve.** Grep the repo (skills, docs/agents, DEVELOPMENT, scripts, Swift comments; history in
   work-record may be ignored) for names that point into AGENTS.md — "Agent tooling", "Checkout layout",
   "Task-specific guides", "delete rules", "What the reviewer reruns", "self-check", "Start and resume",
   "Workflow and verification", the Graft section names — and confirm each still lands on text that says what the
   pointer expects. Relative links resolve.
3. **Graft.** Is the new AGENTS.md pointer and DEVELOPMENT's rewritten section accurate? Check yourself (read-only):
   `graft check` / `graft ask` in this worktree (no index — expected "no graft/ here"), in
   `/Users/ericlee06/.paseo/worktrees/1qmeipq9/release-cross-check` (index built) and in the home checkout (stale);
   `~/.codex/config.toml` and `~/.codex/hooks.json` for the wiring; `graft init --help` (do **not** run `graft init` or
   `graft build`). Is removing the fenced block safe for your own sessions (you have Graft via MCP and hooks)?
4. **Readability.** Any reflow damage (a broken code span or link across lines, a bullet merged into a paragraph, a
   lost line break in a list), or wording that now says more or less than before?

## What to run

No build or tests (docs only). Link check over AGENTS.md and DEVELOPMENT.md; `git diff --check 1eb22caa..HEAD`;
`scripts/check-secrets.sh --all`; the Graft commands above (read-only).

## Rules

Modify nothing but the report. No commits or pushes; no `graft init`/`graft build`; no phone, accounts, uploads,
deploys or desktop control.

## Report

`work-record/agent-skills/codex-review-07.md`: numbered findings with severity P0–P3, file:line, the failure scenario
and a suggested fix; what you ran; the last line exactly `Verdict: clear` or `Verdict: not clear`.
