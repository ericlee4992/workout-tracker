import CoreData
import Foundation
import SwiftData
import Testing
@testable import WorkoutTracker

/// Gym logging 02 and 03 (D107, D108): `SetRecord.weightSource`, `repsSource` and `weightEntry`, added to the format of 0.2.0 (24).
///
/// `Fixtures/Build24.store`: written by build 24's own Debug build (`8889ed13`) with launch arguments `-uiTestReset
/// -uiTestDesignSample -uiTestDesignGyms -uiTestDesignHistory -uiTestDesignLive -uiTestDesignMachineLinks
/// -uiTestDesignTypedMachines`, then Add Set tapped on the first card and the Incline Chest Press card opened, WAL
/// checkpointed into one file and `journal_mode=DELETE` (the test bundle is read-only): 8 workouts (one live), 31 entries, 74 sets. Three drafts of the live workout hold numbers nobody
/// typed: two filled from last time, one carried by Add Set.
@MainActor
struct SetNumberSourceMigrationTests {
    private final class BundleMarker {}

    private func fixtureURL() throws -> URL {
        try #require(Bundle(for: BundleMarker.self).url(forResource: "Build24", withExtension: "store"),
                     "the build 24 fixture must ship with the test bundle")
    }

    @Test func theFixtureIsInBuildTwentyFoursFormat() throws {
        let url = try fixtureURL()
        #expect(try StoreFixture.fingerprint(ofStoreAt: url) == StoreFormatGuardTests.build24Fingerprint)
        #expect(try StoreFixture.rowCount(of: "ZSETRECORD", in: url) == 74)
    }

    @Test func theSafetyCopySeesTheChangeBeforeTheOpen() throws {
        let model = NSManagedObjectModel.makeManagedObjectModel(for: WorkoutTrackerStore.modelTypes)
        #expect(SafetyCopies.storeNeedsCopy(at: try fixtureURL(), model: model))
    }

    @Test func everyRowSurvivesAndItsGreyDraftsStayGrey() throws {
        let original = try fixtureURL()
        let before = try StoreFixture.entityRows(in: original)
        let fixture = try StoreFixture.copy(original, named: "build-24")
        defer { fixture.cleanup() }
        do {
            let context = ModelContext(try WorkoutTrackerStore.makeContainer(url: fixture.url))
            // Column for column, before anything is changed.
            let after = try StoreFixture.entityRows(in: fixture.url, columnsFrom: original)
            #expect(after.keys.sorted() == before.keys.sorted())
            for (table, rows) in before { #expect(after[table] == rows, "\(table): every row and column as it was") }

            let sets = try context.fetch(FetchDescriptor<SetRecord>())
            #expect(sets.count == 74 && sets.allSatisfy { $0.weightSource == nil && $0.repsSource == nil && $0.weightEntry == nil })
            // A draft from before is grey where nobody typed, without a word on where from; nothing else is.
            let grey = sets.filter { !$0.suggestions.isEmpty }
            #expect(grey.count == 3 && grey.allSatisfy { $0.suggestions == [.weight: .other, .reps: .other] })
            // Two are on the plate-loaded Incline Press, where they may be one side or both (D108): not to be logged, and gone once
            // the card is settled. The carried one, on another machine, is logged as before.
            let unknown = grey.filter(PlateLoading.holdsOldSuggestion)
            #expect(unknown.count == 2 && grey.allSatisfy { $0.completedAt == nil && WorkoutSession.isLoggable($0) != unknown.contains($0) })

            // Typed in one box, and both are known from then on.
            let carried = try #require(grey.first { $0.weightValue == 110 })
            try WorkoutSession(context: context).commitPerSide("115", for: carried)
            #expect(carried.suggestions == [.reps: .other] && carried.weightEntry == .total, "typed today")
            let incline = try #require(unknown.first?.entry)
            try PerformanceHistory(context: context).settleWeightEntry(of: incline)
            #expect(WorkoutSession.orderedSets(of: incline).allSatisfy {
                $0.weightValue == nil && $0.reps == nil && $0.weightEntry == .perSide })
            // Nothing logged before has been given a way.
            #expect(sets.allSatisfy { $0.completedAt == nil || $0.weightEntry == nil })
        }
        #expect(try StoreFixture.fingerprint(ofStoreAt: fixture.url) == StoreFormatGuardTests.approvedFingerprint)
        let model = NSManagedObjectModel.makeManagedObjectModel(for: WorkoutTrackerStore.modelTypes)
        #expect(!SafetyCopies.storeNeedsCopy(at: fixture.url, model: model), "a second launch opens it without another migration")
        let again = ModelContext(try WorkoutTrackerStore.makeContainer(url: fixture.url))
        let carried = try #require(try again.fetch(FetchDescriptor<SetRecord>()).first { $0.weightValue == 115 && $0.reps == 8 })
        #expect(carried.weightSource == .own && carried.suggestions == [.reps: .other])
    }

    /// codex-review-02d #2, on build 24's own data, once no set of the card is logged: made a warmup, a grey draft takes last time's
    /// warmup where there was one (the chest press), and keeps its numbers where there was none (the incline press).
    @Test func anOldGreyDraftTakesLastTimesWarmupOrKeepsItsNumbers() throws {
        let fixture = try StoreFixture.copy(try fixtureURL(), named: "build-24-retag")
        defer { fixture.cleanup() }
        let context = ModelContext(try WorkoutTrackerStore.makeContainer(url: fixture.url))
        let session = WorkoutSession(context: context)
        let grey = try context.fetch(FetchDescriptor<SetRecord>()).filter { !$0.suggestions.isEmpty }
        let carried = try #require(grey.first { $0.weightValue == 110 })
        let incline = try #require(grey.first { $0.weightValue != 110 })
        for set in carried.entry?.sets ?? [] where set.completedAt != nil { try session.toggleCompletion(of: set) }
        try session.setType(.warmup, of: carried)
        #expect(carried.weightValue == 22.5 && carried.reps == 12 && carried.weightSource == .lastTime)
        let before = (incline.weightValue, incline.reps)
        try session.setType(.warmup, of: incline)
        #expect(incline.weightValue == before.0 && incline.reps == before.1 && incline.suggestions == [.weight: .other, .reps: .other])
    }

    /// Where such a draft's numbers came from is not known, so they are not cleared when last time has nothing for the set: they
    /// stay until something replaces them, as in build 24.
    @Test func anOldGreyDraftIsNotCleared() throws {
        let context = ModelContext(try ModelContainer(
            for: WorkoutTrackerStore.schema, configurations: [ModelConfiguration(isStoredInMemoryOnly: true)]))
        let exercise = Exercise(name: "Leg Press", loadType: .weighted)
        context.insert(exercise)
        let session = WorkoutSession(context: context)
        let entry = try session.addEntry(for: exercise, to: try session.startWorkout(at: nil))
        let set = try #require(WorkoutSession.orderedSets(of: entry).first)
        (set.weightValue, set.normalizedKg, set.reps, set.prefilledAt) = (60, 60, 10, .now)
        let history = PerformanceHistory(context: context)
        try history.clearObsoletePrefill(of: set, isDirty: false)
        try session.setType(.warmup, of: set)
        #expect(set.weightValue == 60 && set.reps == 10 && set.suggestions == [.weight: .other, .reps: .other])
    }
}
