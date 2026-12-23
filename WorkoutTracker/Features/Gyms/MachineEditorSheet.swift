import SwiftData
import SwiftUI

// MARK: - Machine editor (ticket 06 add-sheet, ticket 17 edit-sheet)

// Internal (not private): the active-workout machine picker (ticket 07)
// reuses it to add a machine mid-workout.
//
// Scan unknown machine 01 (D96): a NEW machine is `NewMachineForm` (Scan Machine, Exercise, Model, Category, unit);
// this sheet keeps editing an existing one, which gains its Category.
struct MachineEditorSheet: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(\.look) private var look
    var gym: Gym
    /// nil = create a new machine at `gym`; non-nil = edit that machine
    /// (D2, ticket 17 — its default unit was previously set-once).
    var machine: MachineInstance?
    /// New machine only: the exercise to start with (an entry's own).
    var initialExercise: String? = nil
    /// New machine only: the Model to start with — a maker typed in a machine search that found nothing (D102).
    var initialModel: String? = nil
    /// New machine only: the command ("Add and Log" in a workout's Add Exercise).
    var addTitle = "Add"
    /// New machine only: the saved machine and its exercises, as the form closes (a workout logs the first and reports
    /// its own failure — the machine is saved either way).
    var onAdded: ((MachineInstance, [Exercise]) -> Void)? = nil
    /// New machine only, from a workout's Add Exercise: its scan recognises the gym's machines and logs (D106).
    var workoutScan: WorkoutMachineScan? = nil
    @Query(sort: \Exercise.name) private var allExercises: [Exercise]
    @State private var recognizedIDs: Set<UUID> = []
    @State private var saveFailure: String?
    @State private var label = ""
    @State private var equipmentType: EquipmentCategory?
    @State private var defaultUnit: WeightUnit?
    @State private var defaultPresetID: UUID?
    @State private var loaded = false

    var body: some View {
        if let machine {
            editForm(machine)
        } else {
            NewMachineForm(gym: gym, initialExercise: initialExercise, initialModel: initialModel, commitTitle: addTitle, onAdded: onAdded,
                           workoutScan: workoutScan)
        }
    }

    private func editForm(_ machine: MachineInstance) -> some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Model (e.g. “Hammer Strength”)", text: $label)
                        .accessibilityIdentifier("machineLabel")
                }
                .lookListRows()
                Section {
                    HStack {
                        Text("Catalog model")
                        Spacer()
                        Text(machine.model?.displayName ?? "None")
                            .foregroundStyle(.secondary)
                    }
                    Picker("Category", selection: $equipmentType) {
                        Text(machine.model?.equipmentType.map { "\($0.label) (catalog)" } ?? "None").tag(EquipmentCategory?.none)
                        ForEach(EquipmentCategory.allCases) { type in
                            Text(type.label).tag(EquipmentCategory?.some(type))
                        }
                    }
                    .accessibilityIdentifier("machineCategoryPicker")
                } footer: {
                    // Changing an existing machine's model has past-vs-
                    // future consequences (D10), so it keeps its own flow.
                    Text("Use “Correct Model…” on the machine to change the catalog model — it asks whether to apply the correction to past workouts.")
                }
                .lookListRows()
                if machine.model == nil {
                    Section("Exercises") {
                        ForEach(allExercises.filter { recognizedIDs.contains($0.id) }) { Text($0.name) }
                        NavigationLink("Choose exercises") {
                            ScanExercisePicker(exercises: allExercises, proposed: [], selected: Binding(
                                get: { allExercises.filter { recognizedIDs.contains($0.id) }.map(\.id) },
                                set: { recognizedIDs = Set($0) }))
                        }
                    }
                    .lookListRows()
                }
                if let saveFailure { Text(saveFailure).foregroundStyle(look.destructive).lookListRows() }
                if let exercise = servedExercise(machine), !(exercise.presets ?? []).isEmpty {
                    Section {
                        Picker("Usually", selection: $defaultPresetID) {
                            Text("Ask each time").tag(UUID?.none)
                            ForEach(orderedPresets(of: exercise)) { preset in
                                Text(preset.name).tag(UUID?.some(preset.id))
                            }
                        }
                        .accessibilityIdentifier("machinePresetPicker")
                    } header: {
                        Text("Preset")
                    } footer: {
                        // D38: preselected, never binding — the choice that
                        // matters is the one made at log time.
                        Text("Preselected when you log on this machine — you can switch in one tap. Records are kept separately for each preset.")
                    }
                    .lookListRows()
                }

                Section {
                    Picker("Default unit", selection: $defaultUnit) {
                        Text("Gym default").tag(WeightUnit?.none)
                        ForEach(WeightUnit.allCases) { unit in
                            Text(unit.rawValue).tag(WeightUnit?.some(unit))
                        }
                    }
                    .accessibilityIdentifier("machineUnitPicker")
                }
                .lookListRows()
            }
            // Floodlight redesign ticket 06: the same form (the user kept it, 2026-09-27) on the
            // native Form in the look's colours, like the other kept forms.
            .lookGroupedList()
            .navigationTitle("Edit Machine")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save(machine) }
                        .disabled(trimmedLabel.isEmpty)
                        .accessibilityIdentifier("saveMachine")
                }
            }
            .onAppear { load(machine) }
        }
    }

    private var trimmedLabel: String {
        label.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func load(_ machine: MachineInstance) {
        guard !loaded else { return }
        loaded = true
        label = machine.label
        equipmentType = machine.equipmentType
        recognizedIDs = Set(machine.recognizedExerciseIDs)
        defaultUnit = machine.defaultUnit
        defaultPresetID = machine.defaultPresetID
    }

    /// The single exercise this machine serves, when there is exactly
    /// one. A cable station serving five movements has no single preset list,
    /// so it is offered none here; the choice still exists at log time, where
    /// the exercise is known.
    private func servedExercise(_ machine: MachineInstance) -> Exercise? {
        let ids = machine.model?.exerciseIDs ?? recognizedIDs.sorted { $0.uuidString < $1.uuidString }
        guard ids.count == 1, let exerciseID = ids.first else { return nil }
        return try? modelContext.fetch(FetchDescriptor<Exercise>(
            predicate: #Predicate { $0.id == exerciseID })).first
    }

    private func orderedPresets(of exercise: Exercise) -> [ExercisePreset] {
        (exercise.presets ?? []).sorted { ($0.order, $0.name) < ($1.order, $1.name) }
    }

    private func save(_ machine: MachineInstance) {
        let previousType = machine.equipmentType
        do {
            try EquipmentLifecycle(context: modelContext).update(
                machine, label: label, defaultUnit: defaultUnit)
            machine.defaultPresetID = defaultPresetID
            machine.equipmentType = equipmentType
            machine.recognizedExerciseIDs = recognizedIDs.sorted { $0.uuidString < $1.uuidString }
            try modelContext.save()
        } catch {
            machine.equipmentType = previousType
            saveFailure = error.localizedDescription
            return
        }
        dismiss()
    }
}
