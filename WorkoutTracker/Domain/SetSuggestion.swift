import Foundation

// Gym logging 02: a draft set's values the user did not type — last time's, or the ones Add Set carries from the set just
// logged — are suggestions. They stand in the store (the check, the Lock Screen's Done and D100 log them from there); the row shows
// them in grey and never reads them back.

/// The two number boxes of a set.
enum SetBox: Hashable, Sendable { case weight, reps }

/// Numbers a draft set may have been filled with, and where they come from.
struct SetSuggestion: Equatable, Sendable {
    enum Source: Equatable, Sendable { case lastTime, setBefore }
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

    /// Whether the set holds this suggestion's value in `box`.
    func matches(_ box: SetBox, of set: SetRecord) -> Bool {
        switch box {
        case .weight: weightValue != nil && set.weightValue == weightValue && set.weightUnit == weightUnit
        case .reps: reps != nil && set.reps == reps
        }
    }

    /// What `set` may have been filled with, the likeliest first: the last set logged in the card, whose numbers Add Set
    /// carries (B1), then last time's.
    static func candidates(for set: SetRecord, lastTime: PreviousSetValue?) -> [SetSuggestion] {
        guard !set.isDeleted, let entry = set.entry else { return [] }
        let logged = WorkoutSession.orderedSets(of: entry).last { $0.id != set.id && $0.completedAt != nil }
        return [logged.map(SetSuggestion.init(setBefore:)), lastTime.map(SetSuggestion.init(lastTime:))].compactMap { $0 }
    }

    /// The boxes of a draft that hold a suggestion rather than the user's own value.
    ///
    /// `prefilledAt` is one mark for the whole set and any typed value clears it, so a typed weight beside untouched reps is
    /// known two ways. While the app runs, `own` names the boxes the user typed in (`CardFolds`). After a relaunch nothing
    /// does, and it is read off the values: one box holds a candidate's number and the other does not. That can be wrong
    /// only in how it LOOKS — reps typed as the same number show grey — never in what is logged.
    static func boxes(of set: SetRecord, own: Set<SetBox>, candidates: [SetSuggestion]) -> Set<SetBox> {
        guard !set.isDeleted, set.completedAt == nil else { return [] }
        let filled = [SetBox.weight, .reps].filter { $0 == .weight ? set.weightValue != nil : set.reps != nil }
        if set.prefilledAt != nil { return Set(filled) }
        return Set(filled.filter { box in
            let other: SetBox = box == .weight ? .reps : .weight
            return !own.contains(box) && candidates.contains {
                $0.matches(box, of: set) && (own.contains(other) || !$0.matches(other, of: set))
            }
        })
    }
}
