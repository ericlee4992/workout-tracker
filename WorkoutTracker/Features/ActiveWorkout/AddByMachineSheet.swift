import SwiftData
import SwiftUI

/// Machine-first logging (D7): pick a machine at the workout's gym, and the
/// entry's exercise fills itself in. A single-exercise model auto-fills with
/// zero extra prompts; a multi-exercise station pushes a chooser restricted
/// to that model's linked exercises; a model-less machine pushes the full
/// exercise picker (per ticket 06). The created entry always carries the
/// machine. Only offered for workouts at a gym — there are no machines to
/// list otherwise.
struct AddByMachineSheet: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
    var workout: Workout
    /// The live workout's Machines | Exercises switch (ticket 22): this sheet is its Machines tab.
    var tab: Binding<AddExerciseTab>? = nil
    /// D102: the search over the machines. Owned by Add Exercise, so a switch to Exercises and back keeps it.
    @Binding var query: String
    /// Machine updates 06 (D104): why the list is shown instead of a scan, from the workout's Scan Machine or this
    /// tab's own (a scan here that could not help sets `scanNotice`).
    var notice: String? = nil
    var onScanLogged: ((ExerciseEntry, ScanMatchNote?) -> Void)? = nil
    var onRevealEntry: ((ExerciseEntry) -> Void)? = nil
    @State private var scanning = false
    @State private var scanNotice: String?
    /// The scan logged or found its machine: this sheet closes once the scan's is gone.
    @State private var closeAfterScan = false
    @State private var chooser: ExerciseChoice?
    /// Add Machine… is open; after a search that found nothing it carries the typed text (D102).
    @State private var addingMachine: MachineFormPrefill?
    /// D96: the line under a model-less machine's name is its exercises — one lookup per screen.
    @Query private var namedExercises: [Exercise]
    /// D93: the exercises every cable station offers — a machine's group and search words include them (D102).
    @Query(filter: #Predicate<MachineExerciseLink> { $0.everyCableStation }) private var stationLinks: [MachineExerciseLink]
    /// D96: New Machine's "Add and Log" logged the new machine's exercise, or its scan logged or found one the gym has
    /// (D106) — closing the form closes this sheet too.
    @State private var loggedFromNewMachine = false
    /// The new machine was saved but its exercise could not be added to the workout: said once the form has closed
    /// (an alert set while a sheet is still up is lost), with the machine in the list to tap (codex-review-01 #2).
    @State private var pendingLogFailure: String?
    @State private var logFailure: String?
    /// Deleting a machine mid-workout (2026-09-10): the same swipe, menu and
    /// dialog as the Gyms tab, archival underneath (D10). An entry already
    /// logged on it this workout keeps its snapshot.
    @State private var deletingMachine: MachineInstance?

    /// Push target after picking a machine whose exercise isn't determined:
    /// `linked` restricts the list to the model's exercises; nil means
    /// model-less → full catalog.
    struct ExerciseChoice: Hashable {
        var machine: MachineInstance
        var linked: [Exercise]?
    }

    private var session: WorkoutSession { WorkoutSession(context: modelContext) }

    private var gym: Gym? { workout.gymForMachines }

    private var machines: [MachineInstance] { gym?.activeMachines ?? [] }

    var body: some View {
        NavigationStack {
            List {
                if let tab { AddExerciseTabPicker(tab: tab) }
                if gym == nil {
                    // Milestone 2 ticket 17's D1, moved here by ticket 22: no gym, no machines — say why.
                    Text("Pick a gym to log by machine")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                        .accessibilityIdentifier("addByMachineUnavailable")
                } else {
                if let line = scanNotice ?? notice {
                    Text(line)
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                        .accessibilityIdentifier("machinesNotice")
                }
                // D102: by body part, searchable. One lookup of the exercises per screen, never per row.
                let byID = ExerciseByID.resolve(namedExercises)
                let names = byID.mapValues(\.name)
                let stationWide = MachineExerciseLinking.activeIDs(stationLinks)
                let sections = MachineList.sections(MachineRowText.sorted(machines) { names[$0] }, entry: {
                    MachineListEntry($0, exercisesByID: byID, stationWide: stationWide)
                }, query: query)
                if !machines.isEmpty { MachineSearchRow(text: $query) }
                AddMachineRow(onScan: tab != nil && MachineRecognition.isOn ? { scanning = true } : nil) {
                    // Only a search the user can see fills New Machine (codex-review-04 #1).
                    addingMachine = MachineFormPrefill.make(query: query, foundNothing: !machines.isEmpty && sections.isEmpty,
                                                            exerciseKnown: false, in: modelContext)
                }
                if machines.isEmpty {
                    Section {
                        // UI redesign ticket 09: the illustration; same string.
                        EmptyStateView(symbol: "dumbbell", title: "No machines yet")
                            .listRowBackground(Color.clear)
                            .listRowSeparator(.hidden)
                    }
                } else if sections.isEmpty {
                    Section {
                        MachineNoMatchText(query: query)
                            .listRowBackground(Color.clear)
                            .listRowSeparator(.hidden)
                    }
                }
                ForEach(sections) { section in
                    Section {
                        ForEach(section.items) { machine in
                            Button {
                                select(machine: machine)
                            } label: {
                                machineRow(machine, names: names)
                            }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("machineOption.\(machine.label)")
                            .machineDeleteActions(machine) { deletingMachine = $0 }
                            .contextMenu {
                                DeleteMachineMenuItem(machine: machine) { deletingMachine = $0 }
                            }
                        }
                    } header: {
                        MachineGroupLabel(group: section.group)
                    }
                    .lookListRows()
                }
                }
            }
            .lookGroupedList()
            // A search whose field is gone (the last machine deleted, the gym gone) narrows nothing (codex-review-04 #1).
            .onChange(of: gym != nil && !machines.isEmpty) { _, shown in if !shown { query = "" } }
            .navigationTitle(tab == nil ? "Add by Machine" : "Add Exercise")
            .navigationBarTitleDisplayMode(.inline)
            .deleteMachineConfirmation($deletingMachine) { machine in
                do { try EquipmentLifecycle(context: modelContext).archive(machine) }
                catch { assertionFailure("Failed to delete machine: \(error)") }
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                }
            }
            .navigationDestination(item: $chooser) { choice in
                MachineExerciseList(choice: choice) { exercise in
                    add(exercise: exercise, machine: choice.machine)
                }
            }
            .sheet(item: $addingMachine, onDismiss: {
                if loggedFromNewMachine { dismiss() }
                else if let pendingLogFailure { logFailure = pendingLogFailure; self.pendingLogFailure = nil }
            }) { prefill in
                if let gym {
                    // D96: the new machine's first exercise is logged on it in the same step (the user: "Save and log it").
                    MachineEditorSheet(gym: gym, initialExercise: prefill.exercise, initialModel: prefill.model,
                                       addTitle: "Add and Log", onAdded: { machine, exercises in
                        guard let first = exercises.first else { return }
                        do {
                            try session.addEntry(machine: machine, exercise: first, to: workout)
                            loggedFromNewMachine = true
                        } catch {
                            pendingLogFailure = "“\(machine.label)” was saved, but \(first.name) couldn’t be added to the workout. Tap the machine to add it."
                        }
                    }, workoutScan: WorkoutMachineScan(
                        workout: workout,
                        onLogged: { entry, note in
                            onScanLogged?(entry, note)
                            loggedFromNewMachine = true
                        },
                        onRevealEntry: { entry in
                            onRevealEntry?(entry)
                            loggedFromNewMachine = true
                        },
                        onAllMachines: { query = "" }))
                }
            }
            .sheet(isPresented: $scanning, onDismiss: { if closeAfterScan { dismiss() } }) {
                if let gym {
                    IdentifyEquipmentSheet(addingTo: gym, defaultUnit: gym.defaultUnit, matching: .log(workout),
                                           onLogged: { entry, note in
                                               onScanLogged?(entry, note)
                                               closeAfterScan = true
                                           },
                                           onRevealEntry: { entry in
                                               onRevealEntry?(entry)
                                               closeAfterScan = true
                                           },
                                           onPickFromList: { line in
                                               // Sent to the list: all of it, not what a search left (codex-review-01 #4).
                                               query = ""
                                               scanNotice = line
                                           })
                }
            }
            .alert("Couldn’t Add to the Workout", isPresented: Binding(get: { logFailure != nil },
                                                                     set: { if !$0 { logFailure = nil } })) {
                Button("OK") { logFailure = nil }
            } message: {
                Text(logFailure ?? "")
            }
        }
    }

    private func machineRow(_ machine: MachineInstance, names: [UUID: String]) -> some View {
        HStack(alignment: typeSize.isAccessibilitySize ? .top : .center, spacing: 12) {
            // D98: a one-exercise machine with no catalog model reads its exercise over its Model.
            let text = MachineRowText.make(for: machine) { names[$0] }
            // D103: its photo, or its category's symbol, as on the gym page.
            MachineThumbnail(machine: machine, size: 40)
            VStack(alignment: .leading, spacing: 2) {
                Text(text.title)
                    .font(.body.weight(.medium))
                if let subtitle = text.subtitle {
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
            if let unit = machine.defaultUnit {
                UnitBadge(unit: unit)
            }
        }
        // The whole row is the button (a plain-style label is otherwise tappable only on its text).
        .contentShape(Rectangle())
    }

    /// D7 branch point: one linked exercise → auto-fill, several → restricted
    /// chooser, none (model-less) → full exercise picker.
    private func select(machine: MachineInstance) {
        let linked = (try? session.exercisesFor(machine: machine)) ?? []
        if linked.count == 1 {
            add(exercise: linked[0], machine: machine)
        } else {
            chooser = ExerciseChoice(
                machine: machine, linked: linked.isEmpty ? nil : linked)
        }
    }

    private func add(exercise: Exercise, machine: MachineInstance) {
        do {
            try session.addEntry(machine: machine, exercise: exercise, to: workout)
        } catch {
            assertionFailure("Failed to add entry by machine: \(error)")
        }
        dismiss()
    }
}

/// Second step of the machine-first path: the exercise list for a picked
/// machine — restricted to the model's linked exercises, or the full
/// searchable catalog when the machine has no model.
struct MachineExerciseList: View {
    var choice: AddByMachineSheet.ExerciseChoice
    /// Machine updates 06 (D104): a scan opened this station by itself — the way back to the other machines.
    var onNotThisOne: (() -> Void)? = nil
    var onSelect: (Exercise) -> Void
    @Query(sort: \Exercise.name) private var allExercises: [Exercise]
    @State private var searchText = ""
    /// Non-nil while the inline creation form is up (ticket 19).
    @State private var creating: NewExerciseRequest?

    private var exercises: [Exercise] {
        let base = choice.linked ?? allExercises
        let tokens = CatalogBrowsing.tokens(searchText)
        guard choice.linked == nil, !tokens.isEmpty else { return base }
        return base.filter {
            CatalogBrowsing.matches(CatalogBrowsing.normalize($0.name), tokens: tokens)
        }
    }

    private var trimmedSearch: String {
        searchText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Ticket 19, D93: an exercise invented (or an existing one used) at a machine is offered there next time —
    /// on every cable station when it is one. A machine with no list of its own (the full catalog here) takes no
    /// link: plain creation then.
    private var linkMachine: MachineInstance? { choice.linked == nil ? nil : choice.machine }

    var body: some View {
        List {
            Section {
                ForEach(exercises) { exercise in
                    Button {
                        select(exercise)
                    } label: {
                        ExerciseRow(exercise: exercise)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("exerciseOption.\(exercise.name)")
                }
                if exercises.isEmpty, !trimmedSearch.isEmpty {
                    Button {
                        creating = request(named: trimmedSearch)
                    } label: {
                        Label("Create “\(trimmedSearch)”", systemImage: "plus")
                    }
                    .accessibilityIdentifier("createExerciseFromSearch")
                }
            }
            .lookListRows()
            Section {
                Button("New Exercise…", systemImage: "plus") {
                    creating = request(named: trimmedSearch)
                }
                .buttonStyle(.lookSecondary)
                .accessibilityIdentifier("newExercise")
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets(top: 8, leading: 0, bottom: 8, trailing: 0))
                if let onNotThisOne {
                    Button("Not this one", systemImage: "arrow.uturn.backward", action: onNotThisOne)
                        .buttonStyle(.lookSecondary)
                        .accessibilityIdentifier("scanNotThisOne")
                        .listRowBackground(Color.clear)
                        .listRowInsets(EdgeInsets(top: 0, leading: 0, bottom: 8, trailing: 0))
                }
            }
        }
        .lookGroupedList()
        .modifier(FullCatalogSearch(enabled: choice.linked == nil, text: $searchText))
        .navigationTitle(choice.linked == nil ? "Pick Exercise" : choice.machine.label)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $creating) { request in
            NewExerciseSheet(initialName: request.name, machine: request.machine) { exercise in
                select(exercise)
            }
        }
    }

    private func request(named name: String) -> NewExerciseRequest {
        NewExerciseRequest(name: name, machine: linkMachine)
    }

    private func select(_ exercise: Exercise) {
        creating = nil
        onSelect(exercise)
    }
}

/// Search only makes sense on the full catalog — a station's short linked
/// list is scanned at a glance.
private struct FullCatalogSearch: ViewModifier {
    var enabled: Bool
    @Binding var text: String

    func body(content: Content) -> some View {
        if enabled {
            content.searchable(text: $text, prompt: "Search exercises")
        } else {
            content
        }
    }
}
