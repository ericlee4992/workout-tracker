import CoreData
import Foundation
import ImageIO
import SwiftData
import Testing
import UIKit
import UniformTypeIdentifiers
@testable import WorkoutTracker

// Machine updates 05 (D103; reopens D34 and D56's "does not retain photos", for machines): a machine added from Scan
// Machine keeps a small photo on the phone, in its own row owned by the machine. These tests cover the stored-format
// change (a store in 0.2.0 (23)'s format opens with every row, behind N1's safety copy), the photo's life (kept in the
// machine's one save, replaced as a new row, removed as a row, gone with its machine, kept by a deleted — archived —
// one), what is kept (small, upright, no location or camera details) and the export (only that there is one).

private func memoryContainer() throws -> ModelContainer {
    let schema = WorkoutTrackerStore.schema
    return try ModelContainer(for: schema, configurations: [ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)])
}

private struct SaveFailed: Error {}

// MARK: - Migration from build 23

/// `Fixtures/Build23.store`: written by 0.2.0 (23)'s own Debug build (`6534e3ae`, `/tmp/wt-dd-b23`) with launch
/// arguments `-uiTestReset -uiTestDesignSample -uiTestDesignGyms -uiTestDesignHistory -uiTestDesignLive
/// -uiTestDesignMachineLinks -uiTestDesignTypedMachines`, WAL checkpointed into one file: 15 machines (one deleted —
/// archived — and three typed with their own category), 8 workouts (one live), 31 entries, 73 sets.
@MainActor
struct MachinePhotoMigrationTests {
    private final class BundleMarker {}

    private func fixtureURL() throws -> URL {
        try #require(Bundle(for: BundleMarker.self).url(forResource: "Build23", withExtension: "store"),
                     "the build 23 fixture must ship with the test bundle")
    }

    @Test func theFixtureIsInBuildTwentyThreesFormatWithNoPhotoTable() throws {
        let url = try fixtureURL()
        #expect(try StoreFixture.fingerprint(ofStoreAt: url) == StoreFormatGuardTests.build23Fingerprint)
        #expect(!(try StoreFixture.tableNames(in: url)).contains("ZMACHINEPHOTO"))
        #expect(try StoreFixture.rowCount(of: "ZMACHINEINSTANCE", in: url) == 15)
    }

    @Test func theSafetyCopySeesTheChangeBeforeTheOpen() throws {
        let model = NSManagedObjectModel.makeManagedObjectModel(for: WorkoutTrackerStore.modelTypes)
        #expect(SafetyCopies.storeNeedsCopy(at: try fixtureURL(), model: model))
    }

    @Test func everyRowSurvivesAndAMigratedMachineCanKeepAPhoto() throws {
        let original = try fixtureURL()
        let before = try StoreFixture.entityRows(in: original)
        #expect(before.count == 24, "every entity table build 23 has")
        #expect(before.values.reduce(0) { $0 + $1.count } > 2_000)
        let fixture = try StoreFixture.copy(original, named: "build-23")
        defer { fixture.cleanup() }
        let photoBytes = Data((0..<50_000).map { UInt8($0 % 239) })
        do {
            let container = try WorkoutTrackerStore.makeContainer(url: fixture.url)
            // Column for column, before anything is changed.
            let after = try StoreFixture.entityRows(in: fixture.url, columnsFrom: original)
            #expect(try StoreFixture.tableNames(in: fixture.url).contains("ZMACHINEPHOTO"), "the migrated file is read")
            #expect(after.keys.sorted() == before.keys.sorted())
            for (table, rows) in before {
                #expect(after[table] == rows, "\(table): every row and column as it was")
            }
            let context = ModelContext(container)
            #expect(try context.fetchCount(FetchDescriptor<Workout>()) == 8)
            #expect(try context.fetchCount(FetchDescriptor<ExerciseEntry>()) == 31)
            #expect(try context.fetchCount(FetchDescriptor<SetRecord>()) == 73)
            #expect(try context.fetchCount(FetchDescriptor<Workout>(predicate: #Predicate { $0.finishedAt == nil })) == 1,
                    "the live workout is still in progress")
            let machines = try context.fetch(FetchDescriptor<MachineInstance>())
            #expect(machines.count == 15)
            #expect(machines.allSatisfy { $0.photo == nil }, "machines from before show their category's symbol")
            #expect(try context.fetchCount(FetchDescriptor<MachinePhoto>()) == 0)
            #expect(machines.filter { $0.equipmentType != nil }.count == 3, "D96's own categories survive")

            // A migrated machine takes a photo, which survives a reopen.
            let press = try #require(machines.first { $0.label == "Chest Press 2" })
            try MachinePhotos(context: context).replace(on: press, with: photoBytes)
        }
        #expect(try StoreFixture.fingerprint(ofStoreAt: fixture.url) == StoreFormatGuardTests.approvedFingerprint)
        let model = NSManagedObjectModel.makeManagedObjectModel(for: WorkoutTrackerStore.modelTypes)
        #expect(!SafetyCopies.storeNeedsCopy(at: fixture.url, model: model), "a second launch opens it without another migration")
        let container = try WorkoutTrackerStore.makeContainer(url: fixture.url)
        let again = ModelContext(container)
        let press = try #require(try again.fetch(FetchDescriptor<MachineInstance>()).first { $0.label == "Chest Press 2" })
        #expect(press.photo?.data == photoBytes)

        // Deleting the machine itself (not the app's archive) takes its photo with it; its history stays (nullify).
        let entries = try again.fetchCount(FetchDescriptor<ExerciseEntry>())
        #expect((press.entries ?? []).count > 0)
        again.delete(press)
        try again.save()
        let fresh = ModelContext(container)
        #expect(try fresh.fetchCount(FetchDescriptor<MachinePhoto>()) == 0)
        #expect(try fresh.fetchCount(FetchDescriptor<ExerciseEntry>()) == entries)
    }
}

// MARK: - The photo's life

@MainActor
struct MachinePhotoLifeTests {
    private let bytes = Data([0xFF, 0xD8, 0x01, 0x02, 0x03])
    private let other = Data([0xFF, 0xD8, 0x09, 0x08])

    private func gym(in container: ModelContainer) throws -> Gym {
        let gym = Gym(name: "Iron Temple")
        container.mainContext.insert(gym)
        try container.mainContext.save()
        return gym
    }

    private func draft() -> MachineDraft {
        var draft = MachineDraft()
        draft.exercises = [MachineDraft.ExerciseRow(name: "Leg Press")]
        draft.model = "Hammer Strength"
        draft.equipmentType = .plateLoaded
        return draft
    }

    @Test func aScannedMachineKeepsItsPhotoInTheSameSave() throws {
        let container = try memoryContainer()
        let gym = try gym(in: container)
        let created = try MachineCreation.create(draft(), at: gym.id, photo: bytes, in: container)
        let context = ModelContext(container)
        let machine = try #require(try context.fetch(FetchDescriptor<MachineInstance>()).first { $0.id == created.machineID })
        #expect(machine.photo?.data == bytes)
        #expect(machine.photo?.machine?.id == machine.id)
        #expect(try context.fetchCount(FetchDescriptor<MachinePhoto>()) == 1)
    }

    @Test func aTypedMachineHasNoPhoto() throws {
        let container = try memoryContainer()
        let gym = try gym(in: container)
        _ = try MachineCreation.create(draft(), at: gym.id, in: container)
        #expect(try ModelContext(container).fetchCount(FetchDescriptor<MachinePhoto>()) == 0)
    }

    /// A failed save leaves neither the machine nor its photo (one save for both).
    @Test func aFailedAddLeavesNoPhotoBehind() throws {
        let container = try memoryContainer()
        let gym = try gym(in: container)
        #expect(throws: SaveFailed.self) {
            try MachineCreation.create(draft(), at: gym.id, photo: bytes, in: container, save: { _ in throw SaveFailed() })
        }
        let context = ModelContext(container)
        #expect(try context.fetchCount(FetchDescriptor<MachinePhoto>()) == 0)
        #expect(try context.fetchCount(FetchDescriptor<MachineInstance>()) == 0)
    }

    /// "Try Again" on a machine already saved uses it: its one photo, never a second machine or photo.
    @Test func tryAgainAfterTheSaveMakesNoSecondPhoto() throws {
        let container = try memoryContainer()
        let gym = try gym(in: container)
        var attempt = MachineAddAttempt()
        var creations = 0
        let create = {
            creations += 1
            return try MachineCreation.create(draft(), at: gym.id, photo: bytes, in: container)
        }
        #expect(throws: SaveFailed.self) {
            _ = try attempt.run(create: create, then: { _ -> Int in throw SaveFailed() })
        }
        _ = try attempt.run(create: create, then: { _ in 1 })
        #expect(creations == 1)
        #expect(try ModelContext(container).fetchCount(FetchDescriptor<MachinePhoto>()) == 1)
    }

    /// The machine as the screen holds it (the main context).
    private func scanned(in container: ModelContainer) throws -> MachineInstance {
        let gym = try gym(in: container)
        let created = try MachineCreation.create(draft(), at: gym.id, photo: bytes, in: container)
        return try #require(try container.mainContext.fetch(FetchDescriptor<MachineInstance>()).first { $0.id == created.machineID })
    }

    @Test func replacingDeletesTheOldRowAndMakesANewOne() throws {
        let container = try memoryContainer()
        let machine = try scanned(in: container)
        let oldID = try #require(machine.photo?.id)
        try MachinePhotos(context: container.mainContext).replace(on: machine, with: other)
        #expect(machine.photo?.data == other, "the screen's machine shows the new photo at once")
        let photos = try ModelContext(container).fetch(FetchDescriptor<MachinePhoto>())
        #expect(photos.count == 1, "the old photo is deleted, not left unlinked")
        #expect(photos.first?.data == other)
        #expect(photos.first?.id != oldID, "a new row, so a thumbnail keyed by the old id cannot show")
        #expect(photos.first?.machine?.id == machine.id)
    }

    @Test func removingDeletesTheRow() throws {
        let container = try memoryContainer()
        let machine = try scanned(in: container)
        try MachinePhotos(context: container.mainContext).remove(from: machine)
        #expect(machine.photo == nil)
        let context = ModelContext(container)
        #expect(try context.fetchCount(FetchDescriptor<MachinePhoto>()) == 0)
        #expect(try context.fetch(FetchDescriptor<MachineInstance>()).first?.photo == nil)
        // Removing again (nothing there) is not an error.
        try MachinePhotos(context: container.mainContext).remove(from: machine)
    }

    /// The first save fails: everything is as it was — the old photo on the machine, no new row, and nothing pending
    /// that a later save would write.
    @Test func aFailedReplaceOrRemoveKeepsThePhoto() throws {
        let container = try memoryContainer()
        let machine = try scanned(in: container)
        let main = container.mainContext
        let failing = MachinePhotos(context: main, save: { _ in throw SaveFailed() })
        #expect(throws: SaveFailed.self) { try failing.replace(on: machine, with: other) }
        #expect(machine.photo?.data == bytes)
        #expect(throws: SaveFailed.self) { try failing.remove(from: machine) }
        #expect(machine.photo?.data == bytes)
        try main.save()  // whatever the failures left pending
        let photos = try ModelContext(container).fetch(FetchDescriptor<MachinePhoto>())
        #expect(photos.map(\.data) == [bytes])
        #expect(photos.first?.machine?.id == machine.id)
    }

    /// Only the second save (the emptied row's deletion) fails, and the app stops before any other save
    /// (codex-review-05 #2): on an on-disk store reopened fresh, no row holds the old bytes; the empty, unlinked row left
    /// behind goes with the next launch's sweep.
    @Test func aFailedDeletionLeavesNoBytesAndTheSweepFinishesIt() throws {
        for removing in [false, true] {
            let directory = FileManager.default.temporaryDirectory.appending(path: "photo-\(UUID().uuidString)")
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            defer { try? FileManager.default.removeItem(at: directory) }
            let url = directory.appending(path: "default.store")
            let secret = Data((0..<40_000).map { _ in UInt8.random(in: 0...255) })
            let fresh = Data((0..<1_000).map { _ in UInt8.random(in: 0...255) })
            do {
                let container = try WorkoutTrackerStore.makeContainer(url: url)
                let gym = Gym(name: "Iron Temple")
                let setup = ModelContext(container)
                setup.insert(gym)
                try setup.save()
                let created = try MachineCreation.create(draft(), at: gym.id, photo: secret, in: container)
                // The screen's context, never saved again after the failure.
                let screen = ModelContext(container)
                screen.autosaveEnabled = false
                let machine = try #require(try screen.fetch(FetchDescriptor<MachineInstance>()).first { $0.id == created.machineID })
                var saves = 0
                let secondFails = MachinePhotos(context: screen, save: { context in
                    saves += 1
                    if saves == 2 { throw SaveFailed() }
                    try context.save()
                })
                if removing { try secondFails.remove(from: machine) } else { try secondFails.replace(on: machine, with: fresh) }
                #expect(machine.photo?.data == (removing ? nil : fresh))
            }
            let reopened = try WorkoutTrackerStore.makeContainer(url: url)
            let context = ModelContext(reopened)
            let rows = try context.fetch(FetchDescriptor<MachinePhoto>())
            #expect(!rows.contains { $0.data == secret }, "no row keeps the old picture (\(removing ? "remove" : "replace"))")
            #expect(rows.filter { $0.machine == nil }.allSatisfy { $0.data == nil }, "what is left unlinked is empty")
            #expect(try MachinePhotos(context: context).sweepEmptyOrphans() == 1)
            let after = try ModelContext(reopened).fetch(FetchDescriptor<MachinePhoto>())
            #expect(after.map(\.data) == (removing ? [] : [fresh]))
        }
    }

    /// The sweep deletes only rows with no machine AND no bytes: a photo with bytes is never deleted by it.
    @Test func theSweepNeverTouchesAPhotoWithBytes() throws {
        let container = try memoryContainer()
        let machine = try scanned(in: container)
        let context = container.mainContext
        let unlinkedWithBytes = MachinePhoto(data: other)
        let empty = MachinePhoto(data: Data())
        empty.data = nil
        context.insert(unlinkedWithBytes)
        context.insert(empty)
        try context.save()
        #expect(try MachinePhotos(context: context).sweepEmptyOrphans() == 1)
        let left = try ModelContext(container).fetch(FetchDescriptor<MachinePhoto>())
        #expect(Set(left.compactMap(\.data)) == [bytes, other])
        #expect(machine.photo?.data == bytes)
        #expect(try MachinePhotos(context: context).sweepEmptyOrphans() == 0, "nothing more to do")
    }

    /// D10: Delete Machine archives it, and Restore brings it back exactly as it was — its photo too.
    @Test func aDeletedMachineKeepsItsPhotoAndRestoresWithIt() throws {
        let container = try memoryContainer()
        let gym = try gym(in: container)
        let created = try MachineCreation.create(draft(), at: gym.id, photo: bytes, in: container)
        let context = container.mainContext
        let machine = try #require(try context.fetch(FetchDescriptor<MachineInstance>()).first { $0.id == created.machineID })
        try EquipmentLifecycle(context: context).archive(machine)
        #expect(try ModelContext(container).fetch(FetchDescriptor<MachinePhoto>()).map(\.data) == [bytes])
        try EquipmentLifecycle(context: context).restore(machine)
        #expect(machine.photo?.data == bytes)
    }

    @Test func noSettingIsStoredOutsideTheDatabase() throws {
        let model = try #require(NSManagedObjectModel.makeManagedObjectModel(for: WorkoutTrackerStore.modelTypes))
        let photo = try #require(model.entitiesByName["MachinePhoto"]?.attributesByName["data"])
        #expect(!photo.allowsExternalBinaryDataStorage, "a safety copy carries only the SQLite files")
        let relationship = try #require(model.entitiesByName["MachineInstance"]?.relationshipsByName["photo"])
        #expect(relationship.deleteRule == .cascadeDeleteRule)
        #expect(relationship.isOptional, "CloudKit-compatible: optional")
    }
}

// MARK: - What is kept

struct MachinePhotoKeptCopyTests {
    /// A JPEG with a location and camera details, as a phone's camera roll holds one.
    private func photoWithMetadata(width: Int, height: Int, orientation: Int = 1) throws -> Data {
        let image = UIGraphicsImageRenderer(size: CGSize(width: width, height: height),
                                            format: { let f = UIGraphicsImageRendererFormat(); f.scale = 1; return f }())
            .image { context in
                UIColor.orange.setFill(); context.fill(CGRect(x: 0, y: 0, width: width / 2, height: height))
                UIColor.blue.setFill(); context.fill(CGRect(x: width / 2, y: 0, width: width / 2, height: height))
            }
        let data = NSMutableData()
        let destination = try #require(CGImageDestinationCreateWithData(data, UTType.jpeg.identifier as CFString, 1, nil))
        let properties: [CFString: Any] = [
            kCGImagePropertyOrientation: orientation,
            kCGImagePropertyGPSDictionary: [kCGImagePropertyGPSLatitude: 37.5, kCGImagePropertyGPSLatitudeRef: "N",
                                            kCGImagePropertyGPSLongitude: 127.0, kCGImagePropertyGPSLongitudeRef: "E"],
            kCGImagePropertyTIFFDictionary: [kCGImagePropertyTIFFMake: "Apple", kCGImagePropertyTIFFModel: "iPhone 15 Pro Max"],
            kCGImagePropertyExifDictionary: [kCGImagePropertyExifLensModel: "Back Camera"],
        ]
        CGImageDestinationAddImage(destination, try #require(image.cgImage), properties as CFDictionary)
        #expect(CGImageDestinationFinalize(destination))
        return data as Data
    }

    private func properties(of data: Data) throws -> [CFString: Any] {
        let source = try #require(CGImageSourceCreateWithData(data as CFData, nil))
        return try #require(CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any])
    }

    @Test func theKeptCopyIsSmallAndCarriesNoLocationOrCameraDetails() throws {
        let original = try photoWithMetadata(width: 3_000, height: 4_000)
        #expect(try properties(of: original)[kCGImagePropertyGPSDictionary] != nil, "the case: a located photo")
        let image = try #require(UIImage(data: original))
        let kept = try #require(EquipmentPhoto.keepable(image))
        let props = try properties(of: kept)
        #expect(props[kCGImagePropertyGPSDictionary] == nil)
        let tiff = props[kCGImagePropertyTIFFDictionary] as? [CFString: Any]
        #expect(tiff?[kCGImagePropertyTIFFMake] == nil && tiff?[kCGImagePropertyTIFFModel] == nil)
        #expect((props[kCGImagePropertyExifDictionary] as? [CFString: Any])?[kCGImagePropertyExifLensModel] == nil)
        #expect(props[kCGImagePropertyPixelWidth] as? Int == 450)
        #expect(props[kCGImagePropertyPixelHeight] as? Int == 600, "at most 600 px on the long side")
        #expect(kept.count < 120_000)
    }

    /// A library photo stored sideways with an orientation flag is kept drawn upright, with no flag left to lose.
    @Test func aSidewaysLibraryPhotoIsKeptUpright() throws {
        let original = try photoWithMetadata(width: 800, height: 400, orientation: 6)  // 6: rotate 90° to view
        let image = try #require(UIImage(data: original))
        #expect(image.size == CGSize(width: 400, height: 800), "the case: shown portrait")
        let kept = try #require(EquipmentPhoto.keepable(image))
        let props = try properties(of: kept)
        #expect(props[kCGImagePropertyPixelWidth] as? Int == 300)
        #expect(props[kCGImagePropertyPixelHeight] as? Int == 600)
        #expect((props[kCGImagePropertyOrientation] as? Int ?? 1) == 1)
    }

    /// codex-review-05 #3: a scan's photo that cannot be encoded stops the Add — no machine, exercise or photo — and a
    /// retry that can encode it adds one machine with its photo.
    @MainActor @Test func aPhotoThatCannotBeKeptStopsTheAddUntilItCan() throws {
        #expect(try EquipmentPhoto.keptData(for: nil) == nil, "no photo: nothing to keep")
        let schema = WorkoutTrackerStore.schema
        let container = try ModelContainer(for: schema, configurations: [ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)])
        let gym = Gym(name: "Iron Temple")
        container.mainContext.insert(gym)
        try container.mainContext.save()
        var draft = MachineDraft()
        draft.exercises = [MachineDraft.ExerciseRow(name: "Brand New Press")]
        draft.model = "Fixture Brand"
        let image = MachinePhotoFixture.drawn(variant: 1)
        var attempt = MachineAddAttempt()
        func add(encode: @escaping (UIImage) -> Data?) throws -> UUID {
            try attempt.run(create: {
                try MachineCreation.create(draft, at: gym.id, photo: try EquipmentPhoto.keptData(for: image, encode: encode),
                                           in: container)
            }, then: { $0.machineID })
        }
        #expect(throws: MachineCreationError.photoUnreadable) { _ = try add(encode: { _ in nil }) }
        let context = ModelContext(container)
        #expect(try context.fetchCount(FetchDescriptor<MachineInstance>()) == 0)
        #expect(try context.fetchCount(FetchDescriptor<MachinePhoto>()) == 0)
        #expect(try context.fetch(FetchDescriptor<Exercise>()).allSatisfy { $0.name != "Brand New Press" })
        #expect(MachineCreation.failureText(MachineCreationError.photoUnreadable, saved: false)
                == "The photo couldn’t be kept. Try again, or retake it.")

        let id = try add(encode: EquipmentPhoto.keepable)
        let machines = try ModelContext(container).fetch(FetchDescriptor<MachineInstance>())
        #expect(machines.map(\.id) == [id])
        #expect(machines.first?.photo?.data?.isEmpty == false)
    }

    @Test func aThumbnailIsDecodedSmall() throws {
        let kept = try #require(EquipmentPhoto.keepable(MachinePhotoFixture.drawn(variant: 2)))
        let thumb = try #require(MachinePhotoThumbnails.downsample(kept, maxPixels: 120))
        #expect(max(thumb.size.width * thumb.scale, thumb.size.height * thumb.scale) <= 120)
    }
}

// MARK: - Export (v19)

@MainActor
struct MachinePhotoExportTests {
    @Test func theExportSaysThereIsAPhotoAndCarriesNoneOfIt() throws {
        let container = try memoryContainer()
        let context = ModelContext(container)
        let gym = Gym(name: "Iron Temple")
        let scanned = MachineInstance(label: "Leg Press", gym: gym)
        let typed = MachineInstance(label: "Pec Deck", gym: gym)
        context.insert(gym); context.insert(scanned); context.insert(typed)
        let bytes = Data((0..<4_000).map { UInt8(($0 * 7) % 256) })
        let photo = MachinePhoto(data: bytes)
        context.insert(photo)
        scanned.photo = photo
        try context.save()

        let snapshot = try ExportCollector().snapshot(from: context)
        #expect(snapshot.schemaVersion == 20)
        #expect(snapshot.machines.first { $0.id == scanned.id }?.hasPhoto == true)
        #expect(snapshot.machines.first { $0.id == typed.id }?.hasPhoto == nil, "omitted, not false")
        let json = try ExportJSON.data(snapshot)
        let text = String(decoding: json, as: UTF8.self)
        #expect(!text.contains(bytes.base64EncodedString()), "never the photo's bytes")
        #expect(!text.contains("\"photo\""))
        let object = try #require(try JSONSerialization.jsonObject(with: json) as? [String: Any])
        let machines = try #require(object["machines"] as? [[String: Any]])
        #expect(machines.first { $0["label"] as? String == "Pec Deck" }?["hasPhoto"] == nil)
        #expect(machines.first { $0["label"] as? String == "Leg Press" }?["hasPhoto"] as? Bool == true)
    }

    /// A v18 backup (no `hasPhoto`) still reads.
    @Test func aVersionEighteenBackupStillReads() throws {
        let container = try memoryContainer()
        let context = ModelContext(container)
        let gym = Gym(name: "Iron Temple")
        let machine = MachineInstance(label: "Leg Press", gym: gym)
        context.insert(gym); context.insert(machine)
        try context.save()
        var object = try #require(try JSONSerialization.jsonObject(
            with: ExportJSON.data(ExportCollector().snapshot(from: context))) as? [String: Any])
        object["schemaVersion"] = 18
        let decoded = try ExportJSON.decode(try JSONSerialization.data(withJSONObject: object))
        #expect(decoded.schemaVersion == 18)
        #expect(decoded.machines.map(\.id) == [machine.id])
        #expect(decoded.machines.first?.hasPhoto == nil)
    }
}
