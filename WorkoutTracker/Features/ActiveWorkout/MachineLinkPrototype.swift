import SwiftData
import SwiftUI

// PROTOTYPE (tester-feedback 04, throwaway): add an existing exercise to a machine, on sample data, for the user to
// try before anything is built for real. The links live in memory only: nothing is saved, no schema change. Shown only
// under `-uiTestReset -machineLinkPrototype` with the design sample's live workout and gyms
// (`-uiTestDesignSample -uiTestDesignLive -uiTestDesignGyms`). Removed once the user has decided.
//
// Sample world (Iron Temple): the Cable Station (a catalog Life Fitness Dual Adjustable Pulley: crossover, pulldown,
// low row, pushdown, curl) plus two exercises of the user's own, "Face Pull" and "External Rotation" — the tester's
// two cases. External Rotation and the catalog's Lateral Raise start linked to the station (one user-made, one
// catalog exercise); Face Pull is left to try.
//
// The options, switched from the orange capsule over the live workout:
// - A: an "Add Existing Exercise…" row under the station's list → a searchable picker of every exercise.
// - B: the station's list becomes searchable; a search also lists "Other exercises" to add from.
// - C (on/off, with A or B): New Exercise's "already an exercise" state offers "Use “Face Pull” at Cable Station".
// - Scope (this machine only / every machine of this model) changes the copy and what the link is keyed on.
// The machine page gets "Add Exercise…" under Exercises in every option, and a "Remove from <machine>" menu on the
// rows the user added (catalog rows stay).
//
// Capture arguments: `-machineLinkPrototypeScreen station|search|picker|taken|page|single`,
// `-machineLinkPrototypeOption row|search`, `-machineLinkPrototypeScope machine|model`,
// `-machineLinkPrototypeScroll <points>` (machine page), `-machineLinkPrototypeCapture` (hides the switcher).

@Observable
@MainActor
final class MachineLinkPrototype {
    static let shared = MachineLinkPrototype()
    static let launchArgument = "-machineLinkPrototype"
    static var isEnabled: Bool { WorkoutTrackerStore.fixtureIsEnabled(launchArgument) }
    static var hidesSwitcher: Bool { ProcessInfo.processInfo.arguments.contains("-machineLinkPrototypeCapture") }
    /// Captures open their screen from the app's root (no live workout needed); a tappable run uses the live workout.
    static var capturesFromRoot: Bool { ProcessInfo.processInfo.arguments.contains("-machineLinkPrototypeScreen") }

    enum Option: String, CaseIterable, Identifiable {
        case row, search
        var id: Self { self }
        var label: String { self == .row ? "A · Add Existing Exercise… row" : "B · Search the station" }
        var short: String { self == .row ? "A" : "B" }
    }

    enum Scope: String, CaseIterable, Identifiable {
        case machine, model
        var id: Self { self }
        var label: String { self == .machine ? "This machine only" : "Every machine of this model" }
    }

    enum Screen: String, Identifiable {
        case station, search, picker, taken, page, single
        var id: Self { self }
    }

    var option: Option = .row
    /// C: the "Use “…” at <machine>" button in New Exercise.
    var offersUseButton = true
    var scope: Scope = .machine
    /// Scope key (machine id, or model id) → the exercise ids the user added, in order.
    var links: [UUID: [UUID]] = [:]
    /// The screen the switcher opened.
    var screen: Screen?
    /// The machine whose station list opened New Exercise (C needs to know where the user stands).
    var creatingAt: MachineInstance?
    /// Captures: the station's search text, and the picker opened on arrival.
    var initialSearch = ""
    var opensPicker = false
    var cableStationID: UUID?
    var singleMachineID: UUID?

    private var sampleLinks: [UUID: [UUID]] = [:]
    private var sampleKeyIsModel = false
    private var pendingScreen: Screen?

    func key(_ machine: MachineInstance) -> UUID {
        scope == .model ? (machine.model?.id ?? machine.id) : machine.id
    }

    func added(on machine: MachineInstance) -> [UUID] { links[key(machine)] ?? [] }

    func isOnMachine(_ exerciseID: UUID, _ machine: MachineInstance) -> Bool {
        machine.supportedExerciseIDs.contains(exerciseID) || added(on: machine).contains(exerciseID)
    }

    func link(_ exercise: Exercise, to machine: MachineInstance) {
        guard !isOnMachine(exercise.id, machine) else { return }
        links[key(machine), default: []].append(exercise.id)
    }

    func unlink(_ exerciseID: UUID, from machine: MachineInstance) {
        links[key(machine)]?.removeAll { $0 == exerciseID }
    }

    /// The machine's exercises: its own (catalog or confirmed), then the ones the user added.
    func exercises(on machine: MachineInstance, among all: [Exercise]) -> [Exercise] {
        let byID = Dictionary(all.map { ($0.id, $0) }) { first, _ in first }
        var seen: Set<UUID> = []
        return (machine.supportedExerciseIDs + added(on: machine))
            .filter { seen.insert($0).inserted }
            .compactMap { byID[$0] }
    }

    /// What the scope means, said where the user picks.
    func scopeLine(_ machine: MachineInstance) -> String {
        if scope == .model, let model = machine.model {
            return "Offered on every \(model.displayName), at any gym, from now on."
        }
        return "Offered on \(machine.label) from now on."
    }

    func setScope(_ new: Scope) {
        guard new != scope else { return }
        scope = new
        resetLinks()
    }

    func resetLinks() {
        // The sample links are keyed on the Cable Station; re-key them for the current scope.
        links = [:]
        guard let id = cableStationID, let ids = sampleLinks[id], let station = stationMachine else { return }
        links[key(station)] = ids
    }

    private weak var stationMachine: MachineInstance?

    /// The capture's screen showed (its content appeared): stop re-presenting it.
    var pendingShown = false

    /// Re-presents the capture's screen until it is on screen (a slow launch can swallow the first presentation).
    func applyPending() async {
        guard let pendingScreen else { return }
        for _ in 0..<20 {
            try? await Task.sleep(for: .milliseconds(1000))
            if pendingShown { break }
            screen = nil
            try? await Task.sleep(for: .milliseconds(100))
            screen = pendingScreen
        }
        self.pendingScreen = nil
    }

    func seed(in context: ModelContext) throws {
        let arguments = ProcessInfo.processInfo.arguments
        func argument(_ flag: String) -> String? {
            guard let index = arguments.firstIndex(of: flag), index + 1 < arguments.count else { return nil }
            return arguments[index + 1]
        }
        UserDefaults.standard.set(Appearance.system.rawValue, forKey: AppearanceSetting.key)
        if let raw = argument("-machineLinkPrototypeOption"), let option = Option(rawValue: raw) { self.option = option }
        if let raw = argument("-machineLinkPrototypeScope"), let scope = Scope(rawValue: raw) { self.scope = scope }

        let faceTags: [EquipmentTag] = [.cable]
        let face = Exercise(name: "Face Pull", loadType: .weighted, equipmentTypeTags: faceTags,
                            muscleGroup: "Shoulders", isSeeded: false)
        let rotation = Exercise(name: "External Rotation", loadType: .weighted, equipmentTypeTags: faceTags,
                                muscleGroup: "Shoulders", isSeeded: false)
        context.insert(face)
        context.insert(rotation)
        try context.save()

        let machines = try context.fetch(FetchDescriptor<MachineInstance>()).filter { !$0.archived }
        let exercises = try context.fetch(FetchDescriptor<Exercise>())
        guard let station = machines.first(where: { $0.label == "Cable Station" }) else { return }
        stationMachine = station
        cableStationID = station.id
        singleMachineID = machines.first { $0.label == "Chest Press 2" }?.id
        let lateral = exercises.first { $0.name == "Lateral Raise" && $0.isSeeded }
        sampleLinks[station.id] = [rotation.id] + (lateral.map { [$0.id] } ?? [])
        resetLinks()

        if let raw = argument("-machineLinkPrototypeScreen"), let screen = Screen(rawValue: raw) {
            pendingScreen = screen
            if screen == .search { initialSearch = "face" }
            if screen == .picker { opensPicker = true }
        }
    }
}

// MARK: - The station's list (Add Exercise → Machines → a station)

/// Replaces the station rows while the prototype runs. Option B adds "Other exercises" under a search.
struct MachineLinkPrototypeStationRows: View {
    var machine: MachineInstance
    var searchText: String
    var onSelect: (Exercise) -> Void
    @Query(sort: \Exercise.name) private var all: [Exercise]
    @State private var state = MachineLinkPrototype.shared
    @Environment(\.look) private var look

    private var tokens: [String] { CatalogBrowsing.tokens(searchText) }

    private func matching(_ items: [Exercise]) -> [Exercise] {
        guard !tokens.isEmpty else { return items }
        return items.filter { CatalogBrowsing.matches(CatalogBrowsing.normalize($0.name), tokens: tokens) }
    }

    var body: some View {
        let onMachine = state.exercises(on: machine, among: all)
        let shown = matching(onMachine)
        let searching = state.option == .search && !tokens.isEmpty
        if !(searching && shown.isEmpty) {
        Section {
            ForEach(shown) { exercise in
                Button { onSelect(exercise) } label: { ExerciseRow(exercise: exercise) }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("exerciseOption.\(exercise.name)")
            }
        } header: {
            if searching {
                LookSectionLabel(title: "On \(machine.label)", symbol: LookIcon.machine)
            }
        }
        .lookListRows()
        }
        if searching {
            let ids = Set(onMachine.map(\.id))
            let others = matching(all.filter { !ids.contains($0.id) && !$0.isDeleted })
            Section {
                ForEach(others) { exercise in
                    Button {
                        state.link(exercise, to: machine)
                        onSelect(exercise)
                    } label: {
                        HStack(spacing: 12) {
                            ExerciseRow(exercise: exercise)
                            Image(systemName: "plus.circle")
                                .font(.system(.title3, weight: .semibold))
                                .foregroundStyle(look.textSecondary)
                                .accessibilityHidden(true)
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint("Adds it to \(machine.label)")
                    .accessibilityIdentifier("otherExerciseOption.\(exercise.name)")
                }
            } header: {
                LookSectionLabel(title: "Other exercises", symbol: "plus.circle")
            } footer: {
                Text("Picking one adds it to \(machine.label). \(state.scopeLine(machine))")
                    .font(look.font.footnote)
                    .foregroundStyle(look.textSecondary)
            }
            .lookListRows()
        }
    }
}

/// Option A's row, above "New Exercise…".
struct MachineLinkPrototypeAddRow: View {
    var machine: MachineInstance
    var onSelect: (Exercise) -> Void
    @State private var state = MachineLinkPrototype.shared
    @State private var picking = false

    var body: some View {
        if state.option == .row {
            Button("Add Existing Exercise…", systemImage: "text.badge.plus") { picking = true }
                .buttonStyle(.lookSecondary)
                .accessibilityIdentifier("addExistingExercise")
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets(top: 8, leading: 0, bottom: 0, trailing: 0))
                .sheet(isPresented: $picking) {
                    MachineLinkPickerSheet(machine: machine) { exercise in
                        state.link(exercise, to: machine)
                        picking = false
                        onSelect(exercise)
                    }
                }
                .task {
                    guard state.opensPicker else { return }
                    state.opensPicker = false
                    try? await Task.sleep(for: .milliseconds(500))
                    picking = true
                }
        }
    }
}

// MARK: - The picker (option A, and the machine page's Add Exercise… in every option)

struct MachineLinkPickerSheet: View {
    var machine: MachineInstance
    var onPick: (Exercise) -> Void
    @Environment(\.dismiss) private var dismiss
    @Environment(\.look) private var look
    @Query(sort: \Exercise.name) private var exercises: [Exercise]
    @State private var state = MachineLinkPrototype.shared
    @State private var searchText = ""

    private var filtered: [Exercise] {
        let tokens = CatalogBrowsing.tokens(searchText)
        let live = exercises.filter { !$0.isDeleted }
        guard !tokens.isEmpty else { return live }
        return live.filter { CatalogBrowsing.matches(CatalogBrowsing.normalize($0.name), tokens: tokens) }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text(state.scopeLine(machine))
                        .font(look.font.footnote)
                        .foregroundStyle(look.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .listRowBackground(Color.clear)
                        .listRowInsets(EdgeInsets(top: 0, leading: 4, bottom: 0, trailing: 4))
                }
                ForEach(BodyArea.sections(of: filtered) { $0.muscleGroup }, id: \.title) { section in
                    Section {
                        ForEach(section.items) { exercise in row(exercise) }
                    } header: {
                        LookSectionLabel(title: section.title, family: MuscleFamily(muscleGroup: section.title))
                    }
                    .lookListRows()
                }
            }
            .lookGroupedList()
            .searchable(text: $searchText, prompt: "Search exercises")
            .navigationTitle("Add to \(machine.label)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { Button("Cancel") { dismiss() } }
            }
        }
    }

    @ViewBuilder
    private func row(_ exercise: Exercise) -> some View {
        if state.isOnMachine(exercise.id, machine) {
            HStack(spacing: 12) {
                ExerciseRow(exercise: exercise)
                Image(systemName: "checkmark")
                    .font(.system(.body, weight: .semibold))
                    .foregroundStyle(look.done)
            }
            .opacity(0.55)
            .accessibilityElement(children: .combine)
            .accessibilityValue("Already on \(machine.label)")
        } else {
            Button { onPick(exercise) } label: { ExerciseRow(exercise: exercise) }
                .buttonStyle(.plain)
                .accessibilityIdentifier("linkOption.\(exercise.name)")
        }
    }
}

// MARK: - New Exercise's "already an exercise" (option C)

/// Under the error line: use the existing exercise at the machine the user stands at, instead of a dead end.
struct MachineLinkPrototypeUseButton: View {
    var name: String
    var onUse: (Exercise) -> Void
    @Query private var exercises: [Exercise]
    @State private var state = MachineLinkPrototype.shared

    var body: some View {
        // The exact row the name matched — the same comparison `isTaken` makes.
        let key = ExerciseNames.comparable(name)
        if state.offersUseButton, let machine = state.creatingAt,
           let existing = exercises.first(where: { !$0.isDeleted && ExerciseNames.comparable($0.name) == key }) {
            let already = state.isOnMachine(existing.id, machine)
            Button(already ? "Use “\(existing.name)”" : "Use “\(existing.name)” at \(machine.label)",
                   systemImage: "arrow.turn.down.right") {
                if !already { state.link(existing, to: machine) }
                onUse(existing)
            }
            .buttonStyle(.lookSecondary)
            .accessibilityIdentifier("useExistingExercise")
            .padding(.top, 6)
        }
    }
}

// MARK: - The machine page's Exercises

struct MachineLinkPrototypePageSection: View {
    var machine: MachineInstance
    @Query(sort: \Exercise.name) private var all: [Exercise]
    @State private var state = MachineLinkPrototype.shared
    @State private var picking = false
    @Environment(\.look) private var look

    var body: some View {
        let own = Set(machine.supportedExerciseIDs)
        VStack(alignment: .leading, spacing: look.space.header) {
            SectionHeader("Exercises")
            LookList {
                ForEach(state.exercises(on: machine, among: all)) { exercise in
                    let added = !own.contains(exercise.id)
                    NavigationLink { ExerciseDetailView(exerciseID: exercise.id) } label: {
                        LookRow(exercise.name, subtitle: added ? "Added by you" : exercise.muscleGroup,
                                value: exercise.loadType == .weighted ? nil : exercise.loadType.badge)
                    }
                    .buttonStyle(ExercisesRowPressStyle())
                    .contextMenu {
                        if added {
                            Button("Remove from \(machine.label)", systemImage: "minus.circle", role: .destructive) {
                                state.unlink(exercise.id, from: machine)
                            }
                        }
                    }
                    .accessibilityIdentifier("machineExercise.\(exercise.name)")
                }
                LookRow("Add Exercise…", symbol: "plus") { picking = true }
                    .accessibilityIdentifier("machineDetail.addExercise")
            }
        }
        .sheet(isPresented: $picking) {
            MachineLinkPickerSheet(machine: machine) { exercise in
                state.link(exercise, to: machine)
                picking = false
            }
        }
    }
}

/// Captures only: `-machineLinkPrototypeScroll <points>` scrolls the machine page down that far.
struct MachineLinkPrototypeCaptureScroll: ViewModifier {
    @State private var position = ScrollPosition(edge: .top)

    func body(content: Content) -> some View {
        if let y = Self.offset {
            content
                .scrollPosition($position)
                .task {
                    try? await Task.sleep(for: .milliseconds(400))
                    position.scrollTo(y: y)
                }
        } else {
            content
        }
    }

    private static var offset: CGFloat? {
        let arguments = ProcessInfo.processInfo.arguments
        guard let index = arguments.firstIndex(of: "-machineLinkPrototypeScroll"), index + 1 < arguments.count,
              let y = Double(arguments[index + 1]) else { return nil }
        return CGFloat(y)
    }
}

// MARK: - The switcher (over the live workout)

private struct MachineLinkPrototypeSwitcher: ViewModifier {
    var workout: Workout?
    @State private var state = MachineLinkPrototype.shared

    func body(content: Content) -> some View {
        content
            .safeAreaInset(edge: .top, spacing: 0) {
                if !MachineLinkPrototype.hidesSwitcher { MachineLinkPrototypeMenu() }
            }
            .sheet(item: $state.screen) { screen in
                MachineLinkPrototypeScreenView(screen: screen, workout: workout)
            }
            .task {
                await state.applyPending()
            }
    }
}

private struct MachineLinkPrototypeScreenView: View {
    var screen: MachineLinkPrototype.Screen
    var workout: Workout?
    @Environment(\.modelContext) private var modelContext
    @State private var state = MachineLinkPrototype.shared
    @Query private var machines: [MachineInstance]

    var body: some View {
        Group {
            switch screen {
            case .station, .search, .picker:
                if let machine = machine(state.cableStationID) {
                    NavigationStack {
                        MachineExerciseList(choice: .init(
                            machine: machine,
                            linked: (try? WorkoutSession(context: modelContext).exercisesFor(machine: machine)) ?? [])
                        ) { exercise in
                            if let workout {
                                _ = try? WorkoutSession(context: modelContext).addEntry(machine: machine, exercise: exercise, to: workout)
                            }
                            state.screen = nil
                        }
                        .toolbar { ToolbarItem(placement: .topBarLeading) { Button("Cancel") { state.screen = nil } } }
                    }
                }
            case .taken:
                if let machine = machine(state.cableStationID) {
                    NewExerciseSheet(initialName: "Face Pull", linkTo: machine.model) { _ in state.screen = nil }
                        .onAppear { state.creatingAt = machine }
                }
            case .page, .single:
                if let machine = machine(screen == .page ? state.cableStationID : state.singleMachineID) {
                    NavigationStack {
                        MachineDetailView(machine: machine)
                            .toolbar {
                                ToolbarItem(placement: .confirmationAction) { Button("Done") { state.screen = nil } }
                            }
                    }
                }
            }
        }
        .safeAreaInset(edge: .top, spacing: 0) {
            if !MachineLinkPrototype.hidesSwitcher { MachineLinkPrototypeMenu() }
        }
        .onAppear { state.pendingShown = true }
        .lookLayer()
    }

    private func machine(_ id: UUID?) -> MachineInstance? { machines.first { $0.id == id } }
}

private struct MachineLinkPrototypeMenu: View {
    @State private var state = MachineLinkPrototype.shared
    @AppStorage(AppearanceSetting.key) private var appearanceRaw = Appearance.system.rawValue

    var body: some View {
        Menu {
            Picker("Option", selection: $state.option) {
                ForEach(MachineLinkPrototype.Option.allCases) { Text($0.label).tag($0) }
            }
            Toggle("C · “Use … at this machine” in New Exercise", isOn: $state.offersUseButton)
            Picker("Scope", selection: Binding(get: { state.scope }, set: { state.setScope($0) })) {
                ForEach(MachineLinkPrototype.Scope.allCases) { Text($0.label).tag($0) }
            }
            Section("Open") {
                Button("Live Workout", systemImage: "figure.strengthtraining.traditional") { state.screen = nil }
                Button("Cable Station (Add Exercise)") { state.screen = .station }
                Button("New Exercise “Face Pull” at Cable Station") { state.screen = .taken }
                Button("Cable Station page") { state.screen = .page }
                Button("Chest Press 2 page (one exercise)") { state.screen = .single }
            }
            Picker("Appearance", selection: $appearanceRaw) {
                ForEach(Appearance.allCases) { Text($0.label).tag($0.rawValue) }
            }
            Button("Reset Sample Links", systemImage: "arrow.counterclockwise") { state.resetLinks() }
        } label: {
            Text("Prototype · \(state.option.short)\(state.offersUseButton ? "+C" : "") · \(state.scope == .machine ? "this machine" : "every model")")
                .font(.caption.weight(.bold))
                .foregroundStyle(.white)
                .padding(.horizontal, 12)
                .padding(.vertical, 5)
                .background(Color.orange, in: Capsule())
        }
        .padding(.vertical, 2)
        .frame(maxWidth: .infinity)
        .accessibilityIdentifier("machineLinkPrototypeSwitcher")
    }
}

extension View {
    /// On the live workout screen.
    @ViewBuilder func machineLinkPrototypeSwitcher(_ workout: Workout) -> some View {
        if MachineLinkPrototype.isEnabled, !MachineLinkPrototype.capturesFromRoot {
            modifier(MachineLinkPrototypeSwitcher(workout: workout))
        } else { self }
    }

    /// On the app's root, for captures (`-machineLinkPrototypeScreen`).
    @ViewBuilder func machineLinkPrototypeRoot() -> some View {
        if MachineLinkPrototype.isEnabled, MachineLinkPrototype.capturesFromRoot {
            modifier(MachineLinkPrototypeSwitcher(workout: nil))
        } else { self }
    }

    /// On the machine page's scroll view (captures).
    @ViewBuilder func machineLinkPrototypeCaptureScroll() -> some View {
        if MachineLinkPrototype.isEnabled { modifier(MachineLinkPrototypeCaptureScroll()) } else { self }
    }
}
