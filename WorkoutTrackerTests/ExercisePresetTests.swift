import Foundation
import SwiftData
import Testing

@testable import WorkoutTracker

// Exercise presets (D36–D38) — the rules that decide which sets are comparable
// to which. A preset that splits records is only as good as its boundaries: get
// them wrong and a wide-grip PR quietly becomes a narrow-grip PR, which is the
// same class of damage as attaching a set to the wrong machine (D23).

struct ExercisePresetTests {

    // MARK: - Naming rules (pure)

    @Test func namesAreTrimmedAndDuplicatesRejectedCaseInsensitively() {
        #expect(ExercisePresets.cleanedName("  Wide grip \n") == "Wide grip")
        let existing = ["Wide grip", "Narrow grip"]
        #expect(ExercisePresets.isDuplicate("wide grip", among: existing))
        #expect(ExercisePresets.isDuplicate("  WIDE   GRIP  ", among: existing))
        #expect(!ExercisePresets.isDuplicate("Neutral grip", among: existing))
        // Two presets that read identically would split a rep-count table
        // across rows the user cannot tell apart.
        #expect(!ExercisePresets.isValid("wide grip", existing: existing))
        #expect(!ExercisePresets.isValid("   ", existing: existing))
        #expect(ExercisePresets.isValid("Single leg", existing: existing))
    }

    @Test func orderingAppendsAndRenumbers() {
        #expect(ExercisePresets.nextOrder(after: []) == 0)
        #expect(ExercisePresets.nextOrder(after: [0, 1, 2]) == 3)
        // Gaps do not confuse it — a delete leaves them behind.
        #expect(ExercisePresets.nextOrder(after: [0, 5]) == 6)
        #expect(ExercisePresets.renumbered(3) == [0, 1, 2])
    }

    // MARK: - Rig

    private struct Rig {
        var context: ModelContext
        var session: WorkoutSession
        var gym: Gym
        var machine: MachineInstance
        var exercise: Exercise
        var wide: ExercisePreset
        var narrow: ExercisePreset
    }

    private func makeRig() throws -> Rig {
        let schema = WorkoutTrackerStore.schema
        let container = try ModelContainer(
            for: schema,
            configurations: [ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)])
        let context = ModelContext(container)

        let exercise = Exercise(name: "Seated Cable Row", loadType: .weighted)
        let wide = ExercisePreset(name: "Wide grip", order: 0, exercise: exercise)
        let narrow = ExercisePreset(name: "Narrow grip", order: 1, exercise: exercise)
        let model = EquipmentModel(
            manufacturer: "Life Fitness", modelName: "Insignia Row",
            exerciseIDs: [exercise.id])
        let gym = Gym(name: "Gold's", defaultUnit: .kg)
        let machine = MachineInstance(label: "Cable Row #2", gym: gym, model: model)
        for object in [exercise, wide, narrow, model, gym, machine] as [any PersistentModel] {
            context.insert(object)
        }
        try context.save()
        return Rig(
            context: context, session: WorkoutSession(context: context),
            gym: gym, machine: machine, exercise: exercise, wide: wide, narrow: narrow)
    }

    @discardableResult
    private func logSet(
        _ rig: Rig, on entry: ExerciseEntry, weight: Double, reps: Int, at date: Date
    ) throws -> SetRecord {
        let set = try #require(WorkoutSession.orderedSets(of: entry).last { $0.completedAt == nil })
        try rig.session.commitWeight(String(weight), for: set)
        try rig.session.commitReps(String(reps), for: set)
        try rig.session.toggleCompletion(of: set, at: date)
        return set
    }

    // MARK: - The machine's usual preset (D38)

    @Test func aNewEntryArrivesOnTheMachinesUsualPreset() throws {
        let rig = try makeRig()
        rig.machine.defaultPresetID = rig.narrow.id
        try rig.context.save()

        let workout = try rig.session.startWorkout(at: rig.gym, on: .now)
        let entry = try rig.session.addEntry(
            for: rig.exercise, to: workout, machine: rig.machine)
        #expect(entry.preset?.id == rig.narrow.id)
    }

    /// A stale default — the preset was deleted, or belongs to another exercise
    /// — must degrade to "none chosen", never attach someone else's variation.
    @Test func aStaleUsualPresetDegradesToNone() throws {
        let rig = try makeRig()
        let other = Exercise(name: "Leg Press", loadType: .weighted)
        let foreign = ExercisePreset(name: "Single leg", order: 0, exercise: other)
        rig.context.insert(other)
        rig.context.insert(foreign)
        rig.machine.defaultPresetID = foreign.id
        try rig.context.save()

        let workout = try rig.session.startWorkout(at: rig.gym, on: .now)
        let entry = try rig.session.addEntry(
            for: rig.exercise, to: workout, machine: rig.machine)
        #expect(entry.preset == nil, "another exercise's preset must not attach")
    }

    // MARK: - Freezing and splitting (D19 + D36)

    @Test func switchingPresetBeforeAnySetJustSwitches() throws {
        let rig = try makeRig()
        let workout = try rig.session.startWorkout(at: rig.gym, on: .now)
        let entry = try rig.session.addEntry(
            for: rig.exercise, to: workout, machine: rig.machine)

        let same = try rig.session.choosePreset(rig.wide, for: entry)
        #expect(same === entry, "a draft entry changes in place")
        #expect(entry.preset?.id == rig.wide.id)
        #expect(WorkoutSession.orderedEntries(of: workout).count == 1)
    }

    /// The rule that protects history: once a set is logged, its snapshot says
    /// which variation it was. Changing handles afterwards is a new entry.
    @Test func switchingPresetAfterASetStartsANewEntry() throws {
        let rig = try makeRig()
        let start = Date(timeIntervalSince1970: 1_000_000)
        let workout = try rig.session.startWorkout(at: rig.gym, on: start)
        let entry = try rig.session.addEntry(
            for: rig.exercise, to: workout, machine: rig.machine)
        try rig.session.choosePreset(rig.wide, for: entry)
        try logSet(rig, on: entry, weight: 70, reps: 8, at: start.addingTimeInterval(60))

        let switched = try rig.session.choosePreset(rig.narrow, for: entry)
        #expect(switched !== entry, "a frozen entry splits rather than relabelling")
        #expect(switched.preset?.id == rig.narrow.id)
        #expect(entry.snapshotPresetID == rig.wide.id, "the logged set keeps its variation")
        #expect(entry.snapshotPresetName == "Wide grip")

        let entries = WorkoutSession.orderedEntries(of: workout)
        #expect(entries.count == 2)
        #expect(entries.map(\.order) == [0, 1])
        // Completed work stays behind; the fresh entry starts empty.
        #expect(WorkoutSession.orderedSets(of: entry).count == 1)
        #expect(WorkoutSession.orderedSets(of: switched).allSatisfy { $0.completedAt == nil })
    }

    @Test func theSnapshotRecordsThePresetAtFirstCompletion() throws {
        let rig = try makeRig()
        let start = Date(timeIntervalSince1970: 2_000_000)
        let workout = try rig.session.startWorkout(at: rig.gym, on: start)
        let entry = try rig.session.addEntry(
            for: rig.exercise, to: workout, machine: rig.machine)
        try rig.session.choosePreset(rig.wide, for: entry)
        #expect(entry.snapshotPresetID == nil, "nothing is frozen until a set completes")

        try logSet(rig, on: entry, weight: 70, reps: 8, at: start.addingTimeInterval(60))
        #expect(entry.snapshotPresetID == rig.wide.id)

        // Renaming afterwards must not rewrite what history says (D23).
        rig.wide.name = "Wide (V-bar)"
        try rig.context.save()
        #expect(entry.snapshotPresetName == "Wide grip")
        #expect(entry.snapshotEquipmentLabel.contains("Wide grip"))
    }

    // MARK: - Records and prefill (D36)

    /// The point of the whole feature: two variations of one movement on one
    /// machine keep separate bests.
    @Test func recordsDoNotCrossPresets() throws {
        let rig = try makeRig()
        let start = Date(timeIntervalSince1970: 3_000_000)
        let workout = try rig.session.startWorkout(at: rig.gym, on: start)

        let wideEntry = try rig.session.addEntry(
            for: rig.exercise, to: workout, machine: rig.machine)
        try rig.session.choosePreset(rig.wide, for: wideEntry)
        try logSet(rig, on: wideEntry, weight: 70, reps: 8, at: start.addingTimeInterval(60))

        let narrowEntry = try rig.session.choosePreset(rig.narrow, for: wideEntry)
        try logSet(rig, on: narrowEntry, weight: 90, reps: 8, at: start.addingTimeInterval(300))

        let inputs = try rig.context.fetch(FetchDescriptor<SetRecord>())
            .filter { $0.completedAt != nil }
            .map { set in
                RecordSetInput(
                    loadType: .weighted,
                    exerciseID: set.entry?.snapshotExerciseID ?? UUID(),
                    machineID: set.entry?.snapshotMachineID,
                    modelID: set.entry?.snapshotModelID,
                    presetID: set.entry?.snapshotPresetID,
                    setType: set.type, reps: set.reps,
                    weightValue: set.weightValue, weightUnit: set.weightUnit,
                    normalizedKg: set.normalizedKg, completedAt: set.completedAt)
            }
        let grouped = RecordsMath.grouped(inputs)

        let wideKey = RecordGroupKey.machine(rig.machine.id, preset: rig.wide.id)
        let narrowKey = RecordGroupKey.machine(rig.machine.id, preset: rig.narrow.id)
        #expect(grouped[wideKey]?.count == 1)
        #expect(grouped[narrowKey]?.count == 1)
        #expect(
            RecordsMath.repCountBests(among: grouped[wideKey] ?? [], loadType: .weighted)[8]?
                .normalizedKg == 70,
            "the wide-grip table must not inherit the narrow-grip 90")
        #expect(
            RecordsMath.repCountBests(among: grouped[narrowKey] ?? [], loadType: .weighted)[8]?
                .normalizedKg == 90)
        // Volume is a whole-workout number and still counts everything.
        #expect(abs(RecordsMath.totalVolumeKg(among: inputs) - (70 * 8 + 90 * 8)) < 1e-9)
    }

    /// The service is the owner of D37, not whichever view calls it: a preset
    /// from another exercise must never attach, or it would be snapshotted and
    /// grouped as if it belonged (codex-review, finding 4).
    @Test func aPresetFromAnotherExerciseIsRefused() throws {
        let rig = try makeRig()
        let other = Exercise(name: "Leg Press", loadType: .weighted)
        let foreign = ExercisePreset(name: "Single leg", order: 0, exercise: other)
        rig.context.insert(other)
        rig.context.insert(foreign)
        try rig.context.save()

        let workout = try rig.session.startWorkout(at: rig.gym, on: .now)
        let entry = try rig.session.addEntry(
            for: rig.exercise, to: workout, machine: rig.machine)
        try rig.session.choosePreset(foreign, for: entry)
        #expect(entry.preset == nil, "a Leg Press variation cannot be attached to a Row")

        // And it cannot ride across an equipment change either.
        try rig.session.choosePreset(rig.wide, for: entry)
        let moved = try rig.session.chooseEquipment(
            for: entry, machine: nil, freeWeightTag: .cable)
        #expect(moved.preset?.id == rig.wide.id, "a valid preset does follow the user")
    }

    /// Prefill writes into the draft row, so a variation change leaves last
    /// session's numbers sitting in the inputs one tap from being logged as
    /// this variation (codex-review, finding 3).
    @Test func switchingPresetDropsValuesInheritedFromTheOtherOne() throws {
        let rig = try makeRig()
        let firstStart = Date(timeIntervalSince1970: 5_000_000)
        let first = try rig.session.startWorkout(at: rig.gym, on: firstStart)
        let wideEntry = try rig.session.addEntry(
            for: rig.exercise, to: first, machine: rig.machine)
        try rig.session.choosePreset(rig.wide, for: wideEntry)
        try logSet(rig, on: wideEntry, weight: 70, reps: 8, at: firstStart.addingTimeInterval(60))
        _ = try rig.session.finish(first, at: firstStart.addingTimeInterval(600))

        // Next session: the wide-grip row prefills, then the user switches grip
        // before logging anything.
        let second = try rig.session.startWorkout(
            at: rig.gym, on: firstStart.addingTimeInterval(86_400))
        let entry = try rig.session.addEntry(
            for: rig.exercise, to: second, machine: rig.machine)
        try rig.session.choosePreset(rig.wide, for: entry)
        let row = try #require(WorkoutSession.orderedSets(of: entry).first)
        let history = PerformanceHistory(context: rig.context)
        let candidate = try #require(try history.prefill(for: row))
        try history.applyPrefill(candidate, to: row, isDirty: false)
        #expect(row.weightValue == 70)

        try rig.session.choosePreset(rig.narrow, for: entry)
        #expect(row.weightValue == nil, "wide-grip numbers must not stand in a narrow-grip row")
        #expect(row.reps == nil)
        #expect(row.prefilledAt == nil)
    }

    /// …but what the user typed is theirs, and a context change must not eat it.
    @Test func switchingPresetKeepsWhatTheUserTyped() throws {
        let rig = try makeRig()
        let workout = try rig.session.startWorkout(at: rig.gym, on: .now)
        let entry = try rig.session.addEntry(
            for: rig.exercise, to: workout, machine: rig.machine)
        try rig.session.choosePreset(rig.wide, for: entry)
        let row = try #require(WorkoutSession.orderedSets(of: entry).first)
        try rig.session.commitWeight("62.5", for: row)
        try rig.session.commitReps("6", for: row)

        try rig.session.choosePreset(rig.narrow, for: entry)
        #expect(row.weightValue == 62.5, "the user's own numbers survive the switch")
        #expect(row.reps == 6)
    }

    /// The split moves drafts — and the values they inherited from the old
    /// variation stay behind with it.
    @Test func aSplitMovesDraftRowsWithoutTheirInheritedValues() throws {
        let rig = try makeRig()
        let start = Date(timeIntervalSince1970: 6_000_000)
        let workout = try rig.session.startWorkout(at: rig.gym, on: start)
        let entry = try rig.session.addEntry(
            for: rig.exercise, to: workout, machine: rig.machine)
        try rig.session.choosePreset(rig.wide, for: entry)
        try logSet(rig, on: entry, weight: 70, reps: 8, at: start.addingTimeInterval(60))
        // Carry-forward seeds the next row with the wide-grip numbers.
        let carried = try rig.session.addSet(to: entry)
        #expect(carried.weightValue == 70)
        #expect(carried.prefilledAt != nil)

        let switched = try rig.session.choosePreset(rig.narrow, for: entry)
        let moved = WorkoutSession.orderedSets(of: switched)
        #expect(moved.count == 1, "the draft row moves across")
        #expect(moved.first?.id == carried.id)
        #expect(moved.first?.weightValue == nil, "but not the wide-grip weight it inherited")
        #expect(WorkoutSession.orderedSets(of: entry).count == 1, "the logged set stays put")
    }

    /// A preset hangs off a *seeded* exercise, and the catalog reconciler
    /// rewrites seeded rows on every version bump (D24). The user's presets are
    /// user data on a catalog row — the same shape D27 protects for
    /// user-created exercises linked to seeded models — so they must survive.
    @Test func presetsOnASeededExerciseSurviveACatalogBump() throws {
        let schema = WorkoutTrackerStore.schema
        let container = try ModelContainer(
            for: schema,
            configurations: [ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)])
        let context = ModelContext(container)
        let catalog = try SeedCatalog.bundled()
        try CatalogSeeder.reconcile(catalog, in: context)

        let seeded = try #require(
            try context.fetch(FetchDescriptor<Exercise>()).first { $0.isSeeded })
        let preset = ExercisePreset(name: "Wide grip", order: 0, exercise: seeded)
        context.insert(preset)
        try context.save()

        // Same content, a later version — the path that rewrites allowlisted
        // fields on every seeded row.
        var bumped = catalog
        bumped.version = catalog.version + 1
        try CatalogSeeder.reconcile(bumped, in: context)

        let after = try #require(
            try context.fetch(FetchDescriptor<Exercise>()).first { $0.id == seeded.id })
        #expect(
            (after.presets ?? []).map(\.name) == ["Wide grip"],
            "the user's preset must not be swept away by a catalog update")
    }

    /// Finding 7: the record test only checked the machine key with named
    /// presets. Every layer's key, and the `nil` group, matter just as much.
    @Test func everyGroupKeyCarriesThePresetIncludingNone() throws {
        let rig = try makeRig()
        let start = Date(timeIntervalSince1970: 7_000_000)
        let workout = try rig.session.startWorkout(at: rig.gym, on: start)

        let none = try rig.session.addEntry(
            for: rig.exercise, to: workout, machine: rig.machine)
        try logSet(rig, on: none, weight: 50, reps: 10, at: start.addingTimeInterval(60))
        let wide = try rig.session.choosePreset(rig.wide, for: none)
        try logSet(rig, on: wide, weight: 70, reps: 10, at: start.addingTimeInterval(300))

        let inputs = try rig.context.fetch(FetchDescriptor<SetRecord>())
            .filter { $0.completedAt != nil }
            .map { set in
                RecordSetInput(
                    loadType: .weighted,
                    exerciseID: set.entry?.snapshotExerciseID ?? UUID(),
                    machineID: set.entry?.snapshotMachineID,
                    modelID: set.entry?.snapshotModelID,
                    presetID: set.entry?.snapshotPresetID,
                    setType: set.type, reps: set.reps,
                    weightValue: set.weightValue, weightUnit: set.weightUnit,
                    normalizedKg: set.normalizedKg, completedAt: set.completedAt)
            }
        let grouped = RecordsMath.grouped(inputs)
        let modelID = try #require(rig.machine.model?.id)

        // Machine, model and exercise keys all separate the two, and "no
        // preset" is its own group rather than a catch-all.
        #expect(grouped[.machine(rig.machine.id, preset: nil)]?.count == 1)
        #expect(grouped[.machine(rig.machine.id, preset: rig.wide.id)]?.count == 1)
        #expect(grouped[.model(modelID, preset: nil)]?.count == 1)
        #expect(grouped[.model(modelID, preset: rig.wide.id)]?.count == 1)
        #expect(grouped[.exercise(rig.exercise.id, preset: nil)]?.count == 1)
        #expect(grouped[.exercise(rig.exercise.id, preset: rig.wide.id)]?.count == 1)
        // Free-weight keys carry it too, on a machineless entry.
        let free = try rig.session.addEntry(
            for: rig.exercise, to: workout, freeWeightTag: .dumbbell)
        try rig.session.choosePreset(rig.narrow, for: free)
        try logSet(rig, on: free, weight: 30, reps: 12, at: start.addingTimeInterval(600))
        let freeInput = try #require(
            try rig.context.fetch(FetchDescriptor<SetRecord>())
                .first { $0.entry?.snapshotFreeWeightTag == .dumbbell })
        let keys = RecordsMath.groupKeys(for: RecordSetInput(
            loadType: .weighted,
            exerciseID: rig.exercise.id,
            freeWeightTag: .dumbbell,
            presetID: freeInput.entry?.snapshotPresetID,
            setType: .working, reps: 12, weightValue: 30, weightUnit: .kg,
            normalizedKg: 30, completedAt: freeInput.completedAt))
        #expect(keys.contains(
            .freeWeight(exerciseID: rig.exercise.id, tag: .dumbbell, preset: rig.narrow.id)))
        #expect(!keys.contains(
            .freeWeight(exerciseID: rig.exercise.id, tag: .dumbbell, preset: nil)))
    }

    /// All three previous-performance layers are scoped to the variation, not
    /// just layer one (codex-review, finding 2).
    @Test func everyPerformanceLayerIsScopedToTheVariation() throws {
        let rig = try makeRig()
        let start = Date(timeIntervalSince1970: 8_000_000)

        // A wide-grip session at *another* gym on the same model, plus a
        // pre-preset session here — neither should surface for narrow grip.
        let elsewhere = Gym(name: "Other Gym", defaultUnit: .kg)
        let elsewhereMachine = MachineInstance(
            label: "Row", gym: elsewhere, model: rig.machine.model)
        rig.context.insert(elsewhere)
        rig.context.insert(elsewhereMachine)
        try rig.context.save()

        let away = try rig.session.startWorkout(at: elsewhere, on: start)
        let awayEntry = try rig.session.addEntry(
            for: rig.exercise, to: away, machine: elsewhereMachine)
        try rig.session.choosePreset(rig.wide, for: awayEntry)
        try logSet(rig, on: awayEntry, weight: 65, reps: 8, at: start.addingTimeInterval(60))
        _ = try rig.session.finish(away, at: start.addingTimeInterval(600))

        let home = try rig.session.startWorkout(
            at: rig.gym, on: start.addingTimeInterval(86_400))
        let narrowEntry = try rig.session.addEntry(
            for: rig.exercise, to: home, machine: rig.machine)
        try rig.session.choosePreset(rig.narrow, for: narrowEntry)

        let history = PerformanceHistory(context: rig.context)
        let summary = try history.summary(for: narrowEntry)
        for layer in summary.layers {
            #expect(
                layer.snapshot == nil,
                "\(layer.kind) surfaced a wide-grip session for a narrow-grip entry")
        }
    }

    /// Prefill is the sharp end of D36: seeding a narrow-grip row with
    /// wide-grip numbers asserts a comparability the app exists to deny.
    @Test func prefillDoesNotCrossPresets() throws {
        let rig = try makeRig()
        let firstStart = Date(timeIntervalSince1970: 4_000_000)
        let first = try rig.session.startWorkout(at: rig.gym, on: firstStart)
        let wideEntry = try rig.session.addEntry(
            for: rig.exercise, to: first, machine: rig.machine)
        try rig.session.choosePreset(rig.wide, for: wideEntry)
        try logSet(rig, on: wideEntry, weight: 70, reps: 8, at: firstStart.addingTimeInterval(60))
        _ = try rig.session.finish(first, at: firstStart.addingTimeInterval(600))

        let second = try rig.session.startWorkout(
            at: rig.gym, on: firstStart.addingTimeInterval(86_400))
        let narrowEntry = try rig.session.addEntry(
            for: rig.exercise, to: second, machine: rig.machine)
        try rig.session.choosePreset(rig.narrow, for: narrowEntry)

        let previous = PerformanceHistory(context: rig.context)
        let narrowRow = try #require(WorkoutSession.orderedSets(of: narrowEntry).first)
        #expect(
            try previous.prefill(for: narrowRow) == nil,
            "narrow grip has no history to prefill from")

        let wideAgain = try rig.session.addEntry(
            for: rig.exercise, to: second, machine: rig.machine)
        try rig.session.choosePreset(rig.wide, for: wideAgain)
        let wideRow = try #require(WorkoutSession.orderedSets(of: wideAgain).first)
        let widePrefill = try previous.prefill(for: wideRow)
        #expect(widePrefill?.weightValue == 70, "wide grip prefills from wide grip")
    }

    // MARK: - Added mid-workout; sets already logged under None (exercise-presets 05, D95)

    private func groupedRecords(_ rig: Rig) throws -> [RecordGroupKey: [RecordSetInput]] {
        let inputs = try rig.context.fetch(FetchDescriptor<SetRecord>())
            .filter { $0.completedAt != nil }
            .map { set in
                RecordSetInput(
                    loadType: .weighted,
                    exerciseID: set.entry?.snapshotExerciseID ?? UUID(),
                    machineID: set.entry?.snapshotMachineID,
                    modelID: set.entry?.snapshotModelID,
                    presetID: set.entry?.snapshotPresetID,
                    setType: set.type, reps: set.reps,
                    weightValue: set.weightValue, weightUnit: set.weightUnit,
                    normalizedKg: set.normalizedKg, completedAt: set.completedAt)
            }
        return RecordsMath.grouped(inputs)
    }

    /// A preset created during the workout (the card's "⋯" → Add Preset…) is a record scope of its own, like any other.
    @Test func aPresetCreatedMidWorkoutIsItsOwnRecordScope() throws {
        let rig = try makeRig()
        let start = Date(timeIntervalSince1970: 8_000_000)
        let workout = try rig.session.startWorkout(at: rig.gym, on: start)
        let entry = try rig.session.addEntry(for: rig.exercise, to: workout, machine: rig.machine)
        let vBar = ExercisePreset(name: "V-bar", order: 2, exercise: rig.exercise)
        rig.context.insert(vBar)
        try rig.context.save()

        #expect(!WorkoutSession.asksToAdoptLoggedSets(entry), "nothing logged yet: no question")
        let same = try rig.session.choosePreset(vBar, for: entry)
        #expect(same === entry)
        try logSet(rig, on: entry, weight: 60, reps: 10, at: start.addingTimeInterval(60))

        let grouped = try groupedRecords(rig)
        #expect(grouped[.machine(rig.machine.id, preset: vBar.id)]?.count == 1)
        #expect(grouped[.exercise(rig.exercise.id, preset: vBar.id)]?.count == 1)
        #expect(grouped[.machine(rig.machine.id, preset: nil)] == nil)
    }

    /// Option B, "Yes": the sets already logged under None were this preset, so the entry — snapshot included — moves
    /// to it in place, and their records go with them. The draft carried from the adopted set keeps its numbers.
    @Test func yesFilesTheSetsAlreadyLoggedUnderTheNewPreset() throws {
        let rig = try makeRig()
        let start = Date(timeIntervalSince1970: 9_000_000)
        let workout = try rig.session.startWorkout(at: rig.gym, on: start)
        let entry = try rig.session.addEntry(for: rig.exercise, to: workout, machine: rig.machine)
        try logSet(rig, on: entry, weight: 70, reps: 8, at: start.addingTimeInterval(60))
        let carried = try rig.session.addSet(to: entry)
        #expect(carried.prefilledAt != nil)
        #expect(WorkoutSession.asksToAdoptLoggedSets(entry))

        #expect(try rig.session.adoptPreset(rig.wide, forLoggedSetsOf: entry))
        #expect(entry.preset?.id == rig.wide.id)
        #expect(entry.snapshotPresetID == rig.wide.id)
        #expect(entry.snapshotPresetName == "Wide grip")
        #expect(WorkoutSession.orderedEntries(of: workout).count == 1, "no second card")
        #expect(WorkoutSession.orderedSets(of: entry).count == 2)
        #expect(carried.weightValue == 70, "carried from the set just adopted: still evidence (codex-review-05 #4)")
        #expect(carried.reps == 8)
        #expect(carried.prefilledAt != nil, "still inherited, not typed")
        #expect(!WorkoutSession.asksToAdoptLoggedSets(entry), "asked once")

        let grouped = try groupedRecords(rig)
        #expect(grouped[.machine(rig.machine.id, preset: rig.wide.id)]?.count == 1)
        #expect(grouped[.machine(rig.machine.id, preset: nil)] == nil)
    }

    /// …and "last time" and prefill follow the moved sets into the next session.
    @Test func setsMovedToAPresetPrefillThatPresetNextTime() throws {
        let rig = try makeRig()
        let start = Date(timeIntervalSince1970: 10_000_000)
        let first = try rig.session.startWorkout(at: rig.gym, on: start)
        let entry = try rig.session.addEntry(for: rig.exercise, to: first, machine: rig.machine)
        try logSet(rig, on: entry, weight: 70, reps: 8, at: start.addingTimeInterval(60))
        try rig.session.adoptPreset(rig.wide, forLoggedSetsOf: entry)
        _ = try rig.session.finish(first, at: start.addingTimeInterval(600))

        let second = try rig.session.startWorkout(at: rig.gym, on: start.addingTimeInterval(86_400))
        let history = PerformanceHistory(context: rig.context)
        let none = try rig.session.addEntry(for: rig.exercise, to: second, machine: rig.machine)
        let noneRow = try #require(WorkoutSession.orderedSets(of: none).first)
        #expect(try history.prefill(for: noneRow) == nil, "None no longer has those sets")
        let wide = try rig.session.addEntry(for: rig.exercise, to: second, machine: rig.machine)
        try rig.session.choosePreset(rig.wide, for: wide)
        let wideRow = try #require(WorkoutSession.orderedSets(of: wide).first)
        #expect(try history.prefill(for: wideRow)?.weightValue == 70)
    }

    /// D36 still holds everywhere else: only sets under None can be adopted, only on a logged entry, only a preset of
    /// this exercise. Each refusal changes nothing.
    @Test func adoptingIsRefusedOutsideNone() throws {
        let rig = try makeRig()
        let start = Date(timeIntervalSince1970: 11_000_000)
        let workout = try rig.session.startWorkout(at: rig.gym, on: start)

        let draft = try rig.session.addEntry(for: rig.exercise, to: workout, machine: rig.machine)
        #expect(!WorkoutSession.asksToAdoptLoggedSets(draft))
        #expect(try !rig.session.adoptPreset(rig.wide, forLoggedSetsOf: draft))
        #expect(draft.preset == nil, "a draft takes a preset through choosePreset, not this")

        try rig.session.choosePreset(rig.wide, for: draft)
        try logSet(rig, on: draft, weight: 70, reps: 8, at: start.addingTimeInterval(60))
        #expect(!WorkoutSession.asksToAdoptLoggedSets(draft), "wide-grip sets are never relabelled")
        #expect(try !rig.session.adoptPreset(rig.narrow, forLoggedSetsOf: draft))
        #expect(draft.snapshotPresetID == rig.wide.id)

        let none = try rig.session.addEntry(for: rig.exercise, to: workout, machine: rig.machine)
        try logSet(rig, on: none, weight: 50, reps: 10, at: start.addingTimeInterval(300))
        let other = Exercise(name: "Leg Press", loadType: .weighted)
        let foreign = ExercisePreset(name: "Single leg", order: 0, exercise: other)
        rig.context.insert(other)
        rig.context.insert(foreign)
        try rig.context.save()
        #expect(try !rig.session.adoptPreset(foreign, forLoggedSetsOf: none), "D37")
        #expect(none.snapshotPresetID == nil)

        // A finished workout is history: not this path.
        _ = try rig.session.finish(workout, at: start.addingTimeInterval(900))
        #expect(!WorkoutSession.asksToAdoptLoggedSets(none))
        #expect(try !rig.session.adoptPreset(rig.wide, forLoggedSetsOf: none))
        #expect(none.snapshotPresetID == nil)
    }

    /// Option B, "No": today's D36 split — the logged sets stay under None, the new preset starts a new entry.
    @Test func noStartsTheNewPresetOnANewEntry() throws {
        let rig = try makeRig()
        let start = Date(timeIntervalSince1970: 12_000_000)
        let workout = try rig.session.startWorkout(at: rig.gym, on: start)
        let entry = try rig.session.addEntry(for: rig.exercise, to: workout, machine: rig.machine)
        try logSet(rig, on: entry, weight: 70, reps: 8, at: start.addingTimeInterval(60))
        let split = try rig.session.choosePreset(rig.wide, for: entry)
        #expect(split !== entry)
        #expect(entry.snapshotPresetID == nil)
        #expect(split.preset?.id == rig.wide.id)
    }
    // MARK: - codex-review-05

    /// #4: a draft prefilled from an earlier None workout holds numbers that are not about the preset; after Yes it is
    /// re-seeded from the adopted entry's own last set, as B1's carry-forward would have. A typed draft is left alone.
    @Test func yesReseedsHistoryPrefilledDraftsFromTheAdoptedSetsAndKeepsTypedOnes() throws {
        let rig = try makeRig()
        let start = Date(timeIntervalSince1970: 13_000_000)
        let first = try rig.session.startWorkout(at: rig.gym, on: start)
        let old = try rig.session.addEntry(for: rig.exercise, to: first, machine: rig.machine)
        try logSet(rig, on: old, weight: 50, reps: 10, at: start.addingTimeInterval(60))
        _ = try rig.session.addSet(to: old)
        try logSet(rig, on: old, weight: 55, reps: 10, at: start.addingTimeInterval(120))
        _ = try rig.session.finish(first, at: start.addingTimeInterval(600))

        let second = try rig.session.startWorkout(at: rig.gym, on: start.addingTimeInterval(86_400))
        let entry = try rig.session.addEntry(for: rig.exercise, to: second, machine: rig.machine)
        let row2 = try rig.session.addSet(to: entry)
        let row3 = try rig.session.addSet(to: entry)
        let rows = WorkoutSession.orderedSets(of: entry)
        let history = PerformanceHistory(context: rig.context)
        for row in rows.prefix(2) {
            let candidate = try #require(try history.prefill(for: row))
            try history.applyPrefill(candidate, to: row, isDirty: false)
        }
        #expect(row2.weightValue == 55, "prefilled from the None workout")
        try rig.session.commitWeight("80", for: row3)
        try rig.session.commitReps("5", for: row3)
        try rig.session.commitWeight("70", for: rows[0])
        try rig.session.commitReps("8", for: rows[0])
        try rig.session.toggleCompletion(of: rows[0], at: start.addingTimeInterval(86_460))

        #expect(try rig.session.adoptPreset(rig.wide, forLoggedSetsOf: entry))
        #expect(row2.weightValue == 70 && row2.reps == 8, "re-seeded from the adopted set, not last week's None 55")
        #expect(row2.prefilledAt != nil)
        #expect(row3.weightValue == 80 && row3.reps == 5, "typed values are the user's")
    }

    /// #8: a failed save leaves the entry, its snapshot and its drafts as they were, and rethrows.
    @Test func aFailedSaveUndoesTheAdoption() throws {
        struct SaveFailed: Error {}
        let rig = try makeRig()
        let start = Date(timeIntervalSince1970: 14_000_000)
        let workout = try rig.session.startWorkout(at: rig.gym, on: start)
        let entry = try rig.session.addEntry(for: rig.exercise, to: workout, machine: rig.machine)
        try logSet(rig, on: entry, weight: 70, reps: 8, at: start.addingTimeInterval(60))
        let carried = try rig.session.addSet(to: entry)
        let stamp = carried.prefilledAt
        var failing = WorkoutSession(context: rig.context)
        failing.persist = { _ in throw SaveFailed() }

        #expect(throws: SaveFailed.self) { try failing.adoptPreset(rig.wide, forLoggedSetsOf: entry) }
        #expect(entry.preset == nil)
        #expect(entry.snapshotPresetID == nil && entry.snapshotPresetName == nil)
        #expect(carried.weightValue == 70 && carried.prefilledAt == stamp)
        #expect(WorkoutSession.asksToAdoptLoggedSets(entry), "the user can try again")
        #expect(try rig.session.adoptPreset(rig.wide, forLoggedSetsOf: entry), "and the retry works")
    }

    /// #1: a choice that lands after Finish (the sheet dismissed or the question answered late) changes nothing — no
    /// new entry or set in saved history.
    @Test func aPresetChoiceAfterFinishChangesNothing() throws {
        let rig = try makeRig()
        let start = Date(timeIntervalSince1970: 15_000_000)
        let workout = try rig.session.startWorkout(at: rig.gym, on: start)
        let entry = try rig.session.addEntry(for: rig.exercise, to: workout, machine: rig.machine)
        try logSet(rig, on: entry, weight: 70, reps: 8, at: start.addingTimeInterval(60))
        _ = try rig.session.finish(workout, at: start.addingTimeInterval(600))
        let entries = WorkoutSession.orderedEntries(of: workout).count
        let sets = try rig.context.fetch(FetchDescriptor<SetRecord>()).count

        #expect(!WorkoutSession.acceptsPresetChange(entry))
        let result = try rig.session.choosePreset(rig.wide, for: entry)
        #expect(result === entry)
        #expect(try !rig.session.adoptPreset(rig.wide, forLoggedSetsOf: entry))
        #expect(WorkoutSession.orderedEntries(of: workout).count == entries)
        #expect(try rig.context.fetch(FetchDescriptor<SetRecord>()).count == sets)
        #expect(entry.preset == nil && entry.snapshotPresetID == nil)
    }
    // MARK: - codex-review-05b

    /// 05b #1: a bar the user picked (or cleared) on a carried draft is theirs; Yes takes only the numbers.
    @Test func yesKeepsTheBarTheUserPickedOrCleared() throws {
        for clear in [false, true] {
            let rig = try makeRig()
            let start = Date(timeIntervalSince1970: 16_000_000)
            let workout = try rig.session.startWorkout(at: rig.gym, on: start)
            let entry = try rig.session.addEntry(for: rig.exercise, to: workout, freeWeightTag: .barbell)
            try rig.session.chooseBar(weight: 20, unit: .kg, for: entry)
            try logSet(rig, on: entry, weight: 60, reps: 8, at: start.addingTimeInterval(60))
            let draft = try rig.session.addSet(to: entry)
            #expect(draft.barWeightValue == 20 && draft.weightValue == 60 && draft.prefilledAt != nil)
            if clear { try rig.session.clearBar(for: entry) } else {
                try rig.session.chooseBar(weight: 15, unit: .kg, for: entry)
            }
            let bar = draft.barWeightValue
            #expect(bar == (clear ? nil : 15))

            #expect(try rig.session.adoptPreset(rig.wide, forLoggedSetsOf: entry))
            #expect(draft.barWeightValue == bar, "the row keeps the bar it was given (clear: \(clear))")
            #expect(draft.weightValue == 60 && draft.reps == 8, "the numbers are the adopted set's")
        }
    }

    /// 05b #3: a preset deleted (and saved) while the choice was pending is refused — not read as None, which would
    /// split a named entry to None — and so is adopting it.
    @Test func aDeletedPresetPendingIsRefusedNotReadAsNone() throws {
        let rig = try makeRig()
        let start = Date(timeIntervalSince1970: 17_000_000)
        let workout = try rig.session.startWorkout(at: rig.gym, on: start)
        let named = try rig.session.addEntry(for: rig.exercise, to: workout, machine: rig.machine)
        try rig.session.choosePreset(rig.wide, for: named)
        try logSet(rig, on: named, weight: 70, reps: 8, at: start.addingTimeInterval(60))
        let none = try rig.session.addEntry(for: rig.exercise, to: workout, machine: rig.machine)
        try logSet(rig, on: none, weight: 50, reps: 10, at: start.addingTimeInterval(120))
        let pending = rig.narrow
        rig.context.delete(pending)
        try rig.context.save()
        let entries = WorkoutSession.orderedEntries(of: workout).count
        let sets = try rig.context.fetch(FetchDescriptor<SetRecord>()).count

        #expect(try rig.session.choosePreset(pending, for: named) === named)
        #expect(try !rig.session.adoptPreset(pending, forLoggedSetsOf: none))
        #expect(ExerciseEntryCard.apply(.choose(pending), to: named, session: rig.session) == .applied)
        #expect(WorkoutSession.orderedEntries(of: workout).count == entries)
        #expect(try rig.context.fetch(FetchDescriptor<SetRecord>()).count == sets)
        #expect(named.snapshotPresetID == rig.wide.id && none.snapshotPresetID == nil)
        // An explicit None is still a choice: it splits the named entry, as D36 says.
        #expect(try rig.session.choosePreset(nil, for: named) !== named)
    }

    /// 05b #4: each card path — choose on a draft, the split, Yes — undoes exactly what it changed when the save
    /// fails (an unrelated pending edit survives), reports the failure, and works on a retry.
    @Test func everyCardPresetPathUndoesAFailedSaveAndRetries() throws {
        struct SaveFailed: Error {}
        let rig = try makeRig()
        let start = Date(timeIntervalSince1970: 18_000_000)
        let workout = try rig.session.startWorkout(at: rig.gym, on: start)
        var failing = WorkoutSession(context: rig.context)
        failing.persist = { _ in throw SaveFailed() }

        // Choose on a draft entry.
        let draft = try rig.session.addEntry(for: rig.exercise, to: workout, machine: rig.machine)
        workout.notes = "pending"
        #expect(ExerciseEntryCard.apply(.choose(rig.wide), to: draft, session: failing) == .failed)
        #expect(draft.preset == nil)
        #expect(workout.notes == "pending" && rig.context.hasChanges, "an unrelated edit is not rolled back")
        #expect(ExerciseEntryCard.apply(.choose(rig.wide), to: draft, session: rig.session) == .applied)
        #expect(draft.preset?.id == rig.wide.id)

        // The split after a logged set.
        try logSet(rig, on: draft, weight: 70, reps: 8, at: start.addingTimeInterval(60))
        _ = try rig.session.addSet(to: draft)
        let orders = WorkoutSession.orderedEntries(of: workout).map(\.id)
        let setIDs = WorkoutSession.orderedSets(of: draft).map(\.id)
        #expect(ExerciseEntryCard.apply(.choose(rig.narrow), to: draft, session: failing) == .failed)
        #expect(WorkoutSession.orderedEntries(of: workout).filter(\.isLive).map(\.id) == orders)
        #expect(WorkoutSession.orderedSets(of: draft).map(\.id) == setIDs, "the draft row came back")
        #expect(WorkoutSession.orderedSets(of: draft).map(\.order) == [0, 1])
        try rig.context.save()
        #expect(try rig.context.fetch(FetchDescriptor<ExerciseEntry>()).count == 1, "the failed split left nothing")
        #expect(ExerciseEntryCard.apply(.choose(rig.narrow), to: draft, session: rig.session) == .applied)
        #expect(WorkoutSession.orderedEntries(of: workout).count == 2)

        // Yes.
        let none = try rig.session.addEntry(for: rig.exercise, to: workout, machine: rig.machine)
        try logSet(rig, on: none, weight: 50, reps: 10, at: start.addingTimeInterval(300))
        #expect(ExerciseEntryCard.apply(.adopt(rig.wide, confirmedSetIDs: WorkoutSession.completedSetIDs(of: none)), to: none, session: failing) == .failed)
        #expect(none.snapshotPresetID == nil)
        #expect(ExerciseEntryCard.apply(.adopt(rig.wide, confirmedSetIDs: WorkoutSession.completedSetIDs(of: none)), to: none, session: rig.session) == .applied)
        #expect(none.snapshotPresetID == rig.wide.id)
    }

    /// 05b #4: a preset whose insert fails to save is gone — a later unrelated save does not write it — and nothing
    /// is returned to hand to a card.
    @Test func aFailedPresetInsertLeavesNothingBehind() throws {
        struct SaveFailed: Error {}
        let rig = try makeRig()
        #expect(throws: SaveFailed.self) {
            try ExercisePresetsSheet.insertPreset(named: "V-bar", into: rig.exercise, in: rig.context,
                                                 persist: { _ in throw SaveFailed() })
        }
        try rig.context.save()
        let names = try rig.context.fetch(FetchDescriptor<ExercisePreset>()).map(\.name)
        #expect(!names.contains("V-bar"))
        #expect((rig.exercise.presets ?? []).filter(\.isLive).map(\.name).sorted() == ["Narrow grip", "Wide grip"])
        let added = try ExercisePresetsSheet.insertPreset(named: "V-bar", into: rig.exercise, in: rig.context)
        #expect(added?.name == "V-bar", "the retry works")
        #expect(try ExercisePresetsSheet.insertPreset(named: "v-BAR", into: rig.exercise, in: rig.context) == nil)
    }

    /// 05b #6: the sheet's cache key moves when another preset's owner is renamed or re-tagged (same ids).
    @Test func theSuggestionCacheKeyFollowsOwnersClues() throws {
        let rig = try makeRig()
        let other = Exercise(name: "Leg Press", loadType: .weighted)
        let seat = ExercisePreset(name: "Seat 4", order: 0, exercise: other)
        rig.context.insert(other)
        rig.context.insert(seat)
        try rig.context.save()
        func key() throws -> [String] {
            ExercisePresetsSheet.suggestionInputs(
                presets: try rig.context.fetch(FetchDescriptor<ExercisePreset>()), exercise: rig.exercise,
                machineCategory: nil, machineExerciseIDs: [], freeWeightTag: nil)
        }
        let before = try key()
        other.name = "Chest Supported Row"
        #expect(try key() != before)
        let renamed = try key()
        other.equipmentTypeTags = [.cable]
        #expect(try key() != renamed)
    }
    // MARK: - codex-review-05c

    /// 05c #1: a total lighter than the row's bar is not carried by Yes, and completion refuses one however it got
    /// there. A total that fits the bar is carried as before.
    @Test func yesNeverLeavesATotalLighterThanTheRowsBar() throws {
        let rig = try makeRig()
        let start = Date(timeIntervalSince1970: 19_000_000)
        let workout = try rig.session.startWorkout(at: rig.gym, on: start)
        let entry = try rig.session.addEntry(for: rig.exercise, to: workout, freeWeightTag: .barbell)
        try logSet(rig, on: entry, weight: 30, reps: 8, at: start.addingTimeInterval(60))
        let draft = try rig.session.addSet(to: entry)
        try rig.session.chooseBar(weight: 35, unit: .kg, for: entry)
        // Picking a bar heavier than the carried total already empties the row (D39); put a carried total back.
        draft.weightValue = 70
        draft.normalizedKg = 70
        draft.prefilledAt = .now
        #expect(draft.barWeightValue == 35)

        #expect(try rig.session.adoptPreset(rig.wide, forLoggedSetsOf: entry))
        #expect(draft.barWeightValue == 35, "the chosen bar stays")
        #expect(draft.weightValue == nil && draft.reps == nil, "30 kg cannot sit on a 35 kg bar: left to type")

        // Completion refuses a total under its bar, whatever wrote it.
        draft.weightValue = 30
        draft.normalizedKg = 30
        draft.reps = 5
        #expect(!WorkoutSession.isLoggable(draft))
        #expect(throws: WorkoutSessionError.setNotLoggable) { try rig.session.toggleCompletion(of: draft) }
        draft.weightValue = 35
        draft.normalizedKg = 35
        #expect(WorkoutSession.isLoggable(draft), "the bar alone is a lift")
    }

    /// 05c #2: with the active preset deleted, None still splits off a None entry — old sets stay under the deleted
    /// preset, new ones land under None — with or without another preset left.
    @Test func noneStillWorksAfterTheActivePresetIsDeleted() throws {
        for keepAnother in [true, false] {
            let rig = try makeRig()
            let start = Date(timeIntervalSince1970: 20_000_000)
            let workout = try rig.session.startWorkout(at: rig.gym, on: start)
            let entry = try rig.session.addEntry(for: rig.exercise, to: workout, machine: rig.machine)
            try rig.session.choosePreset(rig.wide, for: entry)
            try logSet(rig, on: entry, weight: 70, reps: 8, at: start.addingTimeInterval(60))
            let wideID = rig.wide.id
            rig.context.delete(rig.wide)
            if !keepAnother { rig.context.delete(rig.narrow) }
            try rig.context.save()
            #expect(entry.preset == nil && entry.snapshotPresetID == wideID)

            let none = try rig.session.choosePreset(nil, for: entry)
            #expect(none !== entry, "None splits (keepAnother: \(keepAnother))")
            try logSet(rig, on: none, weight: 50, reps: 10, at: start.addingTimeInterval(300))
            #expect(entry.snapshotPresetID == wideID, "the logged set stays under the deleted preset")
            #expect(none.snapshotPresetID == nil, "the new set is under None")
        }
    }

    /// 05c #4: Yes covers the sets the question named. A set completed since (the Lock Screen's Done) makes the
    /// service refuse, so the card asks again; an unchanged retry after a failed save goes through.
    @Test func yesCoversOnlyTheSetsTheQuestionNamed() throws {
        struct SaveFailed: Error {}
        let rig = try makeRig()
        let start = Date(timeIntervalSince1970: 21_000_000)
        let workout = try rig.session.startWorkout(at: rig.gym, on: start)
        let entry = try rig.session.addEntry(for: rig.exercise, to: workout, machine: rig.machine)
        try logSet(rig, on: entry, weight: 70, reps: 8, at: start.addingTimeInterval(60))
        let asked = WorkoutSession.completedSetIDs(of: entry)
        var failing = WorkoutSession(context: rig.context)
        failing.persist = { _ in throw SaveFailed() }

        // An unchanged retry.
        #expect(ExerciseEntryCard.apply(.adopt(rig.wide, confirmedSetIDs: asked), to: entry, session: failing) == .failed)
        // …then a set is completed before the retry.
        _ = try rig.session.addSet(to: entry)
        try logSet(rig, on: entry, weight: 72, reps: 8, at: start.addingTimeInterval(200))
        #expect(ExerciseEntryCard.apply(.adopt(rig.wide, confirmedSetIDs: asked), to: entry, session: rig.session)
                    == .refused)
        #expect(entry.snapshotPresetID == nil, "nothing moved without a fresh answer")
        let now = WorkoutSession.completedSetIDs(of: entry)
        #expect(now.count == 2)
        #expect(ExerciseEntryCard.apply(.adopt(rig.wide, confirmedSetIDs: now), to: entry, session: rig.session)
                    == .applied)
        #expect(entry.snapshotPresetID == rig.wide.id)
    }
}
