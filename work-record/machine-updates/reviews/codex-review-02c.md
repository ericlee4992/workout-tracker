# Machine updates 02 · Independent review, round 3

Reviewed `3a2ee3c8..9eae5a0d` on `ericlee4992/machine-02-fold-at-start` against the [round 2 report](codex-review-02b.md). App paths below are relative to `WorkoutTracker/`.

## Findings

1. **P1 — Rejecting an incompatible warmup leaves the working set ready to log.** `Domain/PreviousPerformance.swift:156–176`, `Domain/WorkoutSession.swift:793–797`, `Features/ActiveWorkout/LiveSetRow.swift:132–137,543–554`. Start with an untouched 50 kg × 10 working prefill and pick a 15 kg bar. Change the set to a warmup whose history is 10 kg × 12. The type changes without invalidating the inherited numbers. The new guard rejects 10 kg and returns without touching the old 50 × 10. PREVIOUS shows the warmup, but the row and Live Activity can still log 50 × 10 under the new type. Invalidate obsolete inherited values on a changed history selection, preserve the chosen bar and typed edits, and refresh the fields even when the replacement cannot be used. Test a lighter total and a mismatched unit starting with a populated draft. Assert empty inputs and no Done. The existing rejection test starts empty.

2. **P2 — Add Set can undo the selected bar before the first completion.** `Domain/CardFolds.swift:53–65`, `Domain/WorkoutSession.swift:738–763`, `Features/ActiveWorkout/ExerciseEntryCard.swift:304–311,638–641`. Choose 15 kg on the only open draft, then add a second set before logging either. Add Set copies the 15 kg bar, but the new set ID has no record of the choice. Its row can replace it with last time’s 20 kg bar. The first draft still drives the card’s 15 kg label. Propagate the explicit choice, including None, to the new ID when it inherits from that draft. Preserve the existing completed-set carry-forward rule. Test the second row against different historical bars through a fold and Done.

3. **P2 — Returning to equipment revives a stale bar choice.** `Domain/CardFolds.swift:54–69`, `Domain/WorkoutSession.swift:369–388`. Pick 15 kg on rack A, switch to B and back to A before logging. Each change clears the actual bar. The original marker still matches A, so the fill treats the now-nil bar as a deliberate No bar. With a historical 20 kg bar, the row ends up in total-weight mode despite neither choice being None. Invalidate affected markers after a successful equipment change, or restore the exact stored choice when returning. Keep markers on failure, no-op and same-equipment grip changes. Test A → B → A in the same workout. The existing test starts a different workout before checking A again.

4. **P2 — Looking at an unchanged field can still rewrite a precise weight.** `Features/ActiveWorkout/LiveSetRow.swift:438–453,525–528`, `Domain/WeightMath.swift:46–55`. The new guard takes the row’s lifetime edit flag. Edit reps on a 50.25 kg draft, then pick a 20 kg bar. The displayed per-side field rounds 15.125 to 15.13. Tap that field and leave it unchanged. The earlier reps edit makes `endsInCommit` true, so the total becomes 50.26 kg on blur. Keep lifetime edit protection for prefill, but use edits within the current field’s focus session for blur commits. Test an untouched rounded field after another edit, retyping the same text deliberately, and a fold while typing.

## Other checks

- The original preset and equal-number set-type examples now work. A field only inspected on a pristine row keeps its inherited status. The check and unit switch still commit directly. D100 and SPEC now explain that an edited set stays whole.
- The split uses each draft’s pre-split position, preserving in-plan nil slots and excluding bonus sets. I rechecked out-of-order completion, reordered continuations, manual duplicates, the cold reveal and refolding. The failed in-place save restores the old selection and drafts. The picker dismisses on success and shows the retry alert on failure. The ticket’s MachineDeletion evidence is corrected.
- The brief accepts a limit after process termination. A rebuilt row protects a prior bar only when its inherited numbers and unit still match. Qualify the unconditional bar guarantee in D100 and the ticket with that lifetime. The findings above occur within one app run and need no format change.
- Three Swift checks from stdin exited 0. They used the checkout’s folding and split-target logic, bar tracking, equipment change, Add Set, prefill, display and commit-decision functions with stand-in records, save and historical inputs. I reproduced the results above at the logic level and traced the UI callers separately.

## Evidence

WT-Redesign-2 on iOS 27.3, Full plan with focused selections, `/tmp/wt-machine-codex`, diagnostics collection disabled. Simulator preparation and `git diff --check 3a2ee3c8..HEAD` exited 0.

| Independent run | Result | Exit | Result bundle |
| --- | --- | --- | --- |
| build-for-testing | Succeeded | 0 | `/tmp/wt-machine-02c-codex-build.xcresult` |
| 17 unit suites covering folds, activity commands, prefill, logging, session, equipment, bars, presets, dumbbells, next set, supersets, templates, drift and export | 280/280 | 0 | `/tmp/wt-machine-02c-codex-unit.xcresult` |
| FoldCard (15), LivePrefill (2), Barbell (2) | 19/19 | 0 | `/tmp/wt-machine-02c-codex-ui.xcresult` |

I inspected the author’s bundles and logs under `/tmp/machine-updates/runs/`. `t02-unit3` passed 1489/1489 and `t02-ui3` passed 87/87 across all 12 listed classes, both exit 0. `t02-r3done1` passed 1/1 with a successful execution log and reported exit 0. The mutation `t02-mut3` passed 1/2 (exit 65). The new focus-only machine test failed as expected.

- **Verified** — Independent build, 280 unit tests and 19 UI tests passed with zero skips.
- **Not verified** — Physical phone, spoken VoiceOver, real storage failure, on-screen save alert and end-to-end UI reproduction of findings 1–4.
- **Known flaky** — Previously recorded Lock Screen and receipt tests. No flake observed in my selection.

Verdict: not clear
