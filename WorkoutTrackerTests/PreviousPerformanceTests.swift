import Foundation
import SwiftData
import Testing
@testable import WorkoutTracker

struct PreviousPerformanceTests {
    private struct Rig {
        let context: ModelContext
        let session: WorkoutSession
        let history: PerformanceHistory
        let exercise: Exercise
        let model: EquipmentModel
        let gymA: Gym
        let gymB: Gym
        let machineA: MachineInstance
        let machineB: MachineInstance
        let machineNoHistory: MachineInstance
    }

    private func makeRig() throws -> Rig {
        let schema = WorkoutTrackerStore.schema
        let container = try ModelContainer(
            for: schema,
            configurations: [ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)])
        let context = ModelContext(container)
        let exercise = Exercise(name: "Chest Press", loadType: .weighted)
        let model = EquipmentModel(
            manufacturer: "Life Fitness", modelName: "Insignia",
            exerciseIDs: [exercise.id])
        let gymA = Gym(name: "Gym A", defaultUnit: .kg)
        let gymB = Gym(name: "Gym B", defaultUnit: .lb)
        let machineA = MachineInstance(label: "Press A", gym: gymA, model: model)
        let machineB = MachineInstance(label: "Press B", gym: gymB, model: model)
        let machineNoHistory = MachineInstance(label: "New Press", gym: gymA, model: model)
        for object in [exercise, model, gymA, gymB, machineA, machineB, machineNoHistory]
            as [any PersistentModel] {
            context.insert(object)
        }
        try context.save()
        return Rig(
            context: context,
            session: WorkoutSession(context: context),
            history: PerformanceHistory(context: context),
            exercise: exercise, model: model, gymA: gymA, gymB: gymB,
            machineA: machineA, machineB: machineB,
            machineNoHistory: machineNoHistory)
    }

    @discardableResult
    private func log(
        rig: Rig,
        gym: Gym?,
        machine: MachineInstance? = nil,
        tag: EquipmentTag? = nil,
        values: [(SetType, Double, WeightUnit, Int)],
        start: Date
    ) throws -> ExerciseEntry {
        let workout = try rig.session.startWorkout(at: gym, on: start)
        let entry = try rig.session.addEntry(
            for: rig.exercise, to: workout, machine: machine, freeWeightTag: tag)
        for (index, item) in values.enumerated() {
            let set = index == 0
                ? try #require(WorkoutSession.orderedSets(of: entry).first)
                : try rig.session.addSet(to: entry)
            set.type = item.0
            set.weightUnit = item.2
            try rig.session.commitWeight(String(item.1), for: set)
            try rig.session.commitReps(String(item.3), for: set)
            try rig.session.toggleCompletion(
                of: set, at: start.addingTimeInterval(TimeInterval(index + 1)))
        }
        try rig.session.finish(workout, at: start.addingTimeInterval(100))
        return entry
    }

    @Test func sameMachinePrefillStaysIncompleteAndCompletesInOneTap() throws {
        let rig = try makeRig()
        try log(
            rig: rig, gym: rig.gymA, machine: rig.machineA,
            values: [(.working, 60, .kg, 10)], start: Date(timeIntervalSince1970: 100))

        let workout = try rig.session.startWorkout(at: rig.gymA, on: Date(timeIntervalSince1970: 300))
        let entry = try rig.session.addEntry(for: rig.exercise, to: workout, machine: rig.machineA)
        let row = try #require(WorkoutSession.orderedSets(of: entry).first)
        let selected = try rig.history.prefill(for: row)
        let candidate = try #require(selected)
        #expect(candidate.displayLabel == "60 kg × 10")
        #expect(try rig.history.applyPrefill(candidate, to: row, isDirty: false))
        #expect(row.weightValue == 60)
        #expect(row.weightUnit == .kg)
        #expect(row.reps == 10)
        #expect(row.completedAt == nil)

        try rig.session.toggleCompletion(of: row, at: Date(timeIntervalSince1970: 301))
        #expect(row.completedAt == Date(timeIntervalSince1970: 301))
    }

    /// Floodlight L01/L03: a logged row keeps its PREVIOUS reference, but only a draft is
    /// ever seeded from it — the completed row's own numbers are never replaced.
    @Test func aCompletedRowKeepsItsReferenceButIsNeverPrefilled() throws {
        let rig = try makeRig()
        try log(
            rig: rig, gym: rig.gymA, machine: rig.machineA,
            values: [(.working, 60, .kg, 10)], start: Date(timeIntervalSince1970: 100))

        let workout = try rig.session.startWorkout(at: rig.gymA, on: Date(timeIntervalSince1970: 300))
        let entry = try rig.session.addEntry(for: rig.exercise, to: workout, machine: rig.machineA)
        let row = try #require(WorkoutSession.orderedSets(of: entry).first)
        row.weightUnit = .kg
        try rig.session.commitWeight("65", for: row)
        try rig.session.commitReps("8", for: row)
        try rig.session.toggleCompletion(of: row, at: Date(timeIntervalSince1970: 301))

        #expect(try rig.history.prefill(for: row) == nil)
        let reference = try #require(try rig.history.reference(for: row))
        #expect(reference.displayLabel == "60 kg × 10")
        #expect(try rig.history.applyPrefill(reference, to: row, isDirty: false) == false)
        #expect(row.weightValue == 65)
        #expect(row.reps == 8)
    }

    @Test func typeAwareOrdinalMatchingSkipsWarmups() throws {
        let rig = try makeRig()
        try log(
            rig: rig, gym: rig.gymA, machine: rig.machineA,
            values: [
                (.warmup, 20, .kg, 12),
                (.working, 50, .kg, 10),
                (.working, 55, .kg, 8),
                (.working, 60, .kg, 6),
            ],
            start: Date(timeIntervalSince1970: 100))

        let workout = try rig.session.startWorkout(at: rig.gymA, on: Date(timeIntervalSince1970: 300))
        let entry = try rig.session.addEntry(for: rig.exercise, to: workout, machine: rig.machineA)
        let first = try #require(WorkoutSession.orderedSets(of: entry).first)
        let second = try rig.session.addSet(to: entry)
        #expect(try rig.history.prefill(for: first)?.weightValue == 50)
        #expect(try rig.history.prefill(for: second)?.weightValue == 55)
    }

    /// D26: `drop` is its own sequence, exactly as warmup and working already
    /// are — the nth drop set matches the previous session's nth drop set,
    /// not its nth working set.
    @Test func typeAwareOrdinalMatchingTreatsDropSetsAsTheirOwnSequence() throws {
        let rig = try makeRig()
        try log(
            rig: rig, gym: rig.gymA, machine: rig.machineA,
            values: [
                (.warmup, 20, .kg, 12),
                (.working, 100, .kg, 8),
                (.working, 100, .kg, 6),
                (.drop, 70, .kg, 8),
                (.drop, 50, .kg, 10),
            ],
            start: Date(timeIntervalSince1970: 100))

        let workout = try rig.session.startWorkout(
            at: rig.gymA, on: Date(timeIntervalSince1970: 300))
        let entry = try rig.session.addEntry(
            for: rig.exercise, to: workout, machine: rig.machineA)
        let firstWorking = try #require(WorkoutSession.orderedSets(of: entry).first)
        let firstDrop = try rig.session.addSet(to: entry)
        try rig.session.setType(.drop, of: firstDrop)
        let secondDrop = try rig.session.addSet(to: entry)
        try rig.session.setType(.drop, of: secondDrop)

        #expect(try rig.history.prefill(for: firstWorking)?.weightValue == 100)
        #expect(try rig.history.prefill(for: firstDrop)?.weightValue == 70)
        #expect(try rig.history.prefill(for: secondDrop)?.weightValue == 50)

        // A third drop row has no counterpart last time — no invented match.
        let thirdDrop = try rig.session.addSet(to: entry)
        try rig.session.setType(.drop, of: thirdDrop)
        #expect(try rig.history.prefill(for: thirdDrop) == nil)
    }

    @Test func dirtyRowRejectsDelayedPrefill() throws {
        let rig = try makeRig()
        try log(
            rig: rig, gym: rig.gymA, machine: rig.machineA,
            values: [(.working, 60, .kg, 10)], start: Date(timeIntervalSince1970: 100))
        let workout = try rig.session.startWorkout(at: rig.gymA, on: Date(timeIntervalSince1970: 300))
        let entry = try rig.session.addEntry(for: rig.exercise, to: workout, machine: rig.machineA)
        let row = try #require(WorkoutSession.orderedSets(of: entry).first)
        let selected = try rig.history.prefill(for: row)
        let delayed = try #require(selected)

        try rig.session.commitWeight("72.5", for: row)
        #expect(try !rig.history.applyPrefill(delayed, to: row, isDirty: true))
        #expect(row.weightValue == 72.5)
        #expect(row.reps == nil)
    }

    /// Performance P1 (found by the second opinion, reproduced by `LivePrefillUITests`): the row's dirty flag lives
    /// in the row, so a rebuilt row (minimise and resume, a relaunch) reports clean. A value the user typed is in the
    /// model — values without `prefilledAt` — and must not be replaced by last session's numbers.
    @Test func aTypedValueIsNeverReplacedEvenFromACleanRow() throws {
        let rig = try makeRig()
        try log(
            rig: rig, gym: rig.gymA, machine: rig.machineA,
            values: [(.working, 60, .kg, 10)], start: Date(timeIntervalSince1970: 100))
        let workout = try rig.session.startWorkout(at: rig.gymA, on: Date(timeIntervalSince1970: 300))
        let entry = try rig.session.addEntry(for: rig.exercise, to: workout, machine: rig.machineA)
        let row = try #require(WorkoutSession.orderedSets(of: entry).first)
        let candidate = try #require(try rig.history.prefill(for: row))

        row.weightUnit = .kg
        try rig.session.commitWeight("77", for: row)
        #expect(try !rig.history.applyPrefill(candidate, to: row, isDirty: false))
        #expect(row.weightValue == 77)
        #expect(row.reps == nil)

        // Typed reps alone count too.
        let second = try rig.session.addSet(to: entry)
        try rig.session.commitReps("6", for: second)
        #expect(try !rig.history.applyPrefill(candidate, to: second, isDirty: false))
        #expect(second.reps == 6 && second.weightValue == nil)

        // A row seeded by prefill is still the prefill's to refresh.
        let third = try rig.session.addSet(to: entry)
        #expect(try rig.history.applyPrefill(candidate, to: third, isDirty: false))
        #expect(try rig.history.applyPrefill(candidate, to: third, isDirty: false))
        #expect(third.weightValue == 60 && third.reps == 10)
    }

    /// codex-review-02b #1: last time's warmup and first set were both 50 × 10, on different bars. Making the untouched set a
    /// warmup reads the warmup's bar; a row merely built again writes nothing.
    @Test func equalNumbersWithAnotherBarFollowTheSetType() throws {
        let rig = try makeRig()
        let old = try log(rig: rig, gym: rig.gymA, tag: .barbell,
                          values: [(.warmup, 50, .kg, 10), (.working, 50, .kg, 10)], start: Date(timeIntervalSince1970: 100))
        for (set, bar) in zip(WorkoutSession.orderedSets(of: old), [15.0, 20.0]) {
            set.barWeightValue = bar
            set.barNormalizedKg = bar
        }
        try rig.context.save()
        let workout = try rig.session.startWorkout(at: rig.gymA, on: Date(timeIntervalSince1970: 300))
        let entry = try rig.session.addEntry(for: rig.exercise, to: workout, freeWeightTag: .barbell)
        let row = try #require(WorkoutSession.orderedSets(of: entry).first)
        let working = try #require(try rig.history.prefill(for: row))
        #expect(try rig.history.applyPrefill(working, to: row, isDirty: false, isRebuilt: true))
        #expect(row.barWeightValue == 20)
        try rig.session.setType(.warmup, of: row)
        let warmup = try #require(try rig.history.prefill(for: row))
        #expect(try rig.history.applyPrefill(warmup, to: row, isDirty: false))
        #expect(row.barWeightValue == 15 && row.weightValue == 50 && row.reps == 10)
    }

    /// codex-review-02c #1: a filled set on a picked 15 kg bar becomes a warmup, whose history the bar cannot carry: lighter
    /// than the bar, or in the other unit. The old 50 × 10 goes; the bar stays; nothing is left to log.
    @Test(arguments: [WeightUnit.kg, .lb])
    func aHistoryThePickedBarCannotCarryEmptiesTheSet(warmupUnit: WeightUnit) throws {
        let rig = try makeRig()
        try log(rig: rig, gym: rig.gymA, tag: .barbell,
                values: [(.warmup, warmupUnit == .kg ? 10 : 95, warmupUnit, 12), (.working, 50, .kg, 10)],
                start: Date(timeIntervalSince1970: 100))
        let workout = try rig.session.startWorkout(at: rig.gymA, on: Date(timeIntervalSince1970: 300))
        let entry = try rig.session.addEntry(for: rig.exercise, to: workout, freeWeightTag: .barbell)
        try rig.history.prefillDrafts(of: entry)
        try rig.session.chooseBar(weight: 15, unit: .kg, for: entry)
        let row = try #require(WorkoutSession.orderedSets(of: entry).first)
        #expect(row.weightValue == 50 && row.barWeightValue == 15)
        try rig.session.setType(.warmup, of: row, keepsBar: { $0 === row })
        #expect(row.weightValue == nil && row.reps == nil && row.barWeightValue == 15, "with the type, in one save")
        let warmup = try #require(try rig.history.prefill(for: row))
        #expect(try !rig.history.applyPrefill(warmup, to: row, isDirty: false, keepsBar: true))
        #expect(row.weightValue == nil && row.reps == nil && row.barWeightValue == 15 && !WorkoutSession.isLoggable(row))
        #expect(LiveSetRow.weightFieldText(for: row).isEmpty, "the row shows it empty")
        #expect(WorkoutActivityContent.make(for: workout, in: rig.context, heart: nil).next?.isLoggable == false)
        // Typed numbers are the user's: not emptied.
        try rig.session.commitWeight("60", for: row)
        try rig.session.commitReps("8", for: row)
        #expect(try !rig.history.applyPrefill(warmup, to: row, isDirty: false, keepsBar: true))
        #expect(row.weightValue == 60 && row.reps == 8)
    }

    /// Gym logging 02, codex-review-02 #2: a picked bar that cannot carry last time's total empties the reps with it, so the next
    /// preset or equipment is offered its own history rather than 8 reps from this one.
    @Test(arguments: [BarWeight(value: 45, unit: .lb), BarWeight(value: 70, unit: .kg)], [true, false])
    func aBarThatCannotCarryLastTimesTotalLeavesNothingBehind(bar: BarWeight?, byPreset: Bool) throws {
        let rig = try makeRig()
        let bar = try #require(bar)
        let narrow = ExercisePreset(name: "Narrow grip", order: 0, exercise: rig.exercise)
        rig.context.insert(narrow)
        try log(rig: rig, gym: rig.gymA, tag: .barbell, values: [(.working, 62.25, .kg, 8)], start: Date(timeIntervalSince1970: 100))
        let other = try log(rig: rig, gym: rig.gymA, tag: byPreset ? .barbell : .smith,
                            values: [(.working, 135, bar.unit, 6)], start: Date(timeIntervalSince1970: 300))
        if byPreset { other.snapshotPresetID = narrow.id }
        try rig.context.save()

        let workout = try rig.session.startWorkout(at: rig.gymA, on: Date(timeIntervalSince1970: 500))
        let entry = try rig.session.addEntry(for: rig.exercise, to: workout, freeWeightTag: .barbell)
        let row = try #require(WorkoutSession.orderedSets(of: entry).first)
        #expect(try rig.history.applyPrefill(try #require(try rig.history.reference(for: row)), to: row, isDirty: false))
        #expect(row.weightValue == 62.25 && row.reps == 8)
        try rig.session.chooseBar(bar, for: entry)
        #expect(row.weightValue == nil && row.reps == nil && row.prefilledAt == nil && row.barWeightValue == bar.value)

        let next = byPreset
            ? try rig.session.choosePreset(narrow, for: entry)
            : try rig.session.chooseEquipment(for: entry, machine: nil, freeWeightTag: .smith)
        #expect(next === entry)
        #expect(try rig.history.applyPrefill(try #require(try rig.history.reference(for: row)), to: row, isDirty: false, keepsBar: byPreset))
        #expect(row.weightValue == 135 && row.reps == 6)
    }

    /// The same bar over reps the user typed: they are the user's and stay (D100).
    @Test func aBarThatCannotCarryTheTotalKeepsTypedReps() throws {
        let rig = try makeRig()
        try log(rig: rig, gym: rig.gymA, tag: .barbell, values: [(.working, 62.25, .kg, 8)], start: Date(timeIntervalSince1970: 100))
        let workout = try rig.session.startWorkout(at: rig.gymA, on: Date(timeIntervalSince1970: 500))
        let entry = try rig.session.addEntry(for: rig.exercise, to: workout, freeWeightTag: .barbell)
        let row = try #require(WorkoutSession.orderedSets(of: entry).first)
        try rig.history.applyPrefill(try #require(try rig.history.reference(for: row)), to: row, isDirty: false)
        try rig.session.commitReps("5", for: row)
        try rig.session.chooseBar(weight: 45, unit: .lb, for: entry)
        #expect(row.weightValue == nil && row.reps == 5)
    }

    /// codex-review-02 #6: two sets that share an id are still two sets, each with its own place in last time's.
    @Test func aSetIsFoundByItselfNotByItsID() throws {
        let rig = try makeRig()
        try log(rig: rig, gym: rig.gymA, machine: rig.machineA,
                values: [(.working, 40, .kg, 8), (.working, 55, .kg, 10)], start: Date(timeIntervalSince1970: 100))
        let workout = try rig.session.startWorkout(at: rig.gymA, on: Date(timeIntervalSince1970: 300))
        let entry = try rig.session.addEntry(for: rig.exercise, to: workout, machine: rig.machineA)
        let first = try #require(WorkoutSession.orderedSets(of: entry).first)
        let second = try rig.session.addSet(to: entry)
        second.id = first.id
        try rig.context.save()
        #expect(try rig.history.reference(for: first)?.weightValue == 40)
        #expect(try rig.history.reference(for: second)?.weightValue == 55)
        try rig.session.commitWeight("41", for: first)
        try rig.session.commitReps("8", for: first)
        try rig.session.toggleCompletion(of: first)
        #expect(try !rig.history.applyPrefill(try #require(try rig.history.reference(for: second)), to: second, isDirty: false),
                "another set is logged in the card (B1), also one with the same id")
    }

    /// codex-review-02d: a 15 kg bar picked, then another machine and back, and a warmup whose history has a 15 lb bar. That
    /// bar was inherited, not picked: back on a working set, last time's 50 kg on a 20 kg bar fills it, ready to log.
    @Test func anInheritedPoundBarIsNotThePickedKilogramBar() throws {
        let rig = try makeRig()
        let old = try log(rig: rig, gym: rig.gymA, tag: .barbell,
                          values: [(.warmup, 45, .lb, 12), (.working, 50, .kg, 10)], start: Date(timeIntervalSince1970: 100))
        let sets = WorkoutSession.orderedSets(of: old)
        (sets[0].barWeightValue, sets[0].barNormalizedKg) = (15, WeightMath.normalizedKg(value: 15, unit: .lb))
        (sets[1].barWeightValue, sets[1].barNormalizedKg) = (20, 20)
        try rig.context.save()
        let workout = try rig.session.startWorkout(at: rig.gymA, on: Date(timeIntervalSince1970: 300))
        let entry = try rig.session.addEntry(for: rig.exercise, to: workout, freeWeightTag: .barbell)
        let row = try #require(WorkoutSession.orderedSets(of: entry).first)
        var folds = CardFolds()
        func readLastTime() throws { // what the set row does after a change to its set
            let candidate = try #require(try rig.history.reference(for: row))
            try rig.history.applyPrefill(candidate, to: row, isDirty: false, keepsBar: folds.choseBar(row, in: workout.id))
        }
        try readLastTime()
        try rig.session.chooseBar(weight: 15, unit: .kg, for: entry)
        folds.noteBarChosen(for: entry, in: workout.id)
        #expect(row.weightValue == 50 && folds.choseBar(row, in: workout.id))
        try rig.session.chooseEquipment(for: entry, machine: nil, freeWeightTag: .smith)
        try rig.session.setType(.warmup, of: row)
        try rig.session.chooseEquipment(for: entry, machine: nil, freeWeightTag: .barbell)
        try readLastTime()
        #expect(row.barWeightValue == 15 && row.weightUnit == .lb && row.weightValue == 45)
        #expect(!folds.choseBar(row, in: workout.id), "the pound bar came from last time")
        try rig.session.setType(.working, of: row)
        try readLastTime()
        #expect(row.weightValue == 50 && row.weightUnit == .kg && row.barWeightValue == 20 && WorkoutSession.isLoggable(row))
    }

    /// codex-review-02c #4: 50.25 kg on a 20 kg bar shows 15.13 a side. Leaving the field as it was writes nothing, whatever
    /// else in the row was edited; writing the rounded figure back would make it 50.26.
    @Test func aRoundedFieldLeftAloneKeepsTheExactWeight() throws {
        let rig = try makeRig()
        let workout = try rig.session.startWorkout(at: rig.gymA, on: Date(timeIntervalSince1970: 300))
        let entry = try rig.session.addEntry(for: rig.exercise, to: workout, freeWeightTag: .barbell)
        let row = try #require(WorkoutSession.orderedSets(of: entry).first)
        row.weightUnit = .kg
        try rig.session.commitWeight("50.25", for: row)
        try rig.session.chooseBar(weight: 20, unit: .kg, for: entry)
        let shown = LiveSetRow.weightFieldText(for: row)
        #expect(shown == "15.13" && row.weightValue == 50.25)
        #expect(SetBoxText(showing: shown).typed == nil, "nothing to save")
        try rig.session.commitPerSide(shown, for: row)
        #expect(row.weightValue != 50.25, "what a needless commit would do")
    }

    /// codex-review-02b #4: the new machine's save fails. The machine and the drafts are as they were, an edit pending
    /// elsewhere is still there, and the same choice then works.
    @Test func aFailedMachineChangePutsEverythingBack() throws {
        struct SaveFailed: Error {}
        let rig = try makeRig()
        try log(rig: rig, gym: rig.gymA, machine: rig.machineA, values: [(.working, 60, .kg, 10)],
                start: Date(timeIntervalSince1970: 100))
        let workout = try rig.session.startWorkout(at: rig.gymA, on: Date(timeIntervalSince1970: 300))
        let entry = try rig.session.addEntry(for: rig.exercise, to: workout, machine: rig.machineA)
        try rig.history.prefillDrafts(of: entry)
        let row = try #require(WorkoutSession.orderedSets(of: entry).first)
        row.barWeightValue = 20
        try rig.context.save()
        let inherited = row.prefilledAt
        workout.notes = "pending edit"
        var failing = rig.session
        failing.persist = { _ in throw SaveFailed() }
        #expect(throws: SaveFailed.self) {
            try failing.chooseEquipment(for: entry, machine: nil, freeWeightTag: .dumbbell)
        }
        #expect(entry.machine?.id == rig.machineA.id && entry.freeWeightTag == nil)
        #expect(row.weightValue == 60 && row.reps == 10 && row.barWeightValue == 20 && row.prefilledAt == inherited)
        #expect(workout.notes == "pending edit" && rig.context.hasChanges)
        try rig.session.chooseEquipment(for: entry, machine: nil, freeWeightTag: .dumbbell)
        #expect(entry.machine == nil && entry.freeWeightTag == .dumbbell && row.weightValue == nil && workout.notes == "pending edit")
    }

    /// codex-review-02b #2: leaving a field that was only looked at saves nothing; typing the same number again does.
    @Test func onlyAnEditedFieldIsCommitted() {
        func typed(_ shown: String, _ keystrokes: [String]) -> String? {
            var box = SetBoxText(showing: shown)
            keystrokes.forEach { box.type($0) }
            return box.typed
        }
        #expect(typed("50", []) == nil && typed("", []) == nil)
        #expect(typed("50", ["50"]) == nil, "a field writes its own text back when the keyboard comes and goes")
        #expect(typed("50", ["5", "50"]) == "50")
        #expect(typed("50", ["5", ""]) == "")
        #expect(typed("50", ["55"]) == "55")
        var box = SetBoxText(showing: "50")
        box.type("55")
        box = SetBoxText(showing: "55")
        #expect(box.typed == nil && box.text == "55", "saved: the next check has nothing left to save")
    }

    /// codex-review-02 #2 (machine updates): another machine chosen before anything is logged. Machine A's three sets are not
    /// machine B's: B has one set of history, so one row is filled and the others are empty. A typed row is kept.
    @Test func changingTheMachineDropsTheOtherMachinesNumbers() throws {
        let rig = try makeRig()
        try log(rig: rig, gym: rig.gymA, machine: rig.machineB, values: [(.working, 30, .kg, 12)],
                start: Date(timeIntervalSince1970: 50))
        try log(rig: rig, gym: rig.gymA, machine: rig.machineA,
                values: [(.working, 60, .kg, 10), (.working, 62.5, .kg, 8), (.working, 65, .kg, 6)],
                start: Date(timeIntervalSince1970: 100))
        let workout = try rig.session.startWorkout(at: rig.gymA, on: Date(timeIntervalSince1970: 300))
        let entry = try rig.session.addEntry(for: rig.exercise, to: workout, machine: rig.machineA)
        try rig.session.addSet(to: entry)
        try rig.session.addSet(to: entry)
        let rows = WorkoutSession.orderedSets(of: entry)
        try rig.history.prefillDrafts(of: entry)
        #expect(rows.map(\.weightValue) == [60, 62.5, 65])
        try rig.session.commitReps("5", for: rows[2])

        try rig.session.chooseEquipment(for: entry, machine: rig.machineB, freeWeightTag: nil)
        #expect(rows.map(\.weightValue) == [nil, nil, 65] && rows.map(\.reps) == [nil, nil, 5], "only the typed row stays")
        try rig.history.prefillDrafts(of: entry)
        #expect(rows.map(\.weightValue) == [30, nil, 65] && rows.map(\.reps) == [12, nil, 5])
    }

    /// Performance P1: the live workout hands the finished history it already holds; `reference` and `prefill`
    /// must pick the same row as when they read every entry themselves, whatever order the list is in.
    @Test func sharedFinishedHistoryGivesTheSameReference() throws {
        let rig = try makeRig()
        try log(rig: rig, gym: rig.gymA, machine: rig.machineA,
                values: [(.warmup, 20, .kg, 12), (.working, 60, .kg, 10)], start: Date(timeIntervalSince1970: 100))
        try log(rig: rig, gym: rig.gymA, machine: rig.machineA,
                values: [(.warmup, 25, .kg, 12), (.working, 62.5, .kg, 9)], start: Date(timeIntervalSince1970: 200))
        try log(rig: rig, gym: rig.gymB, machine: rig.machineB,
                values: [(.working, 135, .lb, 8)], start: Date(timeIntervalSince1970: 250))
        let workout = try rig.session.startWorkout(at: rig.gymA, on: Date(timeIntervalSince1970: 300))
        let entry = try rig.session.addEntry(for: rig.exercise, to: workout, machine: rig.machineA)
        let warmup = try #require(WorkoutSession.orderedSets(of: entry).first)
        warmup.type = .warmup
        let working = try rig.session.addSet(to: entry)
        working.type = .working // a new row copies the type above it

        let finished = try SetBadgeMath.finishedEntries(in: rig.context)
        for list in [finished, finished.reversed()] {
            let shared = PerformanceHistory(context: rig.context, finishedEntries: Array(list))
            for row in [warmup, working] {
                #expect(try shared.reference(for: row) == rig.history.reference(for: row))
                #expect(try shared.prefill(for: row) == rig.history.prefill(for: row))
            }
        }
        #expect(try rig.history.reference(for: working)?.displayLabel == "62.5 kg × 9")
    }

    @Test func noHistoryMachineHasNoPrefillButFallbackLayersDisplay() throws {
        let rig = try makeRig()
        try log(
            rig: rig, gym: rig.gymB, machine: rig.machineB,
            values: [(.working, 135, .lb, 8)], start: Date(timeIntervalSince1970: 100))
        let workout = try rig.session.startWorkout(at: rig.gymA, on: Date(timeIntervalSince1970: 300))
        let entry = try rig.session.addEntry(
            for: rig.exercise, to: workout, machine: rig.machineNoHistory)
        let row = try #require(WorkoutSession.orderedSets(of: entry).first)
        #expect(try rig.history.prefill(for: row) == nil)

        let layers = try rig.history.layers(for: entry)
        #expect(layers.map(\.kind) == [.thisEquipment, .sameModelElsewhere, .anyEquipment])
        #expect(layers[0].snapshot == nil)
        #expect(layers[1].snapshot?.gymName == "Gym B")
        #expect(layers[1].snapshot?.sets.first?.displayLabel == "135 lb × 8")
        #expect(layers[2].snapshot?.sets.first?.weightUnit == .lb)
    }

    @Test func travelCaseUsesSnapshotModelAtOtherGymWithAsEnteredUnits() throws {
        let rig = try makeRig()
        try log(
            rig: rig, gym: rig.gymB, machine: rig.machineB,
            values: [(.working, 140, .lb, 6)], start: Date(timeIntervalSince1970: 100))
        let workout = try rig.session.startWorkout(at: rig.gymA, on: Date(timeIntervalSince1970: 300))
        let entry = try rig.session.addEntry(for: rig.exercise, to: workout, machine: rig.machineA)
        let layers = try rig.history.layers(for: entry)
        let sameModel = try #require(
            layers.first { $0.kind == .sameModelElsewhere }?.snapshot)
        #expect(sameModel.gymName == "Gym B")
        #expect(sameModel.equipmentLabel == "Press B · Life Fitness Insignia")
        #expect(sameModel.shortEquipmentLabel == "Press B", "Last time names the machine, not its model (live-workout 03)")
        #expect(sameModel.sets.first?.weightUnit == .lb)
        #expect(sameModel.sets.first?.weightValue == 140)
    }

    @Test func machinelessPrefillSeparatesBarbellFromDumbbell() throws {
        let rig = try makeRig()
        try log(
            rig: rig, gym: nil, tag: .barbell,
            values: [(.working, 100, .kg, 5)], start: Date(timeIntervalSince1970: 100))
        try log(
            rig: rig, gym: nil, tag: .dumbbell,
            values: [(.working, 30, .kg, 10)], start: Date(timeIntervalSince1970: 300))

        let workout = try rig.session.startWorkout(at: nil, on: Date(timeIntervalSince1970: 500))
        let barbell = try rig.session.addEntry(
            for: rig.exercise, to: workout, freeWeightTag: .barbell)
        let row = try #require(WorkoutSession.orderedSets(of: barbell).first)
        #expect(try rig.history.prefill(for: row)?.weightValue == 100)

        let layers = try rig.history.layers(for: barbell)
        #expect(layers.map(\.kind) == [.thisEquipment, .anyEquipment])
        #expect(layers[0].snapshot?.equipmentLabel == "Barbell")
        #expect(layers[1].snapshot?.equipmentLabel == "Dumbbell")
        #expect(layers[1].snapshot?.shortEquipmentLabel == "Dumbbell")
    }

    @Test func duplicateEntriesInSourceWorkoutUseLastEntryOrder() throws {
        let rig = try makeRig()
        let start = Date(timeIntervalSince1970: 100)
        let workout = try rig.session.startWorkout(at: rig.gymA, on: start)
        for weight in [50.0, 70.0] {
            let entry = try rig.session.addEntry(
                for: rig.exercise, to: workout, machine: rig.machineA)
            let set = try #require(WorkoutSession.orderedSets(of: entry).first)
            try rig.session.commitWeight(String(weight), for: set)
            try rig.session.commitReps("8", for: set)
            try rig.session.toggleCompletion(of: set, at: start.addingTimeInterval(weight))
        }
        try rig.session.finish(workout, at: start.addingTimeInterval(100))

        let current = try rig.session.startWorkout(at: rig.gymA, on: Date(timeIntervalSince1970: 300))
        let entry = try rig.session.addEntry(for: rig.exercise, to: current, machine: rig.machineA)
        let row = try #require(WorkoutSession.orderedSets(of: entry).first)
        #expect(try rig.history.prefill(for: row)?.weightValue == 70)
    }
}
