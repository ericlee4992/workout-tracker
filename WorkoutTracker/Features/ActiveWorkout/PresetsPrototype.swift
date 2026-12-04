import Foundation
import SwiftData

// PROTOTYPE (exercise-presets 05) — throwaway; the real build removes this file and every hook marked
// "PROTOTYPE (exercise-presets 05)".
//
// Launch: -uiTestReset -uiTestDesignSample -uiTestDesignLive -uiTestDesignGyms -presetsPrototype
//   [-presetsPrototypeB]   the card's way in: A (default) an "Add" chip on every card; B only "Add Preset…" in "⋯".
//
// The sample: Push Day running, with Leg Press (Leg Press machine, two sets logged, no presets yet) and Machine Biceps
// Curl (on the Cable Station, presets Straight bar and Rope, Straight bar chosen) put first.

enum PresetsPrototype {
    static let argument = "-presetsPrototype"
    static var isEnabled: Bool { WorkoutTrackerStore.fixtureIsEnabled(argument) }
    static var variantB: Bool { isEnabled && ProcessInfo.processInfo.arguments.contains("-presetsPrototypeB") }

    @MainActor
    static func decorate(in context: ModelContext) throws {
        guard isEnabled,
              let workout = try context.fetch(FetchDescriptor<Workout>(predicate: #Predicate { $0.finishedAt == nil })).first
        else { return }
        let exercises = try context.fetch(FetchDescriptor<Exercise>())
        let machines = try context.fetch(FetchDescriptor<MachineInstance>())
        guard let legPress = exercises.first(where: { $0.name == "Leg Press" }),
              let curl = exercises.first(where: { $0.name == "Machine Biceps Curl" }) else { return }
        let session = WorkoutSession(context: context)

        let press = try session.addEntry(
            for: legPress, to: workout, machine: machines.first { $0.label == "Leg Press" })
        let first = WorkoutSession.orderedSets(of: press)[0]
        try session.commitWeight("180", for: first)
        try session.commitReps("10", for: first)
        try session.toggleCompletion(of: first, at: .now.addingTimeInterval(-300))
        let second = try session.addSet(to: press)
        try session.commitWeight("180", for: second)
        try session.commitReps("10", for: second)
        try session.toggleCompletion(of: second, at: .now.addingTimeInterval(-120))
        _ = try session.addSet(to: press)

        for (order, name) in ["Straight bar", "Rope"].enumerated() {
            context.insert(ExercisePreset(name: name, order: order, exercise: curl))
        }
        try context.save()
        let curlEntry = try session.addEntry(
            for: curl, to: workout, machine: machines.first { $0.label == "Cable Station" })
        if let bar = (curl.presets ?? []).first(where: { $0.name == "Straight bar" }) {
            try session.choosePreset(bar, for: curlEntry)
        }

        // Leg Press, then the curl, then Push Day.
        let others = WorkoutSession.orderedEntries(of: workout).filter { $0.id != press.id && $0.id != curlEntry.id }
        press.order = 0
        curlEntry.order = 1
        for (index, entry) in others.enumerated() { entry.order = index + 2 }
        try context.save()
    }
}
