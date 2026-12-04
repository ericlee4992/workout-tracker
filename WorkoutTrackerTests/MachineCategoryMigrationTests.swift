import CoreData
import CryptoKit
import Foundation
import SwiftData
import Testing
@testable import WorkoutTracker

/// Scan unknown machine 01 (D96): `MachineInstance.equipmentType` is additive. A store written by 0.2.0 (21)'s format
/// (`802d4257…`, `Fixtures/Build21.store`: the design sample with Gyms, History, Live and My settings, taken before the
/// field existed) opens with every row, every machine reads no type of its own, and a type saves and rereads.
@MainActor
struct MachineCategoryMigrationTests {
    private final class BundleMarker {}

    private func fixtureURL() throws -> URL {
        try #require(Bundle(for: BundleMarker.self).url(forResource: "Build21", withExtension: "store"),
                     "the build 21 fixture must ship with the test bundle")
    }

    @Test func theFixtureIsInBuildTwentyOnesFormat() throws {
        let metadata = try NSPersistentStoreCoordinator.metadataForPersistentStore(type: .sqlite, at: try fixtureURL())
        let hashes = try #require(metadata[NSStoreModelVersionHashesKey] as? [String: Data])
        let hex = { (data: Data) in data.map { String(format: "%02x", $0) }.joined() }
        let lines = hashes.sorted { $0.key < $1.key }.map { "\($0.key):\(hex($0.value))" }
        #expect(hex(Data(SHA256.hash(data: Data(lines.joined(separator: "\n").utf8)))) == StoreFormatGuardTests.build21Fingerprint)
    }

    @Test func theSafetyCopySeesTheChangeBeforeTheOpen() throws {
        let model = NSManagedObjectModel.makeManagedObjectModel(for: WorkoutTrackerStore.modelTypes)
        #expect(SafetyCopies.storeNeedsCopy(at: try fixtureURL(), model: model))
    }

    @Test func everyRowSurvivesAndATypeCanBeSaved() throws {
        let directory = FileManager.default.temporaryDirectory
            .appending(path: "build-21-\(UUID().uuidString)", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appending(path: "default.store")
        try FileManager.default.copyItem(at: try fixtureURL(), to: url)
        let container = try WorkoutTrackerStore.makeContainer(url: url)
        let context = ModelContext(container)
        #expect(try context.fetchCount(FetchDescriptor<Workout>()) == 8)
        #expect(try context.fetchCount(FetchDescriptor<SetRecord>()) == 73)
        #expect(try context.fetchCount(FetchDescriptor<MachineSettingsNote>()) == 3)
        let machines = try context.fetch(FetchDescriptor<MachineInstance>())
        #expect(machines.count == 13)
        #expect(machines.allSatisfy { $0.equipmentType == nil }, "no machine had a type of its own")
        let station = try #require(machines.first { $0.label == "Cable Station" })
        #expect(station.shownEquipmentType == station.model?.equipmentType, "a linked model's type stands in")

        let bare = try #require(machines.first { $0.model == nil } ?? machines.first)
        let id = bare.id
        bare.equipmentType = .plateLoaded
        try context.save()
        let reread = try #require(try ModelContext(container)
            .fetch(FetchDescriptor<MachineInstance>(predicate: #Predicate { $0.id == id })).first)
        #expect(reread.equipmentType == .plateLoaded)
        #expect(reread.shownEquipmentType == .plateLoaded)
    }
}
