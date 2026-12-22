# Codex review — docs-review 01: the docs match the app (round 1)

You are the independent reviewer (T6). Claude (Opus 5.5) made this change. Documentation and agent tooling only.

- Worktree: `/Users/ericlee06/orca/workspaces/Health App/docs-consistency`, branch `ericlee4992/docs-consistency`. Run
  everything there. Diff: `673abc6d..HEAD`.
- Read first: `AGENTS.md`; the ticket `work-record/docs-review/issues/01-docs-match-the-app.md`; `docs/DECISIONS.md`
  D59–D98.

## Questions

1. **SPEC against the code.** Check each claim in `docs/SPEC.md`'s new or changed parts — App structure, Nutrition, Visual
   design, the server and HealthKit lines, the data model rows, Export — against `WorkoutTracker/`,
   `WorkoutTrackerWidget/` and `server/src/`, not against other docs. Most feared: a rule stated wrongly that a later
   session would build on (what leaves the phone, what needs sign-in, what is stored or frozen, the column count and
   version of the export).
2. **Nothing dropped from STATE.** Compare `docs/archive/STATE-2026-12-20-before-docs-consistency.md` (byte-identical to
   `673abc6d:docs/STATE.md`: confirm) with the new `docs/STATE.md` plus `work-record/deferred-work.md`. Name every item
   that was still unresolved and is now in neither, unless a ticket or a later entry shows it resolved.
3. **STATE's own claims.** Commits, branches, worktrees, the stored-format fingerprint, the server version, the unmerged
   branch list, the Gate S baseline, "every commit on `main` after `6534e3ae` is records or tooling".
   `scripts/release-sync-check.sh` reads STATE's Updated line and first three RESUME HERE bullets: do they still satisfy it
   (its STATE checks, on this branch: `RELEASE_CHECK_REF=HEAD`)?
4. **Ticket statuses.** Each corrected `Status:` line against the evidence in its ticket or Git.
5. **Tooling.** `docs/agents/tools-orca.md`, `tools-paseo.md`, `tools-buzz.md`, `release-cross-check.md`, AGENTS.md and the
   `review-round` skill: do they agree, does any active instruction still send a session to Paseo, and do the Orca commands
   exist with those flags (`orca <command> --help`)?
6. **README and DEVELOPMENT:** does any changed line say more than is true, or put personal or tester data in README?

## Rules

- Modify nothing but your report. No app build and no tests (docs-only; this Mac has no simulator runtime). No phone,
  Apple account, App Store Connect, backups, deploys, desktop control, or downloads. Read-only `orca … --help` and `git`
  are fine. Do not print the contents of anything in `~/.appstoreconnect` or `~/WorkoutTracker-Backups`.
- Report: `work-record/docs-review/codex-review-01.md`. Numbered findings with severity P0–P3, file:line, why it misleads
  and a suggested fix; then what you checked, with commands. The last line is exactly `Verdict: clear` or
  `Verdict: not clear`.
