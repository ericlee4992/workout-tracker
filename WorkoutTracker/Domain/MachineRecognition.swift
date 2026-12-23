import Foundation

/// Machine updates 06 (D104): a scan asks whether the photo is one of the gym's machines, and the app decides on its own
/// evidence whether to log it straight away.
///
/// A wrong "sure" puts sets in another machine's history (D1, D23), so "sure" needs BOTH the AI's answer and the app's
/// own check, and anything less is a choice the user makes:
/// - the AI names exactly one listed machine, says it is certain, and offers no alternative;
/// - that machine is still at this gym and not deleted (judged on the machines as they are now, not as they were sent);
/// - the photo came from the camera (a library photo may be old, or from another gym);
/// - the text THE PHONE ITSELF reads in the photo (`PhotoText`, Vision — never the AI's text fields, which saw the list
///   and could echo it) contains every identifying word of that machine and of no other active machine at the gym, and
///   no other machine's identifying words include all of its own (a maker read fits every machine of that maker) — two
///   machines that fit equally are never sure, and a proposed exercise never breaks that tie;
/// - nothing read points at another machine (an identifying word of another machine only, or a maker the AI read that
///   is not the machine's catalog maker);
/// - every exercise the AI proposes is offered on that machine, and it proposes at least one (a new machine of a maker
///   already at the gym would otherwise pass on the maker alone; a machine with no exercises of its own is never sure).
///
/// A reply without match fields (the server as deployed before this ticket) is `.new`: every scan behaves as before.
enum MachineRecognition {
    /// On since gym logging 01 (D106; D104 built it off). The one switch: off, no machine list is sent, nothing is logged
    /// by itself and the workout's Scan buttons are gone — every scan is as before machine updates 06. The privacy page
    /// (`server/src/pages.ts`) says the list is sent, so a build with this on must not go out before that page is live.
    static let isOn = true

    /// At most this many machines go with a scan (the server takes 200); a gym with more sends the first ones.
    static let maxMachines = 150
    /// At most this many exercise names per machine (the server takes 12).
    static let maxExercisesPerMachine = 12
    static let maxNameLength = 100
    static let maxModelLength = 150
    /// At most this many machines in the choice list.
    static let maxChoices = 3

    /// One machine as the decision sees it: what identifies it and what it offers.
    struct Candidate: Equatable, Codable {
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
    struct SentMachine: Equatable, Codable {
        var number: Int
        var name: String
        var model: String
        var category: String
        var exercises: [String]
    }

    /// The machines sent with one scan, and which machine each number stands for. The numbers are this request's
    /// own: an answer is read only against the request it came from.
    struct Request: Equatable, Codable {
        var machines: [SentMachine]
        var machineIDs: [Int: UUID]
        /// Ids two or more machines shared when it was sent: never sure and never a choice, whatever happens to either
        /// row meanwhile (codex-review-06b #3). They are not sent.
        var ambiguousIDs: Set<UUID> = []

        static let empty = Request(machines: [], machineIDs: [:])

        /// The gym's machines, cleaned to the server's limits (a field it would refuse would fail the whole scan):
        /// one line each, capped; a machine with no name left is not sent. Order kept. `sharedIDs`: ids another row of
        /// the store has too (`MachineRecognition.sharedIDs`), as ambiguous as two in the list.
        static func make(from candidates: [Candidate], sharedIDs: Set<UUID> = []) -> Request {
            var machines: [SentMachine] = []
            var ids: [Int: UUID] = [:]
            let counts = Dictionary(candidates.map { ($0.machineID, 1) }, uniquingKeysWith: +)
            let ambiguous = Set(counts.filter { $0.value > 1 }.keys).union(sharedIDs)
            for candidate in candidates where !ambiguous.contains(candidate.machineID) {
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
            return Request(machines: machines, machineIDs: ids, ambiguousIDs: ambiguous)
        }

        /// The JSON the server takes (`machines` in the scan body).
        var json: [[String: Any]] {
            machines.map { ["number": $0.number, "name": $0.name, "model": $0.model, "category": $0.category,
                            "exercises": $0.exercises] }
        }
    }

    enum Certainty: String { case certain, likely, none }

    /// The one failure a scan with the list is asked again without it for: the server refused the request's shape
    /// (400 `invalid_input`, before any attempt is spent). Anything else — another 4xx, a limit, a failure — is not a
    /// reason to send the photo twice (codex-review-06 #12).
    static func isShapeRejection(_ error: AIServerError) -> Bool { error == .rejected("invalid_input") }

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
            // Certain needs a clean "nothing else": any alternative the AI gave (valid or not), or none given at all,
            // is uncertainty — judged before the invalid ones are dropped (codex-review-06 #3).
            if certainty == .certain, answer.alternativeNumbers.map({ !$0.isEmpty }) ?? true { certainty = .likely }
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
    /// `readWords`: the words the phone read in the photo (`words(_:)` of `PhotoText`'s lines). `fromCamera`: false
    /// for a library photo.
    /// `makers`: the catalog's makers (`makerWords(_:)`) — one read in the photo that is not this machine's stops "sure".
    static func decide(_ answer: EquipmentIdentification, request: Request, current: [Candidate],
                       readWords read: Set<String>, fromCamera: Bool, genericWords: Set<String>,
                       makers: [Set<String>] = []) -> Outcome {
        guard let reply = Reply.read(answer, request: request) else { return .new }
        let byID = Dictionary(current.map { ($0.machineID, $0) }, uniquingKeysWith: { first, _ in first })
        // A number stands for the machine sent under it, if that machine is still here.
        func live(_ number: Int?) -> UUID? {
            guard let number, let id = request.machineIDs[number], byID[id] != nil else { return nil }
            return id
        }
        let fitting = current.filter { fits($0, read: read, genericWords: genericWords) }.map(\.machineID)

        // Two rows sharing one id — now, or when it was sent — are never one machine (codex-review-06 #11, 06b #3).
        let ambiguous = request.ambiguousIDs.union(
            current.filter { c in current.filter { $0.machineID == c.machineID }.count > 1 }.map(\.machineID))
        let unique = current.map(\.machineID).filter { !ambiguous.contains($0) }
        if fromCamera, reply.certainty == .certain, reply.alternatives.isEmpty, answer.identity != "uncertain",
           let pick = live(reply.machineNumber), unique.contains(pick), let machine = byID[pick],
           fitting.contains(pick), isOnlyFit(machine, fitting: fitting, current: current, genericWords: genericWords),
           !isContained(machine, in: current, genericWords: genericWords),
           !contradicts(machine, answer: answer, read: read, others: current, genericWords: genericWords,
                        makers: makers),
           !answer.exerciseIDs.isEmpty, Set(answer.exerciseIDs).isSubset(of: machine.exerciseIDs) {
            return .sure(pick)
        }
        var choices: [UUID] = []
        for id in [live(reply.machineNumber)] + reply.alternatives.map(live) + fitting.map(Optional.some) {
            guard let id, !choices.contains(id), !ambiguous.contains(id) else { continue }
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

    /// The read text fits `machine` and no other: any other machine it also fits is less specific — its identifying
    /// words a strict part of this one's ("Hammer Strength" beside a read "Hammer Strength Iso-Lateral Row"). Two
    /// machines with the same words, or different ones, both read, are never one machine.
    static func isOnlyFit(_ machine: Candidate, fitting: [UUID], current: [Candidate], genericWords: Set<String>) -> Bool {
        let own = identifyingWords(machine, genericWords: genericWords)
        return current.allSatisfy { other in
            guard other.machineID != machine.machineID, fitting.contains(other.machineID) else { return true }
            return identifyingWords(other, genericWords: genericWords).isStrictSubset(of: own)
        }
    }

    /// Another machine's identifying words include all of `machine`'s: what fits it fits that one too (a machine
    /// typed as just "Hammer Strength" beside a "Hammer Strength Iso-Lateral Row" — the maker read fits both).
    static func isContained(_ machine: Candidate, in current: [Candidate], genericWords: Set<String>) -> Bool {
        let own = identifyingWords(machine, genericWords: genericWords)
        return current.contains {
            $0.machineID != machine.machineID && own.isSubset(of: identifyingWords($0, genericWords: genericWords))
        }
    }

    /// Something read points away from `machine`: a word that identifies another machine at the gym and not this one,
    /// or a maker read that is not this machine's catalog maker.
    static func contradicts(_ machine: Candidate, answer: EquipmentIdentification, read: Set<String>,
                            others: [Candidate], genericWords: Set<String>, makers: [Set<String>] = []) -> Bool {
        let own = identifyingWords(machine, genericWords: genericWords)
        let elsewhere = others.filter { $0.machineID != machine.machineID }
            .reduce(into: Set<String>()) { $0.formUnion(identifyingWords($1, genericWords: genericWords)) }
        if !read.subtracting(own).isDisjoint(with: elsewhere) { return true }
        // Makers are compared on their own words, never thinned by exercise names: a custom exercise called "Matrix
        // Chest Press" must not hide the maker Matrix (codex-review-06b #2). The machine's words here are all of its
        // name's, maker's and model's.
        let all = words(candidate: machine)
        // A maker the AI read that is not this machine's — linked or typed (its maker is then in its name). The AI's
        // fields only ever stop a match, never make one (codex-review-06 #2).
        let readMaker = makerIdentity(answer.manufacturer)
        if !readMaker.isEmpty, !readMaker.isSubset(of: all) { return true }
        // A known maker the phone read in the photo that this machine's own words do not include.
        for maker in makers where !maker.isEmpty && maker.isSubset(of: read) && !maker.isSubset(of: all) {
            return true
        }
        return false
    }

    /// Every word of a machine's name, catalog maker and model.
    static func words(candidate: Candidate) -> Set<String> {
        words(candidate.name).union(words(candidate.maker)).union(words(candidate.model))
    }

    /// A maker's own words, minus the taglines many share ("Fitness", "Strength") and numbers.
    static func makerIdentity(_ maker: String) -> Set<String> {
        let taglines: Set<String> = ["fitness", "strength", "systems", "sports", "sport", "equipment", "inc", "co", "ltd",
                                     "the", "and", "of", "by", "usa", "international", "gym", "commercial"]
        return words(maker).filter { !taglines.contains($0) && !$0.allSatisfy(\.isNumber) && $0.count >= 2 }
    }

    /// The catalog's makers, one word set each ("Hammer Strength" → hammer).
    static func makerWords(_ manufacturers: [String], genericWords: Set<String> = []) -> [Set<String>] {
        Set(manufacturers).map(makerIdentity).filter { !$0.isEmpty }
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
        // A bare number never tells machines apart: the user's count ("Chest Press 2"), a weight stack's plates
        // ("50 100 150") or a series number printed on several (codex-review-06 #1). A code with letters and digits
        // ("mg921" from MG-921) does.
        if word.allSatisfy(\.isNumber) { return false }
        return word.count >= 2
    }

    /// Lowercased, accent-free whole words (letters and digits), as `EquipmentIdentification.normalized` reads them;
    /// a hyphenated word counts as its parts ("Iso-Lateral" → iso, lateral).
    static func words(_ text: String) -> Set<String> {
        var result = Set(EquipmentIdentification.normalized(text).split(separator: " ").map(String.init))
        // A model code written with a hyphen ("MG-921") also counts whole, letters and digits together.
        let folded = text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: Locale(identifier: "en_US_POSIX"))
        for chunk in folded.components(separatedBy: CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "-")).inverted)
        where chunk.contains("-") {
            let joined = chunk.filter { $0.isLetter || $0.isNumber }
            if joined.contains(where: \.isLetter), joined.contains(where: \.isNumber) { result.insert(joined) }
        }
        return result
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
