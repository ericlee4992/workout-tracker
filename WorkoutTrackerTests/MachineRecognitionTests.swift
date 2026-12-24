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

    // MARK: Codex round 1 (codex-review-06)

    /// #1: a weight stack's number is not what tells two presses apart.
    @Test func aStackNumberNeverBreaksATie() {
        let plain = R.Candidate(machineID: a, name: "Nautilus Nitro", exerciseIDs: [seated])
        let numbered = R.Candidate(machineID: b, name: "Nautilus Nitro 100", exerciseIDs: [seated])
        for current in [[plain, numbered], [numbered, plain]] {
            let request = R.Request.make(from: current)
            let number = request.machineIDs.first { $0.value == b }!.key
            #expect(R.decide(answer(number, "certain", exercises: [seated]), request: request, current: current,
                             readWords: R.words("NAUTILUS NITRO Chest Press 50 100 150 200"), fromCamera: true,
                             genericWords: generic) != .sure(b))
        }
        // A machine named only by a number is never sure.
        let nine = [R.Candidate(machineID: c, name: "900", exerciseIDs: [seated])]
        #expect(R.decide(answer(1, "certain", exercises: [seated]), request: .make(from: nine), current: nine,
                         readWords: R.words("TECHNOGYM SELECTION 900"), fromCamera: true, genericWords: generic) != .sure(c))
        // A model code with letters and digits still tells machines apart.
        let codes = [R.Candidate(machineID: a, name: "MG-921 Pulldown", maker: "Matrix", exerciseIDs: [pulldown]),
                     R.Candidate(machineID: b, name: "MG-931 Pulldown", maker: "Matrix", exerciseIDs: [pulldown])]
        #expect(R.decide(answer(1, "certain", exercises: [pulldown]), request: .make(from: codes), current: codes,
                         readWords: R.words("MATRIX MG-921 LAT PULLDOWN"), fromCamera: true, genericWords: generic) == .sure(a))
    }

    /// #2: another maker read in the photo stops "sure", for a typed machine as for a linked one.
    @Test func anotherMakerReadStopsSure() {
        let makers = R.makerWords(["Nautilus", "Matrix", "Life Fitness"], genericWords: generic)
        let typed = [R.Candidate(machineID: a, name: "Nautilus Nitro", exerciseIDs: [seated])]
        let linked = [R.Candidate(machineID: a, name: "Nitro", maker: "Nautilus", model: "Nitro Chest Press", exerciseIDs: [seated])]
        for current in [typed, linked] {
            let request = R.Request.make(from: current)
            // Read by the phone: Matrix too.
            #expect(R.decide(answer(1, "certain", exercises: [seated]), request: request, current: current,
                             readWords: R.words("NAUTILUS NITRO MATRIX VERSA"), fromCamera: true, genericWords: generic,
                             makers: makers) == .choices([a]))
            // Read by the AI only: it can stop a match, never make one.
            #expect(R.decide(answer(1, "certain", exercises: [seated], maker: "Matrix"), request: request, current: current,
                             readWords: R.words("NAUTILUS NITRO"), fromCamera: true, genericWords: generic,
                             makers: makers) == .choices([a]))
            // Its own maker: still sure.
            #expect(R.decide(answer(1, "certain", exercises: [seated], maker: "Nautilus"), request: request, current: current,
                             readWords: R.words("NAUTILUS NITRO"), fromCamera: true, genericWords: generic,
                             makers: makers) == .sure(a))
        }
    }

    /// #3: "certain" with an alternative the request never sent, or with none given, is not sure.
    @Test func certainWithAnInvalidOrMissingAlternativeIsNotSure() {
        let one = [machines[2]]
        let request = R.Request.make(from: one)
        for alternatives in [[999], [1], nil] as [[Int]?] {
            let outcome = R.decide(answer(1, "certain", alternatives, exercises: [seated]), request: request, current: one,
                                   readWords: R.words("NAUTILUS NITRO"), fromCamera: true, genericWords: generic)
            #expect(outcome == .choices([c]), "alternatives \(String(describing: alternatives))")
        }
        #expect(R.Reply.read(answer(1, "certain", [999], exercises: []), request: request)?.certainty == .likely)
    }

    /// #11: two rows sharing one id are never "the" machine.
    @Test func twoRowsSharingAnIdAreNeverSure() {
        let first = R.Candidate(machineID: a, name: "Nautilus Nitro", exerciseIDs: [seated])
        let second = R.Candidate(machineID: a, name: "Life Fitness Insignia", exerciseIDs: [seated])
        for current in [[first, second], [second, first]] {
            let request = R.Request.make(from: current)
            #expect(R.decide(answer(1, "certain", exercises: [seated]), request: request, current: current,
                             readWords: R.words("NAUTILUS NITRO LIFE FITNESS INSIGNIA"), fromCamera: true,
                             genericWords: generic) != .sure(a))
        }
    }

    /// 06b #2: a custom exercise named after a maker never hides that maker.
    @Test func aMakerInAnExerciseNameStillStopsSure() {
        let withCustom = R.genericWords(exerciseNames: ["Seated Chest Press", "Matrix Chest Press", "Life Fitness Row",
                                                        "Hammer Strength Curl"])
        let makers = R.makerWords(["Nautilus", "Matrix", "Life Fitness", "Hammer Strength"])
        let typed = [R.Candidate(machineID: a, name: "Nautilus Nitro", exerciseIDs: [seated])]
        let linked = [R.Candidate(machineID: a, name: "Nitro", maker: "Nautilus", model: "Nitro Chest Press", exerciseIDs: [seated])]
        for current in [typed, linked] {
            let request = R.Request.make(from: current)
            for other in ["MATRIX VERSA", "LIFE FITNESS", "HAMMER STRENGTH"] {
                // Read by the phone.
                #expect(R.decide(answer(1, "certain", exercises: [seated]), request: request, current: current,
                                 readWords: R.words("NAUTILUS NITRO \(other)"), fromCamera: true, genericWords: withCustom,
                                 makers: makers) == .choices([a]), "\(other) read")
            }
            // Read by the AI only.
            #expect(R.decide(answer(1, "certain", exercises: [seated], maker: "Matrix"), request: request, current: current,
                             readWords: R.words("NAUTILUS NITRO"), fromCamera: true, genericWords: withCustom,
                             makers: makers) == .choices([a]))
        }
    }

    /// 06b #3: an id two machines shared when the scan was sent stays ambiguous after either row goes.
    @Test func anIdSharedWhenSentStaysAmbiguous() {
        let nautilus = R.Candidate(machineID: a, name: "Nautilus Nitro", exerciseIDs: [seated])
        let life = R.Candidate(machineID: a, name: "Life Fitness Insignia", exerciseIDs: [seated])
        let other = R.Candidate(machineID: c, name: "Technogym Selection", exerciseIDs: [seated])
        for (sent, survivor) in [([nautilus, life, other], life), ([life, nautilus, other], nautilus)] {
            let request = R.Request.make(from: sent)
            #expect(request.ambiguousIDs == [a] && request.machines.count == 1, "the shared id is not sent")
            for number in [0, 1, 2] {
                let outcome = R.decide(answer(number, "certain", exercises: [seated]), request: request,
                                       current: [survivor, other], readWords: R.words(survivor.name.uppercased()),
                                       fromCamera: true, genericWords: generic)
                #expect(outcome != .sure(a))
                if case .choices(let ids) = outcome { #expect(!ids.contains(a), "never a choice either") }
            }
        }
    }

    /// #12: only the server's shape refusal is asked again without the list.
    @Test func onlyAShapeRefusalIsRetriedWithoutTheList() {
        #expect(R.isShapeRejection(.rejected("invalid_input")))
        for other: AIServerError in [.rejected("status_403"), .rejected("not_found"), .rejected("malformed_json"), .busy,
                                     .invalid, .offline, .unavailable, .signedOut] {
            #expect(!R.isShapeRejection(other))
        }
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
        #expect(!R.isIdentifying("900", genericWords: []), "a bare number never identifies (codex-review-06 #1)")
        #expect(R.words("MG-921 Lat Pulldown").isSuperset(of: ["mg", "921", "mg921"]))
        #expect(R.isIdentifying("mg921", genericWords: []))
        #expect(!R.isIdentifying("press", genericWords: generic))
    }
}

/// The store side: the gym's machines as candidates, and the checks made again before anything is written.
@MainActor
struct MachineRecognitionStoreTests {
    private struct SaveFailed: Error {}

    /// A running workout at Iron Temple with one machine ("Nautilus Nitro", Seated Chest Press).
    private func running() throws -> (ModelContext, Gym, Workout, MachineInstance, Exercise) {
        let context = try makeContext()
        let gym = Gym(name: "Iron Temple")
        let press = Exercise(name: "Seated Chest Press", muscleGroup: "Chest")
        let machine = MachineInstance(label: "Nautilus Nitro", gym: gym)
        machine.recognizedExerciseIDs = [press.id]
        let workout = Workout(startedAt: .now)
        workout.gym = gym
        context.insert(gym); context.insert(press); context.insert(machine); context.insert(workout)
        try context.save()
        return (context, gym, workout, machine, press)
    }

    /// #4: It's new → Add and Log (and Try Again) logs only in the scan's workout, at its gym, on the machine as it is.
    @Test func itsNewLogsOnlyWhileTheScopeHolds() throws {
        let (context, gym, workout, machine, press) = try running()
        let created = MachineCreation.Created(machine: machine, exercises: [press])
        let scope = MachineRecognition.Scope(gym: gym, workout: workout)
        let other = Gym(name: "Harbor"); context.insert(other)
        try context.save()
        func attempt(_ scope: MachineRecognition.Scope = scope, gym target: Gym? = nil) -> ScanLogError? {
            do { try MachineRecognition.logNew(created, scope: scope, workout: workout, gym: target ?? gym, in: context); return nil }
            catch { return error as? ScanLogError }
        }
        // Another workout than the scan's.
        let elsewhere = Workout(startedAt: .now); elsewhere.gym = gym; context.insert(elsewhere)
        try context.save()
        #expect(attempt(.init(gym: gym, workout: elsewhere)) == .workoutChanged)
        // The workout moved to another gym.
        workout.gym = other
        #expect(attempt() == .workoutChanged); workout.gym = gym
        // Finished meanwhile.
        workout.finishedAt = .now
        #expect(attempt() == .workoutChanged); workout.finishedAt = nil
        // The machine deleted, or moved, before Try Again.
        machine.archived = true
        #expect(attempt() == .workoutChanged); machine.archived = false
        machine.gym = other
        #expect(attempt() == .workoutChanged); machine.gym = gym
        // Its first exercise gone.
        let row = Exercise(name: "Gone Row"); context.insert(row)
        try context.save()
        let gone = MachineCreation.Created(machine: machine, exercises: [row])
        context.delete(row)
        try context.save()
        #expect(throws: ScanLogError.exerciseGone) {
            try MachineRecognition.logNew(gone, scope: scope, workout: workout, gym: gym, in: context)
        }
        #expect(WorkoutSession.orderedEntries(of: workout).isEmpty, "nothing logged by any of these")
        // All holding: logged, on that machine, its first exercise.
        let (_, entry) = try MachineRecognition.logNew(created, scope: scope, workout: workout, gym: gym, in: context)
        #expect(entry.machine?.id == machine.id && entry.exercise?.id == press.id && entry.workout?.id == workout.id)
        #expect(MachineRecognition.workoutStillHolds(scope, workout: workout, gym: gym))
        workout.finishedAt = .now
        #expect(!MachineRecognition.workoutStillHolds(scope, workout: workout, gym: gym))
    }

    /// 06b #1, #5: a machine just saved in another context (as `MachineCreation` does) is logged at once — never "the
    /// workout changed" — on its own first exercise, the row a tap would use for that id.
    @Test func itsNewLogsAMachineSavedInAnotherContext() throws {
        let (context, gym, workout, _, press) = try running()
        _ = gym.activeMachines  // the screen has already loaded the gym's machines
        var draft = MachineDraft()
        draft.model = "Fresh Press"
        draft.exercises = [.init(name: "Seated Chest Press")]
        let created = try MachineCreation.create(draft, at: gym.id, in: context.container)
        let scope = MachineRecognition.Scope(gym: gym, workout: workout)
        let (machine, entry) = try MachineRecognition.logNew(created, scope: scope, workout: workout, gym: gym, in: context)
        #expect(machine.id == created.machineID && machine.label == "Fresh Press")
        #expect(entry.machine?.id == created.machineID && entry.exercise?.id == press.id)
    }

    private struct LogFailed: Error {}

    /// 01c #1: after a failed log, Try Again uses the machine already saved — once — and logs one entry.
    @Test func tryAgainLogsTheSavedMachineOnce() throws {
        let (context, gym, workout, _, press) = try running()
        let scope = MachineRecognition.Scope(gym: gym, workout: workout)
        var draft = MachineDraft()
        draft.model = "Fresh Press"
        draft.exercises = [.init(name: press.name)]
        var attempt = MachineAddAttempt()
        var creates = 0
        let create = { creates += 1; return try MachineCreation.create(draft, at: gym.id, in: context.container) }
        #expect(throws: LogFailed.self) { try attempt.run(create: create, then: { _ -> Void in throw LogFailed() }) }
        let (machine, entry) = try attempt.run(create: create, then: {
            try MachineRecognition.logNew($0, scope: scope, workout: workout, gym: gym, in: context) })
        #expect(creates == 1 && machine.label == "Fresh Press" && entry.exercise === press)
        #expect(try context.fetch(FetchDescriptor<MachineInstance>()).filter { $0.label == "Fresh Press" }.count == 1)
        #expect(WorkoutSession.orderedEntries(of: workout).count == 1)
    }

    /// 01c #1: between the save and Try Again the exercise's id comes to mean another exercise, or the machine is
    /// replaced by another with its id: nothing is logged, and the saved attempt is kept.
    @Test func tryAgainNeverLogsAnotherExerciseOrMachine() throws {
        let (context, gym, workout, _, _) = try running()
        let scope = MachineRecognition.Scope(gym: gym, workout: workout)
        let chosen = Exercise(name: "Chosen Press"), zeta = Exercise(name: "Zeta Pull", loadType: .assisted)
        zeta.id = chosen.id
        context.insert(chosen); context.insert(zeta)
        try context.save()
        var draft = MachineDraft()
        draft.model = "Fresh Press"
        draft.exercises = [.init(name: "Chosen Press")]
        var attempt = MachineAddAttempt()
        func run<T>(_ then: (MachineCreation.Created) throws -> T) throws -> T {
            try attempt.run(create: { try MachineCreation.create(draft, at: gym.id, in: context.container) }, then: then)
        }
        let log = { try MachineRecognition.logNew($0, scope: scope, workout: workout, gym: gym, in: context) }
        #expect(throws: LogFailed.self) { try run { _ in throw LogFailed() } }
        zeta.name = "Alternate Pull"
        try context.save()
        #expect(throws: ScanLogError.exerciseChanged) { try run(log) }
        #expect(throws: MachineCreationError.changed) { try run { try MachineCreation.resolve($0, in: context) } }
        // The name back: the saved machine is still the one used.
        zeta.name = "Zeta Pull"
        try context.save()
        let machine = try run { try MachineCreation.resolve($0, in: context).0 }
        let twin = MachineInstance(label: "Replacement", gym: gym)
        twin.id = machine.id
        twin.recognizedExerciseIDs = [chosen.id]
        context.insert(twin)
        context.delete(machine)
        try context.save()
        #expect(throws: ScanLogError.workoutChanged) { try run(log) }
        #expect(throws: MachineCreationError.changed) { try run { try MachineCreation.resolve($0, in: context) } }
        #expect(WorkoutSession.orderedEntries(of: workout).isEmpty && attempt.created != nil)
    }

    /// #5: a card opens only when exactly one live card is that machine with that exercise.
    @Test func onlyAnUnambiguousCardOpens() throws {
        let (context, _, workout, machine, press) = try running()
        let session = WorkoutSession(context: context)
        #expect(MachineRecognition.cardToOpen(in: [], machine: machine, exercise: press) == nil)
        let first = try session.addEntry(machine: machine, exercise: press, to: workout)
        #expect(MachineRecognition.cardToOpen(in: WorkoutSession.orderedEntries(of: workout), machine: machine,
                                            exercise: press) === first)
        _ = try session.addEntry(machine: machine, exercise: press, to: workout)
        #expect(MachineRecognition.cardToOpen(in: WorkoutSession.orderedEntries(of: workout), machine: machine,
                                            exercise: press) == nil, "two: which one would be a guess")
    }

    /// Gym logging 01 (codex-review-01 #1): a deleted machine sharing the id has a card; the scanned machine's own card is
    /// the only one that opens, and an id two rows share is never sure and never a choice.
    @Test func aDeletedTwinsCardNeverOpens() throws {
        let (context, gym, workout, old, press) = try running()
        let session = WorkoutSession(context: context)
        let oldCard = try session.addEntry(machine: old, exercise: press, to: workout)
        old.archived = true
        let live = MachineInstance(label: "Life Fitness", gym: gym)
        live.id = old.id
        live.recognizedExerciseIDs = [press.id]
        context.insert(live)
        try context.save()
        let entries = { WorkoutSession.orderedEntries(of: workout) }
        #expect(MachineRecognition.cardToOpen(in: entries(), machine: live, exercise: press) == nil)
        #expect(MachineRecognition.cardToOpen(in: entries(), machine: old, exercise: press) === oldCard)
        let own = try session.addEntry(machine: live, exercise: press, to: workout)
        #expect(MachineRecognition.cardToOpen(in: entries(), machine: live, exercise: press) === own)

        let candidates = try MachineRecognition.candidates(at: gym, in: context)
        #expect(candidates.map(\.name) == ["Life Fitness"], "the deleted one is not offered")
        let shared = try MachineRecognition.sharedIDs(among: candidates, in: context)
        #expect(shared == [live.id])
        let request = MachineRecognition.Request.make(from: candidates, sharedIDs: shared)
        #expect(request.machines.isEmpty && request.ambiguousIDs == [live.id])
        // Shared only since it was sent: the same reply that is sure alone is not sure then.
        var sent = MachineRecognition.Request.make(from: candidates)
        let answer = EquipmentIdentification(identity: "generic", label: "x", manufacturer: "", modelName: "", visibleText: "",
                                             exerciseIDs: [press.id], equipmentType: nil, machineNumber: 1,
                                             matchCertainty: "certain", alternativeNumbers: [])
        func decide() -> MachineRecognition.Outcome {
            MachineRecognition.decide(answer, request: sent, current: candidates,
                                      readWords: MachineRecognition.words("LIFE FITNESS"), fromCamera: true,
                                      genericWords: MachineRecognition.genericWords(exerciseNames: [press.name]))
        }
        #expect(decide() == .sure(live.id))
        sent.ambiguousIDs.formUnion(shared)
        #expect(decide() == .new)
    }

    /// Gym logging 01 (codex-review-01 #2): two gyms sharing an id are not one gym, at the check before the save, at a
    /// match and at the log — whichever was added first.
    @Test(arguments: [true, false]) func aSharedGymIDIsNotTheWorkoutsGym(twinFirst: Bool) throws {
        let context = try makeContext()
        let id = UUID()
        let gyms = ["Sample", "Neighbor"].map { name in let gym = Gym(name: name); gym.id = id; return gym }
        for gym in twinFirst ? gyms.reversed() : gyms { context.insert(gym); try context.save() }
        let (sample, neighbor) = (gyms[0], gyms[1])
        let press = Exercise(name: "Seated Chest Press")
        let machine = MachineInstance(label: "Panatta", gym: sample)
        machine.recognizedExerciseIDs = [press.id]
        let workout = Workout(startedAt: .now)
        workout.gym = neighbor
        context.insert(press); context.insert(machine); context.insert(workout)
        try context.save()
        let scope = MachineRecognition.Scope(gym: neighbor, workout: workout)
        #expect(!MachineRecognition.workoutStillHolds(scope, workout: workout, gym: sample))
        #expect(MachineRecognition.workoutStillHolds(scope, workout: workout, gym: neighbor))
        #expect(try MachineRecognition.usableMachine(machine.id, scope: scope, workout: workout, gym: sample) == nil)
        let stray = MachineCreation.Created(machine: machine, exercises: [press])
        for gym in gyms {
            #expect(throws: ScanLogError.workoutChanged) {
                try MachineRecognition.logNew(stray, scope: scope, workout: workout, gym: gym, in: context)
            }
        }
        #expect(WorkoutSession.orderedEntries(of: workout).isEmpty)
        // Saved for the workout's own gym: there, and logged; Try Again's second log finds the same machine.
        var draft = MachineDraft()
        draft.model = "Fresh Press"
        draft.exercises = [.init(name: press.name)]
        let created = try MachineCreation.create(draft, at: id, gymRow: neighbor.persistentModelID, in: context.container)
        let (saved, entry) = try MachineRecognition.logNew(created, scope: scope, workout: workout, gym: neighbor, in: context)
        #expect(saved.gym === neighbor && entry.machine === saved)
        // The workout and the sheet both moved to the twin since the scan was asked: not the gym it was asked at.
        workout.gym = sample
        #expect(!MachineRecognition.workoutStillHolds(scope, workout: workout, gym: sample))
        #expect(throws: ScanLogError.workoutChanged) {
            try MachineRecognition.logNew(stray, scope: scope, workout: workout, gym: sample, in: context)
        }
    }

    /// 01b #1: the machine a choice or a station's page stands for is replaced by another row with its id while it is
    /// open — or its id turns up at another gym: neither is picked, whatever the id says.
    @Test func aReplacedMachineIsNeverPicked() throws {
        let (context, gym, workout, machine, press) = try running()
        var scope = MachineRecognition.Scope(gym: gym, workout: workout)
        let page = MachineRecognition.Scope(gym: gym, workout: nil)
        #expect(try MachineRecognition.usableMachine(machine.id, scope: scope, workout: workout, gym: gym) === machine)
        let twin = MachineInstance(label: "Replacement", gym: gym)
        twin.id = machine.id
        twin.recognizedExerciseIDs = [press.id]
        context.insert(twin)
        machine.archived = true
        try context.save()
        let usable = { (scope: MachineRecognition.Scope, workout: Workout?) in
            try MachineRecognition.usableMachine(machine.id, scope: scope, workout: workout, gym: gym) }
        #expect(try usable(scope, workout) == nil && usable(page, nil) == nil, "swapped")
        scope.see(gym)
        #expect(try usable(scope, workout) == nil, "seeing the gym again never moves an id to another row")
        // The scanned row back, its id also at another gym: still no one machine.
        machine.archived = false
        let harbor = Gym(name: "Harbor"); context.insert(harbor)
        twin.gym = harbor
        try context.save()
        #expect(try usable(scope, workout) == nil)
        // Even with the scanned row gone, its twin alone is not it.
        twin.gym = gym
        context.delete(machine)
        try context.save()
        #expect(try MachineRecognition.usableMachine(twin.id, scope: scope, workout: workout, gym: gym) == nil)
        // A machine added while the scan was open is usable once seen.
        let added = MachineInstance(label: "Added", gym: gym); context.insert(added)
        try context.save()
        #expect(try MachineRecognition.usableMachine(added.id, scope: scope, workout: workout, gym: gym) == nil)
        scope.see(gym)
        #expect(try MachineRecognition.usableMachine(added.id, scope: scope, workout: workout, gym: gym) === added)
    }

    /// 01b #6: what is sent leaves out a machine whose id a deleted one, or one at another gym, also has.
    @Test(arguments: [true, false]) func theRequestLeavesOutSharedIDs(archived: Bool) throws {
        let (context, gym, _, machine, _) = try running()
        #expect(try MachineRecognition.request(at: gym, in: context).request.machines.count == 1)
        let harbor = Gym(name: "Harbor"); context.insert(harbor)
        let twin = MachineInstance(label: "Twin", archived: archived, gym: archived ? gym : harbor)
        twin.id = machine.id
        context.insert(twin)
        try context.save()
        let (candidates, request) = try MachineRecognition.request(at: gym, in: context)
        #expect(candidates.count == 1 && request.machines.isEmpty && request.ambiguousIDs == [machine.id])
    }

    /// 01b #3: another card with the same id, on the same machine, never shows or takes the scanned card's Not this one.
    @Test func aCardSharingTheIDNeverGetsTheNote() throws {
        let (context, gym, workout, machine, press) = try running()
        let session = WorkoutSession(context: context)
        let legs = Exercise(name: "Leg Press"); context.insert(legs)
        let scanned = try session.addEntry(machine: machine, exercise: press, to: workout)
        let other = try session.addEntry(machine: machine, exercise: legs, to: workout)
        other.id = scanned.id
        try context.save()
        let note = ScanMatchNote(entryRow: scanned.persistentModelID, workoutRow: workout.persistentModelID, machineID: machine.id,
                                 machineRow: machine.persistentModelID, machineName: machine.label,
                                 answer: EquipmentIdentification(identity: "generic", label: "", manufacturer: "", modelName: "",
                                                                 visibleText: "", exerciseIDs: []), request: .empty,
                                 scope: .init(gym: gym, workout: workout), readWords: [], fromCamera: true)
        var notes = ScanMatchNotes()
        notes.add(note)
        for order in [[scanned, other], [other, scanned]] {
            notes.prune(order, in: workout.persistentModelID)
            #expect(notes.note(for: scanned) == note)
            #expect(notes.note(for: other) == nil)
        }
        notes.remove(other.persistentModelID)
        #expect(notes.note(for: scanned) == note)
        notes.prune([other], in: workout.persistentModelID)
        #expect(notes.note(for: scanned) == nil, "its card gone, whatever shares the id")
    }

    /// #7: Not this one's delete changes nothing when its save fails, and other pending edits are saved first.
    @Test func notThisOnesDeleteIsExact() throws {
        let (context, _, workout, machine, press) = try running()
        let session = WorkoutSession(context: context)
        let entry = try session.addEntry(machine: machine, exercise: press, to: workout)
        workout.notes = "pending edit"
        var saves = 0
        #expect(throws: SaveFailed.self) {
            try session.deleteEntryExactly(entry, save: { ctx in
                saves += 1
                if saves == 2 { throw SaveFailed() }
                try ctx.save()
            })
        }
        #expect(entry.isLive && !entry.isDeleted, "the failed delete was undone")
        #expect(WorkoutSession.orderedEntries(of: workout).contains { $0.id == entry.id })
        #expect(workout.notes == "pending edit", "the other edit was saved first, not rolled back")
        let fresh = ModelContext(context.container)
        let wid = workout.id
        #expect(try fresh.fetch(FetchDescriptor<Workout>(predicate: #Predicate { $0.id == wid })).first?.notes == "pending edit")
        // A failure saving the other edits deletes nothing.
        #expect(throws: SaveFailed.self) {
            workout.notes = "another"
            try session.deleteEntryExactly(entry, save: { _ in throw SaveFailed() })
        }
        #expect(entry.isLive)
        try session.deleteEntryExactly(entry)
        #expect(WorkoutSession.orderedEntries(of: workout).isEmpty)
    }

    /// #6: a note goes for good once its card moves to another machine, freezes or goes, and with the workout.
    @Test func aScanNoteNeverComesBack() throws {
        let (context, gym, workout, machine, press) = try running()
        let session = WorkoutSession(context: context)
        let other = MachineInstance(label: "Other", gym: gym); other.recognizedExerciseIDs = [press.id]
        context.insert(other)
        let entry = try session.addEntry(machine: machine, exercise: press, to: workout)
        let note = ScanMatchNote(entryRow: entry.persistentModelID, workoutRow: workout.persistentModelID, machineID: machine.id,
                                 machineRow: machine.persistentModelID, machineName: machine.label,
                                 photoJPEG: Data([1]), answer: EquipmentIdentification(identity: "generic", label: "", manufacturer: "",
                                 modelName: "", visibleText: "", exerciseIDs: []), request: .empty,
                                 scope: .init(gym: gym, workout: workout), readWords: [], fromCamera: true)
        var notes = ScanMatchNotes()
        notes.add(note)
        #expect(notes.note(for: entry) == note)
        // A → B → A: gone for good.
        entry.machine = other
        notes.prune([entry], in: workout.persistentModelID)
        entry.machine = machine
        notes.prune([entry], in: workout.persistentModelID)
        #expect(notes.note(for: entry) == nil)
        // Frozen (D19), or the entry gone, or the workout over.
        notes.add(note)
        entry.snapshotCapturedAt = .now
        notes.prune([entry], in: workout.persistentModelID)
        entry.snapshotCapturedAt = nil
        #expect(notes.note(for: entry) == nil)
        notes.add(note)
        notes.prune([], in: workout.persistentModelID)
        #expect(notes.note(for: entry) == nil)
        notes.add(note)
        notes.clear(workout.persistentModelID)
        #expect(notes.note(for: entry) == nil)
        // 06b #6: another workout taking over the runtime drops them (photo and all); the same one keeps them.
        notes.add(note)
        notes.keepOnly(workout.persistentModelID)
        #expect(notes.note(for: entry) == note)
        // A workout sharing the id is another workout.
        let later = Workout(startedAt: .now); later.id = workout.id; context.insert(later)
        try context.save()
        notes.keepOnly(later.persistentModelID)
        notes.keepOnly(workout.persistentModelID)
        #expect(notes.note(for: entry) == nil)
    }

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
        let scope = MachineRecognition.Scope(gym: gym, workout: workout)
        #expect(try MachineRecognition.usableMachine(machine.id, scope: scope, workout: workout, gym: gym) === machine)
        #expect(try MachineRecognition.usableMachine(UUID(), scope: scope, workout: workout, gym: gym) == nil)
        // Another workout than the one asked in.
        let later = Workout(startedAt: .now); later.gym = gym; context.insert(later)
        #expect(try MachineRecognition.usableMachine(machine.id, scope: scope, workout: later, gym: gym) == nil)
        // The workout's gym changed.
        workout.gym = other
        #expect(try MachineRecognition.usableMachine(machine.id, scope: scope, workout: workout, gym: gym) == nil)
        workout.gym = gym
        // Finished meanwhile.
        workout.finishedAt = .now
        #expect(try MachineRecognition.usableMachine(machine.id, scope: scope, workout: workout, gym: gym) == nil)
        workout.finishedAt = nil
        // The machine deleted (archived) or moved.
        machine.archived = true
        #expect(try MachineRecognition.usableMachine(machine.id, scope: scope, workout: workout, gym: gym) == nil)
        machine.archived = false
        machine.gym = other
        #expect(try MachineRecognition.usableMachine(machine.id, scope: scope, workout: workout, gym: gym) == nil)
        machine.gym = gym
        // A gym page's scan has no workout.
        let page = MachineRecognition.Scope(gym: gym, workout: nil)
        #expect(try MachineRecognition.usableMachine(machine.id, scope: page, workout: nil, gym: gym) === machine)
        gym.archived = true
        #expect(try MachineRecognition.usableMachine(machine.id, scope: page, workout: nil, gym: gym) == nil)
    }
}
