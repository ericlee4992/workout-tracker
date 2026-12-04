import SwiftData
import SwiftUI

/// Scan unknown machine 01 (D96, the user 2026-12-04: "Keep the current form, in case someone maybe doesnt scan the
/// machine and just want to enter info themself. but lets keep it simple. Keep Scan Machine on top, but also make field
/// for entering exercise and model. and the unit as now."): New Machine is Scan Machine, then the machine's three
/// answers (Exercise, Model, Category), then its default unit. The Catalog model row is gone (the user: "Remove it");
/// a scan still links a catalog model silently, and "Correct Model…" on a machine's page picks one later.
///
/// Add saves the machine and any new exercise in one save (`MachineCreation`); in a workout (`onAdded`) the first
/// exercise is then logged on it ("Add and Log"). Scan Machine saves from its own screen and closes this form too.
/// Cancel — here or in the scan — saves nothing.
struct NewMachineForm: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(\.look) private var look
    @Environment(\.dynamicTypeSize) private var typeSize
    var gym: Gym
    /// The exercise to start with (an entry's own, when the machine is added from its equipment).
    var initialExercise: String?
    var commitTitle: String
    var onAdded: ((MachineInstance, [Exercise]) throws -> Void)?
    @Query(sort: \Exercise.name) private var exercises: [Exercise]
    @State private var draft = MachineDraft()
    @State private var defaultUnit: WeightUnit?
    @State private var attempt = MachineAddAttempt()
    @State private var saveFailure: String?
    @State private var scanning = false
    /// Set when the scan saved the machine: closing the scan then closes this form.
    @State private var savedByScan = false
    @State private var loaded = false
    @FocusState private var focus: MachineDraftField?

    private var options: [ExerciseNameOption] {
        exercises.filter { !$0.isDeleted }.map { ExerciseNameOption(id: $0.id, name: $0.name, muscleGroup: $0.muscleGroup) }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScanTopBar(title: "New Machine", onCancel: { dismiss() })
                ScanPagedScroll {
                    VStack(alignment: .leading, spacing: 24) {
                        ScanInlineTitle(title: "New Machine")
                        scanRow
                        MachineDraftFields(draft: $draft, exercises: options, focus: $focus)
                        unitRow
                        if let saveFailure {
                            Text(saveFailure)
                                .font(look.font.subhead)
                                .foregroundStyle(look.destructive)
                                .fixedSize(horizontal: false, vertical: true)
                                .accessibilityIdentifier("machineSaveFailure")
                        }
                    }
                    .padding(.horizontal, look.space.margin)
                    .padding(.top, 6)
                    .padding(.bottom, 24)
                } bar: {
                    ScanBottomBar {
                        ScanPrimaryButton(commitTitle, symbol: "plus", enabled: draft.canSave, action: add)
                            .accessibilityIdentifier("saveMachine")
                    }
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") { focus = nil }.accessibilityIdentifier("dismissMachineKeyboard")
                }
            }
        }
        .lookSheetGround()
        .interactiveDismissDisabled(!draft.filledRows.isEmpty || !draft.trimmedModel.isEmpty)
        .onAppear(perform: load)
        .sheet(isPresented: $scanning, onDismiss: { if savedByScan { dismiss() } }) {
            IdentifyEquipmentSheet(addingTo: gym, seed: draft, defaultUnit: defaultUnit, commitTitle: commitTitle,
                                   onAdded: { machine, exercises in
                                       try onAdded?(machine, exercises)
                                       savedByScan = true
                                   },
                                   onManual: {})
        }
    }

    private var scanRow: some View {
        Button { focus = nil; scanning = true } label: {
            HStack(spacing: 14) {
                Image(systemName: "camera.viewfinder")
                    .font(.system(.title2, weight: .semibold))
                    .foregroundStyle(look.textPrimary)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 3) {
                    Text("Scan Machine")
                        .font(look.font.cardTitle)
                        .foregroundStyle(look.textPrimary)
                    Text("Take a photo and check what it reads — or type it below.")
                        .font(look.font.subhead)
                        .foregroundStyle(look.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.system(.footnote, weight: .bold))
                    .foregroundStyle(look.textTertiary)
                    .accessibilityHidden(true)
            }
            .padding(look.space.panelPadding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .lookSurface(.panel)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("scanMachineLabel")
    }

    private var unitRow: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(spacing: 12))
        return layout {
            Text("Default unit").font(look.font.body).foregroundStyle(look.textPrimary)
            if !typeSize.isAccessibilitySize { Spacer(minLength: 0) }
            Picker("Default unit", selection: $defaultUnit) {
                Text("Gym default").tag(WeightUnit?.none)
                ForEach(WeightUnit.allCases) { unit in Text(unit.rawValue).tag(WeightUnit?.some(unit)) }
            }
            .labelsHidden()
            .accessibilityIdentifier("machineUnitPicker")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .frame(minHeight: 54)
        .lookSurface(.field)
    }

    private func load() {
        guard !loaded else { return }
        loaded = true
        if let initialExercise { draft.exercises = [MachineDraft.ExerciseRow(name: initialExercise)] }
    }

    private func add() {
        guard draft.canSave else { return }
        focus = nil
        let gymID = gym.id
        let unit = defaultUnit
        let draft = draft
        do {
            try attempt.run(
                create: { try MachineCreation.create(draft, at: gymID, defaultUnit: unit, in: modelContext.container) },
                then: { created in
                    let (machine, exercises) = try MachineCreation.resolve(created, in: modelContext)
                    try onAdded?(machine, exercises)
                })
        } catch {
            saveFailure = (error as? MachineCreationError)?.errorDescription ?? "The machine couldn’t be saved. Try again."
            return
        }
        dismiss()
    }
}
