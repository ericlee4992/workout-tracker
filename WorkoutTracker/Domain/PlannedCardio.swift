import Foundation

/// A prescription, never a measurement. Starting it links a real segment; targets never enter metrics.
struct PlannedCardio: Codable, Equatable, Identifiable {
    var id: UUID = UUID()
    var activity: CardioActivity
    var minutes: Int
    var distance: Double?
    var unit: CardioDistanceUnit = .localeDefault
    var segmentID: UUID?
    var summary: String {
        let duration = "\(minutes) min"
        guard let distance else { return duration }
        return "\(duration) · \(distance.formatted()) \(unit.rawValue)"
    }
    var isValid: Bool {
        (1...180).contains(minutes) && (distance == nil || (distance!.isFinite && distance! > 0 && distance! <= 200))
    }
}

/// A cardio target while it is edited. The distance is the text on screen, not a number written beside it, so what Save
/// checks and stores is what the box shows, with the keyboard still up too (weight precision 01, codex-review-01b #1).
struct PlannedCardioDraft: Identifiable, Equatable {
    /// Its `distance` is only what the target was opened with; `saved` has the current one.
    var plan: PlannedCardio
    /// Nil: no distance target.
    var distance: ExactNumberText?

    var id: UUID { plan.id }

    init(_ plan: PlannedCardio) {
        self.plan = plan
        distance = plan.distance.map { ExactNumberText($0) }
    }

    var hasDistance: Bool {
        get { distance != nil }
        set { distance = newValue ? (distance ?? ExactNumberText(1)) : nil }
    }

    var distanceText: String {
        get { distance?.text ?? "" }
        set { distance?.type(newValue) }
    }

    /// What Save stores: an emptied box is no distance target. Nil while the target cannot be saved (text that is no number,
    /// or a number out of range).
    var saved: PlannedCardio? {
        var result = plan
        result.distance = nil
        if let distance, !distance.isEmpty {
            guard let value = distance.value else { return nil }
            result.distance = value
        }
        return result.isValid ? result : nil
    }
}

/// Preserve unknown future rows in the backing JSON when known rows are updated.
/// Dropping an unreadable activity would silently erase a user's plan on the next save.
enum CardioPlanStorage {
    static func rows(_ data: Data?) -> [Any]? {
        guard let data else { return [] }
        return (try? JSONSerialization.jsonObject(with: data)) as? [Any]
    }
    static func target(_ row: Any) -> PlannedCardio? {
        guard JSONSerialization.isValidJSONObject(row), let data = try? JSONSerialization.data(withJSONObject: row) else { return nil }
        return try? JSONDecoder().decode(PlannedCardio.self, from: data)
    }
    static func read(_ data: Data?) -> [PlannedCardio] { rows(data)?.compactMap(target) ?? [] }
    static func hasUnknown(_ data: Data?) -> Bool {
        guard let rows = rows(data) else { return true }
        return rows.contains { target($0) == nil }
    }
    static func replacing(_ data: Data?, with values: [PlannedCardio]) -> Data? {
        guard let rows = rows(data), let encoded = try? JSONEncoder().encode(values),
              let known = try? JSONSerialization.jsonObject(with: encoded) as? [Any] else { return data }
        var next = 0
        var preserved: [Any] = []
        for row in rows {
            if target(row) == nil { preserved.append(row) }
            else if next < known.count { preserved.append(known[next]); next += 1 }
        }
        preserved.append(contentsOf: known.dropFirst(next))
        return (try? JSONSerialization.data(withJSONObject: preserved, options: [.sortedKeys])) ?? data
    }
}
extension WorkoutTemplate {
    var hasUnknownCardioTargets: Bool { CardioPlanStorage.hasUnknown(cardioPlanData) }
    var plannedCardio: [PlannedCardio] {
        get { CardioPlanStorage.read(cardioPlanData) }
        set { cardioPlanData = CardioPlanStorage.replacing(cardioPlanData, with: newValue) }
    }
}
extension Workout {
    var hasUnknownCardioTargets: Bool { CardioPlanStorage.hasUnknown(cardioPlanData) }
    var plannedCardio: [PlannedCardio] {
        get { CardioPlanStorage.read(cardioPlanData) }
        set { cardioPlanData = CardioPlanStorage.replacing(cardioPlanData, with: newValue) }
    }
    func canStart(_ target: PlannedCardio) -> Bool {
        guard unfinishedCardio == nil else { return false }
        guard let id = target.segmentID, let segment = orderedCardio.first(where: { $0.id == id }) else { return true }
        return segment.endedAt != nil && !segment.hasRecordedActivity
    }
}
