import Foundation
import SwiftData

// Scan unknown machine 01 (D96, the user 2026-12-04): a new machine is three answers — the exercise(s) done on it, its
// model (who makes it: the machine's name, shown under the exercise in a workout) and, optionally, its category (the
// equipment type). A scan fills them in and the user edits them; New Machine starts them empty. One implementation of
// what those answers mean and how they are saved, for the scan's screen and the form alike.

/// What the user sees and edits. Rows hold the typed names; an exact existing exercise is resolved at save, so what is
/// saved is always what the field says now (never a stale id behind an edited name).
struct MachineDraft: Equatable {
    struct ExerciseRow: Equatable, Identifiable {
        var id = UUID()
        var name: String = ""
        /// When several exercises share the typed name (a rename or a sync can leave two), the one the user chose.
        /// Ignored once the name no longer matches it.
        var chosenID: UUID?
    }

    /// The catalog row a scan matched exactly (one SEEDED model for the AI's maker + model) and the Model text the scan
    /// filled in. The machine is linked to it only while Model still says that and every exercise of the model is still
    /// listed (D96's silent link) — otherwise it is just a name (D56: no fabricated model).
    struct CatalogLink: Equatable {
        var modelID: UUID
        var filledModel: String
        var exerciseIDs: [UUID]
    }

    /// At most six exercises (D56's limit for a scanned machine) — proposed or added by the user. A linked catalog
    /// model's own list is never cut to it (codex-review-01 #3: 13 shipped models list seven or eight).
    static let exerciseLimit = 6

    /// The rows this draft may hold: six, or the linked catalog model's whole list when that is longer.
    var exerciseCapacity: Int { max(Self.exerciseLimit, catalogLink?.exerciseIDs.count ?? 0) }

    var exercises: [ExerciseRow] = [ExerciseRow()]
    var model: String = ""
    var equipmentType: EquipmentCategory?
    var catalogLink: CatalogLink?

    var trimmedModel: String { model.trimmingCharacters(in: .whitespacesAndNewlines) }

    /// The rows with a name, in order.
    var filledRows: [ExerciseRow] {
        exercises.filter { !$0.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    }

    /// Save needs an exercise and a model (the user: "Model should be required").
    var canSave: Bool { !trimmedModel.isEmpty && !filledRows.isEmpty && filledRows.count <= exerciseCapacity }

    var canAddExercise: Bool { exercises.count < exerciseCapacity }

    /// A row's name typed or edited. A choice among exercises sharing a name lasts only while the name still says it
    /// (case, accents and spacing aside): cleared and retyped, the name asks again instead of silently bringing the
    /// old choice back (codex-review-03 #1).
    mutating func rename(row id: UUID, to name: String) {
        guard let index = exercises.firstIndex(where: { $0.id == id }) else { return }
        if ExerciseNames.comparable(name.trimmingCharacters(in: .whitespacesAndNewlines))
            != ExerciseNames.comparable(exercises[index].name.trimmingCharacters(in: .whitespacesAndNewlines)) {
            exercises[index].chosenID = nil
        }
        exercises[index].name = name
    }
}

// MARK: - Exercise names

/// An exercise as the draft compares it: id, name, and whether it can still be chosen.
struct ExerciseNameOption: Equatable {
    var id: UUID
    var name: String
    var muscleGroup: String?
}

extension ExerciseNameOption {
    /// The options both machine pages compare names against: one per exercise id and name. Rows that share an id
    /// *and* a name (the schema allows it) are one option — the row `ExerciseByID` picks, the lowest persistent id —
    /// so its body part is the row a machine tap adds, whatever order the fetch returned (codex-review-03b #1). Rows
    /// sharing an id under different names stay apart (codex-review-03 #2).
    static func options(from exercises: [Exercise]) -> [ExerciseNameOption] {
        struct Key: Hashable { var id: UUID; var name: String }
        var held: [Key: Exercise] = [:]
        var order: [Key] = []
        for exercise in exercises where !exercise.isDeleted {
            let key = Key(id: exercise.id, name: exercise.name)
            if let current = held[key] {
                if exercise.persistentModelID < current.persistentModelID { held[key] = exercise }
            } else {
                held[key] = exercise
                order.append(key)
            }
        }
        return order.compactMap { held[$0] }.map { ExerciseNameOption(id: $0.id, name: $0.name, muscleGroup: $0.muscleGroup) }
    }
}

enum MachineDraftMatch: Equatable {
    /// Nothing typed.
    case empty
    /// Exactly this existing exercise (the user's own or the catalog's): it is used, never copied (D93, D23/D36).
    case existing(UUID)
    /// Several exercises share the name; the user must choose one (never "the first").
    case several([UUID])
    /// A new exercise with this name, made in the same save.
    case new(String)
}

extension MachineDraft {
    /// What a row's name means against the exercises there are (`ExerciseNames.comparable`: case, diacritics and
    /// spacing do not matter).
    static func match(_ row: ExerciseRow, among exercises: [ExerciseNameOption]) -> MachineDraftMatch {
        let name = row.name.trimmingCharacters(in: .whitespacesAndNewlines)
        let key = ExerciseNames.comparable(name)
        guard !key.isEmpty else { return .empty }
        // One entry per exercise: two options with one id are one exercise (codex-review-03 #2), never "several".
        var seen = Set<UUID>()
        let exact = exercises.filter { ExerciseNames.comparable($0.name) == key }
            .sorted { ($0.name, $0.id.uuidString) < ($1.name, $1.id.uuidString) }
            .filter { seen.insert($0.id).inserted }
        switch exact.count {
        case 0: return .new(name)
        case 1: return .existing(exact[0].id)
        default:
            if let chosen = row.chosenID, exact.contains(where: { $0.id == chosen }) { return .existing(chosen) }
            return .several(exact.map(\.id))
        }
    }

    /// The exercise a row names, as shown on its line: the option with that id AND the row's name, so an id two
    /// options share never borrows the other's body part (codex-review-03 #2); ties go to the same order `match` uses.
    static func matchedOption(_ row: ExerciseRow, among exercises: [ExerciseNameOption]) -> ExerciseNameOption? {
        guard case .existing(let id) = match(row, among: exercises) else { return nil }
        let key = ExerciseNames.comparable(row.name.trimmingCharacters(in: .whitespacesAndNewlines))
        return exercises.filter { $0.id == id && ExerciseNames.comparable($0.name) == key }
            .min { ($0.name, $0.id.uuidString) < ($1.name, $1.id.uuidString) }
    }

    /// Close names to offer under a new name: exercises whose name contains what was typed, A–Z, at most `limit`.
    static func closeNames(to row: ExerciseRow, among exercises: [ExerciseNameOption], limit: Int = 3) -> [ExerciseNameOption] {
        let name = row.name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return [] }
        var seen = Set<UUID>()
        return exercises
            .filter { $0.name.localizedStandardContains(name) && ExerciseNames.comparable($0.name) != ExerciseNames.comparable(name) }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
            .filter { seen.insert($0.id).inserted }
            .prefix(limit).map { $0 }
    }

    /// The existing exercises the rows name now (a new name or an unresolved duplicate contributes none) — what
    /// `linkHolds` is asked about before the save resolves the rest.
    func existingIDs(among exercises: [ExerciseNameOption]) -> [UUID] {
        filledRows.compactMap { row in
            if case .existing(let id) = Self.match(row, among: exercises) { return id }
            return nil
        }
    }

    /// Whether the silent catalog link still holds for these resolved exercises.
    func linkHolds(resolvedIDs: [UUID]) -> Bool {
        guard let catalogLink else { return false }
        return ExerciseNames.comparable(trimmedModel) == ExerciseNames.comparable(catalogLink.filledModel)
            && Set(catalogLink.exerciseIDs).isSubset(of: resolvedIDs)
    }
}

// MARK: - A scan's answer → the draft

extension MachineDraft {
    /// The scan's answer as the draft the result screen shows (D96: "have the AI fill out the exercise and model, and
    /// if it looks wrong the user can just edit it").
    /// - Model: the maker and model the AI read ("Life Fitness Insignia Series Chest Press"), or the maker alone; never
    ///   the AI's short label, which names a movement ("Chest press"), not who makes it.
    /// - Exercises: a linked catalog model's own (D24), else the AI's proposals, else one empty row.
    /// - Category: the AI's guess, else the linked model's type.
    /// - `catalogMatch`: the one seeded model the answer resolved to exactly, if any.
    static func from(_ answer: EquipmentIdentification, catalogMatch: EquipmentModel?,
                     exerciseNames: [UUID: String]) -> MachineDraft {
        var draft = MachineDraft()
        let maker = answer.manufacturer.trimmingCharacters(in: .whitespacesAndNewlines)
        let modelName = answer.modelName.trimmingCharacters(in: .whitespacesAndNewlines)
        draft.model = [maker, modelName].filter { !$0.isEmpty }.joined(separator: " ")
        let linkedIDs = catalogMatch.map { $0.exerciseIDs.filter { exerciseNames[$0] != nil } } ?? []
        // A catalog model's list is shown whole (the link needs every one of them); the AI's proposals at most six.
        let ids = linkedIDs.isEmpty ? Array(answer.exerciseIDs.prefix(exerciseLimit)) : linkedIDs
        let rows = ids.compactMap { id in exerciseNames[id].map { ExerciseRow(name: $0, chosenID: id) } }
        draft.exercises = rows.isEmpty ? [ExerciseRow()] : rows
        draft.equipmentType = answer.equipmentType.flatMap(EquipmentCategory.init(rawValue:)) ?? catalogMatch?.equipmentType
        if let catalogMatch, catalogMatch.isSeeded, !draft.model.isEmpty {
            draft.catalogLink = CatalogLink(modelID: catalogMatch.id, filledModel: draft.model, exerciseIDs: linkedIDs)
        }
        return draft
    }

    /// The scan's answer (`self`) with what New Machine already had (`seed`). A gap in the answer is always filled from
    /// it. `openedWith` (a workout's New Machine, D106): what the form started with — an answer the user changed from
    /// that is theirs and wins over the scan's, so a scan never undoes typing; one only filled in by a search does not.
    /// The catalog link stays with the scan's Model and exercises: `linkHolds` judges it against the answers as they
    /// are at the save (D96), so a typed Model or list drops it.
    func filling(from seed: MachineDraft, openedWith start: MachineDraft? = nil) -> MachineDraft {
        func rows(_ draft: MachineDraft) -> [[String]] {
            draft.filledRows.map { [$0.name.trimmingCharacters(in: .whitespacesAndNewlines), $0.chosenID?.uuidString ?? ""] }
        }
        var filled = self
        if !seed.trimmedModel.isEmpty, trimmedModel.isEmpty || start.map({ $0.trimmedModel != seed.trimmedModel }) ?? false {
            filled.model = seed.model
        }
        if !seed.filledRows.isEmpty, filledRows.isEmpty || start.map({ rows($0) != rows(seed) }) ?? false {
            filled.exercises = seed.filledRows
        }
        if let type = seed.equipmentType, equipmentType == nil || start.map({ $0.equipmentType != type }) ?? false {
            filled.equipmentType = type
        }
        return filled
    }

    /// The one seeded catalog model an answer names exactly, or nil (no match, several, a user-made model, a
    /// movement-only name — `EquipmentIdentityResolution.resolve`'s rules).
    static func catalogMatch(for answer: EquipmentIdentification, among models: [EquipmentModel],
                             exerciseNames: [String]) -> EquipmentModel? {
        guard case .catalog(let model) = EquipmentIdentityResolution.resolve(answer, among: models, exerciseNames: exerciseNames),
              model.isSeeded else { return nil }
        return model
    }
}

// MARK: - Saving

enum MachineCreationError: Error, LocalizedError, Equatable {
    case incomplete
    case chooseExercise(String)
    /// The exercise typed and another one share an id, and the other is what a machine would log.
    case mixedUp(String, String)
    case missing
    /// Saved, but by the hand-back (or Try Again) its row or an exercise's is another one.
    case changed
    /// The gym is gone, or two gyms share its id and the one meant is not known: nothing is saved.
    case gymMissing
    /// D103 (codex-review-05 #3): the scan's photo could not be made into the copy kept with the machine. Nothing is
    /// saved, so Add can be tried again — never a scanned machine silently without its photo.
    case photoUnreadable

    var errorDescription: String? {
        switch self {
        case .incomplete: "Name the exercise and the model."
        case .chooseExercise(let name): "Choose which “\(name)” you mean."
        case .mixedUp(let name, let other):
            "“\(name)” is mixed up with “\(other)” in your exercises. Use another exercise or a new name. Nothing was saved."
        case .missing: "The new machine could not be found."
        case .changed: "The machine was saved, but it or its exercises changed meanwhile. Look for it in the gym’s machines."
        case .gymMissing: "The gym could not be found. Nothing was saved."
        case .photoUnreadable: "The photo couldn’t be kept. Try again, or retake it."
        }
    }
}

/// D96's Add: the machine and any new exercises in ONE save, in an isolated context (like `GymCreation`), so a failed
/// save leaves nothing pending — Cancel after a failure leaves no machine and no exercise, and a retry makes exactly one
/// of each. Returns the machine's id and the exercises' ids in the draft's order (the first is the one a workout logs).
@MainActor
enum MachineCreation {
    /// What one Add saved: the very rows, not only their ids. A failed hand-back keeps this for Try Again, and by then an
    /// id could mean another machine or exercise than the locked form shows (gym logging 01, codex-review-01c #1).
    struct Created: Equatable {
        let machineID: UUID
        let machineRow: PersistentIdentifier
        /// The draft's exercises in order, each the row a tap on the machine used at the save.
        let exerciseIDs: [UUID]
        let exerciseRows: [PersistentIdentifier]

        /// After the save: a row's identifier changes at its first one.
        init(machine: MachineInstance, exercises: [Exercise]) {
            machineID = machine.id
            machineRow = machine.persistentModelID
            exerciseIDs = exercises.map(\.id)
            exerciseRows = exercises.map(\.persistentModelID)
        }
    }

    /// `photo` (D103): the scan's small JPEG (`EquipmentPhoto.keepable`), kept with the machine in this same save; nil
    /// for a machine typed in. `gymRow`: the gym on screen, so that of two gyms sharing an id the machine goes to the
    /// one meant; without it such an id is refused before anything is saved (gym logging 01, codex-review-01 #2).
    static func create(_ draft: MachineDraft, at gymID: UUID, gymRow: PersistentIdentifier? = nil, defaultUnit: WeightUnit? = nil, photo: Data? = nil,
                       in container: ModelContainer,
                       save: (ModelContext) throws -> Void = { try $0.save() }) throws -> Created {
        guard draft.canSave else { throw MachineCreationError.incomplete }
        let context = ModelContext(container)
        context.autosaveEnabled = false
        do {
            let gyms = try context.fetch(FetchDescriptor<Gym>(predicate: #Predicate { $0.id == gymID }))
            // The gym on screen gone is gone, never another gym with its id (codex-review-01b #4).
            guard let gym = gymRow.map({ row in gyms.first { $0.persistentModelID == row } })
                    ?? (gyms.count == 1 ? gyms[0] : nil)
            else { throw MachineCreationError.gymMissing }
            let all = try context.fetch(FetchDescriptor<Exercise>()).filter { !$0.isDeleted }
            let options = all.map { ExerciseNameOption(id: $0.id, name: $0.name, muscleGroup: $0.muscleGroup) }
            var rows = ExerciseByID.resolve(all)  // the row a tap uses for each id
            var ids: [UUID] = []
            var made: [String: UUID] = [:]  // two rows with one new name make one exercise
            for row in draft.filledRows {
                switch MachineDraft.match(row, among: options) {
                case .existing(let id):
                    // Two exercises sharing the id under different names: a machine keeps only the id, and a tap on it
                    // would log the other one — said here, never saved as something else (codex-review-01b #2).
                    if let used = rows[id], ExerciseNames.comparable(used.name) != ExerciseNames.comparable(row.name
                        .trimmingCharacters(in: .whitespacesAndNewlines)) {
                        throw MachineCreationError.mixedUp(row.name.trimmingCharacters(in: .whitespacesAndNewlines), used.name)
                    }
                    ids.append(id)
                case .several:
                    throw MachineCreationError.chooseExercise(row.name.trimmingCharacters(in: .whitespacesAndNewlines))
                case .new(let name):
                    let key = ExerciseNames.comparable(name)
                    if let id = made[key] { ids.append(id); continue }
                    // New Exercise's defaults: weighted, no body area, no equipment tags (editable on the exercise).
                    let exercise = Exercise(name: name, isSeeded: false)
                    context.insert(exercise)
                    made[key] = exercise.id
                    rows[exercise.id] = exercise
                    ids.append(exercise.id)
                case .empty:
                    continue
                }
            }
            var seen = Set<UUID>()
            ids = ids.filter { seen.insert($0).inserted }

            var model: EquipmentModel?
            if draft.linkHolds(resolvedIDs: ids), let link = draft.catalogLink {
                let linkID = link.modelID
                model = try context.fetch(FetchDescriptor<EquipmentModel>(predicate: #Predicate { $0.id == linkID })).first
            }
            let machine = MachineInstance(label: draft.trimmedModel, defaultUnit: defaultUnit, gym: gym, model: model)
            machine.equipmentType = draft.equipmentType
            context.insert(machine)
            if let photo {
                let row = MachinePhoto(data: photo)
                context.insert(row)
                machine.photo = row
            }
            if let model, !model.exerciseIDs.isEmpty {
                // The model's list is the machine's (D24); anything more the user named is offered here (D93).
                let linking = MachineExerciseLinking(context: context)
                for id in ids where !model.exerciseIDs.contains(id) { _ = try linking.insertLink(id, at: machine) }
            } else {
                machine.recognizedExerciseIDs = ids
            }
            try save(context)
            return Created(machine: machine, exercises: ids.compactMap { rows[$0] })
        } catch {
            context.rollback()
            throw error
        }
    }

    /// What a failed Add says: the draft's own problem, or — once the machine is saved and only handing it back
    /// failed — that it was saved ("Try Again" uses it), never "couldn't be saved" for a machine that was. (A failed
    /// workout log is the caller's to report: the machine is saved and the screen closes, codex-review-01 #2.)
    static func failureText(_ error: Error, saved: Bool) -> String {
        if let error = error as? MachineCreationError, let text = error.errorDescription { return text }
        return saved ? "The machine was saved but couldn’t be opened. Try again."
                     : "The machine couldn’t be saved. Try again."
    }

    /// The created machine in the screen's context; a saved machine that cannot be handed back is an error to show
    /// and retry, not "nothing there". Only the rows that were saved, never others that came to share their ids.
    static func resolve(_ created: Created, in context: ModelContext) throws -> (MachineInstance, [Exercise]) {
        let machineID = created.machineID
        let machines = try context.fetch(FetchDescriptor<MachineInstance>(predicate: #Predicate { $0.id == machineID }))
        guard !machines.isEmpty else { throw MachineCreationError.missing }
        guard let machine = machines.first(where: { $0.persistentModelID == created.machineRow })
        else { throw MachineCreationError.changed }
        let ids = created.exerciseIDs
        let found = try context.fetch(FetchDescriptor<Exercise>(predicate: #Predicate { ids.contains($0.id) }))
        let byID = ExerciseByID.resolve(found)  // the row a tap uses, never the fetch's first
        let exercises = ids.compactMap { byID[$0] }
        guard exercises.map(\.persistentModelID) == created.exerciseRows else { throw MachineCreationError.changed }
        return (machine, exercises)
    }
}

/// One Add's attempt: the machine is created at most once, then handed back. If the hand-back fails after the save,
/// the screen locks its answers (they are saved) and "Try Again" uses the SAME machine rather than making another.
struct MachineAddAttempt {
    private(set) var created: MachineCreation.Created?

    mutating func run<Result>(create: () throws -> MachineCreation.Created,
                              then: (MachineCreation.Created) throws -> Result) throws -> Result {
        let done = try created ?? create()
        created = done
        return try then(done)
    }
}

// MARK: - The line under a machine's name

/// D96: what a machine row says under the machine's name (its model, e.g. "Hammer Strength"). Two machines named after
/// one maker must read apart, so a machine with no catalog model says what it is for — its exercises — rather than
/// "No model"; a catalog model is named unless the machine's name already says it (a scanned machine is named after its
/// model, which would otherwise print twice).
enum MachineSubtitle {
    static func text(label: String, modelName: String?, exerciseNames: [String]) -> String? {
        if let modelName {
            return ExerciseNames.comparable(modelName) == ExerciseNames.comparable(label) ? nil : modelName
        }
        return exerciseNames.isEmpty ? "No model" : exerciseNames.joined(separator: ", ")
    }
}

/// Scan unknown machine 02 (D98): what a machine row (and the workout card's machine pill) shows, top line over
/// second line. A machine with no catalog model that offers exactly **one** exercise — D96's way of adding a machine,
/// where `label` is the Model — reads like a catalog machine: the exercise on top, the Model under it ("Leg Extension"
/// over "Hammer"). Every other machine reads as before: its name over `MachineSubtitle` (a several-exercise station
/// keeps its Model on top with its exercises listed under it, which tells two "Hammer Strength" stations apart).
///
/// "One" counts what the machine offers — its own list plus exercises the user added to it (D93) — resolved to
/// exercises that still exist, the same list `WorkoutSession.exercisesFor(machine:)` returns, so a row that reads as
/// one exercise is exactly a row that adds that exercise on a tap. A model-less machine is never a cable station, so
/// no station-wide links apply. Display only: `label` stays the Model (D96); nothing stored changes.
struct MachineRowText: Equatable {
    var title: String
    var subtitle: String?
    /// True when the exercise is on top (the D98 case).
    var exerciseFirst: Bool

    /// The VoiceOver label, in the order the row shows it.
    var spoken: String { [title, subtitle].compactMap { $0 }.joined(separator: ", ") }

    /// The rule itself. `modelName`: the catalog model's display name, nil when the machine has none.
    /// `listedNames`: what `MachineSubtitle` lists for a model-less machine (its own list, resolved).
    /// `offeredNames`: every exercise it offers, resolved — one name per exercise, duplicates kept.
    static func make(label: String, modelName: String?, listedNames: [String], offeredNames: [String]) -> MachineRowText {
        if modelName == nil, offeredNames.count == 1, let exercise = offeredNames.first,
           !exercise.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            let sameName = ExerciseNames.comparable(exercise) == ExerciseNames.comparable(label)
            return MachineRowText(title: exercise, subtitle: sameName ? nil : label, exerciseFirst: true)
        }
        return MachineRowText(
            title: label,
            subtitle: MachineSubtitle.text(label: label, modelName: modelName, exerciseNames: listedNames),
            exerciseFirst: false)
    }

    /// For a machine, its exercises' names from `name` (a per-screen dictionary or the card's cached lookup — never a
    /// fetch per row).
    static func make(for machine: MachineInstance, name: (UUID) -> String?) -> MachineRowText {
        let hasModel = machine.model != nil
        return make(
            label: machine.label,
            modelName: machine.model?.displayName,
            listedNames: hasModel ? [] : machine.recognizedExerciseIDs.compactMap(name),
            offeredNames: hasModel ? [] : machine.offeredExerciseIDs(stationWide: []).compactMap(name))
    }

    /// `machines` (in `Gym.activeMachines`' order) in the order their rows read: by the top line, with the
    /// `activeMachines` comparison (`<`), and equal top lines keep their incoming order (codex-review-02 #4) — so a
    /// machine shown as "Leg Extension" sorts under L, not under its Model, and a list with no D98 row keeps exactly its
    /// old order, same-named machines included.
    static func sorted(_ machines: [MachineInstance], name: (UUID) -> String?) -> [MachineInstance] {
        machines.enumerated()
            .map { (index: $0.offset, machine: $0.element, title: make(for: $0.element, name: name).title) }
            .sorted { lhs, rhs in lhs.title != rhs.title ? lhs.title < rhs.title : lhs.index < rhs.index }
            .map(\.machine)
    }
}

/// Which `Exercise` row an id means when more than one row carries it (the schema allows it — no unique constraints,
/// CloudKit): the lowest name, then the lowest persistent id, whatever order a query or fetch returned them in
/// (codex-review-02 #3). Every machine row, the card pill and a machine tap (`WorkoutSession.exercisesFor`) use this,
/// so they never name one machine's exercise differently.
enum ExerciseByID {
    static func resolve(_ exercises: [Exercise]) -> [UUID: Exercise] {
        var byID: [UUID: Exercise] = [:]
        for exercise in exercises where !exercise.isDeleted {
            guard let held = byID[exercise.id] else { byID[exercise.id] = exercise; continue }
            if preferred(exercise, over: held) { byID[exercise.id] = exercise }
        }
        return byID
    }

    static func names(_ exercises: [Exercise]) -> [UUID: String] { resolve(exercises).mapValues(\.name) }

    private static func preferred(_ candidate: Exercise, over held: Exercise) -> Bool {
        if candidate.name != held.name { return candidate.name < held.name }
        // SwiftData's own order of persistent ids: the same row in every launch (codex-review-02b #1 — the ids'
        // descriptions carry a per-process part, so comparing them as strings was not).
        return candidate.persistentModelID < held.persistentModelID
    }
}
