import Foundation
import SwiftData

// Gym logging 03: on a plate-loaded machine the weight box takes the plates on ONE side, and the app logs both.
//
// The stored weight is always the TOTAL (D39's rule), so records, volume, e1RM and the export's weight read it as before. What is
// stored beside it is only how it was entered.

/// How a set's weight was entered on a plate-loaded machine. Raw values are stored: never rename one.
///
/// Nil: entered before the app asked (or not on a plate-loaded machine). On those machines the user typed one side sometimes and the
/// total other times, so an old number is never halved, suggested as one side, or given a mode afterwards.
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
/// column's title holds for every box still to be logged.
enum PlateLoading {
    /// Gives `drafts` (some or all of the entry's open sets) the card's way of entering, and takes it away where the equipment no
    /// longer asks. A set that already has one keeps it. Stages only: the caller saves, with the change that led here.
    ///
    /// A number no way was stored with is never halved: last time's goes (nobody knows what it meant), and one typed or logged
    /// before the app asked, or on other equipment, stays in the box as the total it was typed as.
    static func settle(_ drafts: [SetRecord], of entry: ExerciseEntry, in context: ModelContext) throws {
        let open = drafts.filter { $0.isLive && $0.completedAt == nil }
        guard WorkoutSession.offersPerSide(entry) else {
            for set in open where set.weightEntry != nil { set.weightEntry = nil }
            return
        }
        let unsettled = open.filter { $0.weightEntry == nil }
        guard !unsettled.isEmpty else { return }
        let way = try current(of: entry, in: context)
        for set in unsettled {
            // On a bar (the machine was a rack) the number is a total for certain; this equipment has no bar.
            let isKnown = set.barWeightValue != nil
            set.barWeightValue = nil
            set.barNormalizedKg = nil
            if !isKnown, isOldSuggestion(set) { set.emptyOldSuggestion() }
            set.weightEntry = set.weightValue == nil || isKnown ? way : .total
        }
    }

    /// Whether `settle` has anything to do. Read by every row as it appears, so it only looks at the sets.
    static func isSettled(_ entry: ExerciseEntry) -> Bool {
        let offers = WorkoutSession.offersPerSide(entry)
        return WorkoutSession.orderedSets(of: entry).allSatisfy {
            !$0.isLive || $0.completedAt != nil || ($0.weightEntry != nil) == offers
        }
    }

    /// The equipment changed: a set with no number left takes the new machine's way. One that holds the user's own number keeps
    /// how they entered it.
    static func equipmentChanged(_ drafts: [SetRecord], of entry: ExerciseEntry, in context: ModelContext) throws {
        for set in drafts where set.completedAt == nil && set.weightValue == nil { set.weightEntry = nil }
        try settle(drafts, of: entry, in: context)
    }

    /// The card's way: its open sets', else its last logged set's, else as the machine was last used, else one side.
    static func current(of entry: ExerciseEntry, in context: ModelContext) throws -> WeightEntry {
        let sets = WorkoutSession.orderedSets(of: entry).filter(\.isLive)
        if let way = sets.first(where: { $0.completedAt == nil && $0.weightEntry != nil })?.weightEntry
            ?? sets.last(where: { $0.weightEntry != nil })?.weightEntry { return way }
        // A number typed or logged here without one stays as it is in its box, so the others are read like it.
        if sets.contains(where: { $0.weightValue != nil && $0.barWeightValue == nil && !isOldSuggestion($0) }) { return .total }
        return try lastUsed(on: entry, in: context) ?? .perSide
    }

    /// How the machine's weight was last entered: by this exercise, else by any (a station can have one with a single peg).
    private static func lastUsed(on entry: ExerciseEntry, in context: ModelContext) throws -> WeightEntry? {
        guard let machineID = entry.machine?.id else { return nil }
        let exerciseID = entry.exercise?.id ?? entry.snapshotExerciseID
        let entries = try context.fetch(FetchDescriptor<ExerciseEntry>(predicate: #Predicate { $0.snapshotMachineID == machineID }))
        func latest(_ entries: [ExerciseEntry]) -> WeightEntry? {
            entries.filter(\.isLive).flatMap { $0.sets ?? [] }
                .filter { $0.isLive && $0.completedAt != nil && $0.weightEntry != nil }
                .max { ($0.completedAt ?? .distantPast, $0.order) < ($1.completedAt ?? .distantPast, $1.order) }?.weightEntry
        }
        return latest(entries.filter { $0.snapshotExerciseID == exerciseID }) ?? latest(entries)
    }

    /// Last time's number, put in before the app asked how it was entered.
    private static func isOldSuggestion(_ set: SetRecord) -> Bool {
        guard set.weightEntry == nil, set.barWeightValue == nil, let source = set.suggestions[.weight] else { return false }
        return source != .setBefore
    }
}

extension SetRecord {
    /// The weight goes, and the reps with it when nobody typed those either.
    fileprivate func emptyOldSuggestion() {
        if !isTouched { return emptyNumbers() }
        weightValue = nil
        normalizedKg = nil
        weightSource = nil
    }
}
