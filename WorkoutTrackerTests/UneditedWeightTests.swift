import Foundation
import SwiftData
import SwiftUI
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
        try rig.context.save()
        let saved = try #require(try ModelContext(rig.context.container).fetch(FetchDescriptor<SetRecord>()).first)
        #expect(saved.reps == 9)
        #expect(saved.weightValue == 62.25 && saved.weightUnit == .kg && saved.normalizedKg == 62.25)
    }

    /// Reps only: a normalization that is not today's arithmetic is not the edit's to change either.
    @Test func historysEditorLeavesAnUneditedNormalizationAlone() throws {
        let rig = try makeRig(weight: 135, unit: .lb)
        rig.set.normalizedKg = 61.23
        var draft = HistoryEditing.SetDraft(rig.set)
        draft.repsText = "9"
        #expect(HistoryEditing.apply(draft.edit(loadType: .weighted), to: rig.set) && rig.set.normalizedKg == 61.23)
        draft.weightText = "140"
        #expect(HistoryEditing.apply(draft.edit(loadType: .weighted), to: rig.set))
        #expect(rig.set.normalizedKg == WeightMath.normalizedKg(value: 140, unit: .lb))
    }

    /// 61.235 shown as 61.24, cleared and typed as 61.24: the user's own number now.
    @Test func theRoundedNumberTypedInHistoryIsAnEdit() throws {
        let rig = try makeRig(weight: 61.235)
        var draft = HistoryEditing.SetDraft(rig.set)
        let shown = draft.weightText
        draft.weightText = shown
        #expect(draft.weight == 61.235, "the field writing its text back")
        draft.weightText = ""
        draft.weightText = shown
        #expect(HistoryEditing.apply(draft.edit(loadType: .weighted), to: rig.set))
        #expect(rig.set.weightValue == WorkoutSession.weightValue(from: shown) && rig.set.weightValue != 61.235)
    }

    /// Save is live only for what the store takes.
    @Test(arguments: ["-1", "nan", "inf", "", "abc"]) func historysSaveIsDeadOnWhatIsNoWeight(text: String) throws {
        let rig = try makeRig(weight: 60)
        var draft = HistoryEditing.SetDraft(rig.set)
        draft.weightText = text
        let edit = draft.edit(loadType: .weighted)
        #expect(!WorkoutSession.isLoggable(reps: edit.reps, weightValue: edit.weightValue, loadType: .weighted))
        #expect(!HistoryEditing.apply(edit, to: rig.set) && rig.set.weightValue == 60)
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
        let shown = weight.text // in the simulator's own number format
        weight.type("")
        weight.type(shown)
        complete(rig, weight: weight)
        #expect(rig.set.weightValue == 62.26 && rig.set.normalizedKg == 62.26)
    }

    /// A total lighter than its bar shows an empty box, so it must not be logged unseen.
    @Test func aTotalLighterThanItsBarIsNotLoggable() throws {
        let rig = try makeRig(weight: 10, bar: 20)
        #expect(LiveSetRow.weightFieldText(for: rig.set).isEmpty)
        #expect(!WorkoutSession.isLoggable(rig.set, typedWeight: nil, typedReps: nil, loadType: .weighted))
        #expect(!WorkoutSession.isLoggable(rig.set, typedWeight: nil, typedReps: nil, loadType: .bodyweight),
                "nor for a type that needs no weight: the store refuses it")
        #expect(WorkoutSession.isLoggable(rig.set, typedWeight: "0", typedReps: nil, loadType: .weighted))
    }

    /// Plates that are a number but whose total is not: the check is dead, and refusing them changes nothing.
    @Test func aRefusedCheckChangesNothing() throws {
        let rig = try makeRig(weight: 62.25, bar: 20)
        rig.set.prefilledAt = .now
        try rig.context.save()
        #expect(!WorkoutSession.isLoggable(rig.set, typedWeight: "1e308", typedReps: nil, loadType: .weighted))
        let outcome = LiveSetRow.toggleCompletion(of: rig.set, typedWeight: "1e308", typedReps: "9", session: rig.session)
        guard case .unchanged = outcome else { Issue.record("expected no change, got \(outcome)"); return }
        #expect(rig.set.weightValue == 62.25 && rig.set.reps == 8 && rig.set.prefilledAt != nil && !rig.context.hasChanges)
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

    // MARK: Typing while something else changes

    /// Focus moves between rows in either order, and the row still being typed in is the one saved.
    @MainActor @Test func theRowBeingTypedInIsTheOneSaved() {
        let first = SetRecord(order: 0), second = SetRecord(order: 1)
        let typing = SetTyping()
        var saved: [Int] = []
        func move(_ set: SetRecord, _ row: Int, isTyping: Bool) {
            typing.update(set, isTyping: isTyping, isSaved: true, save: { saved.append(row); return true })
        }
        #expect(typing.flush() && !typing.saveFailed, "nobody is typing")
        move(first, 0, isTyping: true)
        move(second, 1, isTyping: true)
        move(first, 0, isTyping: false)
        #expect(typing.flush() && typing.flush() && saved == [1, 1], "still typing after the first change")
        move(second, 1, isTyping: false)
        #expect(typing.flush() && saved == [1, 1])
    }

    private struct SaveFailed: Error {}

    /// A save that fails as the keyboard leaves: the set holds what it held, other edits stand, the number stays in its box
    /// and holds back a change of bar — also once another row has the keyboard — until it is saved.
    @MainActor @Test func aFailedSaveHoldsTheTypedNumberUntilItIsSaved() throws {
        let rig = try makeRig(weight: 61.235)
        rig.set.normalizedKg = 61.2 // not today's arithmetic: put back as it was, not recomputed
        rig.set.prefilledAt = Date(timeIntervalSince1970: 150)
        try rig.context.save()
        let second = try rig.session.addSet(to: rig.entry)
        rig.entry.plannedRestSeconds = 75 // someone else's unsaved edit
        var session = rig.session, fails = true
        session.persist = { if fails { throw SaveFailed() }; try $0.save() }

        var box = SetBoxText(showing: LiveSetRow.weightFieldText(for: rig.set))
        box.type("77.5")
        let save = { box.save({ try session.commitPerSide($0, for: rig.set) },
                              thenShow: { LiveSetRow.weightFieldText(for: rig.set) }) }
        let typing = SetTyping()
        typing.update(rig.set, isTyping: false, isSaved: save(), save: save)
        #expect(typing.saveFailed && box.typed == "77.5")
        #expect(rig.set.weightValue == 61.235 && rig.set.normalizedKg == 61.2 && rig.set.reps == 8)
        #expect(rig.set.prefilledAt == Date(timeIntervalSince1970: 150))
        #expect(rig.entry.plannedRestSeconds == 75)

        typing.saveFailed = false
        typing.update(second, isTyping: true, isSaved: true, save: { true })
        #expect(!typing.flush() && typing.saveFailed, "the bar may not change yet")

        fails = false
        #expect(typing.flush() && box.typed == nil && rig.set.weightValue == 77.5 && rig.set.prefilledAt == nil)
        box.type("90")
        #expect(typing.flush() && rig.set.weightValue == 77.5, "saved, so no longer this row's to save")
    }

    /// The number and its unit are one fact: a failed switch keeps neither, and switching again saves both.
    @Test func aUnitSwitchSavesTheTypedNumberWithIt() throws {
        let rig = try makeRig(weight: 61.235)
        var session = rig.session, fails = true
        session.persist = { if fails { throw SaveFailed() }; try $0.save() }
        #expect(throws: SaveFailed.self) { try session.toggleUnit(of: rig.set, typed: "89.505") }
        #expect(rig.set.weightValue == 61.235 && rig.set.weightUnit == .kg)
        fails = false
        try session.toggleUnit(of: rig.set, typed: "89.505")
        let saved = try #require(try ModelContext(rig.context.container).fetch(FetchDescriptor<SetRecord>()).first)
        #expect(saved.weightValue == 89.505 && saved.weightUnit == .lb)
        #expect(saved.normalizedKg == WeightMath.normalizedKg(value: 89.505, unit: .lb))
        try session.toggleUnit(of: rig.set, typed: "")
        #expect(rig.set.weightValue == nil && rig.set.normalizedKg == nil && rig.set.weightUnit == .kg)
    }

    /// The check whose save fails, for the number typed or for the completion itself: not completed, and the same tap
    /// works once saving does.
    @Test(arguments: [1, 2]) func aFailedCheckCompletesNothingAndCanBeRepeated(failingSave: Int) throws {
        let rig = try makeRig(weight: 61.235)
        var session = rig.session, saves = 0
        session.persist = { saves += 1; if saves == failingSave { throw SaveFailed() }; try $0.save() }
        let first = LiveSetRow.toggleCompletion(of: rig.set, typedWeight: "77.5", typedReps: nil, session: session)
        guard case .failed = first else { Issue.record("expected a failure, got \(first)"); return }
        #expect(rig.set.completedAt == nil && rig.set.weightValue == (failingSave == 1 ? 61.235 : 77.5))
        let second = LiveSetRow.toggleCompletion(of: rig.set, typedWeight: "77.5", typedReps: nil, session: session)
        guard case .changed(true) = second else { Issue.record("expected a completion, got \(second)"); return }
        #expect(rig.set.completedAt != nil && rig.set.weightValue == 77.5 && rig.set.reps == 8)
    }

    /// A row deleted or folded away while its save was failing holds nothing back.
    @MainActor @Test func aRowThatIsGoneHoldsNothingBack() {
        let typing = SetTyping(), set = SetRecord(order: 0)
        typing.update(set, isTyping: false, isSaved: false, save: { false })
        #expect(!typing.flush())
        typing.remove(set)
        #expect(typing.flush())
    }

    @Test func aFailedUnitSwitchOrRepsLeaveTheSetAsItWas() throws {
        let rig = try makeRig(weight: 61.235)
        var session = rig.session
        session.persist = { _ in throw SaveFailed() }
        #expect(throws: SaveFailed.self) { try session.toggleUnit(of: rig.set) }
        #expect(throws: SaveFailed.self) { try session.commitReps("12", for: rig.set) }
        #expect(rig.set.weightUnit == .kg && rig.set.normalizedKg == WeightMath.normalizedKg(value: 61.235, unit: .kg))
        #expect(rig.set.weightValue == 61.235 && rig.set.reps == 8)
    }

    // MARK: Other boxes

    @Test(arguments: [3.10686, 0.1, 5, 1.2345678901234567, 0.0000000000000001, 200])
    func aPlannedDistanceIsShownWithEveryDigit(value: Double) {
        for locale in ["en_US", "de_DE"] {
            var box = ExactNumberText(value, locale: Locale(identifier: locale))
            #expect(box.value == value && WorkoutSession.weightValue(from: box.text) == value)
            box.type(box.text)
            #expect(box.value == value)
        }
    }

    @Test func aPlannedDistanceFollowsTheNumbersTyped() {
        var box = ExactNumberText(5)
        #expect(box.text == "5")
        box.type("3.")
        #expect(box.value == 3 && box.text == "3.", "typing is not reformatted")
        box.type("3,5")
        #expect(box.value == 3.5)
        box.type("3,5,")
        #expect(box.value == nil && !box.isEmpty)
        box.type("")
        #expect(box.value == nil && box.isEmpty)
    }

    /// Save checks and stores the text on screen: emptied is no distance target, half-typed text cannot be saved.
    @Test func aCardioTargetIsSavedAsItsBoxReads() {
        var target = PlannedCardioDraft(PlannedCardio(activity: .indoorRun, minutes: 15, distance: 1.2345678901234567, unit: .km))
        #expect(target.saved == target.plan, "untouched")
        target.distanceText = ""
        #expect(target.hasDistance && target.saved != nil && target.saved?.distance == nil)
        for text in ["3,5,", "abc", "0", "201", "-1"] {
            target.distanceText = text
            #expect(target.saved == nil, "\(text)")
        }
        target.distanceText = "3."
        #expect(target.saved?.distance == 3 && target.distanceText == "3.")
        target.hasDistance = false
        #expect(target.saved != nil && target.saved?.distance == nil)
        target.hasDistance = true
        #expect(target.saved?.distance == 1)
    }

    /// The custom bar's box shows 20.01 for 20.005: used again untouched, it is still the bar the sets were logged on.
    @Test(arguments: [0, 21.125]) func aCustomBarUsedAgainKeepsItsExactWeight(perSide: Double) throws {
        let exact = try #require(BarWeight(value: 20.005, unit: .kg))
        let total = 20.005 + 2 * perSide
        let rig = try makeRig(weight: total, bar: 20.005)
        var draft = CustomBarDraft(exact, unit: .kg)
        #expect(draft.bar == exact && draft.text == WeightMath.displayNumber(20.005))
        try rig.session.chooseBar(try #require(draft.bar), for: rig.entry)
        #expect(rig.set.weightValue == total && rig.set.barWeightValue == 20.005)
        let shown = draft.text
        draft.text = ""
        #expect(draft.bar == nil)
        draft.text = shown
        #expect(draft.bar?.value == WorkoutSession.weightValue(from: shown) && draft.bar?.value != 20.005, "typed: as typed")
        #expect(CustomBarDraft().bar == nil)
    }

    /// Ask AI's fields show whole pounds: written back untouched, the profile's exact weight stands.
    @MainActor @Test func aFieldWritingItsTextBackIsNoAnswer() {
        var stored = 62.25, answers = 0
        let field = Binding(get: { AIProfileUnits.text(AIProfileUnits.pounds(kg: stored)) },
                            set: { stored = AIProfileUnits.kilograms(pounds: Double($0) ?? 0); answers += 1 }).changesOnly
        field.wrappedValue = field.wrappedValue
        #expect(stored == 62.25 && answers == 0)
        field.wrappedValue = "140"
        #expect(answers == 1 && field.wrappedValue == "140")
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
