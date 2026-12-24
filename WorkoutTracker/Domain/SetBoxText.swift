import Foundation

/// The text in one number box of a live set row, and whether the user typed it.
///
/// The box shows a rounded figure (21.13 a side for 21.125), so its text is not the stored value: only typed text may be
/// saved. An untouched box is never read back (weight precision 01).
///
/// A suggestion (gym logging 02) is not text at all: the box is empty and shows it in grey, so typing replaces it. Typed and
/// then deleted, the box is empty and stays so (the user, 2026-12-23).
struct SetBoxText: Equatable {
    private(set) var text: String
    private(set) var isTyped = false
    /// The stored value, shown in grey: nobody typed it. Nil once anything is typed.
    private(set) var suggestion: String?

    /// Showing the user's own value, or nothing.
    init(showing stored: String) { text = stored }

    /// Showing a stored value the user did not type.
    init(suggesting stored: String) {
        text = ""
        suggestion = stored
    }

    /// What a save must read; nil when the user typed nothing, so the stored value stands.
    var typed: String? { isTyped ? text : nil }

    /// A text field also writes its text back when it only gains or loses the keyboard; the same text is no edit.
    mutating func type(_ new: String) {
        guard new != text else { return }
        text = new
        isTyped = true
        suggestion = nil
    }

    /// Saves the typed text, if any, and shows what the store then holds, now the user's own. False when the save failed:
    /// the text stays typed.
    mutating func save(_ store: (String) throws -> Void, thenShow stored: () -> String) -> Bool {
        guard let typed else { return true }
        do { try store(typed) } catch { return false }
        self = SetBoxText(showing: stored())
        return true
    }
}
