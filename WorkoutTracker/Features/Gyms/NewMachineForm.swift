import SwiftData
import SwiftUI

/// Scan unknown machine 01 (D96, the user 2026-12-04: "Keep the current form, in case someone maybe doesnt scan the
/// machine and just want to enter info themself. but lets keep it simple. Keep Scan Machine on top, but also make field
/// for entering exercise and model. and the unit as now."): New Machine is Scan Machine, then the machine's three
/// answers (Exercise, Model, Category), then its default unit. The Catalog model row is gone (the user: "Remove it");
/// a scan still links a catalog model silently, and "Correct Model…" on a machine's page picks one later.
///
/// Machine updates 03 (D101, the user's drawing): Scan Machine is the black button on top, then "Or type it in" — one
/// list of Exercise, Another exercise, Model, Category (five buttons, picked in place) and Unit.
///
/// Add saves the machine and any new exercise in one save (`MachineCreation`); in a workout (`onAdded`) the first
/// exercise is then logged on it ("Add and Log"). Scan Machine saves from its own screen and closes this form too.
/// Cancel — here or in the scan — saves nothing.
///
/// Gym logging 01 (D106): opened from a workout's Add Exercise (`workoutScan`), its scan recognises a machine the gym
/// already has, as the workout's own Scan Machine does; anywhere else it always adds.
struct NewMachineForm: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(\.look) private var look
    var gym: Gym
    /// The exercise to start with (an entry's own, when the machine is added from its equipment).
    var initialExercise: String?
    /// The Model to start with: a maker typed in a machine search that found nothing (D102).
    var initialModel: String? = nil
    var commitTitle: String
    var onAdded: ((MachineInstance, [Exercise]) -> Void)?
    var workoutScan: WorkoutMachineScan? = nil
    @Query(sort: \Exercise.name) private var exercises: [Exercise]
    @State private var draft = MachineDraft()
    /// The answers the form opened with (a search's or the card's), to tell them from what the user typed (D106).
    @State private var start = MachineDraft()
    @State private var defaultUnit: WeightUnit?
    @State private var attempt = MachineAddAttempt()
    @State private var saveFailure: String?
    @State private var scanning = false
    /// The scan saved, logged or found the machine (or the user went to the gym's list): closing it closes this form.
    @State private var closeAfterScan = false
    @State private var loaded = false
    @FocusState private var focus: MachineDraftField?

    /// The machine is saved but could not be handed back: the answers are locked (they are what was saved) and the
    /// command retries the same machine.
    private var saved: Bool { attempt.created != nil }

    private var options: [ExerciseNameOption] { ExerciseNameOption.options(from: exercises) }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScanTopBar(title: "New Machine", onCancel: { dismiss() })
                ScanPagedScroll {
                    VStack(alignment: .leading, spacing: 18) {
                        ScanInlineTitle(title: "New Machine")
                        scanButton
                            .disabled(saved)
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Or type it in")
                                .font(.system(.footnote, weight: .semibold))
                                .foregroundStyle(look.textSecondary)
                                .padding(.horizontal, 8)
                                .accessibilityAddTraits(.isHeader)
                            MachineDraftFields(draft: $draft, exercises: options, focus: $focus, arrangement: .form,
                                               unit: $defaultUnit)
                                .disabled(saved)
                        }
                        if let saveFailure {
                            Text(saveFailure)
                                .font(look.font.footnote)
                                .foregroundStyle(look.destructive)
                                .fixedSize(horizontal: false, vertical: true)
                                .padding(.horizontal, 8)
                                .accessibilityIdentifier("machineSaveFailure")
                        }
                    }
                    .padding(.horizontal, look.space.margin)
                    .padding(.top, 6)
                    .padding(.bottom, 24)
                } bar: {
                    ScanBottomBar {
                        ScanPrimaryButton(saved ? "Try Again" : commitTitle, symbol: saved ? "arrow.clockwise" : "plus",
                                          enabled: draft.canSave, action: add)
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
        // A machine the scan saved closes this form too — logged, or saved but not opened (its answers are the scan's,
        // not this form's, so the form never retries it with different ones: codex-review-01 #2).
        .sheet(isPresented: $scanning, onDismiss: { if closeAfterScan || saved { dismiss() } }) {
            if let workoutScan {
                // D106: the scan logs by itself — a machine the gym has, or the new one — checking again that this
                // workout still runs at this gym. Typing it in stays the way out when the scan cannot help.
                IdentifyEquipmentSheet(addingTo: gym, seed: draft, seedStart: start, defaultUnit: defaultUnit,
                                       commitTitle: commitTitle, onManual: {}, sharedAttempt: $attempt, matching: .log(workoutScan.workout),
                                       onLogged: { entry, note in
                                           workoutScan.onLogged(entry, note)
                                           closeAfterScan = true
                                       },
                                       onRevealEntry: { entry in
                                           workoutScan.onRevealEntry(entry)
                                           closeAfterScan = true
                                       },
                                       onPickFromList: { _ in
                                           workoutScan.onAllMachines()
                                           closeAfterScan = true
                                       })
            } else {
                IdentifyEquipmentSheet(addingTo: gym, seed: draft, defaultUnit: defaultUnit, commitTitle: commitTitle,
                                       onAdded: { machine, exercises in
                                           onAdded?(machine, exercises)
                                           closeAfterScan = true
                                       },
                                       onManual: {}, sharedAttempt: $attempt)
            }
        }
    }

    /// Scan Machine, the black button on top (D101); typing it in is the quieter way below.
    private var scanButton: some View {
        PrimaryButton("Scan Machine", symbol: "viewfinder") { focus = nil; scanning = true }
            .accessibilityIdentifier("scanMachineLabel")
    }

    private func load() {
        guard !loaded else { return }
        loaded = true
        if let initialExercise { draft.exercises = [MachineDraft.ExerciseRow(name: initialExercise)] }
        if let initialModel { draft.model = initialModel }
        start = draft
    }

    private func add() {
        guard draft.canSave else { return }
        focus = nil
        let gymID = gym.id
        let gymRow = gym.persistentModelID
        let unit = defaultUnit
        let draft = draft
        do {
            try attempt.run(
                create: { try MachineCreation.create(draft, at: gymID, gymRow: gymRow, defaultUnit: unit,
                                                     in: modelContext.container) },
                then: { created in
                    let (machine, exercises) = try MachineCreation.resolve(created, in: modelContext)
                    onAdded?(machine, exercises)
                })
        } catch {
            saveFailure = MachineCreation.failureText(error, saved: attempt.created != nil)
            return
        }
        dismiss()
    }
}
