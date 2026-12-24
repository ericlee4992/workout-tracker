import Foundation
import SwiftData
import Testing
@testable import WorkoutTracker

/// Weight precision 01: a number box shows a rounded figure; saving without touching it must leave the stored weight
/// exactly as it was. Each test goes the whole way, from filling the box to saving.
struct UneditedWeightTests {
    private struct Rig {
        let context: ModelContext
        let session: WorkoutSession
        let entry: ExerciseEntry
        let set: SetRecord
    }

    private func makeRig(weight: Double, unit: WeightUnit = .kg, bar: Double? = nil, reps: Int = 8,
                         loadType: LoadType = .weighted) throws -> Rig {
        let schema = WorkoutTrackerStore.schema
        let context = ModelContext(try ModelContainer(
            for: schema, configurations: [ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)]))
        let exercise = Exercise(name: "Bench Press", loadType: loadType)
        context.insert(exercise)
        let session = WorkoutSession(context: context)
        let workout = try session.startWorkout(at: nil, on: Date(timeIntervalSince1970: 100))
        let entry = try session.addEntry(for: exercise, to: workout, freeWeightTag: .barbell)
        let set = try #require(WorkoutSession.orderedSets(of: entry).first)
        set.reps = reps
        set.weightValue = weight
        set.weightUnit = unit
        set.normalizedKg = WeightMath.normalizedKg(value: weight, unit: unit)
        set.barWeightValue = bar
        set.barNormalizedKg = bar.map { WeightMath.normalizedKg(value: $0, unit: unit) }
        try context.save()
        return Rig(context: context, session: session, entry: entry, set: set)
    }

    /// The check, as the row taps it.
    private func complete(_ rig: Rig, weight: SetBoxText, reps: SetBoxText? = nil) {
        let reps = reps ?? SetBoxText(showing: LiveSetRow.repsFieldText(for: rig.set))
        #expect(WorkoutSession.isLoggable(rig.set, typedWeight: weight.typed, typedReps: reps.typed, loadType: .weighted))
        let outcome = LiveSetRow.toggleCompletion(of: rig.set, typedWeight: weight.typed, typedReps: reps.typed,
                                                  session: rig.session)
        guard case .changed(true) = outcome else { Issue.record("expected a completion, got \(outcome)"); return }
    }

    @Test func historysEditorKeepsAWeightWhenOnlyTheRepsChange() throws {
        let rig = try makeRig(weight: 62.25)
        rig.set.completedAt = Date(timeIntervalSince1970: 200)
        var draft = HistoryEditing.SetDraft(rig.set)
        draft.repsText = "9"
        #expect(HistoryEditing.apply(draft.edit(loadType: .weighted), to: rig.set))
        #expect(rig.set.reps == 9)
        #expect(rig.set.weightValue == 62.25 && rig.set.weightUnit == .kg && rig.set.normalizedKg == 62.25)
    }

    @Test func aCheckInBarModeKeepsTheTotal() throws {
        let rig = try makeRig(weight: 62.25, bar: 20)
        let weight = SetBoxText(showing: LiveSetRow.weightFieldText(for: rig.set))
        #expect(weight.text == WeightMath.displayNumber(21.125) && weight.text != "21.125")
        complete(rig, weight: weight)
        #expect(rig.set.completedAt != nil)
        #expect(rig.set.weightValue == 62.25 && rig.set.weightUnit == .kg && rig.set.normalizedKg == 62.25)
    }

    @Test func aCheckKeepsAWeightWithMoreThanTwoDecimals() throws {
        let rig = try makeRig(weight: 61.235)
        complete(rig, weight: SetBoxText(showing: LiveSetRow.weightFieldText(for: rig.set)))
        #expect(rig.set.completedAt != nil)
        #expect(rig.set.weightValue == 61.235 && rig.set.weightUnit == .kg && rig.set.normalizedKg == 61.235)
    }

    @Test func typedRepsLeaveTheWeightAlone() throws {
        let rig = try makeRig(weight: 62.25, bar: 20)
        var reps = SetBoxText(showing: LiveSetRow.repsFieldText(for: rig.set))
        reps.type("9")
        complete(rig, weight: SetBoxText(showing: LiveSetRow.weightFieldText(for: rig.set)), reps: reps)
        #expect(rig.set.reps == 9 && rig.set.weightValue == 62.25 && rig.set.barWeightValue == 20)
    }

    @Test func aTypedWeightIsStoredAsTyped() throws {
        let rig = try makeRig(weight: 62.25, bar: 20)
        var weight = SetBoxText(showing: LiveSetRow.weightFieldText(for: rig.set))
        weight.type("21.13")
        weight.type("21.1")
        weight.type("21.13")
        complete(rig, weight: weight)
        #expect(rig.set.weightValue == 62.26 && rig.set.normalizedKg == 62.26)
    }

    /// A total lighter than its bar shows an empty box, so it must not be logged unseen.
    @Test func aTotalLighterThanItsBarIsNotLoggable() throws {
        let rig = try makeRig(weight: 10, bar: 20)
        #expect(LiveSetRow.weightFieldText(for: rig.set).isEmpty)
        #expect(!WorkoutSession.isLoggable(rig.set, typedWeight: nil, typedReps: nil, loadType: .weighted))
        #expect(WorkoutSession.isLoggable(rig.set, typedWeight: "0", typedReps: nil, loadType: .weighted))
    }

    /// The check used to retype both boxes, which also made last time's numbers the user's. It saves nothing now, so
    /// completing does: un-completed and moved to another machine, a logged set keeps its numbers.
    @Test func aLoggedSetsNumbersAreNoLongerLastTimes() throws {
        let rig = try makeRig(weight: 62.25)
        rig.set.prefilledAt = .now
        complete(rig, weight: SetBoxText(showing: LiveSetRow.weightFieldText(for: rig.set)))
        #expect(rig.set.prefilledAt == nil)
        try rig.session.toggleCompletion(of: rig.set)
        let moved = try rig.session.chooseEquipment(for: rig.entry, machine: nil, freeWeightTag: .dumbbell)
        let draft = try #require(WorkoutSession.orderedSets(of: moved).first)
        #expect(draft.weightValue == 62.25 && draft.reps == 8)
    }

    @Test func theUnitSwitchRereadsTheExactNumberAndMakesItTheUsers() throws {
        let rig = try makeRig(weight: 61.235)
        rig.set.prefilledAt = .now
        try rig.session.toggleUnit(of: rig.set)
        #expect(rig.set.weightValue == 61.235 && rig.set.weightUnit == .lb && rig.set.prefilledAt == nil)
        #expect(rig.set.normalizedKg == WeightMath.normalizedKg(value: 61.235, unit: .lb))
    }

    // MARK: History's editor

    @Test func historysEditorShowsTwoDecimalsAndStoresATypedWeight() throws {
        let rig = try makeRig(weight: 62.25)
        var draft = HistoryEditing.SetDraft(rig.set)
        #expect(draft.weightText == WeightMath.displayNumber(62.25))
        draft.weightText = "62.2"
        #expect(HistoryEditing.apply(draft.edit(loadType: .weighted), to: rig.set))
        #expect(rig.set.weightValue == 62.2 && rig.set.normalizedKg == 62.2)
        draft.weightText = ""
        #expect(!HistoryEditing.apply(draft.edit(loadType: .weighted), to: rig.set), "emptied: nothing to save")
    }

    @Test func historysUnitSwitchRereadsTheExactNumber() throws {
        let rig = try makeRig(weight: 61.235)
        var draft = HistoryEditing.SetDraft(rig.set)
        draft.unit = .lb
        #expect(HistoryEditing.apply(draft.edit(loadType: .weighted), to: rig.set))
        #expect(rig.set.weightValue == 61.235 && rig.set.weightUnit == .lb)
        #expect(rig.set.normalizedKg == WeightMath.normalizedKg(value: 61.235, unit: .lb))
    }

    /// The editor shows no weight box for a bodyweight set; one logged with a weight keeps it, its bar too.
    @Test func aWeightTheEditorDoesNotShowIsKept() throws {
        let rig = try makeRig(weight: 62.25, bar: 20, loadType: .bodyweight)
        var draft = HistoryEditing.SetDraft(rig.set)
        draft.repsText = "12"
        #expect(HistoryEditing.apply(draft.edit(loadType: .bodyweight), to: rig.set))
        #expect(rig.set.reps == 12 && rig.set.weightValue == 62.25 && rig.set.normalizedKg == 62.25 && rig.set.barWeightValue == 20)
    }

    // MARK: Other boxes

    @Test func aPlannedDistancesBoxShowsEveryDecimal() throws {
        for value in [3.10686, 0.1, 5, 12.3456789] {
            let shown = value.formatted(PlannedCardio.distanceFormat)
            #expect(try PlannedCardio.distanceFormat.parseStrategy.parse(shown) == value)
        }
    }

    /// 62.25 kg shown as 137.2 lb: the field writing its own text back is not an answer in pounds.
    @MainActor @Test func goalSetupsWeightFieldWritingItsTextBackKeepsTheEntry() {
        let draft = GoalSetupDraft(usCustomary: false)
        draft.weightText = "62.25"
        draft.switchUnits(to: .imperial)
        let shown = draft.weightText
        #expect(shown != "62.25")
        draft.weightText = shown
        #expect(draft.weightEntry?.value == 62.25 && draft.weightEntry?.unit == .kg)
    }
}
