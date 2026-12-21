import Foundation
import SwiftData

/// Machine updates 06 (D104): the gym's machines as the scan's decision sees them, read from the store — and the
/// checks made again at every point that writes (the reply, a tap on a choice, a station's exercise pick).
extension MachineRecognition {
    /// Every active machine at `gym` (D10: a deleted machine or gym offers none), label-sorted, with the exercises a
    /// tap on it offers (D93) that still exist — the same list a tap uses. One fetch of the exercises, never per row.
    static func candidates(at gym: Gym, in context: ModelContext) throws -> [Candidate] {
        let machines = gym.activeMachines
        guard !machines.isEmpty else { return [] }
        let stationWide = try MachineExerciseLinking(context: context).stationWideIDs()
        let offered = machines.map { $0.offeredExerciseIDs(stationWide: stationWide) }
        let ids = Array(Set(offered.flatMap { $0 }))
        let exercises = ids.isEmpty ? [] : try context.fetch(FetchDescriptor<Exercise>(
            predicate: #Predicate { ids.contains($0.id) }))
        let byID = ExerciseByID.resolve(exercises)
        return zip(machines, offered).map { machine, offeredIDs in
            var seen = Set<UUID>()
            let existing = offeredIDs.filter { byID[$0] != nil && seen.insert($0).inserted }
            return Candidate(machineID: machine.id, name: machine.label,
                             maker: machine.model?.manufacturer ?? "", model: machine.model?.modelName ?? "",
                             category: machine.shownEquipmentType?.rawValue ?? "",
                             exerciseIDs: existing, exerciseNames: existing.compactMap { byID[$0]?.name })
        }
    }

    /// The words that never identify a machine, from every exercise's name (the user's own too).
    static func genericWords(in context: ModelContext) throws -> Set<String> {
        genericWords(exerciseNames: try context.fetch(FetchDescriptor<Exercise>()).map(\.name))
    }

    /// Where a scan was asked, captured when it was sent: its answer counts only while this still holds.
    struct Scope: Equatable {
        var gymID: UUID
        /// The workout a match is logged in; nil on a gym's page (a match opens the machine's page).
        var workoutID: UUID?
    }

    /// The machine `id` if it may still be used for `scope`: the workout is the same one and still running, its gym is
    /// still `scope.gymID` and not deleted, and the machine is still at that gym and not deleted. Nil otherwise —
    /// nothing is then logged or opened.
    static func usableMachine(_ id: UUID, scope: Scope, workout: Workout?, gym: Gym?) -> MachineInstance? {
        if let workoutID = scope.workoutID {
            guard let workout, workout.isLive, workout.id == workoutID, workout.finishedAt == nil,
                  workout.gymForMachines?.id == scope.gymID else { return nil }
        }
        guard let gym, gym.isLive, gym.id == scope.gymID, !gym.archived else { return nil }
        return gym.activeMachines.first { $0.id == id && $0.isLive }
    }
}
