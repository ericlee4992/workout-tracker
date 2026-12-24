import Foundation
import SwiftData
import SwiftUI
import Testing
import UIKit
@testable import WorkoutTracker

/// codex-review-02c (gym logging 02): a change to a card's drafts reaches the store whole or not at all, and an old Lock Screen card
/// or an old answer never reaches another set. On a real store file, opened again as after a relaunch.
@MainActor
@Suite(.serialized)
struct DraftSaveTests {
    private struct SaveFailed: Error {}

    private final class Disk {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("draft-save-\(UUID().uuidString)")
        init() throws { try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true) }
        /// A context crashes once its container is gone.
        private var opened: [ModelContainer] = []
        deinit { try? FileManager.default.removeItem(at: folder) }
        func open(readOnly: Bool = false) throws -> ModelContainer {
            let schema = WorkoutTrackerStore.schema
            let container = try ModelContainer(for: schema, configurations: [
                ModelConfiguration(schema: schema, url: folder.appendingPathComponent("test.store"), allowsSave: !readOnly)])
            opened.append(container)
            return container
        }
    }

    /// Last time 55 × 10 and 55 × 8; today's drafts filled from them.
    private func seed(_ disk: Disk, drafts: Int = 2, logged: [(Double?, Int)] = [(55, 10), (55, 8)],
                      loadType: LoadType = .weighted) throws {
        let context = try disk.open().mainContext
        let exercise = Exercise(name: "Incline Press", loadType: loadType)
        context.insert(exercise)
        let session = WorkoutSession(context: context)
        let past = try session.startWorkout(at: nil, on: Date(timeIntervalSince1970: 100))
        let old = try session.addEntry(for: exercise, to: past, freeWeightTag: .barbell)
        for (index, value) in logged.enumerated() {
            let set = index == 0 ? try #require(WorkoutSession.orderedSets(of: old).first) : try session.addSet(to: old)
            if let weight = value.0 { try session.commitWeight("\(weight)", for: set) }
            try session.commitReps("\(value.1)", for: set)
            try session.toggleCompletion(of: set, at: Date(timeIntervalSince1970: 200 + Double(index)))
        }
        try session.finish(past, at: Date(timeIntervalSince1970: 300))
        let entry = try session.addEntry(for: exercise, to: try session.startWorkout(at: nil, on: .now), freeWeightTag: .barbell)
        for _ in 1..<drafts { try session.addSet(to: entry) }
        try PerformanceHistory(context: context).prefillDrafts(of: entry)
    }

    private func today(_ context: ModelContext) throws -> ExerciseEntry {
        try #require(try context.fetch(FetchDescriptor<Workout>()).first { $0.finishedAt == nil }?.entries?.first)
    }

    private func shown(_ set: SetRecord) throws -> WorkoutActivityShownSet {
        WorkoutActivityShownSet(workoutID: try #require(set.entry?.workout?.id), setID: set.id,
                                fingerprint: WorkoutActivityContent.logFingerprint(of: set))
    }

    private func commands(_ container: ModelContainer) -> WorkoutActivityCommands {
        let commands = WorkoutActivityCommands(
            coordinator: WorkoutHeartRateCoordinator(), activity: WorkoutActivityController(presenter: SilentWorkoutActivityPresenter()),
            attachRuntime: { _, _ in })
        commands.use(container)
        return commands
    }

    /// What a set holds, for comparing before and after.
    private func values(_ sets: [SetRecord]) -> [String] {
        sets.map { set in
            [set.weightValue.map { "\($0)" } ?? "-", set.weightUnit.rawValue, set.reps.map(String.init) ?? "-", set.type.rawValue,
             set.barWeightValue.map { "\($0)" } ?? "-", set.weightSource?.rawValue ?? "-", set.repsSource?.rawValue ?? "-",
             set.completedAt == nil ? "draft" : "logged", "\(set.order)"].joined(separator: " ")
        }
    }

    private func storedValues(_ disk: Disk) throws -> [String] {
        values(WorkoutSession.orderedSets(of: try today(try disk.open().mainContext)))
    }

    // MARK: One save (finding 1)

    /// The first set made a warmup, or deleted: the store goes from the old state to the new one in one save, so closed at any moment
    /// it never holds a set with its old place's reps. The Lock Screen card from before is refused.
    @Test(arguments: [false, true]) func aRetagOrDeleteAndItsDraftsAreOneSave(deleted: Bool) throws {
        let disk = try Disk()
        try seed(disk, drafts: 3, logged: [(55, 10), (55, 8), (55, 6)])
        let context = try disk.open().mainContext
        let sets = WorkoutSession.orderedSets(of: try today(context))
        #expect(sets.map(\.reps) == [10, 8, 6])
        let card = try shown(sets[1])
        var saved: [[Int?]] = []
        var session = WorkoutSession(context: context)
        session.persist = {
            try $0.save()
            saved.append(WorkoutSession.orderedSets(of: try today(try disk.open().mainContext)).map(\.reps))
        }
        if deleted { try session.deleteSet(sets[0]) } else { try session.setType(.warmup, of: sets[0]) }
        #expect(saved == [deleted ? [10, 8] : [nil, 10, 8]], "one save, with every draft at its new place")

        let container = try disk.open()
        let reopened = WorkoutSession.orderedSets(of: try today(container.mainContext))
        if !deleted { // the emptied warmup is out of the way, so the second set is next
            container.mainContext.delete(reopened[0])
            try container.mainContext.save()
        }
        #expect(!commands(container).performLogSet(card), "it showed 8 reps; the set is the first working one now")
        #expect(reopened.allSatisfy { $0.completedAt == nil })
    }

    /// codex-review-02d #1: a draft filled by build 24 says nothing about where its numbers came from. The logged set above it is
    /// deleted, and last time's set for its new place is too light for the picked bar, or fits. The store holds the outcome at once, the
    /// old card is refused, and the row's own refresh afterwards has nothing left to change.
    @Test(arguments: [false, true]) func anOlderDraftFollowsItsPlaceInTheSameSave(barPicked: Bool) throws {
        let disk = try Disk()
        try seed(disk, logged: [(40, 10), (55, 8)])
        let context = try disk.open().mainContext
        let entry = try today(context)
        let sets = WorkoutSession.orderedSets(of: entry), draft = sets[1]
        var session = WorkoutSession(context: context)
        try session.toggleCompletion(of: sets[0])
        if barPicked { try session.chooseBar(weight: 45, unit: draft.weightUnit, for: entry) }
        (draft.weightSource, draft.repsSource) = (nil, nil)
        try context.save()
        #expect(draft.weightValue == 55 && draft.reps == 8 && draft.prefilledAt != nil)
        let card = try shown(draft)

        var saves = 0
        session.persist = { saves += 1; try $0.save() }
        try session.deleteSet(sets[0], keepsBar: { _ in barPicked })
        let after = try storedValues(disk)
        #expect(saves == 1 && draft.reps == (barPicked ? nil : 10) && draft.weightValue == (barPicked ? nil : 40))
        #expect(!commands(try disk.open()).performLogSet(card))

        var history = PerformanceHistory(context: context)
        history.persist = { _ in Issue.record("the row saved again") }
        try history.applyPrefill(try #require(try history.reference(for: draft)), to: draft, isDirty: false, keepsBar: barPicked)
        #expect(try storedValues(disk) == after && !context.hasChanges)
    }

    /// Last time's workout is gone since the drafts were filled: there is nothing for the old place nor the new one, and the numbers
    /// go with the type, not when the row is next drawn.
    @Test func numbersWhoseHistoryIsGoneGoWithTheType() throws {
        let disk = try Disk()
        try seed(disk)
        let context = try disk.open().mainContext
        let set = try #require(WorkoutSession.orderedSets(of: try today(context)).first)
        for past in try context.fetch(FetchDescriptor<Workout>()) where past.finishedAt != nil { context.delete(past) }
        try context.save()
        #expect(set.reps == 10)
        try WorkoutSession(context: context).setType(.warmup, of: set)
        #expect(set.reps == nil && set.weightValue == nil)
    }

    /// codex-review-02d #3: on the real card, a type change is one save; its rows show the new numbers without writing them again.
    @Test func theRowsOnScreenDoNotSaveAgain() async throws {
        let disk = try Disk()
        try seed(disk, drafts: 4, logged: [(55, 10), (55, 8), (55, 6), (55, 4)])
        let container = try disk.open(), context = container.mainContext
        let entry = try today(context)
        let sets = WorkoutSession.orderedSets(of: entry)
        let window = try window(showing: entry, in: container)
        defer { window.isHidden = true }
        try await Task.sleep(for: .milliseconds(700))
        var saves = 0
        let observer = NotificationCenter.default.addObserver(forName: ModelContext.didSave, object: context, queue: nil) { _ in saves += 1 }
        defer { NotificationCenter.default.removeObserver(observer) }
        try WorkoutSession(context: context).setType(.warmup, of: sets[0])
        try await Task.sleep(for: .milliseconds(700))
        #expect(saves == 1 && sets.map(\.reps) == [nil, 10, 8, 6])
        try WorkoutSession(context: context).setType(.working, of: sets[0])
        try await Task.sleep(for: .milliseconds(700))
        #expect(saves == 2 && sets.map(\.reps) == [10, 8, 6, 4])
    }

    private func window(showing entry: ExerciseEntry, in container: ModelContainer) throws -> UIWindow {
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        window.rootViewController = UIHostingController(
            rootView: ScrollView { ExerciseEntryCard(entry: entry, showMachinePicker: {}, showPerformance: {},
                                                    completionChanged: { _, _ in }) }.modelContainer(container))
        window.makeKeyAndVisible()
        return window
    }

    // MARK: A failed save (findings 1 and 4)

    private static let changes = ["bar", "bar, every set logged", "add set", "fill", "fill off screen", "clear", "type", "delete"]

    /// Nothing changes, in memory or in the store, and a later save of something else does not slip the change in.
    @Test(arguments: changes) func aFailedChangeLeavesNothingBehind(_ change: String) throws {
        let disk = try Disk()
        try seed(disk)
        let context = try disk.open().mainContext
        let entry = try today(context)
        let sets = WorkoutSession.orderedSets(of: entry)
        let history = PerformanceHistory(context: context)
        let last = try #require(try history.reference(for: sets[0]))
        switch change {
        case "bar, every set logged": for set in sets { try WorkoutSession(context: context).toggleCompletion(of: set) }
        case "fill", "fill off screen": sets.forEach { $0.emptyNumbers() }
        case "clear": sets[0].type = .drop // as if another type had been stored without its draft being brought along
        default: break
        }
        try context.save()
        let before = values(sets)
        var session = WorkoutSession(context: context)
        session.persist = { _ in throw SaveFailed() }
        var failing = history
        failing.persist = session.persist
        #expect(throws: SaveFailed.self) {
            switch change {
            case "bar", "bar, every set logged": try session.chooseBar(weight: 80, unit: sets[0].weightUnit, for: entry)
            case "add set": try session.addSet(to: entry)
            case "fill": try failing.applyPrefill(last, to: sets[0], isDirty: false)
            case "fill off screen": try failing.prefillDrafts(of: entry)
            case "clear": try failing.clearObsoletePrefill(of: sets[0], isDirty: false)
            case "type": try session.setType(.warmup, of: sets[0])
            default: try session.deleteSet(sets[0])
            }
        }
        func unchanged() -> Bool {
            let now = WorkoutSession.orderedSets(of: entry)
            return now.count == 2 && zip(now, sets).allSatisfy { $0 === $1 && $0.isLive } && values(now) == before
        }
        #expect(unchanged())
        // A new row taken back leaves the context changed; the save below shows there is nothing in it to write.
        #expect(!context.hasChanges || ["add set", "bar, every set logged"].contains(change))
        entry.workout?.notes = "something else"
        try context.save()
        #expect(unchanged())
        #expect(try storedValues(disk) == before)
        #expect(try today(try disk.open().mainContext).workout?.notes == "something else")
    }

    /// GitHub's run 51596005428: before iOS 27.3, undoing a refused new set with `rollback()` emptied the links of the entry that
    /// nobody had read yet, so the card lost its workout. Opened again, so none is read before the refusal.
    @Test(arguments: ["add set", "bar"]) func aRefusedNewSetIsTakenBackAlone(_ change: String) throws {
        let disk = try Disk()
        try seed(disk)
        if change == "bar" {
            let context = try disk.open().mainContext
            for set in WorkoutSession.orderedSets(of: try today(context)) { try WorkoutSession(context: context).toggleCompletion(of: set) }
        }
        let id = try today(try disk.open().mainContext).id
        let context = try disk.open().mainContext
        let entry = try #require(try context.fetch(FetchDescriptor<ExerciseEntry>(predicate: #Predicate { $0.id == id })).first)
        func add(_ session: WorkoutSession) throws {
            if change == "bar" { try session.chooseBar(weight: 45, unit: .lb, for: entry) } else { try session.addSet(to: entry) }
        }
        var refusing = WorkoutSession(context: context)
        refusing.persist = { _ in throw SaveFailed() }
        #expect(throws: SaveFailed.self) { try add(refusing) }
        #expect(entry.workout?.finishedAt == nil && entry.workout?.entries?.contains { $0 === entry } == true)
        #expect(entry.exercise?.name == "Incline Press")
        #expect(WorkoutSession.orderedSets(of: entry).count == 2)
        try add(WorkoutSession(context: context)) // Try again: one row, not two.
        let stored = try disk.open().mainContext
        #expect(WorkoutSession.orderedSets(of: try today(stored)).map(\.order) == [0, 1, 2])
        #expect(try stored.fetchCount(FetchDescriptor<SetRecord>()) == 5)
    }

    /// What was already waiting to be saved is the user's: it is saved first, and stays when the change fails. If it cannot be saved
    /// either, it waits, and nothing changes.
    @Test(arguments: [false, true]) func whatWasPendingIsNotUndone(savesFirst: Bool) throws {
        let disk = try Disk()
        try seed(disk)
        let context = try disk.open().mainContext
        let entry = try today(context)
        let sets = WorkoutSession.orderedSets(of: entry)
        let before = values(sets)
        entry.workout?.notes = "typed"
        var saves = 0
        var session = WorkoutSession(context: context)
        session.persist = {
            saves += 1
            if !savesFirst || saves > 1 { throw SaveFailed() }
            try $0.save()
        }
        #expect(throws: SaveFailed.self) { try session.deleteSet(sets[0]) }
        #expect(values(WorkoutSession.orderedSets(of: entry)) == before && entry.workout?.notes == "typed")
        #expect(context.hasChanges == !savesFirst)
        #expect(try today(try disk.open().mainContext).workout?.notes == (savesFirst ? "typed" : ""))
    }

    /// Deleting a row leaves its own typing out of the flush, and keeps it for when the delete fails.
    @Test func aRowBeingDeletedIsNotSavedNorForgotten() throws {
        let typing = SetTyping()
        let doomed = SetRecord(order: 0), other = SetRecord(order: 1)
        var saved: [String] = []
        typing.update(doomed, isTyping: true, isSaved: true) { saved.append("doomed"); return true }
        typing.update(other, isTyping: false, isSaved: false) { saved.append("other"); return true }
        #expect(typing.flush(deleting: doomed) && saved == ["other"])
        #expect(typing.flush() && saved == ["other", "doomed"])
    }

    /// The real card on a store that cannot be written: the fill of its rows fails, and the user is told.
    @Test func theCardSaysWhenItsRowsCouldNotBeFilled() async throws {
        let disk = try Disk()
        try seed(disk)
        do {
            let context = try disk.open().mainContext
            for set in try today(context).sets ?? [] { set.emptyNumbers() }
            try context.save()
        }
        let container = try disk.open(readOnly: true)
        let entry = try today(container.mainContext)
        let window = try window(showing: entry, in: container)
        defer { window.isHidden = true }
        for _ in 0..<50 where window.rootViewController?.presentedViewController == nil {
            try await Task.sleep(for: .milliseconds(100))
        }
        #expect((window.rootViewController?.presentedViewController as? UIAlertController)?.title == "Couldn't Save")
        #expect((entry.sets ?? []).allSatisfy { $0.reps == nil && $0.prefilledAt == nil } && !container.mainContext.hasChanges)
    }

    // MARK: Emptied, then un-completed (finding 2)

    /// "Stay empty" in either order, with weights and with reps only, for the row and for a fill without one, after a relaunch.
    @Test(arguments: [false, true], [false, true])
    func aLoggedSetEmptiedStaysEmpty(bodyweight: Bool, uncompletedFirst: Bool) throws {
        let disk = try Disk()
        try seed(disk, drafts: 1, logged: bodyweight ? [(nil, 12)] : [(55, 10)], loadType: bodyweight ? .bodyweight : .weighted)
        do {
            let context = try disk.open().mainContext
            let set = try #require(try today(context).sets?.first)
            let session = WorkoutSession(context: context)
            try session.toggleCompletion(of: set)
            if uncompletedFirst { try session.toggleCompletion(of: set) }
            if !bodyweight { try session.commitWeight("", for: set) }
            try session.commitReps("", for: set)
            if !uncompletedFirst { try session.toggleCompletion(of: set) }
            #expect(set.completedAt == nil)
        }
        let context = try disk.open().mainContext
        let entry = try today(context)
        let set = try #require(entry.sets?.first)
        let history = PerformanceHistory(context: context)
        try history.prefillDrafts(of: entry)
        let last = try #require(try history.reference(for: set))
        #expect(try !history.applyPrefill(last, to: set, isDirty: false, isRebuilt: true))
        #expect(set.reps == nil && set.weightValue == nil && !WorkoutSession.isLoggable(set))
    }

    // MARK: Two sets that share an id (finding 3)

    /// Two sets alike in everything, id included: the card numbers them apart and offers no Done, and one shown before logs nothing.
    @Test(arguments: [false, true]) func anOldDoneNeverLogsTheOtherSet(sharedID: Bool) throws {
        let disk = try Disk()
        try seed(disk, logged: [(55, 10), (55, 10)])
        let container = try disk.open(), context = container.mainContext
        let sets = WorkoutSession.orderedSets(of: try today(context))
        if sharedID { sets[1].id = sets[0].id }
        try context.save()
        let workout = try #require(sets[0].entry?.workout)
        #expect(WorkoutActivityContent.nextSet(in: workout, restEntryID: nil)?.isLoggable == !sharedID)
        let card = try shown(sets[0])
        try WorkoutSession(context: context).toggleCompletion(of: sets[0])
        let next = try #require(WorkoutActivityContent.nextSet(in: workout, restEntryID: nil))
        #expect(next.marker == "2" && next.isLoggable == !sharedID)
        #expect(!commands(container).performLogSet(card))
        #expect(sets[1].completedAt == nil)
    }

    /// A Yes covers the sets that were asked about; one logged since makes the card ask again.
    @Test(arguments: [false, true]) func aYesDoesNotCoverASetLoggedSince(sharedID: Bool) throws {
        let disk = try Disk()
        try seed(disk)
        let context = try disk.open().mainContext
        let entry = try today(context)
        let sets = WorkoutSession.orderedSets(of: entry)
        if sharedID { sets[1].id = sets[0].id }
        let preset = ExercisePreset(name: "Wide", order: 0, exercise: entry.exercise)
        context.insert(preset)
        try context.save()
        let session = WorkoutSession(context: context)
        try session.toggleCompletion(of: sets[0])
        let asked = PresetChange.adopt(preset, confirmedSetIDs: WorkoutSession.completedSetIDs(of: entry))
        try session.toggleCompletion(of: sets[1])
        #expect(ExerciseEntryCard.apply(asked, to: entry, session: session) == .refused)
        #expect(entry.snapshotPresetID == nil)
        let again = PresetChange.adopt(preset, confirmedSetIDs: WorkoutSession.completedSetIDs(of: entry))
        #expect(ExerciseEntryCard.apply(again, to: entry, session: session) == .applied)
    }
}
