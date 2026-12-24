import CoreData
import CryptoKit
import Foundation
import SwiftData
import Testing
@testable import WorkoutTracker

// Public beta ticket 11 → nutrition N1 (built 2026-11-09, `SafetyCopy.swift`): before a build first opens a store in an
// older format it copies the store's files on the phone, so a format change no longer leaves testers without a way
// back — but a change must still be deliberate and reviewed. These guards make such a change hard to ship unnoticed. Three
// layers, because the store holds more than its table structure (codex-review-11 #1):
//
// Pinned contracts and payload samples, not a proof that every stored change is caught:
// 1. Structure — Core Data's per-entity version hashes (what decides whether SwiftData migrates the store on open), plus
//    any indexes, which those hashes leave out.
// 2. Stored enum values — the raw strings in rows (enum-typed properties, `*RawValue` columns and enum strings written
//    into plain String columns); renaming or removing one makes old rows unreadable.
// 3. JSON payloads inside `Data` attributes (cardio intervals, route, distance spans; planned cardio) — the column is
//    unchanged when its JSON changes, so fixed samples in today's format must still decode.
//
// Not covered by any test: code that rewrites existing rows on first launch (repairs, backfills, seeding). DEVELOPMENT
// → *When a backup is required* still applies to those. A passing guard never waives that review.

private let ticket = "work-record/nutrition/issues/01-safety-copy.md"

struct StoreFormatGuardTests {

    // MARK: 1. Structure

    /// The structural format of TestFlight builds 1–3 and of build 4 (planned): since build 1 (`936b18f`) the production
    /// model files (Models.swift, Cardio.swift, WorkoutSensorSample.swift) changed only by `CardioDistanceSource`'s
    /// `CaseIterable` conformance — no stored property, codec or raw value. Equal source, not a measurement of each
    /// shipped binary.
    static let shippedFingerprint = "9569f6fdb6ee5ee8c69173946f9cd5d62c0b09787a961bc10340b83b23fefeba"

    /// Nutrition N2 (approved by the user 2026-11-09: "Approve N2's data change"): `shippedFingerprint` plus FoodEntry,
    /// SavedFood, SavedMeal, SavedMealItem, NutritionGoal and BodyWeightEntry — additive, so SwiftData migrates the
    /// shipped format lightweightly (`NutritionMigrationTests`), behind N1's safety copy. Not yet shipped: the release
    /// (R) ships it; until then this is the approved format, and `shippedFingerprint` stays the testers' format.
    /// N2's own value was `41b76904…`. **N3 (D80, approved by the user 2026-11-09 — "Personal details, build it with N3",
    /// which adds fields before R):** `AppPreferences` gains `heightValue`, `heightUnit`, `heightCm`, `sex` — additive
    /// optionals; testers still receive one format change at R (shipped → this). N3's value was `0a01d115…`.
    /// **N4 (D81, the user 2026-11-10: My foods and servings per container — "start wiring"):** `SavedFood` gains
    /// `createdByUser` (default false) and `servingsPerContainer` (optional) — additive; `NutritionMigrationTests` opens
    /// the shipped-format fixture with them. N4's value was `038a4fcb…`.
    /// **N7 (D82/D83, the user 2026-11-10 — "skip backup steps for wiring N7"):** `FoodEntry` gains `photo` and
    /// `items` (both cascade) with the new `FoodPhoto` and `FoodEntryItem` — additive; `NutritionMigrationTests` still
    /// opens the shipped-format fixture. The photo is a row in the database, not `.externalStorage` (codex-review-n7
    /// T1: the safety copy carries only the SQLite files); N7's first value, with external storage, was `15051efe…`.
    /// **Release 0.2.0 (TestFlight build 10, 2026-11-11, `e48ca60`) shipped that last value** — the format on testers'
    /// phones then (`GoalSetupMigrationTests` opens a fixture in it).
    static let release020Fingerprint = "ad42bc469f293250bcfedef97805a72147cc97142a39e7c7a8fe8475745b7f19"

    /// **N13 (D84; the ticket's stored-format change, approved with the ticket by the user 2026-11-11):**
    /// `NutritionGoal` gains `desiredWeightValue`, `desiredWeightUnit`, `desiredWeightKg`, `paceKgPerWeek` — additive
    /// optionals; `GoalSetupMigrationTests` opens 0.2.0's format with them, behind N1's safety copy.
    /// **Shipped in 0.2.0 (11)** (2026-11-12, `4be8a758`) — `GeneratedGoalsMigrationTests` opens a fixture in it.
    static let build11Fingerprint = "d339bba6f54e7f9a9ceeb0595942baa0d5043c8f8ec13960609adc6c9d0293f7"

    /// **N14 (D85; the user 2026-11-12, AI-generated goals):** `NutritionGoal` gains `generated` (Bool, default false) —
    /// additive; `GeneratedGoalsMigrationTests` opens build 11's format with it, behind N1's safety copy.
    /// **Shipped in 0.2.0 (12) and unchanged through (16)** — the format on testers' phones then
    /// (`Fixtures/Build16.store`; `MachineNotesRemovalMigrationTests.buildSixteensStoreStillOpens` opens it).
    static let build16Fingerprint = "9d83c2037f51078e1ea1a5bf792852683747935e89990d8f2beb6698dd597e6c"

    /// **Machine settings 01 (D91; the user 2026-11-17 approved the prototype: "looks good. get started"):** the new
    /// `MachineSettingsNote` (owned by `MachineInstance`, cascade) and `MachineInstance.settingsNotes` — additive;
    /// `MachineSettingsMigrationTests` (removed with it in machine settings 02) opened build 16's format with it, behind
    /// N1's safety copy. Gate S before the phone installs the build that carries it.
    /// **Shipped in 0.2.0 (17) and unchanged in (18)** — the format on testers' phones then
    /// (`MachineExerciseLinksMigrationTests` opens a fixture in it, `Fixtures/Build18.store`).
    static let build18Fingerprint = "016aa14c5d14bc707a3b7019c7c692484efd1560fd9889908774c9a8bd53c06b"

    /// **Tester feedback 04 (D93; the user 2026-11-29 approved the stored-format change: "yes"):** the new
    /// `MachineExerciseLink` (owned by `MachineInstance` for a machine's own links, cascade; none for the links every
    /// cable station shares) and `MachineInstance.exerciseLinks` — additive; `MachineExerciseLinksMigrationTests` opens
    /// build 18's format with it, behind N1's safety copy. Gate S before the phone installs the build that carries it.
    /// **Shipped in 0.2.0 (19) and unchanged through (21)** — the format on the phone and testers' phones then
    /// (`MachineCategoryMigrationTests` opens a fixture in it, `Fixtures/Build21.store`).
    static let build21Fingerprint = "802d4257d0b153e813d31eb79556246bb6b0c963cadc008c75ec5a0277a66854"

    /// **Scan unknown machine 01 (D96; the user 2026-12-04 chose the equipment type as the machine's category, knowing
    /// it changes the stored format: Gate S):** `MachineInstance.equipmentType` (optional) — additive;
    /// `MachineCategoryMigrationTests` opens build 21's format with it, behind N1's safety copy. Gate S before the phone
    /// installs the build that carries it.
    /// **Shipped in 0.2.0 (22)** (`MachineNotesRemovalMigrationTests` opens a fixture in it, `Fixtures/Build22.store`).
    static let build22Fingerprint = "a9e7564439424e33f9a4bf97d3be9082298b5e13f8f37786037db97d9bfb0b0d"

    /// **Machine settings 02 (D97, reopens D91; the user 2026-12-04 chose to delete My settings and its notes, told it
    /// is a stored-format change and that saved notes are lost):** the notes' model and `MachineInstance`'s
    /// relationship to it are removed — a removal, which SwiftData migrates lightweightly (the notes' table is
    /// dropped); `MachineNotesRemovalMigrationTests` opens build 22's format with notes in it, behind N1's safety copy.
    /// Gate S before the phone installs the build that carries it.
    /// **Shipped in 0.2.0 (23)** (2026-12-05, `6534e3ae`) — the format on the phone and testers' phones then
    /// (`MachinePhotoMigrationTests` opens a fixture in it, `Fixtures/Build23.store`).
    static let build23Fingerprint = "7084bb118350d6b5e13e043896fd9cf9b9890fc21b416b9b220c1a52a3a59941"

    /// **Machine updates 05 (D103; the user 2026-12-20 said yes to keeping a small photo of each scanned machine, told it
    /// changes the stored format, and waived the phone backup — "ignore all the backup stuff"):** the new `MachinePhoto`
    /// (owned by `MachineInstance`, cascade) and `MachineInstance.photo` — additive; `MachinePhotoMigrationTests` opens
    /// build 23's format with it, behind N1's safety copy.
    /// **Shipped in 0.2.0 (24)** (`8889ed13`; `SetNumberSourceMigrationTests` opens a fixture in it, `Fixtures/Build24.store`).
    static let build24Fingerprint = "3ce4f9264ad072bec5a1d22768c279c435acc6c732bb26c1ac7fc55a192e0166"

    /// **Gym logging 02 (D107; the user 2026-12-24, asked whether each set may store where its weight and reps came from, told
    /// it changes the stored format: "Yes, store it"):** `SetRecord.weightSource` and `repsSource`, additive optionals;
    /// `SetNumberSourceMigrationTests` opens build 24's format with them, behind N1's safety copy. Gate S before the phone
    /// installs the build that carries it. That format (`3720bc50…`) was on `main` only, never in a build anyone installed.
    ///
    /// **Gym logging 03 (D108; the user 2026-12-24, told it changes the stored format and that old sets are left empty: "Yes,
    /// store it"):** `SetRecord.weightEntry`, an additive optional; the same migration test covers it.
    static let approvedFingerprint = "9ff1c53b0d60da067be8cf6dbd3d3de162b3ce4127d8708507a637c80b3f0a24"

    static func fingerprint(of types: [any PersistentModel.Type] = WorkoutTrackerStore.modelTypes) throws -> String {
        let model = try #require(NSManagedObjectModel.makeManagedObjectModel(for: types))
        let hex = { (data: Data) in data.map { String(format: "%02x", $0) }.joined() }
        let lines = model.entities.sorted { ($0.name ?? "") < ($1.name ?? "") }.map { entity -> String in
            var line = "\(entity.name ?? ""):\(hex(entity.versionHash))"
            // Indexes are excluded from Core Data's version hash; added only when present, so the shipped value (no
            // indexes) is unchanged.
            let indexes = entity.indexes.map { index in
                "\(index.name)(\(index.elements.map { "\($0.propertyName ?? "")\($0.isAscending ? "+" : "-")" }.joined(separator: ",")))"
            }.sorted()
            if !indexes.isEmpty { line += "|indexes:" + indexes.joined(separator: ";") }
            return line
        }
        return hex(Data(SHA256.hash(data: Data(lines.joined(separator: "\n").utf8))))
    }

    @Test func theStoredStructureIsTheApprovedOne() throws {
        let current = try Self.fingerprint()
        #expect(current == Self.approvedFingerprint, """
            The store's pinned structure (entity version hashes and indexes) differs from the approved one, so the \
            update may change how testers' only copy of their data is stored. Stop before shipping: confirm the safety \
            copy covers it (\(ticket) — the copy runs when the store's metadata no longer matches the model), follow \
            DEVELOPMENT's migration rules (a store fixture in the format testers have, opened by the new model), get \
            the user's approval, and only then set `approvedFingerprint` to \(current).
            """)
    }

    /// The fingerprint sees a structural change: one more model, through the same function the guard uses.
    @Test func aChangedStructureChangesTheFingerprint() throws {
        #expect(try Self.fingerprint(of: WorkoutTrackerStore.modelTypes + [FormatProbe.self]) != Self.fingerprint())
        #expect(try Self.fingerprint() == Self.fingerprint(), "stable between calls")
    }

    // MARK: 2. Stored enum values

    /// Every raw value stored in a row today. Removing or renaming one leaves old rows unreadable; adding one is readable
    /// by this build but not by an older one a tester might reinstall — both need N1's review before the pin moves.
    static let shippedRawValues: [String: [String]] = [
        "WeightUnit": ["kg", "lb"],
        "SetType": ["warmup", "working", "failure", "drop"],
        "LoadType": ["weighted", "bodyweight", "bodyweightPlus", "assisted"],
        "EquipmentTag": ["machine", "barbell", "dumbbell", "cable", "smith", "bodyweight"],
        "EquipmentCategory": ["selectorized", "plateLoaded", "cable", "rackOrSmith", "bodyweight"],
        "CatalogGrouping": ["manufacturer", "bodyArea", "equipmentType", "alphabetical"],
        "MachineGrouping": ["exercise", "bodyArea", "alphabetical"],
        "RestMode": ["standard", "heartRate"],
        "CardioActivity": ["indoorWalk", "indoorRun", "indoorCycle", "elliptical", "rowing", "stairStepper",
                           "outdoorWalk", "outdoorRun", "outdoorCycle"],
        "CardioDistanceUnit": ["km", "mi"],
        "CardioDistanceSource": ["healthKit", "phoneMotion", "gps", "mixed"],
        "HeartRateSource": ["airPods", "watch", "otherMonitor", "fixture"],
        // Stored through plain String columns: `WorkoutTemplate.confirmedEquipment` (AIRoutinePersistence.save) and
        // `AppPreferences.exerciseBrowseMuscleGroup` (ExercisesView.choose).
        "RoutineEquipment": ["dumbbells", "bench", "adjustableBench", "barbellRack", "cable", "smith", "pullupBar",
                             "dipStation"],
        "MuscleFamily": ["Chest", "Back", "Shoulders", "Arms", "Legs"],
        // Nutrition N2 (approved 2026-11-09; first shipped in release R).
        "MealSlot": ["breakfast", "lunch", "dinner", "snacks"],
        "FoodSource": ["manual", "quickAdd", "saved", "recent", "myMeal", "barcode", "search", "photo", "label",
                       "describe"],
        "WeightGoal": ["lose", "maintain", "gain"],
        "ActivityLevel": ["sedentary", "light", "moderate", "veryActive", "extraActive"],
        "BiologicalSex": ["male", "female", "unspecified"],
        "BodyWeightSource": ["app", "health"],
        // Nutrition N3 (D80; first shipped in release R).
        "HeightUnit": ["cm", "in"],
        // Gym logging 02 (D107): in drafts only, nil once the set is logged.
        "SetNumberSource": ["own", "lastTime", "setBefore", "other"],
        // Gym logging 03 (D108): kept on logged sets.
        "WeightEntry": ["perSide", "total"],
    ]
    // Not pinned: `AppPreferences.modelBrowseMuscleGroup` holds a catalog body-area name — catalog vocabulary (D24), not a
    // closed enum. A renamed area stays saved and keeps hiding categorized models until the user clears the filter, so a
    // catalog change to body areas needs review by hand.

    private static func rawValues<T: CaseIterable & RawRepresentable>(_: T.Type) -> [String] where T.RawValue == String {
        T.allCases.map(\.rawValue)
    }

    @Test func theStoredEnumValuesAreTheShippedOnes() {
        let current: [String: [String]] = [
            "WeightUnit": Self.rawValues(WeightUnit.self), "SetType": Self.rawValues(SetType.self),
            "LoadType": Self.rawValues(LoadType.self), "EquipmentTag": Self.rawValues(EquipmentTag.self),
            "EquipmentCategory": Self.rawValues(EquipmentCategory.self),
            "CatalogGrouping": Self.rawValues(CatalogGrouping.self), "MachineGrouping": Self.rawValues(MachineGrouping.self),
            "RestMode": Self.rawValues(RestMode.self), "CardioActivity": Self.rawValues(CardioActivity.self),
            "CardioDistanceUnit": Self.rawValues(CardioDistanceUnit.self),
            "CardioDistanceSource": Self.rawValues(CardioDistanceSource.self),
            "HeartRateSource": Self.rawValues(HeartRateSource.self),
            "RoutineEquipment": Self.rawValues(RoutineEquipment.self), "MuscleFamily": Self.rawValues(MuscleFamily.self),
            "MealSlot": Self.rawValues(MealSlot.self), "FoodSource": Self.rawValues(FoodSource.self),
            "WeightGoal": Self.rawValues(WeightGoal.self), "ActivityLevel": Self.rawValues(ActivityLevel.self),
            "BiologicalSex": Self.rawValues(BiologicalSex.self), "BodyWeightSource": Self.rawValues(BodyWeightSource.self),
            "HeightUnit": Self.rawValues(HeightUnit.self), "SetNumberSource": Self.rawValues(SetNumberSource.self),
            "WeightEntry": Self.rawValues(WeightEntry.self),
        ]
        #expect(Set(current.keys) == Set(Self.shippedRawValues.keys))
        for (name, shipped) in Self.shippedRawValues {
            #expect(Set(current[name] ?? []) == Set(shipped), """
                \(name)'s stored values changed (\(shipped) → \(current[name] ?? [])). Rows on testers' phones hold the \
                old strings. Review with N1 (\(ticket)) before shipping, then update `shippedRawValues`.
                """)
        }
    }

    // MARK: 3. JSON payloads in Data attributes

    /// Fixed samples in the format the app writes today (`JSONEncoder` defaults: dates as seconds since 2001; nil
    /// optionals left out). Read and written through the app's own storage paths — `CardioSegment.intervals`, `route`,
    /// `distanceSpans`, and `plannedCardio` on both `WorkoutTemplate` and `Workout` (codex-review-11b #2): old rows must
    /// still read back the same values, and today's writer must still produce this shape.
    @MainActor @Test func storedCardioPayloadsReadAndWriteThroughTheAppsPaths() throws {
        let context = ModelContext(try ModelContainer(
            for: WorkoutTrackerStore.schema, configurations: [ModelConfiguration(isStoredInMemoryOnly: true)]))
        let start = Date(timeIntervalSinceReferenceDate: 700_000_000)
        let portion = UUID(uuidString: "11111111-2222-3333-4444-555555555555")!
        let point = UUID(uuidString: "AAAAAAAA-BBBB-CCCC-DDDD-EEEEEEEEEEEE")!
        let plan = UUID(uuidString: "99999999-8888-7777-6666-555555555555")!
        let plan2 = UUID(uuidString: "99999999-8888-7777-6666-444444444444")!
        let segmentID = UUID(uuidString: "12345678-1234-1234-1234-123456789ABC")!

        let workout = Workout(startedAt: start)
        context.insert(workout)
        let segment = CardioSegment(activity: .outdoorRun, order: 0, workout: workout, at: start, unit: .km)
        context.insert(segment)

        // Intervals.
        let intervals = #"[{"start":700000000,"end":700000060}]"#
        let intervalValues = [CardioInterval(start: start, end: start.addingTimeInterval(60))]
        segment.intervalsData = Data(intervals.utf8)
        #expect(segment.intervals == intervalValues)
        segment.intervalsData = nil   // so a setter that stopped writing is caught
        segment.intervals = intervalValues
        try expectShape(segment.intervalsData, intervals)

        // Route.
        let route = #"[{"id":"AAAAAAAA-BBBB-CCCC-DDDD-EEEEEEEEEEEE","latitude":40.75,"longitude":-73.99,"date":700000005,"accuracy":5,"portion":"11111111-2222-3333-4444-555555555555"}]"#
        let routeValues = [CardioRoutePoint(id: point, latitude: 40.75, longitude: -73.99, date: start.addingTimeInterval(5),
                                            accuracy: 5, portion: portion)]
        segment.routeData = Data(route.utf8)
        #expect(segment.route == routeValues)
        segment.routeData = nil
        segment.route = routeValues
        try expectShape(segment.routeData, route)

        // Distance spans: one with a selected source, one without (the key is then absent).
        let spans = #"[{"start":700000000,"readings":{"gps":1200.5},"updatedAt":{"gps":700000100},"selectedSourceRawValue":"gps"},{"start":700000200,"readings":{},"updatedAt":{}}]"#
        let spanValues = [
            CardioDistanceSpan(start: start, readings: ["gps": 1200.5], updatedAt: ["gps": start.addingTimeInterval(100)],
                               selectedSourceRawValue: "gps"),
            CardioDistanceSpan(start: start.addingTimeInterval(200)),
        ]
        segment.distanceSpansData = Data(spans.utf8)
        #expect(segment.distanceSpans == spanValues)
        segment.distanceSpansData = nil
        segment.distanceSpans = spanValues
        try expectShape(segment.distanceSpansData, spans)

        // Planned cardio on both owners: one full target, one without distance or segment.
        let planned = #"[{"activity":"outdoorRun","distance":5,"id":"99999999-8888-7777-6666-555555555555","minutes":30,"segmentID":"12345678-1234-1234-1234-123456789ABC","unit":"km"},{"activity":"rowing","id":"99999999-8888-7777-6666-444444444444","minutes":10,"unit":"mi"}]"#
        let planValues = [
            PlannedCardio(id: plan, activity: .outdoorRun, minutes: 30, distance: 5, unit: .km, segmentID: segmentID),
            PlannedCardio(id: plan2, activity: .rowing, minutes: 10, distance: nil, unit: .mi, segmentID: nil),
        ]
        let template = WorkoutTemplate(name: "Guard")
        context.insert(template)
        for owner in ["template", "workout"] {
            if owner == "template" { template.cardioPlanData = Data(planned.utf8) } else { workout.cardioPlanData = Data(planned.utf8) }
            let read = owner == "template" ? template.plannedCardio : workout.plannedCardio
            #expect(read == planValues, "\(owner)")
            #expect(!(owner == "template" ? template.hasUnknownCardioTargets : workout.hasUnknownCardioTargets))
            if owner == "template" { template.cardioPlanData = nil; template.plannedCardio = planValues }
            else { workout.cardioPlanData = nil; workout.plannedCardio = planValues }
            try expectShape(owner == "template" ? template.cardioPlanData : workout.cardioPlanData, planned)
        }
    }

    /// N2: `SavedFood.servingOptionsData` — `[ServingOption]` as JSON. Old rows must keep decoding through the app's own
    /// accessor (one option without grams), and today's encoder must still write this shape.
    @Test func storedServingOptionsReadAndWriteThroughTheAppsPath() throws {
        let sample = #"[{"value":1,"unit":"cup","grams":240},{"value":2,"unit":"tbsp"}]"#
        let food = SavedFood(name: "Yogurt", calories: 100)
        food.servingOptionsData = Data(sample.utf8)
        #expect(food.servingOptions == [ServingOption(value: 1, unit: "cup", grams: 240),
                                        ServingOption(value: 2, unit: "tbsp", grams: nil)])
        let values = food.servingOptions
        food.servingOptionsData = nil
        food.servingOptions = values
        try expectShape(food.servingOptionsData, sample)
    }

    /// The written bytes have the sample's keys and values (key order is not part of the format).
    private func expectShape(_ written: Data?, _ sample: String) throws {
        let data = try #require(written)
        #expect(try JSONSerialization.jsonObject(with: data) as? NSArray
                == JSONSerialization.jsonObject(with: Data(sample.utf8)) as? NSArray, """
            A stored JSON payload's format changed. Old rows on testers' phones keep the old form: keep reading it (and \
            review with N1, \(ticket)) before updating this sample.
            """)
    }
}

/// Never stored: only here to show that one more model changes the fingerprint.
@Model private final class FormatProbe {
    var id = UUID()
    init() {}
}
