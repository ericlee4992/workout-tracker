import SwiftUI

/// The set rows of one exercise card whose boxes hold text that is not saved: the row with the keyboard, and any row whose
/// save failed. Opening the bar, equipment or a preset does not end typing, and each changes what the typed number means, so
/// the card saves it first, as it was typed: under the old bar, unit and machine (weight precision 01, codex-review-01 #1).
/// A number that cannot be saved stays in its box and holds those changes back until the user saves or discards it
/// (codex-review-01b #2).
@MainActor @Observable
final class SetTyping {
    private struct Row {
        /// False when it failed; the text is still in its box.
        var save: () -> Bool
        /// Shows the stored value again.
        var discard: () -> Void
    }

    /// Asks the user: Try Again or Discard.
    var saveFailed = false
    /// By the set itself, not its id: a deleted one can no longer be asked.
    @ObservationIgnored private var rows: [ObjectIdentifier: Row] = [:]
    @ObservationIgnored private var typing: ObjectIdentifier?

    /// The row's focus moved and it has tried to save. Focus moves between rows in either order, so a row that lost the
    /// keyboard speaks only for itself.
    func focusMoved(in set: SetRecord, isTyping: Bool, saved: Bool, save: @escaping () -> Bool, discard: @escaping () -> Void) {
        let id = ObjectIdentifier(set)
        if isTyping { typing = id } else if typing == id { typing = nil }
        rows[id] = isTyping || !saved ? Row(save: save, discard: discard) : nil
        if !saved { saveFailed = true }
    }

    /// The row is gone (deleted, folded away): there is no box left to save from.
    func remove(_ set: SetRecord) {
        let id = ObjectIdentifier(set)
        rows[id] = nil
        if typing == id { typing = nil }
    }

    /// Saves everything typed. False when some of it could not be, which the user is told: nothing may change under it.
    func flush() -> Bool {
        let saved = saveRows()
        if !saved { saveFailed = true }
        return saved
    }

    /// The alert's Try Again. A second failure is shown once the first alert has gone: set during its dismissal, it is lost.
    func retry() {
        guard !saveRows() else { return }
        Task {
            try? await Task.sleep(for: .milliseconds(450))
            if !saveRows() { saveFailed = true }
        }
    }

    func discard() {
        for row in rows.values { row.discard() }
        rows = rows.filter { $0.key == typing }
    }

    private func saveRows() -> Bool {
        var allSaved = true
        for (id, row) in rows {
            if !row.save() { allSaved = false } else if id != typing { rows[id] = nil }
        }
        return allSaved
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
