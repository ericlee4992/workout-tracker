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
        let live = try MachineRecognition.candidates(at: gym, in: context)
        let liveRequest = MachineRecognition.Request.make(from: live)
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

        var rows: [String] = []
        var tally: [Rule: (right: Int, wrong: Int, unsure: Int)] = [:]
        var inChoices = 0, notSureCount = 0, sentCount = 0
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
                guard saved.gym == config.gym else { throw MeasureError(description: "rescore: \(photo.file) was asked at \(saved.gym)") }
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
                              request: liveRequest, candidates: live, photoSHA256: hash, gym: config.gym)
                let encoder = JSONEncoder(); encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
                try encoder.encode(saved).write(to: savedURL)
            }
            sentCount = max(sentCount, saved.request.machines.count)
            if saved.request.machines.isEmpty { problems.append("\(photo.file): no machines were sent") }
            if saved.answer.machineNumber == nil { problems.append("\(photo.file): the reply has no match fields (the server before 06?)") }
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
            var cells: [String] = []
            for rule in Rule.allCases {
                let outcome = Self.outcome(rule, saved: saved, generic: generic, makers: makers)
                var t = tally[rule] ?? (0, 0, 0)
                let name = { (id: UUID) in saved.candidates.first { $0.machineID == id }?.name ?? "?" }
                switch outcome {
                case .sure(let id) where id == expected: t.right += 1; cells.append("right")
                case .sure(let id): t.wrong += 1; cells.append("**WRONG** (\(name(id)))")
                case .choices(let ids):
                    t.unsure += 1
                    cells.append("unsure (choices: \(ids.map(name).joined(separator: ", ")))")
                    if rule == .strict { notSureCount += 1; if let expected, ids.contains(expected) { inChoices += 1 } }
                case .new:
                    if expected == nil { t.right += 1; cells.append("new (right)") } else { t.unsure += 1; cells.append("unsure (new)") }
                    if rule == .strict, expected != nil { notSureCount += 1 }
                }
                tally[rule] = t
            }
            rows.append("| \(photo.file) | \(photo.machine ?? "— new —") | \(cells.joined(separator: " | ")) | \(saved.lines.joined(separator: " / ")) |")
        }
        var report = ["# Machine recognition measurement (D104)", ""]
        if !problems.isEmpty {
            report += ["**INVALID RUN — not eligible for turning recognition on:**", ""] + problems.map { "- \($0)" } + [""]
        }
        report += ["Gym: \(config.gym), \(sentCount) machines sent; \(config.photos.count) photos. Generated by `MachineRecognitionMeasurement`.", "",
                   "| Rule | Right | **Wrong** (sure, incorrect) | Unsure (choices, or new for a machine it has) |", "|---|---|---|---|"]
        for rule in Rule.allCases {
            let t = tally[rule] ?? (0, 0, 0)
            report.append("| \(rule.rawValue) | \(t.right) | \(t.wrong) | \(t.unsure) |")
        }
        report += ["", "Strict, not sure on a machine it has: the right one was among the choices \(inChoices) of \(notSureCount) times.", "",
                   "| Photo | Expected | " + Rule.allCases.map(\.rawValue).joined(separator: " | ") + " | The phone read |",
                   "|---|---|" + Rule.allCases.map { _ in "---|" }.joined() + "---|"] + rows
        try report.joined(separator: "\n").write(to: folder.appending(path: "report.md"), atomically: true, encoding: .utf8)
        #expect(problems.isEmpty, "INVALID RUN: \(problems.joined(separator: "; "))")
    }

    /// One saved reply scored by `rule`, against the request and candidates it was asked with.
    static func outcome(_ rule: Rule, saved: Saved, generic: Set<String>, makers: [Set<String>]) -> MachineRecognition.Outcome {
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

/// The measurement scores a reply against the request it answered, never against today's numbering (codex-review-06 #9).
@MainActor
struct MachineRecognitionMeasurementScoringTests {
    @Test func aSavedReplyIsScoredByItsOwnNumbering() throws {
        let nitro = MachineRecognition.Candidate(machineID: UUID(), name: "Nautilus Nitro", exerciseIDs: [UUID()])
        let axiom = MachineRecognition.Candidate(machineID: UUID(), name: "Life Fitness Axiom", exerciseIDs: [UUID()])
        let request = MachineRecognition.Request.make(from: [nitro, axiom])
        let answer = EquipmentIdentification(identity: "generic", label: "x", manufacturer: "", modelName: "", visibleText: "",
                                             exerciseIDs: nitro.exerciseIDs, machineNumber: 1, matchCertainty: "certain",
                                             alternativeNumbers: [])
        let saved = MachineRecognitionMeasurement.Saved(answer: answer, lines: ["NAUTILUS NITRO"], fromCamera: true,
                                                        request: request, candidates: [nitro, axiom],
                                                        photoSHA256: "x", gym: "G")
        let data = try JSONEncoder().encode(saved)
        let back = try JSONDecoder().decode(MachineRecognitionMeasurement.Saved.self, from: data)
        #expect(back.request.machineIDs == request.machineIDs)
        // Number 1 is Nitro in this request, whatever order the gym lists machines in today.
        #expect(MachineRecognitionMeasurement.outcome(.aiOnly, saved: back, generic: [], makers: []) == .sure(nitro.machineID))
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
