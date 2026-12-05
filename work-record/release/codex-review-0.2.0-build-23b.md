# Stacked 0.2.0 (23) — independent release review, round 2

Reviewed `50e779bb..2567ffdf` on `ericlee4992/release-0.2.0-23`. The revised What to Test note fixes the catalog-scan finding. One wording issue remains.

1. **P3 — Matching exercise and model names display once.** `work-record/release/0.2.0-build-23.md:42` says a manually entered one-exercise machine shows the exercise above the model. A tester can type “Leg Press” for the exercise and “leg press” for the model. The form accepts those values, and Equipment displays a single “Leg Press” line. This is intentional in `WorkoutTracker/Domain/MachineDraft.swift:315` and covered by `WorkoutTrackerTests/MachineRowTextTests.swift:49`. Suggested edit for the user’s approval: replace “now shows the exercise above the model, like the catalog machines” with “now lists the exercise first”. This covers both the one-line and two-line displays.

## Resolved findings

- **Setup:** The release record accurately identifies the removed My Settings rows. Name and Default unit remain, along with Usually for eligible machines.
- **Repository tooling:** The added paragraph accounts for the after-upload hook, sync-check script, release workflow, Graft removal and reviewer configuration. These agree with the diff from build 22.

## Verification

The round changed three release records: the build-23 record, the round-one report and the round-two brief. The diff outside `work-record/release/` was empty. `git diff --check` and the release-record link check both exited 0.

No build or tests were rerun for this records-only change. I inspected the independent round-one result and log: build exit 0, Unit **1,436/1,436** passed, zero skips, exit 0, including `anExerciseNamedLikeItsModelIsNotRepeated`. Result bundle: `/tmp/wt-rel23-review.WS9yRA/unit.xcresult`. Gate S remains due before the phone installs build 23.

Verdict: not clear
