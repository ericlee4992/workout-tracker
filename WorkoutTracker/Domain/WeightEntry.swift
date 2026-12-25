import Foundation
import SwiftData

// Gym logging 03: on a plate-loaded machine the weight box takes the plates on ONE side, and the app logs both.
//
// The stored weight is always the TOTAL (D39's rule), so records, volume, e1RM and the export's weight read it as before. What is
// stored beside it is only how it was entered.

/// How a set's weight was entered on a plate-loaded machine. Raw values are stored: never rename one.
///
/// Nil: entered before the app asked, or logged on other equipment. On plate-loaded machines the user typed one side sometimes and
/// the total other times, so an old number is never halved, suggested as one side, or given a mode afterwards.
enum WeightEntry: String, Codable, CaseIterable, Sendable {
    /// The plates on one side; the total is twice that. No empty weight is added (the user, 2026-12-23: "Plates only").
    case perSide
    /// The whole weight: a machine with one peg, or one arm at a time.
    case total
}

/// What the number in a set's weight box means. The one answer for everything that shows, saves or judges that number
/// (`SetRecord.weightReading`): two readers that disagree would log a set doubled or halved.
enum WeightReading: Equatable, Sendable {
    case total
    case perSide
    /// The plates on one end of a bar of this weight, in the set's unit (D39).
    case bar(Double)

    /// The box takes plates, not the total.
    var takesPlates: Bool { self != .total }

    /// The total a number in the box stands for.
    func total(from entered: Double) -> Double {
        switch self {
        case .total: entered
        case .perSide: BarbellMath.total(barWeight: 0, platesPerSide: entered)
        case .bar(let bar): BarbellMath.total(barWeight: bar, platesPerSide: entered)
        }
    }

    /// The number the box shows for a stored total. Nil when there is none: a total lighter than its bar.
    func entered(from total: Double) -> Double? {
        switch self {
        case .total: total
        case .perSide: BarbellMath.platesPerSide(total: total, barWeight: 0)
        case .bar(let bar): BarbellMath.platesPerSide(total: total, barWeight: bar)
        }
    }
}

extension WeightReading {
    /// How a logged set was loaded: "45 + 45 × 2 = 135 lb" on a bar, "45 × 2 = 90 lb" on a plate-loaded machine. Nil for a total.
    func breakdownLabel(total: Double, unit: WeightUnit) -> String? {
        switch self {
        case .total: nil
        case .perSide: BarbellMath.breakdownLabel(barWeight: 0, total: total, unit: unit)
        case .bar(let bar): BarbellMath.breakdownLabel(barWeight: bar, total: total, unit: unit)
        }
    }
}

extension SetRecord {
    var weightReading: WeightReading {
        guard !isDeleted else { return .total }
        if let barWeightValue { return .bar(barWeightValue) }
        guard weightEntry == .perSide else { return .total }
        // A logged set keeps how it was entered. A draft whose machine is no longer plate-loaded takes a total again.
        if completedAt == nil, let entry, !WorkoutSession.offersPerSide(entry) { return .total }
        return .perSide
    }
}

/// Which way an exercise card takes its weight, and giving it to the card's open sets. All of them read the same way, so the
/// switch and the column's title hold for every box still to be logged.
///
/// A number with no way stored is **unknown** on these machines: from before the app asked, one side or both. It is never suggested,
/// carried or halved, and stays without one until the user types a weight over it. While an open set holds one of the user's own
/// (typed before the update, or an old set un-completed), the card reads totals, which shows that number as it was typed.
///
/// So that it stays unknown wherever the set goes, and a total typed today stays known, a weight typed on ANY equipment is marked
/// `total` on the OPEN set as it is typed: other equipment, or a category edited later, cannot tell the two apart. Logging the set
/// decides once what is kept: the way on a plate-loaded machine, nothing elsewhere (`WorkoutSession.toggleCompletion`). Nothing
/// decides it again, so a category edited afterwards, before or after Finish, changes no logged set.
enum PlateLoading {
    /// Whether `set` holds a number that may be one side or both: any without a way, on a machine that asks. A bar proves nothing
    /// (the machine was a rack): it can be picked for a number that was already in the box (codex-review-03c #2).
    static func isUnknown(_ set: SetRecord) -> Bool {
        guard set.isLive, set.weightEntry == nil, set.weightValue != nil, let entry = set.entry else { return false }
        return WorkoutSession.offersPerSide(entry)
    }

    /// An unknown number the user did not type, put in before the app asked. `settle` takes it out; until then it is neither shown on
    /// the Lock Screen nor logged.
    static func holdsOldSuggestion(_ set: SetRecord) -> Bool {
        set.isLive && set.completedAt == nil && isUnknown(set) && set.suggestions[.weight] != nil
    }

    /// Gives every open set of the entry one way of entering, and takes it away where the equipment does not ask. A stored total
    /// is only read again. `way`: the one to use; nil for the card's own (`current`). Stages only: the caller saves, with the
    /// change that led here.
    static func settle(_ entry: ExerciseEntry, to way: WeightEntry? = nil, in context: ModelContext) throws {
        let open = openSets(of: entry), offersPerSide = WorkoutSession.offersPerSide(entry)
        // Also so that nothing is assigned: a row given the value it has is written again (codex-review-03c #4).
        guard (offersPerSide && way != nil) || !isSettled(entry) else { return }
        guard offersPerSide else {
            // Read as totals here; a number that was known still is.
            for set in open where set.weightEntry != nil { set.weightEntry = set.weightValue == nil ? nil : .total }
            return
        }
        // This equipment has no bar (the machine was a rack). The total stays, known if it was typed.
        for set in open where set.barWeightValue != nil {
            set.barWeightValue = nil
            set.barNormalizedKg = nil
        }
        let keepsUnknown = open.contains { isUnknown($0) && !holdsOldSuggestion($0) }
        let way = keepsUnknown ? .total : try way ?? current(of: entry, in: context)
        for set in open {
            if holdsOldSuggestion(set) { set.emptyOldSuggestion() }
            if !isUnknown(set) { set.weightEntry = way }
        }
    }

    /// Whether `settle` has anything to do. Read by every row as it appears, so it only looks at the sets.
    static func isSettled(_ entry: ExerciseEntry) -> Bool {
        let open = openSets(of: entry)
        guard WorkoutSession.offersPerSide(entry) else {
            return open.allSatisfy { $0.weightEntry == nil || ($0.weightEntry == .total && $0.weightValue != nil) }
        }
        let unknown = open.filter(isUnknown)
        let ways = Set(open.filter { !isUnknown($0) }.map(\.weightEntry))
        return !open.contains { $0.barWeightValue != nil } && !unknown.contains(where: holdsOldSuggestion)
            && !ways.contains(nil) && (unknown.isEmpty ? ways.count <= 1 : ways.isSubset(of: [.total]))
    }

    /// The user's pick on the card's switch. An unknown number cannot be read as one side, so that box is emptied to be typed; the
    /// reps beside it are the user's and stay.
    static func choose(_ way: WeightEntry, for entry: ExerciseEntry, in context: ModelContext) throws {
        if way == .perSide {
            for set in openSets(of: entry) where isUnknown(set) && !holdsOldSuggestion(set) {
                set.weightValue = nil
                set.normalizedKg = nil
                // Emptied on purpose: not filled again, also after a relaunch, and not taken for a set nobody touched.
                set.markOwn(.weight)
            }
        }
        try settle(entry, to: way, in: context)
    }

    /// The open sets are on another machine now: they take the way it was last used, not the one they came with, and a number the
    /// user typed keeps its total.
    static func equipmentChanged(_ entry: ExerciseEntry, in context: ModelContext) throws {
        guard WorkoutSession.offersPerSide(entry) else { return try settle(entry, in: context) }
        try settle(entry, to: try lastUsed(on: entry, in: context) ?? .perSide, in: context)
    }

    /// The card's way: its open sets', else its last logged set's, else as the machine was last used, else one side.
    static func current(of entry: ExerciseEntry, in context: ModelContext) throws -> WeightEntry {
        if let way = openSets(of: entry).lazy.compactMap(\.weightEntry).first { return way }
        for set in WorkoutSession.orderedSets(of: entry).reversed() where set.isLive && set.completedAt != nil {
            // Logged before the app asked: its number stands as typed, so the boxes beside it are read like it.
            if let way = set.weightEntry ?? (isUnknown(set) ? .total : nil) { return way }
        }
        return try lastUsed(on: entry, in: context) ?? .perSide
    }

    private static func openSets(of entry: ExerciseEntry) -> [SetRecord] {
        WorkoutSession.orderedSets(of: entry).filter { $0.isLive && $0.completedAt == nil }
    }

    /// How the machine's weight was last entered: by this exercise, else by any (a station can have one with a single peg).
    private static func lastUsed(on entry: ExerciseEntry, in context: ModelContext) throws -> WeightEntry? {
        guard let machineID = entry.machine?.id else { return nil }
        let exerciseID = entry.exercise?.id ?? entry.snapshotExerciseID
        let entries = try context.fetch(FetchDescriptor<ExerciseEntry>(predicate: #Predicate { $0.snapshotMachineID == machineID }))
        // On a bar nobody was asked.
        func isAnswer(_ set: SetRecord) -> Bool {
            set.isLive && set.completedAt != nil && set.weightEntry != nil && set.barWeightValue == nil
        }
        func latest(_ entries: [ExerciseEntry]) -> WeightEntry? {
            entries.filter(\.isLive).flatMap { $0.sets ?? [] }
                .filter(isAnswer)
                .max { ($0.completedAt ?? .distantPast, $0.order) < ($1.completedAt ?? .distantPast, $1.order) }?.weightEntry
        }
        return latest(entries.filter { $0.snapshotExerciseID == exerciseID }) ?? latest(entries)
    }
}

extension SetRecord {
    /// A weight nobody typed goes, and the reps with it when nobody typed those either.
    fileprivate func emptyOldSuggestion() {
        if !isTouched { return emptyNumbers() }
        weightValue = nil
        normalizedKg = nil
        weightSource = nil
    }
}
