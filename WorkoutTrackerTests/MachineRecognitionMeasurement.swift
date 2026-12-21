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
///    "gym": "<gym name>", "photos": [{ "file": "a.jpg", "machine": "<machine name as listed>" | null }] }`
/// (`machine` null: a machine the gym does not have). Each photo goes the app's way — re-encoded by
/// `EquipmentPhoto.jpeg`, read by `PhotoText`, sent with the gym's list built by `MachineRecognition.candidates` from the
/// store — and each raw reply is saved in `replies/`, so `"rescore": true` scores them again without asking anyone.
/// The report (`report.md`) gives right / wrong / unsure for the strict rule and two looser ones. No accuracy is claimed
/// from anything but these photos.
@MainActor
struct MachineRecognitionMeasurement {
    struct Config: Decodable {
        var server: String?
        var token: String?
        var store: String
        var gym: String
        var photos: [Photo]
        var rescore: Bool?
        struct Photo: Decodable { var file: String; var machine: String? }
    }

    /// One reply as saved: the AI's answer and what the phone read.
    struct Saved: Codable { var answer: EquipmentIdentification; var lines: [String]; var fromCamera: Bool }

    enum Rule: String, CaseIterable {
        /// D104 as built.
        case strict = "Strict (as built)"
        /// The AI's word alone: certain, one machine, no alternatives.
        case aiOnly = "AI alone (certain)"
        /// Strict, but the AI's visibleText instead of the phone's own reading.
        case aiText = "Strict with the AI's text"
    }

    @Test func measure() async throws {
        guard let dir = ProcessInfo.processInfo.environment["MEASURE_DIR"], !dir.isEmpty else { return }
        let folder = URL(fileURLWithPath: dir)
        let config = try JSONDecoder().decode(Config.self, from: Data(contentsOf: folder.appending(path: "measure.json")))

        // A copy of the copy: opening an older store migrates it, and the user's file is never touched.
        let scratch = FileManager.default.temporaryDirectory.appending(path: "measure-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: scratch, withIntermediateDirectories: true)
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
        let gym = try #require(gyms.count == 1 ? gyms.first : nil, "exactly one active gym named \(config.gym)")
        let candidates = try MachineRecognition.candidates(at: gym, in: context)
        let request = MachineRecognition.Request.make(from: candidates)
        let generic = try MachineRecognition.genericWords(in: context)
        let exercises = try context.fetch(FetchDescriptor<Exercise>()).filter(\.isSeeded)
        let allowed = Set(exercises.map(\.id))
        let byName = Dictionary(candidates.map { ($0.name, $0.machineID) }, uniquingKeysWith: { first, _ in first })
        let replies = folder.appending(path: "replies")
        try FileManager.default.createDirectory(at: replies, withIntermediateDirectories: true)

        var rows: [String] = []
        var tally: [Rule: (right: Int, wrong: Int, unsure: Int)] = [:]
        var inChoices = 0, notSureCount = 0
        for photo in config.photos {
            let expected = try photo.machine.map { name in try #require(byName[name], "no machine named \(name) at \(config.gym)") }
            let savedURL = replies.appending(path: photo.file + ".json")
            let saved: Saved
            if config.rescore == true, let data = try? Data(contentsOf: savedURL) {
                saved = try JSONDecoder().decode(Saved.self, from: data)
            } else {
                let image = try #require(UIImage(contentsOfFile: folder.appending(path: photo.file).path), "\(photo.file) reads")
                let jpeg = try #require(EquipmentPhoto.jpeg(image))
                let server = try #require(config.server, "measure.json names the server")
                let baseURL = try #require(URL(string: server))
                let token = try #require(config.token, "measure.json has the session token")
                let client = AIServerClient(baseURL: baseURL, token: token, onUnauthorized: { _ in })
                let body = AIServerClient.scanBody(
                    exercises: exercises.map { (id: $0.id, name: $0.name, loadType: $0.loadType.rawValue) },
                    jpeg: jpeg, machines: request.json)
                let data = try await client.complete(.scanMachine, json: body)
                let answer = try JSONDecoder().decode(EquipmentIdentification.self, from: data).validated(allowed: allowed)
                saved = Saved(answer: answer, lines: await PhotoText.lines(in: jpeg), fromCamera: true)
                let encoder = JSONEncoder(); encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
                try encoder.encode(saved).write(to: savedURL)
            }
            var cells: [String] = []
            for rule in Rule.allCases {
                let outcome = Self.outcome(rule, saved: saved, request: request, current: candidates, generic: generic)
                var t = tally[rule] ?? (0, 0, 0)
                switch outcome {
                case .sure(let id) where id == expected: t.right += 1; cells.append("right")
                case .sure(let id):
                    t.wrong += 1
                    cells.append("**WRONG** (\(candidates.first { $0.machineID == id }?.name ?? "?"))")
                case .choices(let ids):
                    t.unsure += 1
                    cells.append("unsure (choices: \(ids.compactMap { id in candidates.first { $0.machineID == id }?.name }.joined(separator: ", ")))")
                    if rule == .strict { notSureCount += 1; if let expected, ids.contains(expected) { inChoices += 1 } }
                case .new:
                    t.unsure += 1
                    cells.append(expected == nil ? "new (right)" : "unsure (new)")
                    if rule == .strict { notSureCount += 1 }
                }
                tally[rule] = t
            }
            rows.append("| \(photo.file) | \(photo.machine ?? "— new —") | \(cells.joined(separator: " | ")) | \(saved.lines.joined(separator: " / ")) |")
        }
        var report = ["# Machine recognition measurement (D104)", "",
                      "Gym: \(config.gym), \(candidates.count) machines sent; \(config.photos.count) photos. Generated by `MachineRecognitionMeasurement`.", "",
                      "| Rule | Right (sure, correct) | **Wrong** (sure, incorrect) | Unsure (choices or new) |", "|---|---|---|---|"]
        for rule in Rule.allCases {
            let t = tally[rule] ?? (0, 0, 0)
            report.append("| \(rule.rawValue) | \(t.right) | \(t.wrong) | \(t.unsure) |")
        }
        report += ["", "Strict, not sure: the right machine was among the choices \(inChoices) of \(notSureCount) times.", "",
                   "| Photo | Expected | " + Rule.allCases.map(\.rawValue).joined(separator: " | ") + " | The phone read |",
                   "|---|---|" + Rule.allCases.map { _ in "---|" }.joined() + "---|"] + rows
        try report.joined(separator: "\n").write(to: folder.appending(path: "report.md"), atomically: true, encoding: .utf8)
        try? FileManager.default.removeItem(at: scratch)
    }

    static func outcome(_ rule: Rule, saved: Saved, request: MachineRecognition.Request,
                        current: [MachineRecognition.Candidate], generic: Set<String>) -> MachineRecognition.Outcome {
        switch rule {
        case .strict:
            return MachineRecognition.decide(saved.answer, request: request, current: current,
                                             readWords: PhotoText.words(saved.lines), fromCamera: saved.fromCamera,
                                             genericWords: generic)
        case .aiText:
            return MachineRecognition.decide(saved.answer, request: request, current: current,
                                             readWords: MachineRecognition.words(saved.answer.visibleText),
                                             fromCamera: saved.fromCamera, genericWords: generic)
        case .aiOnly:
            guard let reply = MachineRecognition.Reply.read(saved.answer, request: request) else { return .new }
            if reply.certainty == .certain, reply.alternatives.isEmpty, let n = reply.machineNumber,
               let id = request.machineIDs[n] { return .sure(id) }
            let ids = ([reply.machineNumber] + reply.alternatives.map(Optional.some)).compactMap { $0.flatMap { request.machineIDs[$0] } }
            return ids.isEmpty ? .new : .choices(ids)
        }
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
