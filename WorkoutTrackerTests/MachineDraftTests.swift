import Foundation
import SwiftData
import Testing
@testable import WorkoutTracker

/// Scan unknown machine 01 (D96): the three answers of a new machine — exercise(s), model, category — what a typed
/// exercise name means, how a scan's answer fills them, the silent catalog link, and the one-save creation.
@MainActor
struct MachineDraftTests {
    private struct SaveFailed: Error {}

    private let pressID = UUID(uuidString: "AAAAAAAA-0000-4000-8000-000000000601")!
    private let flyID = UUID(uuidString: "AAAAAAAA-0000-4000-8000-000000000602")!
    private let crossoverID = UUID(uuidString: "AAAAAAAA-0000-4000-8000-000000000603")!
    private let insigniaID = UUID(uuidString: "BBBBBBBB-0000-4000-8000-000000000601")!

    private struct World {
        var container: ModelContainer
        var context: ModelContext
        var gym: Gym
        var press: Exercise
        var fly: Exercise
        var insignia: EquipmentModel
    }

    private func world() throws -> World {
        let schema = WorkoutTrackerStore.schema
        let container = try ModelContainer(
            for: schema, configurations: [ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)])
        let context = ModelContext(container)
        let press = Exercise(id: pressID, name: "Seated Chest Press", muscleGroup: "Chest", isSeeded: true)
        let fly = Exercise(id: flyID, name: "Chest Fly (Pec Deck)", muscleGroup: "Chest", isSeeded: true)
        let crossover = Exercise(id: crossoverID, name: "Cable Crossover", muscleGroup: "Chest", isSeeded: true)
        let insignia = EquipmentModel(id: insigniaID, manufacturer: "Life Fitness", modelName: "Insignia Series Chest Press",
                                      exerciseIDs: [pressID], equipmentType: .selectorized, isSeeded: true)
        let gym = Gym(name: "Iron Temple")
        for row in [press, fly, crossover] { context.insert(row) }
        context.insert(insignia); context.insert(gym)
        try context.save()
        return World(container: container, context: context, gym: gym, press: press, fly: fly, insignia: insignia)
    }

    private func options(_ world: World) throws -> [ExerciseNameOption] {
        try world.context.fetch(FetchDescriptor<Exercise>()).map { ExerciseNameOption(id: $0.id, name: $0.name, muscleGroup: $0.muscleGroup) }
    }

    private func draft(_ names: [String], model: String, type: EquipmentCategory? = nil) -> MachineDraft {
        var draft = MachineDraft()
        draft.exercises = names.map { MachineDraft.ExerciseRow(name: $0) }
        draft.model = model
        draft.equipmentType = type
        return draft
    }

    // MARK: The answers

    // MARK: Machine updates 03 (D101): the category buttons

    @Test func categoryButtonsUseShortWordsAndKeepTheFullNames() {
        #expect(EquipmentCategory.allCases.map(\.shortLabel) == ["Pin stack", "Plates", "Cable", "Rack", "Bodyweight"])
        // VoiceOver and the machine's own page keep the full names.
        #expect(EquipmentCategory.allCases.map(\.label)
                == ["Selectorized", "Plate-loaded", "Cable & functional", "Rack, Smith & bench", "Bodyweight station"])
    }

    @Test func categoryRowRaisesTheNarrowButtonsToOneWidthAndKeepsAWiderOne() {
        let widths = CategoryButtonsLayout.levelled([50, 46, 40, 36, 80], to: 340)
        #expect(widths[4] == 80, "the widest keeps its own width")
        #expect(Set(widths[0..<4]).count == 1, "the others share one width: \(widths)")
        #expect(abs(widths.reduce(0, +) - 340) < 0.001)
        // Room for all at one width: every button gets it.
        #expect(CategoryButtonsLayout.levelled([50, 46, 40, 36, 60], to: 400) == Array(repeating: 80, count: 5))
        #expect(CategoryButtonsLayout.levelled([], to: 100).isEmpty)
    }

    @Test func saveNeedsAnExerciseAndAModel() {
        #expect(!MachineDraft().canSave)
        #expect(!draft(["Chest Press"], model: "  ").canSave, "the model is required (the user, 2026-12-04)")
        #expect(!draft(["  "], model: "Hammer Strength").canSave)
        #expect(draft(["Chest Press", ""], model: "Hammer Strength").canSave, "an empty extra row is ignored")
        #expect(!draft(Array(repeating: "X", count: 7), model: "M").canSave, "at most six exercises (D56)")
        #expect(!draft(Array(repeating: "X", count: 6), model: "M").canAddExercise)
    }

    @Test func anExistingNameIsThatExerciseInAnyCaseOrSpacing() throws {
        let world = try world()
        let options = try options(world)
        #expect(MachineDraft.match(.init(name: "  seated   CHEST press "), among: options) == .existing(pressID))
        #expect(MachineDraft.match(.init(name: "Chest Press"), among: options) == .new("Chest Press"))
        #expect(MachineDraft.match(.init(name: " "), among: options) == .empty)
    }

    @Test func twoExercisesSharingANameAreBothOfferedNeverTheFirst() throws {
        let world = try world()
        let twin = Exercise(name: "Seated Chest Press", isSeeded: false)
        world.context.insert(twin); try world.context.save()
        let options = try options(world)
        guard case .several(let ids) = MachineDraft.match(.init(name: "Seated Chest Press"), among: options) else {
            Issue.record("two matches must ask"); return
        }
        #expect(Set(ids) == [pressID, twin.id])
        #expect(MachineDraft.match(.init(name: "Seated Chest Press", chosenID: twin.id), among: options) == .existing(twin.id))
        #expect(MachineDraft.match(.init(name: "Seated Chest Press", chosenID: UUID()), among: options) == .several(ids),
                "a choice that is not one of them is ignored")
        #expect(MachineDraft.match(.init(name: "Chest Press", chosenID: pressID), among: options) == .new("Chest Press"),
                "a chosen id behind an edited name is ignored")
    }

    /// codex-review-03 #1: pick one of two "Press", clear the field, retype "Press": it asks again; a cosmetic edit keeps
    /// the pick.
    @Test func aRetypedSharedNameAsksAgainButACosmeticEditKeepsThePick() {
        let shoulders = ExerciseNameOption(id: UUID(), name: "Press", muscleGroup: "Shoulders")
        let chest = ExerciseNameOption(id: UUID(), name: "Press", muscleGroup: "Chest")
        let options = [shoulders, chest]
        var draft = MachineDraft()
        let row = draft.exercises[0].id
        draft.rename(row: row, to: "Press")
        draft.exercises[0].chosenID = shoulders.id // the user's pick
        #expect(MachineDraft.match(draft.exercises[0], among: options) == .existing(shoulders.id))
        draft.rename(row: row, to: "  press ")
        #expect(MachineDraft.match(draft.exercises[0], among: options) == .existing(shoulders.id), "case and spacing only")
        draft.rename(row: row, to: "")
        draft.rename(row: row, to: "Press")
        guard case .several(let ids) = MachineDraft.match(draft.exercises[0], among: options) else {
            Issue.record("the old pick came back"); return
        }
        #expect(Set(ids) == [shoulders.id, chest.id])
        draft.exercises[0].chosenID = chest.id
        #expect(MachineDraft.match(draft.exercises[0], among: options) == .existing(chest.id))
    }

    /// codex-review-03 #2: two options sharing an id (a supported store case) show the body part of the row whose name
    /// was typed, in either order; one id under one name twice is one exercise, not "several".
    @Test func aSharedIDShowsTheTypedNamesOwnBodyPart() {
        let id = UUID()
        let press = ExerciseNameOption(id: id, name: "A Press", muscleGroup: "Chest")
        let row = ExerciseNameOption(id: id, name: "Z Row", muscleGroup: "Back")
        for options in [[press, row], [row, press]] {
            #expect(MachineDraft.matchedOption(.init(name: "z row"), among: options)?.muscleGroup == "Back")
            #expect(MachineDraft.matchedOption(.init(name: "A Press"), among: options)?.muscleGroup == "Chest")
        }
        let twice = [press, ExerciseNameOption(id: id, name: "A Press", muscleGroup: "Chest")]
        #expect(MachineDraft.match(.init(name: "A Press"), among: twice) == .existing(id))
        #expect(MachineDraft.closeNames(to: .init(name: "Pre"), among: twice).count == 1, "one chip per exercise")
    }

    /// codex-review-03b #1: rows sharing an id AND a name, with different body parts, show the body part of the row a
    /// machine tap would add (`ExerciseByID`, the lowest persistent id), in either insertion and fetch order — also when
    /// a second exercise shares the name and the shared one was picked.
    @Test(arguments: [false, true]) func rowsSharingAnIDAndANameShowTheRowATapAdds(reversed: Bool) throws {
        let world = try world()
        let shared = UUID()
        let pair = [Exercise(id: shared, name: "Press", muscleGroup: "Chest"),
                    Exercise(id: shared, name: "Press", muscleGroup: "Back")]
        for exercise in reversed ? pair.reversed() : pair { world.context.insert(exercise) }
        let other = Exercise(name: "Press", muscleGroup: "Shoulders")
        world.context.insert(other)
        try world.context.save()
        let all = try world.context.fetch(FetchDescriptor<Exercise>())
        let tapped = try #require(ExerciseByID.resolve(all)[shared])
        for fetched in [all, all.reversed()] {
            let options = ExerciseNameOption.options(from: fetched)
            #expect(options.filter { $0.id == shared }.count == 1, "one option for the shared id and name")
            let picked = MachineDraft.ExerciseRow(name: "Press", chosenID: shared)
            #expect(MachineDraft.matchedOption(picked, among: options)?.muscleGroup == tapped.muscleGroup)
            guard case .several(let ids) = MachineDraft.match(.init(name: "Press"), among: options) else {
                Issue.record("two exercises are called Press"); continue
            }
            #expect(Set(ids) == [shared, other.id])
        }
    }

    @Test func closeNamesAreOfferedUnderANewName() throws {
        let options = try options(try world())
        #expect(MachineDraft.closeNames(to: .init(name: "chest"), among: options).map(\.name)
                == ["Chest Fly (Pec Deck)", "Seated Chest Press"])
        #expect(MachineDraft.closeNames(to: .init(name: "Seated Chest Press"), among: options).isEmpty, "not the exact one")
    }

    // MARK: A scan's answer

    private func answer(_ identity: String = "specific", maker: String = "Life Fitness",
                        model: String = "Insignia Series Chest Press", exercises: [UUID] = [], type: String? = nil)
        -> EquipmentIdentification {
        EquipmentIdentification(identity: identity, label: "Chest press", manufacturer: maker, modelName: model,
                                visibleText: "\(maker) \(model)", exerciseIDs: exercises, equipmentType: type)
    }

    private var names: [UUID: String] {
        [pressID: "Seated Chest Press", flyID: "Chest Fly (Pec Deck)", crossoverID: "Cable Crossover"]
    }

    @Test func aCatalogMatchFillsTheModelItsExercisesAndTypeAndLinksSilently() throws {
        let world = try world()
        let answer = answer(exercises: [flyID])
        let match = try #require(MachineDraft.catalogMatch(for: answer, among: [world.insignia], exerciseNames: []))
        let draft = MachineDraft.from(answer, catalogMatch: match, exerciseNames: names)
        #expect(draft.model == "Life Fitness Insignia Series Chest Press")
        #expect(draft.exercises.map(\.name) == ["Seated Chest Press"], "the catalog model's own exercises (D24)")
        #expect(draft.equipmentType == .selectorized)
        #expect(draft.catalogLink == .init(modelID: insigniaID, filledModel: draft.model, exerciseIDs: [pressID]))
    }

    @Test func noMatchFillsTheAIsReadingAndProposalsWithNoLink() {
        let draft = MachineDraft.from(answer(maker: "Hammer Strength", model: "Iso-Lateral Bench Press",
                                             exercises: [pressID, flyID], type: "plateLoaded"),
                                      catalogMatch: nil, exerciseNames: names)
        #expect(draft.model == "Hammer Strength Iso-Lateral Bench Press")
        #expect(draft.exercises.map(\.name) == ["Seated Chest Press", "Chest Fly (Pec Deck)"])
        #expect(draft.equipmentType == .plateLoaded)
        #expect(draft.catalogLink == nil)
    }

    @Test func nothingReadLeavesModelEmptyNotTheMovementLabel() throws {
        let generic = try answer("generic", maker: "", model: "", exercises: [pressID]).validated(allowed: [pressID])
        let draft = MachineDraft.from(generic, catalogMatch: nil, exerciseNames: names)
        #expect(draft.model.isEmpty, "“Chest press” is a movement, not who makes it")
        #expect(draft.exercises.map(\.name) == ["Seated Chest Press"])
        let uncertain = MachineDraft.from(try answer("uncertain", maker: "", model: "").validated(allowed: []),
                                          catalogMatch: nil, exerciseNames: names)
        #expect(uncertain.exercises.count == 1 && uncertain.exercises[0].name.isEmpty && uncertain.model.isEmpty)
    }

    @Test func aMakerReadWithoutAModelPrefillsTheModelButClaimsNoCatalogModel() throws {
        let read = try answer(maker: "Life Fitness", model: "").validated(allowed: [])
        #expect(read.manufacturer == "Life Fitness" && read.identity == "generic")
        #expect(MachineDraft.from(read, catalogMatch: nil, exerciseNames: names).model == "Life Fitness")
        let unread = EquipmentIdentification(identity: "specific", label: "", manufacturer: "Brand", modelName: "",
                                             visibleText: "", exerciseIDs: [])
        #expect(try unread.validated(allowed: []).manufacturer.isEmpty, "a maker not read on the machine is dropped")
    }

    @Test func anUnknownTypeGuessIsNoGuess() throws {
        #expect(try answer(type: "unknown").validated(allowed: []).equipmentType == nil)
        #expect(try answer(type: "hovercraft").validated(allowed: []).equipmentType == nil)
        #expect(try answer(type: "cable").validated(allowed: []).equipmentType == "cable")
        let old = Data(#"{"identity":"generic","label":"Press","manufacturer":"","modelName":"","visibleText":"","exerciseIDs":[]}"#.utf8)
        #expect(try JSONDecoder().decode(EquipmentIdentification.self, from: old).equipmentType == nil,
                "a server before the deploy still decodes")
    }

    @Test func aUserMadeModelIsNeverLinkedSilently() throws {
        let world = try world()
        let mine = EquipmentModel(manufacturer: "Hammer Strength", modelName: "Chest Press X", exerciseIDs: [pressID], isSeeded: false)
        world.context.insert(mine)
        #expect(MachineDraft.catalogMatch(for: answer(maker: "Hammer Strength", model: "Chest Press X"),
                                          among: [world.insignia, mine], exerciseNames: []) == nil)
    }

    @Test func theLinkHoldsOnlyWhileTheModelAndItsExercisesAreUnchanged() {
        var draft = draft(["Seated Chest Press"], model: "Life Fitness Insignia Series Chest Press")
        draft.catalogLink = .init(modelID: insigniaID, filledModel: draft.model, exerciseIDs: [pressID])
        #expect(draft.linkHolds(resolvedIDs: [pressID]))
        #expect(draft.linkHolds(resolvedIDs: [pressID, flyID]), "adding an exercise keeps it")
        #expect(!draft.linkHolds(resolvedIDs: [flyID]), "removing one of the model's exercises drops it")
        draft.model = "  life fitness insignia series chest press "
        #expect(draft.linkHolds(resolvedIDs: [pressID]), "case and spacing do not matter")
        draft.model = "Life Fitness"
        #expect(!draft.linkHolds(resolvedIDs: [pressID]), "an edited model drops it")
    }

    /// Gym logging 01 (codex-review-01 #3): in a workout's New Machine what the user changed wins over the scan's
    /// answers, in their order and with their choice; what only a search filled in, or nobody did, is the scan's.
    @Test func whatTheUserTypedWinsOverTheScan() throws {
        let world = try world()
        let answer = answer(exercises: [flyID], type: "selectorized")
        let match = try #require(MachineDraft.catalogMatch(for: answer, among: [world.insignia], exerciseNames: []))
        let scanned = MachineDraft.from(answer, catalogMatch: match, exerciseNames: names)
        var typed = draft(["Cable Crossover", "Chest Fly (Pec Deck)"], model: "Fresh Press", type: .plateLoaded)
        typed.exercises[1].chosenID = flyID
        typed.exercises.append(.init())
        let merged = scanned.filling(from: typed, openedWith: MachineDraft())
        #expect(merged.model == "Fresh Press" && merged.equipmentType == .plateLoaded)
        #expect(merged.exercises.map(\.name) == ["Cable Crossover", "Chest Fly (Pec Deck)"], "their order, no empty row")
        #expect(merged.exercises[1].chosenID == flyID)
        #expect(!merged.linkHolds(resolvedIDs: [crossoverID, flyID]), "no longer the catalog's model")

        // Only the exercises typed: the scan's Model and category stay, but the model's own exercise is not listed.
        let some = scanned.filling(from: draft(["Cable Crossover"], model: ""), openedWith: MachineDraft())
        #expect(some.model == scanned.model && some.equipmentType == .selectorized)
        #expect(!some.linkHolds(resolvedIDs: [crossoverID]))
        // Nothing typed: the scan's answers, linked.
        #expect(scanned.filling(from: MachineDraft(), openedWith: MachineDraft()).linkHolds(resolvedIDs: [pressID]))

        // A search filled Model in and the user left it: the scan read more.
        let searched = draft([], model: "Life Fitness")
        #expect(scanned.filling(from: searched, openedWith: searched).model == scanned.model)
        // Outside a workout the form only fills gaps, as before.
        #expect(scanned.filling(from: typed).model == scanned.model)
        #expect(scanned.filling(from: typed).exercises.map(\.name) == ["Seated Chest Press"])
        #expect(MachineDraft().filling(from: typed).model == "Fresh Press")
    }

    /// Gym logging 01 (codex-review-01 #2): of two gyms sharing an id the machine goes to the one on screen; when that
    /// is not known nothing is saved.
    @Test func aSharedGymIDNeverSavesAtTheOtherGym() throws {
        let world = try world()
        let twin = Gym(name: "Neighbor")
        twin.id = world.gym.id
        world.context.insert(twin)
        try world.context.save()
        let new = draft(["Brand New Move"], model: "Panatta")
        for gym in [world.gym, twin] {
            let created = try MachineCreation.create(new, at: gym.id, gymRow: gym.persistentModelID, in: world.container)
            let id = created.machineID
            let machine = try #require(try ModelContext(world.container).fetch(
                FetchDescriptor<MachineInstance>(predicate: #Predicate { $0.id == id })).first)
            #expect(machine.gym?.persistentModelID == gym.persistentModelID)
        }
        let counts = { (try ModelContext(world.container).fetchCount(FetchDescriptor<MachineInstance>()),
                        try ModelContext(world.container).fetchCount(FetchDescriptor<Exercise>())) }
        let before = try counts()
        #expect(throws: MachineCreationError.gymMissing) {
            try MachineCreation.create(self.draft(["Another New Move"], model: "Panatta"), at: twin.id, in: world.container)
        }
        // 01b #4: the gym on screen gone, its twin left: the twin is not a stand-in.
        let gone = twin.persistentModelID, id = twin.id
        world.context.delete(twin)
        try world.context.save()
        let left = try counts()
        #expect(throws: MachineCreationError.gymMissing) {
            try MachineCreation.create(self.draft(["Another New Move"], model: "Panatta"), at: id, gymRow: gone, in: world.container)
        }
        #expect(try counts() == left && before.1 == left.1, "no stray machine or exercise")
    }

    /// 01b #2: two exercises sharing an id under different names — the one a machine tap uses is saved; the other is
    /// refused with its reason, and nothing is saved.
    @Test(arguments: [true, false]) func anExerciseMixedUpWithAnotherIsRefused(zetaFirst: Bool) throws {
        let world = try world()
        let id = UUID()
        let zeta = Exercise(id: id, name: "Zeta Row", loadType: .assisted, muscleGroup: "Back")
        let alpha = Exercise(id: id, name: "Alpha Press", muscleGroup: "Chest")
        for row in zetaFirst ? [zeta, alpha] : [alpha, zeta] { world.context.insert(row); try world.context.save() }
        let count = { try ModelContext(world.container).fetchCount(FetchDescriptor<MachineInstance>()) }
        let exercises = { try ModelContext(world.container).fetchCount(FetchDescriptor<Exercise>()) }
        let before = (try count(), try exercises())
        #expect(throws: MachineCreationError.mixedUp("Zeta Row", "Alpha Press")) {
            try MachineCreation.create(self.draft(["New Move", "Zeta Row"], model: "Panatta"), at: world.gym.id, in: world.container)
        }
        #expect(try count() == before.0 && exercises() == before.1, "nothing saved")
        let created = try MachineCreation.create(draft(["Alpha Press"], model: "Panatta"), at: world.gym.id, in: world.container)
        #expect(try MachineCreation.resolve(created, in: world.context).1.map(\.name) == ["Alpha Press"])
        // Add and Log: the entry is the exercise the form showed, with its own load type.
        let gym = try #require(try world.context.fetch(FetchDescriptor<Gym>()).first { $0.id == world.gym.id })
        let workout = try WorkoutSession(context: world.context).startWorkout(at: gym)
        let (_, entry) = try MachineRecognition.logNew(created, scope: .init(gym: gym, workout: workout), workout: workout,
                                                       gym: gym, in: world.context)
        #expect(entry.exercise?.name == "Alpha Press" && entry.snapshotExerciseName == "Alpha Press")
        #expect(entry.snapshotLoadType == alpha.loadType && entry.snapshotLoadType != .assisted)
    }

    // MARK: Saving

    @Test func savesTheMachineAndANewExerciseTogether() throws {
        let world = try world()
        let created = try MachineCreation.create(draft(["Chest Press"], model: " Hammer Strength ", type: .plateLoaded),
                                                 at: world.gym.id, defaultUnit: .kg, in: world.container)
        let context = ModelContext(world.container)
        let (machine, exercises) = try MachineCreation.resolve(created, in: context)
        #expect(machine.label == "Hammer Strength" && machine.equipmentType == .plateLoaded && machine.defaultUnit == .kg)
        #expect(machine.gym?.id == world.gym.id && machine.model == nil)
        #expect(exercises.map(\.name) == ["Chest Press"])
        #expect(exercises[0].isSeeded == false && exercises[0].loadType == .weighted && exercises[0].muscleGroup == nil)
        #expect(machine.supportedExerciseIDs == exercises.map(\.id))
    }

    @Test func anExistingNameIsUsedAndTwoRowsWithOneNewNameMakeOne() throws {
        let world = try world()
        let created = try MachineCreation.create(
            draft(["seated chest press", "Incline Press", "incline  press"], model: "Nautilus"),
            at: world.gym.id, in: world.container)
        #expect(created.exerciseIDs.first == pressID)
        #expect(created.exerciseIDs.count == 2)
        let made = try ModelContext(world.container).fetch(FetchDescriptor<Exercise>()).filter { $0.name.lowercased().contains("incline") }
        #expect(made.count == 1)
    }

    @Test func twoExercisesSharingANameMustBeChosenBeforeSaving() throws {
        let world = try world()
        let twin = Exercise(name: "Seated Chest Press", isSeeded: false)
        world.context.insert(twin); try world.context.save()
        #expect(throws: MachineCreationError.chooseExercise("Seated Chest Press")) {
            try MachineCreation.create(draft(["Seated Chest Press"], model: "Panatta"), at: world.gym.id, in: world.container)
        }
        var chosen = draft(["Seated Chest Press"], model: "Panatta")
        chosen.exercises[0].chosenID = twin.id
        #expect(try MachineCreation.create(chosen, at: world.gym.id, in: world.container).exerciseIDs == [twin.id])
    }

    @Test func aFailedSaveLeavesNothingAndARetryMakesExactlyOne() throws {
        let world = try world()
        let draft = draft(["Chest Press"], model: "Hammer Strength")
        #expect(throws: SaveFailed.self) {
            try MachineCreation.create(draft, at: world.gym.id, in: world.container) { _ in throw SaveFailed() }
        }
        let after = ModelContext(world.container)
        #expect(try after.fetchCount(FetchDescriptor<MachineInstance>()) == 0)
        #expect(try after.fetch(FetchDescriptor<Exercise>()).allSatisfy { $0.name != "Chest Press" })
        _ = try MachineCreation.create(draft, at: world.gym.id, in: world.container)
        let reread = ModelContext(world.container)
        #expect(try reread.fetchCount(FetchDescriptor<MachineInstance>()) == 1)
        #expect(try reread.fetch(FetchDescriptor<Exercise>()).filter { $0.name == "Chest Press" }.count == 1)
    }

    @Test func anAttemptCreatesOnceThoughWhatFollowsFails() throws {
        var attempt = MachineAddAttempt()
        var creates = 0
        let created = MachineCreation.Created(machine: MachineInstance(label: "Saved"), exercises: [])
        #expect(throws: SaveFailed.self) {
            try attempt.run(create: { creates += 1; return created }, then: { _ in throw SaveFailed() })
        }
        let again = try attempt.run(create: { creates += 1; return created }, then: { $0 })
        #expect(creates == 1 && again == created)
    }

    @Test func aLinkedMachineTakesTheCatalogModelAndOffersExtraExercisesHere() throws {
        let world = try world()
        var linked = draft(["Seated Chest Press", "Chest Fly (Pec Deck)"], model: "Life Fitness Insignia Series Chest Press")
        linked.catalogLink = .init(modelID: insigniaID, filledModel: linked.model, exerciseIDs: [pressID])
        let created = try MachineCreation.create(linked, at: world.gym.id, in: world.container)
        let context = ModelContext(world.container)
        let (machine, _) = try MachineCreation.resolve(created, in: context)
        #expect(machine.model?.id == insigniaID)
        #expect(machine.recognizedExerciseIDs.isEmpty, "the model's list is the machine's (D24)")
        #expect(try MachineExerciseLinking(context: context).offeredIDs(on: machine).contains(flyID),
                "the extra exercise is offered at this machine (D93)")
        #expect(machine.shownEquipmentType == .selectorized)

        var edited = linked
        edited.model = "Life Fitness"
        let unlinked = try MachineCreation.create(edited, at: world.gym.id, in: world.container)
        let (plain, _) = try MachineCreation.resolve(unlinked, in: context)
        #expect(plain.model == nil && plain.recognizedExerciseIDs == [pressID, flyID])
    }

    // MARK: The line under a machine's name

    @Test func aModelLessMachineSaysItsExercisesAndANameIsNotRepeated() {
        #expect(MachineSubtitle.text(label: "Hammer Strength", modelName: nil, exerciseNames: ["Chest Press"]) == "Chest Press")
        #expect(MachineSubtitle.text(label: "Hammer Strength", modelName: nil, exerciseNames: []) == "No model")
        #expect(MachineSubtitle.text(label: "Life Fitness Insignia Series Chest Press",
                                     modelName: "Life Fitness Insignia Series Chest Press", exerciseNames: []) == nil)
        #expect(MachineSubtitle.text(label: "Chest Press", modelName: "Life Fitness Insignia Series Chest Press",
                                     exerciseNames: []) == "Life Fitness Insignia Series Chest Press")
    }

    @Test func aMovementOnlyModelNameIsNeverLinkedAndAMakerReadUnderGenericIsKept() throws {
        let world = try world()
        let movement = EquipmentModel(manufacturer: "Life Fitness", modelName: "Seated Chest Press", isSeeded: true)
        world.context.insert(movement)
        #expect(MachineDraft.catalogMatch(for: answer(model: "Seated Chest Press"), among: [movement],
                                          exerciseNames: ["Seated Chest Press"]) == nil, "D56: a movement is not a model")
        let generic = EquipmentIdentification(identity: "generic", label: "Chest press", manufacturer: "Life Fitness",
                                               modelName: "", visibleText: "LIFE FITNESS", exerciseIDs: [])
        #expect(try generic.validated(allowed: []).manufacturer == "Life Fitness", "the server's generic-with-a-brand answer")
        var uncertain = generic; uncertain.identity = "uncertain"
        #expect(try uncertain.validated(allowed: []).manufacturer.isEmpty)
    }

    @Test func theBackupCarriesTheMachinesCategoryAndAV16FileStillDecodes() throws {
        let world = try world()
        let created = try MachineCreation.create(draft(["Chest Press"], model: "Hammer Strength", type: .plateLoaded),
                                                 at: world.gym.id, in: world.container)
        let snapshot = try ExportCollector().snapshot(from: ModelContext(world.container))
        #expect(snapshot.schemaVersion == 19)
        let machine = try #require(snapshot.machines.first { $0.id == created.machineID })
        #expect(machine.equipmentType == .plateLoaded && machine.label == "Hammer Strength")
        let encoded = try JSONEncoder().encode(machine)
        var object = try #require(try JSONSerialization.jsonObject(with: encoded) as? [String: Any])
        object.removeValue(forKey: "equipmentType")
        let v16 = try JSONDecoder().decode(ExportSnapshot.Machine.self, from: JSONSerialization.data(withJSONObject: object))
        #expect(v16.equipmentType == nil)
    }

    @Test func aFailureAfterTheSaveSaysTheMachineWasSaved() {
        #expect(MachineCreation.failureText(SaveFailed(), saved: false) == "The machine couldn’t be saved. Try again.")
        #expect(MachineCreation.failureText(SaveFailed(), saved: true)
                == "The machine was saved but couldn’t be opened. Try again.")
        #expect(MachineCreation.failureText(MachineCreationError.chooseExercise("Row"), saved: false)
                == "Choose which “Row” you mean.")
    }

    // MARK: codex-review-01

    /// #1: Add and Log's workout insertion undoes itself on a failed save — nothing pending to be written later, the
    /// workout's other pending edit kept, and a retry adds exactly one entry and one set.
    @Test func aFailedWorkoutLogLeavesNoEntryAndARetryAddsOne() throws {
        let world = try world()
        let workout = Workout(startedAt: .now)
        world.context.insert(workout)
        try world.context.save()
        let created = try MachineCreation.create(draft(["Chest Press"], model: "Hammer Strength"),
                                                 at: world.gym.id, in: world.container)
        let (machine, exercises) = try MachineCreation.resolve(created, in: world.context)
        workout.notes = "pending edit"
        let session = WorkoutSession(context: world.context)
        #expect(throws: SaveFailed.self) {
            try session.addEntry(for: exercises[0], to: workout, machine: machine) { _ in throw SaveFailed() }
        }
        #expect(try world.context.fetchCount(FetchDescriptor<ExerciseEntry>()) == 0)
        #expect(try world.context.fetchCount(FetchDescriptor<SetRecord>()) == 0)
        #expect((workout.entries ?? []).isEmpty)
        #expect(workout.notes == "pending edit", "an unrelated pending edit is not rolled back")
        _ = try session.addEntry(for: exercises[0], to: workout, machine: machine)
        let reread = ModelContext(world.container)
        #expect(try reread.fetchCount(FetchDescriptor<ExerciseEntry>()) == 1)
        #expect(try reread.fetchCount(FetchDescriptor<SetRecord>()) == 1)
        #expect(try reread.fetchCount(FetchDescriptor<MachineInstance>()) == 1)
    }

    /// #3: a catalog model listing more than six exercises keeps its whole list and its link when left untouched.
    @Test func aCatalogModelWithEightExercisesKeepsThemAllAndItsLink() throws {
        let world = try world()
        let ids = (0..<8).map { UUID(uuidString: String(format: "AAAAAAAA-0000-4000-8000-0000000007%02d", $0))! }
        for (index, id) in ids.enumerated() { world.context.insert(Exercise(id: id, name: "Cage move \(index)", isSeeded: true)) }
        let cage = EquipmentModel(manufacturer: "Hoist", modelName: "MotionCage Package 1 MC-7001", exerciseIDs: ids,
                                  equipmentType: .cable, isSeeded: true)
        world.context.insert(cage)
        try world.context.save()
        let names = Dictionary(uniqueKeysWithValues: ids.enumerated().map { ($0.element, "Cage move \($0.offset)") })
        let read = answer(maker: "Hoist", model: "MotionCage Package 1 MC-7001", exercises: Array(ids.prefix(3)))
        let match = try #require(MachineDraft.catalogMatch(for: read, among: [cage], exerciseNames: []))
        let draft = MachineDraft.from(read, catalogMatch: match, exerciseNames: names)
        #expect(draft.exercises.count == 8 && draft.exerciseCapacity == 8)
        #expect(draft.canSave && !draft.canAddExercise)
        #expect(draft.linkHolds(resolvedIDs: ids))
        let created = try MachineCreation.create(draft, at: world.gym.id, in: world.container)
        let (machine, _) = try MachineCreation.resolve(created, in: ModelContext(world.container))
        #expect(machine.model?.id == cage.id)
        #expect(machine.supportedExerciseIDs == ids)

        let proposals = MachineDraft.from(answer(maker: "Nobody", model: "X1", exercises: ids), catalogMatch: nil,
                                          exerciseNames: names)
        #expect(proposals.exercises.count == MachineDraft.exerciseLimit, "the AI's own proposals stay at six")
    }
}
