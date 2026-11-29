import SwiftData
import SwiftUI

/// What a caller wants a `NewExerciseSheet` opened with — a prefilled name
/// (the search text that matched nothing) and, optionally, the machine the
/// exercise is for. `Identifiable` so pickers can present the sheet with
/// `.sheet(item:)` and re-present it with a different name.
struct NewExerciseRequest: Identifiable {
    let id = UUID()
    /// Prefilled into the name field — the user typed it once already.
    var name: String = ""
    /// The machine the user is at (ticket 19, D93): a new exercise is offered there next time, and a name that
    /// already exists can be used there instead. nil = plain creation (a machine with no list of its own, the plain
    /// exercise picker, the Exercises tab).
    var machine: MachineInstance?
}

/// User-created exercise creation (ticket 06; Floodlight ticket 08, E03), shared by the Exercises
/// tab and the mid-workout pickers (ticket 19): the name, then the choice that matters most (load
/// type) as four tiles with its consequence line, the body area (user decision 4 — custom
/// exercises no longer fall into "Uncategorized" unless left unset) and the equipment. Add is the
/// one filled command; it stays off while the name is blank or already an exercise's (decision 4).
/// Lands in the user ID space (`isSeeded == false`).
///
/// Opened from a machine (D93, tester feedback 04), a name that already exists is not a dead end: under the error line
/// "Use “Face Pull” at Cable Station" offers that exact exercise on the machine (every cable station, when it is one)
/// and hands it to `onCreate` — never a second exercise with the same name, which would split its history (D23/D36).
///
/// `onCreate` lets the caller act on the row the moment it exists — a mid-workout picker selects
/// it for the entry being added; the Exercises tab opens it.
struct NewExerciseSheet: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(\.look) private var look
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Query private var exercises: [Exercise]
    var initialName: String
    /// The machine the user is at (D93): a new exercise is offered there; an existing name can be used there.
    var machine: MachineInstance?
    var onCreate: ((Exercise) -> Void)?
    @State private var name = ""
    @State private var loadType: LoadType = .weighted
    @State private var muscleGroup: String?
    @State private var tags: Set<EquipmentTag> = []
    @State private var loaded = false
    @State private var addedTick = 0
    /// A save that failed, said under the name (the sheet stays open so nothing typed is lost).
    @State private var saveFailure: String?

    init(initialName: String = "", machine: MachineInstance? = nil, onCreate: ((Exercise) -> Void)? = nil) {
        self.initialName = initialName
        self.machine = machine
        self.onCreate = onCreate
    }

    private var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var taken: Bool {
        ExerciseNames.isTaken(trimmedName, among: exercises.filter { !$0.isDeleted }.map(\.name))
    }
    private var canAdd: Bool { !trimmedName.isEmpty && !taken }

    /// D93: the exact rows the typed name matched (the comparison `isTaken` makes) — normally one; two only if a
    /// rename or a sync left two exercises with one name, and then each gets its own button rather than a guess.
    private var matches: [Exercise] {
        let key = ExerciseNames.comparable(trimmedName)
        guard !key.isEmpty else { return [] }
        return exercises.filter { !$0.isDeleted && ExerciseNames.comparable($0.name) == key }
            .sorted { ($0.name, $0.id.uuidString) < ($1.name, $1.id.uuidString) }
    }

    /// The machine the existing exercise can be used at: only one with a list of its own (the others already offer
    /// every exercise, and the plain picker finds it by name).
    private var useMachine: MachineInstance? {
        guard let machine, !machine.isDeleted, MachineExerciseLinking.acceptsLinks(machine) else { return nil }
        return machine
    }

    var body: some View {
        VStack(spacing: 0) {
            ExercisesSheetHeader(title: "New Exercise", cancel: { dismiss() },
                                 trailing: .commit("Add", enabled: canAdd, identifier: "saveNewExercise", action: addExercise))
            ScrollView {
                VStack(alignment: .leading, spacing: 30) {
                    nameField
                    section("Load type") {
                        ExercisesLoadTypeGrid(selection: $loadType)
                            .accessibilityElement(children: .contain)
                            .accessibilityIdentifier("newExerciseLoadType")
                    }
                    section("Body area") { bodyAreaChips }
                    section("Equipment") { equipmentChips }
                }
                .padding(.horizontal, look.space.margin)
                .padding(.top, 10)
                .padding(.bottom, 40)
            }
            .scrollIndicators(.hidden)
            .scrollDismissesKeyboard(.interactively)
        }
        .exercisesSheetChrome()
        .sensoryFeedback(.success, trigger: addedTick)
        .onAppear(perform: load)
    }

    // MARK: Name

    private var nameField: some View {
        VStack(alignment: .leading, spacing: 8) {
            TextField("Name", text: $name, prompt: Text("Name").foregroundStyle(look.textSecondary))
                .font(look.font.title3)
                .foregroundStyle(look.textPrimary)
                .tint(look.actionText)
                .textInputAutocapitalization(.words)
                .submitLabel(.done)
                .padding(.horizontal, 14)
                .frame(minHeight: 58)
                .lookSurface(.field)
                .exercisesFieldError(taken)
                .accessibilityIdentifier("newExerciseName")
            if taken {
                ExercisesErrorLine(text: "“\(trimmedName)” is already an exercise.")
                    .accessibilityIdentifier("newExerciseTaken")
                    .transition(.opacity)
                if let useMachine { useButtons(at: useMachine) }
            }
            if let saveFailure {
                ExercisesErrorLine(text: saveFailure)
                    .accessibilityIdentifier("newExerciseSaveFailed")
            }
        }
        .animation(reduceMotion ? nil : .easeOut(duration: 0.2), value: taken)
    }

    /// D93: use the existing exercise at this machine instead of a dead end.
    @ViewBuilder
    private func useButtons(at machine: MachineInstance) -> some View {
        let matches = matches
        let offered = Set((try? MachineExerciseLinking(context: modelContext).offeredIDs(on: machine)) ?? [])
        ForEach(matches) { exercise in
            let detail = matches.count > 1
                ? " (" + ([exercise.muscleGroup].compactMap { $0 } + exercise.equipmentTypeTags.map(\.label))
                    .joined(separator: " · ") + ")"
                : ""
            let title = offered.contains(exercise.id)
                ? "Use “\(exercise.name)”\(detail)"
                : "Use “\(exercise.name)”\(detail) at \(machine.label)"
            Button(title, systemImage: "arrow.turn.down.right") { use(exercise, at: machine) }
                .buttonStyle(.lookSecondary)
                .accessibilityIdentifier("useExistingExercise")
                .padding(.top, 6)
                .transition(.opacity)
        }
    }

    // MARK: Body area and equipment

    private var bodyAreaChips: some View {
        WrapLayout(spacing: 8, lineSpacing: 2) {
            ForEach(BodyArea.order, id: \.self) { area in
                ExercisesSelectChip(area, isSelected: muscleGroup == area, action: {
                    let next: String? = muscleGroup == area ? nil : area
                    if reduceMotion { muscleGroup = next } else { withAnimation(.snappy(duration: 0.2)) { muscleGroup = next } }
                }) {
                    // Neck, Core and Full Body belong to no family and carry no mark.
                    if let family = MuscleFamily(muscleGroup: area) {
                        ExercisesFamilyMark(family: family).scaleEffect(0.8)
                    }
                }
                .accessibilityIdentifier("newExerciseBodyArea.\(area)")
            }
        }
        .sensoryFeedback(.selection, trigger: muscleGroup)
    }

    private var equipmentChips: some View {
        WrapLayout(spacing: 8, lineSpacing: 2) {
            ForEach(EquipmentTag.allCases) { tag in
                ExercisesSelectChip(tag.label, isSelected: tags.contains(tag), action: {
                    if reduceMotion { toggle(tag) } else { withAnimation(.snappy(duration: 0.2)) { toggle(tag) } }
                }) {
                    ExercisesGlyph(tag, style: .footnote)
                }
                .accessibilityIdentifier("newExerciseTag.\(tag.rawValue)")
            }
        }
        .sensoryFeedback(.selection, trigger: tags)
    }

    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(look.font.tileTitle)
                .foregroundStyle(look.textPrimary)
                .accessibilityAddTraits(.isHeader)
            content()
        }
    }

    // MARK: Actions

    private func load() {
        guard !loaded else { return }
        loaded = true
        name = initialName
    }

    private func toggle(_ tag: EquipmentTag) {
        if tags.contains(tag) { tags.remove(tag) } else { tags.insert(tag) }
    }

    private func addExercise() {
        guard canAdd else { return }
        let orderedTags = EquipmentTag.allCases.filter(tags.contains)
        do {
            let exercise = try EquipmentLifecycle(context: modelContext).createExercise(
                name: trimmedName,
                loadType: loadType,
                equipmentTypeTags: orderedTags,
                muscleGroup: muscleGroup,
                offeredAt: machine)
            addedTick += 1
            onCreate?(exercise)
        } catch {
            saveFailure = "“\(trimmedName)” couldn’t be saved. Try again."
            return
        }
        dismiss()
    }

    /// D93: offers the existing exercise on the machine (a no-op when it is already there), then hands it on.
    private func use(_ exercise: Exercise, at machine: MachineInstance) {
        do {
            try MachineExerciseLinking(context: modelContext).add(exercise.id, at: machine)
        } catch {
            saveFailure = "“\(exercise.name)” couldn’t be added to \(machine.label). Try again."
            return
        }
        addedTick += 1
        onCreate?(exercise)
        dismiss()
    }
}
