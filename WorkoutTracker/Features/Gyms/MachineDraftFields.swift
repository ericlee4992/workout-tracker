import SwiftUI

/// Focus inside a machine's three answers: an exercise row (by its id) or Model.
enum MachineDraftField: Hashable {
    case exercise(UUID)
    case model
}

/// Scan unknown machine 01 (D96): the three answers of a new machine, shared by New Machine and the scan's result —
/// **Exercise** (+ another, at most six), **Model** (required) and **Category** (the equipment type; optional). An
/// existing exercise's name is that exercise (D93, never a copy); a new name says so and offers close names; several
/// exercises sharing a name are each offered, never "the first".
///
/// Machine updates 03 (D101, the user's drawing of 2026-12-20): plain rows in grouped cards, 15 pt rows and 13 pt
/// labels, the category as five buttons in one row. Two arrangements:
/// - `.scan` (the scan's result): an Exercises card — one line per exercise, its body part (or "New exercise") and ✕,
///   then Add exercise — and a Machine card with Model and Category.
/// - `.form` (New Machine's "Or type it in"): one card — Exercise, Another exercise, Model, Category and, when given,
///   Unit.
struct MachineDraftFields: View {
    enum Arrangement { case scan, form }

    @Binding var draft: MachineDraft
    var exercises: [ExerciseNameOption]
    var focus: FocusState<MachineDraftField?>.Binding
    /// Accessibility identifiers' prefix: the scan's sheet sits over New Machine, so each screen has its own.
    var idPrefix = "machine"
    var arrangement: Arrangement = .form
    /// New Machine's default unit: its row ends the form's card. Nil: no Unit row.
    var unit: Binding<WeightUnit?>?
    @Environment(\.look) private var look
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .subheadline) private var scaledRowHeight: CGFloat = 44
    /// At least 44 pt at every text size: the scaled height alone shrinks below it at the small sizes (codex-review-03 #3).
    private var rowHeight: CGFloat { max(44, scaledRowHeight) }

    private var stacks: Bool { typeSize.isAccessibilitySize }

    var body: some View {
        switch arrangement {
        case .scan:
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 6) {
                    sectionLabel(draft.exercises.count > 1 ? "Exercises" : "Exercise",
                                 count: draft.filledRows.count > 1 ? draft.filledRows.count : nil)
                    card {
                        exerciseRows
                        divider
                        addRow(title: "Add exercise", identifier: "\(idPrefix)AnotherExercise")
                    }
                }
                VStack(alignment: .leading, spacing: 6) {
                    sectionLabel("Machine")
                    card {
                        modelRow
                        divider
                        categoryRow
                    }
                }
            }
        case .form:
            card {
                exerciseRows
                divider
                addRow(title: "Another exercise", identifier: "\(idPrefix)AnotherExercise")
                divider
                modelRow
                divider
                categoryRow
                if let unit {
                    divider
                    unitRow(unit)
                }
            }
        }
    }

    // MARK: Exercise

    @ViewBuilder private var exerciseRows: some View {
        ForEach(Array(draft.exercises.enumerated()), id: \.element.id) { index, row in
            if index > 0 { divider }
            VStack(alignment: .leading, spacing: 8) {
                switch arrangement {
                case .scan: scanExerciseLine(row, index: index)
                case .form: formExerciseLine(row, index: index)
                }
                offers(for: row)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 4)
            .frame(minHeight: rowHeight, alignment: .leading)
        }
    }

    /// The scan's line: the name, what it is (its body part, or that it is new) and ✕.
    @ViewBuilder private func scanExerciseLine(_ row: MachineDraft.ExerciseRow, index: Int) -> some View {
        let field = nameField(row, index: index, placeholder: index == 0 ? "What you do on it" : "Another exercise",
                              alignment: .leading)
        if stacks {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 4) {
                    field
                    removeButton(row, index: index)
                }
                tag(for: row, index: index)
            }
        } else {
            HStack(spacing: 8) {
                field
                tag(for: row, index: index)
                removeButton(row, index: index)
            }
        }
    }

    /// New Machine's line: "Exercise" and the typed name; what the name is goes on a line under it.
    @ViewBuilder private func formExerciseLine(_ row: MachineDraft.ExerciseRow, index: Int) -> some View {
        let field = nameField(row, index: index, placeholder: index == 0 ? "Chest Press" : "Another",
                              alignment: stacks ? .leading : .trailing)
        VStack(alignment: .leading, spacing: 2) {
            if stacks {
                rowTitle("Exercise")
                HStack(spacing: 4) {
                    field
                    removeButton(row, index: index)
                }
            } else {
                HStack(spacing: 8) {
                    rowTitle("Exercise")
                    field
                    removeButton(row, index: index)
                }
            }
            formStatus(for: row, index: index)
        }
    }

    /// New Machine says only what needs a choice: a new name, or a name several exercises share. An existing name
    /// needs nothing (the drawing's filled row); it is used as it is.
    @ViewBuilder private func formStatus(for row: MachineDraft.ExerciseRow, index: Int) -> some View {
        let text: String? = switch MachineDraft.match(row, among: exercises) {
        case .empty, .existing: nil
        case .several(let ids): "\(ids.count) exercises are called “\(row.name.trimmingCharacters(in: .whitespacesAndNewlines))” — choose one"
        case .new: "New exercise"
        }
        if let text {
            Text(text)
                .font(look.font.footnote)
                .foregroundStyle(look.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityIdentifier("\(idPrefix)ExerciseStatus.\(index)")
        }
    }

    private func nameField(_ row: MachineDraft.ExerciseRow, index: Int, placeholder: String,
                           alignment: TextAlignment) -> some View {
        TextField(placeholder, text: nameBinding(row.id), axis: .vertical)
            .font(look.font.subhead)
            .foregroundStyle(look.textPrimary)
            .multilineTextAlignment(alignment)
            .textInputAutocapitalization(.words)
            .autocorrectionDisabled()
            .focused(focus, equals: .exercise(row.id))
            .accessibilityLabel(index == 0 ? "Exercise" : "Exercise \(index + 1)")
            .accessibilityIdentifier("\(idPrefix)Exercise.\(index)")
            .frame(maxWidth: .infinity, alignment: alignment == .trailing ? .trailing : .leading)
            .padding(.vertical, 8)
    }

    /// What the typed name is, read from the exact match of the text as it is now — never a first match or an older
    /// choice (D23): the existing exercise's body part, "New exercise", or that several share the name.
    @ViewBuilder private func tag(for row: MachineDraft.ExerciseRow, index: Int) -> some View {
        let text: String? = switch MachineDraft.match(row, among: exercises) {
        case .empty: nil
        case .existing:
            MachineDraft.matchedOption(row, among: exercises).flatMap { $0.muscleGroup?.isEmpty == false ? $0.muscleGroup : nil }
        case .several: "Choose one"
        case .new: "New exercise"
        }
        if let text {
            Text(text)
                .font(look.font.footnote)
                .foregroundStyle(look.textSecondary)
                .lineLimit(stacks ? nil : 1)
                .fixedSize(horizontal: !stacks, vertical: stacks)
                .accessibilityIdentifier("\(idPrefix)ExerciseStatus.\(index)")
        }
    }

    /// ✕ on every filled line (the drawing's), and on any extra line; the only line, emptied, has none.
    @ViewBuilder private func removeButton(_ row: MachineDraft.ExerciseRow, index: Int) -> some View {
        let filled = !row.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        let shows = switch arrangement {
        case .scan: filled || draft.exercises.count > 1
        case .form: index > 0
        }
        if shows {
            Button { remove(row.id) } label: {
                Image(systemName: "xmark")
                    .font(.system(.caption, weight: .semibold))
                    .foregroundStyle(look.textTertiary)
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .padding(.trailing, -12)
            .accessibilityLabel(index == 0 && draft.exercises.count == 1 ? "Remove exercise" : "Remove exercise \(index + 1)")
            .accessibilityIdentifier("\(idPrefix)RemoveExercise.\(index)")
        }
    }

    /// Under a new name, close names to use instead; under a name several exercises share, each of them.
    @ViewBuilder private func offers(for row: MachineDraft.ExerciseRow) -> some View {
        switch MachineDraft.match(row, among: exercises) {
        case .empty, .existing:
            EmptyView()
        case .several(let ids):
            // Each exercise by its id and this name (an id two options share shows its own row's body part).
            let key = ExerciseNames.comparable(row.name.trimmingCharacters(in: .whitespacesAndNewlines))
            chips(ids.compactMap { id in
                exercises.filter { $0.id == id && ExerciseNames.comparable($0.name) == key }
                    .min { ($0.name, $0.id.uuidString) < ($1.name, $1.id.uuidString) }
            }, row: row, showsDetail: true)
                .padding(.bottom, 8)
        case .new:
            let close = MachineDraft.closeNames(to: row, among: exercises)
            if !close.isEmpty {
                chips(close, row: row, showsDetail: false)
                    .padding(.bottom, 8)
            }
        }
    }

    private func chips(_ options: [ExerciseNameOption], row: MachineDraft.ExerciseRow, showsDetail: Bool) -> some View {
        WrapLayout(spacing: 8, lineSpacing: 4) {
            ForEach(options, id: \.id) { option in
                let title = showsDetail ? option.name + (option.muscleGroup.map { " · \($0)" } ?? "") : option.name
                Chip(title, symbol: "arrow.turn.down.right", wrapsTitle: true) { pick(option, for: row.id) }
                    .accessibilityLabel("Use \(title)")
                    .accessibilityIdentifier("\(idPrefix)UseExercise.\(option.name)")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// Add exercise; at the limit it stays in its place, dimmed, and says how many a machine takes.
    private func addRow(title: String, identifier: String) -> some View {
        let full = !draft.canAddExercise
        return Button { addRow() } label: {
            HStack(spacing: 10) {
                Image(systemName: "plus")
                    .font(.system(.subheadline, weight: .semibold))
                    .accessibilityHidden(true)
                Text(title)
                    .font(.system(.subheadline, weight: .semibold))
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                if full {
                    Text("Up to \(draft.exerciseCapacity)")
                        .font(look.font.footnote)
                        .accessibilityLabel("A machine takes up to \(draft.exerciseCapacity) exercises")
                }
            }
            .foregroundStyle(full ? look.textTertiary : look.textPrimary)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, minHeight: rowHeight, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(full)
        .accessibilityIdentifier(identifier)
    }

    // MARK: Model

    @ViewBuilder private var modelRow: some View {
        let field = TextField("Hammer Strength", text: $draft.model, axis: .vertical)
            .font(look.font.subhead)
            .foregroundStyle(look.textPrimary)
            .multilineTextAlignment(stacks ? .leading : .trailing)
            .textInputAutocapitalization(.words)
            .autocorrectionDisabled()
            .focused(focus, equals: .model)
            .accessibilityLabel("Model")
            .accessibilityIdentifier("\(idPrefix)Model")
            .frame(maxWidth: .infinity, alignment: stacks ? .leading : .trailing)
        Group {
            if stacks {
                VStack(alignment: .leading, spacing: 2) {
                    rowTitle("Model")
                    field
                }
            } else {
                HStack(alignment: .center, spacing: 12) {
                    rowTitle("Model")
                    field
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .frame(minHeight: rowHeight, alignment: .leading)
    }

    // MARK: Category

    private var categoryRow: some View {
        VStack(alignment: .leading, spacing: 10) {
            rowTitle("Category", spoken: true)
            CategoryButtonsLayout(spacing: 6) {
                ForEach(EquipmentCategory.allCases) { type in
                    CategoryButton(category: type, isSelected: draft.equipmentType == type) {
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
        .padding(.horizontal, 16)
        .padding(.top, 12)
        .padding(.bottom, 14)
    }

    // MARK: Unit

    private func unitRow(_ unit: Binding<WeightUnit?>) -> some View {
        let layout = stacks
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 2))
            : AnyLayout(HStackLayout(spacing: 12))
        return layout {
            rowTitle("Unit")
            if !stacks { Spacer(minLength: 0) }
            Picker("Default unit", selection: unit) {
                Text("Gym default").tag(WeightUnit?.none)
                ForEach(WeightUnit.allCases) { unit in Text(unit.rawValue).tag(WeightUnit?.some(unit)) }
            }
            .labelsHidden()
            .tint(look.textSecondary)
            .accessibilityIdentifier("machineUnitPicker")
        }
        .padding(.leading, 16)
        .padding(.trailing, 4)
        .padding(.vertical, 2)
        .frame(minHeight: rowHeight, alignment: .leading)
    }

    // MARK: Pieces

    private func card<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 0) { content() }
            .frame(maxWidth: .infinity, alignment: .leading)
            .lookSurface(.panel)
    }

    private var divider: some View { LookDivider().padding(.leading, 16) }

    private func sectionLabel(_ title: String, count: Int? = nil) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(.system(.footnote, weight: .semibold))
                .foregroundStyle(look.textSecondary)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 8)
            if let count {
                Text("\(count)")
                    .font(.system(.footnote, weight: .semibold).monospacedDigit())
                    .foregroundStyle(look.textSecondary)
                    .accessibilityLabel("\(count) exercises")
            }
        }
        .padding(.horizontal, 8)
    }

    /// A row's name. Hidden from VoiceOver where its field already carries it as its label; Category, whose buttons
    /// carry only their own names, is read as a header.
    @ViewBuilder private func rowTitle(_ title: String, spoken: Bool = false) -> some View {
        let text = Text(title)
            .font(look.font.subhead)
            .foregroundStyle(look.textPrimary)
            .fixedSize(horizontal: !stacks, vertical: true)
        if spoken { text.accessibilityAddTraits(.isHeader) } else { text.accessibilityHidden(true) }
    }

    // MARK: Editing

    private func nameBinding(_ id: UUID) -> Binding<String> {
        Binding(get: { draft.exercises.first { $0.id == id }?.name ?? "" },
                set: { value in draft.rename(row: id, to: value) })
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

// MARK: - Category buttons

extension EquipmentCategory {
    /// The category button's word (D101): the full `label` stays for VoiceOver and on the machine's own page.
    var shortLabel: String {
        switch self {
        case .selectorized: "Pin stack"
        case .plateLoaded: "Plates"
        case .cable: "Cable"
        case .rackOrSmith: "Rack"
        case .bodyweight: "Bodyweight"
        }
    }
}

/// One category: its glyph over its short word, picked in place (black when picked). VoiceOver reads the full name.
struct CategoryButton: View {
    var category: EquipmentCategory
    var isSelected: Bool
    var action: () -> Void
    @Environment(\.look) private var look
    @ScaledMetric(relativeTo: .caption) private var glyph: CGFloat = 17
    @ScaledMetric(relativeTo: .caption) private var height: CGFloat = 54

    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                EquipmentGlyph(category: category, side: glyph)
                Text(category.shortLabel)
                    .font(.system(.caption, weight: .semibold))
                    .lineLimit(1)
                    .fixedSize()
            }
            .foregroundStyle(isSelected ? look.onAction : look.textPrimary)
            .padding(.horizontal, 6)
            .frame(maxWidth: .infinity, minHeight: max(height, 44))
            .background(isSelected ? look.action : look.surfaceRaised,
                        in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(.lookPressable)
        .accessibilityLabel(category.label)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityHint(isSelected ? "Clears the category" : "")
    }
}

/// The five category buttons in one row when they fit, sharing the spare width; otherwise they wrap (large text).
struct CategoryButtonsLayout: Layout {
    var spacing: CGFloat = 6

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? .infinity
        return arrange(subviews, in: width).size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let arrangement = arrange(subviews, in: bounds.width)
        for (index, frame) in arrangement.frames.enumerated() {
            subviews[index].place(at: CGPoint(x: bounds.minX + frame.minX, y: bounds.minY + frame.minY),
                                  proposal: ProposedViewSize(frame.size))
        }
    }

    /// Widths summing to `space`: every width below a common level is raised to it, the wider ones are kept.
    static func levelled(_ widths: [CGFloat], to space: CGFloat) -> [CGFloat] {
        guard !widths.isEmpty else { return [] }
        var rest = space
        var count = CGFloat(widths.count)
        var level = space / count
        for w in widths.sorted(by: >) {
            guard w > level else { break }
            // This one is wider than the level: it keeps its width, the others share what is left.
            rest -= w
            count -= 1
            level = count > 0 ? rest / count : 0
        }
        return widths.map { max($0, level) }
    }

    private func arrange(_ subviews: Subviews, in width: CGFloat) -> (size: CGSize, frames: [CGRect]) {
        let ideals = subviews.map { $0.sizeThatFits(.unspecified) }
        guard !ideals.isEmpty else { return (.zero, []) }
        let total = ideals.reduce(0) { $0 + $1.width } + spacing * CGFloat(ideals.count - 1)
        let height = ideals.map(\.height).max() ?? 0
        if total <= width || !width.isFinite {
            // One row: the narrow buttons grow to one shared width, a wider one keeps its own (the drawing's row).
            let widths = width.isFinite ? Self.levelled(ideals.map(\.width), to: width - spacing * CGFloat(ideals.count - 1))
                                        : ideals.map(\.width)
            var x: CGFloat = 0
            let frames = widths.map { w -> CGRect in
                let frame = CGRect(x: x, y: 0, width: w, height: height)
                x += w + spacing
                return frame
            }
            return (CGSize(width: width.isFinite ? width : total, height: height), frames)
        }
        // Wrap: as many per line as fit, each line sharing its spare width.
        var lines: [[Int]] = [[]]
        var lineWidth: CGFloat = 0
        for (index, ideal) in ideals.enumerated() {
            let needed = lines[lines.count - 1].isEmpty ? ideal.width : lineWidth + spacing + ideal.width
            if needed > width, !lines[lines.count - 1].isEmpty {
                lines.append([index])
                lineWidth = ideal.width
            } else {
                lines[lines.count - 1].append(index)
                lineWidth = needed
            }
        }
        var frames = Array(repeating: CGRect.zero, count: ideals.count)
        var y: CGFloat = 0
        for line in lines {
            let used = line.reduce(0) { $0 + ideals[$1].width } + spacing * CGFloat(line.count - 1)
            let extra = max(0, (width - used) / CGFloat(line.count))
            let lineHeight = line.map { ideals[$0].height }.max() ?? 0
            var x: CGFloat = 0
            for index in line {
                let w = min(width, ideals[index].width + extra)
                frames[index] = CGRect(x: x, y: y, width: w, height: lineHeight)
                x += w + spacing
            }
            y += lineHeight + spacing
        }
        return (CGSize(width: width, height: max(0, y - spacing)), frames)
    }
}
