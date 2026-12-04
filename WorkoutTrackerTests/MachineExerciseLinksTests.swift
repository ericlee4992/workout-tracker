import CoreData
import CryptoKit
import Foundation
import SwiftData
import Testing
@testable import WorkoutTracker

/// Tester feedback 04 (D93): an exercise that already exists — the user's own or the catalog's — added to a machine.
/// Added at a cable station (cable-type model whose own list has Cable Crossover) it is offered on every cable station
/// at any gym; anywhere else on that machine only; a machine with no list of its own takes none. Links are the user's
/// rows (never a catalog model's `exerciseIDs`), canonical per scope × exercise, removed by marking, undone exactly on
/// a failed save; they survive a catalog update and export (v16).
@MainActor
struct MachineExerciseLinksTests {
    private struct SaveFailed: Error {}

    private let crossoverID = CableStation.crossoverID
    private let pushdownID = UUID(uuidString: "AAAAAAAA-0000-4000-8000-000000000401")!
    private let lateralID = UUID(uuidString: "AAAAAAAA-0000-4000-8000-000000000402")!
    private let pulldownID = UUID(uuidString: "AAAAAAAA-0000-4000-8000-000000000403")!
    private let chestID = UUID(uuidString: "AAAAAAAA-0000-4000-8000-000000000404")!
    private let stationModelID = UUID(uuidString: "BBBBBBBB-0000-4000-8000-000000000401")!
    private let pulldownModelID = UUID(uuidString: "BBBBBBBB-0000-4000-8000-000000000402")!
    private let chestModelID = UUID(uuidString: "BBBBBBBB-0000-4000-8000-000000000403")!

    /// A small catalog: a dual adjustable pulley (a cable station), a cable lat pulldown (single-purpose), a
    /// selectorized chest press, and their exercises plus a catalog Lateral Raise on no machine.
    private func catalog(version: Int, stationLinks: [UUID]? = nil) -> SeedCatalog {
        SeedCatalog(
            version: version,
            exercises: [
                SeedExercise(id: crossoverID, name: "Cable Crossover", loadType: .weighted,
                             equipmentTypeTags: [.cable], muscleGroup: "Chest"),
                SeedExercise(id: pushdownID, name: "Triceps Pushdown", loadType: .weighted,
                             equipmentTypeTags: [.cable], muscleGroup: "Triceps"),
                SeedExercise(id: lateralID, name: "Lateral Raise", loadType: .weighted,
                             equipmentTypeTags: [.dumbbell], muscleGroup: "Shoulders"),
                SeedExercise(id: pulldownID, name: "Lat Pulldown", loadType: .weighted,
                             equipmentTypeTags: [.cable], muscleGroup: "Back"),
                SeedExercise(id: chestID, name: "Seated Chest Press", loadType: .weighted,
                             equipmentTypeTags: [.machine], muscleGroup: "Chest"),
            ],
            equipmentModels: [
                SeedEquipmentModel(id: stationModelID, manufacturer: "Life Fitness", modelName: "Dual Adjustable Pulley",
                                   equipmentType: .cable, exerciseIDs: stationLinks ?? [crossoverID, pushdownID]),
                SeedEquipmentModel(id: pulldownModelID, manufacturer: "Life Fitness", modelName: "Pulldown",
                                   equipmentType: .cable, exerciseIDs: [pulldownID]),
                SeedEquipmentModel(id: chestModelID, manufacturer: "Life Fitness", modelName: "Chest Press",
                                   equipmentType: .selectorized, exerciseIDs: [chestID]),
            ])
    }

    private struct World {
        var context: ModelContext
        var station: MachineInstance
        var hotelStation: MachineInstance
        var pulldown: MachineInstance
        var chest: MachineInstance
        var otherChest: MachineInstance
        var bare: MachineInstance
        var facePull: Exercise
        var lateral: Exercise
    }

    /// Two gyms: Iron Temple (a cable station, a pulldown, two chest presses of one model, a machine with no model) and
    /// a hotel gym (another brand's cable station is the same model here; what matters is the type and Crossover).
    private func world() throws -> World {
        let schema = WorkoutTrackerStore.schema
        let container = try ModelContainer(
            for: schema, configurations: [ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)])
        let context = ModelContext(container)
        try CatalogSeeder.reconcile(catalog(version: 1), in: context)
        let models = try context.fetch(FetchDescriptor<EquipmentModel>())
        func model(_ id: UUID) -> EquipmentModel? { models.first { $0.id == id } }
        let iron = Gym(name: "Iron Temple")
        let hotel = Gym(name: "Hotel Gym")
        let station = MachineInstance(label: "Cable Station", gym: iron, model: model(stationModelID))
        let hotelStation = MachineInstance(label: "Cables", gym: hotel, model: model(stationModelID))
        let pulldown = MachineInstance(label: "Pulldown", gym: iron, model: model(pulldownModelID))
        let chest = MachineInstance(label: "Chest Press 2", gym: iron, model: model(chestModelID))
        let otherChest = MachineInstance(label: "Chest Press 1", gym: iron, model: model(chestModelID))
        let bare = MachineInstance(label: "Mystery", gym: iron)
        let facePull = Exercise(name: "Face Pull", equipmentTypeTags: [.cable], muscleGroup: "Shoulders", isSeeded: false)
        for item in [iron, hotel, station, hotelStation, pulldown, chest, otherChest, bare, facePull] as [any PersistentModel] {
            context.insert(item)
        }
        try context.save()
        let lateralID = lateralID
        let lateral = try #require(try context.fetch(
            FetchDescriptor<Exercise>(predicate: #Predicate { $0.id == lateralID })).first)
        return World(context: context, station: station, hotelStation: hotelStation, pulldown: pulldown, chest: chest,
                     otherChest: otherChest, bare: bare, facePull: facePull, lateral: lateral)
    }

    private func offered(_ machine: MachineInstance, _ context: ModelContext) throws -> [UUID] {
        try MachineExerciseLinking(context: context).offeredIDs(on: machine)
    }

    private func links(_ context: ModelContext) throws -> [MachineExerciseLink] {
        try context.fetch(FetchDescriptor<MachineExerciseLink>())
    }

    // MARK: What a cable station is

    @Test func aCableStationIsACableModelWhoseOwnListHasCableCrossover() throws {
        let w = try world()
        #expect(CableStation.contains(w.station))
        #expect(CableStation.contains(w.hotelStation))
        #expect(!CableStation.contains(w.pulldown), "a single-purpose cable machine is not")
        #expect(!CableStation.contains(w.chest), "a selectorized machine is not")
        #expect(!CableStation.contains(w.bare), "no model, no type")
        // A custom model counts when typed cable with Cable Crossover; untyped, it does not.
        let custom = EquipmentModel(manufacturer: "Gym80", modelName: "Functional Trainer",
                                    exerciseIDs: [crossoverID], equipmentType: .cable)
        let untyped = EquipmentModel(manufacturer: "Gym80", modelName: "Trainer", exerciseIDs: [crossoverID])
        #expect(CableStation.contains(MachineInstance(label: "A", model: custom)))
        #expect(!CableStation.contains(MachineInstance(label: "B", model: untyped)))
    }

    // MARK: Scope

    @Test func addedAtAStationEveryCableStationAtAnyGymOffersIt() throws {
        let w = try world()
        try MachineExerciseLinking(context: w.context).add(w.facePull.id, at: w.station)

        #expect(try offered(w.station, w.context) == [crossoverID, pushdownID, w.facePull.id], "own list, then added")
        #expect(try offered(w.hotelStation, w.context).contains(w.facePull.id), "another gym's station too")
        #expect(try !offered(w.pulldown, w.context).contains(w.facePull.id), "not the single-purpose cable machine")
        #expect(try !offered(w.chest, w.context).contains(w.facePull.id))
        let rows = try links(w.context)
        #expect(rows.count == 1 && rows[0].everyCableStation && rows[0].machine == nil)
        // The catalog row is untouched (D24/D27): the link is the user's own row.
        #expect(w.station.model?.exerciseIDs == [crossoverID, pushdownID])
        // Machine-first logging sees it: the station's chooser lists it.
        let names = try WorkoutSession(context: w.context).exercisesFor(machine: w.hotelStation).map(\.name)
        #expect(names == ["Cable Crossover", "Triceps Pushdown", "Face Pull"])
    }

    @Test func addedAnywhereElseOnlyThatMachineOffersIt() throws {
        let w = try world()
        let linking = MachineExerciseLinking(context: w.context)
        try linking.add(w.lateral.id, at: w.chest)
        try linking.add(w.facePull.id, at: w.pulldown)

        #expect(try offered(w.chest, w.context) == [chestID, lateralID])
        #expect(try !offered(w.otherChest, w.context).contains(lateralID), "the same model's other machine does not")
        #expect(try offered(w.pulldown, w.context) == [pulldownID, w.facePull.id])
        #expect(try !offered(w.station, w.context).contains(w.facePull.id), "a pulldown's link is not shared")
        #expect(try links(w.context).allSatisfy { !$0.everyCableStation && $0.machine != nil })
        // D7: a one-exercise machine now asks which.
        #expect(try WorkoutSession(context: w.context).exercisesFor(machine: w.chest).count == 2)
    }

    @Test func aMachineWithNoListOfItsOwnTakesNoLinkAndStillOffersEverything() throws {
        let w = try world()
        #expect(!MachineExerciseLinking.acceptsLinks(w.bare))
        #expect(throws: MachineExerciseLinkError.self) {
            try MachineExerciseLinking(context: w.context).add(w.facePull.id, at: w.bare)
        }
        #expect(try links(w.context).isEmpty)
        #expect(try WorkoutSession(context: w.context).exercisesFor(machine: w.bare).isEmpty, "→ the full catalog")
        // Inventing an exercise there is plain creation, as before.
        let made = try EquipmentLifecycle(context: w.context).createExercise(name: "Sled Push", offeredAt: w.bare)
        #expect(made.isSeeded == false)
        #expect(try links(w.context).isEmpty)
    }

    // MARK: Never a duplicate

    @Test func addingWhatIsOfferedAlreadyWritesNothing() throws {
        let w = try world()
        let linking = MachineExerciseLinking(context: w.context)
        try linking.add(pushdownID, at: w.station)
        #expect(try links(w.context).isEmpty, "on its own list already")
        try linking.add(w.facePull.id, at: w.station)
        try linking.add(w.facePull.id, at: w.hotelStation)
        #expect(try links(w.context).count == 1, "shared already")
        #expect(try w.context.fetchCount(FetchDescriptor<Exercise>(predicate: #Predicate { $0.name == "Face Pull" })) == 1)
    }

    @Test func aNewExerciseInventedAtAStationIsOfferedOnEveryStationInTheSameSave() throws {
        let w = try world()
        let made = try EquipmentLifecycle(context: w.context).createExercise(name: "Cable Y Raise", offeredAt: w.station)
        #expect(try offered(w.hotelStation, w.context).contains(made.id))
        #expect(w.station.model?.exerciseIDs == [crossoverID, pushdownID], "no longer appended to the model (D93)")
        #expect(!w.context.hasChanges)
    }

    // MARK: Remove

    @Test func removingAtAStationRemovesItFromEveryStationAndKeepsTheRow() throws {
        let w = try world()
        let linking = MachineExerciseLinking(context: w.context)
        let start = Date(timeIntervalSince1970: 1_000)
        try linking.add(w.facePull.id, at: w.station, now: start)
        try linking.remove(w.facePull.id, from: w.hotelStation, now: start.addingTimeInterval(60))

        #expect(try !offered(w.station, w.context).contains(w.facePull.id))
        #expect(try !offered(w.hotelStation, w.context).contains(w.facePull.id))
        let rows = try links(w.context)
        #expect(rows.count == 1 && rows[0].isRemoved, "marked, not deleted")

        // Adding it again brings the same row back.
        try linking.add(w.facePull.id, at: w.station, now: start.addingTimeInterval(120))
        #expect(try links(w.context).count == 1)
        #expect(try offered(w.hotelStation, w.context).last == w.facePull.id)
    }

    @Test func removingAMachineLinkLeavesOtherMachinesAndTheOwnListAlone() throws {
        let w = try world()
        let linking = MachineExerciseLinking(context: w.context)
        try linking.add(w.lateral.id, at: w.chest)
        try linking.add(w.lateral.id, at: w.otherChest)
        try linking.remove(w.lateral.id, from: w.chest)
        try linking.remove(chestID, from: w.chest)
        #expect(try offered(w.chest, w.context) == [chestID], "its own exercise is never removed")
        #expect(try offered(w.otherChest, w.context) == [chestID, lateralID])
    }

    @Test func aRemovalWinsOverAnOlderDuplicateFromASync() throws {
        let w = try world()
        let linking = MachineExerciseLinking(context: w.context)
        try linking.add(w.facePull.id, at: w.station, now: Date(timeIntervalSince1970: 2_000))
        try linking.remove(w.facePull.id, from: w.station, now: Date(timeIntervalSince1970: 3_000))
        // Another device had added it earlier; its row arrives after the removal.
        w.context.insert(MachineExerciseLink(exerciseID: w.facePull.id, everyCableStation: true,
                                             createdAt: Date(timeIntervalSince1970: 1_000)))
        try w.context.save()
        #expect(try !offered(w.station, w.context).contains(w.facePull.id))
    }

    // MARK: Failed saves are undone exactly

    @Test func aFailedAddLeavesNothingBehind() throws {
        let w = try world()
        let linking = MachineExerciseLinking(context: w.context)
        #expect(throws: SaveFailed.self) {
            try linking.add(w.facePull.id, at: w.station, save: { _ in throw SaveFailed() })
        }
        #expect(try !offered(w.station, w.context).contains(w.facePull.id))
        #expect(try links(w.context).isEmpty)
        #expect(throws: SaveFailed.self) {
            try linking.add(w.lateral.id, at: w.chest, save: { _ in throw SaveFailed() })
        }
        #expect(try offered(w.chest, w.context) == [chestID])
    }

    @Test func aFailedReAddOrRemoveIsPutBack() throws {
        let w = try world()
        let linking = MachineExerciseLinking(context: w.context)
        let t0 = Date(timeIntervalSince1970: 1_000)
        try linking.add(w.facePull.id, at: w.station, now: t0)
        #expect(throws: SaveFailed.self) {
            try linking.remove(w.facePull.id, from: w.station, now: t0.addingTimeInterval(10),
                               save: { _ in throw SaveFailed() })
        }
        #expect(try offered(w.station, w.context).contains(w.facePull.id), "still offered")
        let row = try #require(try links(w.context).first)
        #expect(row.updatedAt == t0 && !row.isRemoved)

        try linking.remove(w.facePull.id, from: w.station, now: t0.addingTimeInterval(20))
        #expect(throws: SaveFailed.self) {
            try linking.add(w.facePull.id, at: w.station, now: t0.addingTimeInterval(30), save: { _ in throw SaveFailed() })
        }
        #expect(row.isRemoved && row.updatedAt == t0.addingTimeInterval(20) && row.createdAt == t0)
    }

    // MARK: The catalog never touches them

    @Test func aCatalogUpdateKeepsACatalogExerciseAddedToACatalogStation() throws {
        let w = try world()
        try MachineExerciseLinking(context: w.context).add(w.lateral.id, at: w.station)
        // A catalog bump that also changes the station's own list.
        try CatalogSeeder.reconcile(catalog(version: 2, stationLinks: [crossoverID]), in: w.context)

        #expect(w.station.model?.exerciseIDs == [crossoverID], "the catalog owns its list")
        #expect(try offered(w.station, w.context) == [crossoverID, lateralID], "the user's link survives")
        #expect(try offered(w.hotelStation, w.context) == [crossoverID, lateralID])
    }

    // MARK: Ownership

    @Test func deletingAMachineTakesItsOwnLinksAndLeavesTheSharedOnes() throws {
        let w = try world()
        let linking = MachineExerciseLinking(context: w.context)
        try linking.add(w.lateral.id, at: w.chest)
        try linking.add(w.facePull.id, at: w.station)
        w.context.delete(w.chest)
        try w.context.save()
        let rows = try links(w.context)
        #expect(rows.count == 1 && rows[0].everyCableStation, "the machine's link went with it; the shared one stays")
    }

    @Test func anOrphanedMachineLinkNeverWidens() throws {
        let w = try world()
        w.context.insert(MachineExerciseLink(exerciseID: w.facePull.id, everyCableStation: false))
        try w.context.save()
        #expect(try !offered(w.station, w.context).contains(w.facePull.id))
        #expect(try MachineExerciseLinking(context: w.context).stationWideIDs().isEmpty)
    }

    // MARK: Where the list is read

    @Test func theExercisePageAndTheGymPageSeeTheLinks() throws {
        let w = try world()
        try MachineExerciseLinking(context: w.context).add(w.facePull.id, at: w.station)
        let stationWide = try MachineExerciseLinking(context: w.context).stationWideIDs()
        let uses = ExerciseOverview.machineUses(
            exerciseID: w.facePull.id, currentLoadType: .weighted, sets: [],
            machines: [w.station, w.hotelStation, w.pulldown], stationWide: stationWide)
        #expect(Set(uses.map(\.label)) == ["Cable Station", "Cables"])
        let byID = Dictionary(try w.context.fetch(FetchDescriptor<Exercise>()).map { ($0.id, $0) }) { a, _ in a }
        let row = MachineBrowseRow(w.station, exercisesByID: byID, stationWide: stationWide)
        #expect(row.exerciseNames.contains("Face Pull"))
    }

    // MARK: The JSON backup (v16)

    @Test func theExportCarriesEveryLinkAndTheCatalogExerciseBehindIt() throws {
        let w = try world()
        let linking = MachineExerciseLinking(context: w.context)
        try linking.add(w.lateral.id, at: w.chest, now: Date(timeIntervalSince1970: 1_000))
        try linking.add(w.facePull.id, at: w.station, now: Date(timeIntervalSince1970: 2_000))
        try linking.remove(w.facePull.id, from: w.station, now: Date(timeIntervalSince1970: 3_000))

        let snapshot = try ExportCollector().snapshot(from: w.context)
        #expect(snapshot.schemaVersion == 17)
        #expect(snapshot.counts.machineExerciseLinks == 2)
        let rows = try #require(snapshot.machineExerciseLinks)
        #expect(rows.map(\.exerciseID) == [lateralID, w.facePull.id], "oldest first")
        #expect(rows[0].machineID == w.chest.id && !rows[0].everyCableStation && !rows[0].isRemoved)
        #expect(rows[1].machineID == nil && rows[1].everyCableStation && rows[1].isRemoved, "a removal is kept")
        #expect(snapshot.exercises.contains { $0.id == lateralID }, "the catalog exercise exports with its link (D28)")

        let decoded = try JSONDecoder().decode(ExportSnapshot.self, from: try JSONEncoder().encode(snapshot))
        #expect(decoded == snapshot)
    }

    @Test func aVersion15BackupStillDecodes() throws {
        let w = try world()
        var snapshot = try ExportCollector().snapshot(from: w.context)
        snapshot.machineExerciseLinks = nil
        snapshot.counts.machineExerciseLinks = nil
        snapshot.schemaVersion = 15
        let decoded = try JSONDecoder().decode(ExportSnapshot.self, from: try JSONEncoder().encode(snapshot))
        #expect(decoded.machineExerciseLinks == nil && decoded.schemaVersion == 15)
    }
}

/// Tester feedback 04 (D93): build 18's store — the format on testers' phones (0.2.0 (17)–(18)) — opens with the new
/// model, the safety copy runs first, every row survives, and a link can be saved on an existing machine.
struct MachineExerciseLinksMigrationTests {
    private final class BundleMarker {}

    private func fixtureURL() throws -> URL {
        try #require(Bundle(for: BundleMarker.self).url(forResource: "Build18", withExtension: "store"),
                     "the build 18 fixture must ship with the test bundle")
    }

    @Test func theFixtureIsInBuildEighteensFormat() throws {
        let metadata = try NSPersistentStoreCoordinator.metadataForPersistentStore(type: .sqlite, at: try fixtureURL())
        let hashes = try #require(metadata[NSStoreModelVersionHashesKey] as? [String: Data])
        let hex = { (data: Data) in data.map { String(format: "%02x", $0) }.joined() }
        let lines = hashes.sorted { $0.key < $1.key }.map { "\($0.key):\(hex($0.value))" }
        #expect(hex(Data(SHA256.hash(data: Data(lines.joined(separator: "\n").utf8)))) == StoreFormatGuardTests.build18Fingerprint)
    }

    @Test func theSafetyCopySeesTheChangeBeforeTheOpen() throws {
        let model = NSManagedObjectModel.makeManagedObjectModel(for: WorkoutTrackerStore.modelTypes)
        #expect(SafetyCopies.storeNeedsCopy(at: try fixtureURL(), model: model))
    }

    @Test @MainActor func everyRowSurvivesAndALinkCanBeSaved() throws {
        let directory = FileManager.default.temporaryDirectory
            .appending(path: "build-18-\(UUID().uuidString)", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appending(path: "default.store")
        try FileManager.default.copyItem(at: try fixtureURL(), to: url)
        let container = try WorkoutTrackerStore.makeContainer(url: url)
        let context = ModelContext(container)
        // The fixture: the design sample with Gyms, History, Live and My settings, written by 0.2.0 (18)'s format.
        #expect(try context.fetchCount(FetchDescriptor<Workout>()) == 8)
        #expect(try context.fetchCount(FetchDescriptor<SetRecord>()) == 73)
        #expect(try context.fetchCount(FetchDescriptor<MachineInstance>()) == 13)
        #expect(try context.fetchCount(FetchDescriptor<MachineSettingsNote>()) == 3)
        #expect(try context.fetchCount(FetchDescriptor<MachineExerciseLink>()) == 0)

        let station = try #require(try context.fetch(FetchDescriptor<MachineInstance>()).first { $0.label == "Cable Station" })
        #expect(CableStation.contains(station), "the sample's Dual Adjustable Pulley is a cable station")
        let lateral = try #require(try context.fetch(FetchDescriptor<Exercise>()).first { $0.name == "Lateral Raise" })
        try MachineExerciseLinking(context: context).add(lateral.id, at: station)
        let reread = ModelContext(container)
        let link = try #require(try reread.fetch(FetchDescriptor<MachineExerciseLink>()).first)
        #expect(link.exerciseID == lateral.id && link.everyCableStation)
        let rereadStation = try #require(try reread.fetch(FetchDescriptor<MachineInstance>()).first { $0.label == "Cable Station" })
        #expect(try MachineExerciseLinking(context: reread).offeredIDs(on: rereadStation).last == lateral.id,
                "persisted: a fresh context offers it")
    }
}
