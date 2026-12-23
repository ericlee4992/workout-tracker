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

    /// The candidates' ids that more than one machine row has — a deleted (archived) one, or one at another gym, counts:
    /// such an id is never sure and never a choice (gym logging 01, codex-review-01 #1).
    static func sharedIDs(among candidates: [Candidate], in context: ModelContext) throws -> Set<UUID> {
        let ids = candidates.map(\.machineID)
        guard !ids.isEmpty else { return [] }
        let rows = try context.fetch(FetchDescriptor<MachineInstance>(predicate: #Predicate { ids.contains($0.id) }))
        return Set(Dictionary(rows.filter(\.isLive).map { ($0.id, 1) }, uniquingKeysWith: +).filter { $0.value > 1 }.keys)
    }

    /// The catalog's makers, as identifying words (codex-review-06 #2: a maker read in the photo that is not the
    /// machine's own stops "sure", also for a machine typed without a catalog model).
    static func makers(in context: ModelContext, genericWords: Set<String>) throws -> [Set<String>] {
        let models = try context.fetch(FetchDescriptor<EquipmentModel>(predicate: #Predicate { $0.isSeeded }))
        return makerWords(models.map(\.manufacturer), genericWords: genericWords)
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
            guard let workout, let gym, workoutStillHolds(scope, workout: workout, gym: gym), workout.id == workoutID
            else { return nil }
        }
        guard let gym, gym.isLive, gym.id == scope.gymID, !gym.archived else { return nil }
        // Exactly one live row with that id (two sharing it are never "the" machine — codex-review-06 #11).
        let rows = gym.activeMachines.filter { $0.id == id && $0.isLive }
        return rows.count == 1 ? rows[0] : nil
    }

    /// It's new → Add and Log in a workout (D104): the machine `created` was saved at the scan's gym; its first exercise
    /// is logged in the scan's workout — only while that workout still runs at that gym and the machine is still there
    /// and not deleted, and only its own first exercise (codex-review-06 #4). Also what Try Again runs.
    @discardableResult
    static func logNew(_ created: MachineCreation.Created, scope: Scope, workout: Workout, gym: Gym,
                       in context: ModelContext) throws -> (MachineInstance, ExerciseEntry) {
        guard workoutStillHolds(scope, workout: workout, gym: gym) else { throw ScanLogError.workoutChanged }
        // Fetched by its id in this context: it was saved in another one, so the gym's loaded list may not have it yet
        // (codex-review-06b #1). Exactly one live row, not deleted, at the scan's gym.
        let machineID = created.machineID
        let rows = try context.fetch(FetchDescriptor<MachineInstance>(predicate: #Predicate { $0.id == machineID }))
            .filter { $0.isLive }
        guard rows.count == 1, let machine = rows.first, !machine.archived,
              machine.gym?.persistentModelID == gym.persistentModelID
        else { throw ScanLogError.workoutChanged }
        // The row a tap would use for that id (codex-review-06b #5), never the fetch's first.
        guard let firstID = created.exerciseIDs.first,
              let first = ExerciseByID.resolve(try context.fetch(FetchDescriptor<Exercise>(
                predicate: #Predicate { $0.id == firstID })))[firstID]
        else { throw ScanLogError.exerciseGone }
        do {
            return (machine, try WorkoutSession(context: context).addEntry(machine: machine, exercise: first, to: workout))
        } catch {
            throw ScanLogError.notLogged
        }
    }

    /// The card a scanned one-exercise machine opens instead of a second entry: the one live card on that machine
    /// with that exercise. None, or several (which one would be a guess — codex-review-06 #5): nil, and it is logged.
    /// The rows themselves, never their ids: a deleted machine sharing the id has a card of its own (gym logging 01,
    /// codex-review-01 #1).
    static func cardToOpen(in entries: [ExerciseEntry], machine: MachineInstance, exercise: Exercise) -> ExerciseEntry? {
        let matching = entries.filter {
            $0.isLive && $0.machine?.persistentModelID == machine.persistentModelID
                && $0.exercise?.persistentModelID == exercise.persistentModelID
        }
        return matching.count == 1 ? matching[0] : nil
    }

    /// Still the workout and gym the scan was asked in — the same gym row, not only its id (gym logging 01,
    /// codex-review-01 #2). Checked before a new machine is saved, and at every log.
    static func workoutStillHolds(_ scope: Scope, workout: Workout, gym: Gym) -> Bool {
        guard workout.isLive, gym.isLive, let current = workout.gymForMachines else { return false }
        return scope.workoutID == workout.id && gym.id == scope.gymID && workout.finishedAt == nil
            && current.persistentModelID == gym.persistentModelID
    }
}

/// Why a machine saved from a workout's scan ("It's new" → Add and Log) was not logged.
enum ScanLogError: LocalizedError, Equatable {
    /// Finished, cancelled, at another gym, or the machine deleted or moved since the scan was asked.
    case workoutChanged
    /// The machine's first exercise is gone.
    case exerciseGone
    /// Saving the entry failed (Try Again adds it).
    case notLogged

    var errorDescription: String? {
        switch self {
        case .workoutChanged: "The machine was saved, but the workout changed meanwhile, so it wasn’t logged."
        case .exerciseGone: "The machine was saved, but its exercise is gone, so it wasn’t logged."
        case .notLogged: "The machine was saved but couldn’t be added to the workout. Try again."
        }
    }
}
