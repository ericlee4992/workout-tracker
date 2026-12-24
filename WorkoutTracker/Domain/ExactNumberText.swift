import Foundation

/// The text box of a number kept exactly as entered: every digit is shown, and the stored value stands until the text is
/// changed (weight precision 01, codex-review-01 #7).
struct ExactNumberText: Equatable {
    private(set) var text: String
    /// The number the text stands for; nil while it is none ("", "3,5,").
    private(set) var value: Double?

    init(_ value: Double?, locale: Locale = .current) {
        self.value = value
        // The shortest text that reads back as the same number.
        text = value.map { String(describing: $0) }.map { $0.hasSuffix(".0") ? String($0.dropLast(2)) : $0 }?
            .replacingOccurrences(of: ".", with: locale.decimalSeparator ?? ".") ?? ""
    }

    var isEmpty: Bool { text.trimmingCharacters(in: .whitespaces).isEmpty }

    mutating func type(_ new: String) {
        guard new != text else { return }
        text = new
        value = WorkoutSession.weightValue(from: new)
    }
}
