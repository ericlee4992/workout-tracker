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

    private func makeRig() throws -> Rig {
        let schema = WorkoutTrackerStore.schema
        let container = try ModelContainer(for: schema, configurations: [ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)])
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
        #expect(sets[0].weightEntry == nil, "a logged set is never labelled")
        #expect(sets[1].weightEntry == .total && sets[1].weightValue == 45 && sets[2].weightEntry == .total)
        let added = try rig.session.addSet(to: entry)
        #expect(added.weightValue == 45 && added.weightReading == .total)

        // Now one side; un-completing the old set does not halve it.
        try rig.session.chooseWeightEntry(.perSide, for: entry)
        try rig.session.toggleCompletion(of: sets[0])
        #expect(sets[0].weightEntry == .total && LiveSetRow.weightFieldText(for: sets[0]) == "45")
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
        #expect(texts(sets) == ["90", ""] && sets.allSatisfy { $0.weightEntry == .total }, "typed as a total: not halved")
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
        #expect(texts(sets) == ["110", "", ""] && sets.allSatisfy { $0.weightEntry == .total }, "typed as a total; last time's go")
        try rig.session.chooseWeightEntry(.perSide, for: entry)
        #expect(texts(sets) == ["55", "", ""])
        try rig.session.commitReps("5", for: sets[0])
        try rig.session.toggleCompletion(of: sets[0])

        rig.pins.equipmentType = .selectorized
        #expect(sets[0].weightReading == .perSide, "logged: as it was entered")
        #expect(sets[1].weightReading == .total, "at once, before anything is saved")
        try rig.log("60", "8", sets[1])
        #expect(sets[1].weightValue == 60 && sets[1].weightEntry == nil, "never logged as one side")
        try rig.history.settleWeightEntry(of: entry)
        #expect(sets[2].weightEntry == nil)
    }

    /// The machine was a rack: a total typed on a bar is a total for certain.
    @Test func aRackThatBecomesPlateLoadedLosesTheBar() throws {
        let rig = try makeRig()
        rig.plates.equipmentType = .rackOrSmith
        let entry = try rig.today(drafts: 1), set = rig.sets(entry)[0]
        try rig.session.chooseBar(weight: 45, unit: .lb, for: entry)
        try rig.session.commitPerSide("45", for: set)
        rig.plates.equipmentType = .plateLoaded
        try rig.history.settleWeightEntry(of: entry)
        #expect(set.barWeightValue == nil && set.weightValue == 135 && LiveSetRow.weightFieldText(for: set) == "67.5")
    }

    // MARK: Whole or not at all

    @Test func aFailedSwitchChangesNothing() throws {
        let rig = try makeRig()
        try rig.past([(90, 10), (90, 8)], .perSide, on: rig.plates, day: 1)
        let entry = try rig.today()
        var failing = rig.session
        failing.persist = { _ in throw SaveFailed() }
        #expect(throws: SaveFailed.self) { try failing.chooseWeightEntry(.total, for: entry) }
        #expect(rig.sets(entry).allSatisfy { $0.weightEntry == .perSide && $0.weightValue == 90 } && !rig.context.hasChanges)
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

    @Test func historyShowsHowItWasLoaded() throws {
        let rig = try makeRig()
        let entry = try rig.past([(90, 10)], .perSide, on: rig.plates, day: 1), set = rig.sets(entry)[0]
        #expect(set.weightReading.breakdownLabel(total: 90, unit: .lb) == "45 × 2 = 90 lb")
        #expect(WeightReading.total.breakdownLabel(total: 90, unit: .lb) == nil)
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
