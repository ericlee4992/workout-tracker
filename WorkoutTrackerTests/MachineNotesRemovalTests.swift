import CoreData
import CryptoKit
import Foundation
import SQLite3
import SwiftData
import Testing
@testable import WorkoutTracker

// Machine settings 02 (D97, reopens D91): My settings is gone, its stored notes with it — the user chose deletion
// knowing it is a stored-format change (Gate S) and that every saved note is lost. These tests prove the removal is
// safe for everything else: a store written by the format the phone and testers have (`a9e75644…`) with notes in it
// opens cleanly, N1's safety copy runs first, every other row survives; and a backup written before the removal (v15–
// v17, which carries the notes) still reads.

/// The old notes' table, as Core Data named it for the removed model. Named here only to prove it is gone.
private let removedNotesTable = "ZMACHINESETTINGSNOTE"

/// Table names in a SQLite file, read without Core Data (which would migrate it).
private func tableNames(in url: URL) throws -> Set<String> {
    var db: OpaquePointer?
    guard sqlite3_open_v2(url.path, &db, SQLITE_OPEN_READONLY, nil) == SQLITE_OK else {
        sqlite3_close(db)
        throw CocoaError(.fileReadUnknown)
    }
    defer { sqlite3_close(db) }
    var statement: OpaquePointer?
    guard sqlite3_prepare_v2(db, "SELECT name FROM sqlite_master WHERE type = 'table'", -1, &statement, nil) == SQLITE_OK
    else { throw CocoaError(.fileReadCorruptFile) }
    defer { sqlite3_finalize(statement) }
    var names = Set<String>()
    while sqlite3_step(statement) == SQLITE_ROW {
        if let text = sqlite3_column_text(statement, 0) { names.insert(String(cString: text)) }
    }
    return names
}

private func rowCount(of table: String, in url: URL) throws -> Int {
    var db: OpaquePointer?
    guard sqlite3_open_v2(url.path, &db, SQLITE_OPEN_READONLY, nil) == SQLITE_OK else {
        sqlite3_close(db)
        throw CocoaError(.fileReadUnknown)
    }
    defer { sqlite3_close(db) }
    var statement: OpaquePointer?
    guard sqlite3_prepare_v2(db, "SELECT count(*) FROM \(table)", -1, &statement, nil) == SQLITE_OK,
          sqlite3_step(statement) == SQLITE_ROW
    else { sqlite3_finalize(statement); throw CocoaError(.fileReadCorruptFile) }
    defer { sqlite3_finalize(statement) }
    return Int(sqlite3_column_int64(statement, 0))
}

private func fingerprint(ofStoreAt url: URL) throws -> String {
    let metadata = try NSPersistentStoreCoordinator.metadataForPersistentStore(type: .sqlite, at: url)
    let hashes = try #require(metadata[NSStoreModelVersionHashesKey] as? [String: Data])
    let hex = { (data: Data) in data.map { String(format: "%02x", $0) }.joined() }
    let lines = hashes.sorted { $0.key < $1.key }.map { "\($0.key):\(hex($0.value))" }
    return hex(Data(SHA256.hash(data: Data(lines.joined(separator: "\n").utf8))))
}

/// A private copy of a fixture, so opening it (which migrates it) never touches the bundle's file.
private func copyOfFixture(_ url: URL, named name: String) throws -> (url: URL, cleanup: () -> Void) {
    let directory = FileManager.default.temporaryDirectory
        .appending(path: "\(name)-\(UUID().uuidString)", directoryHint: .isDirectory)
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    let copy = directory.appending(path: "default.store")
    try FileManager.default.copyItem(at: url, to: copy)
    return (copy, { try? FileManager.default.removeItem(at: directory) })
}

/// `Fixtures/Build22.store`: the design sample with Gyms, History, Live and the old My settings notes (three: Chest
/// Press 2's, and the Cable Station's for the pushdown and the crossover), written by 0.2.0 (22)'s code before the
/// removal (`bc7bbe97`, launch arguments `-uiTestReset -uiTestDesignSample -uiTestDesignGyms -uiTestDesignHistory
/// -uiTestDesignLive -uiTestDesignMySettings`), WAL checkpointed into one file; then one machine's own type set
/// (`Shoulder Press` → `plateLoaded`, a raw value pinned by `StoreFormatGuardTests`) so D96's column carries a value.
@MainActor
struct MachineNotesRemovalMigrationTests {
    private final class BundleMarker {}

    private func fixtureURL() throws -> URL {
        try #require(Bundle(for: BundleMarker.self).url(forResource: "Build22", withExtension: "store"),
                     "the build 22 fixture must ship with the test bundle")
    }

    @Test func theFixtureIsInBuildTwentyTwosFormatAndHasNotes() throws {
        let url = try fixtureURL()
        #expect(try fingerprint(ofStoreAt: url) == StoreFormatGuardTests.build22Fingerprint)
        #expect(try rowCount(of: removedNotesTable, in: url) == 3, "the fixture holds the notes the removal drops")
    }

    @Test func theSafetyCopySeesTheChangeBeforeTheOpen() throws {
        let model = NSManagedObjectModel.makeManagedObjectModel(for: WorkoutTrackerStore.modelTypes)
        #expect(SafetyCopies.storeNeedsCopy(at: try fixtureURL(), model: model))
    }

    @Test func everyOtherRowSurvivesAndTheNotesAreGone() throws {
        let fixture = try copyOfFixture(try fixtureURL(), named: "build-22")
        defer { fixture.cleanup() }
        do {
            let container = try WorkoutTrackerStore.makeContainer(url: fixture.url)
            let context = ModelContext(container)
            #expect(try context.fetchCount(FetchDescriptor<Workout>()) == 8)
            #expect(try context.fetchCount(FetchDescriptor<ExerciseEntry>()) > 0)
            #expect(try context.fetchCount(FetchDescriptor<SetRecord>()) == 73)
            #expect(try context.fetchCount(FetchDescriptor<Workout>(predicate: #Predicate { $0.finishedAt == nil })) == 1,
                    "the live workout is still in progress")
            let machines = try context.fetch(FetchDescriptor<MachineInstance>())
            #expect(machines.count == 13)
            let station = try #require(machines.first { $0.label == "Cable Station" })
            #expect(station.model != nil && station.gym != nil, "a machine that had notes keeps its model and gym")
            let shoulder = try #require(machines.first { $0.label == "Shoulder Press" })
            #expect(shoulder.equipmentType == .plateLoaded, "D96's own type survives the migration")
            #expect(machines.filter { $0.equipmentType != nil }.count == 1)

            // A machine that had notes can still be deleted; its history stays (D1/D8: nullify).
            let pressEntries = try #require(machines.first { $0.label == "Chest Press 2" }?.entries?.count)
            #expect(pressEntries > 0)
            let entriesBefore = try context.fetchCount(FetchDescriptor<ExerciseEntry>())
            context.delete(try #require(machines.first { $0.label == "Chest Press 2" }))
            try context.save()
            #expect(try ModelContext(container).fetchCount(FetchDescriptor<MachineInstance>()) == 12)
            #expect(try ModelContext(container).fetchCount(FetchDescriptor<ExerciseEntry>()) == entriesBefore)
        }
        // After the open: the notes' table is gone from the file, and the store now carries the new format.
        #expect(!(try tableNames(in: fixture.url)).contains(removedNotesTable))
        #expect(try fingerprint(ofStoreAt: fixture.url) == StoreFormatGuardTests.approvedFingerprint)
        // A second launch opens it without another migration.
        let model = NSManagedObjectModel.makeManagedObjectModel(for: WorkoutTrackerStore.modelTypes)
        #expect(!SafetyCopies.storeNeedsCopy(at: fixture.url, model: model))
        let again = ModelContext(try WorkoutTrackerStore.makeContainer(url: fixture.url))
        #expect(try again.fetchCount(FetchDescriptor<MachineInstance>()) == 12)
    }

    /// Build 16's store (the format before notes existed) still opens with every row: a phone that skipped every build
    /// in between migrates in one step.
    @Test func buildSixteensStoreStillOpens() throws {
        let url = try #require(Bundle(for: BundleMarker.self).url(forResource: "Build16", withExtension: "store"))
        #expect(try fingerprint(ofStoreAt: url) == StoreFormatGuardTests.build16Fingerprint)
        let fixture = try copyOfFixture(url, named: "build-16")
        defer { fixture.cleanup() }
        let context = ModelContext(try WorkoutTrackerStore.makeContainer(url: fixture.url))
        #expect(try context.fetchCount(FetchDescriptor<Workout>()) == 7)
        #expect(try context.fetchCount(FetchDescriptor<SetRecord>()) == 58)
        #expect(try context.fetchCount(FetchDescriptor<MachineInstance>()) == 12)
    }
}

/// D97: exports stop carrying notes (v18), and a backup written before the removal still reads — its notes ignored.
struct MachineNotesRemovalExportTests {
    @Test func anOlderBackupWithNotesStillReadsAndANewOneCarriesNone() throws {
        let schema = WorkoutTrackerStore.schema
        let container = try ModelContainer(
            for: schema, configurations: [ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)])
        let context = ModelContext(container)
        let gym = Gym(name: "Iron Temple")
        let machine = MachineInstance(label: "Cable Station", gym: gym)
        context.insert(gym)
        context.insert(machine)
        try context.save()

        let current = try ExportCollector().snapshot(from: context)
        #expect(current.schemaVersion == 18)
        let fresh = try #require(try JSONSerialization.jsonObject(with: try ExportJSON.data(current)) as? [String: Any])
        #expect(fresh["machineSettings"] == nil)
        #expect((fresh["counts"] as? [String: Any])?["machineSettings"] == nil)

        // A v17 backup, as 0.2.0 (22) wrote it: the notes and their count.
        var old = fresh
        old["schemaVersion"] = 17
        old["machineSettings"] = [[
            "id": UUID().uuidString, "machineID": machine.id.uuidString, "exerciseID": UUID().uuidString,
            "text": "Seat 4 · back pad 2", "updatedAt": "2026-12-04T10:00:00.000-05:00",
        ]]
        var counts = try #require(old["counts"] as? [String: Any])
        counts["machineSettings"] = 1
        old["counts"] = counts
        let decoded = try ExportJSON.decode(try JSONSerialization.data(withJSONObject: old))
        #expect(decoded.schemaVersion == 17)
        #expect(decoded.machines.map(\.id) == [machine.id], "everything else reads as written")
        #expect(decoded.gyms.map(\.id) == [gym.id])
        let reencoded = try #require(try JSONSerialization.jsonObject(with: try ExportJSON.data(decoded)) as? [String: Any])
        #expect(reencoded["machineSettings"] == nil, "the notes are ignored, not carried forward")
    }
}
