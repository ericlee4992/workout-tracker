import Foundation
import SwiftData
import Testing
@testable import WorkoutTracker

/// Live-workout 05 (D94): folding an exercise card — the folded card's summary, the auto-fold rule (a finished card
/// folds when a set is logged in another exercise), and the folds
/// kept on the workout's runtime (one workout's, never another's).
@MainActor
struct CardFoldsTests {

    // MARK: The folded card's summary

    @Test func theSummarySaysDoneProgressOrTheSetCount() {
        #expect(FoldedCardSummary(completed: 3, total: 3, holdsNext: false).text == "Done · 3 sets")
        #expect(FoldedCardSummary(completed: 1, total: 1, holdsNext: false).text == "Done · 1 set")
        #expect(FoldedCardSummary(completed: 1, total: 3, holdsNext: true).text == "1 of 3 sets")
        #expect(FoldedCardSummary(completed: 0, total: 3, holdsNext: false).text == "3 sets")
        #expect(FoldedCardSummary(completed: 0, total: 1, holdsNext: false).text == "1 set")
        #expect(FoldedCardSummary(completed: 0, total: 0, holdsNext: false).text == "No sets")
        #expect(!FoldedCardSummary(completed: 0, total: 0, holdsNext: false).isDone, "no sets is not done")
    }

    @Test func voiceOverHearsFoldedThenTheSameFacts() {
        #expect(FoldedCardSummary(completed: 3, total: 3, holdsNext: false).spoken == "Folded, Done, 3 sets")
        #expect(FoldedCardSummary(completed: 1, total: 3, holdsNext: true).spoken == "Folded, Next, 1 of 3 sets done")
        #expect(FoldedCardSummary(completed: 1, total: 3, holdsNext: false).spoken == "Folded, 1 of 3 sets done")
        #expect(FoldedCardSummary(completed: 0, total: 2, holdsNext: true).spoken == "Folded, Next, 2 sets")
        #expect(FoldedCardSummary(completed: 0, total: 0, holdsNext: false).spoken == "Folded, No sets")
    }

    @Test func theSummaryCountsTheEntrysOwnSetsAndFindsTheNextSetOnlyInThem() throws {
        let rig = try rig()
        let next = try #require(WorkoutSession.nextSet(in: rig.workout))
        #expect(next.id == rig.pressSets[1].id)
        #expect(FoldedCardSummary(entry: rig.press, nextSetID: next.id)
                == FoldedCardSummary(completed: 1, total: 2, holdsNext: true))
        #expect(FoldedCardSummary(entry: rig.row, nextSetID: next.id)
                == FoldedCardSummary(completed: 0, total: 1, holdsNext: false), "the next set is another card's")
        #expect(FoldedCardSummary(entry: rig.row, nextSetID: nil)
                == FoldedCardSummary(completed: 0, total: 1, holdsNext: false))
    }

    // MARK: Folding

    @Test func aFoldBelongsToItsWorkout() {
        var folds = CardFolds()
        let workout = UUID(), other = UUID(), entry = UUID(), second = UUID()
        #expect(!folds.isFolded(entry, in: workout))
        folds.setFolded(true, entryID: entry, in: workout, isFinished: false)
        folds.setFolded(true, entryID: second, in: workout, isFinished: false)
        #expect(folds.isFolded(entry, in: workout) && folds.isFolded(second, in: workout))
        #expect(!folds.isFolded(entry, in: other), "not another workout's")
        folds.setFolded(false, entryID: entry, in: workout, isFinished: false)
        #expect(!folds.isFolded(entry, in: workout) && folds.isFolded(second, in: workout), "only that card unfolds")

        // Another workout starts folding: the first workout's folds do not carry over.
        folds.setFolded(true, entryID: entry, in: other, isFinished: false)
        #expect(folds.isFolded(entry, in: other))
        #expect(!folds.isFolded(second, in: workout) && !folds.isFolded(second, in: other))
    }

    /// codex-review-02 #5: the runtime ends before a finish is saved, and the finish can fail: the workout is still
    /// running and comes back with its folds and its edited drafts, not opened afresh. Another workout replaces them.
    @Test func endingTheRuntimeKeepsTheFoldsForAFinishThatFails() async throws {
        let (rig, entries) = try started([2, 2, 2])
        let coordinator = WorkoutHeartRateCoordinator()
        let cleared = try #require(WorkoutSession.orderedSets(of: entries[2]).first)
        coordinator.cardFolds.begin(rig.workout)
        coordinator.cardFolds.setFolded(false, entry: entries[2], in: rig.workout.id)
        coordinator.cardFolds.noteEdited(cleared, [.weight], in: rig.workout.id)
        let monitor = coordinator.monitor(for: rig.workout, maxHeartRate: nil)
        #expect(coordinator.monitor === monitor)
        coordinator.end(rig.workout)
        #expect(coordinator.monitor == nil, "the runtime is torn down")
        await coordinator.settled() // its last save, while the store is still here
        // The finish failed: the workout has no `finishedAt`, and the screen is shown again.
        coordinator.cardFolds.begin(rig.workout)
        #expect(open(entries, coordinator.cardFolds, rig) == [0, 2])
        #expect(coordinator.cardFolds.wasEdited(cleared, in: rig.workout.id), "a cleared field is not filled again")

        let (next, nextEntries) = try started([1, 1])
        coordinator.cardFolds.begin(next.workout)
        #expect(open(nextEntries, coordinator.cardFolds, next) == [0])
        #expect(!coordinator.cardFolds.wasEdited(cleared, in: rig.workout.id) && !coordinator.cardFolds.isFolded(entries[1].id, in: rig.workout.id))
    }

    // MARK: Auto-fold

    @Test func aCardIsFinishedOnlyWhenItHasSetsAndAllAreDone() {
        #expect(CardFolds.isFinished(setsCompleted: [true, true, true]))
        #expect(CardFolds.isFinished(setsCompleted: [true]))
        #expect(!CardFolds.isFinished(setsCompleted: [true, false, true]))
        #expect(!CardFolds.isFinished(setsCompleted: []), "no sets: nothing was finished")
    }

    /// The user's case for the rule: an exercise added mid-workout has one set, and logging it must not fold the card.
    @Test func finishingACardDoesNotFoldItUntilASetIsLoggedInAnotherExercise() throws {
        let rig = try rig()
        var folds = CardFolds()
        rig.pressSets[1].completedAt = .now
        try rig.context.save()
        let onItsOwnLastSet = folds.noteCompleted(rig.pressSets[1]).folded
        #expect(onItsOwnLastSet.isEmpty, "its own last set (the warm-up counts as a set): it stays open")
        #expect(!folds.isFolded(rig.press.id, in: rig.workout.id))

        let rowSet = try #require(WorkoutSession.orderedSets(of: rig.row).first)
        rowSet.completedAt = .now
        try rig.context.save()
        let movedOn = folds.noteCompleted(rowSet).folded
        #expect(movedOn.map(\.id) == [rig.press.id], "a set in another exercise: the finished card folds")
        #expect(folds.isFolded(rig.press.id, in: rig.workout.id))
        #expect(!folds.isFolded(rig.row.id, in: rig.workout.id), "the card just logged in stays open, finished or not")
    }

    @Test func anUnfinishedCardNeverFoldsItself() throws {
        let rig = try rig()
        var folds = CardFolds()
        folds.begin(rig.workout) // the screen's opening folds (D100): the chest press open, the row folded
        let rowSet = try #require(WorkoutSession.orderedSets(of: rig.row).first)
        rowSet.completedAt = .now
        try rig.context.save()
        let folded = folds.noteCompleted(rowSet).folded
        #expect(folded.isEmpty, "the chest press still has an open set")
        #expect(!folds.isFolded(rig.press.id, in: rig.workout.id) && !folds.isFolded(rig.row.id, in: rig.workout.id))
    }

    @Test func aCardTheUserReopenedStaysOpenUntilASetIsLoggedInItAgain() throws {
        let rig = try rig()
        var folds = CardFolds()
        rig.pressSets[1].completedAt = .now
        let rowSet = try #require(WorkoutSession.orderedSets(of: rig.row).first)
        let rowSecond = SetRecord(order: 1, reps: 10, weightValue: 40, entry: rig.row)
        let rowThird = SetRecord(order: 2, reps: 10, weightValue: 40, entry: rig.row)
        rig.context.insert(rowSecond)
        rig.context.insert(rowThird)
        rowSet.completedAt = .now
        try rig.context.save()
        let first = folds.noteCompleted(rowSet).folded
        #expect(first.map(\.id) == [rig.press.id])

        folds.setFolded(false, entry: rig.press, in: rig.workout.id)
        rowSecond.completedAt = .now
        try rig.context.save()
        let afterReopen = folds.noteCompleted(rowSecond).folded
        #expect(afterReopen.isEmpty && !folds.isFolded(rig.press.id, in: rig.workout.id), "reopened by the user: left open")

        // A set added to the reopened card and logged there: the user worked in it again, so it folds when they move on.
        let added = SetRecord(order: 2, reps: 8, weightValue: 50, entry: rig.press)
        rig.context.insert(added)
        added.completedAt = .now
        try rig.context.save()
        let onItsOwn = folds.noteCompleted(added).folded
        #expect(onItsOwn.isEmpty, "logged in the card itself")
        rowThird.completedAt = .now
        try rig.context.save()
        let again = folds.noteCompleted(rowThird).folded
        #expect(again.map(\.id) == [rig.press.id], "finished again, and the user moved on again")
    }

    /// codex-review-05 #2: a draft added to a reopened card and deleted unlogged must not cost the card its
    /// "reopened" protection — whether or not a set was logged elsewhere while the draft was there.
    @Test(arguments: [true, false])
    func anUnloggedDraftAddedAndDeletedLeavesAReopenedCardOpen(loggedElsewhereMeanwhile: Bool) throws {
        let rig = try rig()
        var folds = CardFolds()
        rig.pressSets[1].completedAt = .now
        let rowSets = [try #require(WorkoutSession.orderedSets(of: rig.row).first),
                       SetRecord(order: 1, reps: 10, weightValue: 40, entry: rig.row),
                       SetRecord(order: 2, reps: 10, weightValue: 40, entry: rig.row)]
        rig.context.insert(rowSets[1])
        rig.context.insert(rowSets[2])
        rowSets[0].completedAt = .now
        try rig.context.save()
        let first = folds.noteCompleted(rowSets[0]).folded
        #expect(first.map(\.id) == [rig.press.id])
        folds.setFolded(false, entry: rig.press, in: rig.workout.id)

        let draft = SetRecord(order: 2, reps: 8, weightValue: 50, entry: rig.press)
        rig.context.insert(draft)
        try rig.context.save()
        if loggedElsewhereMeanwhile {
            rowSets[1].completedAt = .now
            try rig.context.save()
            let meanwhile = folds.noteCompleted(rowSets[1]).folded
            #expect(meanwhile.isEmpty)
        }
        try WorkoutSession(context: rig.context).deleteSet(draft)
        rowSets[2].completedAt = .now
        try rig.context.save()
        let after = folds.noteCompleted(rowSets[2]).folded
        #expect(after.isEmpty, "nothing more was logged in the reopened card")
        #expect(!folds.isFolded(rig.press.id, in: rig.workout.id))
    }

    /// codex-review-05b #2: reopening a card that still has an open set grants no protection. Once its last draft is
    /// deleted it is finished, and a set logged elsewhere folds it.
    @Test func aCardReopenedWhileUnfinishedFoldsOnceItIsFinishedAndTheUserMovesOn() throws {
        let rig = try rig()
        var folds = CardFolds()
        folds.setFolded(true, entry: rig.press, in: rig.workout.id)
        folds.setFolded(false, entry: rig.press, in: rig.workout.id) // the warm-up done, set 1 still a draft
        try WorkoutSession(context: rig.context).deleteSet(rig.pressSets[1])
        let rowSet = try #require(WorkoutSession.orderedSets(of: rig.row).first)
        rowSet.completedAt = .now
        try rig.context.save()
        let folded = folds.noteCompleted(rowSet).folded
        #expect(folded.map(\.id) == [rig.press.id], "finished now, and never reopened as a finished card")
    }

    /// codex-review-05c: a card the auto-fold already dealt with keeps no exemption once the user reopens it while it
    /// is unfinished. `reopenedFinishedFirst`: the reviewer's first sequence (reopened finished, a draft added, folded
    /// and reopened by hand); otherwise the draft arrives while the card is still folded (the bar picker adds one),
    /// so its first reopen is already unfinished.
    @Test(arguments: [true, false])
    func anEarlierAutoFoldDoesNotExemptACardReopenedWhileUnfinished(reopenedFinishedFirst: Bool) throws {
        let rig = try rig()
        var folds = CardFolds()
        rig.pressSets[1].completedAt = .now
        let rowSets = [try #require(WorkoutSession.orderedSets(of: rig.row).first),
                       SetRecord(order: 1, reps: 10, weightValue: 40, entry: rig.row)]
        rig.context.insert(rowSets[1])
        rowSets[0].completedAt = .now
        try rig.context.save()
        let first = folds.noteCompleted(rowSets[0]).folded
        #expect(first.map(\.id) == [rig.press.id], "auto-folded")

        if reopenedFinishedFirst { folds.setFolded(false, entry: rig.press, in: rig.workout.id) }
        let draft = SetRecord(order: 2, reps: 8, weightValue: 50, entry: rig.press)
        rig.context.insert(draft)
        try rig.context.save()
        if reopenedFinishedFirst { folds.setFolded(true, entry: rig.press, in: rig.workout.id) }
        folds.setFolded(false, entry: rig.press, in: rig.workout.id) // reopened with the draft open

        try WorkoutSession(context: rig.context).deleteSet(draft)
        rowSets[1].completedAt = .now
        try rig.context.save()
        let after = folds.noteCompleted(rowSets[1]).folded
        #expect(after.map(\.id) == [rig.press.id], "finished again and not reopened as a finished card: it folds")
    }

    // MARK: Edited drafts (codex-review-05 #1)

    @Test func anEditedDraftIsRememberedForItsWorkoutOnly() throws {
        let rig = try rig()
        var folds = CardFolds()
        let workout = UUID(), other = UUID(), set = rig.pressSets[1]
        #expect(!folds.wasEdited(set, in: workout))
        folds.noteEdited(set, [.weight], in: workout)
        #expect(folds.wasEdited(set, in: workout) && !folds.wasEdited(set, in: other))
        #expect(!folds.wasEdited(rig.pressSets[0], in: workout))
        folds.noteEdited(rig.pressSets[0], [.weight], in: other)
        #expect(!folds.wasEdited(set, in: workout), "another workout took over")
    }

    /// The store cannot tell a cleared draft from an untouched one, so the prefill must be told it was edited.
    @Test func aClearedDraftIsNotPrefilledAgainOnceItIsKnownEdited() throws {
        let rig = try rig()
        let session = WorkoutSession(context: rig.context)
        let draft = try #require(WorkoutSession.orderedSets(of: rig.row).first)
        try session.commitWeight("", for: draft)
        try session.commitReps("", for: draft)
        #expect(draft.weightValue == nil && draft.reps == nil && !PerformanceHistory.holdsTypedValues(draft))
        let last = PreviousSetValue(id: UUID(), order: 0, type: .working, reps: 10, weightValue: 40, weightUnit: .kg,
                                    normalizedKg: 40, barWeight: nil, completedAt: .now.addingTimeInterval(-86_400))
        let history = PerformanceHistory(context: rig.context)
        let asEdited = try history.applyPrefill(last, to: draft, isDirty: true)
        #expect(!asEdited && draft.weightValue == nil && draft.reps == nil, "edited: it stays cleared")
        let asRebuilt = try history.applyPrefill(last, to: draft, isDirty: false)
        #expect(asRebuilt && draft.reps == 10, "a rebuilt row that forgot the edit would refill it")
    }

    // MARK: A failed save (codex-review-05 #3)

    /// codex-review-05b #1: an edit pending in the context before the check is the user's. If saving it fails, the
    /// check fails without a rollback, and the edit is still there to be saved on a retry.
    @Test func aCheckDoesNotDiscardAnEditThatWasPendingBeforeIt() throws {
        struct SaveFailed: Error {}
        let rig = try rig()
        rig.workout.notes = "pending edit"
        #expect(rig.context.hasChanges)
        var failing = WorkoutSession(context: rig.context)
        failing.persist = { _ in throw SaveFailed() }
        let draft = rig.pressSets[1]
        let outcome = LiveSetRow.toggleCompletion(of: draft, typedWeight: "45", typedReps: "8", session: failing)
        guard case .failed = outcome else { Issue.record("expected a failure, got \(outcome)"); return }
        #expect(rig.workout.notes == "pending edit" && rig.context.hasChanges, "not rolled back")
        #expect(draft.completedAt == nil)

        let retry = LiveSetRow.toggleCompletion(of: draft, typedWeight: "45", typedReps: "8",
                                                session: WorkoutSession(context: rig.context))
        guard case .changed(true) = retry else { Issue.record("expected a completion, got \(retry)"); return }
        #expect(rig.workout.notes == "pending edit" && !rig.context.hasChanges, "saved with the retry")
    }

    @Test func aCheckWhoseSaveFailsReportsNoCompletionAndLeavesTheSetOpen() throws {
        struct SaveFailed: Error {}
        let rig = try rig()
        var failing = WorkoutSession(context: rig.context)
        failing.persist = { _ in throw SaveFailed() }
        let draft = rig.pressSets[1]
        let outcome = LiveSetRow.toggleCompletion(of: draft, typedWeight: "45", typedReps: "8", session: failing)
        guard case .failed = outcome else { Issue.record("expected a failure, got \(outcome)"); return }
        #expect(draft.completedAt == nil, "the stamp is rolled back: nothing is drawn or folded as logged")
        #expect(rig.press.snapshotCapturedAt == nil, "and so is the snapshot it took")

        let saved = LiveSetRow.toggleCompletion(of: draft, typedWeight: "45", typedReps: "8",
                                                session: WorkoutSession(context: rig.context))
        guard case .changed(true) = saved else { Issue.record("expected a completion, got \(saved)"); return }
        #expect(draft.completedAt != nil)

        // Un-checking with a failing save: still completed, and no change is reported.
        let undo = LiveSetRow.toggleCompletion(of: draft, typedWeight: "45", typedReps: "8", session: failing)
        guard case .failed = undo else { Issue.record("expected a failure, got \(undo)"); return }
        #expect(draft.completedAt != nil)
    }

    @Test func aFinishedCardTheUserFoldedIsNotReportedAgain() throws {
        let rig = try rig()
        var folds = CardFolds()
        rig.pressSets[1].completedAt = .now
        try rig.context.save()
        folds.setFolded(true, entry: rig.press, in: rig.workout.id)
        let rowSet = try #require(WorkoutSession.orderedSets(of: rig.row).first)
        rowSet.completedAt = .now
        try rig.context.save()
        let folded = folds.noteCompleted(rowSet).folded
        #expect(folded.isEmpty, "already folded: nothing new to announce")
        #expect(folds.isFolded(rig.press.id, in: rig.workout.id))
    }

    @Test func aDeletedSetOrEntryFoldsNothing() throws {
        let rig = try rig()
        var folds = CardFolds()
        rig.pressSets[1].completedAt = .now
        let rowSet = try #require(WorkoutSession.orderedSets(of: rig.row).first)
        rowSet.completedAt = .now
        try rig.context.save()
        try WorkoutSession(context: rig.context).deleteEntry(rig.row)
        let folded = folds.noteCompleted(rowSet).folded
        #expect(folded.isEmpty, "its exercise is gone (saved delete: not live)")
        #expect(folds == CardFolds())
    }

    // MARK: Opening folded, and the next card (machine updates 02, D100)

    /// A started plan: each exercise's set count, with targets (a template's) or none (added by hand). Every set is an
    /// empty draft. `superset`: the indices that share a group.
    private func started(_ sets: [Int], planned: Bool = true, superset: [Int] = []) throws -> (Rig, [ExerciseEntry]) {
        let base = try rig(empty: true)
        let group = UUID()
        var entries: [ExerciseEntry] = []
        for (order, count) in sets.enumerated() {
            let entry = add("Exercise \(order)", order: order, sets: count, planned: planned, to: base)
            if superset.contains(order) { entry.supersetGroupID = group }
            entries.append(entry)
        }
        try base.context.save()
        return (base, entries)
    }

    @discardableResult
    private func add(_ name: String, order: Int, sets: Int, planned: Bool, to rig: Rig) -> ExerciseEntry {
        let exercise = Exercise(name: name)
        rig.context.insert(exercise)
        let entry = ExerciseEntry(order: order, workout: rig.workout, exercise: exercise, snapshotExerciseID: exercise.id,
                                  snapshotLoadType: .weighted, snapshotExerciseName: name)
        entry.plannedRepsBySet = planned ? Array(repeating: 10, count: sets) : []
        rig.context.insert(entry)
        for index in 0..<sets { rig.context.insert(SetRecord(order: index, entry: entry)) }
        return entry
    }

    /// Logs the entry's next open set; `step` orders the logged sets in time.
    @discardableResult
    private func log(_ entry: ExerciseEntry, at step: Int, _ folds: inout CardFolds) throws -> CardFolds.Moves {
        let set = try #require(WorkoutSession.orderedSets(of: entry).first { $0.completedAt == nil })
        let start = try #require(entry.workout?.startedAt)
        set.weightValue = 50
        set.reps = 8
        set.completedAt = start.addingTimeInterval(Double(step + 1) * 10)
        try entry.modelContext?.save()
        return folds.noteCompleted(set)
    }

    /// The indices of the open cards.
    private func open(_ entries: [ExerciseEntry], _ folds: CardFolds, _ rig: Rig) -> [Int] {
        entries.indices.filter { !folds.isFolded(entries[$0].id, in: rig.workout.id) }
    }

    @Test func aPlannedStartOpensTheFirstCardAndFoldsTheRest() throws {
        let (rig, entries) = try started([3, 3, 3])
        var folds = CardFolds()
        folds.begin(rig.workout)
        #expect(open(entries, folds, rig) == [0])
        #expect(folds.revealEntryID == nil, "a start shows the top of the list")
    }

    @Test func oneExerciseOrNoneIsNeverFolded() throws {
        let (one, entries) = try started([3])
        var folds = CardFolds()
        folds.begin(one.workout)
        #expect(open(entries, folds, one) == [0])
        let (none, _) = try started([])
        var empty = CardFolds()
        empty.begin(none.workout)
        #expect(empty.foldedEntryIDs.isEmpty && empty.revealEntryID == nil)
    }

    /// Minimise and resume call `begin` again; so does an empty workout that has since been given exercises.
    @Test func theOpeningFoldsAreMadeOnceAndAddedExercisesOpen() throws {
        let (rig, entries) = try started([2, 2])
        var folds = CardFolds()
        folds.begin(rig.workout)
        folds.setFolded(false, entry: entries[1], in: rig.workout.id)
        let added = add("Added", order: 2, sets: 1, planned: false, to: rig)
        try rig.context.save()
        #expect(open(entries + [added], folds, rig) == [0, 1, 2], "an added exercise opens, the others stay as they are")
        folds.begin(rig.workout)
        #expect(open(entries + [added], folds, rig) == [0, 1, 2], "resumed: nothing folds under the user")

        let (scratch, _) = try started([])
        var scratchFolds = CardFolds()
        scratchFolds.begin(scratch.workout)
        let two = [add("A", order: 0, sets: 1, planned: false, to: scratch), add("B", order: 1, sets: 1, planned: false, to: scratch)]
        try scratch.context.save()
        scratchFolds.begin(scratch.workout)
        #expect(open(two, scratchFolds, scratch) == [0, 1])
    }

    @Test func aWorkoutReopenedAfterTheAppClosedOpensTheCardWithTheNextSet() throws {
        let (rig, entries) = try started([2, 2, 2])
        var before = CardFolds()
        for step in 0..<3 { try log(entries[step / 2], at: step, &before) }
        var folds = CardFolds() // a new launch
        folds.begin(rig.workout)
        #expect(open(entries, folds, rig) == [1], "one of two done in the second: it holds the next set")
        #expect(folds.revealEntryID == entries[1].id)
        folds.revealed(entries[0].id)
        #expect(folds.revealEntryID == entries[1].id, "only the card shown is cleared")
        folds.revealed(entries[1].id)
        folds.begin(rig.workout)
        #expect(folds.revealEntryID == nil, "shown once, not at every resume")
    }

    @Test func aWorkoutWithNothingLeftToDoOpensTheCardLastLoggedIn() throws {
        let (rig, entries) = try started([1, 1, 1])
        var before = CardFolds()
        for (step, index) in [0, 2, 1].enumerated() { try log(entries[index], at: step, &before) }
        var folds = CardFolds()
        folds.begin(rig.workout)
        #expect(open(entries, folds, rig) == [1])
    }

    @Test func aFinishedWorkoutFoldsNothing() throws {
        let (rig, _) = try started([2, 2])
        rig.workout.finishedAt = .now
        var folds = CardFolds()
        folds.begin(rig.workout)
        #expect(folds == CardFolds())
    }

    @Test func finishingAPlannedCardOpensTheNextAndKeepsTheFinishedOneOpen() throws {
        let (rig, entries) = try started([2, 2, 2])
        var folds = CardFolds()
        folds.begin(rig.workout)
        let first = try log(entries[0], at: 0, &folds)
        #expect(first == CardFolds.Moves() && open(entries, folds, rig) == [0], "one set left: nothing moves")
        let last = try log(entries[0], at: 1, &folds)
        #expect(last.opened.map(\.id) == [entries[1].id] && last.folded.isEmpty)
        #expect(open(entries, folds, rig) == [0, 1], "the card just logged in does not fold under the finger")
        #expect(folds.revealEntryID == entries[1].id)
        let next = try log(entries[1], at: 2, &folds)
        #expect(next.folded.map(\.id) == [entries[0].id] && next.opened.isEmpty)
        #expect(open(entries, folds, rig) == [1])
    }

    /// The last card done, an earlier one skipped: its turn comes last, also when the user folded it ("not now").
    @Test func theTurnOpensACardTheUserFolded() throws {
        let (rig, entries) = try started([1, 1, 1])
        var folds = CardFolds()
        folds.begin(rig.workout)
        folds.setFolded(true, entry: entries[0], in: rig.workout.id)
        folds.setFolded(false, entry: entries[1], in: rig.workout.id)
        let second = try log(entries[1], at: 0, &folds)
        #expect(second.opened.map(\.id) == [entries[2].id], "the following card first: the skipped one stays folded")
        #expect(folds.isFolded(entries[0].id, in: rig.workout.id))
        let third = try log(entries[2], at: 1, &folds)
        #expect(third.opened.map(\.id) == [entries[0].id] && folds.revealEntryID == entries[0].id)
    }

    @Test func aCardTheUserOpenedStaysOpen() throws {
        let (rig, entries) = try started([1, 1, 2])
        var folds = CardFolds()
        folds.begin(rig.workout)
        folds.setFolded(false, entry: entries[2], in: rig.workout.id)
        try log(entries[0], at: 0, &folds)
        #expect(open(entries, folds, rig) == [0, 1, 2])
        try log(entries[1], at: 1, &folds)
        #expect(open(entries, folds, rig) == [1, 2])
    }

    @Test func theLastCardFinishedOpensNothing() throws {
        let (rig, entries) = try started([1, 1])
        var folds = CardFolds()
        folds.begin(rig.workout)
        try log(entries[0], at: 0, &folds)
        folds.revealed(entries[1].id)
        let last = try log(entries[1], at: 1, &folds)
        #expect(last.opened.isEmpty && folds.revealEntryID == nil)
    }

    @Test func anExerciseAddedByHandMovesNobodyOn() throws {
        let (rig, entries) = try started([2, 2])
        var folds = CardFolds()
        folds.begin(rig.workout)
        let added = add("Added", order: 2, sets: 1, planned: false, to: rig)
        try rig.context.save()
        let moves = try log(added, at: 0, &folds)
        #expect(moves.opened.isEmpty && folds.revealEntryID == nil, "Add Set stays in reach")
        #expect(open(entries + [added], folds, rig) == [0, 2])
    }

    @Test func aSetBeyondThePlanDoesNotScrollAwayOnceTheNextCardIsOpen() throws {
        let (rig, entries) = try started([1, 1])
        var folds = CardFolds()
        folds.begin(rig.workout)
        try log(entries[0], at: 0, &folds)
        folds.revealed(entries[1].id)
        rig.context.insert(SetRecord(order: 1, entry: entries[0]))
        try rig.context.save()
        let bonus = try log(entries[0], at: 1, &folds)
        #expect(bonus == CardFolds.Moves() && folds.revealEntryID == nil)
        #expect(open(entries, folds, rig) == [0, 1])
    }

    @Test func aSetAddedBeforeThePlanIsDoneStillMovesOnAtTheEnd() throws {
        let (rig, entries) = try started([1, 1])
        var folds = CardFolds()
        folds.begin(rig.workout)
        rig.context.insert(SetRecord(order: 1, entry: entries[0]))
        try rig.context.save()
        let planned = try log(entries[0], at: 0, &folds)
        #expect(planned.opened.isEmpty, "the added set is still open")
        let last = try log(entries[0], at: 1, &folds)
        #expect(last.opened.map(\.id) == [entries[1].id] && folds.revealEntryID == entries[1].id)
    }

    /// Changing the preset after a logged set continues the exercise, and the rest of its plan, in a new card.
    @Test func aPlannedExerciseSplitMidwayStillMovesOn() throws {
        let (rig, entries) = try started([2, 1])
        var folds = CardFolds()
        folds.begin(rig.workout)
        try log(entries[0], at: 0, &folds)
        let preset = ExercisePreset(name: "Wide", exercise: entries[0].exercise)
        rig.context.insert(preset)
        // `log` stamps the set without the snapshot the row's check takes (D23); the snapshot is what makes it split.
        entries[0].snapshotCapturedAt = .now
        try rig.context.save()
        let split = try WorkoutSession(context: rig.context).choosePreset(preset, for: entries[0])
        #expect(split.id != entries[0].id && split.plannedRepsBySet == [10], "the rest of the plan")
        #expect(!folds.isFolded(split.id, in: rig.workout.id), "the new card is open")
        let last = try log(split, at: 1, &folds)
        #expect(last.opened.map(\.id) == [entries[1].id] && last.folded.map(\.id) == [entries[0].id])
    }

    @Test func aSupersetOpensTogetherAndMovesOnTogether() throws {
        let (rig, entries) = try started([2, 1, 1, 1, 1], superset: [0, 1])
        let second = UUID()
        entries[2].supersetGroupID = second
        entries[3].supersetGroupID = second
        try rig.context.save()
        var folds = CardFolds()
        folds.begin(rig.workout)
        #expect(open(entries, folds, rig) == [0, 1])
        try log(entries[0], at: 0, &folds)
        try log(entries[1], at: 1, &folds)
        #expect(open(entries, folds, rig) == [0, 1], "the first still has a set")
        let last = try log(entries[0], at: 2, &folds)
        #expect(last.opened.map(\.id) == [entries[2].id, entries[3].id], "the next superset opens together")
        #expect(folds.revealEntryID == entries[2].id)
    }

    /// Cards joined into a superset during the workout: the partner was folded, and the next set is in it.
    @Test func aFoldedPartnerOpensWhenTheSupersetReachesIt() throws {
        let (rig, entries) = try started([2, 2, 2], planned: false)
        var folds = CardFolds()
        folds.begin(rig.workout)
        Supersets.group([entries[0], entries[1]])
        try rig.context.save()
        let moves = try log(entries[0], at: 0, &folds)
        #expect(moves.opened.map(\.id) == [entries[1].id] && folds.revealEntryID == entries[1].id)
        #expect(open(entries, folds, rig) == [0, 1])
    }

    /// Done on the Lock Screen after the app was closed: no screen has begun the folds.
    @Test func aSetLoggedBeforeAnyScreenMakesTheOpeningFolds() throws {
        let (rig, entries) = try started([2, 1, 1])
        var cold = CardFolds()
        try log(entries[0], at: 0, &cold)
        #expect(open(entries, cold, rig) == [0])
        try log(entries[0], at: 1, &cold)
        #expect(open(entries, cold, rig) == [0, 1])
        cold.begin(rig.workout)
        #expect(open(entries, cold, rig) == [0, 1] && cold.revealEntryID == entries[1].id, "the screen keeps them")
    }

    /// The Lock Screen's Done logs the next set wherever it is: exercises added by hand, the app reopened, so the
    /// second card is folded and the first one's last set moves nobody on.
    @Test func aSetLoggedInAFoldedCardOpensIt() throws {
        let (rig, entries) = try started([1, 2, 1], planned: false)
        var folds = CardFolds()
        folds.begin(rig.workout)
        try log(entries[0], at: 0, &folds)
        #expect(open(entries, folds, rig) == [0])
        let moves = try log(entries[1], at: 1, &folds)
        #expect(moves.opened.map(\.id) == [entries[1].id] && moves.folded.map(\.id) == [entries[0].id])
        #expect(open(entries, folds, rig) == [1] && folds.revealEntryID == entries[1].id)
    }

    /// codex-review-02 #6: cold, the only open card can be far down the list, and the first screen makes no folds.
    @Test func aSetLoggedBeforeAnyScreenLeavesItsCardToBeScrolledTo() throws {
        let (rig, entries) = try started([1, 1, 2])
        var before = CardFolds()
        try log(entries[0], at: 0, &before)
        try log(entries[1], at: 1, &before)
        var cold = CardFolds()
        try log(entries[2], at: 2, &cold)
        #expect(open(entries, cold, rig) == [2] && cold.revealEntryID == entries[2].id)
        cold.begin(rig.workout)
        #expect(cold.revealEntryID == entries[2].id, "the first screen scrolls to it")
        cold.revealed(entries[2].id)
        cold.begin(rig.workout)
        #expect(cold.revealEntryID == nil, "once")
    }

    /// codex-review-02 #7: the user folds the card again before the list has scrolled to it.
    @Test func foldingTheOpenedCardCancelsItsScroll() throws {
        let (rig, entries) = try started([1, 1, 1])
        var folds = CardFolds()
        folds.begin(rig.workout)
        try log(entries[0], at: 0, &folds)
        #expect(folds.revealEntryID == entries[1].id)
        folds.setFolded(true, entry: entries[2], in: rig.workout.id)
        #expect(folds.revealEntryID == entries[1].id, "another card's fold changes nothing")
        folds.setFolded(true, entry: entries[1], in: rig.workout.id)
        #expect(folds.revealEntryID == nil)
        folds.setFolded(false, entry: entries[1], in: rig.workout.id)
        try log(entries[1], at: 1, &folds)
        #expect(folds.revealEntryID == entries[2].id, "a later card's turn still scrolls")
    }

    /// codex-review-02 #3: the same exercise added by hand after the planned one is its own exercise, not its rest.
    @Test func aPlannedExerciseAddedAgainByHandMovesNobodyOn() throws {
        let (rig, entries) = try started([2, 1])
        var folds = CardFolds()
        folds.begin(rig.workout)
        folds.setFolded(true, entry: entries[0], in: rig.workout.id)
        let exercise = try #require(entries[1].exercise)
        let again = try WorkoutSession(context: rig.context).addEntry(for: exercise, to: rig.workout)
        let moves = try log(again, at: 0, &folds)
        #expect(moves.opened.isEmpty && folds.revealEntryID == nil)
    }

    /// codex-review-02 #3: the continuation is dragged away from the card it came from, or that card is deleted.
    @Test(arguments: [true, false])
    func aContinuationKeepsItsPlanWhereverItIs(sourceDeleted: Bool) throws {
        let (rig, entries) = try started([3, 2, 1])
        var folds = CardFolds()
        folds.begin(rig.workout)
        try log(entries[0], at: 0, &folds)
        let preset = ExercisePreset(name: "Wide", exercise: entries[0].exercise)
        rig.context.insert(preset)
        entries[0].snapshotCapturedAt = .now
        entries[0].plannedRepsBySet = [10, 8, nil]
        try rig.context.save()
        let session = WorkoutSession(context: rig.context)
        let rest = try session.choosePreset(preset, for: entries[0])
        #expect(rest.plannedRepsBySet == [8, nil] && entries[0].plannedRepsBySet == [10, 8, nil], "the old card keeps its plan")
        try session.moveEntries(of: rig.workout, fromOffsets: [1], toOffset: 3) // first, second, rest, third
        if sourceDeleted { try session.deleteEntry(entries[0]) }
        try log(rest, at: 1, &folds)
        let last = try log(rest, at: 2, &folds)
        #expect(last.opened.map(\.id) == [entries[2].id], "the card with the next set")
    }

    /// codex-review-02b #3: sets can be logged out of order, and each draft takes its own target, not the ones left over.
    @Test func aSplitKeepsEachDraftsOwnTarget() throws {
        let (rig, entries) = try started([4, 1])
        entries[0].plannedRepsBySet = [10, 8, nil, 5]
        let session = WorkoutSession(context: rig.context)
        func log(_ entry: ExerciseEntry, index: Int) throws {
            let set = WorkoutSession.orderedSets(of: entry)[index]
            set.weightValue = 50
            set.reps = 8
            set.completedAt = .now
            entry.snapshotCapturedAt = .now
            try rig.context.save()
        }
        let grips = ["Wide", "Close"].map { ExercisePreset(name: $0, exercise: entries[0].exercise) }
        grips.forEach(rig.context.insert)
        try log(entries[0], index: 1)
        let second = try session.choosePreset(grips[0], for: entries[0])
        #expect(second.plannedRepsBySet == [10, nil, 5])
        try log(second, index: 0)
        let third = try session.choosePreset(grips[1], for: second)
        #expect(third.plannedRepsBySet == [nil, 5], "a second split, too")
        #expect(entries[0].plannedRepsBySet == [10, 8, nil, 5] && second.plannedRepsBySet == [10, nil, 5])
        // A set deleted: the places left count, as on the card.
        try session.deleteSet(WorkoutSession.orderedSets(of: third)[0])
        try log(third, index: 0)
        let left = WorkoutSession.orderedSets(of: third)
        #expect(left.count == 1 && left.allSatisfy { $0.completedAt != nil })
        let fourth = try session.choosePreset(grips[0], for: third)
        #expect(fourth.id != third.id)
        #expect(fourth.plannedRepsBySet == [])
    }

    /// codex-review-02b #3: a set beyond the plan stays beyond it when it moves to another grip.
    @Test func aBonusSetMovedToAnotherGripDoesNotScrollAway() throws {
        let (rig, entries) = try started([1, 1])
        var folds = CardFolds()
        folds.begin(rig.workout)
        try log(entries[0], at: 0, &folds)
        folds.revealed(entries[1].id)
        rig.context.insert(SetRecord(order: 1, entry: entries[0]))
        let preset = ExercisePreset(name: "Wide", exercise: entries[0].exercise)
        rig.context.insert(preset)
        entries[0].snapshotCapturedAt = .now
        try rig.context.save()
        let moved = try WorkoutSession(context: rig.context).choosePreset(preset, for: entries[0])
        #expect(moved.plannedRepsBySet.isEmpty)
        try log(moved, at: 1, &folds)
        #expect(folds.revealEntryID == nil, "Add Set stays in reach")
    }

    /// codex-review-02b #1: a picked bar is remembered for the equipment it was picked on, in its own workout.
    @Test func aPickedBarIsRememberedForItsEquipment() throws {
        let (rig, entries) = try started([2, 1])
        let sets = WorkoutSession.orderedSets(of: entries[0])
        entries[0].freeWeightTag = .barbell
        sets[0].completedAt = .now
        try rig.context.save()
        var folds = CardFolds()
        folds.noteBarChosen(for: entries[0], in: rig.workout.id)
        #expect(folds.choseBar(sets[1], in: rig.workout.id) && !folds.choseBar(sets[0], in: rig.workout.id), "open sets only")
        #expect(!folds.choseBar(sets[1], in: UUID()))
        entries[0].freeWeightTag = .smith
        #expect(!folds.choseBar(sets[1], in: rig.workout.id), "other equipment, other bar")
        let (next, _) = try started([1])
        folds.begin(next.workout)
        entries[0].freeWeightTag = .barbell
        #expect(!folds.choseBar(sets[1], in: rig.workout.id), "another workout took over")
    }

    /// codex-review-02c #3: to another machine and back, which takes the bar away each time. No bar was never the pick, so last
    /// time's bar may come back; a pick of no bar is still one. A grip change keeps the pick.
    @Test func comingBackToAMachineDoesNotMakeNoBarThePick() throws {
        let (rig, entries) = try started([1, 1])
        let entry = entries[0], set = try #require(WorkoutSession.orderedSets(of: entry).first), id = rig.workout.id
        let session = WorkoutSession(context: rig.context)
        try session.chooseEquipment(for: entry, machine: nil, freeWeightTag: .barbell)
        var folds = CardFolds()
        try session.chooseBar(weight: 15, unit: set.weightUnit, for: entry)
        folds.noteBarChosen(for: entry, in: id)
        let preset = ExercisePreset(name: "Wide", exercise: entry.exercise)
        rig.context.insert(preset)
        try session.choosePreset(preset, for: entry)
        #expect(folds.choseBar(set, in: id), "another grip, the same bar")
        try session.chooseEquipment(for: entry, machine: nil, freeWeightTag: .smith)
        #expect(!folds.choseBar(set, in: id))
        try session.chooseEquipment(for: entry, machine: nil, freeWeightTag: .barbell)
        #expect(set.barWeightValue == nil && !folds.choseBar(set, in: id))

        try session.clearBar(for: entry)
        folds.noteBarChosen(for: entry, in: id)
        #expect(folds.choseBar(set, in: id), "picked: no bar")
    }

    @Test func aSwitchToTheDumbbellExerciseKeepsThePlan() throws {
        let (rig, entries) = try started([2, 1])
        let pair = DumbbellCounterparts.pairs[0]
        let bench = Exercise(id: pair.source, name: "Bench Press"), dumbbell = Exercise(id: pair.target, name: pair.targetName)
        rig.context.insert(bench)
        rig.context.insert(dumbbell)
        entries[0].exercise = bench
        var folds = CardFolds()
        folds.begin(rig.workout)
        try log(entries[0], at: 0, &folds)
        entries[0].snapshotCapturedAt = .now
        try rig.context.save()
        let moved = try #require(try WorkoutSession(context: rig.context).switchToDumbbellCounterpart(of: entries[0]))
        #expect(moved.exercise?.id == pair.target && moved.plannedRepsBySet == [10])
        let last = try log(moved, at: 1, &folds)
        #expect(last.opened.map(\.id) == [entries[1].id])
    }

    /// Every planned set done, then another grip for a set more: that set is beyond the plan.
    @Test func aContinuationBegunAfterThePlanIsDoneHasNone() throws {
        let (rig, entries) = try started([1, 1])
        var folds = CardFolds()
        folds.begin(rig.workout)
        try log(entries[0], at: 0, &folds)
        let preset = ExercisePreset(name: "Wide", exercise: entries[0].exercise)
        rig.context.insert(preset)
        entries[0].snapshotCapturedAt = .now
        try rig.context.save()
        let more = try WorkoutSession(context: rig.context).choosePreset(preset, for: entries[0])
        #expect(more.plannedRepsBySet.isEmpty)
    }

    /// A card whose rows never appeared has none of last time's values; the same rules fill them without a row.
    @Test func lastTimesValuesFillACardWithoutItsRows() throws {
        let (rig, entries) = try started([1, 3])
        let past = Workout(startedAt: .now.addingTimeInterval(-90_000), finishedAt: .now.addingTimeInterval(-86_400))
        rig.context.insert(past)
        let exercise = try #require(entries[1].exercise)
        let old = ExerciseEntry(order: 0, workout: past, exercise: exercise, snapshotCapturedAt: past.startedAt,
                                snapshotExerciseID: exercise.id, snapshotLoadType: .weighted, snapshotExerciseName: exercise.name)
        rig.context.insert(old)
        for index in 0..<3 {
            rig.context.insert(SetRecord(order: index, reps: 10 - index, weightValue: 60, normalizedKg: 60,
                                         completedAt: past.startedAt.addingTimeInterval(Double(index)), entry: old))
        }
        let drafts = WorkoutSession.orderedSets(of: entries[1])
        try WorkoutSession(context: rig.context).commitReps("5", for: drafts[1]) // typed
        let cleared = drafts[2].id
        try PerformanceHistory(context: rig.context).prefillDrafts(of: entries[1], isDirty: { $0.id == cleared })
        #expect(drafts[0].weightValue == 60 && drafts[0].reps == 10 && drafts[0].prefilledAt != nil)
        #expect(drafts[1].weightValue == nil && drafts[1].reps == 5, "typed: kept")
        #expect(drafts[2].weightValue == nil && drafts[2].reps == nil, "cleared: kept")
    }

    // MARK: Rig

    private struct Rig {
        let container: ModelContainer
        @MainActor var context: ModelContext { container.mainContext }
        let workout: Workout
        let press: ExerciseEntry
        let row: ExerciseEntry
        let pressSets: [SetRecord]
    }

    /// Chest Press: the warm-up done, set 1 drafted; Seated Row: one drafted set.
    private func rig(empty: Bool = false) throws -> Rig {
        let schema = WorkoutTrackerStore.schema
        let container = try ModelContainer(for: schema, configurations: [ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)])
        let context = container.mainContext
        let workout = Workout(startedAt: .now.addingTimeInterval(-600))
        context.insert(workout)
        func entry(_ name: String, order: Int) -> ExerciseEntry {
            let exercise = Exercise(name: name)
            context.insert(exercise)
            let entry = ExerciseEntry(order: order, workout: workout, exercise: exercise, snapshotExerciseID: exercise.id,
                                      snapshotLoadType: .weighted, snapshotExerciseName: name)
            context.insert(entry)
            return entry
        }
        if empty {
            try context.save()
            // Unused by the tests that ask for an empty workout, and never inserted.
            let none = ExerciseEntry(order: 0, snapshotExerciseID: UUID(), snapshotLoadType: .weighted, snapshotExerciseName: "")
            return Rig(container: container, workout: workout, press: none, row: none, pressSets: [])
        }
        let press = entry("Chest Press", order: 0)
        let row = entry("Seated Row", order: 1)
        let sets = [
            SetRecord(order: 0, type: .warmup, reps: 12, weightValue: 20, completedAt: .now.addingTimeInterval(-300), entry: press),
            SetRecord(order: 1, reps: 8, weightValue: 45, entry: press),
        ]
        sets.forEach(context.insert)
        context.insert(SetRecord(order: 0, reps: 10, weightValue: 40, entry: row))
        try context.save()
        return Rig(container: container, workout: workout, press: press, row: row, pressSets: sets)
    }
}
