import Foundation
import SwiftData

// Tester feedback 04 (D93): an exercise the user added to a machine — an existing one typed in New Exercise ("Use
// “Face Pull” at Cable Station"), a new one invented there, or one added from the machine page.
//
// The links are the user's own rows, never written into a catalog model's `exerciseIDs`: D27's reconciliation keeps
// only links to user-made exercises there, so a catalog exercise added to a catalog model would vanish at the next
// catalog update, and nothing stored could tell it from a link the catalog itself dropped.
//
// Scope, explicit on every row (a row whose machine is gone must never widen into "every station"):
// - `everyCableStation == true`: offered on every cable station at any gym (`CableStation.contains`). No machine.
// - `everyCableStation == false`: offered on `machine` only; owned by it (cascade). Without a machine it is ignored.
//
// Links only extend a machine's own list. A machine with no list of its own (no model, nothing confirmed) shows the
// whole catalog when picked (D7); one link would turn that into an auto-fill forever, so such a machine takes none
// and offers exactly what it did before.
//
// Rows are never deleted (MachineSettingsNote's rule): removing a link marks the row removed, so a failed save can be
// undone exactly and a duplicate that arrives later from a sync cannot resurface behind a removal. Duplicates can
// exist (no unique constraints); per scope × exercise the canonical row (latest `updatedAt`, then `id`) is the one
// that counts.
//
// Numbers stay per machine (D1/D8): a link only decides what a machine offers, never where history goes.

@Model
final class MachineExerciseLink {
    var id: UUID = UUID()
    /// The exercise offered, as a scalar id (like `EquipmentModel.exerciseIDs`): deleting the exercise leaves a
    /// dangling id that reads as nothing.
    var exerciseID: UUID = UUID()
    /// true: every cable station; false: `machine` only.
    var everyCableStation: Bool = false
    /// Removed by the user; kept as a row so the removal wins over older duplicates.
    var isRemoved: Bool = false
    /// When it was (last) added: the order a machine lists its added exercises in.
    var createdAt: Date = Date()
    /// Last change (added or removed): picks the canonical row.
    var updatedAt: Date = Date()
    var machine: MachineInstance?

    init(id: UUID = UUID(), exerciseID: UUID, everyCableStation: Bool, isRemoved: Bool = false,
         createdAt: Date = Date(), updatedAt: Date? = nil, machine: MachineInstance? = nil) {
        self.id = id
        self.exerciseID = exerciseID
        self.everyCableStation = everyCableStation
        self.isRemoved = isRemoved
        self.createdAt = createdAt
        self.updatedAt = updatedAt ?? createdAt
        self.machine = machine
    }
}

extension MachineExerciseLink: CanonicalRow {}

/// D93's "cable station": a machine whose model is cable-type and whose own list includes Cable Crossover — the
/// adjustable-pulley kind (144 of the catalog's 163 cable models). Pulldown/row combos and other single-purpose cable
/// machines are not. Reads the model's own list only, never the user's links.
enum CableStation {
    /// The catalog's Cable Crossover (a fixed catalog UUID, D24).
    static let crossoverID = UUID(uuidString: "5EED0001-0000-4000-8000-000000000016")!

    static func contains(_ machine: MachineInstance) -> Bool {
        guard let model = machine.model, !model.isDeleted else { return false }
        return model.equipmentType == .cable && model.exerciseIDs.contains(crossoverID)
    }
}

extension MachineInstance {
    /// What this machine offers (D7/D93): its own list (`supportedExerciseIDs`), then the user's links — this
    /// machine's, and on a cable station the ones shared by every station — oldest first, no repeats. Empty when the
    /// machine has no list of its own (the caller shows the whole catalog). `stationWide` is
    /// `MachineExerciseLinking.stationWideIDs`, read once per screen.
    func offeredExerciseIDs(stationWide: [UUID]) -> [UUID] {
        supportedExerciseIDs + addedExerciseIDs(stationWide: stationWide)
    }

    /// The user's links on this machine that are not on its own list, oldest first, no repeats; empty when the
    /// machine has no list of its own.
    func addedExerciseIDs(stationWide: [UUID]) -> [UUID] {
        let own = supportedExerciseIDs
        guard !own.isEmpty else { return [] }
        let mine = MachineExerciseLinking.activeIDs((exerciseLinks ?? []).filter { !$0.everyCableStation })
        let shared = CableStation.contains(self) ? stationWide : []
        var seen = Set(own)
        return (shared + mine).filter { seen.insert($0).inserted }
    }
}

enum MachineExerciseLinkError: Error {
    /// The machine has no list of its own: it already offers every exercise.
    case machineHasNoList
}

struct MachineExerciseLinking {
    let context: ModelContext

    /// The exercises every cable station offers, oldest first, no repeats.
    func stationWideIDs() throws -> [UUID] {
        Self.activeIDs(try context.fetch(FetchDescriptor<MachineExerciseLink>(
            predicate: #Predicate { $0.everyCableStation })))
    }

    /// Rows of one scope → the exercises they offer: per exercise the canonical row, unless it is removed; ordered
    /// by when each was added.
    static func activeIDs(_ rows: [MachineExerciseLink]) -> [UUID] {
        Dictionary(grouping: rows.filter { !$0.isDeleted }, by: \.exerciseID)
            .compactMap { $0.value.canonical }
            .filter { !$0.isRemoved }
            .sorted { ($0.createdAt, $0.id.uuidString) < ($1.createdAt, $1.id.uuidString) }
            .map(\.exerciseID)
    }

    /// What `machine` offers now (see `MachineInstance.offeredExerciseIDs`).
    func offeredIDs(on machine: MachineInstance) throws -> [UUID] {
        machine.offeredExerciseIDs(stationWide: try stationWideIDs())
    }

    /// Whether `machine` can take a link at all (it has a list of its own).
    static func acceptsLinks(_ machine: MachineInstance) -> Bool { !machine.supportedExerciseIDs.isEmpty }

    /// Offers `exerciseID` on `machine` — on every cable station when it is one — and saves. Nothing is written when
    /// it is offered already. On a failed save the change is undone exactly and the error rethrown.
    func add(_ exerciseID: UUID, at machine: MachineInstance, now: Date = .now,
             save: (ModelContext) throws -> Void = { try $0.save() }) throws {
        guard let undo = try insertLink(exerciseID, at: machine, now: now) else { return }
        do { try save(context) } catch { undo(); throw error }
    }

    /// Adds the link without saving, for a caller that saves it with the exercise it creates. Returns how to undo it,
    /// or nil when it was offered already.
    func insertLink(_ exerciseID: UUID, at machine: MachineInstance, now: Date = .now) throws -> (() -> Void)? {
        guard Self.acceptsLinks(machine) else { throw MachineExerciseLinkError.machineHasNoList }
        guard !(try offeredIDs(on: machine)).contains(exerciseID) else { return nil }
        let shared = CableStation.contains(machine)
        if let row = try rows(for: exerciseID, shared: shared, machine: machine).canonical {
            // Removed before: bring the canonical row back rather than add a second one.
            let previous = (row.isRemoved, row.createdAt, row.updatedAt)
            row.isRemoved = false
            row.createdAt = now
            row.updatedAt = max(previous.2, now)
            return { row.isRemoved = previous.0; row.createdAt = previous.1; row.updatedAt = previous.2 }
        }
        let link = MachineExerciseLink(exerciseID: exerciseID, everyCableStation: shared, createdAt: now)
        context.insert(link)
        if !shared { link.machine = machine }
        return { [context] in link.machine = nil; context.delete(link) }
    }

    /// Stops offering `exerciseID` on `machine`: this machine's link, and on a cable station the shared one (so every
    /// station stops offering it — the caller's label says so). The machine's own list is never touched (D24), and
    /// history is untouched: links never decide where sets go. On a failed save the change is undone exactly.
    func remove(_ exerciseID: UUID, from machine: MachineInstance, now: Date = .now,
                save: (ModelContext) throws -> Void = { try $0.save() }) throws {
        var targets: [MachineExerciseLink] = []
        if let row = try rows(for: exerciseID, shared: false, machine: machine).canonical, !row.isRemoved {
            targets.append(row)
        }
        if CableStation.contains(machine),
           let row = try rows(for: exerciseID, shared: true, machine: machine).canonical, !row.isRemoved {
            targets.append(row)
        }
        guard !targets.isEmpty else { return }
        let previous = targets.map { ($0, $0.updatedAt) }
        for row in targets {
            row.isRemoved = true
            row.updatedAt = max(row.updatedAt, now)
        }
        do { try save(context) } catch {
            for (row, updatedAt) in previous { row.isRemoved = false; row.updatedAt = updatedAt }
            throw error
        }
    }

    /// Every row of one scope × exercise (duplicates included).
    private func rows(for exerciseID: UUID, shared: Bool, machine: MachineInstance) throws -> [MachineExerciseLink] {
        if shared {
            return try context.fetch(FetchDescriptor<MachineExerciseLink>(
                predicate: #Predicate { $0.everyCableStation && $0.exerciseID == exerciseID }))
        }
        return (machine.exerciseLinks ?? []).filter { !$0.isDeleted && !$0.everyCableStation && $0.exerciseID == exerciseID }
    }
}
