import SwiftData
import SwiftUI

/// Presets for one exercise (Floodlight ticket 08, E04): the grips, stances and single/double
/// variations the user actually switches between (D36–D38), each with how many workouts used it
/// and its best set. Tap renames (logged sets keep the old name); swipe deletes after a
/// confirmation; Edit shows the reorder handles (user decision 2 — the order is the order presets
/// are offered in a workout). Add by typing (a duplicate is refused with one line) or by tapping a
/// suggestion that fits the exercise (exercise-presets 05, D95: `PresetSuggestions`, by group, the rest under "More
/// suggestions"). Everything saves as it happens, so the only commit is Done. From a workout card ("⋯" → Add Preset…)
/// it also gets the machine's type, and an added preset is handed back to the card and the sheet closes.
///
/// Attached to the exercise, seeded or not (D37). A preset on a seeded exercise is user data
/// hanging off a catalog row — the same shape D27 already blessed for user-created exercises
/// linked to seeded models — so catalog reconciliation leaves it alone.
struct ExercisePresetsSheet: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(\.look) private var look
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Query private var allPreferences: [AppPreferences]
    @Query(filter: #Predicate<Workout> { $0.finishedAt != nil }) private var finished: [Workout]
    /// Every preset, for the names the user gave similar exercises (exercise-presets 05).
    @Query private var allPresets: [ExercisePreset]
    var exercise: Exercise
    /// Exercise-presets 05: the machine the entry is on when opened from a workout card (a cable station suggests
    /// attachments), nil from the Exercises tab.
    var machineCategory: EquipmentCategory? = nil
    /// The exercises the machine's model serves: one done only on a cable marks a cable column (codex-review-05b #2).
    var machineExerciseIDs: [UUID] = []
    var freeWeightTag: EquipmentTag? = nil
    /// Opened from a workout card: an added preset is handed back (the card selects it) and the sheet closes.
    var onAdd: ((ExercisePreset) -> Void)? = nil

    @State private var newName = ""
    @State private var editing: ExercisePreset?
    @State private var editText = ""
    @State private var deleting: ExercisePreset?
    @State private var editMode: EditMode = .inactive
    @State private var addedTick = 0
    @State private var headerHeight: CGFloat = 0
    @State private var bodyHeight: CGFloat = 0
    @State private var showingMore = false
    @State private var saveFailed = false
    /// The suggestions, worked out when the presets or the exercise change — not on every keystroke in the name field,
    /// which also redraws this view (codex-review-05 #10).
    @State private var cachedOffers: PresetSuggestions.Result?

    private var presets: [ExercisePreset] {
        (exercise.presets ?? []).filter { !$0.isDeleted }.sorted { ($0.order, $0.name) < ($1.order, $1.name) }
    }

    private var existingNames: [String] { presets.map(\.name) }

    /// What the suggestions depend on.
    private var suggestionInputs: [String] {
        Self.suggestionInputs(presets: allPresets, exercise: exercise, machineCategory: machineCategory,
                              machineExerciseIDs: machineExerciseIDs, freeWeightTag: freeWeightTag)
    }

    /// Every preset's id and name with its owner's clues (an owner renamed or re-tagged moves its names between
    /// groups, codex-review-05b #6), and this exercise's clues and machine. The cache is redone when this changes.
    static func suggestionInputs(
        presets: [ExercisePreset], exercise: Exercise, machineCategory: EquipmentCategory?,
        machineExerciseIDs: [UUID], freeWeightTag: EquipmentTag?
    ) -> [String] {
        func clues(_ exercise: Exercise?) -> String {
            guard let exercise, exercise.isLive else { return "" }
            return [exercise.id.uuidString, exercise.name, exercise.equipmentTypeTags.map(\.rawValue).joined(separator: ","),
                    exercise.muscleGroup ?? ""].joined(separator: "|")
        }
        return presets.filter(\.isLive).map { "\($0.id)|\($0.name)|\(clues($0.exercise))" }
            + [clues(exercise), machineCategory?.rawValue ?? "", freeWeightTag?.rawValue ?? "",
               machineExerciseIDs.map(\.uuidString).joined(separator: ",")]
    }

    /// Whether the machine's model serves an exercise done only on a cable.
    private var machineIsCableColumn: Bool {
        let ids = machineExerciseIDs
        guard !ids.isEmpty else { return false }
        let served = (try? modelContext.fetch(FetchDescriptor<Exercise>(predicate: #Predicate { ids.contains($0.id) })))
            ?? []
        return served.contains { PresetSuggestions.isCableOnly($0.equipmentTypeTags) }
    }

    /// Exercise-presets 05: suggestions that fit this exercise (and the machine, from a workout), the user's own
    /// names from similar exercises first; the rest one tap away under "More".
    private var suggestions: PresetSuggestions.Result {
        let clues = PresetSuggestions.Clues(
            name: exercise.name, tags: exercise.equipmentTypeTags, muscleGroup: exercise.muscleGroup,
            machineCategory: machineCategory, machineIsCableColumn: machineIsCableColumn, freeWeightTag: freeWeightTag)
        // Sorted, so the order of "Your names" does not change from one render to the next.
        let elsewhere = allPresets.sorted { ($0.name, $0.id.uuidString) < ($1.name, $1.id.uuidString) }.compactMap { preset -> (name: String, clues: PresetSuggestions.Clues)? in
            guard preset.isLive, let owner = preset.exercise, owner.isLive, owner.id != exercise.id else { return nil }
            return (preset.name, PresetSuggestions.Clues(
                name: owner.name, tags: owner.equipmentTypeTags, muscleGroup: owner.muscleGroup))
        }
        return PresetSuggestions.suggest(for: clues, existing: existingNames, usedElsewhere: elsewhere)
    }

    private var displayUnit: WeightUnit {
        UnitPrecedence.defaultUnit(machineUnit: nil, gymUnit: nil,
                                   appPreference: AppPreferences.canonical(of: allPreferences)?.unitPreference)
    }

    var body: some View {
        let _ = finished.count
        let sets = (try? ExerciseOverview.loggedSets(in: modelContext))?[exercise.id] ?? []
        let usage = ExerciseOverview.presetUsage(sets)
        let bests = ExerciseOverview.presetBests(sets, currentLoadType: exercise.loadType)
        VStack(spacing: 0) {
            header
                .exercisesMeasureHeight($headerHeight)
            List {
                Section {
                    if presets.isEmpty {
                        emptyPanel
                            .plainListRow()
                    }
                    ForEach(presets) { preset in
                        presetRow(preset, workouts: usage[preset.id] ?? 0, best: bests[preset.id].flatMap(SetValue.init))
                            .lookListRows()
                            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                Button("Delete", systemImage: "trash") { deleting = preset }
                                    .tint(look.destructive)
                            }
                    }
                    .onMove(perform: move)
                    .onDelete { offsets in deleting = offsets.first.map { presets[$0] } }
                }
                Section {
                    addRow
                        .plainListRow()
                }
                let offers = cachedOffers ?? suggestions
                if !offers.primary.isEmpty || !offers.more.isEmpty {
                    Section {
                        suggestionCloud(offers)
                            .plainListRow()
                    }
                }
            }
            .listStyle(.insetGrouped)
            .listSectionSpacing(22)
            .environment(\.defaultMinListRowHeight, 44)
            .lookGroupedList()
            .environment(\.editMode, $editMode)
            .scrollDismissesKeyboard(.interactively)
            .exercisesMeasureContent($bodyHeight)
        }
        .exercisesSheetChrome(fitted: headerHeight + bodyHeight)
        .onAppear { cachedOffers = suggestions }
        .onChange(of: suggestionInputs) { _, _ in cachedOffers = suggestions }
        .sensoryFeedback(.success, trigger: addedTick)
        .animation(reduceMotion ? nil : .spring(response: 0.35, dampingFraction: 0.82), value: presets.map(\.id))
        .alert(
            "Rename Preset",
            isPresented: Binding(get: { editing != nil }, set: { if !$0 { editing = nil } }),
            presenting: editing
        ) { preset in
            TextField("Name", text: $editText)
            Button("Save") { rename(preset) }
            Button("Cancel", role: .cancel) {}
        } message: { _ in
            Text("Logged sets keep the old name.")
        }
        .confirmationDialog(
            deleting.map { "Delete “\($0.name)”?" } ?? "",
            isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } }),
            titleVisibility: .visible,
            presenting: deleting
        ) { preset in
            Button("Delete Preset", role: .destructive) { delete(preset) }
                .accessibilityIdentifier("presetDelete")
            Button("Cancel", role: .cancel) {}
        } message: { _ in
            Text("Logged sets keep it.")
        }
    }

    // MARK: Header

    /// Edit (reorder handles) · "Presets" over the exercise · Done. While editing, the leading
    /// button ends editing and the trailing Done steps aside, so the sheet never shows two Dones.
    private var header: some View {
        let isEditing = editMode.isEditing
        return ExercisesSheetHeader(
            title: "Presets", subtitle: exercise.isDeleted ? nil : exercise.name, cancel: nil,
            trailing: .done { dismiss() })
            .opacity(isEditing ? 0 : 1)
            .overlay {
                if isEditing {
                    HStack {
                        Spacer()
                        GlassCapsuleButton("Done") { setEditing(false) }
                            .accessibilityIdentifier("presetsEndEdit")
                    }
                    .padding(.horizontal, look.space.margin)
                    .padding(.top, 6)
                }
            }
            .overlay(alignment: .topLeading) {
                if presets.count > 1 && !isEditing {
                    GlassCapsuleButton("Edit") { setEditing(true) }
                        .accessibilityIdentifier("presetsEdit")
                        .padding(.leading, look.space.margin)
                        .padding(.top, 16)
                }
            }
    }

    /// Reduce Motion: the handles appear without the list's animation (codex-review-08 #5).
    private func setEditing(_ on: Bool) {
        if reduceMotion { editMode = on ? .active : .inactive } else {
            withAnimation { editMode = on ? .active : .inactive }
        }
    }

    // MARK: Rows

    private func presetRow(_ preset: ExercisePreset, workouts: Int, best: SetValue?) -> some View {
        let ax = typeSize.isAccessibilitySize
        let usage = workouts == 0 ? "Not used yet" : "\(workouts) workout\(workouts == 1 ? "" : "s")"
        return Button {
            editText = preset.name
            editing = preset
        } label: {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(preset.name)
                        .font(look.exercisesRowTitle)
                        .foregroundStyle(look.textPrimary)
                    Text(usage)
                        .font(look.font.footnote)
                        .foregroundStyle(look.textSecondary)
                    if ax, let best {
                        ExercisesBestValue(value: best, loadType: exercise.loadType, userUnit: displayUnit)
                    }
                }
                Spacer(minLength: 8)
                if !ax, let best {
                    ExercisesBestValue(value: best, loadType: exercise.loadType, userUnit: displayUnit)
                }
                if !editMode.isEditing {
                    Image(systemName: "pencil")
                        .font(.system(.footnote, weight: .semibold))
                        .foregroundStyle(look.textTertiary)
                        .padding(.leading, 4)
                }
            }
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel([preset.name, usage,
                             best.map { "Best \(ExerciseValueText.spoken($0, loadType: exercise.loadType))" }]
            .compactMap { $0 }.joined(separator: ", "))
        .accessibilityHint("Renames the preset")
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier("preset.\(preset.name)")
    }

    /// Empty: one compact panel — the disc beside the title, the line on what "no presets" means
    /// under both at full width — so the add field and the suggestions stay in the short sheet.
    private var emptyPanel: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .center, spacing: 14) {
                IconDisc(symbol: "slider.horizontal.3", size: 40, context: .make)
                    .overlay { Circle().strokeBorder(look.dash, style: StrokeStyle(lineWidth: 1.5, dash: [4, 3])) }
                Text("No presets yet")
                    .font(look.font.tileTitle)
                    .foregroundStyle(look.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            Text("Without any, this exercise is logged as one thing.")
                .font(look.font.footnote)
                .foregroundStyle(look.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .lookSurface(.panel)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("noPresets")
    }

    private var addRow: some View {
        let ax = typeSize.isAccessibilitySize
        let layout = ax ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10)) : AnyLayout(HStackLayout(spacing: 10))
        let duplicate = ExercisePresets.isDuplicate(newName, among: existingNames)
        let canAdd = ExercisePresets.isValid(newName, existing: existingNames)
        return VStack(alignment: .leading, spacing: 10) {
            layout {
                TextField("New preset (e.g. Wide grip)", text: $newName,
                          prompt: Text("New preset (e.g. Wide grip)").foregroundStyle(look.textSecondary))
                    .font(look.font.body)
                    .foregroundStyle(look.textPrimary)
                    .tint(look.actionText)
                    .textInputAutocapitalization(.sentences)
                    .submitLabel(.done)
                    .onSubmit(add)
                    .padding(.horizontal, 14)
                    .frame(minHeight: 50)
                    .lookSurface(.field)
                    .exercisesFieldError(duplicate)
                    .accessibilityIdentifier("newPresetName")
                Button(action: add) {
                    ExercisesCommitFace(title: "Add", enabled: canAdd, minHeight: 50)
                }
                .buttonStyle(.lookPressable)
                .disabled(!canAdd)
                .animation(.easeOut(duration: 0.15), value: canAdd)
                .accessibilityIdentifier("addPreset")
            }
            if duplicate {
                ExercisesErrorLine(text: "\(ExercisePresets.cleanedName(newName)) is already a preset here.")
                    .transition(.opacity)
            } else if saveFailed {
                ExercisesErrorLine(text: "The preset couldn't be saved. Try again.")
                    .transition(.opacity)
                    .accessibilityIdentifier("presetSaveFailed")
            }
        }
        .animation(reduceMotion ? nil : .easeOut(duration: 0.2), value: duplicate)
    }

    /// The groups that fit, each under its title, then "More suggestions" for the rest.
    private func suggestionCloud(_ offers: PresetSuggestions.Result) -> some View {
        // Collapsed until tapped, also when nothing fits first (a crunch, or every fitting name already added):
        // opening every group by itself is the one-list-for-everything this replaced (codex-review-05 #3).
        let showMore = showingMore
        return VStack(alignment: .leading, spacing: 16) {
            ForEach(offers.primary, id: \.title) { offer in suggestionGroup(offer) }
            if !offers.more.isEmpty {
                if showMore {
                    ForEach(offers.more, id: \.title) { offer in suggestionGroup(offer) }
                } else {
                    Button {
                        if reduceMotion { showingMore = true } else { withAnimation(.easeOut(duration: 0.2)) { showingMore = true } }
                    } label: {
                        Label("More suggestions", systemImage: "chevron.down")
                            .font(look.font.subhead.weight(.semibold))
                            .foregroundStyle(look.actionText)
                            .frame(minHeight: 44)
                    }
                    .buttonStyle(.plain)
                    .padding(.leading, 4)
                    .accessibilityHint("Shows grips, attachments and the other kinds of preset")
                    .accessibilityIdentifier("presetSuggestionsMore")
                }
            }
        }
    }

    private func suggestionGroup(_ offer: PresetSuggestions.Offer) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(offer.title)
                .font(look.font.tileTitle)
                .foregroundStyle(look.textPrimary)
                // The row has no inset: the expanded face overhangs its leading edge and was clipped.
                .padding(.leading, 4)
                .accessibilityAddTraits(.isHeader)
            WrapLayout(spacing: 8, lineSpacing: 2) {
                ForEach(offer.names, id: \.self) { suggestion in
                    ExercisesSelectChip(suggestion, isSelected: false, action: { add(named: suggestion) }) {
                        Image(systemName: "plus").font(.system(.caption, weight: .bold))
                    }
                    .accessibilityIdentifier("presetSuggestion.\(suggestion)")
                }
            }
        }
    }

    // MARK: Editing

    private func add() { add(named: newName) }

    private func add(named name: String) {
        let added: ExercisePreset?
        do {
            added = try Self.insertPreset(named: name, into: exercise, in: modelContext)
        } catch {
            saveFailed = true
            return
        }
        guard let added else { return }
        saveFailed = false
        newName = ""
        addedTick += 1
        if let onAdd {
            onAdd(added)
            dismiss()
        }
    }

    /// Adds a preset named `name` to `exercise` and saves it. Nil when the name is empty or already there. A failed
    /// save removes this insert — and nothing else pending — and rethrows, so the field keeps the name for a retry, no
    /// success is signalled, no card is handed the preset, and a later unrelated save cannot write it after all
    /// (codex-review-05 #8, 05b #4).
    static func insertPreset(
        named name: String, into exercise: Exercise, in context: ModelContext,
        persist: (ModelContext) throws -> Void = { try $0.save() }
    ) throws -> ExercisePreset? {
        let current = (exercise.presets ?? []).filter(\.isLive)
        let cleaned = ExercisePresets.cleanedName(name)
        guard ExercisePresets.isValid(cleaned, existing: current.map(\.name)) else { return nil }
        let preset = ExercisePreset(
            name: cleaned, order: ExercisePresets.nextOrder(after: current.map(\.order)), exercise: exercise)
        context.insert(preset)
        do {
            try persist(context)
        } catch {
            preset.exercise = nil
            context.delete(preset)
            throw error
        }
        return preset
    }

    private func rename(_ preset: ExercisePreset) {
        let cleaned = ExercisePresets.cleanedName(editText)
        let others = presets.filter { $0.id != preset.id }.map(\.name)
        guard ExercisePresets.isValid(cleaned, existing: others) else { return }
        preset.name = cleaned
        save()
    }

    private func delete(_ preset: ExercisePreset) {
        modelContext.delete(preset)
        renumber()
    }

    private func move(from source: IndexSet, to destination: Int) {
        var ordered = presets
        ordered.move(fromOffsets: source, toOffset: destination)
        for (preset, order) in zip(ordered, ExercisePresets.renumbered(ordered.count)) {
            preset.order = order
        }
        save()
    }

    private func renumber() {
        for (preset, order) in zip(presets, ExercisePresets.renumbered(presets.count)) {
            preset.order = order
        }
        save()
    }

    private func save() {
        do {
            try modelContext.save()
        } catch {
            assertionFailure("Failed to save presets: \(error)")
        }
    }
}

private extension View {
    /// A list row that draws its own surface (the empty panel, the add field, the suggestions).
    func plainListRow() -> some View {
        listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
            .listRowInsets(EdgeInsets(top: 0, leading: 0, bottom: 0, trailing: 0))
    }
}
