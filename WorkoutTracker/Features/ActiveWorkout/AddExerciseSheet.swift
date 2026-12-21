import SwiftUI

/// Add Exercise's two tabs, in the order they are shown: in a workout (`AddExerciseSheet`) and in a template
/// (`TemplateExercisePicker`). Machines leads (D99; D65 had Exercises first).
enum AddExerciseTab: Int, CaseIterable {
    case machines, exercises

    var title: String {
        switch self {
        case .machines: "Machines"
        case .exercises: "Exercises"
        }
    }

    /// The tab Add Exercise opens on: Machines, or Exercises when there is no gym and so no machines to list.
    static func opening(hasGym: Bool) -> AddExerciseTab { hasGym ? .machines : .exercises }
}

/// Public beta ticket 22 (the user, 2026-10-18: "is there a need for both add exercise and add machine button?
/// Can we maybe combine them into one button?"): the live workout's one Add Exercise. **Machines** is machine-first
/// logging (D7, unchanged: a one-exercise machine fills itself in, a station asks which exercise, Add Machine…,
/// delete); **Exercises** is the picker (recent at this gym first, then body areas). Opens on Machines, or on
/// Exercises in a workout with no gym, or whose gym was deleted meanwhile (D99).
struct AddExerciseSheet: View {
    var workout: Workout
    var onSelect: (Exercise) -> Void
    @State private var tab: AddExerciseTab
    /// The Machines tab's search (D102): kept here so switching tabs does not lose it.
    @State private var machineQuery = ""

    init(workout: Workout, onSelect: @escaping (Exercise) -> Void) {
        self.workout = workout
        self.onSelect = onSelect
        _tab = State(initialValue: .opening(hasGym: workout.gymForMachines != nil))
    }

    var body: some View {
        switch tab {
        case .machines:
            AddByMachineSheet(workout: workout, tab: $tab, query: $machineQuery)
        case .exercises:
            ExercisePickerSheet(gym: workout.isDeleted ? nil : workout.gym, tab: $tab, onSelect: onSelect)
        }
    }
}

/// The Machines | Exercises switch: the first row of either list.
struct AddExerciseTabPicker: View {
    @Binding var tab: AddExerciseTab

    var body: some View {
        SegmentedPills(AddExerciseTab.allCases.map(\.title),
                       selection: Binding(get: { tab.rawValue },
                                          set: { tab = AddExerciseTab(rawValue: $0) ?? tab }))
            .accessibilityIdentifier("addExerciseMode")
            .listRowBackground(Color.clear)
            .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))
            .listRowSeparator(.hidden)
    }
}

/// Add Machine…, above the machines in Add Exercise → Machines and in the Equipment sheet (D99): its own section, so
/// the list's card and header stay together under it.
struct AddMachineRow: View {
    var action: () -> Void

    var body: some View {
        Section {
            Button("Add Machine…", systemImage: "plus", action: action)
                .buttonStyle(.lookSecondary)
                .accessibilityIdentifier("addMachineHere")
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
                .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))
        }
    }
}
