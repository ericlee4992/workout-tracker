import Foundation
import SwiftData
import Testing
@testable import WorkoutTracker

/// Gym logging 02: which numbers of a draft set are suggestions (grey) and where they came from, and what typing, deleting and
/// logging do to them.
@MainActor
struct SetSuggestionTests {
    private struct SaveFailed: Error {}

    private struct Rig {
        let container: ModelContainer
        let session: WorkoutSession
        let entry: ExerciseEntry
        let set: SetRecord
        let lastTime: PreviousSetValue
        @MainActor var context: ModelContext { container.mainContext }
        @MainActor var history: PerformanceHistory { PerformanceHistory(context: context) }
        @MainActor var sets: [SetRecord] { WorkoutSession.orderedSets(of: entry) }

        /// What the store holds, as the app opened again reads it.
        @MainActor func stored(_ set: SetRecord) throws -> SetRecord {
            let id = set.persistentModelID
            return try #require(try ModelContext(container).fetch(FetchDescriptor<SetRecord>())
                .first { $0.persistentModelID == id })
        }
    }

    private static let bothLastTime: [SetBox: SetNumberSource] = [.weight: .lastTime, .reps: .lastTime]
    private static let bothSetBefore: [SetBox: SetNumberSource] = [.weight: .setBefore, .reps: .setBefore]

    private func makeContext() throws -> ModelContainer {
        let schema = WorkoutTrackerStore.schema
        return try ModelContainer(for: schema, configurations: [ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)])
    }

    /// Bench Press at 55 lb × 10 last time, offered in the first set of today's workout.
    private func makeRig(lastTime weight: Double = 55, bar: Double? = nil) throws -> Rig {
        let container = try makeContext()
        let context = container.mainContext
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
        return Rig(container: container, session: session, entry: entry, set: set, lastTime: last)
    }

    /// A finished workout's sets of one exercise, and today's planned drafts of it filled from them.
    private func makeRig(logged: [(SetType, Double?, Int)], drafts: Int, loadType: LoadType = .weighted) throws -> Rig {
        let container = try makeContext()
        let context = container.mainContext
        let exercise = Exercise(name: "Incline Press", loadType: loadType)
        context.insert(exercise)
        let session = WorkoutSession(context: context)
        let past = try session.startWorkout(at: nil, on: Date(timeIntervalSince1970: 100))
        let old = try session.addEntry(for: exercise, to: past, freeWeightTag: .dumbbell)
        for (index, value) in logged.enumerated() {
            let set = index == 0 ? try #require(WorkoutSession.orderedSets(of: old).first) : try session.addSet(to: old)
            set.type = value.0
            try session.commitWeight(value.1.map { "\($0)" } ?? "", for: set)
            try session.commitReps("\(value.2)", for: set)
            try session.toggleCompletion(of: set, at: Date(timeIntervalSince1970: 200 + Double(index)))
        }
        try session.finish(past, at: Date(timeIntervalSince1970: 300))
        let entry = try session.addEntry(for: exercise, to: try session.startWorkout(at: nil, on: .now), freeWeightTag: .dumbbell)
        for _ in 1..<drafts { try session.addSet(to: entry) }
        let history = PerformanceHistory(context: context)
        try history.prefillDrafts(of: entry)
        let set = try #require(WorkoutSession.orderedSets(of: entry).first)
        return Rig(container: container, session: session, entry: entry, set: set,
                   lastTime: try #require(try history.reference(for: set)))
    }

    /// The first set logged at `weight` × `reps`, and the one Add Set carries from it.
    private func addSet(_ rig: Rig, _ weight: String, _ reps: String) throws -> SetRecord {
        try rig.session.commitPerSide(weight, for: rig.set)
        try rig.session.commitReps(reps, for: rig.set)
        try rig.session.toggleCompletion(of: rig.set)
        return try rig.session.addSet(to: rig.entry)
    }

    // MARK: Which boxes are grey

    @Test func lastTimesNumbersAreSuggestions() throws {
        let rig = try makeRig()
        #expect(rig.set.suggestions == Self.bothLastTime && !rig.set.isTouched)
        #expect(try rig.stored(rig.set).suggestions == Self.bothLastTime)
    }

    @Test func aTypedWeightLeavesTheRepsGreyAlsoAfterARelaunch() throws {
        let rig = try makeRig()
        try rig.session.commitPerSide("60", for: rig.set)
        #expect(rig.set.weightValue == 60 && rig.set.reps == 10 && rig.set.prefilledAt == nil)
        #expect(rig.set.suggestions == [.reps: .lastTime])
        #expect(try rig.stored(rig.set).suggestions == [.reps: .lastTime])
    }

    @Test func typedRepsLeaveTheWeightGrey() throws {
        let rig = try makeRig()
        try rig.session.commitReps("8", for: rig.set)
        #expect(rig.set.suggestions == [.weight: .lastTime])
    }

    /// Typed the same as suggested is typed, also after a relaunch.
    @Test func theSameNumberTypedIsTheUsersOwn() throws {
        let rig = try makeRig()
        try rig.session.commitPerSide("55", for: rig.set)
        #expect(try rig.stored(rig.set).suggestions == [.reps: .lastTime])
        try rig.session.commitReps("10", for: rig.set)
        #expect(try rig.stored(rig.set).suggestions.isEmpty)
    }

    @Test func theOtherUnitMakesTheWeightTheUsersOwn() throws {
        let rig = try makeRig()
        try rig.session.toggleUnit(of: rig.set)
        #expect(rig.set.suggestions == [.reps: .lastTime])
    }

    @Test func aLoggedSetAndAnUncompletedOneHoldRealValues() throws {
        let rig = try makeRig()
        try rig.session.toggleCompletion(of: rig.set)
        #expect(rig.set.suggestions.isEmpty)
        #expect(rig.set.weightValue == 55 && rig.set.reps == 10, "logged exactly as suggested")
        #expect(rig.set.weightSource == nil && rig.set.repsSource == nil, "a logged set stores no source")
        try rig.session.toggleCompletion(of: rig.set)
        #expect(try rig.stored(rig.set).suggestions.isEmpty)
        #expect(PerformanceHistory.holdsTypedValues(rig.set))
    }

    // MARK: A save that fails (codex-review-02b #1)

    /// The weight is saved; saving the reps fails. The saved reps are still the suggestion they were, in memory and in the store.
    @Test func aFailedSaveChangesNeitherTheNumberNorItsSource() throws {
        let rig = try makeRig()
        try rig.session.commitPerSide("60", for: rig.set)
        var failing = rig.session
        failing.persist = { _ in throw SaveFailed() }
        #expect(throws: SaveFailed.self) { try failing.commitReps("9", for: rig.set) }
        #expect(throws: SaveFailed.self) { try failing.toggleUnit(of: rig.set) }
        #expect(rig.set.reps == 10 && rig.set.suggestions == [.reps: .lastTime] && rig.set.weightSource == .own)
        #expect(!rig.context.hasChanges || rig.set.reps == 10)
        try rig.context.save()
        #expect(try rig.stored(rig.set).suggestions == [.reps: .lastTime])
    }

    /// The first save fails: the set is as nobody had touched it, and may still be cleared or filled.
    @Test func aFailedFirstSaveLeavesTheSetUntouched() throws {
        let rig = try makeRig()
        var failing = rig.session
        failing.persist = { _ in throw SaveFailed() }
        #expect(throws: SaveFailed.self) { try failing.commitPerSide("60", for: rig.set) }
        #expect(rig.set.suggestions == Self.bothLastTime && !rig.set.isTouched && rig.set.prefilledAt != nil)
        try rig.session.setType(.warmup, of: rig.set)
        try rig.history.clearObsoletePrefill(of: rig.set, isDirty: false)
        #expect(rig.set.weightValue == nil && rig.set.reps == nil)
    }

    /// The check: the typed weight is saved, the stamp is not. The weight is the user's, the reps still last time's.
    @Test func aCheckThatFailsHalfWayKeepsWhatWasSaved() throws {
        let rig = try makeRig()
        var saves = 0
        var failing = rig.session
        failing.persist = { context in
            saves += 1
            if saves > 1 { throw SaveFailed() }
            try context.save()
        }
        let outcome = LiveSetRow.toggleCompletion(of: rig.set, typedWeight: "60", typedReps: nil, session: failing)
        guard case .failed = outcome else { Issue.record("expected a failure, got \(outcome)"); return }
        #expect(rig.set.completedAt == nil && rig.set.weightValue == 60)
        #expect(rig.set.suggestions == [.reps: .lastTime])
        #expect(try rig.stored(rig.set).suggestions == [.reps: .lastTime])
    }

    // MARK: Where they came from

    @Test func addSetCarriesTheLoggedSetAsASuggestion() throws {
        let rig = try makeRig()
        let next = try addSet(rig, "60", "10")
        #expect(next.weightValue == 60 && next.suggestions == Self.bothSetBefore)
    }

    /// codex-review-02 #1: whatever happens to the set the numbers came from, they are still not the user's: typing 7 is 7, not 87.
    @Test(arguments: ["corrected", "deleted", "un-completed", "another logged"])
    func theSetBeforeChangesAndTheRepsStayGrey(_ change: String) throws {
        let rig = try makeRig()
        let next = try addSet(rig, "110", "8")
        let untouched = try rig.session.addSet(to: rig.entry)
        try rig.session.commitPerSide("115", for: next)
        switch change {
        case "corrected": try rig.session.commitReps("12", for: rig.set)
        case "deleted": try rig.session.deleteSet(rig.set)
        case "un-completed": try rig.session.toggleCompletion(of: rig.set)
        default:
            let other = try rig.session.addSet(to: rig.entry)
            try rig.session.commitReps("5", for: other)
            try rig.session.toggleCompletion(of: other)
        }
        #expect(next.reps == 8 && next.suggestions == [.reps: .setBefore])
        #expect(untouched.weightValue == 110 && untouched.suggestions == Self.bothSetBefore)
    }

    /// codex-review-02 #5: equal numbers do not name the source, not even both of them (codex-review-02b).
    @Test(arguments: [("60", "10"), ("55", "8"), ("55", "10")])
    func equalNumbersDoNotNameTheSource(_ logged: (String, String)) throws {
        let rig = try makeRig()
        let next = try rig.session.addSet(to: rig.entry)
        #expect(try rig.history.applyPrefill(rig.lastTime, to: next, isDirty: false))
        try rig.session.commitPerSide(logged.0, for: rig.set)
        try rig.session.commitReps(logged.1, for: rig.set)
        try rig.session.toggleCompletion(of: rig.set)
        #expect(next.suggestions == Self.bothLastTime)
    }

    /// Another machine: untouched numbers go (D36). A set with a typed weight is kept whole (D100); its reps are still not the
    /// user's, so they stay grey, but not as last time's on this machine.
    @Test func anotherMachineLeavesNoLastTimesNumbers() throws {
        let untouched = try makeRig()
        try untouched.session.chooseEquipment(for: untouched.entry, machine: nil, freeWeightTag: .dumbbell)
        #expect(untouched.set.weightValue == nil && untouched.set.reps == nil && untouched.set.weightSource == nil)

        let typed = try makeRig()
        try typed.session.commitPerSide("60", for: typed.set)
        var failing = typed.session
        failing.persist = { _ in throw SaveFailed() }
        #expect(throws: SaveFailed.self) {
            try failing.chooseEquipment(for: typed.entry, machine: nil, freeWeightTag: .dumbbell)
        }
        #expect(typed.set.suggestions == [.reps: .lastTime], "not changed, so still last time's here")
        try typed.session.chooseEquipment(for: typed.entry, machine: nil, freeWeightTag: .dumbbell)
        #expect(typed.set.weightValue == 60 && typed.set.reps == 10)
        #expect(typed.set.suggestions == [.reps: .other])
    }

    /// codex-review-02 #6: two sets that share an id, typed in opposite boxes.
    @Test func setsThatShareAnIDKeepTheirOwnBoxes() throws {
        let rig = try makeRig()
        let second = try rig.session.addSet(to: rig.entry)
        second.id = rig.set.id
        #expect(try rig.history.applyPrefill(rig.lastTime, to: second, isDirty: false))
        try rig.session.commitPerSide("60", for: rig.set)
        try rig.session.commitReps("9", for: second)
        #expect(try rig.stored(rig.set).suggestions == [.reps: .lastTime])
        #expect(try rig.stored(second).suggestions == [.weight: .lastTime])
    }

    // MARK: A set that last time has nothing for (codex-review-02 #4, 02b #2)

    @Test func numbersOfAnotherTypeAreClearedNotOffered() throws {
        let rig = try makeRig(lastTime: 135, bar: 45)
        try rig.session.setType(.warmup, of: rig.set)
        try rig.history.clearObsoletePrefill(of: rig.set, isDirty: false)
        #expect(rig.set.weightValue == nil && rig.set.reps == nil && rig.set.prefilledAt == nil && rig.set.barWeightValue == 45)
        #expect(!WorkoutSession.isLoggable(rig.set))
    }

    @Test func typedAndCarriedNumbersAreNotCleared() throws {
        let rig = try makeRig()
        try rig.session.commitPerSide("60", for: rig.set)
        try rig.history.clearObsoletePrefill(of: rig.set, isDirty: false)
        #expect(rig.set.weightValue == 60 && rig.set.reps == 10)
        try rig.session.toggleCompletion(of: rig.set)
        let next = try rig.session.addSet(to: rig.entry)
        try rig.session.setType(.drop, of: next)
        try rig.history.clearObsoletePrefill(of: next, isDirty: false)
        #expect(next.weightValue == 60 && next.reps == 10, "carried from today's set (B1)")
    }

    /// Typed and not saved yet: the row says so, and nothing under it is changed.
    @Test func numbersBeingTypedOverAreNotCleared() throws {
        let rig = try makeRig()
        try rig.history.clearObsoletePrefill(of: rig.set, isDirty: true)
        #expect(rig.set.weightValue == 55 && rig.set.suggestions == Self.bothLastTime)
    }

    /// A planned draft holds last time's, whatever is logged above it; the logged set does not make them today's.
    @Test(arguments: [false, true]) func aPlannedDraftBelowALoggedSetIsStillLastTimes(undone: Bool) throws {
        let rig = try makeRig(logged: [(.working, 55, 10), (.working, 55, 8)], drafts: 2)
        let second = rig.sets[1]
        try rig.session.commitWeight("60", for: rig.set)
        try rig.session.toggleCompletion(of: rig.set)
        if undone { try rig.session.toggleCompletion(of: rig.set) }
        #expect(second.suggestions == Self.bothLastTime)
        try rig.history.updatingDrafts(of: rig.entry) { try rig.session.setType(.warmup, of: second) }
        #expect(second.weightValue == nil && second.reps == nil && !WorkoutSession.isLoggable(second))
        #expect(rig.set.weightValue == 60 && rig.set.reps == 10)
    }

    /// What Add Set carried is today's (B1), also once the set it came from is un-completed: neither replaced where last time has
    /// a set of the new type, nor cleared where it has none.
    @Test(arguments: [SetType.warmup, .drop], [false, true]) func aCarriedDraftKeepsItsNumbers(type: SetType, undone: Bool) throws {
        let rig = try makeRig(logged: [(.warmup, 20, 12), (.working, 55, 10)], drafts: 1)
        let next = try addSet(rig, "110", "8")
        if undone { try rig.session.toggleCompletion(of: rig.set) }
        try rig.history.updatingDrafts(of: rig.entry) { try rig.session.setType(type, of: next) }
        // And as the row then reads it.
        if let reference = try rig.history.reference(for: next) {
            #expect(try !rig.history.applyPrefill(reference, to: next, isDirty: false))
        } else {
            try rig.history.clearObsoletePrefill(of: next, isDirty: false)
        }
        #expect(next.weightValue == 110 && next.reps == 8 && next.suggestions == Self.bothSetBefore)
    }

    // MARK: An earlier set changes the later ones' place (codex-review-02b #3)

    private static let threeLogged: [(SetType, Double?, Int)] = [(.working, 55, 10), (.working, 57.5, 8), (.working, 60, 6)]

    @Test(arguments: [false, true]) func aRetaggedOrDeletedSetMovesTheOthersUp(deleted: Bool) throws {
        let rig = try makeRig(logged: Self.threeLogged, drafts: 4)
        let sets = rig.sets
        #expect(sets.map(\.reps) == [10, 8, 6, nil])
        try rig.history.updatingDrafts(of: rig.entry) {
            if deleted { try rig.session.deleteSet(sets[0]) } else { try rig.session.setType(.warmup, of: sets[0]) }
        }
        // Without any row on screen, and saved.
        #expect(try sets[1...].map { try rig.stored($0).reps } == [10, 8, 6])
        #expect(sets[1...].map(\.weightValue) == [55, 57.5, 60])
        #expect(sets[1...].allSatisfy { $0.suggestions == Self.bothLastTime })
        if !deleted {
            #expect(sets[0].weightValue == nil && sets[0].reps == nil, "no warmup last time")
            try rig.history.updatingDrafts(of: rig.entry) { try rig.session.setType(.working, of: sets[0]) }
            #expect(sets.map(\.reps) == [10, 8, 6, nil], "back, and the fourth has nothing again")
        }
    }

    /// Typed boxes stay; what is still grey beside them is no longer last time's for this place. A picked bar stays.
    @Test func theUsersOwnNumbersAndBarStayWhenTheirSetMovesUp() throws {
        let rig = try makeRig(logged: Self.threeLogged, drafts: 3)
        let sets = rig.sets
        try rig.session.commitWeight("70", for: sets[1])
        sets[2].barWeightValue = 10
        sets[2].barNormalizedKg = WeightMath.normalizedKg(value: 10, unit: sets[2].weightUnit)
        try rig.context.save()
        try rig.history.updatingDrafts(of: rig.entry, keepsBar: { $0 === sets[2] }) {
            try rig.session.setType(.warmup, of: sets[0])
        }
        #expect(sets[1].weightValue == 70 && sets[1].reps == 8 && sets[1].suggestions == [.reps: .other])
        #expect(sets[2].weightValue == 57.5 && sets[2].reps == 8 && sets[2].barWeightValue == 10)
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
        #expect(rig.set.suggestions == [.reps: .lastTime])
        #expect(try !rig.history.applyPrefill(rig.lastTime, to: rig.set, isDirty: false))
        #expect(rig.set.weightValue == nil)
    }

    /// codex-review-02 #3: with both boxes emptied the set holds no numbers, like a new one. It still says who emptied it, for the
    /// row and for the Lock Screen's fill, also after a relaunch.
    @Test func aSetEmptiedWholeStaysEmpty() throws {
        let rig = try makeRig()
        try rig.session.commitPerSide("", for: rig.set)
        try rig.session.commitReps("", for: rig.set)
        #expect(try rig.stored(rig.set).isTouched && rig.set.suggestions.isEmpty)
        #expect(PerformanceHistory.emptyDrafts(of: rig.entry).isEmpty)
        #expect(try !rig.history.applyPrefill(rig.lastTime, to: rig.set, isDirty: false, isRebuilt: true))
        let next = try rig.session.addSet(to: rig.entry)
        #expect(!next.isTouched && PerformanceHistory.emptyDrafts(of: rig.entry).map(\.id) == [next.id], "only that set")
    }

    /// Pull-ups, reps only: the one box, offered, emptied, and logged as suggested.
    @Test func aBodyweightSetHasOneSuggestion() throws {
        let rig = try makeRig(logged: [(.working, nil, 12), (.working, nil, 9)], drafts: 2, loadType: .bodyweight)
        let second = rig.sets[1]
        #expect(rig.set.weightValue == nil && rig.set.suggestions == [.reps: .lastTime] && second.reps == 9)
        #expect(WorkoutSession.isLoggable(rig.set))
        try rig.session.commitReps("", for: rig.set)
        #expect(try rig.stored(rig.set).isTouched && !WorkoutSession.isLoggable(rig.set))
        try rig.history.prefillDrafts(of: rig.entry)
        #expect(rig.set.reps == nil, "stays empty")
        try rig.session.toggleCompletion(of: second)
        #expect(second.reps == 9 && second.weightValue == nil && second.suggestions.isEmpty)
        #expect(try rig.session.addSet(to: rig.entry).suggestions == [.reps: .setBefore])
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
}
