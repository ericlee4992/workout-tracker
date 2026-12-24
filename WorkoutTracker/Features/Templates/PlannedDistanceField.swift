import SwiftUI

/// The distance box of a planned cardio target. The target follows every number typed; text that is no number yet ("3.")
/// leaves it, and leaving the box empty removes the distance.
struct PlannedDistanceField: View {
    @Binding var distance: Double?
    var prompt: Text?
    @State private var box: ExactNumberText
    @FocusState private var focused: Bool

    init(distance: Binding<Double?>, prompt: Text? = nil) {
        _distance = distance
        self.prompt = prompt
        _box = State(initialValue: ExactNumberText(distance.wrappedValue))
    }

    var body: some View {
        TextField("Distance", text: Binding(get: { box.text }, set: { new in
            guard new != box.text else { return }
            box.type(new)
            if let value = box.value { distance = value }
        }), prompt: prompt)
            .keyboardType(.decimalPad)
            .focused($focused)
            .accessibilityIdentifier("plannedDistance")
            .onChange(of: focused) { _, isFocused in
                guard !isFocused else { return }
                if box.isEmpty { distance = nil } else if box.value == nil { box = ExactNumberText(distance) }
            }
            .onChange(of: distance) { _, new in
                if new != box.value, !focused { box = ExactNumberText(new) }
            }
    }
}
