import Foundation
import SwiftData

// Live-workout 05 (D94) and machine updates 02 (D100): folding an exercise card during a workout.
//
// The folds (and the draft sets the user edited) are view state of ONE running workout, kept on the workout's runtime
// (`WorkoutHeartRateCoordinator.cardFolds`) rather than on the screen, so they survive minimise and resume. Closing the app
// forgets the folds (the user's choice; storing them would change the stored format). Only `boxNotes` are kept then, outside
// the store (`SetBoxNotesStore`; D107).
//
// A workout opens with only the card holding its next set open (`begin`); logging a planned card's last set opens the
// card the next set is in (`noteCompleted`).

/// Which exercise cards of one workout are folded. Kept until another workout takes over, also when the runtime ends:
/// a finish that fails leaves the workout running, with its folds and edited drafts (codex-review-02 #5). Everything is
/// read by the workout's ID, so a finished workout's are never seen again.
struct CardFolds: Equatable {
    /// The workout these folds belong to. Folds never carry over to another workout.
    private(set) var workoutID: UUID?
    private(set) var foldedEntryIDs: Set<UUID> = []
    /// Cards the auto-fold leaves alone — it folded them once, or the user reopened them — so a card the user
    /// reopened is not folded again under them. A card leaves this only when a set is logged in IT again
    /// (codex-review-05 #2: leaving on "seen with an open set" made the outcome depend on whether a set happened to
    /// be logged elsewhere while a draft was there).
    private var settledEntryIDs: Set<UUID> = []
    /// The boxes the user typed in, emptied or logged in this workout, by set (codex-review-05 #1, gym logging 02). A set
    /// row's own memory of them dies with the row, and folding removes the rows: a row rebuilt on unfold would prefill last
    /// time's values over fields the user cleared on purpose (a cleared field is nil in the store, like an untouched one),
    /// and could not tell a typed number from a grey one.
    private var boxNotes = SetBoxNotesByRow()
    /// Drafts whose bar, or no bar, the user picked, with the equipment it was picked for: a rack's bar says nothing about
    /// the machine chosen next. The store cannot tell a picked bar from an inherited one (codex-review-02b #1).
    private var chosenBars: [PersistentIdentifier: BarChoice] = [:]
    /// The opening folds were made (D100): once per workout while the app runs, also when there was nothing to fold,
    /// so a minimise and resume never folds a card that was open.
    private var hasBegun = false
    /// The card the app just opened because its turn came: the screen scrolls to it, then says so (`revealed`). Kept
    /// here because Done on the Lock Screen opens a card while the screen is off or minimised.
    private(set) var revealEntryID: UUID?

    /// The cards one logged set folded and opened, each in workout order: for the screen's announcements.
    struct Moves: Equatable {
        var folded: [ExerciseEntry] = []
        var opened: [ExerciseEntry] = []
    }

    init() {}

    /// The app was opened again: what the last launch knew of the running workout's boxes.
    init(restoring saved: SetBoxNotesStore.Saved?) {
        guard let saved else { return }
        workoutID = saved.workoutID
        boxNotes = saved.notes
    }

    /// What a relaunch must still know.
    var savedNotes: SetBoxNotesStore.Saved? {
        guard let workoutID, !boxNotes.isEmpty else { return nil }
        return SetBoxNotesStore.Saved(workoutID: workoutID, notes: boxNotes)
    }

    /// What the user has done in the set's boxes; nil when nothing.
    func notes(of set: SetRecord, in workoutID: UUID) -> SetBoxNotes? {
        self.workoutID == workoutID ? boxNotes[set.persistentModelID] : nil
    }

    func wasEdited(_ set: SetRecord, in workoutID: UUID) -> Bool { notes(of: set, in: workoutID)?.own.isEmpty == false }

    /// The user typed in, emptied or logged `boxes` while the row showed `suggestions`: a box among those keeps its number as a
    /// suggestion, also when the set it came from changes later.
    mutating func noteEdited(_ set: SetRecord, _ boxes: Set<SetBox>, showing suggestions: [SetBox: SetSuggestion.Source] = [:],
                             in workoutID: UUID) {
        adopt(workoutID)
        var notes = boxNotes[set.persistentModelID] ?? SetBoxNotes()
        notes.note(own: boxes, of: set, showing: suggestions)
        boxNotes[set.persistentModelID] = notes
    }

    /// The workout is saved or discarded: nothing of its boxes is needed any more.
    mutating func forgetBoxes(of workoutID: UUID) {
        if self.workoutID == workoutID { boxNotes = SetBoxNotesByRow() }
    }

    /// The user picked a bar (or none) for the entry's open sets.
    mutating func noteBarChosen(for entry: ExerciseEntry, in workoutID: UUID) {
        adopt(workoutID)
        for set in WorkoutSession.orderedSets(of: entry) where set.completedAt == nil {
            chosenBars[set.persistentModelID] = BarChoice(set, on: entry)
        }
    }

    /// Add Set copied the set above, its bar too: a picked bar is picked for the new set as well. Not once a set is logged
    /// in the card — then the new one carries that set's values, and last time's no longer fill it (B1).
    mutating func noteAdded(_ set: SetRecord, in workoutID: UUID) {
        guard let entry = set.entry else { return }
        let sets = WorkoutSession.orderedSets(of: entry)
        guard sets.allSatisfy({ $0.completedAt == nil }), let index = sets.firstIndex(where: { $0 === set }), index > 0,
              choseBar(sets[index - 1], in: workoutID) else { return }
        chosenBars[set.persistentModelID] = BarChoice(set, on: entry)
    }

    /// Whether the draft's bar now is the one the user picked, on the equipment it is on now. Compared with the bar itself:
    /// a change of machine takes the bar away, and coming back does not make "no bar" the pick (codex-review-02c #3).
    func choseBar(_ set: SetRecord, in workoutID: UUID) -> Bool {
        guard self.workoutID == workoutID, let entry = set.entry, let choice = chosenBars[set.persistentModelID] else { return false }
        return choice == BarChoice(set, on: entry)
    }

    private struct BarChoice: Equatable {
        var equipment: String
        /// nil: no bar. With its unit: there are 15 kg and 15 lb bars (D40; codex-review-02d).
        var bar: BarWeight?

        init(_ set: SetRecord, on entry: ExerciseEntry) {
            equipment = entry.machine?.id.uuidString ?? entry.freeWeightTag?.rawValue ?? ""
            bar = set.resolvedBarWeight
        }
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
            // Folded again before the list got to it: the user is not going there.
            revealed(entryID)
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

    private mutating func adopt(_ workoutID: UUID) {
        if self.workoutID != workoutID {
            self.workoutID = workoutID
            foldedEntryIDs = []
            settledEntryIDs = []
            boxNotes = SetBoxNotesByRow()
            chosenBars = [:]
            hasBegun = false
            revealEntryID = nil
        }
    }

    // MARK: The opening folds (D100)

    /// The workout is on screen, for the first time while the app runs (a start, or the app opened again mid-workout):
    /// the card holding the next set opens and the rest fold. With nothing left to do, the card last logged in stays
    /// open. One card alone is never folded. Later calls do nothing.
    mutating func begin(_ workout: Workout) {
        guard workout.isLive, workout.finishedAt == nil else { return }
        adopt(workout.id)
        guard !hasBegun else { return }
        let entries = WorkoutSession.orderedEntries(of: workout).filter(\.isLive)
        let current = WorkoutSession.nextSet(in: workout)?.entry ?? Self.lastLogged(in: entries) ?? entries.first
        foldAll(entries, around: current, in: workout)
    }

    private mutating func foldAll(_ entries: [ExerciseEntry], around current: ExerciseEntry?, in workout: Workout) {
        hasBegun = true
        guard entries.count > 1, let current else { return }
        let open = Set([current.id] + Self.unfinishedPartners(of: current, in: workout).map(\.id))
        for entry in entries where !open.contains(entry.id) { foldedEntryIDs.insert(entry.id) }
        // A start shows the top of the list; mid-workout the open card can be below the screen.
        if current.id != entries.first?.id { revealEntryID = current.id }
    }

    /// The other cards of its superset that still have a set to do: a superset alternates, so its cards open together.
    private static func unfinishedPartners(of entry: ExerciseEntry, in workout: Workout) -> [ExerciseEntry] {
        Supersets.run(containing: entry, in: workout).filter { $0.id != entry.id && $0.isLive && !isFinished($0) }
    }

    private static func lastLogged(in entries: [ExerciseEntry]) -> ExerciseEntry? {
        entries.compactMap { entry in (entry.sets ?? []).filter(\.isLive).compactMap(\.completedAt).max().map { (entry, $0) } }
            .max { $0.1 < $1.1 }?.0
    }

    /// The screen showed the card (or it is gone): nothing is waiting to be scrolled to.
    /// Machine updates 06 (D104): a scan found a machine already on a card in this workout — that card opens and the
    /// screen scrolls to it, rather than a second entry on the same machine.
    mutating func reveal(_ entry: ExerciseEntry, in workoutID: UUID) {
        setFolded(false, entry: entry, in: workoutID)
        revealEntryID = entry.id
    }

    mutating func revealed(_ entryID: UUID) {
        if revealEntryID == entryID { revealEntryID = nil }
    }

    /// A card is finished when it has sets and every one (warmups too) is done. An exercise with no sets is not.
    static func isFinished(setsCompleted: [Bool]) -> Bool {
        !setsCompleted.isEmpty && setsCompleted.allSatisfy { $0 }
    }

    static func isFinished(_ entry: ExerciseEntry) -> Bool {
        isFinished(setsCompleted: WorkoutSession.orderedSets(of: entry).map { $0.completedAt != nil })
    }

    /// A set was just completed, by the set row's check or the Lock Screen's Done.
    ///
    /// **Auto-fold (D94):** every OTHER finished card folds — the user has moved on from it. The card the set is in
    /// never folds here, even when that was its last set: a new exercise starts with one set, and folding on it would
    /// hide Add Set and the row just logged.
    ///
    /// **The next card opens (D100)** when this was the last set of a planned exercise — the card holding the
    /// workout's next set, the one the "Next" tag names, also when the user folded it ("not now", and now it is its
    /// turn) — and when the next set is in another card of the same superset. An exercise added by hand moves nobody
    /// on: it grows set by set, so its only set is always "the last", and Add Set must stay in reach.
    @discardableResult
    mutating func noteCompleted(_ set: SetRecord) -> Moves {
        guard set.isLive, let entry = set.entry, entry.isLive, let workout = entry.workout, workout.isLive
        else { return Moves() }
        adopt(workout.id)
        // The card just logged in is being worked on again: whatever was settled about it no longer holds (a card
        // reopened by hand, then given another set, folds once the user moves on from it).
        settledEntryIDs.remove(entry.id)
        // Logged: both numbers are the user's from now on, also once the set is un-completed.
        noteEdited(set, [.weight, .reps], in: workout.id)
        let entries = WorkoutSession.orderedEntries(of: workout).filter(\.isLive)
        var moves = Moves()
        for other in entries {
            guard other.id != entry.id, !settledEntryIDs.contains(other.id), Self.isFinished(other) else { continue }
            settledEntryIDs.insert(other.id)
            if foldedEntryIDs.insert(other.id).inserted { moves.folded.append(other) }
        }
        // Done on the Lock Screen after the app was closed: no screen has made the opening folds yet. The card just
        // logged in is the open one, as it would have been.
        if !hasBegun { foldAll(entries, around: entry, in: workout) }
        // Done on the Lock Screen logs the next set wherever it is, also in a folded card: the user is in it now.
        if foldedEntryIDs.remove(entry.id) != nil {
            moves.opened.append(entry)
            revealEntryID = entry.id
        }
        moves.opened += openNext(after: entry, among: entries, in: workout)
        return moves
    }

    private mutating func openNext(after entry: ExerciseEntry, among entries: [ExerciseEntry],
                                   in workout: Workout) -> [ExerciseEntry] {
        guard let next = WorkoutSession.nextSet(in: workout)?.entry, next.isLive, next.id != entry.id else { return [] }
        let partners = Self.unfinishedPartners(of: entry, in: workout)
        // Targets came with a template, Repeat or an AI routine; an exercise added by hand has none. A card split off by a
        // machine, preset or dumbbell change carries the rest of them (`WorkoutSession.split`).
        let planned = entry.plannedRepsBySet.count
        let finishedPlan = planned > 0 && Self.isFinished(entry)
        guard finishedPlan || partners.contains(where: { $0.id == next.id }) else { return [] }

        let turn = Set([next.id] + Self.unfinishedPartners(of: next, in: workout).map(\.id))
        let opened = entries.filter { turn.contains($0.id) && foldedEntryIDs.contains($0.id) }
        for card in opened {
            foldedEntryIDs.remove(card.id)
            settledEntryIDs.remove(card.id)
        }
        // A set beyond the plan, with the next card open already: the user is staying here, so nothing scrolls.
        if !opened.isEmpty || (finishedPlan && WorkoutSession.orderedSets(of: entry).count <= planned) {
            revealEntryID = next.id
        }
        return opened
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
