import SwiftUI
import UIKit

// PROTOTYPE (scan-unknown-machine 01) — throwaway; the real build removes this file and every hook marked
// "PROTOTYPE (scan-unknown-machine 01)". Nothing here saves: the button shows what the build would save.
//
// Launch: -uiTestReset -uiTestDesignSample -uiTestDesignGyms -uiTestDesignLiveEmpty -uiTestTerra
//         -uiTestTerraUncertain (nothing read) or no outcome flag (the AI's guess "Chest press")
//         -unknownMachinePrototype
// then Add Exercise → Machines → Add Machine… → Scan Machine → shutter. The "Prototype" capsule switches variants.

enum UnknownMachinePrototype {
    static var isEnabled: Bool { WorkoutTrackerStore.fixtureIsEnabled("-unknownMachinePrototype") }

    enum Category: String, CaseIterable { case equipmentType = "Equipment type", bodyArea = "Body area" }
    enum Count: String, CaseIterable { case one = "One exercise", several = "Several exercises" }
    enum Maker: String, CaseIterable { case hidden = "No maker fields", optional = "Maker & model (optional)" }
}

struct UnknownMachinePrototypeView: View {
    var photo: UIImage?
    var exercises: [Exercise]
    /// The AI's guess, when it made one (the generic answer): a name and its proposed exercises.
    var aiLabel: String
    var aiExerciseIDs: [UUID]
    var gymName: String?
    var onCancel: () -> Void
    var onRetake: () -> Void
    /// Round 4 (the user: "Keep the current form … Keep Scan Machine on top, but also make field for entering exercise
    /// and model. and the unit as now."): non-nil = the New Machine form, its Scan Machine row on top.
    var onScan: (() -> Void)? = nil
    @State private var unit: WeightUnit?
    @Environment(\.look) private var look
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var category = UnknownMachinePrototype.Category.equipmentType
    @State private var count = UnknownMachinePrototype.Count.one
    @State private var maker = UnknownMachinePrototype.Maker.hidden

    @State private var exerciseNames: [String] = [""]
    @State private var machineName = ""
    @State private var machineNameEdited = false
    @State private var equipmentType: EquipmentCategory?
    @State private var bodyArea: String?
    @State private var manufacturer = ""
    @State private var modelName = ""
    @State private var loaded = false
    @State private var summary: String?
    @FocusState private var focus: Field?

    enum Field: Hashable { case exercise(Int), machine, manufacturer, model }

    var body: some View {
        VStack(spacing: 0) {
            ScanTopBar(title: isForm ? "New Machine" : "Scan Machine", onCancel: onCancel) { switcher }
            ScanPagedScroll {
                VStack(alignment: .leading, spacing: 24) {
                    ScanInlineTitle(title: isForm ? "New Machine" : "Scan Machine")
                    if isForm { scanRow } else { hero }
                    exerciseSection
                    machineSection
                    categorySection
                    if maker == .optional { makerSection }
                    if isForm { unitRow }
                    if typeSize.isAccessibilitySize && !isForm { retake }
                }
                .padding(.horizontal, look.space.margin)
                .padding(.top, 6)
                .padding(.bottom, 24)
            } bar: {
                ScanBottomBar {
                    ScanPrimaryButton(isForm ? "Add and Log" : "Add Machine", symbol: "plus", enabled: canAdd) { summary = savedSummary }
                        .accessibilityIdentifier("protoAdd")
                    if !typeSize.isAccessibilitySize && focus == nil && !isForm { retake }
                }
            }
        }
        .onAppear(perform: load)
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                if isForm {
                    Spacer()
                    Button("Done") { focus = nil }.accessibilityIdentifier("dismissEquipmentKeyboard")
                }
            }
        }
        .alert("Prototype — nothing saved", isPresented: Binding(get: { summary != nil }, set: { if !$0 { summary = nil } })) {
            Button("OK") { summary = nil }
        } message: {
            Text(summary ?? "")
        }
    }

    // MARK: Switcher

    private var switcher: some View {
        Menu {
            Picker("Category", selection: $category) {
                ForEach(UnknownMachinePrototype.Category.allCases, id: \.self) { Text($0.rawValue) }
            }
            Picker("Exercises", selection: $count) {
                ForEach(UnknownMachinePrototype.Count.allCases, id: \.self) { Text($0.rawValue) }
            }
            Picker("Maker", selection: $maker) {
                ForEach(UnknownMachinePrototype.Maker.allCases, id: \.self) { Text($0.rawValue) }
            }
        } label: {
            Text("Prototype")
                .font(.system(.footnote, weight: .bold))
                .foregroundStyle(look.textPrimary)
                .padding(.horizontal, 12)
                .frame(minHeight: 36)
                .overlay { Capsule().strokeBorder(look.dash, style: StrokeStyle(lineWidth: 1.5, dash: [5, 4])) }
        }
        .accessibilityIdentifier("protoSwitcher")
        .onChange(of: count) { _, new in
            if new == .one { exerciseNames = [exerciseNames.first ?? ""] }
        }
    }

    private var isForm: Bool { onScan != nil }

    // MARK: Form pieces (round 4)

    private var scanRow: some View {
        Button { onScan?() } label: {
            HStack(spacing: 14) {
                Image(systemName: "camera.viewfinder")
                    .font(.system(.title2, weight: .semibold))
                    .foregroundStyle(look.textPrimary)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 3) {
                    Text("Scan Machine")
                        .font(look.font.cardTitle)
                        .foregroundStyle(look.textPrimary)
                    Text("Take a photo — it fills this in. Or type it below.")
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
        HStack {
            Text("Default unit").font(look.font.body).foregroundStyle(look.textPrimary)
            Spacer()
            Picker("Default unit", selection: $unit) {
                Text("Gym default").tag(WeightUnit?.none)
                ForEach(WeightUnit.allCases) { unit in Text(unit.rawValue).tag(WeightUnit?.some(unit)) }
            }
            .labelsHidden()
        }
        .padding(.horizontal, 16)
        .frame(minHeight: 54)
        .lookSurface(.field)
    }

    // MARK: Hero

    private var hero: some View {
        HStack(alignment: .center, spacing: 14) {
            ScanPhotoTile(image: photo, cornerRadius: look.radius.field)
                .frame(width: typeSize.isAccessibilitySize ? 72 : 84, height: typeSize.isAccessibilitySize ? 72 : 84)
            VStack(alignment: .leading, spacing: 4) {
                Text("Not identified")
                    .font(look.font.navTitle)
                    .foregroundStyle(look.textPrimary)
                Text("Name it here — it’s saved as \(gymName ?? "this gym")’s machine.")
                    .font(look.font.subhead)
                    .foregroundStyle(look.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(look.space.panelPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .lookSurface(.panel)
        .accessibilityElement(children: .combine)
    }

    // MARK: Exercise

    private var exerciseSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            label(count == .one ? "Exercise" : "Exercises", note: "What you do on it")
            ForEach(exerciseNames.indices, id: \.self) { index in
                VStack(alignment: .leading, spacing: 6) {
                    field(placeholder: index == 0 ? "e.g. Chest Press" : "Another exercise",
                          text: exerciseBinding(index), symbol: "figure.strengthtraining.traditional",
                          focus: .exercise(index), label: "Exercise name", id: "protoExercise.\(index)")
                    exerciseStatus(index)
                }
            }
            if count == .several {
                Chip("Another exercise", symbol: "plus") {
                    exerciseNames.append("")
                    focus = .exercise(exerciseNames.count - 1)
                }
                .accessibilityIdentifier("protoAnotherExercise")
            }
        }
    }

    /// D93's rule shown live: an existing name is that exercise (never a second one); otherwise a new exercise, with
    /// close names offered.
    @ViewBuilder private func exerciseStatus(_ index: Int) -> some View {
        let typed = exerciseNames[index]
        let key = ExerciseNames.comparable(typed)
        if !key.isEmpty {
            let exact = exercises.filter { ExerciseNames.comparable($0.name) == key }
            if let match = exact.first {
                statusLine(symbol: "checkmark.circle.fill", text: "Your exercise “\(match.name)”" + (match.muscleGroup.map { " · \($0)" } ?? ""))
            } else {
                statusLine(symbol: "plus.circle", text: "New exercise")
                let close = exercises.filter { $0.name.localizedStandardContains(typed.trimmingCharacters(in: .whitespaces)) }.prefix(3)
                if !close.isEmpty {
                    WrapLayout(spacing: 8, lineSpacing: 8) {
                        ForEach(Array(close)) { exercise in
                            Chip(exercise.name, symbol: "arrow.turn.down.right") {
                                exerciseNames[index] = exercise.name
                                follow()
                            }
                        }
                    }
                }
            }
        }
    }

    private func statusLine(symbol: String, text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Image(systemName: symbol).font(.system(.footnote, weight: .bold)).accessibilityHidden(true)
            Text(text).font(.system(.footnote, weight: .semibold)).fixedSize(horizontal: false, vertical: true)
        }
        .foregroundStyle(look.textSecondary)
        .padding(.leading, 4)
    }

    private func exerciseBinding(_ index: Int) -> Binding<String> {
        Binding(get: { exerciseNames.indices.contains(index) ? exerciseNames[index] : "" },
                set: { exerciseNames[index] = $0; if index == 0 { follow() } })
    }

    // MARK: Machine

    private var machineSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            label("Model", note: "Who makes it — tells it apart")
            field(placeholder: "e.g. Hammer Strength, Nautilus, Panatta",
                  text: $machineName, symbol: LookIcon.machine, focus: .machine,
                  label: "Model", id: "protoMachine")
            if let exercise = filledExercises.first, let model = savedName {
                statusLine(symbol: "rectangle.stack", text: "In your workout: \(exercise), on \(model)")
                    .accessibilityIdentifier("protoSavedAs")
            }
        }
    }

    /// Round 3 (the user: "doesn't the model name appear below the exercise name?"): the machine's name is the model
    /// alone — the workout card already shows the exercise above it. Required.
    private var savedName: String? {
        let model = machineName.trimmingCharacters(in: .whitespacesAndNewlines)
        return model.isEmpty ? nil : model
    }

    // MARK: Category

    private var categorySection: some View {
        VStack(alignment: .leading, spacing: 10) {
            label("Category", note: category == .equipmentType ? "The kind of machine" : "What it trains")
            WrapLayout(spacing: 8, lineSpacing: 8) {
                switch category {
                case .equipmentType:
                    ForEach(EquipmentCategory.allCases) { type in
                        TypeChip(title: type.label, category: type, isSelected: equipmentType == type) {
                            withAnimation(reduceMotion ? nil : .snappy(duration: 0.2)) {
                                equipmentType = equipmentType == type ? nil : type
                            }
                        }
                    }
                case .bodyArea:
                    ForEach(BodyArea.order, id: \.self) { area in
                        ExercisesSelectChip(area, isSelected: bodyArea == area, action: {
                            bodyArea = bodyArea == area ? nil : area
                        }) {
                            if let family = MuscleFamily(muscleGroup: area) {
                                ExercisesFamilyMark(family: family).scaleEffect(0.8)
                            }
                        }
                    }
                }
            }
            .accessibilityElement(children: .contain)
        }
    }

    // MARK: Maker (optional variant)

    private var makerSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            label("Maker and model", note: "Optional")
            VStack(spacing: 0) {
                TextField("Manufacturer", text: $manufacturer)
                    .focused($focus, equals: .manufacturer)
                    .padding(.horizontal, 14).frame(minHeight: 48)
                LookDivider().padding(.leading, 14)
                TextField("Model", text: $modelName)
                    .focused($focus, equals: .model)
                    .padding(.horizontal, 14).frame(minHeight: 48)
            }
            .font(look.font.body)
            .lookSurface(.field)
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
        }
        .padding(.leading, 4)
    }

    private func field(placeholder: String, text: Binding<String>, symbol: String, focus field: Field,
                       label: String, id: String) -> some View {
        HStack(spacing: 12) {
            LookIcon(symbol, style: .body).foregroundStyle(look.textSecondary).accessibilityHidden(true)
            TextField(placeholder, text: text, axis: .vertical)
                .accessibilityLabel(label)
                .accessibilityIdentifier(id)
                .font(look.font.title3)
                .foregroundStyle(look.textPrimary)
                .textInputAutocapitalization(.words)
                .focused($focus, equals: field)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .frame(minHeight: 54)
        .lookSurface(.field)
        .overlay {
            RoundedRectangle(cornerRadius: look.radius.field, style: .continuous)
                .strokeBorder(look.selection, lineWidth: 2)
                .opacity(focus == field ? 1 : 0)
        }
    }

    private var retake: some View {
        Button("Take another photo", action: onRetake)
            .buttonStyle(.lookSecondary)
    }

    // MARK: Behaviour (sample only)

    private func load() {
        guard !loaded else { return }
        loaded = true
        // The generic answer's guess prefills the exercise from its first proposed exercise.
        if let first = aiExerciseIDs.first, let exercise = exercises.first(where: { $0.id == first }) {
            exerciseNames = [exercise.name]
            bodyArea = exercise.muscleGroup
        }
        // The AI's label is a movement ("Chest press"), not who makes it: Model starts empty.
    }

    private func follow() {}

    private var filledExercises: [String] {
        exerciseNames.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
    }

    private var canAdd: Bool {
        !filledExercises.isEmpty && savedName != nil
    }

    private var savedSummary: String {
        let names = filledExercises.map { name -> String in
            let key = ExerciseNames.comparable(name)
            return exercises.contains { ExerciseNames.comparable($0.name) == key } ? "“\(name)” (existing)" : "“\(name)” (new)"
        }
        let kind = category == .equipmentType ? (equipmentType?.label ?? "no category") : (bodyArea ?? "no body area")
        return "Would save the machine “\(savedName ?? "")” (\(kind)) at "
            + "\(gymName ?? "this gym") with \(names.joined(separator: ", ")), in one save — then (question 2) "
            + "start logging it in this workout."
    }
}
