import SwiftData
import SwiftUI

/// Public beta ticket 23 (the user, 2026-10-23: "When adding new template on my own, i can't add new machine or scan
/// machine"): the template editor's Machines tab. The machines at a gym — the Workout tab's selected gym first, a menu
/// to switch (the switch stays in this sheet) — under Add Machine… (its form has Scan Machine; D99). Picking a
/// one-exercise machine adds its exercise; a station asks which (D7). The editor remembers the machine for that
/// exercise at that gym when the template is saved (D66). Stays open for more, like the Exercises tab.
struct TemplateMachinesTab: View {
    /// Owned by the picker so a tab switch keeps them (codex-review-23 #1).
    @Binding var gymID: UUID?
    @Binding var picked: Set<UUID>
    /// D102: the search over the machines; owned by the picker too, so a tab switch keeps it.
    @Binding var query: String
    var onPick: (UUID, MachineInstance) -> Void
    @Environment(\.modelContext) private var modelContext
    @Environment(\.look) private var look
    @Query(sort: \Gym.name) private var allGyms: [Gym]
    @Query private var allPreferences: [AppPreferences]
    /// D96: the line under a model-less machine's name is its exercises — one lookup per screen.
    @Query private var namedExercises: [Exercise]
    /// D93: the exercises every cable station offers — a machine's group and search words include them (D102).
    @Query(filter: #Predicate<MachineExerciseLink> { $0.everyCableStation }) private var stationLinks: [MachineExerciseLink]
    @State private var chooser: AddByMachineSheet.ExerciseChoice?
    /// Add Machine… is open; after a search that found nothing it carries the typed text (D102).
    @State private var addingMachine: MachineFormPrefill?

    private var gyms: [Gym] { allGyms.filter { !$0.archived } }
    private var gym: Gym? { gyms.first { $0.id == gymID } }

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            if gyms.isEmpty {
                EmptyStateView(symbol: "building.2", title: "No gyms yet")
                Text("Add a gym in Gyms to choose its machines here.")
                    .font(look.font.footnote)
                    .foregroundStyle(look.textSecondary)
                    .frame(maxWidth: .infinity)
                    .multilineTextAlignment(.center)
                    .accessibilityIdentifier("templateMachinesNoGym")
            } else if let gym {
                gymMenu(gym)
                // D102: by body part, searchable. One lookup of the exercises per screen, never per row.
                let machines = gym.activeMachines
                let byID = ExerciseByID.resolve(namedExercises)
                let names = byID.mapValues(\.name)
                let stationWide = MachineExerciseLinking.activeIDs(stationLinks)
                let sections = MachineList.sections(MachineRowText.sorted(machines) { names[$0] }, entry: {
                    MachineListEntry($0, exercisesByID: byID, stationWide: stationWide)
                }, query: query)
                if !machines.isEmpty { MachineSearchField(text: $query) }
                Button("Add Machine…", systemImage: "plus") {
                    // Only a search the user can see fills New Machine (codex-review-04 #1).
                    addingMachine = MachineFormPrefill.make(query: query, foundNothing: !machines.isEmpty && sections.isEmpty,
                                                            exerciseKnown: false, in: modelContext)
                }
                    .buttonStyle(.lookSecondary)
                    .accessibilityIdentifier("templateAddMachine")
                if machines.isEmpty {
                    EmptyStateView(symbol: "dumbbell", title: "No machines yet")
                } else if sections.isEmpty {
                    MachineNoMatchText(query: query)
                } else {
                    ForEach(sections) { section in
                        LookList(header: section.group.title) {
                            ForEach(section.items) { machine in row(machine, names: names) }
                        }
                    }
                }
            }
        }
        .onAppear(perform: chooseInitialGym)
        // The search belongs to the gym it was typed at: another gym, or a gym left with no machines (its field gone),
        // starts empty (codex-review-04 #1). A Machines ⇄ Exercises switch keeps it.
        .onChange(of: gymID) { _, _ in query = "" }
        .onChange(of: gym?.activeMachines.isEmpty ?? true) { _, empty in if empty { query = "" } }
        .navigationDestination(item: $chooser) { choice in
            MachineExerciseList(choice: choice) { exercise in
                pick(exercise.id, choice.machine)
                chooser = nil
            }
        }
        .sheet(item: $addingMachine) { prefill in
            if let gym { MachineEditorSheet(gym: gym, initialExercise: prefill.exercise, initialModel: prefill.model) }
        }
    }

    /// The Workout tab's gym (D1 of milestone 2 ticket 17) when it has one, else the first gym.
    private func chooseInitialGym() {
        guard gymID == nil || gym == nil else { return }
        let selected = GymSelection.resolve(id: AppPreferences.canonical(of: allPreferences)?.selectedGymID, among: gyms)
        gymID = (selected ?? gyms.first)?.id
    }

    private func gymMenu(_ gym: Gym) -> some View {
        Menu {
            Picker("Gym", selection: Binding(get: { gymID }, set: { gymID = $0 })) {
                ForEach(gyms) { Text($0.name).tag(Optional($0.id)) }
            }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: look.gymSymbol)
                Text(gym.name).lineLimit(1)
                Image(systemName: "chevron.down").font(.caption.weight(.bold))
            }
            .font(.system(.subheadline, weight: .semibold))
            .foregroundStyle(look.textPrimary)
            .padding(.horizontal, 14)
            .frame(minHeight: 44)
            .lookSurface(.panel)
        }
        .accessibilityLabel("Gym, \(gym.name)")
        .accessibilityIdentifier("templateMachinesGym")
    }

    private func row(_ machine: MachineInstance, names: [UUID: String]) -> some View {
        // D98: a one-exercise machine with no catalog model reads its exercise over its Model.
        let text = MachineRowText.make(for: machine) { names[$0] }
        // D103: its photo, or its category's symbol, as on the gym page.
        return LookRow(text.title, subtitle: text.subtitle,
                leading: AnyView(MachineThumbnail(machine: machine, size: 40)),
                showsChevron: false, action: { select(machine) }) {
            Image(systemName: picked.contains(machine.id) ? "checkmark.circle.fill" : "plus.circle")
                .font(.system(.title3, weight: .semibold))
                .foregroundStyle(picked.contains(machine.id) ? look.done : look.textSecondary)
                .contentTransition(.symbolEffect(.replace))
        }
        .accessibilityLabel(text.exerciseFirst ? text.spoken : machine.label)
        .accessibilityValue(picked.contains(machine.id) ? "Added" : "")
        .accessibilityIdentifier("machineOption.\(machine.label)")
    }

    /// D7, as in the live workout: one linked exercise → added; several → which one; none → the full catalog.
    private func select(_ machine: MachineInstance) {
        let linked = (try? WorkoutSession(context: modelContext).exercisesFor(machine: machine)) ?? []
        if linked.count == 1 {
            pick(linked[0].id, machine)
        } else {
            chooser = AddByMachineSheet.ExerciseChoice(machine: machine, linked: linked.isEmpty ? nil : linked)
        }
    }

    private func pick(_ exerciseID: UUID, _ machine: MachineInstance) {
        picked.insert(machine.id)
        onPick(exerciseID, machine)
    }
}
