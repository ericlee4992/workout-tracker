import Foundation
import SwiftData
import Testing
@testable import WorkoutTracker

/// Machine updates 04 (D102): machine lists grouped by body part, and the search the user asked for ("if you just type
/// chest, back, nautilus, hammer strength, etc, it shows relevant machines"). The search is checked against the real
/// seeded catalog — its 23 makers, 90 exercises and 1877 models, each treated as a machine at a gym — including
/// near-miss typos that must not match.
@MainActor
struct MachineListTests {

    // MARK: The seeded catalog as machines

    private struct Seeded {
        var entries: [MachineListEntry]
        var models: [UUID: SeedEquipmentModel]
        var exercises: [UUID: SeedExercise]
    }

    private static let seeded: Seeded = {
        let catalog = try! SeedCatalog.bundled()
        let exercises = Dictionary(catalog.exercises.map { ($0.id, $0) }) { first, _ in first }
        let entries = catalog.equipmentModels.map { model in
            MachineListEntry(
                id: model.id, label: "\(model.manufacturer) \(model.modelName)", manufacturer: model.manufacturer,
                modelName: model.modelName, category: model.equipmentType,
                isCableStation: model.equipmentType == .cable && model.exerciseIDs.contains(CableStation.crossoverID),
                exercises: model.exerciseIDs.compactMap { exercises[$0] }.map { (name: $0.name, muscleGroup: $0.muscleGroup) })
        }
        return Seeded(entries: entries, models: Dictionary(catalog.equipmentModels.map { ($0.id, $0) }) { a, _ in a },
                      exercises: exercises)
    }()

    private func hits(_ query: String) -> Set<UUID> {
        let entries = Self.seeded.entries
        return Set(MachineList.filter(entries, entry: { $0 }, query: query).map(\.id))
    }

    private func models(by maker: String) -> Set<UUID> {
        Set(Self.seeded.models.values.filter { $0.manufacturer == maker }.map(\.id))
    }

    /// Every hit has a word starting with one of `prefixes` — the query matched as typed, never by a typo.
    private func everyHit(of query: String, hasWordStartingWith prefixes: [String]) -> Bool {
        let found = hits(query)
        return Self.seeded.entries.filter { found.contains($0.id) }.allSatisfy { entry in
            prefixes.contains { prefix in
                entry.words.contains { $0.hasPrefix(prefix) } || entry.joined.contains { $0.hasPrefix(prefix) }
            }
        }
    }

    private func group(of id: UUID) -> MachineGroup? {
        Self.seeded.entries.first { $0.id == id }?.group
    }

    // MARK: Search — the user's words

    @Test func makersFindExactlyTheirMachines() {
        #expect(hits("nautilus") == models(by: "Nautilus"))
        #expect(models(by: "Nautilus").count == 105)
        #expect(hits("hammer") == models(by: "Hammer Strength"))
        #expect(hits("hammer strength") == models(by: "Hammer Strength"))
        #expect(hits("Strength Hammer") == models(by: "Hammer Strength"), "words in any order")
        #expect(hits("life fitness") == models(by: "Life Fitness"))
        #expect(hits("technogym") == models(by: "Technogym"))
        #expect(hits("cybex") == models(by: "Cybex"))
        #expect(hits("panatta") == models(by: "Panatta"))
        #expect(hits("gym80") == models(by: "Gym80"))
        #expect(hits("body-solid") == models(by: "Body-Solid"))
    }

    @Test func bodyPartsFindTheirGroupsAndTheStationsServingThem() {
        let chest = hits("chest")
        let chestGroup = Set(Self.seeded.entries.filter { $0.group == .chest }.map(\.id))
        #expect(chestGroup.isSubset(of: chest), "every machine in Chest")
        #expect(everyHit(of: "chest", hasWordStartingWith: ["chest"]))
        // A station with Cable Crossover is relevant to chest: it is in Cable & multi-use and found.
        #expect(chest.contains { group(of: $0) == .cableMultiUse })
        let backGroup = Set(Self.seeded.entries.filter { $0.group == .back }.map(\.id))
        #expect(backGroup.isSubset(of: hits("back")))
        #expect(everyHit(of: "back", hasWordStartingWith: ["back"]), "never Rack or Hack by a typo")
        // Arms and Legs find the finer body parts' machines, and the finer words work too.
        let biceps = hits("biceps")
        #expect(!biceps.isEmpty && biceps.isSubset(of: hits("arms")))
        #expect(hits("quads").isSubset(of: hits("legs")))
        #expect(Set(Self.seeded.entries.filter { $0.group == .core }.map(\.id)).isSubset(of: hits("core")))
        #expect(hits("shoulders").isSubset(of: hits("shoulder")), "part of a word: “shoulder” also finds Shoulder Press")
    }

    @Test func partOfAWordIsEnough() {
        #expect(models(by: "Hammer Strength").isSubset(of: hits("ham")))
        #expect(hits("hamstrings").isSubset(of: hits("ham")))
        #expect(hits("naut") == models(by: "Nautilus"))
        #expect(!hits("pulldown").isEmpty && hits("pulldown").isSubset(of: hits("pull")))
        #expect(!hits("pull down").isEmpty)
        // From the start of a word only: "lat" never comes from "Plate-loaded", "row" never from "narrow".
        #expect(everyHit(of: "lat", hasWordStartingWith: ["lat"]))
        #expect(everyHit(of: "row", hasWordStartingWith: ["row"]))
        #expect(everyHit(of: "press", hasWordStartingWith: ["press"]), "never “Prestige”")
    }

    @Test func pluralsAreForgiven() {
        #expect(hits("rows") == hits("row"))
        #expect(hits("curls") == hits("curl"))
        #expect(hits("presses") == hits("press"))
        #expect(hits("bicep") == hits("biceps"))
    }

    @Test func aSmallTypoIsForgiven() {
        #expect(hits("nautilis") == models(by: "Nautilus"))
        #expect(hits("nautlius") == models(by: "Nautilus"))
        #expect(hits("hammr") == models(by: "Hammer Strength"), "not Glute-Ham machines")
        #expect(hits("hamer strength") == models(by: "Hammer Strength"))
        #expect(hits("chets") == hits("chest"))
        #expect(!hits("shouldr").isEmpty && hits("shouldr").isSubset(of: hits("shoulder")))
        // Four letters: two swapped, against the whole word ("back"; "backrest" only starts with it).
        #expect(hits("bakc") == Set(Self.seeded.entries.filter { $0.words.contains("back") }.map(\.id)))
        #expect(hits("bakc").isSubset(of: hits("back")))
        #expect(hits("technogim") == models(by: "Technogym"))
        #expect(hits("panata") == models(by: "Panatta"))
    }

    @Test func nearMissesDoNotMatch() {
        // Three letters or fewer must be exact.
        #expect(hits("bow").isEmpty, "row against bow")
        #expect(everyHit(of: "dip", hasWordStartingWith: ["dip"]), "never hip")
        #expect(everyHit(of: "hip", hasWordStartingWith: ["hip"]), "never dip")
        #expect(everyHit(of: "low", hasWordStartingWith: ["low"]), "never row")
        #expect(everyHit(of: "leg", hasWordStartingWith: ["leg"]))
        // Four letters forgive only a swap: one letter changed is another word.
        #expect(everyHit(of: "rack", hasWordStartingWith: ["rack"]), "never back")
        #expect(everyHit(of: "hack", hasWordStartingWith: ["hack"]), "never back")
        #expect(hits("cybx").isEmpty)
        #expect(hits("bxck").isEmpty)
        // A word that matches as typed is never also read as a typo: "press" does not bring in "dress"-like words,
        // and "curl" stays curls.
        #expect(everyHit(of: "curl", hasWordStartingWith: ["curl"]))
        #expect(everyHit(of: "squat", hasWordStartingWith: ["squat"]))
        // Two typos in a word are too many.
        #expect(hits("nautulis").isEmpty)
        #expect(hits("hmmr").isEmpty)
        // Unrelated words find nothing.
        #expect(hits("treadmill").isEmpty)
        #expect(hits("zzz").isEmpty)
    }

    /// codex-review-04 #2: a real gym's short list, where the word as typed matches nothing — the fallbacks must not let in
    /// a machine that only *starts* like it.
    @Test func inASmallListAFallbackNeverFindsAnUnrelatedMachine() {
        func only(_ maker: String, _ model: String) -> [MachineListEntry] {
            let id = Self.seeded.models.values.first { $0.manufacturer == maker && $0.modelName == model }!.id
            return Self.seeded.entries.filter { $0.id == id }
        }
        func found(_ query: String, in entries: [MachineListEntry]) -> Bool {
            !MachineList.filter(entries, entry: { $0 }, query: query).isEmpty
        }
        let prestigeRow = only("Cybex", "Prestige Strength VRS Row")
        #expect(!found("press", in: prestigeRow), "“press” is not “Prestige”")
        #expect(!found("presses", in: prestigeRow))
        #expect(found("prestige", in: prestigeRow) && found("row", in: prestigeRow) && found("rows", in: prestigeRow))
        // An inferred singular counts only as a whole word (codex-review-04b #2).
        #expect(!found("legs", in: only("Legend Fitness", "1100 Chest Press")), "“legs” is not Legend Fitness")
        #expect(!found("plates", in: only("Gym80", "5226 Half Rack Platform")), "“plates” is not Platform")
        let torso = only("Life Fitness", "Insignia Series Torso Rotation")
        #expect(!found("toes", in: torso), "“toes” is not “to…”")
        #expect(found("torso", in: torso) && found("core", in: torso))
        // Across the catalog: with every machine that has a word starting "press" taken out, "press" finds none of the rest.
        let noPress = Self.seeded.entries.filter { !$0.words.contains { $0.hasPrefix("press") } && !$0.joined.contains { $0.hasPrefix("press") } }
        #expect(MachineList.filter(noPress, entry: { $0 }, query: "press").isEmpty)
        #expect(MachineList.filter(noPress, entry: { $0 }, query: "presses").isEmpty)
        // A plural never cuts a word's own s.
        #expect(MachineSearch.singulars("press").isEmpty)
        #expect(MachineSearch.singulars("nautilus").isEmpty)
        #expect(MachineSearch.singulars("toes") == ["toe"])
        #expect(MachineSearch.singulars("rows") == ["row"])
        // A typo is measured against whole words only.
        #expect(!MachineSearch.typoMatch("press", "prestige"))
        #expect(MachineSearch.typoMatch("hammr", "hammer"))
        #expect(MachineSearch.typoMatch("bakc", "back"))
        #expect(!MachineSearch.typoMatch("back", "rack"))
    }

    @Test func categoriesFindByBothNames() {
        let plateLoaded = Set(Self.seeded.models.values.filter { $0.equipmentType == .plateLoaded }.map(\.id))
        #expect(plateLoaded.isSubset(of: hits("plates")))
        #expect(plateLoaded.isSubset(of: hits("plate-loaded")))
        let selectorized = Set(Self.seeded.models.values.filter { $0.equipmentType == .selectorized }.map(\.id))
        #expect(selectorized.isSubset(of: hits("pin stack")))
        #expect(selectorized.isSubset(of: hits("selectorized")))
        let cable = Set(Self.seeded.models.values.filter { $0.equipmentType == .cable }.map(\.id))
        #expect(cable.isSubset(of: hits("cable")))
    }

    @Test func everyWordMustMatch() {
        let both = hits("hammer chest")
        #expect(!both.isEmpty)
        #expect(both == hits("hammer").intersection(hits("chest")))
        #expect(hits("chest hammer") == both)
        #expect(hits("nautilus leg") == hits("nautilus").intersection(hits("leg")))
        #expect(hits("nautilus treadmill").isEmpty)
        #expect(hits("  ") == Set(Self.seeded.entries.map(\.id)), "an empty search keeps everything")
    }

    // MARK: Groups

    @Test func aMachineGoesByItsExercises() {
        func of(_ groups: [String?], station: Bool = false, category: EquipmentCategory? = nil) -> MachineGroup {
            MachineGroup.of(isCableStation: station, category: category, muscleGroups: groups)
        }
        #expect(of(["Chest"]) == .chest)
        #expect(of(["Chest", "Chest"]) == .chest)
        #expect(of(["Biceps", "Triceps", "Forearms"]) == .arms, "the finer body parts are one group")
        #expect(of(["Hips", "Glutes", "Quads", "Hamstrings", "Calves"]) == .legs)
        #expect(of(["Core"]) == .core)
        #expect(of(["Shoulders"]) == .shoulders)
        #expect(of(["Chest", "Back"]) == .cableMultiUse, "several body parts")
        #expect(of(["Chest", nil]) == .chest, "a name the user typed has no body part and does not count")
        #expect(of([nil]) == .other)
        #expect(of([]) == .other)
        #expect(of([], category: .cable) == .cableMultiUse, "a cable machine with no body part")
        #expect(of(["Neck"]) == .other)
        #expect(of(["Full Body"]) == .other)
        #expect(of(["Chest"], station: true) == .cableMultiUse, "a cable station, whatever its list")
        #expect(of(["Back"], category: .cable) == .back, "a cable lat pulldown is a back machine")
    }

    @Test func seededMachinesLandWhereTheUserWouldLook() {
        func groupOf(_ maker: String, _ model: String) -> MachineGroup? {
            let id = Self.seeded.models.values.first { $0.manufacturer == maker && $0.modelName == model }?.id
            return id.flatMap(group(of:))
        }
        #expect(groupOf("Life Fitness", "Insignia Series Chest Press") == .chest)
        #expect(groupOf("Matrix", "MG-921 Lat Pulldown") == .back)
        #expect(groupOf("Matrix", "MG-942 Triceps Pushdown") == .arms)
        #expect(groupOf("Gym80", "3014 Chest Crossover Machine") == .cableMultiUse, "a D93 station")
        #expect(groupOf("Technogym", "Cable Stations Dual Adjustable Pulley") == .cableMultiUse)
        #expect(groupOf("Life Fitness", "Signature Series Dual Adjustable Pulley") == .cableMultiUse)
        // Every group but Other has seeded machines; the catalog's whole list lands somewhere, once.
        let counts = Dictionary(grouping: Self.seeded.entries, by: \.group).mapValues(\.count)
        for group in MachineGroup.allCases where group != .other { #expect((counts[group] ?? 0) > 0, "\(group)") }
        #expect(counts.values.reduce(0, +) == Self.seeded.entries.count)
    }

    @Test func sectionsKeepTheGroupOrderAndHideEmptyOnes() {
        struct Row { var label: String; var entry: MachineListEntry }
        func entry(_ name: String, _ groups: [String?], station: Bool = false) -> Row {
            Row(label: name, entry: MachineListEntry(
                id: UUID(), label: name, manufacturer: nil, modelName: nil, category: station ? .cable : nil,
                isCableStation: station, exercises: groups.map { (name: name, muscleGroup: $0) }))
        }
        let rows = [
            entry("Leg Press", ["Quads"]), entry("Abs", ["Core"]), entry("My Machine", [nil]),
            entry("Pulley", ["Chest", "Back"], station: true), entry("Chest Press", ["Chest"]),
            entry("Pec Fly", ["Chest"]), entry("Neck", ["Neck"]),
        ]
        let sections = MachineList.sections(rows, entry: \.entry, query: "")
        #expect(sections.map(\.group) == [.chest, .legs, .core, .cableMultiUse, .other])
        #expect(sections[0].items.map(\.label) == ["Chest Press", "Pec Fly"], "the list's own order inside a group")
        #expect(sections.last?.items.map(\.label) == ["My Machine", "Neck"])
        #expect(sections.flatMap(\.items).count == rows.count, "one machine, one group, once")
        // While searching, groups stay and empty ones hide.
        let pressing = MachineList.sections(rows, entry: \.entry, query: "press")
        #expect(pressing.map(\.group) == [.chest, .legs])
        #expect(MachineList.sections(rows, entry: \.entry, query: "treadmill").isEmpty)
    }

    // MARK: Nothing found → Add Machine…

    @Test func theTypedTextGoesWhereItBelongs() {
        let makers = Array(Set(Self.seeded.models.values.map(\.manufacturer))).sorted()
        func prefill(_ text: String, known: Bool = false) -> MachineList.Prefill {
            MachineList.prefill(for: text, manufacturers: makers, exerciseKnown: known)
        }
        #expect(prefill("nautilus") == .model("Nautilus"))
        #expect(prefill("Nautilis") == .model("Nautilus"), "a typo, the maker's own spelling")
        #expect(prefill("hammer") == .model("Hammer Strength"))
        #expect(prefill("hammer strength") == .model("Hammer Strength"))
        #expect(prefill("legend") == .model("Legend Fitness"))
        // Written together, as search reads them too (codex-review-04 #3).
        #expect(prefill("hammerstrength") == .model("Hammer Strength"))
        #expect(prefill("lifefitness") == .model("Life Fitness"))
        #expect(prefill("bodysolid") == .model("Body-Solid"))
        #expect(prefill("startrac") == .model("Star Trac"))
        #expect(hits("hammerstrength") == models(by: "Hammer Strength"))
        #expect(prefill("hammer", known: true) == .model("Hammer Strength"), "the Equipment sheet still takes a maker")
        #expect(prefill("chest") == .none, "a body part is not a machine's name")
        #expect(prefill("leg") == .none, "not Legend Fitness")
        #expect(prefill("plates") == .none)
        #expect(prefill("Cable") == .none)
        #expect(prefill("fitness") == .none, "several makers")
        #expect(prefill("Belt Squat 2") == .exercise("Belt Squat 2"))
        #expect(prefill("  Belt Squat  ") == .exercise("Belt Squat"))
        #expect(prefill("Belt Squat", known: true) == .none, "the Equipment sheet keeps its exercise")
        #expect(prefill("   ") == .none)
    }

    // MARK: From the store

    @Test func aMachinesEntryReadsWhatItsTapOffers() throws {
        let schema = WorkoutTrackerStore.schema
        let container = try ModelContainer(
            for: schema, configurations: [ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)])
        let context = ModelContext(container)
        let crossover = Exercise(id: CableStation.crossoverID, name: "Cable Crossover", muscleGroup: "Chest", isSeeded: true)
        let pushdown = Exercise(name: "Triceps Pushdown", muscleGroup: "Triceps", isSeeded: true)
        let curl = Exercise(name: "Wrist Roller", muscleGroup: "Forearms")
        let typed = Exercise(name: "Landmine Thing")
        let station = EquipmentModel(manufacturer: "Gym80", modelName: "3014 Chest Crossover Machine",
                                     exerciseIDs: [crossover.id], equipmentType: .cable, isSeeded: true)
        let gym = Gym(name: "Iron Temple")
        let pulley = MachineInstance(label: "Pulley", gym: gym, model: station)
        let homemade = MachineInstance(label: "Corner rig", gym: gym)
        homemade.recognizedExerciseIDs = [typed.id]
        let wrist = MachineInstance(label: "Wrist thing", gym: gym)
        wrist.recognizedExerciseIDs = [curl.id]
        for row in [crossover, pushdown, curl, typed] { context.insert(row) }
        context.insert(station); context.insert(gym)
        for machine in [pulley, homemade, wrist] { context.insert(machine) }
        // Every cable station also offers the pushdown (D93).
        context.insert(MachineExerciseLink(exerciseID: pushdown.id, everyCableStation: true))
        try context.save()

        let byID = ExerciseByID.resolve(try context.fetch(FetchDescriptor<Exercise>()))
        let stationWide = try MachineExerciseLinking(context: context).stationWideIDs()
        let entry = MachineListEntry(pulley, exercisesByID: byID, stationWide: stationWide)
        #expect(entry.group == .cableMultiUse)
        #expect(entry.words.contains("pushdown"), "the every-station exercise is searchable on it")
        #expect(entry.words.contains("arms") && entry.words.contains("triceps"))
        #expect(entry.words.contains("gym80") && entry.words.contains("crossover"))
        #expect(entry.words.contains("cable") && entry.words.contains("functional"), "both category names")
        #expect(MachineListEntry(homemade, exercisesByID: byID, stationWide: stationWide).group == .other)
        #expect(MachineListEntry(wrist, exercisesByID: byID, stationWide: stationWide).group == .arms)
        let landmine = MachineListEntry(homemade, exercisesByID: byID, stationWide: stationWide)
        #expect(MachineSearch(query: "landmine", among: [landmine]).matches(landmine))
    }
}
