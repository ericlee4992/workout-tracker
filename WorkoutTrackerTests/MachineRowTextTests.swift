import Foundation
import SwiftData
import Testing
@testable import WorkoutTracker

/// Scan unknown machine 02 (D98): a one-exercise machine with no catalog model reads its exercise over its Model;
/// several-exercise machines and catalog machines read as before.
struct MachineRowTextTests {

    // MARK: The rule

    @Test func oneExerciseReadsExerciseOverModel() {
        let text = MachineRowText.make(label: "Hammer", modelName: nil, listedNames: ["Leg Extension"],
                                       offeredNames: ["Leg Extension"])
        #expect(text == MachineRowText(title: "Leg Extension", subtitle: "Hammer", exerciseFirst: true))
        #expect(text.spoken == "Leg Extension, Hammer", "VoiceOver follows the visible order")
    }

    @Test func severalExercisesKeepTheModelOnTopWithItsExercisesUnder() {
        let text = MachineRowText.make(label: "Hammer Strength", modelName: nil,
                                       listedNames: ["Lat Pulldown", "Seated Row"],
                                       offeredNames: ["Lat Pulldown", "Seated Row"])
        #expect(text == MachineRowText(title: "Hammer Strength", subtitle: "Lat Pulldown, Seated Row", exerciseFirst: false))
    }

    @Test func aCatalogMachineReadsAsBefore() {
        let text = MachineRowText.make(label: "Hack Squat", modelName: "Precor Discovery Plate Loaded Hack Squat",
                                       listedNames: [], offeredNames: [])
        #expect(text == MachineRowText(title: "Hack Squat", subtitle: "Precor Discovery Plate Loaded Hack Squat",
                                       exerciseFirst: false))
        // A catalog model offering one exercise is still a catalog machine: the rule is for model-less machines only.
        let one = MachineRowText.make(label: "Hack Squat", modelName: "Precor Hack Squat", listedNames: [],
                                      offeredNames: ["Hack Squat"])
        #expect(one.title == "Hack Squat" && one.subtitle == "Precor Hack Squat" && !one.exerciseFirst)
    }

    @Test func aCatalogNameEqualToTheLabelIsNotRepeated() {
        let text = MachineRowText.make(label: "Life Fitness Insignia Series Chest Press",
                                       modelName: "Life Fitness Insignia Series Chest Press",
                                       listedNames: [], offeredNames: [])
        #expect(text == MachineRowText(title: "Life Fitness Insignia Series Chest Press", subtitle: nil, exerciseFirst: false))
    }

    @Test func noExercisesReadsNoModel() {
        let text = MachineRowText.make(label: "Biceps Curl", modelName: nil, listedNames: [], offeredNames: [])
        #expect(text == MachineRowText(title: "Biceps Curl", subtitle: "No model", exerciseFirst: false))
    }

    @Test func anExerciseNamedLikeItsModelIsNotRepeated() {
        let text = MachineRowText.make(label: "leg press", modelName: nil, listedNames: ["Leg Press"],
                                       offeredNames: ["Leg Press"])
        #expect(text == MachineRowText(title: "Leg Press", subtitle: nil, exerciseFirst: true))
    }

    /// One of its own plus one the user added (D93) is two exercises: the machine reads as a station, as before (its
    /// own list under the Model; the added one shows on the machine page).
    @Test func oneOwnPlusOneAddedIsSeveral() {
        let text = MachineRowText.make(label: "Hammer", modelName: nil, listedNames: ["Leg Extension"],
                                       offeredNames: ["Leg Extension", "Leg Curl"])
        #expect(text == MachineRowText(title: "Hammer", subtitle: "Leg Extension", exerciseFirst: false))
    }

    /// Its only exercise no longer exists: the row reads as it did, never an empty or wrong title.
    @Test func aMissingExerciseFallsBack() {
        let text = MachineRowText.make(label: "Hammer", modelName: nil, listedNames: [], offeredNames: [])
        #expect(text == MachineRowText(title: "Hammer", subtitle: "No model", exerciseFirst: false))
        let blank = MachineRowText.make(label: "Hammer", modelName: nil, listedNames: ["  "], offeredNames: ["  "])
        #expect(!blank.exerciseFirst && blank.title == "Hammer")
    }

    // MARK: On real machines

    private func world() throws -> (ModelContext, [String: Exercise], Gym) {
        let schema = WorkoutTrackerStore.schema
        let container = try ModelContainer(
            for: schema, configurations: [ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)])
        let context = ModelContext(container)
        var exercises: [String: Exercise] = [:]
        for name in ["Leg Extension", "Leg Curl", "Incline Chest Press", "Lat Pulldown", "Seated Row", "Hack Squat"] {
            let exercise = Exercise(name: name)
            context.insert(exercise)
            exercises[name] = exercise
        }
        let gym = Gym(name: "Noyes Fitness Center")
        context.insert(gym)
        try context.save()
        return (context, exercises, gym)
    }

    private func machine(_ label: String, _ exercises: [Exercise], at gym: Gym, model: EquipmentModel? = nil,
                         in context: ModelContext) -> MachineInstance {
        let machine = MachineInstance(label: label, gym: gym, model: model)
        machine.recognizedExerciseIDs = exercises.map(\.id)
        context.insert(machine)
        return machine
    }

    @Test func aMachineReadsByWhatItOffersAndSortsByItsTopLine() throws {
        let (context, ex, gym) = try world()
        let hammer = machine("Hammer", [ex["Leg Extension"]!], at: gym, in: context)
        let nautilus = machine("Nautilius", [ex["Incline Chest Press"]!], at: gym, in: context)
        let station = machine("Hammer Strength", [ex["Lat Pulldown"]!, ex["Seated Row"]!], at: gym, in: context)
        let model = EquipmentModel(manufacturer: "Precor", modelName: "Discovery Plate Loaded Hack Squat (DPL0603)",
                                   exerciseIDs: [ex["Hack Squat"]!.id], isSeeded: true)
        context.insert(model)
        let hack = machine("Hack Squat", [], at: gym, model: model, in: context)
        try context.save()
        let names = Dictionary(uniqueKeysWithValues: ex.values.map { ($0.id, $0.name) })
        let name: (UUID) -> String? = { names[$0] }

        #expect(MachineRowText.make(for: hammer, name: name)
                == MachineRowText(title: "Leg Extension", subtitle: "Hammer", exerciseFirst: true))
        #expect(MachineRowText.make(for: station, name: name).title == "Hammer Strength")
        #expect(MachineRowText.make(for: hack, name: name)
                == MachineRowText(title: "Hack Squat", subtitle: "Precor Discovery Plate Loaded Hack Squat (DPL0603)",
                                  exerciseFirst: false))

        // By the line each row shows: "Hack Squat", "Hammer Strength", "Incline Chest Press" (Nautilius),
        // "Leg Extension" (Hammer) — not by the Model.
        let sorted = MachineRowText.sorted([hammer, nautilus, station, hack], name: name)
        #expect(sorted.map(\.label) == ["Hack Squat", "Hammer Strength", "Nautilius", "Hammer"])
        // With no D98 row the order is the label order `Gym.activeMachines` uses.
        #expect(MachineRowText.sorted([station, hack], name: name).map(\.label) == ["Hack Squat", "Hammer Strength"])

        // An exercise the user added to the one-exercise machine (D93) makes it a station: Model on top again.
        let link = MachineExerciseLink(exerciseID: ex["Leg Curl"]!.id, everyCableStation: false, machine: hammer)
        context.insert(link)
        try context.save()
        #expect(MachineRowText.make(for: hammer, name: name)
                == MachineRowText(title: "Hammer", subtitle: "Leg Extension", exerciseFirst: false))
        #expect(try WorkoutSession(context: context).exercisesFor(machine: hammer).count == 2,
                "agrees with what a tap offers")
        #expect(try WorkoutSession(context: context).exercisesFor(machine: nautilus).map(\.name) == ["Incline Chest Press"],
                "the one-exercise row is the row a tap adds directly")
    }

    /// codex-review-02 #1: an id whose exercise is gone does not count — the row, the pill and a tap agree on one.
    @Test func aDanglingIDDoesNotMakeASecondExercise() throws {
        let (context, ex, gym) = try world()
        let hammer = machine("Hammer", [ex["Leg Extension"]!], at: gym, in: context)
        hammer.recognizedExerciseIDs.append(UUID())  // an exercise deleted since
        try context.save()
        let names = ExerciseByID.names(try context.fetch(FetchDescriptor<Exercise>()))
        #expect(MachineRowText.make(for: hammer) { names[$0] }
                == MachineRowText(title: "Leg Extension", subtitle: "Hammer", exerciseFirst: true))
        #expect(try WorkoutSession(context: context).exercisesFor(machine: hammer).map(\.name) == ["Leg Extension"])
    }

    /// codex-review-02 #3: two rows sharing one id resolve to the same row everywhere, whichever order they come in.
    @Test(arguments: [false, true]) func rowsSharingAnIDResolveTheSameWay(reversed: Bool) throws {
        let (context, _, gym) = try world()
        let shared = UUID()
        let pair = [Exercise(id: shared, name: "Z Press"), Exercise(id: shared, name: "A Press")]
        for exercise in reversed ? pair.reversed() : pair { context.insert(exercise) }
        let press = MachineInstance(label: "Hammer", gym: gym)
        press.recognizedExerciseIDs = [shared]
        context.insert(press)
        try context.save()
        let fetched = try context.fetch(FetchDescriptor<Exercise>())
        #expect(ExerciseByID.resolve(fetched)[shared]?.name == "A Press")
        #expect(ExerciseByID.resolve(fetched.reversed())[shared]?.name == "A Press", "the order it came in does not matter")
        let names = ExerciseByID.names(fetched)
        #expect(MachineRowText.make(for: press) { names[$0] }.title == "A Press")
        #expect(try WorkoutSession(context: context).exercisesFor(machine: press).map(\.name) == ["A Press"],
                "a tap adds the exercise the row names")
    }

    /// codex-review-02 #4: same-named machines keep the order they came in (`Gym.activeMachines`').
    @Test func sameNamedMachinesKeepTheirOrder() throws {
        let (context, _, gym) = try world()
        let z = EquipmentModel(manufacturer: "Z", modelName: "Press", isSeeded: true)
        let a = EquipmentModel(manufacturer: "A", modelName: "Press", isSeeded: true)
        context.insert(z); context.insert(a)
        let first = machine("Press", [], at: gym, model: z, in: context)
        let second = machine("Press", [], at: gym, model: a, in: context)
        try context.save()
        #expect(MachineRowText.sorted([first, second]) { _ in nil }.map(\.id) == [first.id, second.id])
        #expect(MachineRowText.sorted([second, first]) { _ in nil }.map(\.id) == [second.id, first.id])
    }

    /// codex-review-02b #1–#2: rows sharing a name *and* an id resolve to SwiftData's lowest persistent id (stable from
    /// launch to launch), and the gym list groups the machine under that row's body area — the row a tap adds.
    @Test(arguments: [false, true]) func rowsSharingANameAndAnIDResolveStablyAndGroupWhereTheTapGoes(reversed: Bool) throws {
        let (context, _, gym) = try world()
        let shared = UUID()
        let pair = [Exercise(id: shared, name: "Press", muscleGroup: "Chest"),
                    Exercise(id: shared, name: "Press", muscleGroup: "Back")]
        for exercise in reversed ? pair.reversed() : pair { context.insert(exercise) }
        let press = MachineInstance(label: "Hammer", gym: gym)
        press.recognizedExerciseIDs = [shared]
        context.insert(press)
        try context.save()
        let fetched = try context.fetch(FetchDescriptor<Exercise>()).filter { $0.id == shared }
        let lowest = try #require(fetched.min { $0.persistentModelID < $1.persistentModelID })
        let all = try context.fetch(FetchDescriptor<Exercise>())
        #expect(ExerciseByID.resolve(all)[shared]?.persistentModelID == lowest.persistentModelID)
        #expect(ExerciseByID.resolve(all.reversed())[shared]?.persistentModelID == lowest.persistentModelID)
        let tapped = try #require(try WorkoutSession(context: context).exercisesFor(machine: press).first)
        #expect(tapped.persistentModelID == lowest.persistentModelID, "the tap adds the resolved row")
        let row = MachineBrowseRow(press, exercisesByID: ExerciseByID.resolve(all))
        #expect(row.bodyAreas == [tapped.muscleGroup ?? ""], "grouped under the body area of the row a tap adds")
    }
}
