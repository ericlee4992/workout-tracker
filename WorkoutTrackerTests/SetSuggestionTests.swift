import Foundation
import SwiftData
import Testing
@testable import WorkoutTracker

/// Gym logging 02: which numbers of a draft set are suggestions (grey), what typing, deleting and logging do to them.
struct SetSuggestionTests {
    private struct Rig {
        let context: ModelContext
        let session: WorkoutSession
        let entry: ExerciseEntry
        let set: SetRecord
        let lastTime: PreviousSetValue
    }

    /// Bench Press at 55 lb × 10 last time, offered in the first set of today's workout.
    private func makeRig(lastTime weight: Double = 55, bar: Double? = nil) throws -> Rig {
        let schema = WorkoutTrackerStore.schema
        let context = ModelContext(try ModelContainer(
            for: schema, configurations: [ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)]))
        let exercise = Exercise(name: "Bench Press", loadType: .weighted)
        context.insert(exercise)
        let session = WorkoutSession(context: context)
        let workout = try session.startWorkout(at: nil, on: Date(timeIntervalSince1970: 100))
        let entry = try session.addEntry(for: exercise, to: workout, freeWeightTag: .barbell)
        let set = try #require(WorkoutSession.orderedSets(of: entry).first)
        let last = PreviousSetValue(
            id: UUID(), order: 0, type: .working, reps: 10, weightValue: weight, weightUnit: .lb,
            normalizedKg: WeightMath.normalizedKg(value: weight, unit: .lb),
            barWeight: bar.flatMap { BarWeight(value: $0, unit: .lb) }, completedAt: Date(timeIntervalSince1970: 1))
        #expect(try PerformanceHistory(context: context).applyPrefill(last, to: set, isDirty: false))
        return Rig(context: context, session: session, entry: entry, set: set, lastTime: last)
    }

    private func candidates(_ rig: Rig, for set: SetRecord? = nil) -> [SetSuggestion] {
        SetSuggestion.candidates(for: set ?? rig.set, lastTime: rig.lastTime)
    }

    private func suggested(_ rig: Rig, own: Set<SetBox> = []) -> Set<SetBox> {
        SetSuggestion.boxes(of: rig.set, own: own, candidates: candidates(rig))
    }

    // MARK: Which boxes are grey

    @Test func lastTimesNumbersAreSuggestions() throws {
        let rig = try makeRig()
        #expect(suggested(rig) == [.weight, .reps])
        #expect(candidates(rig).map(\.source) == [.lastTime])
    }

    @Test func aTypedWeightLeavesTheRepsGreyAlsoAfterARelaunch() throws {
        let rig = try makeRig()
        try rig.session.commitPerSide("60", for: rig.set)
        #expect(rig.set.weightValue == 60 && rig.set.reps == 10 && rig.set.prefilledAt == nil)
        #expect(suggested(rig, own: [.weight]) == [.reps], "while the app runs")
        #expect(suggested(rig) == [.reps], "after a relaunch, read off the values")
    }

    @Test func typedRepsLeaveTheWeightGrey() throws {
        let rig = try makeRig()
        try rig.session.commitReps("8", for: rig.set)
        #expect(suggested(rig, own: [.reps]) == [.weight] && suggested(rig) == [.weight])
    }

    @Test func theSameNumberTypedIsTheUsersOwn() throws {
        let rig = try makeRig()
        try rig.session.commitPerSide("55", for: rig.set)
        #expect(suggested(rig, own: [.weight]) == [.reps])
        try rig.session.commitReps("10", for: rig.set)
        #expect(suggested(rig, own: [.weight, .reps]).isEmpty && suggested(rig).isEmpty)
    }

    @Test func theOtherUnitMakesTheWeightTheUsersOwn() throws {
        let rig = try makeRig()
        try rig.session.toggleUnit(of: rig.set)
        #expect(suggested(rig, own: [.weight]) == [.reps] && suggested(rig) == [.reps])
    }

    @Test func aLoggedSetAndAnUncompletedOneHoldRealValues() throws {
        let rig = try makeRig()
        var folds = CardFolds()
        try rig.session.toggleCompletion(of: rig.set)
        folds.noteCompleted(rig.set)
        #expect(suggested(rig).isEmpty)
        #expect(rig.set.weightValue == 55 && rig.set.reps == 10, "logged exactly as suggested")
        try rig.session.toggleCompletion(of: rig.set)
        let workoutID = try #require(rig.entry.workout?.id)
        #expect(suggested(rig, own: folds.ownBoxes(of: rig.set.id, in: workoutID)).isEmpty)
        #expect(suggested(rig).isEmpty, "both numbers are last time's and none is marked: nothing says suggestion")
    }

    @Test func addSetCarriesTheLoggedSetAsASuggestion() throws {
        let rig = try makeRig()
        try rig.session.commitPerSide("60", for: rig.set)
        try rig.session.toggleCompletion(of: rig.set)
        let next = try rig.session.addSet(to: rig.entry)
        let candidates = candidates(rig, for: next)
        #expect(SetSuggestion.boxes(of: next, own: [], candidates: candidates) == [.weight, .reps])
        #expect(candidates.first?.source == .setBefore && candidates.first?.matches(.weight, of: next) == true)
        #expect(next.weightValue == 60)
    }

    /// Another machine: untouched numbers go (D36). A typed weight keeps its set, and the reps beside it, which are not this
    /// machine's last time, are no longer shown as such.
    @Test func anotherMachineEndsTheSuggestion() throws {
        let untouched = try makeRig()
        try untouched.session.chooseEquipment(for: untouched.entry, machine: nil, freeWeightTag: .dumbbell)
        #expect(untouched.set.weightValue == nil && untouched.set.reps == nil)

        let typed = try makeRig()
        try typed.session.commitPerSide("60", for: typed.set)
        try typed.session.chooseEquipment(for: typed.entry, machine: nil, freeWeightTag: .dumbbell)
        #expect(typed.set.weightValue == 60 && typed.set.reps == 10)
        #expect(SetSuggestion.boxes(of: typed.set, own: [.weight], candidates: []).isEmpty)
    }

    // MARK: The box

    @Test func aSuggestionIsNotText() {
        var box = SetBoxText(suggesting: "55")
        box.type("")
        #expect(box.text.isEmpty && box.suggestion == "55" && box.typed == nil, "tapped and left: nothing changed")
        box.type("7")
        #expect(box.typed == "7" && box.suggestion == nil, "typing replaces it, nothing to delete")
        box.type("")
        #expect(box.typed == "" && box.suggestion == nil, "typed, then deleted: empty")
    }

    /// Emptied (the user, 2026-12-23): the check goes dead, the other box keeps its grey number, and nothing fills it again.
    @Test func anEmptiedBoxStaysEmpty() throws {
        let rig = try makeRig()
        #expect(!WorkoutSession.isLoggable(rig.set, typedWeight: "", typedReps: nil, loadType: .weighted))
        try rig.session.commitPerSide("", for: rig.set)
        #expect(rig.set.weightValue == nil && !WorkoutSession.isLoggable(rig.set))
        #expect(suggested(rig, own: [.weight]) == [.reps] && suggested(rig) == [.reps])
        for isDirty in [true, false] { // false: after a relaunch
            #expect(try !PerformanceHistory(context: rig.context).applyPrefill(rig.lastTime, to: rig.set, isDirty: isDirty))
        }
        #expect(rig.set.weightValue == nil)
    }

    // MARK: The check

    @Test func theCheckLogsTheGreyNumbersExactly() throws {
        let rig = try makeRig(lastTime: 137.234) // the box shows 137.23
        let outcome = LiveSetRow.toggleCompletion(of: rig.set, typedWeight: nil, typedReps: nil, session: rig.session)
        guard case .changed(true) = outcome else { Issue.record("expected a completion, got \(outcome)"); return }
        #expect(rig.set.weightValue == 137.234 && rig.set.weightUnit == .lb && rig.set.reps == 10)
        #expect(rig.set.normalizedKg == rig.lastTime.normalizedKg)
    }

    @Test func theCheckLogsTheTypedWeightWithTheGreyReps() throws {
        let rig = try makeRig()
        let outcome = LiveSetRow.toggleCompletion(of: rig.set, typedWeight: "60", typedReps: nil, session: rig.session)
        guard case .changed(true) = outcome else { Issue.record("expected a completion, got \(outcome)"); return }
        #expect(rig.set.weightValue == 60 && rig.set.weightUnit == .lb && rig.set.reps == 10)
    }

    // MARK: Bar mode

    @Test func theGreyNumberInBarModeIsThePlatesOnOneSide() throws {
        let rig = try makeRig(lastTime: 135, bar: 45)
        let box = LiveSetRow.box(.weight, of: rig.set, isSuggested: true)
        #expect(box.suggestion == "45" && box.text.isEmpty && rig.set.weightValue == 135)
        try rig.session.commitPerSide("50", for: rig.set)
        #expect(rig.set.weightValue == 145 && LiveSetRow.box(.weight, of: rig.set, isSuggested: false).text == "50")
    }

    @Test func theRememberedBoxesAreTheRunningWorkouts() {
        var folds = CardFolds()
        let set = UUID(), workout = UUID()
        folds.noteEdited(set, .weight, in: workout)
        #expect(folds.ownBoxes(of: set, in: workout) == [.weight] && folds.wasEdited(set, in: workout))
        #expect(folds.ownBoxes(of: set, in: UUID()).isEmpty && !folds.wasEdited(UUID(), in: workout))
    }
}
