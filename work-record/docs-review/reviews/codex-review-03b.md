# Independent review of docs-review 03, round 2

Reviewed `05ca6aa4..ba523100` on `ericlee4992/docs-corrections`. The remote branch matches. Seven findings are closed. The eight files identified for privacy cleanup in round 1 are corrected, but the wider scan found residual data.

## Findings

1. **P2 — Real record details remain outside the archive.** `docs/DEVELOPMENT.md:393–394` still gives the actual phone-side repetition value from the rehearsal and the deliberately altered comparison value. I checked these against the previous version of `work-record/public-beta/issues/01-paid-team-testflight.md:386–394`. The guide retains the example the ticket now redacts. `work-record/milestone-9-history-and-summary/spec.md:80–81` and `work-record/codex-setup/reviews/claude-review.md:33–36` give a set count from the real-store reclassification. `work-record/ui-redesign/issues/18-sets-completion-ring.md:8` records a set tally explicitly taken from the user's phone. These are identifiable as real usage rather than fixtures, so the “none left” conclusion at `work-record/docs-review/issues/03-corrections.md:61` is too broad. Keep the evidence in words. The truncated copy lost a reps edit despite matching counts, the migration actually moved sets, and the ring showed partial progress despite all displayed sets being complete. Leave the archive and history unchanged.

2. **P3 — Clarify which phone commands require development signing.** `docs/DEVELOPMENT.md:417–425` introduces the entire command block as development-only. Lines 447–459 now correctly require trying the read-only copy on TestFlight first. At the block, distinguish the development restore procedure from the observed TestFlight read exception and point to the direct-copy instructions. Also make the successful process-query requirement at 404–408 explicit beside the pipeline at 419. Empty filtered output alone is possible after a failed query. Keep the no-delete, no-launch and failed-check stops.

## Round-one disposition

- **1 — Partial.** The full and truncated hardware ID and the earlier record fragments no longer match outside the archive. The public-beta prompt retains the single-copy context. Review 01 retains the verification result, 01b retains the contrast between unchanged counts and a changed row, and 01c still shows that the export comparison detected the lost edit. The cardio review preserves its device-assumption correction. I agree with retaining the Settings mock figures at `work-record/redesign-floodlight/issues/09-settings.md:113,135`. They are mock layout and copy examples. The reset scenario at `reference/store-api.md:308–316` supports that interpretation, though line 313 alone does not document both numbers. The nutrition rehearsal is identified as a design sample at `work-record/nutrition/issues/01-safety-copy.md:107`.
- **2 — Closed for the bridge instruction.** Read DEVELOPMENT 364–459 in order against public-beta 01 phase E. The guide now calls for a stable export, a successful process check, two captures, verification and a round trip. A successful direct copy and checks bypass the bridge. The exact installed build, no launch and stop conditions apply to the untested fallback. See finding 2 for the adjacent command note.
- **3 — Closed.** The archive command extracts under a fresh temporary directory. It no longer restores tracked documentation over the checkout. Counted 526 PNGs in the named tag.
- **4 — Closed.** Compared deferred-work 12, 42–46 and 56–57 and the beta 06, nutrition 08 and 11 edits to docs-review 02 lines 184–193. The five signed-in phone reports have no inferred use date or build. New Machine, template visibility, setup and proposal checks remain separate. Health permissions, replacement and deletion, Korean search and barcode, and Generate Goals stay open.
- **5 — Closed.** The printed globs, relative paths and displayed labels now include the subfolder. No stale equivalents found in current guides or tickets in my repeat search.
- **6 — Closed.** D19 and D23 at DECISIONS 27 and 31 distinguish D10 model correction, D47 marked retyping, D95 adoption from None during a running workout, and D51's automatic reclassification. They preserve the freeze rule and remove the misleading reopening count.
- **7 — Closed.** Tool-fixes 01 lines 15–17 explicitly exclude the export clock and require an export-clock-only comparison to pass. The precision ticket now requires untouched field-to-save regression cases.
- **8 — Closed.** STATE links the three open tickets, acknowledges archived IDs and identifies the comment-only server difference. The ticket's move record now distinguishes 675 identical renames and 14 link edits.

## Verification

- Git branch, status, remote-tip and diff inspection exited 0. `git diff --check`, `git diff --check 05ca6aa4..HEAD` and `git diff --check ffc939bb..HEAD` each exited 0.
- Independent Python link comparison of the Git trees exited 0. All 982 previously resolving relative link occurrences retained their targets and fragments. Six added, 988 total. No new missing file or current heading identified. Existing illustrative code and placeholder paths were excluded from findings.
- Independent privacy scans exited 0 over all 3,798 tracked paths outside `docs/archive/` at the reviewed tip, including byte searches for the prior device prefix and record fragments, text patterns and contextual inspection of counts and rehearsal evidence. No image rendering, OCR or database decoding. Archive tag inventory exited 0.
- `scripts/check-secrets.sh --all` and `python3 scripts/test-plans.py --check` exited 0.
- No builds, simulator, device, Apple account, backup access, live server, private configuration, deployment or desktop control. No files changed by this review except this report.

Verdict: not clear
