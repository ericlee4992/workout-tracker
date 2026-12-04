import Foundation
import SwiftData

// Floodlight redesign ticket 07 — the exercise picker's suggestions, the scan's duplicate warning, and what a model
// correction reaches. What a scan (or New Machine) saves is `MachineDraft` / `MachineCreation` since D96.

enum ScanMachine {

    // MARK: Suggested exercises (the Change exercises picker)

    struct ExerciseOption: Equatable {
        var id: UUID
        var name: String
        var muscleGroup: String?
        /// A machine or Smith exercise — what a scanned machine plausibly serves.
        var isMachine: Bool
    }

    /// The picker's "Suggested" group: what the AI proposed and what is already picked, then
    /// the machine exercises of the same muscle groups, A–Z. Each once.
    static func suggestedExercises(
        proposed: [UUID], selected: [UUID], among exercises: [ExerciseOption]
    ) -> [UUID] {
        let byID = Dictionary(exercises.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let seeds = (proposed + selected).compactMap { byID[$0] }
        let groups = Set(seeds.compactMap(\.muscleGroup))
        let related = exercises
            .filter { $0.isMachine && $0.muscleGroup.map(groups.contains) == true }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        var seen = Set<UUID>()
        return (seeds + related).map(\.id).filter { seen.insert($0).inserted }
    }

    // MARK: SwiftData

    /// A live machine at `gym` already on `modelID` — the result's duplicate warning. Deleted
    /// (archived) machines do not count; the first by label is named.
    static func existing(modelID: UUID, at gym: Gym) -> MachineInstance? {
        (gym.machines ?? [])
            .filter { !$0.archived && $0.model?.id == modelID }
            .min { $0.label.localizedStandardCompare($1.label) == .orderedAscending }
    }
}

// MARK: - Correct Model (D10)

enum ModelCorrection {
    /// What "Apply to Past Workouts Too" rewrites: every entry whose SNAPSHOT is this machine
    /// (`EquipmentLifecycle.correctModel`). Workouts are distinct; sets are completed ones.
    struct Impact: Equatable {
        var workouts: Int
        var sets: Int
    }

    struct EntryInput: Equatable {
        var workoutID: UUID?
        var completedSets: Int
    }

    static func impact(of entries: [EntryInput]) -> Impact {
        Impact(workouts: Set(entries.compactMap(\.workoutID)).count,
               sets: entries.reduce(0) { $0 + $1.completedSets })
    }

    static func impact(of machine: MachineInstance, context: ModelContext) throws -> Impact {
        let machineID = machine.id
        let entries = try context.fetch(FetchDescriptor<ExerciseEntry>(
            predicate: #Predicate { $0.snapshotMachineID == machineID }))
        return impact(of: entries.map {
            EntryInput(workoutID: $0.workout?.id,
                       completedSets: ($0.sets ?? []).filter { $0.completedAt != nil }.count)
        })
    }

    struct ModelOption: Equatable {
        var id: UUID
        var modelName: String
        var displayName: String
        var exerciseIDs: [UUID]
    }

    /// The likely corrections: other models serving any of this machine's exercises — those
    /// named for the machine's label first ("Lat Pulldown"), then the most shared exercises,
    /// then A–Z by display name. At most `limit`.
    static func suggestions(
        machineLabel: String, exerciseIDs: [UUID], currentModelID: UUID?,
        among models: [ModelOption], limit: Int = 5
    ) -> [UUID] {
        let served = Set(exerciseIDs)
        guard !served.isEmpty else { return [] }
        let movement = machineLabel.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        func named(_ model: ModelOption) -> Bool {
            !movement.isEmpty && model.modelName.lowercased().contains(movement)
        }
        return models
            .filter { $0.id != currentModelID && !served.isDisjoint(with: $0.exerciseIDs) }
            .sorted { a, b in
                if named(a) != named(b) { return named(a) }
                let sa = served.intersection(a.exerciseIDs).count, sb = served.intersection(b.exerciseIDs).count
                if sa != sb { return sa > sb }
                return a.displayName.localizedStandardCompare(b.displayName) == .orderedAscending
            }
            .prefix(limit)
            .map(\.id)
    }
}
