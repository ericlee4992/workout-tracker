import CoreData
import CryptoKit
import Foundation
import SQLite3
import Testing

/// Reading store fixtures without Core Data (which would migrate them): table names, row counts, every entity row column
/// for column, the stored model's fingerprint, and a private copy to open. Moved from `MachineNotesRemovalTests`
/// (machine settings 02, codex-review-02/02b) for machine updates 05's migration tests.
enum StoreFixture {
    /// Table names in a SQLite file, read without Core Data (which would migrate it).
    static func tableNames(in url: URL) throws -> Set<String> {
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

    static func rowCount(of table: String, in url: URL) throws -> Int {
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

    /// Every retained entity table's rows, column for column, keyed by table: each row its `quote()`d values in primary-key
    /// order. `Z_ENT` is left out — Core Data may renumber entities when one is removed; every other column must match.
    /// Core Data's own bookkeeping (`Z_…`) and persistent-history (`A…`) tables are not user data and are skipped.
    static func entityRows(in url: URL, columnsFrom reference: URL? = nil, excluding: Set<String> = []) throws -> [String: [String]] {
        let source = reference ?? url
        var db: OpaquePointer?
        guard sqlite3_open_v2(url.path, &db, SQLITE_OPEN_READONLY, nil) == SQLITE_OK else {
            sqlite3_close(db)
            throw CocoaError(.fileReadUnknown)
        }
        defer { sqlite3_close(db) }
        func strings(_ sql: String, in db: OpaquePointer?) throws -> [String] {
            var statement: OpaquePointer?
            guard sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK else {
                sqlite3_finalize(statement)
                throw CocoaError(.fileReadCorruptFile, userInfo: [NSDebugDescriptionErrorKey: sql])
            }
            defer { sqlite3_finalize(statement) }
            var out: [String] = []
            var step = sqlite3_step(statement)
            while step == SQLITE_ROW {
                out.append(sqlite3_column_text(statement, 0).map { String(cString: $0) } ?? "NULL")
                step = sqlite3_step(statement)
            }
            // A read that stops on an error is not "no more rows" (codex-review-02b #1): an unreadable table would
            // otherwise compare equal to an empty one.
            guard step == SQLITE_DONE else {
                throw CocoaError(.fileReadCorruptFile, userInfo: [
                    NSDebugDescriptionErrorKey: "\(sql): \(String(cString: sqlite3_errmsg(db)))"])
            }
            return out
        }
        // The columns come from the reference (the original fixture): a column the migration lost fails the query.
        var refDB: OpaquePointer?
        guard sqlite3_open_v2(source.path, &refDB, SQLITE_OPEN_READONLY, nil) == SQLITE_OK else {
            sqlite3_close(refDB)
            throw CocoaError(.fileReadUnknown)
        }
        defer { sqlite3_close(refDB) }
        let tables = try strings("SELECT name FROM sqlite_master WHERE type = 'table' AND name LIKE 'Z%' AND name NOT LIKE 'Z\\_%' ESCAPE '\\' ORDER BY name", in: refDB)
            .filter { !excluding.contains($0) }
        var result: [String: [String]] = [:]
        for table in tables {
            let columns = try strings("SELECT name FROM pragma_table_info('\(table)') WHERE name != 'Z_ENT' ORDER BY name", in: refDB)
            // Each value by its type, its quoted form (exact for REAL) and its full bytes (codex-review-02b #2: `quote()`
            // alone stops a TEXT value at an embedded NUL, so a changed suffix compared equal).
            let row = columns.map { "typeof(\($0)) || ':' || quote(\($0)) || ':' || hex(CAST(\($0) AS BLOB))" }
                .joined(separator: " || char(31) || ")
            result[table] = try strings("SELECT \(row) FROM \(table) ORDER BY Z_PK", in: db)
        }
        return result
    }

    static func fingerprint(ofStoreAt url: URL) throws -> String {
        let metadata = try NSPersistentStoreCoordinator.metadataForPersistentStore(type: .sqlite, at: url)
        let hashes = try #require(metadata[NSStoreModelVersionHashesKey] as? [String: Data])
        let hex = { (data: Data) in data.map { String(format: "%02x", $0) }.joined() }
        let lines = hashes.sorted { $0.key < $1.key }.map { "\($0.key):\(hex($0.value))" }
        return hex(Data(SHA256.hash(data: Data(lines.joined(separator: "\n").utf8))))
    }

    /// A private copy of a fixture, so opening it (which migrates it) never touches the bundle's file.
    static func copy(_ url: URL, named name: String) throws -> (url: URL, cleanup: () -> Void) {
        let directory = FileManager.default.temporaryDirectory
            .appending(path: "\(name)-\(UUID().uuidString)", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let copy = directory.appending(path: "default.store")
        try FileManager.default.copyItem(at: url, to: copy)
        return (copy, { try? FileManager.default.removeItem(at: directory) })
    }
}
