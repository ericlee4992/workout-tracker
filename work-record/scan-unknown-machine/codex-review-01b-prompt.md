# Codex review — scan-unknown-machine 01, round 2 (fix round)

Same rules, simulator, derived data and report format as `work-record/scan-unknown-machine/codex-review-01-prompt.md`.
Your previous report: `work-record/scan-unknown-machine/codex-review-01.md` (3 × P2, not clear).
Diff since the reviewed commit: **`05f8dc33..6db4b068`** (`git diff 05f8dc33 6db4b068`).

Each finding → its fix → its regression test (details in the ticket's "Codex round 1" section):

1. **Failed workout log left a pending entry.** `WorkoutTracker/Domain/WorkoutSession.swift` `addEntry(for:to:machine:freeWeightTag:save:)`
   now undoes exactly its own insertion on a failed save (unlinks and deletes the set and entry, no `rollback()`).
   Test: `WorkoutTrackerTests/MachineDraftTests.swift` `aFailedWorkoutLogLeavesNoEntryAndARetryAddsOne`. Check every
   other caller of `addEntry` is unaffected, and that deleting an inserted-unsaved entry/set leaves no inverse residue.
2. **Edits after a post-save failure ignored.** Design change: `onAdded` no longer throws. A failed workout log closes
   New Machine (and its scan) — the machine is saved — and `AddByMachineSheet` shows an alert after the sheets close
   ("… was saved, but … couldn’t be added to the workout. Tap the machine to add it."). The only remaining post-save
   failure (`MachineCreation.resolve` cannot find the saved machine) locks the answers on `NewMachineForm` and
   `ScanResultStep` (`locked`; fields, Scan Machine row, unit, Take another photo) with the command "Try Again" on the
   same machine; a scan in that state closes New Machine with it (`NewMachineForm`'s sheet `onDismiss`). Not
   UI-tested (needs an injected fetch failure) — judge whether the reasoning holds or a test seam is required.
3. **Catalog models with > 6 exercises.** `MachineDraft.exerciseCapacity`, `MachineDraft.from` (linked list whole, AI
   proposals ≤ 6), `canSave`/`canAddExercise`. Test: `aCatalogModelWithEightExercisesKeepsThemAllAndItsLink`.

Author runs: Unit plan 1433/1433, exit 0 (`build/unit3.xcresult`); NewMachineUITests + the two FloodlightScan tests
you ran — 12/12, exit 0 (`build/ui-b.xcresult`). Due from you: build + the affected unit tests (or the Unit plan); UI
reruns because the fix changed UI behaviour (NewMachineUITests at least). Report:
`work-record/scan-unknown-machine/codex-review-01b.md`, last line exactly `Verdict: clear` or `Verdict: not clear`.
