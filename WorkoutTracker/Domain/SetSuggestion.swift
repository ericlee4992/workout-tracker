import Foundation
import SwiftData

// Gym logging 02 (D107): a draft set's values the user did not type — last time's, or the ones Add Set carries from the set just
// logged — are suggestions. They stand in the store (the check, the Lock Screen's Done and D100 log them from there); the row shows
// them in grey and never reads them back.
//
// Whose each number is, and where a suggested one came from, is stored with it (`SetRecord.weightSource`, `repsSource`) and changes in
// the same save. Nothing is worked out from equal numbers, and nothing is kept beside the store: both went wrong as soon as the
// numbers changed without it (codex-review-02, -02b).

/// The two number boxes of a set.
enum SetBox: Hashable, Sendable { case weight, reps }

/// Where the number in one box of a draft set comes from. Raw values are stored: never rename one.
enum SetNumberSource: String, Codable, CaseIterable, Sendable {
    /// The user's own: typed, or emptied (then there is no number, and none is offered again).
    case own
    /// Last time's, on this equipment.
    case lastTime
    /// Carried by Add Set from the last set logged in the card (B1).
    case setBefore
    /// Nobody typed it, but it is no longer last time's here: the exercise moved to other equipment, or the set became another
    /// type, while the other box held the user's own number, so the set was kept (D100).
    case other

    /// VoiceOver's words after the box's name.
    var spoken: String {
        switch self {
        case .lastTime: "last time's"
        case .setBefore: "from the set before"
        case .own, .other: "suggested"
        }
    }
}

extension SetRecord {
    /// The boxes of a draft that hold a suggestion rather than the user's own number, and where each came from.
    var suggestions: [SetBox: SetNumberSource] {
        guard !isDeleted, completedAt == nil else { return [:] }
        var found: [SetBox: SetNumberSource] = [:]
        // A draft filled by a build before the sources were stored has only `prefilledAt`.
        let unnamed: SetNumberSource? = prefilledAt == nil ? nil : .other
        if weightValue != nil, let source = weightSource ?? unnamed, source != .own { found[.weight] = source }
        if reps != nil, let source = repsSource ?? unnamed, source != .own { found[.reps] = source }
        return found
    }

    /// The user typed in or emptied a box of this draft, also when nothing is left in it.
    var isTouched: Bool { weightSource == .own || repsSource == .own }

    /// Untouched, with last time's numbers in it.
    var isFilledFromLastTime: Bool { prefilledAt != nil && (weightSource == .lastTime || repsSource == .lastTime) }

    /// The user typed or emptied `box`. The other keeps what it had, as a suggestion if it was one.
    func markOwn(_ box: SetBox) {
        guard completedAt == nil else { return clearSources() } // a logged set's numbers are its own
        let suggested = suggestions
        weightSource = box == .weight ? .own : weightSource ?? suggested[.weight]
        repsSource = box == .reps ? .own : repsSource ?? suggested[.reps]
        prefilledAt = nil
    }

    /// Both numbers were just filled in from `source`.
    func markFilled(from source: SetNumberSource, at date: Date = .now) {
        weightSource = weightValue == nil ? nil : source
        repsSource = reps == nil ? nil : source
        prefilledAt = date
    }

    /// Logged: the numbers are simply the set's, as in every set logged before the sources were stored.
    func clearSources() {
        weightSource = nil
        repsSource = nil
        prefilledAt = nil
    }

    /// No numbers, and nobody has touched it: like a new set. Its unit and bar stay.
    func emptyNumbers() {
        weightValue = nil
        normalizedKg = nil
        reps = nil
        clearSources()
    }

    /// The draft is now on other equipment, another preset or exercise. Numbers nobody typed go (D36), but a set the user typed in
    /// is kept whole (D100): what is still a suggestion in it no longer says it is last time's.
    func leaveContext() {
        guard completedAt == nil else { return }
        if prefilledAt != nil { return emptyNumbers() }
        forgetWhereFrom()
    }

    /// What is still a suggestion (from `source`, or any) stays one, without saying from where.
    func forgetWhereFrom(_ source: SetNumberSource? = nil) {
        for (box, from) in suggestions where source == nil || from == source {
            if box == .weight { weightSource = .other } else { repsSource = .other }
        }
    }
}
