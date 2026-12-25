import CoreData
import Foundation
import SwiftData
import Testing
@testable import WorkoutTracker

/// Gym logging 03 (D108): on a plate-loaded machine the weight box takes one side and the app logs both. What is stored is always
/// the total, and a number from before the app asked is never halved, doubled or suggested.
@MainActor
struct WeightEntryTests {
    private struct SaveFailed: Error {}

    private struct Rig {
        let container: ModelContainer
        let gym: Gym
        let press: Exercise
        let row: Exercise
        let plates: MachineInstance
        let otherPlates: MachineInstance
        let pins: MachineInstance
        @MainActor var context: ModelContext { container.mainContext }
        @MainActor var session: WorkoutSession { WorkoutSession(context: context) }
        @MainActor var history: PerformanceHistory { PerformanceHistory(context: context) }

        @MainActor func sets(_ entry: ExerciseEntry) -> [SetRecord] { WorkoutSession.orderedSets(of: entry) }

        /// A finished workout on `machine`; `way` nil: logged before the app asked.
        @MainActor @discardableResult
        func past(_ values: [(Double, Int)], _ way: WeightEntry?, on machine: MachineInstance, exercise: Exercise? = nil,
                  day: Double) throws -> ExerciseEntry {
            let start = Date(timeIntervalSince1970: day * 86_400)
            let workout = try session.startWorkout(at: gym, on: start)
            let entry = try session.addEntry(for: exercise ?? press, to: workout, machine: machine)
            for (index, value) in values.enumerated() {
                let set = index == 0 ? try #require(sets(entry).first) : try session.addSet(to: entry)
                set.weightEntry = .total
                try session.commitWeight("\(value.0)", for: set)
                try session.commitReps("\(value.1)", for: set)
                try session.toggleCompletion(of: set, at: start.addingTimeInterval(Double(index) * 60))
                set.weightEntry = way
            }
            try session.finish(workout, at: start.addingTimeInterval(3_600))
            return entry
        }

        /// Today's card with `drafts` open sets, filled from last time.
        @MainActor func today(_ machine: MachineInstance? = nil, exercise: Exercise? = nil, drafts: Int = 2) throws -> ExerciseEntry {
            let workout = try session.startWorkout(at: gym, on: Date(timeIntervalSince1970: 100 * 86_400))
            let entry = try session.addEntry(for: exercise ?? press, to: workout, machine: machine ?? plates)
            for _ in 1..<drafts { try session.addSet(to: entry) }
            try history.prefillDrafts(of: entry)
            return entry
        }

        @MainActor func log(_ weight: String, _ reps: String, _ set: SetRecord) throws {
            try session.commitPerSide(weight, for: set)
            try session.commitReps(reps, for: set)
            try session.toggleCompletion(of: set, at: Date(timeIntervalSince1970: 100 * 86_400 + Double(set.order)))
        }

        /// What a relaunched app reads.
        @MainActor func stored(_ set: SetRecord) throws -> SetRecord {
            let id = set.persistentModelID
            return try #require(try ModelContext(container).fetch(FetchDescriptor<SetRecord>()).first { $0.persistentModelID == id })
        }
    }

    /// `url`: a store on disk, for what a second container reads.
    private func makeRig(at url: URL? = nil) throws -> Rig {
        let schema = WorkoutTrackerStore.schema
        let container = try ModelContainer(for: schema, configurations: [
            url.map { ModelConfiguration(schema: schema, url: $0) } ?? ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)])
        let context = container.mainContext
        let gym = Gym(name: "Gym", defaultUnit: .lb)
        let press = Exercise(name: "Incline Press", loadType: .weighted), row = Exercise(name: "Row", loadType: .weighted)
        func machine(_ label: String, _ type: EquipmentCategory) -> MachineInstance {
            let machine = MachineInstance(label: label, gym: gym)
            machine.equipmentType = type
            return machine
        }
        let rig = Rig(container: container, gym: gym, press: press, row: row, plates: machine("Hammer", .plateLoaded),
                      otherPlates: machine("Panatta", .plateLoaded), pins: machine("Nautilus", .selectorized))
        for object in [gym, press, row, rig.plates, rig.otherPlates, rig.pins] as [any PersistentModel] { context.insert(object) }
        try context.save()
        return rig
    }

    private func texts(_ sets: [SetRecord]) -> [String] { sets.map(LiveSetRow.weightFieldText) }

    // MARK: The total is what is stored

    @Test func oneSideIsLoggedAsBoth() throws {
        let rig = try makeRig()
        let entry = try rig.today(drafts: 1), set = rig.sets(entry)[0]
        #expect(set.weightReading == .perSide, "one side by default")
        #expect(WorkoutSession.isLoggable(set, typedWeight: "45", typedReps: "10", loadType: .weighted))
        try rig.log("45", "10", set)
        let stored = try rig.stored(set)
        #expect(stored.weightValue == 90 && stored.weightUnit == .lb && stored.barWeightValue == nil && stored.weightEntry == .perSide)
        #expect(abs(try #require(stored.normalizedKg) - 90 * WeightMath.kilogramsPerPound) < 1e-9)
        #expect(LiveSetRow.weightFieldText(for: set) == "45" && WorkoutSession.platesPerSide(of: set) == 45)
        try rig.session.finish(try #require(entry.workout))
        let next = try rig.today(drafts: 1)
        #expect(try rig.history.recordSummary(for: next, layer: .thisEquipment).repCountBests[10]?.weightValue == 90)
    }

    @Test func noPlatesAndTooMany() throws {
        let rig = try makeRig()
        let set = rig.sets(try rig.today(drafts: 1))[0]
        try rig.session.commitPerSide("0", for: set)
        #expect(set.weightValue == 0)
        #expect(set.weightReading.breakdownLabel(total: 0, unit: .lb) == nil)
        for text in ["", "-5", "1e308"] {
            try rig.session.commitPerSide(text, for: set)
            #expect(set.weightValue == nil && set.normalizedKg == nil, "\(text)")
        }
    }

    @Test(arguments: [47.5, 33.333333, 0.1])
    func aTotalThatDoesNotHalveEvenlyIsLoggedExactly(total: Double) throws {
        let rig = try makeRig()
        try rig.past([(total, 8)], .total, on: rig.plates, day: 1)
        let entry = try rig.today(drafts: 1), set = rig.sets(entry)[0]
        try rig.session.chooseWeightEntry(.perSide, for: entry)
        #expect(set.weightReading == .perSide && set.suggestions[.weight] == .lastTime)
        let outcome = LiveSetRow.toggleCompletion(of: set, typedWeight: nil, typedReps: nil, session: rig.session)
        guard case .changed(true) = outcome else { Issue.record("\(outcome)"); return }
        #expect(set.weightValue == total, "never read back from the rounded half")
    }

    // MARK: Who is asked

    @Test func onlyAPlateLoadedMachineAndALiftedWeight() throws {
        let rig = try makeRig()
        #expect(WorkoutSession.offersPerSide(try rig.today()))
        #expect(!WorkoutSession.offersPerSide(try rig.today(rig.pins)))
        for type in [LoadType.assisted, .bodyweight, .bodyweightPlus] {
            let exercise = Exercise(name: "\(type)", loadType: type)
            rig.context.insert(exercise)
            let entry = try rig.today(exercise: exercise, drafts: 1)
            #expect(!WorkoutSession.offersPerSide(entry) && rig.sets(entry)[0].weightEntry == nil, "\(type)")
            try rig.session.chooseWeightEntry(.perSide, for: entry)
            #expect(rig.sets(entry)[0].weightReading == .total)
        }
        let model = EquipmentModel(manufacturer: "Hammer Strength", modelName: "Row", equipmentType: .plateLoaded)
        rig.context.insert(model)
        let catalog = MachineInstance(label: "Row", gym: rig.gym, model: model)
        rig.context.insert(catalog)
        #expect(WorkoutSession.offersPerSide(try rig.today(catalog)), "the model's category")
        catalog.equipmentType = .rackOrSmith
        let rack = try rig.today(catalog)
        #expect(!WorkoutSession.offersPerSide(rack) && WorkoutSession.offersBar(rack), "its own category wins; racks keep the bar")
    }

    // MARK: Old sets

    @Test(arguments: [WeightEntry.perSide, .total])
    func anOldSetIsShownButNeverSuggested(way: WeightEntry) throws {
        let rig = try makeRig()
        let old = try rig.past([(45, 10), (45, 8)], nil, on: rig.plates, day: 1)
        let entry = try rig.today()
        try rig.session.chooseWeightEntry(way, for: entry)
        try rig.history.prefillDrafts(of: entry)
        for set in rig.sets(entry) {
            let last = try #require(try rig.history.reference(for: set))
            #expect(last.weightValue == 45 && last.weightEntry == nil && last.perSideLabel(in: .lb) == "45 lb × \(last.reps)")
            #expect(try !rig.history.applyPrefill(last, to: set, isDirty: false))
            #expect(set.weightValue == nil && set.reps == nil && set.suggestions.isEmpty && set.weightEntry == way)
        }
        #expect(rig.sets(old).allSatisfy { $0.weightValue == 45 && $0.weightEntry == nil && $0.weightReading == .total })
    }

    /// The app was updated mid-workout: what is on the card stays as it was typed.
    @Test func aCardBegunBeforeKeepsItsNumbersAsTheyAre() throws {
        let rig = try makeRig()
        let entry = try rig.today(drafts: 3), sets = rig.sets(entry)
        for set in sets { set.weightEntry = .total }
        try rig.log("45", "10", sets[0])
        try rig.session.commitPerSide("45", for: sets[1])
        for set in sets { set.weightEntry = nil }
        try rig.context.save()
        try rig.history.settleWeightEntry(of: entry)
        #expect(sets[0].weightEntry == nil && sets[1].weightEntry == nil, "nobody knows what they meant")
        #expect(sets[1].weightValue == 45 && WorkoutSession.isLoggable(sets[0]) && sets[2].weightEntry == .total)

        // codex-review-03 #3: not carried, by Add Set or by the switch with every set logged.
        let added = try rig.session.addSet(to: entry)
        #expect(added.weightValue == nil && added.reps == nil && added.weightEntry == .total && !WorkoutSession.isLoggable(added))
        try rig.session.commitReps("8", for: sets[1])
        for set in [added, sets[2]] { try rig.session.deleteSet(set) }
        try rig.session.toggleCompletion(of: sets[1])
        try rig.session.chooseWeightEntry(.perSide, for: entry)
        let next = try #require(rig.sets(entry).last)
        #expect(rig.sets(entry).count == 3 && next.weightValue == nil && next.reps == nil && next.weightEntry == .perSide)

        // An old set un-completed: the whole card reads totals, and it is not halved.
        try rig.session.commitPerSide("50", for: next)
        try rig.session.toggleCompletion(of: sets[0])
        #expect(texts([sets[0], next]) == ["45", "100"] && next.weightEntry == .total && sets[0].weightEntry == nil)
        // One side cannot read it, so it is typed again.
        try rig.session.chooseWeightEntry(.perSide, for: entry)
        #expect(texts([sets[0], next]) == ["", "50"] && sets[0].reps == 10 && sets[0].weightEntry == .perSide)
    }

    /// codex-review-03 #4: unchecked and checked again, also with the reps corrected or after a relaunch, an old number is still old.
    @Test func anOldSetCheckedAgainIsStillOld() throws {
        let rig = try makeRig()
        let entry = try rig.today(drafts: 1), set = rig.sets(entry)[0]
        set.weightEntry = .total
        try rig.log("45", "10", set)
        set.weightEntry = nil
        try rig.session.toggleCompletion(of: set)
        try rig.history.settleWeightEntry(of: entry)
        try rig.session.commitReps("9", for: set)
        #expect(try rig.stored(set).weightEntry == nil)
        try rig.session.toggleCompletion(of: set)
        try rig.session.finish(try #require(entry.workout))
        #expect(try ExportCollector(appVersion: "test").snapshot(from: rig.context).workouts[0].entries[0].sets[0].weightEntry == nil)
        #expect(rig.sets(try rig.today()).allSatisfy { $0.weightValue == nil && $0.reps == nil && $0.weightEntry == .perSide })
        // Corrected while checked it is still a logged set, as it was; a weight typed over it once open is known.
        try rig.session.commitPerSide("80", for: set)
        #expect(set.weightValue == 80 && set.weightEntry == nil)
        try rig.session.toggleCompletion(of: set)
        try rig.session.commitPerSide("90", for: set)
        #expect(set.weightEntry == .total)
    }

    /// codex-review-03 #1: a set un-completed reads like the card's other open boxes, and keeps its total.
    @Test(arguments: [WeightEntry.perSide, .total])
    func anUncheckedSetReadsLikeTheCard(way: WeightEntry) throws {
        let rig = try makeRig()
        let other: WeightEntry = way == .total ? .perSide : .total
        let entry = try rig.today(drafts: 3), sets = rig.sets(entry)
        try rig.session.chooseWeightEntry(other, for: entry)
        try rig.log("45", "10", sets[0])
        let total = try #require(sets[0].weightValue)
        try rig.session.chooseWeightEntry(way, for: entry)
        try rig.session.toggleCompletion(of: sets[0])
        #expect(sets.allSatisfy { $0.weightEntry == way } && sets[0].weightValue == total)
        try rig.history.settleWeightEntry(of: entry)
        for set in sets {
            try rig.log("45", "10", set)
            #expect(try rig.stored(set).weightValue == (way == .perSide ? 90 : 45))
        }
        // All logged: the one opened again leads alone, as the switch showed.
        try rig.session.toggleCompletion(of: sets[1])
        #expect(sets[1].weightEntry == way)
    }

    @Test func aFailedUncheckChangesNothing() throws {
        let rig = try makeRig()
        let entry = try rig.today(), sets = rig.sets(entry)
        try rig.log("45", "10", sets[0])
        sets[0].weightEntry = nil // an old set: opening it would turn the card to totals
        try rig.context.save()
        var failing = rig.session
        failing.persist = { _ in throw SaveFailed() }
        #expect(throws: SaveFailed.self) { try failing.toggleCompletion(of: sets[0]) }
        #expect(sets[0].completedAt != nil && sets[1].weightEntry == .perSide && !rig.context.hasChanges)
    }

    @Test func anOldGreyNumberInAnOpenCardGoes() throws {
        let rig = try makeRig()
        let entry = try rig.today(drafts: 3), sets = rig.sets(entry)
        for set in sets {
            (set.weightEntry, set.weightValue, set.normalizedKg, set.reps) = (nil, 45, 45 * WeightMath.kilogramsPerPound, 10)
            set.prefilledAt = .now
        }
        (sets[1].weightSource, sets[1].repsSource, sets[1].prefilledAt) = (.lastTime, .own, nil)
        try rig.context.save()
        try rig.history.settleWeightEntry(of: entry)
        #expect(sets.allSatisfy { $0.weightValue == nil && $0.normalizedKg == nil && $0.weightEntry == .perSide })
        #expect(PlateLoading.isSettled(entry))
        #expect(sets.map(\.reps) == [nil, 10, nil], "reps the user typed stay")
        #expect(sets[1].repsSource == .own)
    }

    // MARK: Last time, and what the machine remembers

    @Test func lastTimesSidesAreSuggested() throws {
        let rig = try makeRig()
        try rig.past([(90, 10), (95, 8)], .perSide, on: rig.plates, day: 1)
        let entry = try rig.today(drafts: 3), sets = rig.sets(entry)
        #expect(texts(sets) == ["45", "47.5", ""] && sets.allSatisfy { $0.weightReading == .perSide })
        #expect(sets[0].suggestions == [.weight: .lastTime, .reps: .lastTime] && sets[0].weightValue == 90)
        let last = try #require(try rig.history.reference(for: sets[1]))
        #expect(last.perSideLabel(in: .lb) == "47.5/side × 8" && last.perSideLabel(in: .kg) == "47.5 lb/side × 8")
        #expect(last.spokenPerSideLabel == "47.5 lb per side × 8, 95 lb × 8")
    }

    @Test func theMachineStartsAsItWasLastUsed() throws {
        let rig = try makeRig()
        try rig.past([(90, 10)], .perSide, on: rig.plates, day: 1)
        try rig.past([(50, 10)], .total, on: rig.plates, day: 2)
        try rig.past([(45, 10)], nil, on: rig.plates, day: 3)
        let entry = try rig.today(drafts: 3)
        #expect(rig.sets(entry).allSatisfy { $0.weightEntry == .total }, "also the sets last time does not have")
        #expect(rig.sets(try rig.today(rig.otherPlates))[0].weightEntry == .perSide, "another machine")
        // A station: this exercise's own way first, else the machine's.
        #expect(rig.sets(try rig.today(exercise: rig.row))[0].weightEntry == .total)
        try rig.past([(80, 10)], .perSide, on: rig.plates, exercise: rig.row, day: 1)
        #expect(rig.sets(try rig.today(exercise: rig.row))[0].weightEntry == .perSide)
    }

    /// Last time one set was logged each way: the card reads one way, and the weights are the same.
    @Test func oneCardReadsOneWay() throws {
        let rig = try makeRig()
        let old = try rig.past([(90, 10), (100, 8)], .perSide, on: rig.plates, day: 1)
        rig.sets(old)[1].weightEntry = .total
        let sets = rig.sets(try rig.today())
        #expect(sets.allSatisfy { $0.weightEntry == .total } && sets.map(\.weightValue) == [90, 100])
    }

    // MARK: The switch

    @Test func theSwitchReadsTheSameWeightAgain() throws {
        let rig = try makeRig()
        try rig.past([(90, 10), (90, 8), (95, 6)], .perSide, on: rig.plates, day: 1)
        let entry = try rig.today(drafts: 3), sets = rig.sets(entry)
        try rig.session.toggleCompletion(of: sets[0])
        try rig.session.commitPerSide("50", for: sets[1])
        try rig.session.chooseWeightEntry(.total, for: entry)
        #expect(texts(sets) == ["45", "100", "95"], "the logged set stays as it was entered")
        #expect(sets.map(\.weightValue) == [90, 100, 95])
        #expect(sets[2].suggestions[.weight] == .lastTime && sets[1].suggestions == [.reps: .lastTime], "whose they are does not change")
        try rig.history.prefillDrafts(of: entry)
        #expect(try rig.history.applyPrefill(try #require(try rig.history.reference(for: sets[2])), to: sets[2], isDirty: false))
        #expect(sets[2].weightEntry == .total, "last time does not switch it back")
        try rig.session.commitPerSide("60", for: sets[2])
        #expect(sets[2].weightValue == 60)
        #expect(try rig.stored(sets[2]).weightEntry == .total)
    }

    @Test func addSetFollowsTheCard() throws {
        let rig = try makeRig()
        let entry = try rig.today(drafts: 1)
        try rig.log("45", "10", rig.sets(entry)[0])
        let second = try rig.session.addSet(to: entry)
        #expect(second.weightValue == 90 && second.weightEntry == .perSide && second.suggestions[.weight] == .setBefore)
        try rig.session.chooseWeightEntry(.total, for: entry)
        let third = try rig.session.addSet(to: entry)
        #expect(third.weightValue == 90 && third.weightEntry == .total, "carried from a set of one side, read as the open ones")
        for set in [second, third] { try rig.session.toggleCompletion(of: set) }
        // All logged: the switch is about the next set, so it adds it, as picking a bar does.
        try rig.session.chooseWeightEntry(.perSide, for: entry)
        #expect(rig.sets(entry).map(\.weightEntry) == [.perSide, .total, .total, .perSide])
        #expect(LiveSetRow.weightFieldText(for: rig.sets(entry)[3]) == "45")
    }

    @Test func theOtherUnitIsStillOneSide() throws {
        let rig = try makeRig()
        let set = rig.sets(try rig.today(drafts: 1))[0]
        try rig.session.toggleUnit(of: set, typed: "20")
        #expect(set.weightValue == 40 && set.weightUnit == .kg && set.normalizedKg == 40)
        try rig.session.toggleUnit(of: set)
        #expect(set.weightValue == 40 && set.weightUnit == .lb && LiveSetRow.weightFieldText(for: set) == "20")
    }

    // MARK: Other equipment

    @Test func anotherMachineTakesItsOwnWay() throws {
        let rig = try makeRig()
        try rig.past([(90, 10), (90, 8)], .perSide, on: rig.plates, day: 1)
        try rig.past([(70, 10)], .total, on: rig.otherPlates, day: 2)
        let entry = try rig.today(), sets = rig.sets(entry)
        #expect(try rig.session.chooseEquipment(for: entry, machine: rig.otherPlates, freeWeightTag: nil) === entry)
        #expect(sets.allSatisfy { $0.weightValue == nil && $0.weightEntry == .total })
        try rig.session.chooseEquipment(for: entry, machine: rig.pins, freeWeightTag: nil)
        #expect(sets.allSatisfy { $0.weightEntry == nil && $0.weightReading == .total })
        try rig.session.chooseEquipment(for: entry, machine: nil, freeWeightTag: .barbell)
        #expect(sets.allSatisfy { $0.weightEntry == nil })
    }

    @Test func aTypedWeightKeepsItsTotalOnAnotherMachine() throws {
        let rig = try makeRig()
        let entry = try rig.today(), sets = rig.sets(entry)
        try rig.session.commitPerSide("45", for: sets[0])
        try rig.session.chooseEquipment(for: entry, machine: rig.otherPlates, freeWeightTag: nil)
        #expect(texts(sets) == ["45", ""] && sets[0].weightValue == 90 && sets.allSatisfy { $0.weightEntry == .perSide })
        try rig.session.chooseEquipment(for: entry, machine: rig.pins, freeWeightTag: nil)
        #expect(texts(sets) == ["90", ""] && sets[0].weightValue == 90)
        try rig.session.chooseEquipment(for: entry, machine: rig.plates, freeWeightTag: nil)
        #expect(texts(sets) == ["45", ""] && sets[0].weightValue == 90 && sets.allSatisfy { $0.weightEntry == .perSide })
    }

    /// codex-review-03 #6: the machine moved to decides, not the way the sets came with; in place and into a new card.
    @Test(arguments: [false, true])
    func aTypedSetTakesTheOtherMachinesWay(frozen: Bool) throws {
        let rig = try makeRig()
        try rig.past([(70, 10)], .perSide, on: rig.plates, day: 1)
        try rig.past([(70, 10)], .total, on: rig.otherPlates, day: 2)
        let entry = try rig.today(drafts: 3), sets = rig.sets(entry)
        if frozen { try rig.log("45", "10", sets[2]) }
        try rig.session.commitPerSide("25", for: sets[0])
        let moved = try rig.session.chooseEquipment(for: entry, machine: rig.otherPlates, freeWeightTag: nil)
        #expect((moved === entry) == !frozen && sets[0].entry === moved)
        #expect(texts([sets[0], sets[1]]) == ["50", ""] && sets[0].weightValue == 50)
        #expect(rig.sets(moved).allSatisfy { $0.weightEntry == .total })
        let back = try rig.session.chooseEquipment(for: moved, machine: rig.plates, freeWeightTag: nil)
        #expect(texts([sets[0], sets[1]]) == ["25", ""] && rig.sets(back).allSatisfy { $0.weightEntry == .perSide })
    }

    @Test func aFrozenCardSplitsWithTheRightWay() throws {
        let rig = try makeRig()
        try rig.past([(70, 10)], .total, on: rig.otherPlates, day: 2)
        let entry = try rig.today()
        try rig.log("45", "10", rig.sets(entry)[0])
        let moved = try rig.session.chooseEquipment(for: entry, machine: rig.otherPlates, freeWeightTag: nil)
        #expect(moved !== entry && rig.sets(moved).allSatisfy { $0.weightEntry == .total })
        #expect(rig.sets(entry)[0].weightEntry == .perSide && rig.sets(entry)[0].weightValue == 90)
        // Another grip on the same machine: the way chosen here goes along, also when the new card starts with a new set.
        let grip = ExercisePreset(name: "Narrow", order: 0, exercise: rig.press)
        rig.context.insert(grip)
        try rig.session.toggleCompletion(of: rig.sets(entry)[0])
        try rig.session.chooseWeightEntry(.total, for: entry)
        try rig.session.toggleCompletion(of: rig.sets(entry)[0])
        let gripped = try rig.session.choosePreset(grip, for: entry)
        #expect(gripped !== entry && rig.sets(gripped).map(\.weightEntry) == [.total])
    }

    @Test func theCategoryIsEditedDuringTheWorkout() throws {
        let rig = try makeRig()
        try rig.past([(100, 10), (100, 8), (100, 6)], nil, on: rig.pins, day: 1)
        let entry = try rig.today(rig.pins, drafts: 3), sets = rig.sets(entry)
        #expect(texts(sets) == ["100", "100", "100"])
        try rig.session.commitPerSide("110", for: sets[0])
        rig.pins.equipmentType = .plateLoaded
        try rig.history.settleWeightEntry(of: entry)
        #expect(texts(sets) == ["110", "", ""] && sets.allSatisfy { $0.weightReading == .total }, "last time's go")
        #expect(sets.allSatisfy { $0.weightEntry == .total }, "typed as a total today, so it is known")
        try rig.session.chooseWeightEntry(.perSide, for: entry)
        #expect(texts(sets) == ["55", "", ""] && sets[0].weightValue == 110)
        try rig.session.commitReps("5", for: sets[0])
        try rig.session.toggleCompletion(of: sets[0])

        rig.pins.equipmentType = .selectorized
        #expect(sets[0].weightReading == .perSide, "logged: as it was entered")
        #expect(sets[1].weightReading == .total, "at once, before anything is saved")
        try rig.log("60", "8", sets[1])
        #expect(sets[1].weightValue == 60 && sets[1].weightEntry == nil, "never logged as one side; kept for plate-loaded only")
        try rig.history.settleWeightEntry(of: entry)
        #expect(sets[2].weightEntry == nil)
        try rig.session.finish(try #require(entry.workout))
        #expect(sets[0].weightEntry == .perSide && sets[1].weightEntry == nil)
    }

    /// codex-review-03b #2: one side, away from plate-loaded and back, over a relaunch: the weight typed today is never lost.
    @Test func aTypedWeightSurvivesTheCategoryEditedAwayAndBack() throws {
        let rig = try makeRig()
        let entry = try rig.today(), sets = rig.sets(entry)
        try rig.session.commitPerSide("55", for: sets[0])
        rig.plates.equipmentType = .selectorized
        try rig.history.settleWeightEntry(of: entry)
        #expect(try texts(sets) == ["110", ""] && rig.stored(sets[0]).weightEntry == .total)
        rig.plates.equipmentType = .plateLoaded
        try rig.context.save()
        let context = ModelContext(rig.container), id = entry.persistentModelID
        let reopened = try #require(try context.fetch(FetchDescriptor<ExerciseEntry>()).first { $0.persistentModelID == id })
        try PerformanceHistory(context: context).settleWeightEntry(of: reopened)
        try WorkoutSession(context: context).chooseWeightEntry(.perSide, for: reopened)
        #expect(texts(WorkoutSession.orderedSets(of: reopened)) == ["55", ""])
        #expect(WorkoutSession.orderedSets(of: reopened)[0].weightValue == 110)
    }

    /// codex-review-03b #1: an old number stays unknown across equipment that does not ask, in place and into a new card; one typed
    /// on the way is known.
    @Test(arguments: [false, true], [false, true])
    func anOldNumberIsNotMadeKnownByAnotherMachine(frozen: Bool, typedOnTheWay: Bool) throws {
        let rig = try makeRig()
        let entry = try rig.today(drafts: 3), set = rig.sets(entry)[0]
        if frozen { try rig.log("45", "10", rig.sets(entry)[2]) }
        (set.weightValue, set.normalizedKg, set.reps) = (60, 60 * WeightMath.kilogramsPerPound, 10)
        (set.weightEntry, set.weightSource, set.repsSource, set.prefilledAt) = (nil, nil, nil, nil)
        try rig.context.save()
        let onPins = try rig.session.chooseEquipment(for: entry, machine: rig.pins, freeWeightTag: nil)
        #expect(set.weightEntry == nil && LiveSetRow.weightFieldText(for: set) == "60")
        if typedOnTheWay { try rig.session.commitPerSide("60", for: set) }
        var failing = rig.session
        failing.persist = { _ in throw SaveFailed() }
        #expect(throws: SaveFailed.self) { try failing.chooseEquipment(for: onPins, machine: rig.otherPlates, freeWeightTag: nil) }
        #expect(set.weightEntry == (typedOnTheWay ? .total : nil) && set.weightValue == 60)
        let moved = try rig.session.chooseEquipment(for: onPins, machine: rig.otherPlates, freeWeightTag: nil)
        #expect(set.entry === moved && set.weightValue == 60)
        #expect(try rig.stored(set).weightEntry == (typedOnTheWay ? .perSide : nil))
        #expect(LiveSetRow.weightFieldText(for: set) == (typedOnTheWay ? "30" : "60"))
        #expect(rig.sets(moved).allSatisfy { $0.weightReading == (typedOnTheWay ? .perSide : .total) })
    }

    /// codex-review-03b #3: One side empties an old weight the user typed, not the reps beside it, and nothing fills it again.
    /// `prefilledAt` nil and no sources: how build 24 stored a typed pair.
    @Test func oneSideEmptiesOnlyTheOldWeight() throws {
        let rig = try makeRig()
        try rig.past([(90, 8), (90, 8)], .perSide, on: rig.plates, day: 1)
        let entry = try rig.today(), sets = rig.sets(entry)
        for set in sets {
            (set.weightValue, set.normalizedKg, set.reps) = (60, 60 * WeightMath.kilogramsPerPound, 10)
            (set.weightEntry, set.weightSource, set.repsSource) = (nil, nil, nil)
        }
        (sets[0].prefilledAt, sets[1].prefilledAt) = (nil, .now)
        try rig.context.save()
        try rig.session.chooseWeightEntry(.perSide, for: entry)
        #expect(sets[0].weightValue == nil && sets[0].reps == 10 && sets[0].suggestions.isEmpty, "typed")
        #expect(sets[1].weightValue == nil && sets[1].reps == nil, "grey: both go")
        for set in sets {
            let last = try #require(try rig.history.reference(for: set))
            _ = try rig.history.applyPrefill(last, to: set, isDirty: false)
        }
        try rig.history.prefillDrafts(of: entry)
        #expect(try rig.stored(sets[0]).weightValue == nil && sets[0].reps == 10 && texts(sets) == ["", "45"])
    }

    /// The mark on a total typed on other equipment is an open set's: not in the exports, and gone once logged.
    @Test func otherEquipmentStoresNothingOnceLogged() throws {
        let rig = try makeRig()
        rig.pins.equipmentType = .rackOrSmith
        let entry = try rig.today(rig.pins), sets = rig.sets(entry)
        try rig.log("100", "10", sets[0])
        try rig.session.chooseBar(weight: 45, unit: .lb, for: entry)
        try rig.log("45", "10", sets[1])
        func exported() throws -> [WeightEntry?] {
            try ExportCollector(appVersion: "test").snapshot(from: rig.context).workouts.flatMap(\.entries).flatMap(\.sets).map(\.weightEntry)
        }
        #expect(try exported() == [nil, nil] && sets.allSatisfy { $0.weightEntry == nil })
        let open = try rig.session.addSet(to: entry)
        try rig.session.commitPerSide("50", for: open)
        #expect(try open.weightEntry == .total && exported() == [nil, nil, nil])
        try rig.session.finish(try #require(entry.workout))
        #expect(sets.map(\.weightValue) == [100, 135] && sets.allSatisfy { $0.weightEntry == nil })
        #expect(try exported() == [nil, nil])
    }

    /// codex-review-03c #3: how a set was entered is what it was logged as, whichever side of Finish the category is edited.
    @Test(arguments: [false, true])
    func theCategoryEditedAroundFinishChangesNoLoggedSet(beforeFinish: Bool) throws {
        let rig = try makeRig()
        rig.pins.equipmentType = .rackOrSmith
        let onRack = try rig.today(rig.pins, drafts: 1), rackSet = rig.sets(onRack)[0], workout = try #require(onRack.workout)
        try rig.session.chooseBar(weight: 45, unit: .lb, for: onRack)
        try rig.log("45", "10", rackSet)
        let onPlates = try rig.session.addEntry(for: rig.row, to: workout, machine: rig.plates), plateSet = rig.sets(onPlates)[0]
        try rig.session.chooseWeightEntry(.total, for: onPlates)
        try rig.log("90", "10", plateSet)
        func edit() throws {
            (rig.pins.equipmentType, rig.plates.equipmentType) = (.plateLoaded, .selectorized)
            try rig.context.save()
        }
        if beforeFinish { try edit() }
        try rig.session.finish(workout)
        if !beforeFinish { try edit() }
        #expect(try rig.stored(rackSet).weightEntry == nil && rackSet.weightValue == 135 && rackSet.barWeightValue == 45)
        #expect(try rig.stored(plateSet).weightEntry == .total && plateSet.weightValue == 90)
        let snapshot = try ExportCollector(appVersion: "test").snapshot(from: rig.context)
        let sets = snapshot.workouts.flatMap(\.entries).flatMap(\.sets)
        #expect(sets.first { $0.id == rackSet.id }?.weightEntry == nil && sets.first { $0.id == plateSet.id }?.weightEntry == .total)
        let ways = ExportCSV.render(snapshot).components(separatedBy: ExportCSV.lineTerminator).dropFirst()
            .filter { !$0.isEmpty }.map { $0.components(separatedBy: ",").last }
        #expect(ways.sorted { ($0 ?? "") < ($1 ?? "") } == ["", "total"])
        // No choice was ever made on the rack: its next card starts on one side, with nothing suggested.
        let next = try rig.today(rig.pins, drafts: 1)
        #expect(rig.sets(next)[0].weightEntry == .perSide && texts(rig.sets(next)) == [""])
    }

    /// codex-review-03c #2: a bar picked for an old number does not tell what the number meant.
    @Test(arguments: [false, true], [false, true])
    func aBarDoesNotMakeAnOldNumberKnown(repsCorrected: Bool, logged: Bool) throws {
        let rig = try makeRig()
        rig.pins.equipmentType = .rackOrSmith
        let entry = try rig.today(drafts: 1), set = rig.sets(entry)[0]
        (set.weightValue, set.normalizedKg, set.reps) = (60, 60 * WeightMath.kilogramsPerPound, 10)
        (set.weightEntry, set.weightSource, set.repsSource, set.prefilledAt) = (nil, nil, nil, nil)
        try rig.context.save()
        try rig.session.chooseEquipment(for: entry, machine: rig.pins, freeWeightTag: nil)
        try rig.session.chooseBar(weight: 40, unit: .lb, for: entry)
        if repsCorrected { try rig.session.commitReps("9", for: set) }
        #expect(set.weightValue == 60 && set.weightEntry == nil && LiveSetRow.weightFieldText(for: set) == "10")
        if logged { try rig.session.toggleCompletion(of: set) }
        rig.pins.equipmentType = .plateLoaded
        try rig.context.save()
        guard logged else {
            try rig.history.settleWeightEntry(of: entry)
            #expect(LiveSetRow.weightFieldText(for: set) == "60" && set.weightEntry == nil && set.weightReading == .total)
            return
        }
        // Add Set, the switch with every set logged, and a preset's numbers.
        let added = try rig.session.addSet(to: entry)
        #expect(added.weightValue == nil && added.reps == nil)
        let grip = ExercisePreset(name: "Narrow", order: 0, exercise: rig.press)
        rig.context.insert(grip)
        added.markFilled(from: .setBefore)
        #expect(try rig.session.adoptPreset(grip, forLoggedSetsOf: entry) && added.weightValue == nil)
        try rig.session.deleteSet(added)
        try rig.session.chooseWeightEntry(.perSide, for: entry)
        #expect(texts(rig.sets(entry)) == ["10", ""] && rig.sets(entry)[1].reps == nil && rig.sets(entry)[1].weightReading == .perSide)
        // Nor next time.
        try rig.session.finish(try #require(entry.workout))
        #expect(texts(rig.sets(try rig.today(rig.pins))) == ["", ""])
    }

    /// codex-review-03d #3: a logged set corrected in its row, the weight or the unit, keeps the way it was logged with. On a bar it got
    /// one, and next time, on the machine now plate-loaded, 45 was logged as 135.
    @Test(arguments: [EquipmentCategory.rackOrSmith, .selectorized, .plateLoaded], [false, true])
    func correctingALoggedSetKeepsItsWay(category: EquipmentCategory, byUnit: Bool) throws {
        let rig = try makeRig()
        rig.pins.equipmentType = category
        let entry = try rig.today(rig.pins, drafts: 1), set = rig.sets(entry)[0]
        if category == .rackOrSmith { try rig.session.chooseBar(weight: 45, unit: .lb, for: entry) }
        if category == .plateLoaded { try rig.session.chooseWeightEntry(.total, for: entry) }
        try rig.log("45", "10", set)
        if byUnit { try rig.session.toggleUnit(of: set, typed: "50") } else { try rig.session.commitPerSide("50", for: set) }
        let way: WeightEntry? = category == .plateLoaded ? .total : nil
        #expect(try rig.stored(set).weightEntry == way)
        if !byUnit { #expect(set.weightValue == (category == .rackOrSmith ? 145 : 50)) }
        try rig.session.finish(try #require(entry.workout))
        let snapshot = try ExportCollector(appVersion: "test").snapshot(from: rig.context)
        #expect(snapshot.workouts.flatMap(\.entries).flatMap(\.sets).map(\.weightEntry) == [way])
        #expect(ExportCSV.render(snapshot).components(separatedBy: ExportCSV.lineTerminator)[1].hasSuffix(",\(way?.rawValue ?? "")"))

        rig.pins.equipmentType = .plateLoaded
        try rig.context.save()
        let next = try rig.today(rig.pins, drafts: 1), draft = rig.sets(next)[0]
        #expect(draft.barWeightValue == nil && draft.weightEntry == (way ?? .perSide))
        if way == nil { #expect(draft.weightValue == nil && draft.reps == nil) }
        try rig.session.chooseWeightEntry(.total, for: next)
        try rig.log("45", "10", draft)
        #expect(try rig.stored(draft).weightValue == 45 && draft.weightEntry == .total)
    }

    /// Nor would a bar set that did say a way, whatever wrote it.
    @Test func aBarSetIsNeverReadAsPlates() throws {
        let rig = try makeRig()
        let old = rig.sets(try rig.past([(135, 10)], .total, on: rig.plates, day: 1))[0]
        (old.barWeightValue, old.barNormalizedKg) = (45, 45 * WeightMath.kilogramsPerPound)
        try rig.context.save()
        let set = rig.sets(try rig.today(drafts: 1))[0]
        #expect(set.weightValue == nil && set.barWeightValue == nil && set.weightEntry == .perSide)
    }

    /// The machine was a rack: a total typed on a bar, still open, is known.
    @Test func aRackThatBecomesPlateLoadedLosesTheBar() throws {
        let rig = try makeRig()
        rig.plates.equipmentType = .rackOrSmith
        let entry = try rig.today(drafts: 1), set = rig.sets(entry)[0]
        try rig.session.chooseBar(weight: 45, unit: .lb, for: entry)
        try rig.session.commitPerSide("45", for: set)
        rig.plates.equipmentType = .plateLoaded
        try rig.history.settleWeightEntry(of: entry)
        #expect(set.barWeightValue == nil && set.weightValue == 135 && set.weightEntry == .total)
        try rig.session.chooseWeightEntry(.perSide, for: entry)
        #expect(LiveSetRow.weightFieldText(for: set) == "67.5", "known, so it can be read either way")
    }

    // MARK: Whole or not at all

    /// codex-review-03c #4: a card that is settled is not written again after a Done, on any equipment. Saves counted as posted.
    @Test(arguments: [EquipmentCategory.selectorized, .rackOrSmith, .plateLoaded])
    func aSettledCardIsNotWrittenAfterDone(category: EquipmentCategory) throws {
        func saves(emptySibling: Bool) throws -> Int {
            let rig = try makeRig()
            rig.pins.equipmentType = category
            let next = try rig.today(rig.pins, drafts: emptySibling ? 2 : 1), workout = try #require(next.workout)
            try rig.session.commitPerSide("110", for: rig.sets(next)[0])
            try rig.session.commitReps("5", for: rig.sets(next)[0])
            let first = try rig.session.addEntry(for: rig.row, to: workout, freeWeightTag: .dumbbell), row = rig.sets(first)[0]
            (first.order, next.order) = (0, 1)
            try rig.session.commitWeight("30", for: row)
            try rig.session.commitReps("10", for: row)
            var saves = 0
            let observer = NotificationCenter.default.addObserver(
                forName: ModelContext.didSave, object: rig.context, queue: nil) { _ in saves += 1 }
            defer { NotificationCenter.default.removeObserver(observer) }
            #expect(commands(rig).performLogSet(card(row, workout: workout)))
            return saves
        }
        #expect(try saves(emptySibling: true) == saves(emptySibling: false))
    }

    /// Saves while the store itself refuses the write. A closure that throws first never reaches Core Data, which can keep what it was
    /// handed and write it with a later save (codex-review-03d #1, 03e #1).
    private func saveRefusedByTheStore(_ context: ModelContext) throws {
        let url = try #require(context.container.configurations.first?.url)
        var refusing: [NSPersistentStore] = []
        let observer = NotificationCenter.default.addObserver(
            forName: .NSManagedObjectContextWillSave, object: nil, queue: nil) { note in
            let stores = (note.object as? NSManagedObjectContext)?.persistentStoreCoordinator?.persistentStores ?? []
            for store in stores where store.url == url && !store.isReadOnly {
                store.isReadOnly = true
                refusing.append(store)
            }
        }
        defer {
            NotificationCenter.default.removeObserver(observer)
            for store in refusing { store.isReadOnly = false }
        }
        try context.save()
        Issue.record("the store took the write")
    }

    /// codex-review-03e #1: the store refuses One side, which empties old numbers; the next save, of something else and with nothing
    /// read in between, must not write that. The store read by another container.
    @Test(arguments: [false, true], [false, true])
    func aSwitchTheStoreRefusesIsNeverWritten(known: Bool, laterSaveIsNotes: Bool) throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("refused-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("test.store")
        let rig = try makeRig(at: url)
        let entry = try rig.today(drafts: 3), sets = rig.sets(entry), workout = try #require(entry.workout)
        try rig.session.chooseWeightEntry(.total, for: entry)
        for (set, reps) in zip(sets, [10, 8]) {
            try rig.session.commitWeight("60", for: set)
            try rig.session.commitReps("\(reps)", for: set)
            if !known { (set.weightEntry, set.weightSource, set.repsSource) = (nil, nil, nil) }
        }
        try rig.context.save()
        var refused = rig.session
        refused.persist = saveRefusedByTheStore
        #expect(throws: (any Error).self) { try refused.chooseWeightEntry(.perSide, for: entry) }
        if laterSaveIsNotes { try rig.session.commitNotes("Later", for: workout) } else { try rig.session.commitReps("12", for: sets[2]) }

        let schema = WorkoutTrackerStore.schema
        let other = try ModelContainer(for: schema, configurations: [ModelConfiguration(schema: schema, url: url)])
        let stored = try ModelContext(other).fetch(FetchDescriptor<SetRecord>()).sorted { $0.order < $1.order }
        #expect(stored.map(\.weightValue) == [60, 60, nil] && stored.map(\.reps) == [10, 8, laterSaveIsNotes ? nil : 12])
        #expect(stored.map(\.weightEntry) == (known ? [.total, .total, .total] : [nil, nil, .total]))
        #expect(sets.map(\.weightValue) == [60, 60, nil], "and the screen shows the same")
        try rig.session.chooseWeightEntry(.perSide, for: entry)
        #expect(texts(sets) == (known ? ["30", "30", ""] : ["", "", ""]), "asked again, it is done")
    }

    @Test func aFailedSwitchChangesNothing() throws {
        let rig = try makeRig()
        try rig.past([(90, 10), (90, 8)], .perSide, on: rig.plates, day: 1)
        let entry = try rig.today()
        var failing = rig.session
        failing.persist = { _ in throw SaveFailed() }
        #expect(throws: SaveFailed.self) { try failing.chooseWeightEntry(.total, for: entry) }
        #expect(rig.sets(entry).allSatisfy { $0.weightEntry == .perSide && $0.weightValue == 90 })
        #expect(throws: SaveFailed.self) { try failing.chooseEquipment(for: entry, machine: rig.pins, freeWeightTag: nil) }
        #expect(rig.sets(entry).allSatisfy { $0.weightEntry == .perSide && $0.weightValue == 90 } && entry.machine === rig.plates)
        for set in rig.sets(entry) { try rig.session.toggleCompletion(of: set) }
        #expect(throws: SaveFailed.self) { try failing.chooseWeightEntry(.total, for: entry) }
        #expect(rig.sets(entry).count == 2, "the new set is taken back")
        #expect(entry.machine === rig.plates && entry.exercise === rig.press)
    }

    // MARK: The Lock Screen, History and the exports

    @Test func anOldLockScreenCardDoesNotLogAfterTheSwitch() throws {
        let rig = try makeRig()
        try rig.past([(90, 10)], .perSide, on: rig.plates, day: 1)
        let entry = try rig.today(drafts: 1), set = rig.sets(entry)[0]
        let before = WorkoutActivityContent.logFingerprint(of: set)
        try rig.session.chooseWeightEntry(.total, for: entry)
        #expect(WorkoutActivityContent.logFingerprint(of: set) != before)
    }

    private func commands(_ rig: Rig) -> WorkoutActivityCommands {
        let commands = WorkoutActivityCommands(
            coordinator: WorkoutHeartRateCoordinator(), activity: WorkoutActivityController(presenter: SilentWorkoutActivityPresenter()),
            attachRuntime: { _, _ in })
        commands.use(rig.container)
        return commands
    }

    private func card(_ set: SetRecord, workout: Workout) -> WorkoutActivityShownSet {
        WorkoutActivityShownSet(workoutID: workout.id, setID: set.id, fingerprint: WorkoutActivityContent.logFingerprint(of: set))
    }

    /// codex-review-03 #5: the cached card is made again after the switch or a bar, and its Done then logs; the one before does not.
    @Test func theCardIsMadeAgainAfterTheSwitch() throws {
        let rig = try makeRig()
        try rig.past([(90, 10)], .perSide, on: rig.plates, day: 1)
        let entry = try rig.today(drafts: 1), set = rig.sets(entry)[0], workout = try #require(entry.workout)
        let key = ActiveWorkoutView.inputs(of: workout), before = card(set, workout: workout)
        #expect(ActiveWorkoutView.inputs(of: workout) == key)
        try rig.session.chooseWeightEntry(.total, for: entry)
        #expect(ActiveWorkoutView.inputs(of: workout) != key)
        let commands = commands(rig)
        #expect(!commands.performLogSet(before) && set.completedAt == nil)
        #expect(commands.performLogSet(card(set, workout: workout)) && set.weightValue == 90 && set.weightEntry == .total)

        rig.pins.equipmentType = .rackOrSmith
        let rack = try rig.today(rig.pins, drafts: 1)
        try rig.session.commitWeight("135", for: rig.sets(rack)[0])
        let noBar = ActiveWorkoutView.inputs(of: try #require(rack.workout))
        try rig.session.chooseBar(weight: 45, unit: .lb, for: rack)
        #expect(ActiveWorkoutView.inputs(of: try #require(rack.workout)) != noBar)
    }

    /// codex-review-03 #2: a full card from before the update, never drawn since. Its old numbers have no Done and are not logged by a
    /// card shown before; one the user typed is.
    @Test func doneNeverLogsAnOldSuggestion() throws {
        let rig = try makeRig()
        let entry = try rig.today(), sets = rig.sets(entry), workout = try #require(entry.workout)
        func makeOld() throws {
            for set in sets {
                (set.weightEntry, set.weightValue, set.normalizedKg, set.reps) = (nil, 60, 60 * WeightMath.kilogramsPerPound, 10)
                (set.weightSource, set.repsSource, set.prefilledAt) = (nil, nil, .now)
            }
            try rig.context.save()
        }
        try makeOld()
        let next = try #require(WorkoutActivityContent.nextSet(in: workout, restEntryID: nil))
        #expect(!next.isLoggable && next.weight == nil && next.reps == nil && !next.line.contains("60"))
        #expect(!WorkoutSession.isLoggable(sets[0]) && !WorkoutSession.isLoggable(sets[0], typedWeight: nil, typedReps: "8", loadType: .weighted))
        #expect(throws: WorkoutSessionError.self) { try rig.session.toggleCompletion(of: sets[0]) }
        let commands = commands(rig)
        #expect(!commands.performLogSet(card(sets[0], workout: workout)))
        #expect(sets.allSatisfy { $0.completedAt == nil && $0.weightValue == nil && $0.reps == nil && $0.weightEntry == .perSide })

        // The next exercise's card is full, so nothing in it is empty: settled all the same after a Done.
        try makeOld()
        let first = try rig.session.addEntry(for: rig.row, to: workout, freeWeightTag: .dumbbell), row = rig.sets(first)[0]
        (first.order, entry.order) = (0, 1)
        try rig.session.commitWeight("30", for: row)
        try rig.session.commitReps("10", for: row)
        #expect(commands.performLogSet(card(row, workout: workout)))
        #expect(sets.allSatisfy { $0.weightValue == nil && $0.weightEntry == .perSide })

        // Typed before the update: the user's own number, logged as the total it was typed as, and still of unknown meaning.
        (sets[0].weightEntry, sets[0].weightValue, sets[0].normalizedKg, sets[0].reps) = (nil, 60, 60 * WeightMath.kilogramsPerPound, 10)
        (sets[0].weightSource, sets[0].repsSource, sets[0].prefilledAt) = (.own, .own, nil)
        try rig.context.save()
        #expect(commands.performLogSet(card(sets[0], workout: workout)))
        #expect(sets[0].weightValue == 60 && sets[0].weightEntry == nil)
    }

    /// codex-review-03 #3: a preset named for the sets already logged does not carry an old number either.
    @Test func adoptingAPresetCarriesOnlyAKnownWeight() throws {
        for isOld in [false, true] {
            let rig = try makeRig()
            let grip = ExercisePreset(name: "Narrow", order: 0, exercise: rig.press)
            rig.context.insert(grip)
            let entry = try rig.today(), sets = rig.sets(entry)
            try rig.log("45", "10", sets[0])
            let draft = try rig.session.addSet(to: entry)
            if isOld { sets[0].weightEntry = nil }
            try rig.context.save()
            #expect(try rig.session.adoptPreset(grip, forLoggedSetsOf: entry))
            #expect(draft.weightValue == (isOld ? nil : 90) && draft.reps == (isOld ? nil : 10))
        }
    }

    @Test func historyShowsHowItWasLoaded() throws {
        let rig = try makeRig()
        let entry = try rig.past([(90, 10)], .perSide, on: rig.plates, day: 1), set = rig.sets(entry)[0]
        #expect(set.weightReading.breakdownLabel(total: 90, unit: .lb) == "45 × 2 = 90 lb")
        #expect(WeightReading.total.breakdownLabel(total: 90, unit: .lb) == nil)
        // codex-review-03 #7: the sum shown holds.
        #expect(WeightReading.perSide.breakdownLabel(total: 47.51, unit: .lb) == "23.755 × 2 = 47.51 lb")
        #expect(WeightReading.perSide.breakdownLabel(total: 47.5, unit: .lb) == "23.75 × 2 = 47.5 lb")
        #expect(WeightReading.perSide.breakdownLabel(total: 33.333333, unit: .lb) == "16.665 × 2 = 33.33 lb")
        #expect(WeightReading.bar(45).breakdownLabel(total: 92.51, unit: .lb) == "45 + 23.755 × 2 = 92.51 lb")
        // codex-review-03b #4: a half cent rounds as it is printed. Every sum adds up in decimals, bar or not.
        #expect(WeightReading.perSide.breakdownLabel(total: 64.085, unit: .lb) == "32.045 × 2 = 64.09 lb")
        #expect(WeightReading.bar(45).breakdownLabel(total: 64.085, unit: .lb) == "45 + 9.545 × 2 = 64.09 lb")
        for step in 0..<400 {
            let total = 50 + Double(step) * 0.005
            for (reading, bar) in [(WeightReading.perSide, Decimal(0)), (.bar(45), 45), (.bar(20.415), Decimal(string: "20.42")!)] {
                let label = try #require(reading.breakdownLabel(total: total, unit: .lb))
                let numbers = label.components(separatedBy: CharacterSet(charactersIn: "+×= lb")).compactMap { Decimal(string: $0) }
                #expect(bar + numbers[numbers.count - 3] * 2 == numbers[numbers.count - 1], "\(label)")
            }
        }
        #expect(HistoryEditing.apply(.init(reps: 10, weightValue: 100, weightUnit: .lb, setType: .working), to: set))
        #expect(set.weightValue == 100 && LiveSetRow.weightFieldText(for: set) == "50")
        #expect(HistoryEditing.addSet(to: entry, in: rig.context)?.weightEntry == .perSide)
        let old = try rig.past([(45, 10)], nil, on: rig.plates, day: 2)
        #expect(HistoryEditing.apply(.init(reps: 9, weightValue: 50, weightUnit: .lb, setType: .working), to: rig.sets(old)[0]))
        #expect(rig.sets(old)[0].weightEntry == nil && HistoryEditing.addSet(to: old, in: rig.context)?.weightEntry == nil)
    }

    @Test func bothExportsSayHowItWasEntered() throws {
        let rig = try makeRig()
        try rig.past([(90, 10)], .perSide, on: rig.plates, day: 1)
        try rig.past([(50, 10)], .total, on: rig.plates, day: 2)
        try rig.past([(45, 10)], nil, on: rig.plates, day: 3)
        let snapshot = try ExportCollector(appVersion: "test").snapshot(from: rig.context)
        let sets = snapshot.workouts.flatMap(\.entries).flatMap(\.sets)
        #expect(sets.map(\.weight) == [90, 50, 45] && sets.map(\.weightEntry) == [.perSide, .total, nil])
        let rows = ExportCSV.render(snapshot).components(separatedBy: ExportCSV.lineTerminator).filter { !$0.isEmpty }
        #expect(rows[0].hasSuffix(",weightEntry"))
        #expect(rows.dropFirst().map { $0.components(separatedBy: ",").last } == ["perSide", "total", ""])
        #expect(rows.dropFirst().allSatisfy { $0.contains(",strength,") })
    }
}
