import SwiftData
import SwiftUI

/// A gym's page (Floodlight redesign ticket 06, G03). A place, not a settings form: identity, its
/// use (visits, last visit, machines), Scan Machine as the one filled command, then the machines
/// grouped by body area / exercise / A–Z, each with its equipment glyph, its best and its last
/// use. A row opens the machine's page; swipe or long-press to delete. Add Machine… and Deleted
/// machines close the list; Edit Gym… is the pencil in the bar.
///
/// A native `List` (panel rows drawn like History's) so machine rows keep the system swipe
/// action, the context menu and VoiceOver's actions.
struct GymDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(\.look) private var look
    @Environment(\.dynamicTypeSize) private var typeSize
    var gym: Gym
    @Query(sort: \Exercise.name) private var exercises: [Exercise]
    /// One `Exercise` per id (`ExerciseByID`): what every row, group and tap on this screen reads.
    private var resolvedExercises: [UUID: Exercise] {
        ExerciseByID.resolve(exercises)
    }
    /// D93: the exercises every cable station offers (a machine's own links come with the machine).
    @Query(filter: #Predicate<MachineExerciseLink> { $0.everyCableStation }) private var stationLinks: [MachineExerciseLink]
    @Query private var allPreferences: [AppPreferences]
    @Query(filter: #Predicate<Workout> { $0.finishedAt != nil }) private var finished: [Workout]
    /// Add Machine… is open; after a search that found nothing it carries the typed text (D102).
    @State private var addingMachine: MachineFormPrefill?
    /// D102: the search over the gym's machines.
    @State private var query = ""
    @State private var showingScanner = false
    /// "Choose a catalog model" inside the scan: the form opens once the scan sheet is gone.
    @State private var manualAfterScan = false
    @State private var editingGym = false
    @State private var editingMachine: MachineInstance?
    @State private var correctingMachine: MachineInstance?
    /// The machine a swipe or long-press asked to delete; the dialog decides.
    @State private var deletingMachine: MachineInstance?
    @State private var renamingModel: EquipmentModel?
    @State private var modelManufacturer = ""
    @State private var modelName = ""
    @State private var openMachineRow: PersistentIdentifier?
    /// D104: the machine a scan found, opened once the scan's sheet is gone.
    @State private var openAfterScan: PersistentIdentifier?
    @State private var showingDeleted = false
    @State private var titleInBar = false
    /// Each machine's use, rebuilt from history when it changes (not per frame).
    @State private var use: [UUID: MachineUse] = [:]
    /// The visits, rebuilt with `use` — not on every keystroke in the search (codex-review-04 #7).
    @State private var visits: GymVisits?

    var body: some View {
        List {
            hero
            machinesHeader
            if gym.activeMachines.isEmpty {
                EmptyStateView(symbol: LookIcon.machine, title: "No machines yet")
                    .historyPageRow(top: 0, bottom: 0)
            } else {
                // D102: the same search as every machine list.
                MachineSearchField(text: $query)
                    .historyPageRow(top: 0, bottom: 4)
            }
            // Ticket 21: a 30-machine gym is only scannable grouped, and a 3-machine gym does not
            // want headers at all — hence A–Z as a first-class mode, remembered between visits.
            // One resolve of the exercises per evaluation; each group's exercises worked out once, not per row
            // (codex-review-04 #7).
            let resolved = resolvedExercises
            let names = resolved.mapValues(\.name)
            let sections = machineSections(resolved: resolved, names: names)
            if !gym.activeMachines.isEmpty, sections.isEmpty {
                MachineNoMatchText(query: query)
                    .historyPageRow(top: 12, bottom: 0)
            }
            ForEach(sections) { section in
                if let title = section.title {
                    GymGroupHeader(title: title, family: section.group?.family,
                                   showsSwatch: machineGrouping == .bodyArea, count: section.machines.count)
                        .historyPageRow(top: 18, bottom: 10)
                }
                let rows = section.machines
                ForEach(Array(rows.enumerated()), id: \.element.id) { index, machine in
                    machineRow(machine, shows: section.numbers, names: names)
                        .historyPanelRow(first: index == 0, last: index == rows.count - 1,
                                         separatorInset: typeSize.isAccessibilitySize ? 16 : 66)
                }
            }
            MakeRow(title: "Add Machine…") {
                // Only a search the user can see fills New Machine (codex-review-04 #1).
                addingMachine = MachineFormPrefill.make(query: query,
                                                        foundNothing: !gym.activeMachines.isEmpty && sections.isEmpty,
                                                        exerciseKnown: false, in: modelContext)
            }
                .accessibilityIdentifier("addMachine")
                .historyPageRow(top: 22, bottom: 0)
            // Deleted = archived (D10): one tap from coming back.
            if !gym.archivedMachines.isEmpty {
                LookList {
                    LookRow("Deleted machines", symbol: "trash", value: "\(gym.archivedMachines.count)") {
                        showingDeleted = true
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("deletedMachines")
                .historyPageRow(top: 12, bottom: 0)
            }
            Color.clear.frame(height: 24).historyPageRow()
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .environment(\.defaultMinListRowHeight, 0)
        .lookScreenBackground()
        .onScrollGeometryChange(for: Bool.self) { geo in
            geo.contentOffset.y + geo.contentInsets.top > (typeSize.isAccessibilitySize ? 90 : 64)
        } action: { _, past in
            withAnimation(.easeInOut(duration: 0.18)) { titleInBar = past }
        }
        .gymsInlineTitle(gym.name, visible: titleInBar)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Edit Gym…", systemImage: "pencil") { editingGym = true }
                    .tint(look.textPrimary)
                    .accessibilityIdentifier("editGym")
            }
        }
        .onAppear(perform: rebuildUse)
        // A search whose field is gone (the last machine deleted) narrows nothing (codex-review-04 #1).
        .onChange(of: gym.activeMachines.isEmpty) { _, empty in if empty { query = "" } }
        // Delete Gym… (in Edit Gym) archives it: its page has nothing left to show.
        .onChange(of: gym.archived) { _, archived in if archived { dismiss() } }
        .onChange(of: historySignature) { _, _ in rebuildUse() }
        .navigationDestination(item: $openMachineRow) { row in
            if let machine = gym.activeMachines.first(where: { $0.persistentModelID == row }) {
                MachineDetailView(machine: machine)
            }
        }
        .navigationDestination(isPresented: $showingDeleted) {
            DeletedMachinesView(gym: gym)
        }
        .deleteMachineConfirmation($deletingMachine) { archive($0) }
        .sheet(item: $addingMachine) { prefill in
            MachineEditorSheet(gym: gym, initialExercise: prefill.exercise, initialModel: prefill.model)
        }
        .sheet(isPresented: $showingScanner, onDismiss: {
            if manualAfterScan { manualAfterScan = false; addingMachine = .empty }
            if let row = openAfterScan { openAfterScan = nil; openMachineRow = row }
        }) {
            // Ticket 07 (user decision 1): the scan adds the machine itself. Machine updates 06 (D104): a machine the gym
            // already has is shown, and Open Machine opens its page instead of adding it twice.
            IdentifyEquipmentSheet(addingTo: gym, onManual: { manualAfterScan = true }, matching: .find,
                                   onPickFromList: { _ in query = "" },  // All machines: the whole list, not a search's
                                   onOpenMachine: { openAfterScan = $0.persistentModelID })
        }
        .sheet(isPresented: $editingGym) {
            GymEditorSheet(gym: gym)
        }
        .sheet(item: $editingMachine) { machine in
            MachineEditorSheet(gym: gym, machine: machine)
        }
        .sheet(item: $correctingMachine) { machine in
            MachineModelCorrectionSheet(machine: machine)
        }
        .renameModelAlert($renamingModel, manufacturer: $modelManufacturer, modelName: $modelName)
    }

    // MARK: Hero

    @ViewBuilder
    private var hero: some View {
        HStack(alignment: .center, spacing: 14) {
            GymMonogram(name: gym.name, size: typeSize.isAccessibilitySize ? 48 : 60)
            VStack(alignment: .leading, spacing: 2) {
                Text(gym.name)
                    .font(look.font.title)
                    .foregroundStyle(look.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                if let place = gym.placeLine {
                    Text(place)
                        .font(.subheadline)
                        .foregroundStyle(look.textSecondary)
                }
            }
            Spacer(minLength: 0)
        }
        .historyPageRow(top: 4, bottom: 18)
        GymStatStrip(stats: stats)
            .historyPageRow(top: 0, bottom: 18)
        StartCapsule(title: "Scan Machine", symbol: "camera.viewfinder") { showingScanner = true }
            .frame(maxWidth: .infinity)
            .accessibilityIdentifier("scanMachine")
            .historyPageRow(top: 0, bottom: 0)
    }

    private var stats: [GymStat] {
        let visits = self.visits ?? GymOverviewMath.visits(of: gym.id, in: GymOverviewMath.visitInputs(finished), now: .now)
        var items = [GymStat.count(visits.visits, "Visit", "Visits")]
        if let last = visits.lastVisit { items.append(.day(last, "Last visit")) }
        let machines = gym.activeMachines.count
        items.append(.count(machines, "Machine", "Machines"))
        return items
    }

    // MARK: Machines

    /// "Machines"; the grouping as pills (a compact menu at AX sizes, where three pills truncate).
    private var machinesHeader: some View {
        let showsGrouping = gym.activeMachines.count > 1
        return VStack(alignment: .leading, spacing: 12) {
            SectionHeader("Machines", level: .page)
            if showsGrouping {
                if typeSize.isAccessibilitySize {
                    GroupingMenu(options: MachineGrouping.displayOrder, title: \.label,
                                 identifier: { "machineGrouping.\($0.rawValue)" },
                                 selection: groupingBinding, accessibilityName: "Group Machines By")
                } else {
                    GroupingPills(options: MachineGrouping.displayOrder, title: \.label,
                                  identifier: { "machineGrouping.\($0.rawValue)" }, selection: groupingBinding)
                }
            }
        }
        .historyPageRow(top: look.space.section, bottom: 4)
    }

    /// The machine row: equipment glyph · label (+ unit tag) over the model without its maker;
    /// trailing, its best over its last use. In an exercise's or a body area's group the numbers
    /// are that group's exercises' on this machine. Never used: no numbers (missing is not zero). AX: the names
    /// wrap and the numbers drop under them.
    private func machineRow(_ machine: MachineInstance, shows figures: RowNumbers, names: [UUID: String]) -> some View {
        let facts = use[machine.id] ?? .unused
        let best: MachineBest?
        let last: Date?
        switch figures {
        case .machine: best = facts.best(among: nil); last = facts.lastUsed(among: nil)
        case .exercises(let ids): best = facts.best(among: ids); last = facts.lastUsed(among: ids)
        // Cable & multi-use and Other: a best would be one of several exercises', unnamed (codex-review-04 #6); the
        // last use is the machine's.
        case .lastUseOnly: best = nil; last = facts.lastUsed(among: nil)
        }
        let ax = typeSize.isAccessibilitySize
        // D98: a one-exercise machine with no catalog model reads its exercise over its Model.
        let text = MachineRowText.make(for: machine) { names[$0] }
        return HStack(alignment: ax ? .top : .center, spacing: 12) {
            MachineThumbnail(machine: machine, size: 40)
            VStack(alignment: .leading, spacing: 6) {
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(text.title)
                            .font(.system(.body, weight: .semibold))
                            .foregroundStyle(look.textPrimary)
                            .lineLimit(ax ? nil : 1)
                        if let unit = machine.defaultUnit { GymTag(unit.rawValue) }
                    }
                    if let subtitle = text.subtitle {
                        Text(subtitle)
                            .font(look.font.footnote)
                            // The Model under an exercise reads like a catalog model; a station's exercise list stays
                            // quieter.
                            .foregroundStyle(machine.model == nil && !text.exerciseFirst ? look.textTertiary
                                                                                          : look.textSecondary)
                            .lineLimit(ax ? nil : 1)
                    }
                }
                if ax { numbers(best: best, last: last, alignment: .leading) }
            }
            Spacer(minLength: 8)
            if !ax { numbers(best: best, last: last, alignment: .trailing) }
            Image(systemName: "chevron.right")
                .font(.system(.footnote, weight: .semibold))
                .foregroundStyle(look.textTertiary)
                .accessibilityHidden(true)
        }
        .padding(.vertical, 11)
        .frame(maxWidth: .infinity, minHeight: 64, alignment: .leading)
        .contentShape(Rectangle())
        .onTapGesture { openMachineRow = machine.persistentModelID }
        // The row carries the id and stays a container, so its texts stay reachable (tests and
        // VoiceOver read the label) and a swipe on it is long enough to reveal Delete.
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("machineRow.\(machine.label)")
        .accessibilityAction(named: "Open") { openMachineRow = machine.persistentModelID }
        .machineDeleteActions(machine) { deletingMachine = $0 }
        .contextMenu {
            // D2: label *and* default unit, not rename alone.
            Button("Edit Machine…") { editingMachine = machine }
            Button("Correct Model…") { correctingMachine = machine }
            if let model = machine.model, !model.isSeeded {
                Button("Rename Model…") {
                    modelManufacturer = model.manufacturer
                    modelName = model.modelName
                    renamingModel = model
                }
            }
            // The user's word (2026-09-10); archival underneath, D10.
            DeleteMachineMenuItem(machine: machine) { deletingMachine = $0 }
        }
    }

    @ViewBuilder
    private func numbers(best: MachineBest?, last: Date?, alignment: HorizontalAlignment) -> some View {
        if best != nil || last != nil {
            VStack(alignment: alignment, spacing: 3) {
                if let best, let value = SetValue(best.best) {
                    GymBestValue(text: LookFormat.set(value, loadType: best.loadType),
                                 font: Font.system(.subheadline, weight: .semibold).monospacedDigit(),
                                 prominent: false)
                        .accessibilityLabel("Best \(LookFormat.set(value, loadType: best.loadType))")
                }
                HStack(spacing: 6) {
                    if best?.loadType == .assisted { GymTag("Assisted") }
                    if let last { GymLastUsed(date: last) }
                }
            }
            .fixedSize()
        }
    }

    // MARK: Data

    /// Which numbers a row shows (its best, its last use).
    private enum RowNumbers {
        /// The machine's own (A–Z, Uncategorized).
        case machine
        /// Those of these exercises on it: one exercise's under Exercise, a body part's under Body area (Arms: biceps,
        /// triceps and forearms).
        case exercises(Set<UUID>)
        /// Cable & multi-use and Other: the last use only.
        case lastUseOnly
    }

    /// One group of the page's list: a body part's (D102), an exercise's, or the A–Z list (no title).
    private struct MachineSection: Identifiable {
        var title: String?
        /// The body-part group under Body area; nil under Exercise and A–Z.
        var group: MachineGroup?
        var machines: [MachineInstance]
        var numbers: RowNumbers
        var id: String { title ?? "" }
    }

    /// The gym's machines, grouped the way this user last asked for and narrowed by the search, each group with the
    /// numbers its rows show. Pure display state (D23). `resolved` is `resolvedExercises`, `names` its names.
    private func machineSections(resolved exercisesByID: [UUID: Exercise], names: [UUID: String]) -> [MachineSection] {
        // The same row for an id as the machine rows and a tap use (D98, codex-review-02b #2), so a machine is grouped
        // under the exercise and body part its tap adds.
        let stationWide = MachineExerciseLinking.activeIDs(stationLinks)
        // D98: in the order the rows read (a one-exercise machine with no model under its exercise's name).
        let sorted = MachineRowText.sorted(gym.activeMachines) { names[$0] }
        let entry: (MachineInstance) -> MachineListEntry = {
            MachineListEntry($0, exercisesByID: exercisesByID, stationWide: stationWide)
        }
        if machineGrouping == .bodyArea {
            // D102: one group per machine — Chest … Core, Cable & multi-use, Other — as in every machine list.
            let byGroup = Dictionary(grouping: exercisesByID.values) { MachineGroup.of(muscleGroup: $0.muscleGroup) }
            return MachineList.sections(sorted, entry: entry, query: query).map { section in
                let numbers: RowNumbers
                switch section.group {
                case .cableMultiUse, .other: numbers = .lastUseOnly
                default:
                    let ids = Set((byGroup[section.group] ?? []).map(\.id))
                    numbers = ids.isEmpty ? .machine : .exercises(ids)
                }
                return MachineSection(title: section.group.title, group: section.group, machines: section.items,
                                      numbers: numbers)
            }
        }
        let shown = MachineList.filter(sorted, entry: entry, query: query)
        let byID = Dictionary(shown.map { ($0.id, $0) }) { first, _ in first }
        let rows = shown.map { MachineBrowseRow($0, exercisesByID: exercisesByID, stationWide: stationWide) }
        let byName = machineGrouping == .exercise ? Dictionary(grouping: exercisesByID.values, by: \.name) : [:]
        return CatalogBrowsing.machineSections(rows, by: machineGrouping).map { section in
            var numbers = RowNumbers.machine
            if let title = section.title, let named = byName[title], !named.isEmpty {
                numbers = .exercises(Set(named.map(\.id)))
            }
            return MachineSection(title: section.title, group: nil, machines: section.rows.compactMap { byID[$0.id] },
                                  numbers: numbers)
        }
    }

    /// Body area unless the user picked another (D102: body part is the default; a stored choice stays).
    private var machineGrouping: MachineGrouping {
        AppPreferences.canonical(of: allPreferences)?.machineBrowseGrouping ?? .bodyArea
    }

    private var groupingBinding: Binding<MachineGrouping> {
        Binding(get: { machineGrouping }, set: setMachineGrouping)
    }

    private func setMachineGrouping(_ mode: MachineGrouping) {
        do {
            let preferences = try AppPreferences.canonical(in: modelContext)
            preferences.machineBrowseGrouping = mode
            preferences.updatedAt = .now
            try modelContext.save()
        } catch {
            assertionFailure("Failed to save machine grouping: \(error)")
        }
    }

    private var historySignature: [String] {
        finished.map { "\($0.id)|\($0.historyEditedAt?.timeIntervalSince1970 ?? 0)" }
    }

    private func rebuildUse() {
        let entries = (try? SetBadgeMath.finishedEntries(in: modelContext)) ?? []
        use = GymOverviewMath.machineUse(GymOverviewMath.machineSetInputs(finishedEntries: entries))
        visits = GymOverviewMath.visits(of: gym.id, in: GymOverviewMath.visitInputs(finished), now: .now)
    }

    private func archive(_ machine: MachineInstance) {
        do { try EquipmentLifecycle(context: modelContext).archive(machine) }
        catch { assertionFailure("Failed to archive machine: \(error)") }
    }
}

extension MachineGrouping {
    /// The pills' order: the prototype's (Body area · Exercise · A–Z).
    static let displayOrder: [MachineGrouping] = [.bodyArea, .exercise, .alphabetical]
}

/// Segmented pills over a list of options, each pill a button with its own identifier.
struct GroupingPills<Option: Hashable>: View {
    var options: [Option]
    var title: (Option) -> String
    var identifier: (Option) -> String
    @Binding var selection: Option
    @Namespace private var namespace
    @Environment(\.look) private var look
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .subheadline) private var height: CGFloat = 38

    var body: some View {
        HStack(spacing: 0) {
            ForEach(options, id: \.self) { option in
                let selected = option == selection
                Button {
                    if reduceMotion { selection = option } else {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) { selection = option }
                    }
                } label: {
                    Text(title(option))
                        .font(.system(.subheadline, weight: .semibold))
                        .foregroundStyle(selected ? look.selection : look.textSecondary)
                        .lineLimit(1)
                        .frame(maxWidth: .infinity, minHeight: height)
                        .background {
                            if selected {
                                Capsule().fill(look.segmentFill)
                                    .matchedGeometryEffect(id: "selection", in: namespace)
                            }
                        }
                        // The track's 3 pt inset belongs to each pill's hit region, and 44 pt is a
                        // floor at every text size: the scaled pill shrinks below 38 at Small
                        // (Codex review 06, 06b).
                        .padding(.vertical, 3)
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selected ? .isSelected : [])
                .accessibilityIdentifier(identifier(option))
            }
        }
        .padding(.horizontal, 3)
        .background(look.surface, in: Capsule())
        .sensoryFeedback(.selection, trigger: selection)
    }
}

extension View {
    /// Rename a user-made model (D24): the captured history keeps the old name.
    func renameModelAlert(_ model: Binding<EquipmentModel?>, manufacturer: Binding<String>,
                          modelName: Binding<String>) -> some View {
        modifier(RenameModelAlert(model: model, manufacturer: manufacturer, modelName: modelName))
    }
}

private struct RenameModelAlert: ViewModifier {
    @Binding var model: EquipmentModel?
    @Binding var manufacturer: String
    @Binding var modelName: String
    @Environment(\.modelContext) private var modelContext

    func body(content: Content) -> some View {
        content.alert(
            "Rename Model",
            isPresented: Binding(get: { model != nil }, set: { if !$0 { model = nil } }),
            presenting: model
        ) { model in
            TextField("Manufacturer", text: $manufacturer)
            TextField("Model", text: $modelName)
            Button("Save") {
                do {
                    try EquipmentLifecycle(context: modelContext)
                        .rename(model, manufacturer: manufacturer, modelName: modelName)
                } catch {
                    assertionFailure("Failed to rename model: \(error)")
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: { _ in
            Text("History keeps the captured name.")
        }
    }
}
