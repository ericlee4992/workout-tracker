import SwiftUI

/// The set row of one exercise card that has the keyboard. Opening the bar, equipment or a preset does not end typing, and
/// each changes what the typed number means, so the card saves it first, as it was typed: under the old bar, unit and
/// machine (weight precision 01, codex-review-01 #1).
@MainActor
final class SetTyping {
    /// The set itself, not its id: a deleted one can no longer be asked.
    private var owner: ObjectIdentifier?
    private var commit: (() -> Bool)?

    func begin(_ set: SetRecord, commit: @escaping () -> Bool) {
        owner = ObjectIdentifier(set)
        self.commit = commit
    }

    /// Focus moves between rows in either order: only the row that still holds it lets go.
    func end(_ set: SetRecord) {
        guard owner == ObjectIdentifier(set) else { return }
        owner = nil
        commit = nil
    }

    /// False when the save failed: the typed text is still in its box, and nothing may change under it.
    func flush() -> Bool { commit?() ?? true }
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
