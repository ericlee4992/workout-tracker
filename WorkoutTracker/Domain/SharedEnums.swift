import Foundation

// MARK: - Shared domain enums

// Stored by the SwiftData models (Domain/Models.swift). String raw values are
// stable storage identifiers — never change one once data has shipped; display
// text lives in computed properties (`label`, `badge`, `marker`), not raw values.

enum WeightUnit: String, CaseIterable, Identifiable, Codable {
    case kg
    case lb

    var id: String { rawValue }
    var toggled: WeightUnit { self == .kg ? .lb : .kg }
}

/// D12, amended by D26. Raw values are persisted — `drop` is appended, never
/// inserted, so stores written before it existed keep decoding.
enum SetType: String, CaseIterable, Codable {
    case warmup
    case working
    case failure
    case drop

    var marker: String? {
        switch self {
        case .warmup: "W"
        case .working: nil
        case .failure: "F"
        case .drop: "D"
        }
    }

    /// Named option in the row's set-type menu (E5).
    var displayName: String {
        switch self {
        case .warmup: "Warmup"
        case .working: "Working"
        case .failure: "Failure"
        case .drop: "Drop"
        }
    }

    /// D26: a drop set is *by definition* performed without resting, so
    /// completing one starts no rest timer. Every other type rests, on the
    /// durations D13/D22 lay down (warmup duration for warmups, working
    /// duration for working and failure).
    var startsRestTimer: Bool {
        switch self {
        case .warmup, .working, .failure: true
        case .drop: false
        }
    }

    /// D12/D26: only warmups are excluded from records and volume — working,
    /// failure and drop sets are all real work. `RecordsMath` is the one
    /// place that decides eligibility; this states the rule it applies.
    var countsTowardRecords: Bool { self != .warmup }
}

enum LoadType: String, CaseIterable, Codable {
    case weighted
    case bodyweight
    case bodyweightPlus
    case assisted

    var badge: String {
        switch self {
        case .weighted: "Weighted"
        case .bodyweight: "Bodyweight"
        case .bodyweightPlus: "BW + added"
        case .assisted: "Assisted"
        }
    }
}

enum EquipmentTag: String, CaseIterable, Identifiable, Codable {
    case machine
    case barbell
    case dumbbell
    case cable
    case smith
    case bodyweight

    var id: String { rawValue }

    var label: String {
        switch self {
        case .machine: "Machine"
        case .barbell: "Barbell"
        case .dumbbell: "Dumbbell"
        case .cable: "Cable"
        case .smith: "Smith machine"
        case .bodyweight: "Bodyweight"
        }
    }
}

/// How a catalog model is loaded and used — the "equipment type" ticket 21
/// filters the model picker by. It is a property of the *machine*, not of the
/// movement: a chest press exists as a selectorized stack, a plate-loaded
/// lever and a Smith-rack variant, and all three link to the same exercise. So
/// it is stored on `EquipmentModel` rather than derived from the linked
/// exercises' `equipmentTypeTags`, which cannot tell those three apart.
///
/// nil is a real value: the seeded research did not establish a type for a few
/// models, and user-created models have none until the user picks one. Those
/// rows group under "Uncategorized" and are never filtered away (D24).
enum EquipmentCategory: String, CaseIterable, Identifiable, Codable {
    case selectorized
    case plateLoaded
    case cable
    case rackOrSmith
    case bodyweight

    var id: String { rawValue }

    var label: String {
        switch self {
        case .selectorized: "Selectorized"
        case .plateLoaded: "Plate-loaded"
        case .cable: "Cable & functional"
        case .rackOrSmith: "Rack, Smith & bench"
        case .bodyweight: "Bodyweight station"
        }
    }

    /// The category button's word (D101): the full `label` stays for VoiceOver and on the machine's own page. Machine
    /// search reads both (D102: "plates" and "plate-loaded" find the same machines).
    var shortLabel: String {
        switch self {
        case .selectorized: "Pin stack"
        case .plateLoaded: "Plates"
        case .cable: "Cable"
        case .rackOrSmith: "Rack"
        case .bodyweight: "Bodyweight"
        }
    }
}

/// Editing-field formatting (weight text fields): integer weights drop the
/// decimal, fractional ones keep a single place. Display-only formatting for
/// history lives in `WeightMath` (D25).
enum Format {
    static func weight(_ value: Double) -> String {
        value.truncatingRemainder(dividingBy: 1) == 0
            ? String(Int(value))
            : String(format: "%.1f", value)
    }

    /// `m:ss` for every rest duration the app shows — the running timer, the
    /// global defaults, and the per-exercise overrides read the same way.
    static func duration(seconds: Int) -> String {
        String(format: "%d:%02d", seconds / 60, seconds % 60)
    }

    /// A running clock: "12:34" under an hour, "1:02:03" from an hour on
    /// (ticket 16 — the active workout's elapsed time shows seconds).
    /// The same clock for VoiceOver: "12 minutes 34 seconds", "1 hour 2 minutes
    /// 3 seconds" (codex-review-16: the label must carry the seconds too).
    static func spokenElapsed(seconds: Int) -> String {
        let s = max(0, seconds)
        let h = s / 3600, m = (s % 3600) / 60, sec = s % 60
        var parts: [String] = []
        if h > 0 { parts.append("\(h) hour\(h == 1 ? "" : "s")") }
        if h > 0 || m > 0 { parts.append("\(m) minute\(m == 1 ? "" : "s")") }
        parts.append("\(sec) second\(sec == 1 ? "" : "s")")
        return parts.joined(separator: " ")
    }

    static func elapsed(seconds: Int) -> String {
        let s = max(0, seconds)
        return s < 3600
            ? String(format: "%d:%02d", s / 60, s % 60)
            : String(format: "%d:%02d:%02d", s / 3600, (s % 3600) / 60, s % 60)
    }
}
