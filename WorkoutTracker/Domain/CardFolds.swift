import Foundation

// Live-workout 05 (D94): folding an exercise card during a workout.
//
// The folds (and the draft sets the user edited) are view state of ONE running workout, kept on the workout's runtime
// (`WorkoutHeartRateCoordinator.cardFolds`) rather than on the screen, so they survive minimise and resume. They are
// never stored: closing the app forgets them (the user's choice; storing them would change the stored format).

/// Which exercise cards of one workout are folded.
struct CardFolds: Equatable {
    /// The workout these folds belong to. Folds never carry over to another workout.
    private(set) var workoutID: UUID?
    private(set) var foldedEntryIDs: Set<UUID> = []
    /// Cards the auto-fold leaves alone — it folded them once, or the user reopened them — so a card the user
    /// reopened is not folded again under them. A card leaves this only when a set is logged in IT again
    /// (codex-review-05 #2: leaving on "seen with an open set" made the outcome depend on whether a set happened to
    /// be logged elsewhere while a draft was there).
    private var settledEntryIDs: Set<UUID> = []
    /// Draft sets the user edited in this workout (codex-review-05 #1). A set row's own "edited" memory dies with the
    /// row, and folding removes the rows: a row rebuilt on unfold would prefill last time's values over fields the
    /// user cleared on purpose (a cleared field is nil in the store, like an untouched one).
    private var editedSetIDs: Set<UUID> = []

    func wasEdited(_ setID: UUID, in workoutID: UUID) -> Bool {
        self.workoutID == workoutID && editedSetIDs.contains(setID)
    }

    mutating func noteEdited(_ setID: UUID, in workoutID: UUID) {
        adopt(workoutID)
        editedSetIDs.insert(setID)
    }

    func isFolded(_ entryID: UUID, in workoutID: UUID) -> Bool {
        self.workoutID == workoutID && foldedEntryIDs.contains(entryID)
    }

    /// The user's own fold or unfold (the chevron, a tap on the folded card). `isFinished`: every set of the card is
    /// done right now.
    mutating func setFolded(_ folded: Bool, entryID: UUID, in workoutID: UUID, isFinished: Bool) {
        adopt(workoutID)
        if folded {
            foldedEntryIDs.insert(entryID)
        } else {
            foldedEntryIDs.remove(entryID)
            // A FINISHED card reopened by hand: the auto-fold leaves it open until a set is logged in it again.
            // Reopening an unfinished card promises nothing (codex-review-05b #2): once it is finished and the user
            // logs elsewhere, it folds like any other — and it also loses a protection it still had from an earlier
            // auto-fold (codex-review-05c).
            if isFinished { settledEntryIDs.insert(entryID) } else { settledEntryIDs.remove(entryID) }
        }
    }

    /// As above, reading the card's state off the entry.
    mutating func setFolded(_ folded: Bool, entry: ExerciseEntry, in workoutID: UUID) {
        let sets = entry.isLive ? WorkoutSession.orderedSets(of: entry) : []
        setFolded(folded, entryID: entry.id, in: workoutID,
                  isFinished: Self.isFinished(setsCompleted: sets.map { $0.completedAt != nil }))
    }

    /// The workout ended (finished or cancelled): its folds go with it. Another workout's folds are left alone.
    mutating func end(_ workoutID: UUID?) {
        guard self.workoutID == nil || self.workoutID == workoutID else { return }
        self = CardFolds()
    }

    private mutating func adopt(_ workoutID: UUID) {
        if self.workoutID != workoutID {
            self.workoutID = workoutID
            foldedEntryIDs = []
            settledEntryIDs = []
            editedSetIDs = []
        }
    }

    /// A card is finished when it has sets and every one (warmups too) is done. An exercise with no sets is not.
    static func isFinished(setsCompleted: [Bool]) -> Bool {
        !setsCompleted.isEmpty && setsCompleted.allSatisfy { $0 }
    }

    /// Auto-fold (D94): a set was just completed in one exercise, so every OTHER finished card folds — the user has
    /// moved on from it. The card the set is in never folds here, even when that was its last set: a new exercise
    /// starts with one set, and folding on it would hide Add Set and the row just logged. Returns the cards folded
    /// now, in workout order.
    @discardableResult
    mutating func noteCompleted(_ set: SetRecord) -> [ExerciseEntry] {
        guard set.isLive, let entry = set.entry, entry.isLive, let workout = entry.workout, workout.isLive
        else { return [] }
        adopt(workout.id)
        // The card just logged in is being worked on again: whatever was settled about it no longer holds (a card
        // reopened by hand, then given another set, folds once the user moves on from it).
        settledEntryIDs.remove(entry.id)
        var folded: [ExerciseEntry] = []
        for other in WorkoutSession.orderedEntries(of: workout) where other.isLive {
            let sets = WorkoutSession.orderedSets(of: other)
            guard other.id != entry.id, !settledEntryIDs.contains(other.id),
                  Self.isFinished(setsCompleted: sets.map { $0.completedAt != nil })
            else { continue }
            settledEntryIDs.insert(other.id)
            if foldedEntryIDs.insert(other.id).inserted { folded.append(other) }
        }
        return folded
    }
}

/// What a folded card says under the name: "Done · 3 sets", "1 of 3 sets", "3 sets".
struct FoldedCardSummary: Equatable {
    var completed: Int
    var total: Int
    /// The workout's next set is in this card.
    var holdsNext: Bool

    var isDone: Bool { total > 0 && completed == total }

    var text: String {
        if total == 0 { return "No sets" }
        if isDone { return "Done · \(Self.sets(total))" }
        if completed == 0 { return Self.sets(total) }
        return "\(completed) of \(Self.sets(total))"
    }

    /// VoiceOver's value for the folded card: the state, then the same facts in words.
    var spoken: String {
        var parts = ["Folded"]
        if holdsNext && !isDone { parts.append("Next") }
        if total == 0 {
            parts.append("No sets")
        } else if isDone {
            parts.append("Done, \(Self.sets(total))")
        } else if completed == 0 {
            parts.append(Self.sets(total))
        } else {
            parts.append("\(completed) of \(Self.sets(total)) done")
        }
        return parts.joined(separator: ", ")
    }

    private static func sets(_ count: Int) -> String { count == 1 ? "1 set" : "\(count) sets" }

    init(completed: Int, total: Int, holdsNext: Bool) {
        self.completed = completed
        self.total = total
        self.holdsNext = holdsNext
    }

    /// From the entry's own sets (never another entry's): its completed count, and whether `nextSetID` is one of them.
    init(entry: ExerciseEntry, nextSetID: UUID?) {
        let sets = entry.isLive ? WorkoutSession.orderedSets(of: entry) : []
        self.init(completed: sets.filter { $0.completedAt != nil }.count, total: sets.count,
                  holdsNext: nextSetID.map { id in sets.contains { $0.id == id } } ?? false)
    }
}
