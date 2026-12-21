import Foundation

// Machine lists by body part, with search (machine updates 04, D102).
//
// Every list of a gym's machines — Add Exercise → Machines, the Equipment sheet, a template's Machines tab and the gym's
// page — groups and searches through this one file, so a machine never sits in one group on one screen and another
// group on the next. Display only (D23): nothing here is read while logging, and nothing is stored.
//
// The work is done on plain values (`MachineListEntry`), built once per screen evaluation from rows the screen already
// holds — never a fetch per row.

/// The groups a machine list shows, in this order (the user, 2026-12-20: "Chest, Back, Shoulders, Arms, Legs, Core,
/// then cable and multi-use stations"). Other is last, and only there when a machine needs it.
enum MachineGroup: String, CaseIterable, Identifiable, Hashable, Sendable {
    case chest, back, shoulders, arms, legs, core, cableMultiUse, other

    var id: String { rawValue }

    var title: String {
        switch self {
        case .chest: "Chest"
        case .back: "Back"
        case .shoulders: "Shoulders"
        case .arms: "Arms"
        case .legs: "Legs"
        case .core: "Core"
        case .cableMultiUse: "Cable & multi-use"
        case .other: "Other"
        }
    }

    /// The body-part group of one seeded `muscleGroup`: the five template families (`MuscleFamily`) and Core. Neck,
    /// Full Body and any other word are Other; nil (a name the user typed, D96) has no body part at all.
    static func of(muscleGroup: String?) -> MachineGroup? {
        guard let muscleGroup else { return nil }
        if let family = MuscleFamily(muscleGroup: muscleGroup) {
            switch family {
            case .chest: return .chest
            case .back: return .back
            case .shoulders: return .shoulders
            case .arms: return .arms
            case .legs: return .legs
            }
        }
        return muscleGroup == "Core" ? .core : .other
    }

    /// The template family behind a body-part group, for its colour swatch on the gym page; Core and the rest have none.
    var family: MuscleFamily? {
        switch self {
        case .chest: .chest
        case .back: .back
        case .shoulders: .shoulders
        case .arms: .arms
        case .legs: .legs
        case .core, .cableMultiUse, .other: nil
        }
    }

    /// Which group a machine goes in (D102), from the exercises a tap on it offers:
    /// - a cable station (D93's adjustable-pulley kind, `CableStation`) → Cable & multi-use, whatever its list says;
    /// - exercises in one body-part group → that group (a cable lat pulldown is Back);
    /// - in several → Cable & multi-use;
    /// - none with a body part → Cable & multi-use when its category is Cable, else Other.
    static func of(isCableStation: Bool, category: EquipmentCategory?, muscleGroups: [String?]) -> MachineGroup {
        if isCableStation { return .cableMultiUse }
        let groups = Set(muscleGroups.compactMap(MachineGroup.of(muscleGroup:)))
        if groups.count > 1 { return .cableMultiUse }
        if let only = groups.first { return only }
        return category == .cable ? .cableMultiUse : .other
    }
}

/// One machine, reduced to its group and the words search reads.
struct MachineListEntry: Identifiable, Equatable {
    let id: UUID
    let group: MachineGroup
    /// Normalised words: the machine's name, the maker and model, its exercises, their body parts (both "Biceps" and
    /// "Arms"), its body-part group, and its category's two names.
    let words: [String]
    /// Two neighbouring words written together ("pull up" → "pullup", "lat pull down" → "pulldown"), matched from the
    /// start only, never with a typo.
    let joined: [String]

    init(id: UUID, label: String, manufacturer: String?, modelName: String?, category: EquipmentCategory?,
         isCableStation: Bool, exercises: [(name: String, muscleGroup: String?)]) {
        self.id = id
        let group = MachineGroup.of(isCableStation: isCableStation, category: category,
                                    muscleGroups: exercises.map(\.muscleGroup))
        self.group = group
        var phrases = [label, manufacturer ?? "", modelName ?? ""]
        // A body-part group's title is a body part; "Cable & multi-use" and "Other" are not searched for by name
        // (the category's own names find cable machines).
        if group.family != nil || group == .core { phrases.append(group.title) }
        for exercise in exercises {
            phrases.append(exercise.name)
            if let muscle = exercise.muscleGroup {
                phrases.append(muscle)
                if let bodyPart = MachineGroup.of(muscleGroup: muscle), bodyPart != .other { phrases.append(bodyPart.title) }
            }
        }
        if let category { phrases += [category.label, category.shortLabel] }
        var words: [String] = []
        var joined: [String] = []
        for phrase in phrases {
            let split = MachineSearch.words(phrase)
            words += split
            joined += zip(split, split.dropFirst()).map { $0 + $1 }
        }
        self.words = CatalogBrowsing.uniqueValues(words)
        self.joined = CatalogBrowsing.uniqueValues(joined)
    }
}

/// A list's section: a group and its machines, in the order the list had them.
struct MachineListSection<Item>: Identifiable {
    let group: MachineGroup
    let items: [Item]
    var id: MachineGroup { group }
}

enum MachineList {
    /// `items` (already in the list's row order, `MachineRowText.sorted`) under their groups, Chest first and Other
    /// last; only the items matching `query`, and only groups with something left in them (empty ones hide).
    static func sections<Item>(_ items: [Item], entry: (Item) -> MachineListEntry,
                               query: String) -> [MachineListSection<Item>] {
        let pairs = items.map { (item: $0, entry: entry($0)) }
        let search = MachineSearch(query: query, among: pairs.map(\.entry))
        let kept = pairs.filter { search.matches($0.entry) }
        let grouped = Dictionary(grouping: kept, by: \.entry.group)
        return MachineGroup.allCases.compactMap { group in
            guard let rows = grouped[group], !rows.isEmpty else { return nil }
            return MachineListSection(group: group, items: rows.map(\.item))
        }
    }

    /// Only the items matching `query`, in their incoming order (the gym page's other groupings).
    static func filter<Item>(_ items: [Item], entry: (Item) -> MachineListEntry, query: String) -> [Item] {
        let pairs = items.map { (item: $0, entry: entry($0)) }
        let search = MachineSearch(query: query, among: pairs.map(\.entry))
        return pairs.filter { search.matches($0.entry) }.map(\.item)
    }

    /// Where the text typed in a search that found nothing goes in New Machine (D102, with Fable): a body-part or category word fills nothing (it
    /// is not a machine's name); a maker's name fills Model (with the maker's own spelling);
    /// anything else fills Exercise, except where the form already has its exercise (the Equipment sheet).
    enum Prefill: Equatable {
        case model(String)
        case exercise(String)
        case none
    }

    static func prefill(for query: String, manufacturers: [String], exerciseKnown: Bool) -> Prefill {
        let text = query.trimmingCharacters(in: .whitespacesAndNewlines)
        let tokens = MachineSearch.words(text)
        guard !tokens.isEmpty else { return .none }
        let vocabulary = Set(MachineGroup.allCases.flatMap { MachineSearch.words($0.title) }
            + BodyArea.order.flatMap(MachineSearch.words)
            + EquipmentCategory.allCases.flatMap { MachineSearch.words($0.label) + MachineSearch.words($0.shortLabel) })
        // "chest", "plates", "leg" (never Legend Fitness): words of the groups and categories.
        if tokens.allSatisfy({ token in vocabulary.contains { MachineSearch.prefixMatch(token, $0) } }) { return .none }
        // "hammer", "hammer strength", "nautilis": every word a maker's word (typos forgiven as in search), and one maker
        // only — "fitness" or "pr" names several, so it fills nothing.
        // Written together as search reads it too ("hammerstrength", "lifefitness", "bodysolid").
        let makers = CatalogBrowsing.uniqueValues(manufacturers).filter { maker in
            let split = MachineSearch.words(maker)
            let makerWords = split + zip(split, split.dropFirst()).map { $0 + $1 }
            return !split.isEmpty && tokens.allSatisfy { token in
                makerWords.contains { MachineSearch.prefixMatch(token, $0) || MachineSearch.typoMatch(token, $0) }
            }
        }
        if makers.count == 1, let maker = makers.first { return .model(maker) }
        if makers.count > 1 { return .none }
        return exerciseKnown ? .none : .exercise(text)
    }
}

/// Machine search (D102). The user's rule: "if you just type chest, back, nautilus, hammer strength, etc, it shows
/// relevant machines" — without the exact name.
///
/// - Every typed word must match, in any order.
/// - A word matches from the **start** of one of the machine's words ("ham" finds Hammer Strength; "lat" does not find
///   "Plate-loaded", nor "row" "narrow").
/// - A plural is forgiven ("rows" finds Row, "presses" Press) — only when the word itself matches nothing in the list,
///   and only as a **whole** word (or two written together): "legs" never finds Legend Fitness through "leg", nor "plates"
///   "Platform" through "plat". Never by cutting a word's own "s" ("press", "nautilus") or down to two letters ("toes").
/// - A small typo is forgiven only in a word of five letters or more that matches nothing in the list as typed, and only
///   against a **whole** word: one letter wrong, missing, extra, or two swapped ("nautilis", "hammr", "chets"). Against
///   the start of a longer word a typo is just another word ("press" would be "prest", Cybex *Prest*ige), so it never
///   counts. A four-letter word forgives only two letters swapped ("bakc"); three letters or fewer must be exact, so "row"
///   never finds "bow" or "low", nor "dip" "hip", nor "back" "rack" or "hack".
struct MachineSearch {
    let tokens: [String]
    /// Per token: whether some machine in the list matches it as typed (then no plural or typo forgiveness for it).
    private let exactSomewhere: [Bool]

    init(query: String, among entries: [MachineListEntry]) {
        tokens = Self.words(query)
        exactSomewhere = tokens.map { token in
            entries.contains { entry in Self.exactMatch(token, entry) }
        }
    }

    var isEmpty: Bool { tokens.isEmpty }

    /// A plain name against the query, every word from the start of one of its words (no plural or typo forgiveness):
    /// the Equipment sheet's free weights while a search is typed.
    static func plainMatch(query: String, text: String) -> Bool {
        let haystack = words(text)
        return words(query).allSatisfy { token in haystack.contains { $0.hasPrefix(token) } }
    }

    func matches(_ entry: MachineListEntry) -> Bool {
        zip(tokens, exactSomewhere).allSatisfy { token, exact in
            if Self.exactMatch(token, entry) { return true }
            if exact { return false }
            if Self.singulars(token).contains(where: { singular in
                entry.words.contains(singular) || entry.joined.contains(singular)
            }) { return true }
            return entry.words.contains { Self.typoMatch(token, $0) }
        }
    }

    // MARK: Pieces

    /// Lowercased, accents folded, everything but letters and digits a space (as `CatalogBrowsing.normalize`).
    static func words(_ text: String) -> [String] {
        CatalogBrowsing.normalize(text).split(separator: " ").map(String.init)
    }

    static func prefixMatch(_ token: String, _ word: String) -> Bool { word.hasPrefix(token) }

    private static func exactMatch(_ token: String, _ entry: MachineListEntry) -> Bool {
        entry.words.contains { $0.hasPrefix(token) } || entry.joined.contains { $0.hasPrefix(token) }
    }

    /// "rows" → "row", "presses" → "press"; never a word's own "s" ("press", "nautilus", "abs") and never shorter than three
    /// letters ("toes" → "toe", not "to").
    static func singulars(_ token: String) -> [String] {
        guard token.count >= 4, token.hasSuffix("s"),
              !token.hasSuffix("ss"), !token.hasSuffix("us"), !token.hasSuffix("is") else { return [] }
        var result = [String(token.dropLast())]
        if token.hasSuffix("es"), token.count - 2 >= 3 { result.append(String(token.dropLast(2))) }
        return result.filter { $0.count >= 3 }
    }

    /// One edit (a letter wrong, missing, extra, or two neighbours swapped) between the token and a whole word; five
    /// letters or more. Four letters: only two neighbours swapped. Shorter: never.
    static func typoMatch(_ token: String, _ word: String) -> Bool {
        let t = Array(token)
        let w = Array(word)
        guard abs(t.count - w.count) <= 1 else { return false }
        if t.count >= 5 { return distance(t, w) <= 1 }
        if t.count == 4, w.count == 4 { return t != w && t.sorted() == w.sorted() && distance(t, w) == 1 }
        return false
    }

    /// Optimal string alignment distance (Levenshtein plus a swap of two neighbours).
    static func distance(_ a: [Character], _ b: [Character]) -> Int {
        if a.isEmpty { return b.count }
        if b.isEmpty { return a.count }
        var d = Array(repeating: Array(repeating: 0, count: b.count + 1), count: a.count + 1)
        for i in 0...a.count { d[i][0] = i }
        for j in 0...b.count { d[0][j] = j }
        for i in 1...a.count {
            for j in 1...b.count {
                let cost = a[i - 1] == b[j - 1] ? 0 : 1
                d[i][j] = min(d[i - 1][j] + 1, d[i][j - 1] + 1, d[i - 1][j - 1] + cost)
                if i > 1, j > 1, a[i - 1] == b[j - 2], a[i - 2] == b[j - 1] {
                    d[i][j] = min(d[i][j], d[i - 2][j - 2] + 1)
                }
            }
        }
        return d[a.count][b.count]
    }
}

// MARK: - From persisted rows

extension MachineListEntry {
    /// The entry for a machine: its group and words come from the exercises a tap on it offers (its model's list, then
    /// the user's links, D93; `stationWide` is `MachineExerciseLinking.activeIDs` of the every-station links), each id
    /// read as `ExerciseByID` resolves it — the same row its line and its tap use (D98).
    init(_ machine: MachineInstance, exercisesByID: [UUID: Exercise], stationWide: [UUID]) {
        let exercises = machine.offeredExerciseIDs(stationWide: stationWide).compactMap { exercisesByID[$0] }
        let model = machine.model.flatMap { $0.isDeleted ? nil : $0 }
        self.init(id: machine.id, label: machine.label, manufacturer: model?.manufacturer, modelName: model?.modelName,
                  category: machine.shownEquipmentType, isCableStation: CableStation.contains(machine),
                  exercises: exercises.map { (name: $0.name, muscleGroup: $0.muscleGroup) })
    }
}
