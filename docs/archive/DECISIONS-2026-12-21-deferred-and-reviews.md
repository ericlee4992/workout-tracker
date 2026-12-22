# From DECISIONS, 2026-12-21: "Deferred / open" and "Reviews"

Moved out of [DECISIONS](../DECISIONS.md) word for word ([docs-review 03](../../work-record/docs-review/issues/03-corrections.md)). History, not current state: the open items
are in [deferred work](../../work-record/deferred-work.md), and the review files named here now sit in each feature's `reviews/` folder.

## Deferred / open

- Assisted-machine UX details beyond records direction (belt weight entry? bodyweight input?) — milestone 2
- ~~Export column layout / JSON schema versioning — milestone 3~~ **closed by D28–D32** (2026-08-11): the 27 CSV columns and JSON schema v1 are specified in `work-record/milestone-3-export/spec.md`
- Import / restore *from* our own JSON — the format is written to be re-importable, but reading it back is post-milestone-3
- Notification permission timing (on first completed set, not launch) — milestone 2
- Seeded catalog curation workflow — parallel content task
- Post-v1: iCloud sync, duration sets beyond the current cardio design, RPE/supersets, catalog dedup. Cardio implementation is authorized under reopened D15 (2026-09-18); completion and device acceptance remain tracked in its ticket. (~~drop sets~~ closed by D26; ~~Watch/HealthKit~~ **brought into scope by D41**, 2026-08-22)

## Reviews

- 2026-08-22 — Codex cross-review of milestone 7 (heart rate), **two rounds**:
  `work-record/milestone-7-heart-rate/codex-review.md` and `codex-review-2.md`. Round 1: 16 findings,
  verdict "do not merge or install" — four critical (a `.degraded` rest that never degraded and so
  silently doubled every rest; a watch target with Health usage strings but no entitlements, whose
  session could never open; a templated finish that left the sensor powered; and a backup that
  dropped the user's measured max, birth date and every heart-rate rest setting). Round 2 found
  three criticals and four highs, **nearly all regressions from round 1's own fixes** — including
  a regression test that had blessed the bug it was meant to catch, and the export dropping
  `zonesFromEstimatedMax` one field after the same defect class had just been fixed. All criticals
  fixed with a regression test each (`CodexReviewRegressionTests`). Still owed and recorded: the
  monitor is owned by the workout screen, so C1's minimise banks its vitals and ends the session
  rather than continuing it. **The lesson held again: budget for the round that reviews the fixes.**
- 2026-08-24 — **Barbell bar weight (D39–D40) review debt closed.** The feature had merged on
  2026-08-22 with T6 deliberately waived; that historical fact remains, but the independent review
  is now complete in `work-record/barbell-bar-weight/codex-review.md` and `codex-review-2.md`. The
  Spec axis found two critical, two high, and one medium; the Standards axis found one high and
  one judgement call in each of its first two passes. Fixed: equal-valued unit switches retaining
  stale plate text; preset changes able
  to recommit stale prefill; `addSet` mixing fields from different rows; guessed EZ/trap weights;
  undocumented all-complete picker behavior; missing persisted bar normalization; and parallel
  primitive bar fields in history transport. Three regressions failed against the old code before
  passing; a disk-backed reopen test proves normalization repair is persisted and idempotent.
  Final independent Standards and Spec reports both have zero findings. Complete unit suite: 451
  tests in 42 suites; affected UI classes: 4/4. Fixes are committed as `b817db4` and `4bbe3e8`, not
  yet installed, merged, or pushed.
- 2026-08-12 — Codex cross-review of exercise presets: `work-record/exercise-presets/codex-review.md`.
  Verdict "do not merge or install over the live store". Critical: the JSON export — the *backup* —
  carried no preset definitions, no ordering or ownership, and no machine defaults, so a restore
  would have come back with a half-erased list. High: two of the three previous-performance layers
  still mixed variations, and switching preset kept the previous one's prefilled numbers sitting in
  the row. All fixed, plus a store fixture written by the installed commit so migration is tested
  against the user's real data shape rather than asserted.
- 2026-08-11 — Codex cross-review of machine-label scanning, **two rounds**:
  `work-record/photo-machine-capture/codex-review.md` and `codex-review-2.md`. Round 1: four critical
  ways to preselect a wrong catalog UUID (an unlisted brand scoring 0.97 against another maker's
  same-named row; single-character identities like `4 Station`/`R-6`/`2:1` deleted by the
  tokenizer; subset and two-machine ties resolved by lexical order; one OCR word serving as
  evidence for two catalog words). Round 2 confirmed those closed but found the round-1 *fix* had
  recreated identity loss on the photo side (`T-Bar`, `D.Y.`, `CMJ-6600-S`, `Rack & A Half`), that
  substring junk rules called 73 shipped names furniture, that D33's "no other known manufacturer"
  clause was unimplemented, and that create-new did not lead for absent hardware. All fixed; the
  standing guard is a full-catalog invariant that reads every sampled row's own name back and
  requires it to recognise itself. **Lesson worth keeping: both rounds' worst defects were in the
  fix for the previous round.**
- 2026-08-11 — Codex cross-review of milestone 3 (export): `work-record/milestone-3-export/codex-review.md`. Verdict "do not merge yet"; three high findings, all real and all fixed on the branch: a **draft entry exported no equipment context** (its D23 snapshot does not exist yet, so the collector now reads live context for uncaptured entries); **D28 could drop a seeded model carrying a D27 user link**; and **`escaped` missed an embedded CRLF** because Swift reads the pair as one Character — the same grapheme trap that had already bitten the test parser. Also fixed: whole-second timestamp truncation (D31), `modelName` renamed `modelDisplayName` (the snapshot stores `manufacturer + model`), per-export temp staging with completion-driven cleanup, and a strict CSV test reader. D30/D31 amended above rather than quietly re-interpreted.
- 2026-08-08 — Independent Codex cross-review of SPEC + milestone-2 tickets: `work-record/milestone-2-core-loop/codex-review.md`. Produced D19–D25 and the milestone-2 ticket rewrite.
- 2026-08-10 — Codex pass 4 (`codex-review-4.md`), reviewing tickets 19–21. Verdict: do not install over the live phone. Fixed: ten duplicate catalog identities merged onto their older UUID (catalog version 4), a content-sensitive reconciler fast path replacing the row-count check, bodyweight ab/hyperextension benches split off the weighted machine exercises (D20), content-sensitive `CatalogModelIndex` invalidation, and D4 above. The generator now fails on near-duplicate identities, not just identical names.
- 2026-08-08 — Codex pass 2 (`codex-review-2.md`): 12/24 resolved, 12 partial; 3 new criticals (snapshot loadType + free-weight tag) folded into D19–D25 amendments and ticket edits. Known accepted risk: tickets 02/07/15 are deliberately larger than one session (executed with WIP commits) to avoid renumbering churn.
