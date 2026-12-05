# Codex review — scan-unknown-machine 02, round 3 (fix round)

Same rules, simulator, derived-data path and report format as `work-record/scan-unknown-machine/codex-review-02-prompt.md`.
Your round-2 report: `work-record/scan-unknown-machine/codex-review-02b.md`.

**Diff since the reviewed commit: `c434fe6f..HEAD`** — `Domain/MachineDraft.swift` (`ExerciseByID.preferred`),
`Features/Gyms/GymDetailView.swift` (`resolvedExercises` for rows, groups and the section filter),
`WorkoutTrackerTests/MachineRowTextTests.swift` (new test), the ticket.

1. P2 unstable tie → native `PersistentIdentifier` comparison. Please rerun your ten-launch probe.
2. P2 gym grouping → `resolvedExercises` everywhere on that screen; rerun your hosted Body area test.

Author's evidence: the ticket's "Codex round 2" section (Unit 1436/1436 `/tmp/wt-mro-t3.xcresult`; FloodlightGyms +
GymsFlows 16/16 `/tmp/wt-mro-ui14.xcresult`).

**Runs due:** build; `MachineRowTextTests` (or the Unit plan); your probes for 1–2. UI: GymDetailView's grouping code
changed but not its look or test code — inspect the author's UI result unless you judge a rerun needed.

Write `work-record/scan-unknown-machine/codex-review-02c.md`, last line exactly `Verdict: clear` or `Verdict: not clear`.
