import Foundation
import SwiftData
import SwiftUI
import Testing
import UIKit
@testable import WorkoutTracker

/// Tester feedback 05 (TestFlight crash, build 10): Finish, Delete Exercise or Cancel deletes and saves an exercise
/// whose card is still in the workout List. The card redrew once more and read `plannedRepsBySet` from the detached
/// entry, and SwiftData trapped ("backing data was detached from a context without resolving attribute faults").
/// `isDeleted` is false again after the save, so only `isLive` (still in a context, not deleted) tells.
///
/// Without the fix the hosted tests below trap the test process rather than fail an expectation.
@MainActor
@Suite(.serialized)
struct DeletedEntryCardTests {

    // MARK: isLive

    @Test func aDeletedEntryIsNotLiveBeforeOrAfterTheSave() throws {
        let (container, workout, url) = try plannedWorkout(exercises: 2)
        defer { removeStore(url) }
        let context = container.mainContext
        let entries = WorkoutSession.orderedEntries(of: workout)
        #expect(entries[0].isLive)

        context.delete(entries[0])
        #expect(entries[0].isDeleted)
        #expect(!entries[0].isLive, "deleted, not yet saved")

        try WorkoutSession(context: context).deleteEntry(entries[1])
        #expect(!entries[1].isDeleted, "SwiftData reports isDeleted false once the delete is saved")
        #expect(!entries[1].isLive, "deleted and saved: no context")
    }

    // MARK: The card in the workout List

    @Test func finishingDropsUntouchedPlannedExercisesWithoutCrashing() async throws {
        let (container, workout, url) = try plannedWorkout()
        defer { removeStore(url) }
        let window = host(workout, container)
        defer { window.isHidden = true }
        try await settle()
        try completeFirstSet(of: WorkoutSession.orderedEntries(of: workout)[0], container.mainContext)
        try await settle()

        #expect(try WorkoutSession(context: container.mainContext).finish(workout) == .saved)
        try await settle()
        #expect(WorkoutSession.orderedEntries(of: workout).count == 1, "the untouched exercises are gone")
    }

    @Test func deletingAnOnScreenPlannedExerciseDoesNotCrash() async throws {
        let (container, workout, url) = try plannedWorkout()
        defer { removeStore(url) }
        let window = host(workout, container)
        defer { window.isHidden = true }
        try await settle()
        let entries = WorkoutSession.orderedEntries(of: workout)
        try completeFirstSet(of: entries[0], container.mainContext)
        try await settle()

        try WorkoutSession(context: container.mainContext).deleteEntry(entries[1])
        try await settle()
        #expect(WorkoutSession.orderedEntries(of: workout).count == 7)
    }

    @Test func cancellingAPlannedWorkoutDoesNotCrash() async throws {
        let (container, workout, url) = try plannedWorkout()
        defer { removeStore(url) }
        let window = host(workout, container)
        defer { window.isHidden = true }
        try await settle()
        try completeFirstSet(of: WorkoutSession.orderedEntries(of: workout)[0], container.mainContext)
        try await settle()

        try WorkoutSession(context: container.mainContext).cancel(workout)
        try await settle()
        #expect(try container.mainContext.fetchCount(FetchDescriptor<ExerciseEntry>()) == 0)
    }

    @Test func finishingWithNothingLoggedDiscardsWithoutCrashing() async throws {
        let (container, workout, url) = try plannedWorkout()
        defer { removeStore(url) }
        let window = host(workout, container)
        defer { window.isHidden = true }
        try await settle()

        #expect(try WorkoutSession(context: container.mainContext).finish(workout) == .discardedEmpty)
        try await settle()
        #expect(try container.mainContext.fetchCount(FetchDescriptor<ExerciseEntry>()) == 0)
    }

    // MARK: Helpers

    /// The workout screen's layout of the cards: `ActiveWorkoutView` draws them in a plain List, one row each.
    private struct CardList: View {
        var workout: Workout
        var body: some View {
            List {
                ForEach(workout.isLive ? WorkoutSession.orderedEntries(of: workout) : []) { entry in
                    ExerciseEntryCard(entry: entry, showMachinePicker: {}, showPerformance: {},
                                      completionChanged: { _, _ in })
                }
            }
            .listStyle(.plain)
        }
    }

    /// A template workout whose exercises carry a planned rest and targets: the only kind whose card reads
    /// `plannedRepsBySet`. An on-disk store, as on the phone.
    private func plannedWorkout(exercises count: Int = 8) throws -> (ModelContainer, Workout, URL) {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("deleted-entry-card-\(UUID().uuidString).store")
        let schema = WorkoutTrackerStore.schema
        let container = try ModelContainer(for: schema, configurations: [ModelConfiguration(schema: schema, url: url)])
        let context = container.mainContext
        let gym = Gym(name: "Iron Temple")
        context.insert(gym)
        var drafts: [TemplateItemDraft] = []
        for index in 0..<count {
            let exercise = Exercise(name: "Planned \(index)", isSeeded: false)
            context.insert(exercise)
            drafts.append(TemplateItemDraft(exercise: exercise, targetRepsBySet: [8, 8, 8], plannedRestSeconds: 90))
        }
        try context.save()
        let service = WorkoutTemplateService(context: context)
        let workout = try service.start(try service.create(name: "Push", items: drafts), at: gym)
        return (container, workout, url)
    }

    private func completeFirstSet(of entry: ExerciseEntry, _ context: ModelContext) throws {
        let set = try #require(WorkoutSession.orderedSets(of: entry).first)
        set.weightValue = 50
        set.normalizedKg = 50
        set.reps = 8
        try WorkoutSession(context: context).toggleCompletion(of: set)
    }

    private func host(_ workout: Workout, _ container: ModelContainer) -> UIWindow {
        let scene = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
        let window = scene.map { UIWindow(windowScene: $0) } ?? UIWindow(frame: UIScreen.main.bounds)
        window.rootViewController = UIHostingController(rootView: CardList(workout: workout).modelContainer(container))
        window.makeKeyAndVisible()
        return window
    }

    /// Lets SwiftUI render: the crash came from the List's redraw after the save, not from the save itself.
    private func settle() async throws { try await Task.sleep(for: .seconds(1.5)) }

    private func removeStore(_ url: URL) {
        for suffix in ["", "-shm", "-wal"] {
            try? FileManager.default.removeItem(at: URL(fileURLWithPath: url.path + suffix))
        }
    }
}
