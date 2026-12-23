import Foundation

/// Machine updates 06 (D104): what a scan does with a machine the gym already has.
enum ScanMatching: Equatable {
    /// Always a new machine, as before 06: New Machine's own scan from a gym's page, a template, Ask AI or the
    /// Equipment sheet.
    case off
    /// A workout's Scan Machine (beside Add Exercise, on Add Exercise → Machines, and in the New Machine opened there:
    /// D106): a sure match is logged.
    case log(Workout)
    /// A gym's page and Ask AI's equipment step: a match is shown ("Already at <gym>"), never added twice.
    case find

    var workout: Workout? {
        if case .log(let workout) = self { return workout }
        return nil
    }
}


/// The line above the machine list when a workout's scan could not help (D104, with Fable).
enum ScanFallbackLine {
    static let signedOut = "Sign in to scan machines. Pick yours below."
    static let offline = "Couldn’t reach the server, so nothing was scanned. Pick the machine below."
    static let limit = "You’ve used today’s scans. Pick the machine below."
    static let failed = "The scan didn’t work. Pick the machine below."

    /// The failures that go straight to the list (no point retaking): offline and today's limit. Others stay on the
    /// error step, whose way out says `failed`.
    static func direct(for error: Error) -> String? {
        switch error as? AIServerError {
        case .offline: offline
        case .limit, .attempts: limit
        default: nil
        }
    }
}

/// UI-test answers for D104, as raw JSON the way the server sends it, so decoding, validation and the decision all
/// run. `-uiTestTerraMatch <machine name>`: certain on that machine, its first exercise proposed;
/// `-uiTestTerraMatchLikely <name>`: likely, the gym's first other machine as the alternative; `-uiTestTerraMatchNone`:
/// none of them; `-uiTestTerraNoMatchFields`: no match fields at all (the server as deployed before 06). The photo's
/// text the phone "reads" is the named machine's maker and model (what its plate would say), or nothing with
/// `-uiTestTerraReadNothing`. `-uiTestTerraMaker <maker>`: the AI also reads that maker on it.
enum ScanMatchFixture {
    private static var arguments: [String] { ProcessInfo.processInfo.arguments }

    private static func value(after flag: String) -> String? {
        guard let index = arguments.firstIndex(of: flag), arguments.indices.contains(index + 1) else { return nil }
        return arguments[index + 1]
    }

    private static var target: String? { value(after: "-uiTestTerraMatch") ?? value(after: "-uiTestTerraMatchLikely") }

    static func readLines(candidates: [MachineRecognition.Candidate]) -> [String] {
        guard !arguments.contains("-uiTestTerraReadNothing"), let target,
              let machine = candidates.first(where: { $0.name == target }) else { return [] }
        let printed = [machine.maker, machine.model].filter { !$0.isEmpty }
        return printed.isEmpty ? [machine.name] : printed
    }

    /// `fallbackExercise`: what the AI proposes when no machine is named (the new-machine page then has an exercise).
    static func reply(request: MachineRecognition.Request, candidates: [MachineRecognition.Candidate],
                      fallbackExercise: UUID? = nil) -> Data? {
        let none = arguments.contains("-uiTestTerraMatchNone")
        let bare = arguments.contains("-uiTestTerraNoMatchFields")
        guard none || bare || target != nil else { return nil }
        let machine = target.flatMap { name in candidates.first { $0.name == name } }
        let number = machine.flatMap { m in request.machineIDs.first { $0.value == m.machineID }?.key } ?? 0
        var json: [String: Any] = [
            "identity": "generic", "label": "Machine", "manufacturer": "", "modelName": "", "visibleText": "",
            "exerciseIDs": machine.map { Array($0.exerciseIDs.prefix(1)).map(\.uuidString) }
                ?? fallbackExercise.map { [$0.uuidString] } ?? [],
            "equipmentType": machine?.category.isEmpty == false ? machine!.category : "unknown"]
        if let maker = value(after: "-uiTestTerraMaker") {
            json["identity"] = "specific"
            json["manufacturer"] = maker
            json["visibleText"] = maker
        }
        if !bare {
            let likely = value(after: "-uiTestTerraMatchLikely") != nil
            let other = request.machineIDs.keys.sorted().first { $0 != number }
            json["machineNumber"] = none ? 0 : number
            json["matchCertainty"] = none ? "none" : (likely ? "likely" : "certain")
            json["alternativeNumbers"] = likely ? (other.map { [$0] } ?? []) : []
        }
        return try? JSONSerialization.data(withJSONObject: json)
    }
}

/// New Machine opened from a workout's Add Exercise → Machines (D106): its scan recognises the gym's machines as the
/// workout's Scan Machine does. Each closure is called before the scan closes; New Machine then closes too.
struct WorkoutMachineScan {
    var workout: Workout
    /// The scan logged an entry: a machine the gym has (with the card's note when it logged by itself), or a new one.
    var onLogged: (ExerciseEntry, ScanMatchNote?) -> Void
    /// The machine is already on a card in this workout.
    var onRevealEntry: (ExerciseEntry) -> Void
    /// "All machines at <gym>": the gym's whole list, whatever search opened New Machine.
    var onAllMachines: () -> Void
}

/// One opening of Scan Machine from a workout; `resume` after Not this one on a card.
struct ScanLaunch: Identifiable {
    let id = UUID()
    var resume: ScanMatchNote?
}

/// One opening of a workout's Add Exercise; `notice` is the line above its machines when a scan sent the user there.
struct AddExerciseLaunch: Identifiable {
    let id = UUID()
    var notice: String?
}
