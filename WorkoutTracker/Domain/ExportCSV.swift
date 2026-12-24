import Foundation

// Milestone 3, ticket 01 — the spreadsheet export: one row per logged set,
// fully denormalized. Pure `ExportSnapshot → String`; no UI, no SwiftData.
//
// This is the format Strong's export would be if it were honest: it carries the
// four things theirs cannot express (SPEC line 88) — an explicit unit per set,
// stable UUIDs, set types, and the full equipment context the set was performed
// in. Context columns come from the entry's D23 snapshot once it has one, so a
// gym renamed today does not rewrite last year's rows; a draft entry, which has
// no snapshot yet, reports its live equipment (see `ExportCollector.context`).
//
// Scope, stated plainly (D30 as amended by codex-review finding 6): this file
// is a ledger of strength sets and cardio segments. A workout/entry with neither
// has no row. A workout or entry that holds no set at all
// has no row here — "one row per set" has nowhere to put it. The JSON export is
// the complete backup and does carry those objects.

enum ExportCSV {

    /// The original 37 columns followed by append-only cardio columns. `work-record/milestone-3-export/spec.md` documents
    /// each one's source; the order is part of the format — appending is safe,
    /// reordering is not, and so is changing what an existing column means
    /// (codex-review 02 caught a first cut that did).
    static let header = [
        "workoutID", "workoutStartedAt", "workoutFinishedAt", "workoutName", "workoutNotes",
        "gymID", "gymName",
        "entryID", "entryOrder", "exerciseID", "exerciseName", "loadType", "equipmentTag",
        "machineID", "machineLabel", "modelID", "manufacturer", "modelDisplayName",
        "setID", "setOrder", "setType", "reps", "weight", "unit", "weightKg",
        "completed", "completedAt",
        // Appended, never inserted: a consumer reading the first 27 columns of
        // a v1 export still reads them correctly here (D30).
        "presetID", "presetName",
        // v3 (D39): the bar a barbell/Smith set was loaded on, empty when the
        // weight was entered as a total. `weight` above is the TOTAL in both
        // cases — these columns say how it was arrived at, and a consumer that
        // adds them to `weight` is double-counting the bar.
        "barWeight", "barWeightKg",
        // v4 (D44): the workout's heart-rate summary, repeated on each of its
        // set rows the way `workoutNotes` already is. Empty when no sensor ran
        // — a consumer must read empty as "not measured", never as zero.
        // `zoneSeconds` is JSON-only: it is an array, and a flat ledger of sets
        // has nowhere honest to put one (the same narrowing D30 makes for
        // setless objects).
        "workoutAvgHeartRate", "workoutMaxHeartRate", "workoutActiveCalories",
        // v5 (D48): entries sharing a superset id were performed alternately,
        // with rest taken after the last of them. Empty for an ordinary
        // exercise, which is every row exported before supersets existed.
        "supersetGroupID",
        // v6 (milestone 9): the name the user typed for the workout, repeated
        // on each of its rows like `workoutName`. Empty when none was typed;
        // `workoutName` (column 4) keeps meaning the template it came from.
        "workoutTypedName",
        // v7 (D51): what this row's exercise was called before the dumbbell
        // reclassification rewrote it; empty for every other row. The
        // provenance travels with the rows it explains.
        "reclassifiedFrom",
        // v10: cardio is its own row kind; strength columns retain their meaning.
        "rowKind", "cardioID", "cardioActivity", "cardioStartedAt", "cardioEndedAt",
        "cardioActiveSeconds", "cardioAutomaticMeters", "cardioDistanceSource",
        "cardioEnteredDistance", "cardioEnteredUnit", "cardioDisplayUnit",
        "cardioAvgHeartRate", "cardioMaxHeartRate", "cardioActiveCalories",
        // v20 (D108): `perSide` or `total` for a set on a plate-loaded machine, how its `weight` (the total) was entered. Empty for
        // every other row, and for sets logged before the app asked.
        "weightEntry",
    ]

    /// RFC 4180 line terminator. Excel on Windows still wants CRLF; every
    /// other reader tolerates it.
    static let lineTerminator = "\r\n"

    /// The file as text, without the BOM. Rows are ordered exactly as the
    /// snapshot is (workout `startedAt` → id → entry `order` → set `order`),
    /// so re-exporting unchanged data reproduces the same bytes.
    static func render(_ snapshot: ExportSnapshot) -> String {
        var lines = [row(header)]
        for workout in snapshot.workouts {
            for entry in workout.entries {
                for set in entry.sets {
                    lines.append(row(fields(workout: workout, entry: entry, set: set)))
                }
            }
            for cardio in workout.cardioSegments ?? [] {
                var values = Array(repeating: "", count: header.count)
                let fields: [String: String] = [
                    "workoutID": workout.id.uuidString, "workoutStartedAt": workout.startedAt,
                    "workoutFinishedAt": workout.finishedAt ?? "", "workoutName": workout.sourceTemplateName ?? "",
                    "workoutTypedName": workout.name ?? "", "workoutNotes": workout.notes,
                    "gymID": workout.gymID?.uuidString ?? "", "gymName": workout.gymName ?? "",
                    "rowKind": "cardio", "cardioID": cardio.id.uuidString, "cardioActivity": cardio.activity,
                    "cardioStartedAt": cardio.startedAt, "cardioEndedAt": cardio.endedAt ?? "",
                    "cardioActiveSeconds": WeightMath.storageNumber(activeSeconds(cardio, exportedAt: snapshot.exportedAt)),
                    "cardioAutomaticMeters": cardio.automaticDistanceMeters.map(WeightMath.storageNumber) ?? "",
                    "cardioDistanceSource": cardio.distanceSource ?? "",
                    "cardioEnteredDistance": cardio.manualDistanceValue.map(WeightMath.storageNumber) ?? "",
                    "cardioEnteredUnit": cardio.manualDistanceUnit ?? "", "cardioDisplayUnit": cardio.displayUnit,
                    "cardioAvgHeartRate": cardio.averageHeartRate.map(String.init) ?? "",
                    "cardioMaxHeartRate": cardio.maxHeartRate.map(String.init) ?? "",
                    "cardioActiveCalories": cardio.activeEnergyKilocalories.map(WeightMath.storageNumber) ?? ""]
                for (index, key) in header.enumerated() { values[index] = fields[key] ?? "" }
                lines.append(row(values))
            }
        }
        // Trailing terminator: a text file's last line ends, and appending to
        // the file later cannot glue two rows together.
        return lines.joined(separator: lineTerminator) + lineTerminator
    }

    /// UTF-8 bytes with a byte-order mark (D32). The BOM is for Excel, which
    /// otherwise decodes a UTF-8 CSV as the system code page and mojibakes any
    /// gym or exercise name that is not ASCII.
    static func data(_ snapshot: ExportSnapshot) -> Data {
        Data("\u{FEFF}".utf8) + Data(render(snapshot).utf8)
    }

    // MARK: - Rows

    private static func fields(
        workout: ExportSnapshot.Workout,
        entry: ExportSnapshot.Entry,
        set: ExportSnapshot.SetRow
    ) -> [String] {
        let values: [String] = [
            workout.id.uuidString,
            workout.startedAt,
            workout.finishedAt ?? "",
            // Column 4 is, and stays, the TEMPLATE name: a v1–v5 consumer reads
            // provenance here and must keep reading it. The typed name is a
            // new column at the end (codex-review 02, high).
            workout.sourceTemplateName ?? "",
            workout.notes,
            entry.gymID?.uuidString ?? "",
            entry.gymName ?? "",
            entry.id.uuidString,
            String(entry.order),
            entry.exerciseID.uuidString,
            entry.exerciseName,
            entry.loadType.rawValue,
            entry.freeWeightTag?.rawValue ?? "",
            entry.machineID?.uuidString ?? "",
            entry.machineLabel ?? "",
            entry.modelID?.uuidString ?? "",
            entry.modelManufacturer ?? "",
            entry.modelDisplayName ?? "",
            set.id.uuidString,
            String(set.order),
            set.type.rawValue,
            set.reps.map(String.init) ?? "",
            // As entered and normalized, both at full precision, both with a
            // locale-independent decimal point (D29/D25). No converted value
            // and no ≈ ever reaches a file.
            set.weight.map(WeightMath.storageNumber) ?? "",
            set.unit.rawValue,
            set.weightKg.map(WeightMath.storageNumber) ?? "",
            set.completedAt == nil ? "false" : "true",
            set.completedAt ?? "",
            entry.presetID?.uuidString ?? "",
            entry.presetName ?? "",
            set.barWeight.map(WeightMath.storageNumber) ?? "",
            set.barWeightKg.map(WeightMath.storageNumber) ?? "",
            workout.averageHeartRate.map(String.init) ?? "",
            workout.maxHeartRate.map(String.init) ?? "",
            workout.activeEnergyKilocalories.map(WeightMath.storageNumber) ?? "",
            entry.supersetGroupID?.uuidString ?? "",
            workout.name ?? "",
            entry.reclassifiedFromExerciseName ?? "",
        ]
        return values + ["strength"] + Array(repeating: "", count: header.count - 39) + [set.weightEntry?.rawValue ?? ""]
    }

    private static func activeSeconds(_ cardio: ExportSnapshot.Cardio, exportedAt: String) -> Double {
        guard cardio.endedAt == nil, let started = cardio.activeStartedAt else { return cardio.accumulatedActiveSeconds }
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        guard let start = formatter.date(from: started), let end = formatter.date(from: exportedAt) else {
            return cardio.accumulatedActiveSeconds
        }
        return cardio.accumulatedActiveSeconds + max(0, end.timeIntervalSince(start))
    }

    private static func row(_ fields: [String]) -> String {
        fields.map(escaped).joined(separator: ",")
    }

    /// RFC 4180 quoting: quote a field only when it must be quoted, and double
    /// any quote inside it. User text goes in verbatim otherwise — no
    /// formula-injection prefixing (D32): silently editing the user's own notes
    /// to protect them from their own spreadsheet is the wrong trade in a file
    /// whose entire job is to be a faithful copy.
    static func escaped(_ field: String) -> String {
        // Scalars, not Characters: Swift reads a CRLF pair as ONE Character
        // ("\r\n"), so comparing Characters against "\r" and "\n" silently
        // misses a Windows newline pasted into a note — the field would go out
        // unquoted and a strict reader would see it as a new record, shifting
        // every row after it (codex-review, finding 3).
        let needsQuoting = field.unicodeScalars.contains {
            $0 == "\"" || $0 == "," || $0 == "\n" || $0 == "\r"
        }
        guard needsQuoting else { return field }
        return "\"" + field.replacingOccurrences(of: "\"", with: "\"\"") + "\""
    }
}
