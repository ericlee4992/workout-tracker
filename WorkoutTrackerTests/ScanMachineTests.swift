import Foundation
import SwiftData
import Testing
@testable import WorkoutTracker

// Floodlight redesign ticket 07 — the exercise picker's suggestions, the duplicate warning and a model correction's reach.
// What a scan saves is `MachineDraft` / `MachineCreation` since D96 (MachineDraftTests).

@MainActor
struct ScanMachineTests {

    private func container() throws -> ModelContainer {
        let schema = WorkoutTrackerStore.schema
        return try ModelContainer(for: schema, configurations: [ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)])
    }

    // MARK: Suggested exercises

    @Test func suggestedExercisesLeadWithTheAIsThenSameGroupMachines() {
        let press = ScanMachine.ExerciseOption(id: UUID(), name: "Seated Chest Press", muscleGroup: "Chest", isMachine: true)
        let fly = ScanMachine.ExerciseOption(id: UUID(), name: "Pec Deck", muscleGroup: "Chest", isMachine: true)
        let incline = ScanMachine.ExerciseOption(id: UUID(), name: "Incline Machine Press", muscleGroup: "Chest", isMachine: true)
        let bench = ScanMachine.ExerciseOption(id: UUID(), name: "Bench Press", muscleGroup: "Chest", isMachine: false)
        let row = ScanMachine.ExerciseOption(id: UUID(), name: "Seated Row", muscleGroup: "Back", isMachine: true)
        let result = ScanMachine.suggestedExercises(proposed: [press.id], selected: [press.id],
                                                    among: [row, bench, fly, press, incline])
        #expect(result == [press.id, incline.id, fly.id])
    }

    // MARK: SwiftData

    @Test func theDuplicateWarningIgnoresDeletedMachinesAndOtherGyms() throws {
        let context = ModelContext(try container())
        let model = EquipmentModel(manufacturer: "Matrix", modelName: "MG-PL71 Hack Squat", isSeeded: true)
        let gym = Gym(name: "Iron Temple"), other = Gym(name: "Hotel Gym")
        let deleted = MachineInstance(label: "Old Squat", archived: true, gym: gym, model: model)
        let elsewhere = MachineInstance(label: "Hotel Squat", gym: other, model: model)
        context.insert(model); context.insert(gym); context.insert(other)
        context.insert(deleted); context.insert(elsewhere)
        try context.save()
        #expect(ScanMachine.existing(modelID: model.id, at: gym) == nil)

        let live = MachineInstance(label: "Hack Squat", gym: gym, model: model)
        context.insert(live)
        try context.save()
        #expect(ScanMachine.existing(modelID: model.id, at: gym)?.id == live.id)
    }

    // MARK: Correct Model

    @Test func correctionImpactCountsDistinctWorkoutsAndCompletedSets() {
        let a = UUID(), b = UUID()
        let impact = ModelCorrection.impact(of: [
            .init(workoutID: a, completedSets: 3), .init(workoutID: a, completedSets: 2),
            .init(workoutID: b, completedSets: 0), .init(workoutID: nil, completedSets: 1),
        ])
        #expect(impact == ModelCorrection.Impact(workouts: 2, sets: 6))
    }

    @Test func correctionImpactReadsSnapshotsOfThisMachineOnly() throws {
        let context = ModelContext(try container())
        let gym = Gym(name: "Iron Temple")
        let machine = MachineInstance(label: "Lat Pulldown", gym: gym)
        let other = MachineInstance(label: "Row", gym: gym)
        context.insert(gym); context.insert(machine); context.insert(other)
        for (target, completed) in [(machine, 2), (machine, 1), (other, 4)] {
            let workout = Workout(startedAt: .now)
            let entry = ExerciseEntry(order: 0, workout: workout, snapshotExerciseID: UUID(),
                                      snapshotMachineID: target.id, snapshotLoadType: .weighted,
                                      snapshotExerciseName: "Lat Pulldown")
            context.insert(workout); context.insert(entry)
            for index in 0..<completed { context.insert(SetRecord(order: index, completedAt: .now, entry: entry)) }
            context.insert(SetRecord(order: 9, entry: entry))
        }
        try context.save()
        #expect(try ModelCorrection.impact(of: machine, context: context) == .init(workouts: 2, sets: 3))
    }

    @Test func correctionSuggestionsLeadWithTheMovementThenSharedExercises() {
        let pulldown = UUID(), row = UUID()
        func option(_ name: String, _ exercises: [UUID]) -> ModelCorrection.ModelOption {
            .init(id: UUID(), modelName: name, displayName: "Maker \(name)", exerciseIDs: exercises)
        }
        let current = option("Insignia Series Pulldown", [pulldown])
        let named = option("G7 Lat Pulldown", [pulldown])
        let both = option("Dual Pulley", [pulldown, row])
        let one = option("Adjustable Pulley", [pulldown])
        let unrelated = option("Leg Press", [UUID()])
        let result = ModelCorrection.suggestions(machineLabel: "Lat Pulldown", exerciseIDs: [pulldown, row],
                                                 currentModelID: current.id,
                                                 among: [unrelated, one, both, named, current])
        #expect(result == [named.id, both.id, one.id])
        #expect(ModelCorrection.suggestions(machineLabel: "X", exerciseIDs: [], currentModelID: nil,
                                            among: [named]).isEmpty)
    }
}
