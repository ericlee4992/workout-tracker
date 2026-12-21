import SwiftData
import SwiftUI

struct MachinePickerSheet: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    var entry: ExerciseEntry
    /// Add Machine… is open; after a search that found nothing it carries a maker typed there (D102).
    @State private var addingMachine: MachineFormPrefill?
    @State private var saveFailed = false
    /// D102: the search over the machines (and the free weights).
    @State private var query = ""
    /// D96: the line under a model-less machine's name is its exercises — one lookup per screen.
    @Query private var namedExercises: [Exercise]
    /// D93: the exercises every cable station offers — a machine's group, search words and "For <exercise>" include them.
    @Query(filter: #Predicate<MachineExerciseLink> { $0.everyCableStation }) private var stationLinks: [MachineExerciseLink]

    private var session: WorkoutSession { WorkoutSession(context: modelContext) }

    private var gym: Gym? { entry.workout?.gymForMachines }

    private var machines: [MachineInstance] { gym?.activeMachines ?? [] }

    var body: some View {
        NavigationStack {
            List {
                if gym != nil {
                    // D102: the machines for this exercise on top, then the rest by body part; searchable. One lookup
                    // of the exercises per screen, never per row.
                    let byID = ExerciseByID.resolve(namedExercises)
                    let names = byID.mapValues(\.name)
                    let stationWide = MachineExerciseLinking.activeIDs(stationLinks)
                    let entryFor: (MachineInstance) -> MachineListEntry = {
                        MachineListEntry($0, exercisesByID: byID, stationWide: stationWide)
                    }
                    let sorted = MachineRowText.sorted(machines) { names[$0] }
                    let exerciseID = entry.isDeleted ? nil : entry.exercise?.id
                    let forExercise = sorted.filter { machine in
                        exerciseID.map { machine.offeredExerciseIDs(stationWide: stationWide).contains($0) } ?? false
                    }
                    let forIDs = Set(forExercise.map(\.id))
                    // One search over the whole list (whether a word matches as typed anywhere decides its typo
                    // forgiveness), then split: the exercise's machines on top, the rest by group.
                    let shown = MachineList.filter(sorted, entry: entryFor, query: query)
                    let suggested = shown.filter { forIDs.contains($0.id) }
                    let sections = MachineList.sections(shown.filter { !forIDs.contains($0.id) }, entry: entryFor,
                                                        query: "")
                    let foundNothing = suggested.isEmpty && sections.isEmpty
                    if !machines.isEmpty { MachineSearchRow(text: $query) }
                    AddMachineRow {
                        addingMachine = MachineFormPrefill.make(query: query, foundNothing: foundNothing,
                                                                exerciseKnown: entry.exercise != nil, in: modelContext)
                    }
                    if machines.isEmpty {
                        Section {
                            // UI redesign ticket 09: the illustration; same string.
                            EmptyStateView(symbol: "dumbbell", title: "No machines yet")
                                .listRowBackground(Color.clear)
                                .listRowSeparator(.hidden)
                        }
                    } else if foundNothing {
                        Section {
                            MachineNoMatchText(query: query)
                                .listRowBackground(Color.clear)
                                .listRowSeparator(.hidden)
                        }
                    }
                    if !suggested.isEmpty, let exercise = entry.exercise {
                        Section {
                            ForEach(suggested) { machineButton($0, names: names) }
                        } header: {
                            LookSectionLabel(title: "For \(exercise.name)", symbol: LookIcon.machine)
                                .accessibilityIdentifier("machineGroup.suggested")
                        }
                        .lookListRows()
                    }
                    ForEach(sections) { section in
                        Section {
                            ForEach(section.items) { machineButton($0, names: names) }
                        } header: {
                            MachineGroupLabel(group: section.group)
                        }
                        .lookListRows()
                    }
                }

                let freeWeights = [EquipmentTag.barbell, .dumbbell, .cable, .smith, .bodyweight].filter {
                    MachineSearch.plainMatch(query: query, text: $0.label)
                }
                if !freeWeights.isEmpty {
                Section {
                    ForEach(freeWeights) { tag in
                        if tag == .dumbbell, let pair = counterpartPair {
                            // Milestone 9, ticket 04 / D51: this movement has a
                            // dumbbell exercise of its own. Offering the tag
                            // here is how the split re-grows, so offer the
                            // exercise instead — and NEVER fall back to the
                            // tag, even if the row is momentarily missing
                            // (codex-review 04): the row is disabled and named
                            // from the mapping until the seeder heals the store.
                            let row = counterpartRow
                            Button {
                                switchToCounterpart()
                            } label: {
                                HStack {
                                    Label("Log as \(row?.name ?? pair.targetName) instead", systemImage: "dumbbell")
                                    Spacer()
                                    Image(systemName: row == nil ? "exclamationmark.triangle" : "arrow.turn.down.right")
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .buttonStyle(.plain)
                            .disabled(row == nil)
                            .accessibilityIdentifier("logAsCounterpart")
                        } else {
                            Button {
                                select(freeWeight: tag)
                            } label: {
                                HStack {
                                    Label(tag.label, systemImage: "dumbbell")
                                    Spacer()
                                    if isSelected(freeWeight: tag) {
                                        Image(systemName: "checkmark")
                                            .foregroundStyle(.tint)
                                    }
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                } header: {
                    Text("Free weights")
                } footer: {
                    // D19, stated where it bites (codex-review 06).
                    if entry.snapshotCapturedAt != nil {
                        Text("A completed set locks equipment; a change continues in a new entry.")
                    }
                }
                .lookListRows()
                }
            }
            .lookGroupedList()
            .navigationTitle("Equipment")
            .alert("Couldn't Save", isPresented: $saveFailed) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("The equipment wasn't changed. Try again.")
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
            .sheet(item: $addingMachine) { prefill in
                if let gym {
                    // D96: a machine added from an entry's equipment starts with the entry's exercise; D102: a maker
                    // typed in a search that found nothing fills its Model.
                    MachineEditorSheet(gym: gym, initialExercise: entry.exercise?.name, initialModel: prefill.model)
                }
            }
        }
    }

    private func machineButton(_ machine: MachineInstance, names: [UUID: String]) -> some View {
        Button {
            select(machine: machine)
        } label: {
            machineRow(machine, names: names)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("machineOption.\(machine.label)")
    }

    private func machineRow(_ machine: MachineInstance, names: [UUID: String]) -> some View {
        HStack {
            // D98: a one-exercise machine with no catalog model reads its exercise over its Model.
            let text = MachineRowText.make(for: machine) { names[$0] }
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
            if entry.machine?.id == machine.id {
                Image(systemName: "checkmark")
                    .foregroundStyle(.tint)
            }
        }
        // The whole row is the button (a plain-style label is otherwise tappable only on its text).
        .contentShape(Rectangle())
    }

    private func isSelected(freeWeight tag: EquipmentTag) -> Bool {
        entry.machine == nil && entry.freeWeightTag == tag
    }

    /// The mapping entry for this movement, if it has a dumbbell counterpart.
    private var counterpartPair: DumbbellCounterparts.Pair? {
        guard !entry.isDeleted, let sourceID = entry.exercise?.id else { return nil }
        return DumbbellCounterparts.pair(forSource: sourceID)
    }

    /// The counterpart's row in the store — nil only for a partial store the
    /// next launch's seeder heals.
    private var counterpartRow: Exercise? {
        guard let targetID = counterpartPair?.target else { return nil }
        let descriptor = FetchDescriptor<Exercise>(predicate: #Predicate { $0.id == targetID })
        return (try? modelContext.fetch(descriptor))?.first
    }

    private func switchToCounterpart() {
        do {
            guard try session.switchToDumbbellCounterpart(of: entry) != nil else { return }
        } catch {
            assertionFailure("Failed to switch exercise: \(error)")
        }
        dismiss()
    }

    /// Equipment choice boundary: the service edits the draft entry in place,
    /// or — once frozen (D19) — starts a new entry and moves the draft rows.
    private func select(machine: MachineInstance) {
        choose(machine: machine, tag: nil)
    }

    private func select(freeWeight tag: EquipmentTag) {
        choose(machine: nil, tag: tag)
    }

    private func choose(machine: MachineInstance?, tag: EquipmentTag?) {
        do {
            try session.chooseEquipment(for: entry, machine: machine, freeWeightTag: tag)
            dismiss()
        } catch {
            // Nothing changed: the sheet stays, so the choice can be made again.
            saveFailed = true
        }
    }
}
