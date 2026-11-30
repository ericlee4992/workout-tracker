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
        folds.setFolded(true, entryID: entry, in: workout)
        folds.setFolded(true, entryID: second, in: workout)
        #expect(folds.isFolded(entry, in: workout) && folds.isFolded(second, in: workout))
        #expect(!folds.isFolded(entry, in: other), "not another workout's")
        folds.setFolded(false, entryID: entry, in: workout)
        #expect(!folds.isFolded(entry, in: workout) && folds.isFolded(second, in: workout), "only that card unfolds")

        // Another workout starts folding: the first workout's folds do not carry over.
        folds.setFolded(true, entryID: entry, in: other)
        #expect(folds.isFolded(entry, in: other))
        #expect(!folds.isFolded(second, in: workout) && !folds.isFolded(second, in: other))
    }

    @Test func endingAWorkoutForgetsItsFoldsButNotAnotherWorkouts() {
        var folds = CardFolds()
        let workout = UUID(), other = UUID(), entry = UUID()
        folds.setFolded(true, entryID: entry, in: workout)
        folds.end(other)
        #expect(folds.isFolded(entry, in: workout), "another workout ending changes nothing")
        folds.end(workout)
        #expect(!folds.isFolded(entry, in: workout) && folds == CardFolds())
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
        let onItsOwnLastSet = folds.noteCompleted(rig.pressSets[1])
        #expect(onItsOwnLastSet.isEmpty, "its own last set (the warm-up counts as a set): it stays open")
        #expect(!folds.isFolded(rig.press.id, in: rig.workout.id))

        let rowSet = try #require(WorkoutSession.orderedSets(of: rig.row).first)
        rowSet.completedAt = .now
        try rig.context.save()
        let movedOn = folds.noteCompleted(rowSet)
        #expect(movedOn.map(\.id) == [rig.press.id], "a set in another exercise: the finished card folds")
        #expect(folds.isFolded(rig.press.id, in: rig.workout.id))
        #expect(!folds.isFolded(rig.row.id, in: rig.workout.id), "the card just logged in stays open, finished or not")
    }

    @Test func anUnfinishedCardNeverFoldsItself() throws {
        let rig = try rig()
        var folds = CardFolds()
        let rowSet = try #require(WorkoutSession.orderedSets(of: rig.row).first)
        rowSet.completedAt = .now
        try rig.context.save()
        let folded = folds.noteCompleted(rowSet)
        #expect(folded.isEmpty, "the chest press still has an open set")
        #expect(!folds.isFolded(rig.press.id, in: rig.workout.id) && !folds.isFolded(rig.row.id, in: rig.workout.id))
    }

    @Test func aCardTheUserReopenedStaysOpenUntilItIsFinishedAgain() throws {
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
        let first = folds.noteCompleted(rowSet)
        #expect(first.map(\.id) == [rig.press.id])

        folds.setFolded(false, entryID: rig.press.id, in: rig.workout.id)
        rowSecond.completedAt = .now
        try rig.context.save()
        let afterReopen = folds.noteCompleted(rowSecond)
        #expect(afterReopen.isEmpty && !folds.isFolded(rig.press.id, in: rig.workout.id), "reopened by the user: left open")

        // A set added to the reopened card makes it unfinished; finished again, it folds on the next set elsewhere.
        let added = SetRecord(order: 2, reps: 8, weightValue: 50, entry: rig.press)
        rig.context.insert(added)
        added.completedAt = .now
        try rig.context.save()
        let onItsOwn = folds.noteCompleted(added)
        #expect(onItsOwn.isEmpty, "logged in the card itself")
        rowThird.completedAt = .now
        try rig.context.save()
        let again = folds.noteCompleted(rowThird)
        #expect(again.map(\.id) == [rig.press.id], "finished again, and the user moved on again")
    }

    @Test func aFinishedCardTheUserFoldedIsNotReportedAgain() throws {
        let rig = try rig()
        var folds = CardFolds()
        rig.pressSets[1].completedAt = .now
        try rig.context.save()
        folds.setFolded(true, entryID: rig.press.id, in: rig.workout.id)
        let rowSet = try #require(WorkoutSession.orderedSets(of: rig.row).first)
        rowSet.completedAt = .now
        try rig.context.save()
        let folded = folds.noteCompleted(rowSet)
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
        let folded = folds.noteCompleted(rowSet)
        #expect(folded.isEmpty, "its exercise is gone (saved delete: not live)")
        #expect(folds == CardFolds())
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
    private func rig() throws -> Rig {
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
