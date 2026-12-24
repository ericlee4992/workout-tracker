import SwiftUI

/// The set rows of one exercise card whose boxes hold text that is not saved: the row with the keyboard, and any row whose
/// save failed. Opening the bar, equipment or a preset does not end typing, and each changes what the typed number means, so
/// the card saves it first, as it was typed: under the old bar, unit and machine (weight precision 01, codex-review-01 #1).
///
/// A failed save is only told (`saveFailed`): the number stays in its box and the next action tries again — leaving a box,
/// the check, or a change that needs it saved first, which waits until it is (codex-review-01b #2). There is nothing else to
/// choose, so no answer to the message can touch another row or repeat half of an action (codex-review-01c).
@MainActor @Observable
final class SetTyping {
    /// Shows "Couldn't Save".
    var saveFailed = false
    /// Each row's save, false when it failed. By the set itself, not its id: a deleted one can no longer be asked.
    @ObservationIgnored private var saves: [ObjectIdentifier: () -> Bool] = [:]
    @ObservationIgnored private var typing: ObjectIdentifier?

    /// A row's focus moved, or an action of it failed, and it has tried to save. Focus moves between rows in either order,
    /// so a row that lost the keyboard speaks only for itself.
    func update(_ set: SetRecord, isTyping: Bool, isSaved: Bool, save: @escaping () -> Bool) {
        let id = ObjectIdentifier(set)
        if isTyping { typing = id } else if typing == id { typing = nil }
        saves[id] = isTyping || !isSaved ? save : nil
        if !isSaved { saveFailed = true }
    }

    /// The row is gone (deleted, folded away): there is no box left to save from.
    func remove(_ set: SetRecord) {
        let id = ObjectIdentifier(set)
        saves[id] = nil
        if typing == id { typing = nil }
    }

    /// Saves everything typed. False when some of it could not be, which the user is told: nothing may change under it.
    /// `deleting`: the row about to be deleted. Its typing goes with it, and is still there when the delete fails.
    func flush(deleting deleted: SetRecord? = nil) -> Bool {
        for (id, save) in saves where id != deleted.map(ObjectIdentifier.init) {
            if !save() { saveFailed = true; return false }
            if id != typing { saves[id] = nil }
        }
        return true
    }
}

extension EnvironmentValues {
    @Entry var setTyping: SetTyping?
}

extension Binding where Value: Equatable {
    /// A text field also writes its text back untouched when the keyboard comes or goes. Where the shown number is rounded
    /// and the setter means "the user answered", that write must not count.
    var changesOnly: Binding<Value> {
        Binding(get: { wrappedValue }, set: { if $0 != wrappedValue { wrappedValue = $0 } })
    }
}
