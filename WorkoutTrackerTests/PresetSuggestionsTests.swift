import Foundation
import Testing

@testable import WorkoutTracker

// Exercise-presets 05 (D95): which preset names are suggested for which exercise. The user's complaint was a curl
// offered "Feet high" and a leg press offered grips; these pin the agreed table and sweep the whole catalog — every
// exercise alone and on every catalog machine that serves it, the path a scanned machine takes.

struct PresetSuggestionsTests {

    private typealias G = PresetSuggestions.Group

    private func groups(
        _ name: String, _ tags: [EquipmentTag] = [], muscle: String? = nil,
        machine: EquipmentCategory? = nil, free: EquipmentTag? = nil
    ) -> [G] {
        PresetSuggestions.groups(for: .init(
            name: name, tags: tags, muscleGroup: muscle, machineCategory: machine, freeWeightTag: free))
    }

    // MARK: - The agreed table

    @Test func legPressAndItsKinSuggestSingleDoubleLegThenFeet() {
        #expect(groups("Leg Press", [.machine], muscle: "Quads") == [.legs, .feet])
        #expect(groups("Hack Squat", [.machine], muscle: "Quads") == [.legs, .feet])
        #expect(groups("Leg Extension", [.machine], muscle: "Quads") == [.legs])
        #expect(groups("Seated Leg Curl", [.machine], muscle: "Hamstrings") == [.legs])
        #expect(groups("Standing Calf Raise", [.machine], muscle: "Calves") == [.legs])
        #expect(groups("Squat", [.barbell], muscle: "Quads") == [.feet])
    }

    @Test func aCurlSuggestsGripsAndOnACableTheAttachmentsFirst() {
        #expect(groups("Dumbbell Curl", [.dumbbell], muscle: "Biceps") == [.grip, .arms])
        // The catalog's curl is tagged cable; on a cable station, by name, or with no clue but the machine.
        #expect(groups("Machine Biceps Curl", [.machine, .cable], muscle: "Biceps") == [.attachment, .grip, .arms])
        #expect(groups("Cable Biceps Curl") == [.attachment, .grip, .arms], "a name the user typed")
        #expect(groups("Bayesian Curl", machine: .cable) == [.attachment, .grip, .arms], "a scanned cable station")
        #expect(groups("Preacher Curl", [.machine, .barbell], muscle: "Biceps") == [.grip, .arms])
    }

    @Test func pullsPushdownsPressesAndRaises() {
        #expect(groups("Lat Pulldown", [.machine, .cable], muscle: "Back") == [.attachment, .grip, .arms])
        #expect(groups("T-Bar Row", [.machine], muscle: "Back") == [.grip, .arms])
        #expect(groups("Pull-Ups") == [.grip, .arms], "hyphen and plural read as \"pull up\"")
        #expect(groups("Triceps Pushdown", [.cable], muscle: "Triceps") == [.attachment, .arms])
        #expect(groups("Seated Chest Press", [.machine], muscle: "Chest") == [.grip, .arms])
        #expect(groups("Bench Press", [.barbell], muscle: "Chest") == [.grip, .bench])
        #expect(groups("Dumbbell Bench Press", [.dumbbell], muscle: "Chest") == [.grip, .bench])
        #expect(groups("Incline Bench Press", [.barbell], muscle: "Chest") == [.grip, .arms],
                "the angle is already in the exercise")
        #expect(groups("Lateral Raise", [.machine], muscle: "Shoulders") == [.arms])
        #expect(groups("Cable Crossover", [.cable], muscle: "Chest") == [.arms, .attachment])
    }

    @Test func movementsWithoutACommonVariationPutNothingFirst() {
        for name in ["Abdominal Crunch", "Back Extension", "Sled Push", "Neck Machine", "Hanging Knee Raise",
                     "Grip Trainer", "Jammer Press", "Torso Rotation"] {
            #expect(groups(name, [.machine]).isEmpty, "\(name)")
        }
        #expect(groups("Ab Coaster", [.machine], muscle: "Core").isEmpty, "an unknown core name: no guessed grips")
    }

    @Test func anUnknownNameFallsBackToItsBodyHalf() {
        #expect(groups("Lat Prayer", [.machine], muscle: "Back") == [.grip, .arms])
        #expect(groups("Lat Prayer", [.cable], muscle: "Back") == [.attachment, .grip, .arms])
        #expect(groups("Frog Pump", [], muscle: "Glutes") == [.legs])
        // A lower-body exercise named like an arm one, on a cable: legs, and no handles for an ankle strap.
        #expect(groups("Cable Kickback", [.cable], muscle: "Glutes") == [.legs])
    }

    @Test func wordsMatchWhole() {
        #expect(PresetSuggestions.normalized("Pull-Ups") == " pull up ")
        #expect(PresetSuggestions.normalized("  Leg  Presses ") == " leg press ")
        // "row" must not match inside "Arrow", nor "ab" inside "Lab".
        #expect(groups("Arrow Thing", [.machine], muscle: "Chest") == [.grip, .arms])
        #expect(!groups("Lab Press", [.machine], muscle: "Chest").isEmpty)
    }

    // MARK: - Offers

    @Test func presetsAlreadyThereAreNotSuggestedAgainAndTheRestIsUnderMore() {
        let clues = PresetSuggestions.Clues(name: "Leg Press", tags: [.machine], muscleGroup: "Quads")
        let result = PresetSuggestions.suggest(for: clues, existing: ["single LEG", "Feet  High"])
        #expect(result.primary.map(\.group) == [.legs, .feet])
        #expect(result.primary[0].names == ["Double leg"])
        #expect(result.primary[1].names == ["Feet low", "Feet wide", "Feet narrow"])
        #expect(Set(result.more.compactMap(\.group)) == [.arms, .grip, .attachment, .bench])
        let all = (result.primary + result.more).flatMap(\.names)
        #expect(all.count == Set(all.map { $0.lowercased() }).count, "no name twice")
    }

    @Test func theUsersOwnNamesFromSimilarExercisesComeFirst() {
        let row = PresetSuggestions.Clues(name: "Seated Row", tags: [.machine, .cable], muscleGroup: "Back")
        let elsewhere: [(name: String, clues: PresetSuggestions.Clues)] = [
            ("Close grip", .init(name: "Lat Pulldown", tags: [.cable], muscleGroup: "Back")),
            ("Seat 4", .init(name: "Leg Press", tags: [.machine], muscleGroup: "Quads")),
            ("Wide grip", .init(name: "Lat Pulldown", tags: [.cable], muscleGroup: "Back")),
            ("close GRIP", .init(name: "T-Bar Row", tags: [.machine], muscleGroup: "Back")),
        ]
        let result = PresetSuggestions.suggest(for: row, existing: [], usedElsewhere: elsewhere)
        #expect(result.primary.first?.group == nil)
        #expect(result.primary.first?.names == ["Close grip"],
                "a leg press name is not a row's; a stock name stays in its group; no duplicates")
        #expect(result.primary.dropFirst().map(\.group) == [.attachment, .grip, .arms])
    }

    @Test func nothingFirstMeansEveryGroupUnderMore() {
        let result = PresetSuggestions.suggest(
            for: .init(name: "Abdominal Crunch", tags: [.machine], muscleGroup: "Core"), existing: [])
        #expect(result.primary.isEmpty)
        #expect(result.more.compactMap(\.group) == G.allCases)
    }

    // MARK: - The whole catalog, alone and on every machine (a scanned machine's path)

    @Test func everyCatalogExerciseOnEveryCatalogMachineGetsASaneOffer() throws {
        let catalog = try SeedCatalog.bundled()
        let byID = Dictionary(uniqueKeysWithValues: catalog.exercises.map { ($0.id, $0) })
        var pairs: [(SeedExercise, EquipmentCategory?)] = catalog.exercises.map { ($0, nil) }
        for model in catalog.equipmentModels {
            for id in model.exerciseIDs { if let exercise = byID[id] { pairs.append((exercise, model.equipmentType)) } }
        }
        #expect(pairs.count > catalog.exercises.count)
        let lower: Set<String> = ["Quads", "Hamstrings", "Glutes", "Calves", "Hips"]
        let none: Set<String> = ["Core", "Neck", "Full Body"]
        for (exercise, category) in pairs {
            let clues = PresetSuggestions.Clues(
                name: exercise.name, tags: exercise.equipmentTypeTags, muscleGroup: exercise.muscleGroup,
                machineCategory: category)
            let fitting = PresetSuggestions.groups(for: clues)
            let label = "\(exercise.name) on \(category?.rawValue ?? "no machine")"
            #expect(fitting.count == Set(fitting).count, "\(label)")
            if let muscle = exercise.muscleGroup, lower.contains(muscle) {
                #expect(fitting.allSatisfy { [.legs, .feet].contains($0) }, "lower body gets no grips: \(label)")
            } else if !fitting.isEmpty, !exercise.name.contains("Deadlift") { // a hinge filed under Back: stance
                #expect(!fitting.contains(.legs) && !fitting.contains(.feet), "upper body gets no feet: \(label)")
            }
            if let muscle = exercise.muscleGroup, none.contains(muscle) {
                #expect(fitting.isEmpty, "\(label)")
            }
            if category == .cable, !fitting.isEmpty, !lower.contains(exercise.muscleGroup ?? "") {
                #expect(fitting.contains(.attachment), "a cable station offers its attachments: \(label)")
            }
            // Nothing is lost: every stock name is offered somewhere, once.
            let result = PresetSuggestions.suggest(for: clues, existing: [])
            let names = (result.primary + result.more).flatMap(\.names)
            #expect(Set(names) == Set(G.allCases.flatMap(\.names)), "\(label)")
            #expect(names.count == Set(names).count, "\(label)")
        }
    }
}
