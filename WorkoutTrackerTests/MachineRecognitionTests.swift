import Foundation
import SwiftData
import Testing
@testable import WorkoutTracker

/// Machine updates 06 (D104): when a scan is "sure" (logged by itself), a choice, or a new machine. A wrong "sure" puts
/// sets in another machine's history, so most of these are the ways it must NOT be sure.
struct MachineRecognitionTests {
    typealias R = MachineRecognition

    let incline = UUID(), row = UUID(), seated = UUID(), crossover = UUID(), pulldown = UUID()
    let a = UUID(), b = UUID(), c = UUID(), d = UUID()

    var generic: Set<String> {
        R.genericWords(exerciseNames: ["Incline Chest Press", "Seated Row", "Seated Chest Press", "Cable Crossover",
                                       "Lat Pulldown", "Leg Press"])
    }

    /// Iron Temple: two Hammer Strength machines (one typed as just the maker), a Nautilus Nitro press, a cable station.
    var machines: [R.Candidate] {
        [R.Candidate(machineID: a, name: "Hammer Strength", category: "plateLoaded",
                     exerciseIDs: [incline], exerciseNames: ["Incline Chest Press"]),
         R.Candidate(machineID: b, name: "Hammer Strength Iso-Lateral Row", maker: "Hammer Strength",
                     model: "Iso-Lateral Row", category: "plateLoaded", exerciseIDs: [row], exerciseNames: ["Seated Row"]),
         R.Candidate(machineID: c, name: "Nautilus Nitro", category: "selectorized",
                     exerciseIDs: [seated], exerciseNames: ["Seated Chest Press"]),
         R.Candidate(machineID: d, name: "Technogym Selection 900 Pulley", category: "cable",
                     exerciseIDs: [crossover, pulldown, row], exerciseNames: ["Cable Crossover", "Lat Pulldown", "Seated Row"])]
    }

    var request: R.Request { R.Request.make(from: machines) }

    func answer(_ number: Int?, _ certainty: String?, _ alternatives: [Int]? = [], exercises: [UUID],
                identity: String = "generic", maker: String = "") -> EquipmentIdentification {
        EquipmentIdentification(identity: identity, label: "x", manufacturer: maker, modelName: "", visibleText: "",
                                exerciseIDs: exercises, equipmentType: nil, machineNumber: number,
                                matchCertainty: certainty, alternativeNumbers: alternatives)
    }

    func decide(_ answer: EquipmentIdentification, read: String, camera: Bool = true,
                current: [R.Candidate]? = nil) -> R.Outcome {
        R.decide(answer, request: request, current: current ?? machines, readWords: R.words(read), fromCamera: camera,
                 genericWords: generic)
    }

    // MARK: Sure

    @Test func certainUniqueTextAndExercisesIsSure() {
        #expect(decide(answer(3, "certain", exercises: [seated]), read: "NAUTILUS NITRO") == .sure(c))
        #expect(decide(answer(2, "certain", exercises: [row]), read: "HAMMER STRENGTH ISO-LATERAL ROW") == .sure(b))
        #expect(decide(answer(4, "certain", exercises: [crossover, pulldown]), read: "TECHNOGYM SELECTION 900") == .sure(d))
    }

    // MARK: Never sure

    @Test func theServerAsDeployedGivesTodaysPage() {
        // No match fields at all: a server before 06.
        #expect(decide(answer(nil, nil, nil, exercises: [seated]), read: "NAUTILUS NITRO") == .new)
    }

    @Test func likelyOrAlternativesAreChoices() {
        #expect(decide(answer(3, "likely", exercises: [seated]), read: "NAUTILUS NITRO") == .choices([c]))
        #expect(decide(answer(3, "certain", [1], exercises: [seated]), read: "NAUTILUS NITRO") == .choices([c, a]))
    }

    @Test func aLibraryPhotoNeverLogsItself() {
        #expect(decide(answer(3, "certain", exercises: [seated]), read: "NAUTILUS NITRO", camera: false) == .choices([c]))
    }

    @Test func twoMachinesTheTextFitsEquallyAreNeverSure() {
        // The maker alone fits the machine typed as just "Hammer Strength" — and the Hammer Strength row is one too.
        #expect(decide(answer(1, "certain", exercises: [incline]), read: "HAMMER STRENGTH") == .choices([a]))
        // The row's own words read: both fit.
        #expect(decide(answer(1, "certain", exercises: [incline]), read: "HAMMER STRENGTH ISO LATERAL ROW") == .choices([a, b]))
        // Without the row at the gym, the maker is that one machine's.
        let alone = machines.filter { $0.machineID != b }
        let request = R.Request.make(from: alone)
        #expect(R.decide(answer(1, "certain", exercises: [incline]), request: request, current: alone,
                         readWords: R.words("HAMMER STRENGTH"), fromCamera: true, genericWords: generic) == .sure(a))
    }

    @Test func anExerciseNeverBreaksATieBetweenTwoFittingMachines() {
        let twins = [R.Candidate(machineID: a, name: "Chest Press 1 Life Fitness", exerciseIDs: [seated], exerciseNames: []),
                     R.Candidate(machineID: b, name: "Chest Press 2 Life Fitness", exerciseIDs: [incline], exerciseNames: [])]
        let request = R.Request.make(from: twins)
        let outcome = R.decide(answer(1, "certain", exercises: [seated]), request: request, current: twins,
                               readWords: R.words("LIFE FITNESS"), fromCamera: true, genericWords: generic)
        #expect(outcome == .choices([a, b]))
    }

    @Test func theAIsOwnTextFieldsAreNotEvidence() {
        // The AI claims it read the name (it saw the list); the phone read nothing.
        var claim = answer(3, "certain", exercises: [seated], identity: "specific", maker: "Nautilus")
        claim.visibleText = "Nautilus Nitro"
        claim.modelName = "Nitro"
        #expect(decide(claim, read: "") == .choices([c]))
    }

    @Test func aProposedExerciseTheMachineDoesNotOfferIsNotSure() {
        // A new Hammer Strength row at a gym with one Hammer Strength press: the maker fits, the exercise does not.
        let current = machines.filter { $0.machineID == a || $0.machineID == c }
        let request = R.Request.make(from: current)
        #expect(R.decide(answer(1, "certain", exercises: [row]), request: request, current: current,
                         readWords: R.words("HAMMER STRENGTH"), fromCamera: true, genericWords: generic) == .choices([a]))
        // One fits, one does not: still not sure.
        #expect(decide(answer(4, "certain", exercises: [crossover, incline]), read: "TECHNOGYM SELECTION") == .choices([d]))
        // None proposed: not sure.
        #expect(decide(answer(3, "certain", exercises: []), read: "NAUTILUS NITRO") == .choices([c]))
    }

    @Test func aMachineWithNoExercisesOfItsOwnIsNeverSure() {
        var current = machines
        current[2].exerciseIDs = []
        #expect(decide(answer(3, "certain", exercises: [seated]), read: "NAUTILUS NITRO", current: current) == .choices([c]))
    }

    @Test func aMachineWithOnlyGenericWordsIsNeverSure() {
        let plain = [R.Candidate(machineID: a, name: "Leg Press 2", category: "plateLoaded", exerciseIDs: [seated], exerciseNames: [])]
        let request = R.Request.make(from: plain)
        #expect(R.identifyingWords(plain[0], genericWords: generic).isEmpty)
        #expect(R.decide(answer(1, "certain", exercises: [seated]), request: request, current: plain,
                         readWords: R.words("LEG PRESS 2"), fromCamera: true, genericWords: generic) == .choices([a]))
    }

    @Test func aWordOfAnotherMachineContradicts() {
        // "NITRO" belongs to machine 3: a photo reading it is not the plain "Hammer Strength".
        #expect(decide(answer(1, "certain", exercises: [incline]), read: "HAMMER STRENGTH NITRO") != .sure(a))
    }

    @Test func aMakerReadThatIsNotTheCatalogMakerContradicts() {
        #expect(decide(answer(2, "certain", exercises: [row], maker: "Cybex"), read: "HAMMER STRENGTH ISO LATERAL ROW")
                != .sure(b))
    }

    @Test func anUncertainIdentityIsNeverSure() {
        #expect(decide(answer(3, "certain", exercises: [seated], identity: "uncertain"), read: "NAUTILUS NITRO") == .choices([c]))
    }

    @Test func aMachineDeletedOrMovedMeanwhileIsNeitherSureNorAChoice() {
        // Machine 3 was sent, then deleted before the answer: it is not in `current`.
        let current = machines.filter { $0.machineID != c }
        #expect(decide(answer(3, "certain", exercises: [seated]), read: "NAUTILUS NITRO", current: current) == .new)
    }

    @Test func aMachineAddedMeanwhileThatAlsoFitsStopsSure() {
        let twin = R.Candidate(machineID: UUID(), name: "Nautilus Nitro", exerciseIDs: [seated], exerciseNames: [])
        #expect(decide(answer(3, "certain", exercises: [seated]), read: "NAUTILUS NITRO", current: machines + [twin])
                == .choices([c, twin.machineID]))
    }

    @Test func aNumberThisRequestNeverSentIsNoMachine() {
        #expect(decide(answer(9, "certain", exercises: [seated]), read: "") == .new)
        #expect(decide(answer(0, "none", [9, 3], exercises: [seated]), read: "") == .choices([c]))
    }

    // MARK: Choices and new

    @Test func choicesAreThePickThenAlternativesThenTextFits() {
        #expect(decide(answer(2, "likely", [1, 2, 4], exercises: [row]), read: "NAUTILUS NITRO") == .choices([b, a, d]))
        #expect(decide(answer(0, "none", [], exercises: [seated]), read: "NAUTILUS NITRO") == .choices([c]))
    }

    @Test func nothingNamedAndNothingReadIsNew() {
        #expect(decide(answer(0, "none", [], exercises: [seated]), read: "") == .new)
    }

    // MARK: The reply's fields

    @Test func badMatchFieldsAreMadeConsistent() {
        let reply = R.Reply.read(answer(7, "certain", [3, 3, 8, 2, 1, 4], exercises: []), request: request)
        #expect(reply == R.Reply(machineNumber: nil, certainty: .none, alternatives: [3, 2, 1]))
        #expect(R.Reply.read(answer(2, "none", [], exercises: []), request: request)?.certainty == .likely)
        #expect(R.Reply.read(answer(2, "maybe", nil, exercises: []), request: request)?.certainty == .likely)
        #expect(R.Reply.read(answer(nil, nil, nil, exercises: []), request: request) == nil)
    }

    @Test func aReplyFromTheServerAsDeployedDecodesWithoutMatchFields() throws {
        let json = #"{"identity":"generic","label":"Chest press","manufacturer":"","modelName":"","visibleText":"","exerciseIDs":[],"equipmentType":"selectorized"}"#
        let decoded = try JSONDecoder().decode(EquipmentIdentification.self, from: Data(json.utf8))
        #expect(decoded.machineNumber == nil && decoded.matchCertainty == nil && decoded.alternativeNumbers == nil)
        let full = #"{"identity":"generic","label":"x","manufacturer":"","modelName":"","visibleText":"","exerciseIDs":[],"machineNumber":2,"matchCertainty":"certain","alternativeNumbers":[1]}"#
        let matched = try JSONDecoder().decode(EquipmentIdentification.self, from: Data(full.utf8))
        #expect(matched.machineNumber == 2 && matched.matchCertainty == "certain" && matched.alternativeNumbers == [1])
    }

    // MARK: The request

    @Test func theRequestIsCleanedToTheServersLimits() {
        let long = String(repeating: "é", count: 120)
        let messy = [R.Candidate(machineID: a, name: "  Hammer\nStrength\u{0007}  ", exerciseIDs: [], exerciseNames: ["Row\nTwo", ""]),
                     R.Candidate(machineID: b, name: " \n ", exerciseIDs: [], exerciseNames: []),
                     R.Candidate(machineID: c, name: long, maker: "M", model: String(repeating: "x", count: 200),
                                 exerciseIDs: [], exerciseNames: (0..<20).map { "E\($0)" })]
        let request = R.Request.make(from: messy)
        #expect(request.machines.count == 2, "a machine with no name left is not sent")
        #expect(request.machines[0] == R.SentMachine(number: 1, name: "Hammer Strength", model: "", category: "",
                                                      exercises: ["Row Two"]))
        #expect(request.machines[1].number == 2)
        #expect(request.machines[1].name.utf16.count <= 100)
        #expect(request.machines[1].model.utf16.count <= 150)
        #expect(request.machines[1].exercises.count == 12)
        #expect(request.machineIDs == [1: a, 2: c])
        #expect(R.Request.make(from: (0..<200).map { R.Candidate(machineID: UUID(), name: "M\($0)") }).machines.count == 150)
    }

    @Test func theScanBodyCarriesMachinesOnlyWhenThereAreAny() {
        let plain = AIServerClient.scanBody(exercises: [], jpeg: Data([1]))
        #expect(plain["machines"] == nil)
        #expect(AIServerClient.scanBody(exercises: [], jpeg: Data([1]), machines: []).keys.sorted() == ["exercises", "jpeg"])
        let body = AIServerClient.scanBody(exercises: [], jpeg: Data([1]), machines: request.json)
        #expect((body["machines"] as? [[String: Any]])?.count == 4)
    }

    @Test func wordsAreWholeAndAccentFree() {
        #expect(R.words("Iso-Lateral  ROW, Pañata") == ["iso", "lateral", "row", "panata"])
        #expect(!R.isIdentifying("2", genericWords: []))
        #expect(R.isIdentifying("900", genericWords: []))
        #expect(!R.isIdentifying("press", genericWords: generic))
    }
}

/// The store side: the gym's machines as candidates, and the checks made again before anything is written.
@MainActor
struct MachineRecognitionStoreTests {
    private func makeContext() throws -> ModelContext {
        let schema = WorkoutTrackerStore.schema
        let container = try ModelContainer(for: schema, configurations: [ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)])
        return ModelContext(container)
    }

    @Test func candidatesAreTheActiveMachinesWithTheExercisesATapOffers() throws {
        let context = try makeContext()
        let gym = Gym(name: "Iron Temple")
        let press = Exercise(name: "Seated Chest Press", muscleGroup: "Chest")
        context.insert(gym); context.insert(press)
        let gone = UUID()
        let nitro = MachineInstance(label: "Nautilus Nitro", gym: gym)
        nitro.recognizedExerciseIDs = [press.id, gone]
        nitro.equipmentType = .selectorized
        let archived = MachineInstance(label: "Old", archived: true, gym: gym)
        context.insert(nitro); context.insert(archived)
        try context.save()
        let candidates = try MachineRecognition.candidates(at: gym, in: context)
        #expect(candidates == [MachineRecognition.Candidate(machineID: nitro.id, name: "Nautilus Nitro", category: "selectorized",
                                                            exerciseIDs: [press.id], exerciseNames: ["Seated Chest Press"])])
        gym.archived = true
        #expect(try MachineRecognition.candidates(at: gym, in: context).isEmpty, "a deleted gym offers none")
    }

    @Test func aMachineIsUsableOnlyWhileTheWorkoutGymAndMachineStillHold() throws {
        let context = try makeContext()
        let gym = Gym(name: "Iron Temple"), other = Gym(name: "Harbor")
        let machine = MachineInstance(label: "Nautilus Nitro", gym: gym)
        let workout = Workout(startedAt: .now)
        workout.gym = gym
        [gym, other].forEach(context.insert); context.insert(machine); context.insert(workout)
        try context.save()
        let scope = MachineRecognition.Scope(gymID: gym.id, workoutID: workout.id)
        #expect(MachineRecognition.usableMachine(machine.id, scope: scope, workout: workout, gym: gym) === machine)
        #expect(MachineRecognition.usableMachine(UUID(), scope: scope, workout: workout, gym: gym) == nil)
        // Another workout than the one asked in.
        let later = Workout(startedAt: .now); later.gym = gym; context.insert(later)
        #expect(MachineRecognition.usableMachine(machine.id, scope: scope, workout: later, gym: gym) == nil)
        // The workout's gym changed.
        workout.gym = other
        #expect(MachineRecognition.usableMachine(machine.id, scope: scope, workout: workout, gym: gym) == nil)
        workout.gym = gym
        // Finished meanwhile.
        workout.finishedAt = .now
        #expect(MachineRecognition.usableMachine(machine.id, scope: scope, workout: workout, gym: gym) == nil)
        workout.finishedAt = nil
        // The machine deleted (archived) or moved.
        machine.archived = true
        #expect(MachineRecognition.usableMachine(machine.id, scope: scope, workout: workout, gym: gym) == nil)
        machine.archived = false
        machine.gym = other
        #expect(MachineRecognition.usableMachine(machine.id, scope: scope, workout: workout, gym: gym) == nil)
        machine.gym = gym
        // A gym page's scan has no workout.
        let page = MachineRecognition.Scope(gymID: gym.id, workoutID: nil)
        #expect(MachineRecognition.usableMachine(machine.id, scope: page, workout: nil, gym: gym) === machine)
        gym.archived = true
        #expect(MachineRecognition.usableMachine(machine.id, scope: page, workout: nil, gym: gym) == nil)
    }
}
