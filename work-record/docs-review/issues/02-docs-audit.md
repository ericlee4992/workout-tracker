# 02 — Full documentation audit

Status: **done** — Codex clear (round 2), report seen and decided on by the user 2026-12-21. The only existing doc changed is STATE (the checkpoint); the fixes are [ticket 03](03-corrections.md)
Type: task (documentation audit; no app, server or doc edits)
Driver: Orca
Implementer: Claude (Opus 5.6); Reviewer: Codex (the cross-check the user asked for).
Worktree: `~/orca/workspaces/Health App/docs-audit`, branch `ericlee4992/docs-audit` off `main` `17f0755a`.
Report: [audit-2026-12-21](../audit-2026-12-21.md).

The brief came from the session in the home checkout, as a file in `/tmp` that is not kept; the sections down to
"A question the user asked" are its text.

## The user's request, in their words

> I want to do a full doc audit of our project. I want to see if everything is organized well, if there any stale
> docs, unnecessary docs that are taking place, misleading information, etc.

After seeing the map below they added:

> only the repo. make sure to do a codex cross check as well.

So: **the repository only** — not the agent memory folder, not the Obsidian vault, not the copies of the docs in the
other checkouts. **An independent Codex cross-check is required**, not optional.

## What to deliver

A findings report the user can decide from. **This ticket changes no existing doc**: no fixes, moves, renames or
deletions. Which docs go, merge or move is the user's decision; fixes follow as their own tickets after they choose.

1. Follow AGENTS.md's start steps (STATE, SPEC/DECISIONS where relevant, `docs/agents/tools-orca.md`).
2. Create the ticket `work-record/docs-review/issues/02-docs-audit.md` (`Driver: Orca`, Implementer: Claude, Reviewer:
   Codex), with the request above, the scope, and the map and leads from this brief.
3. Audit, at the depth set out under "Depth" below.
4. Write the report `work-record/docs-review/audit-2026-12-21.md`. One row per finding: an ID, path and line, the kind
   of problem (stale / misleading / contradicts another doc or the code / unnecessary / duplicated / badly placed /
   broken link / convention not written down), the evidence (what the doc says against what the code, Git or another
   doc says), a proposed action, and whether it is a routine correction or the user's decision. Lead with a short
   plain-language summary and the list of decisions the user has to make. Say what was not checked.
5. Run the Codex cross-check through the `review-round` skill (one visible Codex session, per tools-orca). Its brief
   must ask for two things: check every finding against the files, and **look independently for what the audit
   missed** — give it the repository and the report, and ask it to hunt in the places the audit only sampled. A
   review that only confirms the list is not the cross-check the user asked for. Rounds until `Verdict: clear`.
6. Checkpoint (commit, push the branch, STATE and ticket handoff in this worktree), then report to the user and wait
   for their decisions. Do not merge to `main` before the user has seen the report.

Verification is the docs-only kind (AGENTS.md → Test scope): link and consistency checks, claims checked against the
code and Git. No build or test run is needed; if you decide one is, ask the user first.

Working with the user: they are new to git and Apple signing terms — plain words, and explain what a state means for
their files. Status updates carry a done / in progress / left board. They must not have to relay Codex's result: watch
the report file.

## Depth

1,145 Markdown files do not fit one read. Three tiers:

- **Read in full and check against the code and Git:** `AGENTS.md`, `CLAUDE.md`, `CONTEXT.md`, `README.md`,
  `docs/STATE.md`, `docs/SPEC.md`, `docs/DECISIONS.md`, `docs/DEVELOPMENT.md`, everything in `docs/agents/` and
  `docs/adr/`, `docs/archive/README.md`, `docs/catalog-sources/README.md`, `work-record/deferred-work.md`,
  `server/README.md`, the project's own skills (`review-round`, `testflight-release`), `.claude/settings.json`,
  `.gitignore`'s comments, and the doc comments at the top of the scripts the docs name.
- **Check by structure, script and sampling:** `work-record/` — every ticket's `Status:` line against its evidence
  (script the scan, then read the doubtful ones), naming, broken relative links and anchors across the whole repo,
  files nothing links to, folders that do not follow the convention, size. Sample tickets from each period for claims
  that say more than the code does. The vendored skills: which ones this project can use at all.
- **Index only:** `docs/archive/` snapshots are history and keep their text; check that the index describes them
  correctly and that nothing current points into them as if they were current.

## What the last docs pass left unchecked

`work-record/docs-review/issues/01-docs-match-the-app.md` (done 2026-12-20) rewrote STATE and brought SPEC, README and
the tooling guides to the code. It states it did **not** re-check DECISIONS' older entries (D1–D51 and the "Deferred /
open" and "Reviews" sections), nor old tickets' `Driver:` lines and terminal IDs (left as history). Start where it
stopped; do not assume the files it did touch are now free of faults either.

## The map (measured on `17f0755a`)

- Markdown files in Git: 1,145 — `work-record/` 1,022, the two skills folders 81, `docs/` 36, root 4, `server/` 1,
  `.impeccable/` 1.
- `work-record/`: 3,459 files, 949 MB on disk; 2,331 PNG. `redesign-floodlight` 522 MB / 1,287 files,
  `machine-updates` 73 MB, `public-beta` 55 MB, `nutrition` 45 MB, `ui-redesign` 45 MB. The Markdown: 382 review
  reports, 324 review prompts, 194 tickets (+9 in `milestone-2-core-loop/issues-v1-superseded/`), 17 `spec.md`, 14
  release records, about 80 others. 38 folders plus `deferred-work.md`.
- `docs/`: STATE 9 KB / 102 lines; SPEC 44 KB; DECISIONS 153 KB (tables D1–D54 and T1–T8, "Deferred / open" and
  "Reviews" lists, then 20 dated sections up to D105); DEVELOPMENT 43 KB; `agents/` 7 files; `adr/` 2 files (both
  cardio, 2026-09-18); `archive/` 17 STATE snapshots + 1 CLAUDE + index (14 snapshots are from 2026-09-17 to 09-24);
  `catalog-sources/` 4 files, 159 KB, 2026-08-10; `readme/` 9 PNGs.
- Skills: 40. 35 vendored from `mattpocock/skills` have their files in `.agents/skills/` with links from
  `.claude/skills/`; five have their files in `.claude/skills/` with links the other way (`review-round`,
  `testflight-release`, `ios-design`, `swiftui-pro`, `swiftdata-pro`). `skills-lock.json` records sources and hashes.
- The documented layout of a feature folder: `docs/agents/issue-tracker.md` (spec.md, `issues/NN-slug.md`) and
  `review-round`'s table (`codex-review-NN-prompt.md`, `codex-review-NN.md`, then `NNb`, `NNc`…).

## Leads — noticed while mapping, none verified

1. README's Layout row says `.agents/skills/` links to `.claude/skills/`; true for 5 of 40.
2. Vendored skills that look unusable in an iOS/Swift project (`migrate-to-shoehorn`, `setup-ts-deep-modules`,
   `scaffold-exercises`, `setup-pre-commit`, `teach`, `writing-beats` and others); STATE notes 10 copies that differ
   from the `mattpocock-skills` plugin's.
3. `ios-design` is still shipped though AGENTS.md calls it outdated and says never to cite it.
4. `issue-tracker.md`'s wayfinder section describes `map.md`; no folder has one.
5. `triage-labels.md` keeps its template line ("Edit the right-hand column…"); `domain.md` describes a multi-context
   layout this repository does not have.
6. `CONTEXT.md` (five cardio terms) and `docs/adr/` stopped in September while decisions kept going to DECISIONS.
7. DECISIONS mixes decision tables, an August "Reviews" narrative, and a "Deferred / open" list that may overlap
   `deferred-work.md`.
8. The archive holds 14 near-identical September snapshots.
9. Naming drift: `screenshots/` in older folders, `captures/` in newer; 17 of 38 folders have a `spec.md`; about a
   dozen review-file naming variants (`codex-review-n3b`, `-s2`, `-01-app-c`, plain `codex-review.md`,
   `claude-review-2.md`).
10. Leftovers: `.gitignore` rules for the removed `llm_reader.py` experiment; DEVELOPMENT's section for Graft (removed
    2026-12-04); `.impeccable/` with one critique; `work-record/docs-review/run-review.sh` and its 2026-08-29 files.
11. Code comments cite reviews as "codex-review-04 #1" with no feature folder — about 870 lines in about 290 source,
    test, server and script files. Many folders have a `codex-review-04.md`, so the citation alone does not say which.
12. `docs/DEVELOPMENT.md` and `server/README.md` name tickets and procedures; check each named script, flag and path
    still exists.

## A question the user asked, to carry into the report as a decision

> for work-record folder, each feature folder contains all the review md files. would you say it could be better to
> combine them to one summary file for each (prompt, and review)?

The home session's answer, with what it measured: **no to a summary; a `reviews/` subfolder in each feature folder
is the better way to get the tidier listing.** The numbers: 285 Markdown links point at review reports (218 from
tickets) and 18 at prompts; about 870 code-comment lines cite a review by file name and finding number, 1 cites a
prompt; `review-round` and `release-cross-check` write and read one file per round; the tickets already carry a
per-round summary (checked in machine-updates 04 and milestone-9 01–02); all review Markdown is 3.3 MB of 949 MB, so
it frees no meaningful space, and Git keeps deleted files in history anyway. A subfolder keeps every file name, so
the code citations still resolve by name; the ~300 links and `review-round`'s path table would need a scripted
update. Prompts (324 files, 0.8 MB, almost never cited) are the part that could be dropped or folded if the user
wants fewer files. Verify these numbers, have Codex look at the recommendation, and put the options in the report.
The user has not decided.

## Progress

- [x] Brief copied here
- [x] Tier 1: the main docs read in full and checked against code and Git
- [x] Tier 2: `work-record/` and vendored skills by script and sampling
- [x] Tier 3: the archive's index
- [x] Report written
- [x] Codex cross-check to `Verdict: clear`
- [x] STATE and handoff; reported to the user (no merge before they have seen it)

### Evidence (round 1, 2026-12-21)

- **Verified:** `counts.py` and `ticket_symbols.py` exit 0; relative links outside `docs/archive/` all resolve; `check-secrets.sh --all` clean;
  `test-plans.py --check` and `generate_seed_catalog.py --check` exit 0; only new files under `work-record/docs-review/` in `17f0755a..HEAD`.
- **Not verified:** the report's own "Not checked" list. No build or test run (docs-only).
- **Known flaky:** none (nothing run that can flake).

### Codex reviewer

Orca terminal `term_a1066df6-7bde-4181-9f3b-fbf54e33272b` in this worktree (started 2026-12-21; the older Codex session is in
`release-0.2.0-24`, another worktree). Round 1: [brief](../reviews/codex-review-02-prompt.md), sent at `788fa2b0`.

### Codex round 1 — not clear (22 findings: 10 errors in the audit, 12 misses)

[Report](../reviews/codex-review-02.md). Each was checked against the files before it was accepted; all were. The audit was corrected, not the audited
documents.

| Codex | Change to the audit |
|---|---|
| 1 addresses, team ID | B2, B3 rewritten: one address, published on purpose; the team ID is public configuration. Decision 2 now asks about the contact itself |
| 2 backup method | New A11, first of its kind to correct |
| 3 weight rounding | A7: the live bar case and weights with more than two decimals added |
| 4 decision pointers | A2: D6 and D59 dropped, limits stated for each pair |
| 5 skills | A5 cut to the two that clearly do not fit; A6 optional, with the references; the "10 copies" claim withdrawn; D10 keeps the wayfinder section |
| 6, 7 review files | Move cost recounted (682 files, 246 in, 17 out); prompts kept; older tickets without summaries named |
| 8 C5, C13 | C5 is the user's decision 9; C13 needs a fresh check before removal |
| 9 deletions as "routine" | `run-review.sh` and the Graft section are decision 8; E2 is images only, with sizes |
| 10 scope | `counts.py` reads the audited commit; "Not checked" and "Checked" corrected |
| 11–22 misses | F1–F11, B4, and D9, D10 extended |

- **Verified (round 2):** `counts.py` exit 0 on `17f0755a`; its numbers match the report; relative links in the new files resolve; `git diff --check` clean;
  `check-secrets.sh --all` clean; still only new files under `work-record/docs-review/`.
- **Not verified:** the report's "Not checked" list. **Known flaky:** none.

### Codex round 2 — clear (five P3)

[Report](../reviews/codex-review-02b.md), [brief](../reviews/codex-review-02b-prompt.md). All five P3 were applied after the verdict, as Codex suggested, and were not reviewed again:
ticket totals (20; 26 sampled), "the two test commands" in A1, what evidence closes decision 9's checks, the conditions in F6 and F7,
and the matching comment in `server/src/env.ts` added to F8. Also added after the verdict: the Cloudflare account ID in B3 (`server/README.md:206`).

## The user's decisions (2026-12-21)

"go with your rec. for 3 lets put them under the subfolder. and for 9 they all worked."

1. Hardware ID out of STATE and the three tickets; totals no longer recorded. Archive and history left. 2. Contact address kept.
3. Review files go in a `reviews/` subfolder per feature folder; no merging, prompts kept. 4. Remove `setup-pre-commit` and `scaffold-exercises`.
5. Remove the 526 reference images, after a tag. 6. DECISIONS: review stories to the archive, open items to `deferred-work.md`.
7. DECISIONS is the one place for decisions. 8. Delete `run-review.sh`; Graft section to one line. 10. README length stays.
9. **Confirmed working on the phone while signed in** (the user's word, no date or build given): online food search, a new barcode, a food
scan, a machine scan, Ask AI for Templates. Apple Health was asked about separately and is **still unchecked**.

## Handoff

Work continues in [ticket 03](03-corrections.md). The weight bug (A7) and the two tools (F1, F3) get tickets of their own.
