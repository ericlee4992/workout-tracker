# Codex review — docs-review 02, round 1: the documentation audit

You are the independent reviewer (AGENTS.md → T6). Claude wrote the audit. Repository: this checkout, branch
`ericlee4992/docs-audit`. Diff: `17f0755a..HEAD`, four new files plus this brief, all under `work-record/docs-review/`. The audited state is `main` at `17f0755a`.

## Read first

`AGENTS.md`; the ticket `work-record/docs-review/issues/02-docs-audit.md` (the user's request, scope, depth, leads); the report
`work-record/docs-review/audit-2026-12-21.md`; its scripts in `audit-2026-12-21-checks/`. The report is for a user who is new to git: a
findings list to decide from. **It must change no existing document.** Fixes come later as their own tickets.

## Two jobs, equally important

**Job 1 — check every finding (A1–A10, B1–B3, C1–C13, D1–D12, E1–E8) against the files, the code and Git.** For each: is it true, is
the path and line right, is the proposed action safe, is "routine" or "User" right? Say which you checked and how. In particular:

1. A2: for every pair, does the later decision really reverse what the older row says, and is the older row really silent about it?
   Would the note proposed there be correct?
2. A7: read `EditLoggedSetSheet.swift`, `SharedEnums.swift` and `HistoryEditing.apply`. Can saving a reps-only edit change a stored weight?
3. A3, C1–C13: is each "what happened" proved by Git or a release record, and is any still-open check lost by correcting the line?
4. B1–B3: is anything more sensitive in the tracked files that the report misses (keys, tokens, addresses, tester names or words, precise
   locations, Health data, account identifiers)?
5. A5 and A6: is each named skill really unused and safe to remove? Is a skill wrongly on, or missing from, the lists?
6. "Review files": check the numbers with `counts.py` and your own count, then say whether you agree with the recommendation
   (a `reviews/` subfolder, no merging) and whether its cost is complete. The user asked for this one directly.
7. "Checked and found right" and "Not checked": does either claim more than was done?

**Job 2 — look for what the audit missed.** Do not only confirm the list. Hunt where the audit only sampled:

- `docs/DECISIONS.md` D1–D51: compare the described behaviour with the code, not only the numbers; then D52–D105 against each other.
- `docs/SPEC.md` and `README.md`: sentences about what screens do, against the SwiftUI code.
- Tickets that claim more than the code does: open at least two finished tickets from each of these: milestone-2/3, milestone-7/8/9,
  ui-redesign, redesign-floodlight, public-beta, nutrition, soft-redesign, live-workout-fixes, machine-updates. Name the ones you opened.
- Statuses the audit did not list; open work recorded only in a ticket and missing from STATE and `deferred-work.md`.
- `docs/DEVELOPMENT.md` procedures, `server/README.md` endpoints and procedures, `docs/agents/`, `docs/catalog-sources/`, script header comments
  and `.github/workflows/` comments against what the scripts and code do.

Report each miss as a finding with path:line and evidence, so it can be added to the audit.

## What to run

Docs-only: read, `rg`, `git`, the two scripts, `scripts/check-secrets.sh --all`, `scripts/test-plans.py --check`. **No Xcode build, no tests, no simulator.**

## Rules

- Modify nothing except your report. No commits.
- No phone, Apple account, backups, deploys, live server or desktop control. Stay in this checkout.
- **The repository is public.** Never write a personal value (hardware ID, email address, tester's name or words, coordinates) into your
  report: give the path and line only.

## Report

Write `work-record/docs-review/codex-review-02.md`: numbered findings, each with severity P0–P3, path:line, what is wrong, why it matters, and the
suggested fix. Separate "errors in the audit" from "missed by the audit". Then: what you checked for each question and each hunt area, what you ran with
exit codes, and what you did not check. The last line is exactly `Verdict: clear` or `Verdict: not clear` (not clear if the audit states something false or
misses something the user would need to decide on).
