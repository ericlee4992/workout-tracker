import Foundation
import SwiftData
import Testing
@testable import WorkoutTracker

/// Gym logging 02: which numbers of a draft set are suggestions (grey), what typing, deleting and logging do to them.
@MainActor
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

    /// What the row does as the user types in, empties or logs `boxes`: noted while the old numbers still show.
    private func note(_ boxes: Set<SetBox>, _ rig: Rig, _ folds: inout CardFolds, for set: SetRecord? = nil) throws {
        let grey = shown(rig, folds, for: set)
        folds.noteEdited(set ?? rig.set, boxes, showing: grey, in: try #require(rig.entry.workout?.id))
    }

    private func shown(_ rig: Rig, _ folds: CardFolds, for set: SetRecord? = nil) -> [SetBox: SetSuggestion.Source] {
        let set = set ?? rig.set
        return SetSuggestion.boxes(of: set, notes: set.entry?.workout.flatMap { folds.notes(of: set, in: $0.id) },
                                   candidates: SetSuggestion.candidates(for: set, lastTime: rig.lastTime))
    }

    /// The app closed and opened again, through what is really written.
    private func relaunched(_ folds: CardFolds) throws -> CardFolds {
        let name = "SetSuggestionTests-\(UUID().uuidString)"
        let store = SetBoxNotesStore(defaults: try #require(UserDefaults(suiteName: name)))
        defer { UserDefaults.standard.removePersistentDomain(forName: name) }
        store.save(folds.savedNotes)
        return CardFolds(restoring: store.load())
    }

    // MARK: Which boxes are grey

    @Test func lastTimesNumbersAreSuggestions() throws {
        #expect(shown(try makeRig(), CardFolds()) == [.weight: .lastTime, .reps: .lastTime])
    }

    @Test func aTypedWeightLeavesTheRepsGreyAlsoAfterARelaunch() throws {
        let rig = try makeRig()
        var folds = CardFolds()
        try note([.weight], rig, &folds)
        #expect(shown(rig, folds).count == 2, "typed, not saved yet: the store still holds last time's weight")
        try rig.session.commitPerSide("60", for: rig.set)
        #expect(rig.set.weightValue == 60 && rig.set.reps == 10 && rig.set.prefilledAt == nil)
        #expect(shown(rig, folds) == [.reps: .lastTime])
        #expect(shown(rig, try relaunched(folds)) == [.reps: .lastTime])
        #expect(shown(rig, CardFolds()).isEmpty, "with nothing noted, a number is the user's: never guessed")
    }

    @Test func typedRepsLeaveTheWeightGrey() throws {
        let rig = try makeRig()
        var folds = CardFolds()
        try note([.reps], rig, &folds)
        try rig.session.commitReps("8", for: rig.set)
        #expect(shown(rig, folds) == [.weight: .lastTime])
    }

    /// Typed the same as suggested is typed, also after a relaunch.
    @Test func theSameNumberTypedIsTheUsersOwn() throws {
        let rig = try makeRig()
        var folds = CardFolds()
        try note([.weight], rig, &folds)
        try rig.session.commitPerSide("55", for: rig.set)
        #expect(shown(rig, try relaunched(folds)) == [.reps: .lastTime])
        try note([.reps], rig, &folds)
        try rig.session.commitReps("10", for: rig.set)
        #expect(shown(rig, folds).isEmpty)
        #expect(shown(rig, try relaunched(folds)).isEmpty)
    }

    @Test func theOtherUnitMakesTheWeightTheUsersOwn() throws {
        let rig = try makeRig()
        var folds = CardFolds()
        try note([.weight], rig, &folds)
        try rig.session.toggleUnit(of: rig.set)
        #expect(shown(rig, folds) == [.reps: .lastTime])
    }

    @Test func aLoggedSetAndAnUncompletedOneHoldRealValues() throws {
        let rig = try makeRig()
        var folds = CardFolds()
        try rig.session.toggleCompletion(of: rig.set)
        folds.noteCompleted(rig.set)
        #expect(shown(rig, folds).isEmpty)
        #expect(rig.set.weightValue == 55 && rig.set.reps == 10, "logged exactly as suggested")
        try rig.session.toggleCompletion(of: rig.set)
        #expect(shown(rig, folds).isEmpty && shown(rig, CardFolds()).isEmpty)
        #expect(shown(rig, try relaunched(folds)).isEmpty)
    }

    // MARK: Where they came from

    /// The first set logged at `weight` × `reps`, and the one Add Set carries from it.
    private func addSet(_ rig: Rig, _ weight: String, _ reps: String) throws -> SetRecord {
        try rig.session.commitPerSide(weight, for: rig.set)
        try rig.session.commitReps(reps, for: rig.set)
        try rig.session.toggleCompletion(of: rig.set)
        return try rig.session.addSet(to: rig.entry)
    }

    @Test func addSetCarriesTheLoggedSetAsASuggestion() throws {
        let rig = try makeRig()
        let next = try addSet(rig, "60", "10")
        #expect(next.weightValue == 60)
        #expect(shown(rig, CardFolds(), for: next) == [.weight: .setBefore, .reps: .setBefore])
    }

    /// codex-review-02 #1: whatever happens to the set the reps came from, they are still not the user's: typing 7 is 7, not 87.
    @Test(arguments: ["corrected", "deleted", "un-completed", "another logged"])
    func theSetBeforeChangesAndTheRepsStayGrey(_ change: String) throws {
        let rig = try makeRig()
        let next = try addSet(rig, "110", "8")
        var folds = CardFolds()
        try note([.weight], rig, &folds, for: next)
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
        #expect(next.reps == 8 && shown(rig, folds, for: next) == [.reps: .setBefore])
        #expect(shown(rig, try relaunched(folds), for: next) == [.reps: .setBefore])
    }

    /// An untouched set, and the one it was carried from is corrected: grey, and VoiceOver no longer says where from.
    @Test func anUntouchedSetWhoseSourceIsGoneIsStillASuggestion() throws {
        let rig = try makeRig()
        let next = try addSet(rig, "110", "8")
        try rig.session.commitReps("12", for: rig.set)
        #expect(shown(rig, CardFolds(), for: next) == [.weight: .unknown, .reps: .unknown])
    }

    /// codex-review-02 #5: one equal number does not name the source.
    @Test(arguments: [("60", "10"), ("55", "8")]) func oneEqualNumberDoesNotNameTheSource(_ logged: (String, String)) throws {
        let rig = try makeRig()
        let next = try rig.session.addSet(to: rig.entry)
        #expect(try PerformanceHistory(context: rig.context).applyPrefill(rig.lastTime, to: next, isDirty: false))
        try rig.session.commitPerSide(logged.0, for: rig.set)
        try rig.session.commitReps(logged.1, for: rig.set)
        try rig.session.toggleCompletion(of: rig.set)
        #expect(shown(rig, CardFolds(), for: next) == [.weight: .lastTime, .reps: .lastTime])
    }

    /// Another machine: untouched numbers go (D36). A set with a typed weight is kept whole (D100); its reps are still not the
    /// user's, so they stay grey, but not as last time's on this machine.
    @Test func anotherMachineLeavesNoLastTimesNumbers() throws {
        let untouched = try makeRig()
        try untouched.session.chooseEquipment(for: untouched.entry, machine: nil, freeWeightTag: .dumbbell)
        #expect(untouched.set.weightValue == nil && untouched.set.reps == nil)

        let typed = try makeRig()
        var folds = CardFolds()
        try note([.weight], typed, &folds)
        try typed.session.commitPerSide("60", for: typed.set)
        try typed.session.chooseEquipment(for: typed.entry, machine: nil, freeWeightTag: .dumbbell)
        #expect(typed.set.weightValue == 60 && typed.set.reps == 10)
        #expect(shown(typed, folds) == [.reps: .unknown])
    }

    /// codex-review-02 #6: two sets that share an id, typed in opposite boxes.
    @Test func setsThatShareAnIDKeepTheirOwnBoxes() throws {
        let rig = try makeRig()
        let second = try rig.session.addSet(to: rig.entry)
        second.id = rig.set.id
        #expect(try PerformanceHistory(context: rig.context).applyPrefill(rig.lastTime, to: second, isDirty: false))
        var folds = CardFolds()
        try note([.weight], rig, &folds)
        try rig.session.commitPerSide("60", for: rig.set)
        try note([.reps], rig, &folds, for: second)
        try rig.session.commitReps("9", for: second)
        for folds in [folds, try relaunched(folds)] {
            #expect(shown(rig, folds) == [.reps: .lastTime] && shown(rig, folds, for: second) == [.weight: .lastTime])
        }
    }

    // MARK: A set that last time has nothing for (codex-review-02 #4)

    @Test func numbersOfAnotherTypeAreClearedNotOffered() throws {
        let rig = try makeRig(lastTime: 135, bar: 45)
        try rig.session.setType(.warmup, of: rig.set)
        try PerformanceHistory(context: rig.context).clearObsoletePrefill(of: rig.set, isDirty: false)
        #expect(rig.set.weightValue == nil && rig.set.reps == nil && rig.set.prefilledAt == nil && rig.set.barWeightValue == 45)
        #expect(!WorkoutSession.isLoggable(rig.set))
    }

    @Test func typedAndCarriedNumbersAreNotCleared() throws {
        let rig = try makeRig()
        try rig.session.commitPerSide("60", for: rig.set)
        let history = PerformanceHistory(context: rig.context)
        try history.clearObsoletePrefill(of: rig.set, isDirty: true)
        try history.clearObsoletePrefill(of: rig.set, isDirty: false)
        #expect(rig.set.weightValue == 60 && rig.set.reps == 10)
        try rig.session.toggleCompletion(of: rig.set)
        let next = try rig.session.addSet(to: rig.entry)
        try rig.session.setType(.drop, of: next)
        try history.clearObsoletePrefill(of: next, isDirty: false)
        #expect(next.weightValue == 60 && next.reps == 10, "carried from today's set (B1)")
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
        var folds = CardFolds()
        #expect(!WorkoutSession.isLoggable(rig.set, typedWeight: "", typedReps: nil, loadType: .weighted))
        try note([.weight], rig, &folds)
        try rig.session.commitPerSide("", for: rig.set)
        #expect(rig.set.weightValue == nil && !WorkoutSession.isLoggable(rig.set))
        #expect(shown(rig, folds) == [.reps: .lastTime])
        for isDirty in [true, false] {
            #expect(try !PerformanceHistory(context: rig.context).applyPrefill(rig.lastTime, to: rig.set, isDirty: isDirty))
        }
        #expect(rig.set.weightValue == nil)
    }

    /// codex-review-02 #3: with both boxes emptied (or the only one, on a bodyweight set) the store cannot tell the set from a new
    /// one. What was noted can, also after a relaunch, for the row and for the Lock Screen's fill.
    @Test(arguments: [true, false]) func aSetEmptiedWholeStaysEmptyAfterARelaunch(hasWeight: Bool) throws {
        let rig = try makeRig()
        if !hasWeight { (rig.set.weightValue, rig.set.normalizedKg) = (nil, nil) }
        var folds = CardFolds()
        if hasWeight {
            try note([.weight], rig, &folds)
            try rig.session.commitPerSide("", for: rig.set)
        }
        try note([.reps], rig, &folds)
        try rig.session.commitReps("", for: rig.set)
        let workoutID = try #require(rig.entry.workout?.id)
        #expect(PerformanceHistory.emptyDrafts(of: rig.entry) { _ in false }.count == 1, "the store alone: a new set")
        let again = try relaunched(folds)
        #expect(again.wasEdited(rig.set, in: workoutID) && shown(rig, again).isEmpty)
        #expect(PerformanceHistory.emptyDrafts(of: rig.entry) { again.wasEdited($0, in: workoutID) }.isEmpty)
        let next = try rig.session.addSet(to: rig.entry)
        #expect(!again.wasEdited(next, in: workoutID), "only that set")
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

    // MARK: What is kept

    @Test func theNotesAreTheRunningWorkoutsAndGoWithIt() throws {
        let rig = try makeRig()
        var folds = CardFolds()
        #expect(folds.savedNotes == nil)
        try note([.weight], rig, &folds)
        let workoutID = try #require(rig.entry.workout?.id)
        #expect(folds.wasEdited(rig.set, in: workoutID) && !folds.wasEdited(rig.set, in: UUID()))
        folds.forgetBoxes(of: UUID())
        #expect(folds.savedNotes != nil, "another workout's end")
        var finished = folds
        finished.forgetBoxes(of: workoutID)
        #expect(finished.savedNotes == nil)
        folds.setFolded(true, entryID: UUID(), in: UUID(), isFinished: false)
        #expect(folds.savedNotes == nil, "another workout took over")
    }

    /// Read back, a row's identifier equals the live one but hashes differently: every set must be found, on a real store file,
    /// not one in a few.
    @Test func everySetIsFoundAfterARelaunch() throws {
        let schema = WorkoutTrackerStore.schema
        let url = FileManager.default.temporaryDirectory.appending(path: "notes-\(UUID().uuidString).store")
        defer { for end in ["", "-shm", "-wal"] { try? FileManager.default.removeItem(atPath: url.path + end) } }
        let context = ModelContext(try ModelContainer(for: schema, configurations: [ModelConfiguration(schema: schema, url: url)]))
        let sets = (0..<20).map { SetRecord(order: $0) }
        sets.forEach(context.insert)
        try context.save()
        var folds = CardFolds()
        let workoutID = UUID()
        for set in sets { folds.noteEdited(set, [.weight], in: workoutID) }
        let again = try relaunched(folds)
        #expect(again == folds && sets.allSatisfy { again.wasEdited($0, in: workoutID) })
    }

    /// The coordinator writes them as they change, and removes them once there are none.
    @Test func theRunningWorkoutWritesItsNotes() throws {
        let rig = try makeRig()
        let name = "SetSuggestionTests-\(UUID().uuidString)"
        let store = SetBoxNotesStore(defaults: try #require(UserDefaults(suiteName: name)))
        defer { UserDefaults.standard.removePersistentDomain(forName: name) }
        let workoutID = try #require(rig.entry.workout?.id)
        let coordinator = WorkoutHeartRateCoordinator(boxNotesStore: store)
        #expect(store.load() == nil)
        coordinator.cardFolds.noteEdited(rig.set, [.weight], showing: [.reps: .lastTime], in: workoutID)
        #expect(store.load() == coordinator.cardFolds.savedNotes && store.load() != nil)
        #expect(WorkoutHeartRateCoordinator(boxNotesStore: store).cardFolds.wasEdited(rig.set, in: workoutID), "a new launch")
        coordinator.cardFolds.forgetBoxes(of: workoutID)
        #expect(store.load() == nil)
        store.defaults.set(Data("not notes".utf8), forKey: SetBoxNotesStore.key)
        #expect(store.load() == nil && WorkoutHeartRateCoordinator(boxNotesStore: store).cardFolds == CardFolds())
    }
}
