import Foundation
import SwiftData

// Gym logging 02: a draft set's values the user did not type — last time's, or the ones Add Set carries from the set just
// logged — are suggestions. They stand in the store (the check, the Lock Screen's Done and D100 log them from there); the row shows
// them in grey and never reads them back.
//
// Which ones they are is recorded, never guessed from equal numbers (codex-review-02 #1, #5): `prefilledAt` marks a set whose
// values are all suggestions; once a typed number clears that mark, `SetBoxNotes` says what is left.

/// The two number boxes of a set.
enum SetBox: String, Hashable, Codable, Sendable { case weight, reps }

/// Numbers a draft set may have been filled with, and where they come from.
struct SetSuggestion: Equatable, Sendable {
    enum Source: String, Codable, Sendable {
        case lastTime, setBefore
        /// Not typed, but where it came from cannot be told any more: the set before was corrected or deleted, or the
        /// exercise is on other equipment now.
        case unknown

        /// VoiceOver's words after the box's name.
        var spoken: String {
            switch self {
            case .lastTime: "last time's"
            case .setBefore: "from the set before"
            case .unknown: "suggested"
            }
        }
    }
    var source: Source
    var reps: Int?
    var weightValue: Double?
    var weightUnit: WeightUnit

    init(lastTime value: PreviousSetValue) {
        (source, reps) = (.lastTime, value.reps)
        (weightValue, weightUnit) = (value.weightValue, value.weightUnit)
    }

    init(setBefore set: SetRecord) {
        (source, reps) = (.setBefore, set.reps)
        (weightValue, weightUnit) = (set.weightValue, set.weightUnit)
    }

    private func matches(_ box: SetBox, of set: SetRecord) -> Bool {
        switch box {
        case .weight: set.weightValue == weightValue && set.weightUnit == weightUnit
        case .reps: set.reps == reps
        }
    }

    /// Where the values of an untouched draft can have come from: the last set logged above it, which Add Set carries (B1),
    /// or last time.
    static func candidates(for set: SetRecord, lastTime: PreviousSetValue?) -> [SetSuggestion] {
        guard !set.isDeleted, let entry = set.entry else { return [] }
        let above = WorkoutSession.orderedSets(of: entry).last { $0 !== set && $0.order < set.order && $0.completedAt != nil }
        return [above.map(SetSuggestion.init(setBefore:)), lastTime.map(SetSuggestion.init(lastTime:))].compactMap { $0 }
    }

    /// The boxes of a draft that hold a suggestion rather than the user's own value, and where each came from.
    ///
    /// An untouched set was filled whole from one place, so one that holds every number names it, and nothing less does.
    static func boxes(of set: SetRecord, notes: SetBoxNotes?, candidates: [SetSuggestion]) -> [SetBox: Source] {
        guard !set.isDeleted, set.completedAt == nil else { return [:] }
        guard set.prefilledAt != nil else { return notes?.suggestions(in: set) ?? [:] }
        let filled = [SetBox.weight, .reps].filter { $0 == .weight ? set.weightValue != nil : set.reps != nil }
        let source = candidates.first { candidate in filled.allSatisfy { candidate.matches($0, of: set) } }?.source ?? .unknown
        return Dictionary(uniqueKeysWithValues: filled.map { ($0, source) })
    }
}

/// What is known of a set once the user has touched one of its boxes: which are theirs (typed, emptied or logged), and what the
/// other still suggests. Kept with the running workout (`CardFolds`), and over a relaunch (`SetBoxNotesStore`).
struct SetBoxNotes: Equatable, Codable, Sendable {
    /// The number as it was suggested. A box that holds another one now was changed by something else, and is no suggestion.
    private struct Suggested: Equatable, Codable, Sendable {
        var value: Double
        var unit: WeightUnit?
        var source: SetSuggestion.Source
        /// What the exercise was done on. On another machine the number still is not the user's, but it is no longer "last
        /// time's" there.
        var context: String
    }

    private(set) var own: Set<SetBox> = []
    private var suggested: [SetBox: Suggested] = [:]

    /// The user has made `boxes` their own while the row showed `suggestions`.
    mutating func note(own boxes: Set<SetBox>, of set: SetRecord, showing suggestions: [SetBox: SetSuggestion.Source]) {
        for (box, source) in suggestions {
            guard let (value, unit) = Self.stored(box, in: set) else { continue }
            own.remove(box)
            suggested[box] = Suggested(value: value, unit: unit, source: source, context: Self.context(of: set))
        }
        own.formUnion(boxes)
        for box in boxes { suggested[box] = nil }
    }

    func suggestions(in set: SetRecord) -> [SetBox: SetSuggestion.Source] {
        var found: [SetBox: SetSuggestion.Source] = [:]
        for (box, noted) in suggested {
            guard let (value, unit) = Self.stored(box, in: set), value == noted.value, unit == noted.unit else { continue }
            found[box] = noted.context == Self.context(of: set) ? noted.source : .unknown
        }
        return found
    }

    private static func stored(_ box: SetBox, in set: SetRecord) -> (Double, WeightUnit?)? {
        switch box {
        case .weight: set.weightValue.map { ($0, set.weightUnit) }
        case .reps: set.reps.map { (Double($0), nil) }
        }
    }

    private static func context(of set: SetRecord) -> String {
        let entry = set.entry
        return [entry?.exercise?.id.uuidString, entry?.machine?.id.uuidString, entry?.freeWeightTag?.rawValue,
                entry?.preset?.id.uuidString, set.type.rawValue].map { $0 ?? "-" }.joined(separator: "|")
    }
}

/// `SetBoxNotes` by the row itself: two sets can share an `id` (codex-review-02 #6).
///
/// A list, not a dictionary: an identifier read back from JSON equals the row's but hashes differently (seen on iOS 27.3), so a
/// dictionary finds it only by chance.
struct SetBoxNotesByRow: Equatable, Codable, Sendable {
    private struct Entry: Equatable, Codable, Sendable {
        var row: PersistentIdentifier
        var notes: SetBoxNotes
    }

    private var entries: [Entry] = []
    var isEmpty: Bool { entries.isEmpty }

    subscript(row: PersistentIdentifier) -> SetBoxNotes? {
        get { entries.first { $0.row == row }?.notes }
        set {
            let index = entries.firstIndex { $0.row == row }
            switch (index, newValue) {
            case (let index?, let notes?): entries[index].notes = notes
            case (let index?, nil): entries.remove(at: index)
            case (nil, let notes?): entries.append(Entry(row: row, notes: notes))
            case (nil, nil): break
            }
        }
    }
}

/// The running workout's `SetBoxNotes`, so a box the user emptied stays empty, and a grey number stays grey, when the app is
/// closed and opened again (codex-review-02 #3). On this phone only, in UserDefaults: not in the store, whose format it must
/// not change. Missing or unreadable, a set reads as the store alone has it.
struct SetBoxNotesStore {
    struct Saved: Equatable, Codable {
        var workoutID: UUID
        var notes: SetBoxNotesByRow
    }

    static let key = "runningWorkoutBoxNotes"
    var defaults: UserDefaults = .standard

    func load() -> Saved? {
        defaults.data(forKey: Self.key).flatMap { try? JSONDecoder().decode(Saved.self, from: $0) }
    }

    /// Nothing to remember removes what was there; so does a failure to write it, since older notes would be wrong.
    func save(_ saved: Saved?) {
        guard let saved, let data = try? JSONEncoder().encode(saved) else { return defaults.removeObject(forKey: Self.key) }
        defaults.set(data, forKey: Self.key)
    }
}
