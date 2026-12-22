# Machine updates 03 · Independent review, round 3

Reviewed `3171c8c8..c950389c` on `ericlee4992/machine-03-cleaner-pages`.

## Findings

No outstanding findings. Both [round 2 findings](codex-review-03b.md) are resolved.

1. **P2 — Identical name and UUID, conflicting body parts.** `WorkoutTracker/Domain/MachineDraft.swift:75–95` now selects the lowest persistent ID for each exact name and UUID before building display options. This matches the machine-tap tie-breaker at lines 399–416 and preserves different names under one UUID. Both pages use the helper (`IdentifyEquipmentSheet.swift:189`, `NewMachineForm.swift:40`). The regression at `WorkoutTrackerTests/MachineDraftTests.swift:147–171` tests both insertion and fetch orders against the resolver used by a tap. It also checks that a second UUID remains independently selectable.
2. **P3 — Evidence and captures.** The ticket now identifies the selected tests, separates the two earlier routine-setup scans and describes the station captures accurately. I reconfirmed that each default-size pair is identical and that the AccessibilityL pairs show different positions. The round 2 captures and 64-test run belong to `d0d40ebb`. When recording the next UI run, update the older “final app code” label to distinguish the two revisions.

## Verification

WT-Redesign-2, iOS 27.3, Full plan with focused selections, `/tmp/wt-03-codex`, diagnostics collection disabled. Simulator preparation and `git diff --check 3171c8c8..HEAD` exited 0.

| Independent run | Result | Exit | Result bundle |
| --- | --- | --- | --- |
| build-for-testing | Succeeded | 0 | `/tmp/wt-machine-03c-codex-build.xcresult` |
| MachineDraftTests (28) and MachineRowTextTests (13) | 41/41 | 0 | `/tmp/wt-machine-03c-codex-unit.xcresult` |

I confirmed the new regression passed by name. Per the brief, I inspected the author’s results instead of rerunning UI tests. Under `/tmp/machine-updates/runs/`, `t03-fix2.xcresult` passed 43/43 (41 unit tests and two NewMachine UI tests covering existing-exercise reuse and identified scan answers), exit 0. `t03-unit3.xcresult` passed 1499/1499, exit 0. Neither bundle reported failures or skips.

- **Verified** — Independent build and 41 unit tests passed with zero skips. Both affected pages use the deterministic options.
- **Not verified** — The author’s full UI rerun on this revision is pending after review. Spoken VoiceOver, physical camera and live AI behavior remain unverified.
- **Known flaky** — None observed.

Verdict: clear
