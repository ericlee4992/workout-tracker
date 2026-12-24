import CryptoKit
import Foundation
import SwiftData
import Testing
import UIKit
@testable import WorkoutTracker

/// Machine updates 06 (D104): the measuring tool for "sure". Skipped unless `MEASURE_DIR` is set (pass it as
/// `TEST_RUNNER_MEASURE_DIR=<folder>` to xcodebuild). Steps: `work-record/machine-updates/measure-06.md`.
///
/// The folder (never the repository — it holds the user's photos and a copy of their data) has `measure.json`:
/// `{ "server": "http://127.0.0.1:8787", "token": "<session token>", "store": "<copy of the app's default.store>",
///    "gym": "<gym name>", "photos": [{ "file": "a.jpg", "machine": "<name as listed>" | null, "machineID": "<uuid>"? }] }`
/// (`machine` null: a machine the gym does not have; `machineID` when two machines share a name). Each photo goes the
/// app's way — re-encoded by `EquipmentPhoto.jpeg`, read by `PhotoText`, sent with the gym's list built by
/// `MachineRecognition.candidates` — and each reply is saved in `replies/` WITH the request it answers (its number → machine
/// map and the candidates as sent), the photo's hash and the gym, so `"rescore": true` scores them again offline: it never
/// sends anything, and refuses a missing reply, a changed photo or another gym (codex-review-06 #8, #9). A run that never
/// exercised matching (no known or no new photo, no machines sent, a reply without match fields) is reported INVALID and
/// fails (#10). No accuracy is claimed from anything but these photos.
@MainActor
struct MachineRecognitionMeasurement {
    struct Config: Decodable {
        var server: String?
        var token: String?
        var store: String
        var gym: String
        var photos: [Photo]
        var rescore: Bool?
        struct Photo: Decodable { var file: String; var machine: String?; var machineID: UUID? }
    }

    /// One reply as saved, with everything needed to score it again exactly.
    struct Saved: Codable {
        var answer: EquipmentIdentification
        var lines: [String]
        var fromCamera: Bool
        var request: MachineRecognition.Request
        var candidates: [MachineRecognition.Candidate]
        var photoSHA256: String
        var gym: String
        /// The gym's id and the words the rule used then: a rescore scores exactly what was decided, whatever the store
        /// holds now (codex-review-06b #4).
        var gymID: UUID
        var genericWords: Set<String>
        var makers: [Set<String>]
    }

    /// One scored photo, for the report.
    struct Scored {
        var file: String
        /// Nil: a machine the gym does not have.
        var expected: UUID?
        var saved: Saved
    }

    enum Rule: String, CaseIterable {
        /// D104 as built.
        case strict = "Strict (as built)"
        /// The AI's word alone: certain, one machine, no alternatives.
        case aiOnly = "AI alone (certain)"
        /// Strict, but the AI's visibleText instead of the phone's own reading.
        case aiText = "Strict with the AI's text"
    }

    struct MeasureError: Error, CustomStringConvertible { var description: String }

    @Test func measure() async throws {
        guard let dir = ProcessInfo.processInfo.environment["MEASURE_DIR"], !dir.isEmpty else { return }
        let folder = URL(fileURLWithPath: dir)
        let config = try JSONDecoder().decode(Config.self, from: Data(contentsOf: folder.appending(path: "measure.json")))
        let rescore = config.rescore == true

        // A copy of the copy: opening an older store migrates it, and the user's file is never touched. Removed however
        // the run ends (codex-review-06 #8).
        let scratch = FileManager.default.temporaryDirectory.appending(path: "measure-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: scratch, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: scratch) }
        let source = URL(fileURLWithPath: config.store, relativeTo: folder)
        for suffix in ["", "-wal", "-shm"] {
            let from = URL(fileURLWithPath: source.path + suffix)
            if FileManager.default.fileExists(atPath: from.path) {
                try FileManager.default.copyItem(at: from, to: scratch.appending(path: "default.store" + suffix))
            }
        }
        let schema = WorkoutTrackerStore.schema
        let container = try ModelContainer(for: schema, configurations: [
            ModelConfiguration(schema: schema, url: scratch.appending(path: "default.store"))])
        let context = ModelContext(container)
        let gyms = try context.fetch(FetchDescriptor<Gym>()).filter { $0.name == config.gym && !$0.archived }
        guard gyms.count == 1, let gym = gyms.first else { throw MeasureError(description: "exactly one active gym named \(config.gym)") }
        // The app's own builder, so what is measured is what the app sends (gym logging 01, codex-review-01b #6).
        let (live, liveRequest) = try MachineRecognition.request(at: gym, in: context)
        let generic = try MachineRecognition.genericWords(in: context)
        let makers = try MachineRecognition.makers(in: context, genericWords: generic)
        // As the app sends them: seeded exercises, by name (its @Query order).
        let exercises = try context.fetch(FetchDescriptor<Exercise>(sortBy: [SortDescriptor(\.name)])).filter(\.isSeeded)
        let allowed = Set(exercises.map(\.id))
        let replies = folder.appending(path: "replies")
        try FileManager.default.createDirectory(at: replies, withIntermediateDirectories: true)

        var problems: [String] = []
        if !config.photos.contains(where: { $0.machine != nil || $0.machineID != nil }) { problems.append("no photo of a machine the gym has") }
        if !config.photos.contains(where: { $0.machine == nil && $0.machineID == nil }) { problems.append("no photo of a machine it does not have") }

        var scored: [Scored] = []
        for photo in config.photos {
            let photoURL = folder.appending(path: photo.file)
            let photoData = try Data(contentsOf: photoURL)
            let hash = SHA256.hash(data: photoData).map { String(format: "%02x", $0) }.joined()
            let savedURL = replies.appending(path: photo.file + ".json")
            let saved: Saved
            if rescore {
                // Offline only: a missing reply is an error, never a new request.
                guard let data = try? Data(contentsOf: savedURL) else {
                    throw MeasureError(description: "rescore: no saved reply for \(photo.file) (replies/\(photo.file).json)")
                }
                saved = try JSONDecoder().decode(Saved.self, from: data)
                guard saved.photoSHA256 == hash else { throw MeasureError(description: "rescore: \(photo.file) changed since its reply") }
                guard saved.gym == config.gym, saved.gymID == gym.id else {
                    throw MeasureError(description: "rescore: \(photo.file) was asked at another gym (\(saved.gym))")
                }
            } else {
                guard let image = UIImage(data: photoData), let jpeg = EquipmentPhoto.jpeg(image) else {
                    throw MeasureError(description: "\(photo.file) is not an image")
                }
                guard let server = config.server, let baseURL = URL(string: server), let token = config.token else {
                    throw MeasureError(description: "measure.json needs server and token (or rescore: true)")
                }
                let client = AIServerClient(baseURL: baseURL, token: token, onUnauthorized: { _ in })
                let body = AIServerClient.scanBody(
                    exercises: exercises.map { (id: $0.id, name: $0.name, loadType: $0.loadType.rawValue) },
                    jpeg: jpeg, machines: liveRequest.json)
                let data = try await client.complete(.scanMachine, json: body)
                let answer = try JSONDecoder().decode(EquipmentIdentification.self, from: data).validated(allowed: allowed)
                saved = Saved(answer: answer, lines: await PhotoText.lines(in: jpeg), fromCamera: true,
                              request: liveRequest, candidates: live, photoSHA256: hash, gym: config.gym,
                              gymID: gym.id, genericWords: generic, makers: makers)
                let encoder = JSONEncoder(); encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
                try encoder.encode(saved).write(to: savedURL)
            }
            // The expected machine, in the candidates the reply was scored against.
            let expected: UUID?
            if let id = photo.machineID {
                guard saved.candidates.contains(where: { $0.machineID == id }) else { throw MeasureError(description: "\(photo.file): no machine \(id)") }
                expected = id
            } else if let name = photo.machine {
                let named = saved.candidates.filter { $0.name == name }
                guard named.count == 1 else {
                    throw MeasureError(description: "\(photo.file): \(named.count) machines named \(name) — give machineID")
                }
                expected = named[0].machineID
            } else {
                expected = nil
            }
            scored.append(Scored(file: photo.file, expected: expected, saved: saved))
        }
        let (report, invalid) = Self.report(gym: config.gym, scored: scored, problems: problems)
        problems = invalid
        try report.write(to: folder.appending(path: "report.md"), atomically: true, encoding: .utf8)
        #expect(problems.isEmpty, "INVALID RUN: \(problems.joined(separator: "; "))")
    }

    /// The report, and every reason the run is not eligible (the given ones plus those its replies show). Only photos of a
    /// machine the gym has count in "the right one was among the choices" (codex-review-06b #7).
    static func report(gym: String, scored: [Scored], problems given: [String]) -> (String, [String]) {
        var problems = given
        var rows: [String] = []
        var tally: [Rule: (right: Int, wrong: Int, unsure: Int)] = [:]
        var inChoices = 0, knownNotSure = 0, sent = 0
        for item in scored {
            let saved = item.saved
            sent = max(sent, saved.request.machines.count)
            if saved.request.machines.isEmpty { problems.append("\(item.file): no machines were sent") }
            if saved.answer.machineNumber == nil { problems.append("\(item.file): the reply has no match fields (the server before 06?)") }
            let name = { (id: UUID) in saved.candidates.first { $0.machineID == id }?.name ?? "?" }
            let label = { (id: UUID) in "\(name(id)) (\(id.uuidString.prefix(8)))" }
            var cells: [String] = []
            for rule in Rule.allCases {
                var t = tally[rule] ?? (0, 0, 0)
                switch outcome(rule, saved: saved) {
                case .sure(let id) where id == item.expected: t.right += 1; cells.append("right")
                case .sure(let id): t.wrong += 1; cells.append("**WRONG** (\(label(id)))")
                case .choices(let ids):
                    t.unsure += 1
                    cells.append("unsure (choices: \(ids.map(label).joined(separator: ", ")))")
                    if rule == .strict, let expected = item.expected {
                        knownNotSure += 1
                        if ids.contains(expected) { inChoices += 1 }
                    }
                case .new:
                    if item.expected == nil { t.right += 1; cells.append("new (right)") } else { t.unsure += 1; cells.append("unsure (new)") }
                    if rule == .strict, item.expected != nil { knownNotSure += 1 }
                }
                tally[rule] = t
            }
            rows.append("| \(item.file) | \(item.expected.map(label) ?? "— new —") | \(cells.joined(separator: " | ")) | \(saved.lines.joined(separator: " / ")) |")
        }
        var lines = ["# Machine recognition measurement (D104)", ""]
        if !problems.isEmpty {
            lines += ["**INVALID RUN — not eligible for turning recognition on:**", ""] + problems.map { "- \($0)" } + [""]
        }
        lines += ["Gym: \(gym), \(sent) machines sent; \(scored.count) photos. Generated by `MachineRecognitionMeasurement`.", "",
                  "| Rule | Right | **Wrong** (sure, incorrect) | Unsure (choices, or new for a machine it has) |", "|---|---|---|---|"]
        for rule in Rule.allCases {
            let t = tally[rule] ?? (0, 0, 0)
            lines.append("| \(rule.rawValue) | \(t.right) | \(t.wrong) | \(t.unsure) |")
        }
        lines += ["", "Strict, not sure on a machine the gym has: the right one was among the choices \(inChoices) of \(knownNotSure) times.", "",
                  "| Photo | Expected | " + Rule.allCases.map(\.rawValue).joined(separator: " | ") + " | The phone read |",
                  "|---|---|" + Rule.allCases.map { _ in "---|" }.joined() + "---|"] + rows
        return (lines.joined(separator: "\n"), problems)
    }

    /// One saved reply scored by `rule`, against the request, candidates and words it was asked with.
    static func outcome(_ rule: Rule, saved: Saved) -> MachineRecognition.Outcome {
        let generic = saved.genericWords, makers = saved.makers
        switch rule {
        case .strict:
            return MachineRecognition.decide(saved.answer, request: saved.request, current: saved.candidates,
                                             readWords: PhotoText.words(saved.lines), fromCamera: saved.fromCamera,
                                             genericWords: generic, makers: makers)
        case .aiText:
            return MachineRecognition.decide(saved.answer, request: saved.request, current: saved.candidates,
                                             readWords: MachineRecognition.words(saved.answer.visibleText),
                                             fromCamera: saved.fromCamera, genericWords: generic, makers: makers)
        case .aiOnly:
            guard let reply = MachineRecognition.Reply.read(saved.answer, request: saved.request) else { return .new }
            if reply.certainty == .certain, reply.alternatives.isEmpty, let n = reply.machineNumber,
               let id = saved.request.machineIDs[n] { return .sure(id) }
            let ids = ([reply.machineNumber] + reply.alternatives.map(Optional.some)).compactMap { $0.flatMap { saved.request.machineIDs[$0] } }
            return ids.isEmpty ? .new : .choices(ids)
        }
    }
}

/// The measurement scores a reply against the request, candidates and words it was asked with, never today's
/// (codex-review-06 #9, 06b #4), and its report counts what it says (06b #7).
@MainActor
struct MachineRecognitionMeasurementScoringTests {
    typealias M = MachineRecognitionMeasurement
    let seated = UUID()

    func saved(_ number: Int, read: [String], candidates: [MachineRecognition.Candidate], generic: Set<String> = [],
               fields: Bool = true) -> M.Saved {
        let request = MachineRecognition.Request.make(from: candidates)
        let answer = EquipmentIdentification(identity: "generic", label: "x", manufacturer: "", modelName: "", visibleText: "",
                                             exerciseIDs: [seated], machineNumber: fields ? number : nil,
                                             matchCertainty: fields ? "certain" : nil, alternativeNumbers: fields ? [] : nil)
        return M.Saved(answer: answer, lines: read, fromCamera: true, request: request, candidates: candidates,
                       photoSHA256: "x", gym: "G", gymID: UUID(), genericWords: generic, makers: [])
    }

    @Test func aSavedReplyIsScoredByItsOwnNumberingAndWords() throws {
        let nitro = MachineRecognition.Candidate(machineID: UUID(), name: "Nautilus Nitro", exerciseIDs: [seated])
        let axiom = MachineRecognition.Candidate(machineID: UUID(), name: "Life Fitness Axiom", exerciseIDs: [seated])
        let original = saved(1, read: ["NAUTILUS NITRO"], candidates: [nitro, axiom])
        let back = try JSONDecoder().decode(M.Saved.self, from: JSONEncoder().encode(original))
        #expect(back.request.machineIDs == original.request.machineIDs)
        // Number 1 is Nitro in this request, whatever order the gym lists machines in today.
        #expect(M.outcome(.aiOnly, saved: back) == .sure(nitro.machineID))
        // Strict uses the words saved with it: a custom exercise added since ("Nautilus Nitro Press") changes nothing.
        #expect(M.outcome(.strict, saved: back) == .sure(nitro.machineID))
        var widened = back
        widened.genericWords = MachineRecognition.genericWords(exerciseNames: ["Nautilus Nitro Press"])
        #expect(M.outcome(.strict, saved: widened) != .sure(nitro.machineID), "only if the saved words themselves differ")
    }

    @Test func theReportCountsKnownChoicesAndNamesTheExpectedMachine() {
        let nitro = MachineRecognition.Candidate(machineID: UUID(), name: "Nautilus Nitro", exerciseIDs: [seated])
        let twin = MachineRecognition.Candidate(machineID: UUID(), name: "Nautilus Nitro", exerciseIDs: [seated])
        // Known, not sure (two fit), the right one among the choices; and a new machine offered choices.
        let known = M.Scored(file: "a.jpg", expected: nitro.machineID,
                             saved: saved(1, read: ["NAUTILUS NITRO"], candidates: [nitro, twin]))
        let new = M.Scored(file: "b.jpg", expected: nil, saved: saved(1, read: ["NAUTILUS NITRO"], candidates: [nitro, twin]))
        let (report, problems) = M.report(gym: "G", scored: [known, new], problems: [])
        #expect(problems.isEmpty)
        #expect(report.contains("among the choices 1 of 1 times"), "only the known photo counts")
        #expect(report.contains("| a.jpg | Nautilus Nitro (\(nitro.machineID.uuidString.prefix(8))) |"), "expected by name and id")
        #expect(report.contains("| b.jpg | — new — |"))
        // A reply without match fields makes the run invalid.
        let old = M.Scored(file: "c.jpg", expected: nil, saved: saved(1, read: [], candidates: [nitro], fields: false))
        let (invalid, why) = M.report(gym: "G", scored: [known, old], problems: [])
        #expect(!why.isEmpty && invalid.contains("INVALID RUN"))
    }
}

/// The phone's own reading works on a real picture (the fixture camera's machine and its name plate).
struct PhotoTextTests {
    @Test func readsTheNamePlate() async throws {
        let jpeg = try #require(EquipmentPhoto.jpeg(ScanFixture.scene))
        let words = PhotoText.words(await PhotoText.lines(in: jpeg))
        #expect(words.isSuperset(of: ["life", "fitness", "insignia"]), "read: \(words.sorted())")
    }

    @Test func aPictureWithNoTextReadsNothing() async throws {
        let blank = UIGraphicsImageRenderer(size: CGSize(width: 200, height: 200)).image { context in
            UIColor.gray.setFill(); context.fill(CGRect(x: 0, y: 0, width: 200, height: 200))
        }
        #expect(await PhotoText.lines(in: try #require(EquipmentPhoto.jpeg(blank))).isEmpty)
        #expect(await PhotoText.lines(in: Data([1, 2, 3])).isEmpty, "not an image: nothing, never a crash")
    }
}
