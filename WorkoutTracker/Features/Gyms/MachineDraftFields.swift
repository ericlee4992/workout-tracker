import SwiftUI

/// Focus inside a machine's three answers: an exercise row (by its id) or Model.
enum MachineDraftField: Hashable {
    case exercise(UUID)
    case model
}

/// Scan unknown machine 01 (D96): the three answers of a new machine, shared by New Machine and the scan's result —
/// **Exercise** ("What you do on it"; + Another exercise), **Model** ("Who makes it — tells it apart"; required) and
/// **Category** (the equipment type; optional). An existing exercise's name is that exercise (D93, never a copy); a new
/// name says so and offers close names; several exercises sharing a name are each offered, never "the first".
struct MachineDraftFields: View {
    @Binding var draft: MachineDraft
    var exercises: [ExerciseNameOption]
    var focus: FocusState<MachineDraftField?>.Binding
    /// Accessibility identifiers' prefix: the scan's sheet sits over New Machine, so each screen has its own.
    var idPrefix = "machine"
    @Environment(\.look) private var look
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            exerciseSection
            modelSection
            categorySection
        }
    }

    // MARK: Exercise

    private var exerciseSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            label(draft.exercises.count > 1 ? "Exercises" : "Exercise", note: "What you do on it")
            ForEach(Array(draft.exercises.enumerated()), id: \.element.id) { index, row in
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 8) {
                        field(placeholder: index == 0 ? "e.g. Chest Press" : "Another exercise",
                              text: nameBinding(row.id), symbol: "figure.strengthtraining.traditional",
                              focus: .exercise(row.id), label: index == 0 ? "Exercise" : "Exercise \(index + 1)",
                              identifier: "\(idPrefix)Exercise.\(index)")
                        if index > 0 {
                            Button { remove(row.id) } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .font(.system(.title3, weight: .semibold))
                                    .foregroundStyle(look.textTertiary)
                                    .frame(minWidth: 44, minHeight: 44)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Remove exercise \(index + 1)")
                            .accessibilityIdentifier("\(idPrefix)RemoveExercise.\(index)")
                        }
                    }
                    status(for: row, index: index)
                }
            }
            if draft.canAddExercise {
                Chip("Another exercise", symbol: "plus") { addRow() }
                    .accessibilityIdentifier("\(idPrefix)AnotherExercise")
            }
        }
    }

    @ViewBuilder private func status(for row: MachineDraft.ExerciseRow, index: Int) -> some View {
        switch MachineDraft.match(row, among: exercises) {
        case .empty:
            EmptyView()
        case .existing(let id):
            let exercise = exercises.first { $0.id == id }
            statusLine(symbol: "checkmark.circle.fill",
                       text: "Your exercise “\(exercise?.name ?? row.name)”" + (exercise?.muscleGroup.map { " · \($0)" } ?? ""))
                .accessibilityIdentifier("\(idPrefix)ExerciseStatus.\(index)")
        case .several(let ids):
            statusLine(symbol: "exclamationmark.circle", text: "More than one exercise is called “\(row.name)”. Choose one:")
                .accessibilityIdentifier("\(idPrefix)ExerciseStatus.\(index)")
            chips(ids.compactMap { id in exercises.first { $0.id == id } }, row: row, showsDetail: true)
        case .new:
            statusLine(symbol: "plus.circle", text: "New exercise")
                .accessibilityIdentifier("\(idPrefix)ExerciseStatus.\(index)")
            chips(MachineDraft.closeNames(to: row, among: exercises), row: row, showsDetail: false)
        }
    }

    private func chips(_ options: [ExerciseNameOption], row: MachineDraft.ExerciseRow, showsDetail: Bool) -> some View {
        WrapLayout(spacing: 8, lineSpacing: 8) {
            ForEach(options, id: \.id) { option in
                let title = showsDetail ? option.name + (option.muscleGroup.map { " · \($0)" } ?? "") : option.name
                Chip(title, symbol: "arrow.turn.down.right", wrapsTitle: true) { pick(option, for: row.id) }
                    .accessibilityLabel("Use \(title)")
                    .accessibilityIdentifier("\(idPrefix)UseExercise.\(option.name)")
            }
        }
    }

    // MARK: Model

    private var modelSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            label("Model", note: "Who makes it — tells it apart")
            field(placeholder: "e.g. Hammer Strength, Nautilus, Panatta", text: $draft.model,
                  symbol: LookIcon.machine, focus: .model, label: "Model", identifier: "\(idPrefix)Model")
            if let exercise = draft.filledRows.first?.name.trimmingCharacters(in: .whitespacesAndNewlines),
               !draft.trimmedModel.isEmpty {
                statusLine(symbol: "rectangle.stack", text: "In your workout: \(exercise), on \(draft.trimmedModel)")
                    .accessibilityIdentifier("\(idPrefix)SavedAs")
            }
        }
    }

    // MARK: Category

    private var categorySection: some View {
        VStack(alignment: .leading, spacing: 10) {
            label("Category", note: "Optional")
            WrapLayout(spacing: 8, lineSpacing: 8) {
                ForEach(EquipmentCategory.allCases) { type in
                    TypeChip(title: type.label, category: type, isSelected: draft.equipmentType == type) {
                        withAnimation(reduceMotion ? nil : .snappy(duration: 0.2)) {
                            draft.equipmentType = draft.equipmentType == type ? nil : type
                        }
                    }
                    .accessibilityIdentifier("\(idPrefix)Category.\(type.rawValue)")
                }
            }
            .accessibilityElement(children: .contain)
            .sensoryFeedback(.selection, trigger: draft.equipmentType)
        }
    }

    // MARK: Pieces

    private func label(_ title: String, note: String) -> some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 2))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 8))
        return layout {
            Text(title)
                .font(look.font.sectionTitle)
                .foregroundStyle(look.textPrimary)
                .accessibilityAddTraits(.isHeader)
            Text(note)
                .font(look.font.footnote)
                .foregroundStyle(look.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.leading, 4)
    }

    private func field(placeholder: String, text: Binding<String>, symbol: String, focus field: MachineDraftField,
                       label: String, identifier: String) -> some View {
        HStack(spacing: 12) {
            LookIcon(symbol, style: .body).foregroundStyle(look.textSecondary).accessibilityHidden(true)
            TextField(placeholder, text: text, axis: .vertical)
                .font(look.font.title3)
                .foregroundStyle(look.textPrimary)
                .textInputAutocapitalization(.words)
                .autocorrectionDisabled()
                .focused(focus, equals: field)
                .accessibilityLabel(label)
                .accessibilityIdentifier(identifier)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .frame(minHeight: 54)
        .lookSurface(.field)
        .overlay {
            RoundedRectangle(cornerRadius: look.radius.field, style: .continuous)
                .strokeBorder(look.selection, lineWidth: 2)
                .opacity(focus.wrappedValue == field ? 1 : 0)
        }
        .animation(.easeOut(duration: 0.15), value: focus.wrappedValue)
    }

    private func statusLine(symbol: String, text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Image(systemName: symbol).font(.system(.footnote, weight: .bold)).accessibilityHidden(true)
            Text(text).font(.system(.footnote, weight: .semibold)).fixedSize(horizontal: false, vertical: true)
        }
        .foregroundStyle(look.textSecondary)
        .padding(.leading, 4)
        .accessibilityElement(children: .combine)
    }

    // MARK: Editing

    private func nameBinding(_ id: UUID) -> Binding<String> {
        Binding(get: { draft.exercises.first { $0.id == id }?.name ?? "" },
                set: { value in
                    guard let index = draft.exercises.firstIndex(where: { $0.id == id }) else { return }
                    draft.exercises[index].name = value
                })
    }

    private func pick(_ option: ExerciseNameOption, for rowID: UUID) {
        guard let index = draft.exercises.firstIndex(where: { $0.id == rowID }) else { return }
        draft.exercises[index].name = option.name
        draft.exercises[index].chosenID = option.id
    }

    private func addRow() {
        guard draft.canAddExercise else { return }
        let row = MachineDraft.ExerciseRow()
        draft.exercises.append(row)
        focus.wrappedValue = .exercise(row.id)
    }

    private func remove(_ id: UUID) {
        draft.exercises.removeAll { $0.id == id }
        if draft.exercises.isEmpty { draft.exercises = [MachineDraft.ExerciseRow()] }
    }
}
