import Foundation

// Exercise presets 05: which preset names to suggest for one exercise. Pure: no UI, no SwiftData.
//
// The old "Common" list offered every grip and stance to every exercise, so Leg Press was offered "Wide grip" and a
// curl "Feet high". Suggestions now come in groups (single/double, grip, attachment, feet, bench) chosen from clues the
// app has for ANY exercise, the user's own included: the name's keywords, the equipment tags, the muscle group, and
// the machine the entry is on. Catalog IDs are not used: the catalog has "Machine Biceps Curl" and no "Cable Biceps
// Curl", and an exercise the user typed has only a name, tags and a muscle group.
//
// Suggestions only (D37): nothing here becomes a preset until the user taps it.

enum PresetSuggestions {

    /// A family of interchangeable variations; one exercise usually varies along one or two of them.
    enum Group: String, CaseIterable, Identifiable {
        case arms, legs, grip, attachment, feet, bench

        var id: String { rawValue }

        var title: String {
            switch self {
            case .arms: "One or both arms"
            case .legs: "One or both legs"
            case .grip: "Grip"
            case .attachment: "Attachment"
            case .feet: "Foot position"
            case .bench: "Bench angle"
            }
        }

        var names: [String] {
            switch self {
            case .arms: ["Single arm", "Double arm"]
            case .legs: ["Single leg", "Double leg"]
            case .grip: ["Wide grip", "Narrow grip", "Neutral grip", "Reverse grip"]
            case .attachment: ["Rope", "Straight bar", "EZ bar", "V-bar", "Single handle"]
            case .feet: ["Feet high", "Feet low", "Feet wide", "Feet narrow"]
            case .bench: ["Flat", "Incline", "Decline"]
            }
        }
    }

    /// What the app knows about the exercise being given a preset.
    struct Clues: Hashable {
        var name: String
        var tags: [EquipmentTag] = []
        var muscleGroup: String?
        /// The machine's model type, when the entry is logged on a machine with a catalog model.
        var machineCategory: EquipmentCategory?
        /// The machine's model serves an exercise done only on a cable (`servesCableOnlyExercise`) — a cable column
        /// whatever its loading type says (the Body-Solid S2CC is filed "selectorized"; codex-review-05b #2).
        var machineIsCableColumn = false
        /// The free-weight tag the entry is logged with, when it is not on a machine.
        var freeWeightTag: EquipmentTag?
    }

    /// A group with the names still worth offering.
    struct Offer: Equatable {
        var group: Group?
        var title: String
        var names: [String]
    }

    struct Result: Equatable {
        /// Shown first: names the user gave similar exercises, then the groups that fit this one.
        var primary: [Offer]
        /// One tap away ("More"): every other group.
        var more: [Offer]
    }

    /// The groups that fit, best first. Empty for movements that have no common variation (a crunch, a sled push):
    /// then every group is under "More". An exercise the rules do not recognise gets single/double for its body half
    /// (and grips for the upper body), the short general list.
    static func groups(for clues: Clues) -> [Group] {
        let name = normalized(clues.name)
        func has(_ words: String...) -> Bool { words.contains { name.contains(" \($0) ") } }
        // The equipment the entry is on outranks what the exercise can be done on (codex-review-05 #2), as far as the
        // catalog can say. A cable-type model, or one that serves a cable-only exercise (a cable column, whatever its
        // loading type), takes attachments. A plate-loaded or bodyweight model is a lever or a frame with its own
        // handles: Seated Row is tagged machine AND cable, but on the plate-loaded Hammer Strength Iso-Lateral Row the
        // handles are fixed, so Rope and V-bar must not come first. "Selectorized" says only how the weight is loaded —
        // a selectorized pulldown usually takes a swappable bar, the S2CC column is filed selectorized (05b #2) — so it,
        // a rack or Smith (its pulleys clip handles on), and a machine of unknown type fall back to the exercise's own
        // tags and name, as does a free-weight tag. Attachments stay one tap away under More either way.
        //
        // A station is several things at once: the Hoist MotionCage's pulleys and its pull-up bar, the H-8's cables and
        // its Smith bar. A movement the exercise itself says is bodyweight or free-weight (Pull-Up, Dip, Smith Machine
        // Bench Press) is done on the fixed part, so the station's cable does not make it a cable exercise
        // (codex-review-05c #3); the exercise's own name and tags decide.
        let freeOrBodyweight: Set<EquipmentTag> = [.bodyweight, .smith, .barbell, .dumbbell]
        let onFixedPart = !clues.tags.isEmpty && clues.tags.allSatisfy { freeOrBodyweight.contains($0) }
        let isCable: Bool
        if (clues.machineCategory == .cable || clues.machineIsCableColumn) && !onFixedPart {
            isCable = true
        } else {
            switch clues.machineCategory {
            case .plateLoaded?, .bodyweight?: isCable = false
            case .cable?, .selectorized?, .rackOrSmith?, nil:
                isCable = clues.freeWeightTag.map { $0 == .cable } ?? (clues.tags.contains(.cable) || has("cable"))
            }
        }
        let freeWeight: Set<EquipmentTag> = [.barbell, .dumbbell, .smith]
        let isFreeWeight = clues.machineCategory == nil
            && (clues.freeWeightTag.map { freeWeight.contains($0) }
                ?? (!clues.tags.isEmpty && clues.tags.allSatisfy { freeWeight.contains($0) }))
        let lowerBody = isLowerBody(clues.muscleGroup)

        var groups: [Group]
        if has("crunch", "knee raise", "leg raise", "back extension", "hyperextension", "reverse hyperextension",
               "torso rotation", "neck", "sled", "nordic", "glute ham", "plank", "sit up", "grip trainer", "jammer",
               "ab", "abdominal", "oblique") {
            groups = []
        } else if has("leg press", "hack squat", "pendulum squat", "belt squat") {
            groups = [.legs, .feet]
        } else if has("squat", "deadlift", "lunge", "step up", "good morning") {
            groups = [.feet]
        } else if has("leg extension", "leg curl", "calf", "calve", "glute kickback", "glute press", "hip thrust",
                      "tibialis", "abduction", "adduction", "multi hip", "hip")
                    || (lowerBody && has("kickback", "extension", "curl", "raise")) {
            // The last line: a lower-body exercise named like an arm one ("Cable Kickback" for glutes).
            groups = [.legs]
        } else if has("pulldown", "pull down", "row", "pull up", "chin up", "chinup", "pullup") {
            groups = isCable ? [.attachment, .grip, .arms] : [.grip, .arms]
        } else if has("pushdown", "push down", "triceps", "tricep", "skull crusher", "skullcrusher", "kickback") {
            groups = isCable ? [.attachment, .arms] : [.grip, .arms]
        } else if has("curl") {
            groups = isCable ? [.attachment, .grip, .arms] : [.grip, .arms]
        } else if has("fly", "flye", "crossover", "raise", "pullover", "face pull", "rotator cuff", "external rotation",
                      "internal rotation", "pec deck", "rear delt", "reverse fly", "pec fly") {
            groups = isCable ? [.arms, .attachment] : [.arms]
        } else if has("bench", "press", "dip", "push up", "pushup") {
            // A free-weight bench press varies by grip and bench angle — though the catalog also has the Incline and
            // Decline versions as exercises of their own, so the angle comes second.
            groups = isFreeWeight && has("bench") && !has("incline", "decline") ? [.grip, .bench] : [.grip, .arms]
        } else if lowerBody {
            groups = [.legs]
        } else if hasNoCommonVariation(clues.muscleGroup) {
            // Core, neck or a whole-body machine under a name the rules do not know ("Ab Coaster"): grips would be a
            // guess, so nothing is put first.
            groups = []
        } else {
            groups = isCable ? [.attachment, .grip, .arms] : [.grip, .arms]
        }
        // A cable exercise the rules did not foresee still gets the attachments (not a leg one: an ankle strap is
        // not a handle).
        // A movement already recognised as a leg one counts even without a muscle group ("Cable Leg Curl" typed with
        // none, codex-review-05 #5).
        let legWork = lowerBody || groups.contains(.legs) || groups.contains(.feet)
        if isCable && !legWork && !groups.isEmpty && !groups.contains(.attachment) { groups.append(.attachment) }
        return groups
    }

    /// Suggestions for an exercise: `existing` are its own presets (never suggested again, case- and space-
    /// insensitive as `ExercisePresets.isDuplicate`); `usedElsewhere` are the user's presets on other exercises with
    /// the clues of the exercise each belongs to, so a name the user coined for a similar exercise ("Close grip" on
    /// a row) is offered first on another one that varies the same way.
    ///
    /// Linear in the number of names: duplicates are found through a set of comparison keys, and each other exercise's
    /// groups are worked out once however many presets it has (codex-review-05 #10).
    static func suggest(
        for clues: Clues, existing: [String], usedElsewhere: [(name: String, clues: Clues)] = []
    ) -> Result {
        let fitting = groups(for: clues)
        let fittingSet = Set(fitting)
        var taken = Set(existing.map(ExercisePresets.comparisonKey))
        func fresh(_ names: [String]) -> [String] {
            var out: [String] = []
            for name in names {
                let key = ExercisePresets.comparisonKey(name)
                guard !key.isEmpty, taken.insert(key).inserted else { continue }
                out.append(ExercisePresets.cleanedName(name))
            }
            return out
        }

        var primary: [Offer] = []
        // The user's own names first: from exercises that share a group with this one, and not one of the stock names
        // (those appear in their group below).
        let stock = Set(Group.allCases.flatMap(\.names).map(ExercisePresets.comparisonKey))
        var groupsByClues: [Clues: Bool] = [:]
        let similar = usedElsewhere.filter { item in
            guard !stock.contains(ExercisePresets.comparisonKey(item.name)) else { return false }
            if let shares = groupsByClues[item.clues] { return shares }
            let shares = !Set(groups(for: item.clues)).isDisjoint(with: fittingSet)
            groupsByClues[item.clues] = shares
            return shares
        }.map(\.name)
        let yours = fresh(similar)
        if !yours.isEmpty { primary.append(Offer(group: nil, title: "Your names", names: yours)) }
        for group in fitting {
            let names = fresh(group.names)
            if !names.isEmpty { primary.append(Offer(group: group, title: group.title, names: names)) }
        }
        var more: [Offer] = []
        for group in Group.allCases where !fittingSet.contains(group) {
            let names = fresh(group.names)
            if !names.isEmpty { more.append(Offer(group: group, title: group.title, names: names)) }
        }
        return Result(primary: primary, more: more)
    }

    /// An exercise done only on a cable (its tags are just `.cable`: Triceps Pushdown, Cable Crossover). A machine
    /// model that serves one is a cable column.
    static func isCableOnly(_ tags: [EquipmentTag]) -> Bool {
        tags == [.cable]
    }

    // MARK: Helpers

    private static let lowerBodyMuscles: Set<String> = ["quads", "hamstrings", "glutes", "calves", "hips"]

    private static let noVariationMuscles: Set<String> = ["core", "neck", "full body"]

    private static func hasNoCommonVariation(_ muscleGroup: String?) -> Bool {
        guard let muscleGroup else { return false }
        return noVariationMuscles.contains(muscleGroup.lowercased().trimmingCharacters(in: .whitespaces))
    }

    private static func isLowerBody(_ muscleGroup: String?) -> Bool {
        guard let muscleGroup else { return false }
        return lowerBodyMuscles.contains(muscleGroup.lowercased().trimmingCharacters(in: .whitespaces))
    }

    /// Lowercased, accents folded, hyphens and punctuation as spaces, plurals made singular, single-spaced and padded
    /// with a space at each end — so "Pull-Ups", "pull up" and "PULL UP" read alike, and a keyword is matched as whole
    /// words (" row " is not inside "arrow").
    static func normalized(_ name: String) -> String {
        let folded = name.folding(options: [.caseInsensitive, .diacriticInsensitive],
                                  locale: Locale(identifier: "en_US_POSIX"))
        let spaced = folded.map { $0.isLetter || $0.isNumber ? $0 : " " }
        let words = String(spaced).split(separator: " ").map { singular(String($0)) }
        return " " + words.joined(separator: " ") + " "
    }

    /// "Rows" → "row", "curls" → "curl", "raises" → "raise", "presses" → "press", "flies" → "fly", "crunches" →
    /// "crunch": the keywords are singular (codex-review-05 #5 found "flie" and "crunche").
    private static func singular(_ word: String) -> String {
        if word.count > 4, word.hasSuffix("ies") { return String(word.dropLast(3)) + "y" }
        if word.hasSuffix("sses") || word.hasSuffix("shes") || word.hasSuffix("ches") || word.hasSuffix("xes") {
            return String(word.dropLast(2))
        }
        if word.count >= 3, word.hasSuffix("s"), !word.hasSuffix("ss"), !word.hasSuffix("us"), !word.hasSuffix("is") {
            return String(word.dropLast())
        }
        return word
    }
}
