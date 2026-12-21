import Foundation

/// Machine updates 06 (D104): a scan asks whether the photo is one of the gym's machines, and the app decides on its own
/// evidence whether to log it straight away.
///
/// A wrong "sure" puts sets in another machine's history (D1, D23), so "sure" needs BOTH the AI's answer and the app's
/// own check, and anything less is a choice the user makes:
/// - the AI names exactly one listed machine, says it is certain, and offers no alternative;
/// - that machine is still at this gym and not deleted (judged on the machines as they are now, not as they were sent);
/// - the text READ IN THE PHOTO (`visibleText`, never the AI's manufacturer/model fields, which could echo the list it
///   was given) contains every identifying word of that machine and of no other active machine at the gym — two machines
///   that fit equally are never sure, and a proposed exercise never breaks that tie;
/// - nothing read points at another machine (an identifying word of another machine only, or a different maker than
///   the machine's catalog maker);
/// - one of the exercises the AI proposes is offered on that machine (a machine with no list of its own is never sure).
///
/// A reply without match fields (the server as deployed before this ticket) is `.new`: every scan behaves as before.
enum MachineRecognition {
    /// At most this many machines go with a scan (the server takes 200); a gym with more sends the first ones.
    static let maxMachines = 150
    /// At most this many exercise names per machine (the server takes 12).
    static let maxExercisesPerMachine = 12
    static let maxNameLength = 100
    static let maxModelLength = 150
    /// At most this many machines in the choice list.
    static let maxChoices = 3

    /// One machine as the decision sees it: what identifies it and what it offers.
    struct Candidate: Equatable {
        var machineID: UUID
        /// The machine's name (`label`; D96: the Model as typed or scanned).
        var name: String
        /// Its catalog model's maker and model name, "" when it has none.
        var maker: String = ""
        var model: String = ""
        /// `EquipmentCategory` raw value, "" when none.
        var category: String = ""
        /// The exercises a tap on it offers (D93), in that order.
        var exerciseIDs: [UUID] = []
        var exerciseNames: [String] = []
    }

    /// One machine as sent: its number (1-based, the order sent) and the cleaned fields.
    struct SentMachine: Equatable, Encodable {
        var number: Int
        var name: String
        var model: String
        var category: String
        var exercises: [String]
    }

    /// The machines sent with one scan, and which machine each number stands for. The numbers are this request's
    /// own: an answer is read only against the request it came from.
    struct Request: Equatable {
        var machines: [SentMachine]
        var machineIDs: [Int: UUID]

        static let empty = Request(machines: [], machineIDs: [:])

        /// The gym's machines, cleaned to the server's limits (a field it would refuse would fail the whole scan):
        /// one line each, capped; a machine with no name left is not sent. Order kept.
        static func make(from candidates: [Candidate]) -> Request {
            var machines: [SentMachine] = []
            var ids: [Int: UUID] = [:]
            for candidate in candidates {
                guard machines.count < MachineRecognition.maxMachines else { break }
                let name = cleaned(candidate.name, max: maxNameLength)
                guard !name.isEmpty else { continue }
                let catalog = cleaned([candidate.maker, candidate.model].filter { !$0.isEmpty }.joined(separator: " "),
                                      max: maxModelLength)
                let exercises = candidate.exerciseNames.map { cleaned($0, max: maxNameLength) }.filter { !$0.isEmpty }
                let number = machines.count + 1
                machines.append(SentMachine(number: number, name: name, model: catalog, category: candidate.category,
                                            exercises: Array(exercises.prefix(maxExercisesPerMachine))))
                ids[number] = candidate.machineID
            }
            return Request(machines: machines, machineIDs: ids)
        }

        /// The JSON the server takes (`machines` in the scan body).
        var json: [[String: Any]] {
            machines.map { ["number": $0.number, "name": $0.name, "model": $0.model, "category": $0.category,
                            "exercises": $0.exercises] }
        }
    }

    enum Certainty: String { case certain, likely, none }

    /// The AI's match fields, checked against the request (a bad field is no match, never an error: the scan then
    /// behaves as before).
    struct Reply: Equatable {
        var machineNumber: Int?
        var certainty: Certainty
        var alternatives: [Int]

        /// Nil when the reply has no match fields at all (a server before this ticket).
        static func read(_ answer: EquipmentIdentification, request: Request) -> Reply? {
            guard answer.machineNumber != nil || answer.matchCertainty != nil || answer.alternativeNumbers != nil
            else { return nil }
            let known = Set(request.machineIDs.keys)
            // 0 (none) and a number this request never sent are no machine.
            let number = answer.machineNumber.flatMap { known.contains($0) ? $0 : nil }
            var certainty = Certainty(rawValue: answer.matchCertainty ?? "") ?? .none
            var seen = Set<Int>()
            if let number { seen.insert(number) }
            let alternatives = (answer.alternativeNumbers ?? []).filter { known.contains($0) && seen.insert($0).inserted }
            if number == nil { certainty = .none }
            if certainty == .none, number != nil { certainty = .likely }  // named but "none": a choice at most
            return Reply(machineNumber: number, certainty: certainty, alternatives: Array(alternatives.prefix(maxChoices)))
        }
    }

    enum Outcome: Equatable {
        /// Log it (in a workout) or open it (a gym's page).
        case sure(UUID)
        /// The closest machines, most likely first (1…3), and It's new.
        case choices([UUID])
        /// Ticket 03's page, as before.
        case new
    }

    /// The decision. `current` is every active machine at the gym NOW (re-read when the reply arrives); `request` is
    /// what was sent. `genericWords` are words that never identify a machine (exercise names, categories, makers'
    /// taglines — `genericWords(exerciseNames:)`).
    static func decide(_ answer: EquipmentIdentification, request: Request, current: [Candidate],
                       genericWords: Set<String>) -> Outcome {
        guard let reply = Reply.read(answer, request: request) else { return .new }
        let byID = Dictionary(current.map { ($0.machineID, $0) }, uniquingKeysWith: { first, _ in first })
        // A number stands for the machine sent under it, if that machine is still here.
        func live(_ number: Int?) -> UUID? {
            guard let number, let id = request.machineIDs[number], byID[id] != nil else { return nil }
            return id
        }
        let read = words(answer.visibleText)
        let fitting = current.filter { fits($0, read: read, genericWords: genericWords) }.map(\.machineID)

        if reply.certainty == .certain, reply.alternatives.isEmpty, answer.identity != "uncertain",
           let pick = live(reply.machineNumber), let machine = byID[pick],
           fitting == [pick],
           !contradicts(machine, answer: answer, read: read, others: current, genericWords: genericWords),
           !Set(answer.exerciseIDs).isDisjoint(with: machine.exerciseIDs) {
            return .sure(pick)
        }
        var choices: [UUID] = []
        for id in [live(reply.machineNumber)] + reply.alternatives.map(live) + fitting.map(Optional.some) {
            guard let id, !choices.contains(id) else { continue }
            choices.append(id)
        }
        // Text alone (the AI named nothing) offers at most the machines it fits; nothing at all is a new machine.
        return choices.isEmpty ? .new : .choices(Array(choices.prefix(maxChoices)))
    }

    // MARK: Evidence

    /// The words that identify `candidate`: its name's, maker's and model's, without the generic ones. Empty when it
    /// has none (then it is never sure).
    static func identifyingWords(_ candidate: Candidate, genericWords: Set<String>) -> Set<String> {
        let all = words(candidate.name).union(words(candidate.maker)).union(words(candidate.model))
        return all.filter { isIdentifying($0, genericWords: genericWords) }
    }

    /// Every identifying word of the machine was read in the photo.
    static func fits(_ candidate: Candidate, read: Set<String>, genericWords: Set<String>) -> Bool {
        let own = identifyingWords(candidate, genericWords: genericWords)
        return !own.isEmpty && own.isSubset(of: read)
    }

    /// Something read points away from `machine`: a word that identifies another machine at the gym and not this one,
    /// or a maker read that is not this machine's catalog maker.
    static func contradicts(_ machine: Candidate, answer: EquipmentIdentification, read: Set<String>,
                            others: [Candidate], genericWords: Set<String>) -> Bool {
        let own = identifyingWords(machine, genericWords: genericWords)
        let elsewhere = others.filter { $0.machineID != machine.machineID }
            .reduce(into: Set<String>()) { $0.formUnion(identifyingWords($1, genericWords: genericWords)) }
        if !read.subtracting(own).isDisjoint(with: elsewhere) { return true }
        let readMaker = words(answer.manufacturer).filter { isIdentifying($0, genericWords: genericWords) }
        let catalogMaker = words(machine.maker)
        if !readMaker.isEmpty, !catalogMaker.isEmpty, readMaker != catalogMaker { return true }
        return false
    }

    /// Words that never tell one machine from another: every exercise name's words (a movement is not an identity,
    /// as `EquipmentIdentityResolution.isMovementOnlyName` says), the categories' and the usual decorations.
    static func genericWords(exerciseNames: [String]) -> Set<String> {
        var result = Set(exerciseNames.flatMap { words($0) })
        let decorations = """
            machine machines station series plate plates loaded selectorized selectorised pin stack cable cables \
            pulley pulleys rack smith bench bodyweight weight weights functional trainer multi use the and of with for \
            by a an on in to seated standing grip wide narrow left right new old dual adjustable gym fitness strength
            """
        result.formUnion(words(decorations))
        // "Fitness" and "Strength" are in many makers' names (Life Fitness, Hammer Strength): never enough alone, but
        // the other word of the maker still identifies it.
        return result
    }

    static func isIdentifying(_ word: String, genericWords: Set<String>) -> Bool {
        guard !genericWords.contains(word) else { return false }
        // A bare small number ("Chest Press 2", "Row 1") is the user's own count, not printed on the machine.
        if word.allSatisfy(\.isNumber) { return word.count >= 3 }
        return word.count >= 2
    }

    /// Lowercased, accent-free whole words (letters and digits), as `EquipmentIdentification.normalized` reads them;
    /// a hyphenated word counts as its parts ("Iso-Lateral" → iso, lateral).
    static func words(_ text: String) -> Set<String> {
        Set(EquipmentIdentification.normalized(text).split(separator: " ").map(String.init))
    }

    /// One line, no control characters, single spaces, at most `max` UTF-16 units (the server counts those).
    static func cleaned(_ value: String, max: Int) -> String {
        let scalars = value.unicodeScalars.map { scalar -> Character in
            CharacterSet.controlCharacters.contains(scalar) || CharacterSet.newlines.contains(scalar)
                || scalar == "\u{2028}" || scalar == "\u{2029}" ? " " : Character(scalar)
        }
        var text = String(scalars).split(whereSeparator: \.isWhitespace).joined(separator: " ")
        while text.utf16.count > max { text.removeLast() }
        return text.trimmingCharacters(in: .whitespaces)
    }
}
