import Foundation
import SwiftData

// A lived-in store for the Floodlight redesign's captures: one gym, three templates, and two
// weeks of finished workouts relative to today, so "This week", the template tiles' last-run
// dates and History show real content in the simulator (which has no past). Requires
// `-uiTestReset` too (`WorkoutTrackerStore.fixtureIsEnabled`), so it can never seed a real store.

enum DesignSampleFixture {
    static let launchArgument = "-uiTestDesignSample"

    static var isEnabled: Bool {
        WorkoutTrackerStore.fixtureIsEnabled(launchArgument)
    }

    /// With `-uiTestDesignLive` too: Push Day is running at Iron Temple, 18 minutes in, with two
    /// sets logged on the chest press and a rest counting down (the live workout's captures).
    static let liveArgument = "-uiTestDesignLive"
    /// With `-uiTestDesignLiveEmpty` instead: an empty workout just started at Iron Temple.
    static let emptyLiveArgument = "-uiTestDesignLiveEmpty"
    /// With `-uiTestDesignLive` too: a barbell Bench Press on a 45 lb bar — 90 lb × 10 five days
    /// ago, and today a logged 102.5 lb × 10, a bar-mode new best (the receipt's bar annotation).
    static let barBestArgument = "-uiTestDesignBarBest"
    /// With `-uiTestDesignHistory` too (ticket 05, History's captures): weights climb session by
    /// session (new bests), the newest workout carries a heart-rate series with time in zones,
    /// Pull Day three days ago has a note, Leg Day nine days ago logs its calf raise in kg
    /// ("kg + lb"), and Pull Day eleven days ago is marked edited.
    static let historyArgument = "-uiTestDesignHistory"
    /// With `-uiTestDesignGyms` too (ticket 06, the Gyms captures): Iron Temple gets the machines
    /// the Pull and Leg Day templates use (so their history lands on them), a cable station, a
    /// machine with no model, a kg override and a deleted machine; Hotel Gym (New York) has one
    /// visit; Gangnam Fitness is deleted.
    static let gymsArgument = "-uiTestDesignGyms"
    /// With `-uiTestDesignExercises` too (ticket 08, the Exercises captures): the chest press gets
    /// two presets and two "Whole Body" workouts (5 and 2 days ago) log it with Narrow grip — a second
    /// variation — beside an assisted pull-up (less assistance each time, a new best), a dip with
    /// added weight, and a user-made Landmine Press (Shoulders, barbell).
    static let exercisesArgument = "-uiTestDesignExercises"
    /// With `-uiTestDesignSettings` too (ticket 09, the Settings captures): a measured maximum of
    /// 185 bpm (the zone ramp), a one-time dumbbell history note, an export completed five days ago
    /// as CSV (so the Export screen has workouts before and after its mark), and two short extra
    /// workouts yesterday (three that day: the tally's stacked marks). The app also
    /// turns on two of the three AI permissions (`WorkoutTrackerApp`).
    static let settingsArgument = "-uiTestDesignSettings"
    /// With `-uiTestDesignProgress` too (public beta ticket 16, the Progress captures): five outdoor runs and three
    /// rows over two weeks (GPS and phone-motion distances, heart rate on most), and four pinned charts — the chest
    /// press and the leg press (Most used, Best set) and both activities (Distance). Pair it with
    /// `-uiTestDesignHistory` so the lifts climb.
    static let progressArgument = "-uiTestDesignProgress"
    /// With `-uiTestDesignMachines` too (live-workout 03, the chart by machine): the chest press has more history on
    /// two machines — Chest Press 2 at Iron Temple 22 days ago, and the same model, "Chest Press", at Hotel Gym
    /// (New York) 20 and 16 days ago, heavier — so the chart's selector lists both machines and All machines.
    static let machinesArgument = "-uiTestDesignMachines"
    /// Tester feedback 04 (D93): two exercises of the user's own, "Face Pull" and "External Rotation" (Shoulders,
    /// Cable) — the tester's cases — on no machine yet, so a test can type one at the Cable Station.
    static let machineLinksArgument = "-uiTestDesignMachineLinks"
    /// Scan unknown machine 02 (D98): machines added the D96 way — typed, no catalog model — at the sample gym: "Hammer"
    /// (Leg Extension) and "Nautilus" (Machine Shoulder Press), one exercise each, and "Hammer Strength" (Lat Pulldown,
    /// Seated Row), a station. With `-uiTestDesignLive` the live Machine Shoulder Press is on Nautilus.
    static let typedMachinesArgument = "-uiTestDesignTypedMachines"
    /// Machine updates 04 (D102): a long list at the sample gym — fifteen more catalog machines from six makers in every
    /// group (a cable station, a Smith rack, a cable lat pulldown) and "Grip Station", which has no exercise (Other) —
    /// for the grouped lists' captures and tests.
    static let manyMachinesArgument = "-uiTestDesignManyMachines"
    static let manyMachines: [(label: String, manufacturer: String, model: String)] = [
        ("MTS Chest Press", "Hammer Strength", "MTS Iso-Lateral Chest Press"),
        ("Plate-Loaded Row", "Hammer Strength", "Plate-Loaded Seated Row"),
        ("Hack Squat", "Hammer Strength", "Plate Loaded Hack Squat"),
        ("Impact Shoulder Press", "Nautilus", "Impact Shoulder Press"),
        ("Impact Leg Press", "Nautilus", "Impact Seated Leg Press"),
        ("Inspiration Chest Press", "Nautilus", "Inspiration Chest Press"),
        ("Selection Lat Pulldown", "Technogym", "Selection 900 Lat Pulldown"),
        ("Dual Pulley", "Technogym", "Cable Stations Dual Adjustable Pulley"),
        ("Insignia Biceps Curl", "Life Fitness", "Insignia Series Biceps Curl"),
        ("Triceps Extension", "Life Fitness", "Insignia Series Triceps Extension"),
        ("Ab Crunch", "Life Fitness", "Insignia Series Abdominal"),
        ("Torso Rotation", "Life Fitness", "Insignia Series Torso Rotation"),
        ("Smith Rack", "Life Fitness", "Axiom Series Smith Rack"),
        ("MG-921 Pulldown", "Matrix", "MG-921 Lat Pulldown"),
        ("Eagle Arm Curl", "Cybex", "Eagle NX Arm Curl"),
    ]
    /// Gym logging 03: the plate-loaded Incline Press was last used two days ago, logged as plates on one side: 45 × 10, 45 × 8
    /// and 47.5 × 6 (lb). Without this its history is 55 × 10 and 55 × 8, logged as totals.
    static let perSideArgument = "-uiTestDesignPerSide"
    /// Instead: the sample's sets are from before the app asked, one side or both.
    static let oldPlatesArgument = "-uiTestDesignOldPlates"
    static var perSideIsEnabled: Bool {
        isEnabled && ProcessInfo.processInfo.arguments.contains(perSideArgument)
    }
    static var manyMachinesIsEnabled: Bool {
        isEnabled && ProcessInfo.processInfo.arguments.contains(manyMachinesArgument)
    }
    static var typedMachinesIsEnabled: Bool {
        isEnabled && ProcessInfo.processInfo.arguments.contains(typedMachinesArgument)
    }
    static var machinesIsEnabled: Bool {
        isEnabled && ProcessInfo.processInfo.arguments.contains(machinesArgument)
    }
    static var progressIsEnabled: Bool {
        isEnabled && ProcessInfo.processInfo.arguments.contains(progressArgument)
    }

    /// The Progress captures' cardio: (days ago, activity, km, active minutes, average bpm, distance source).
    static let progressCardio: [(daysAgo: Int, activity: CardioActivity, km: Double, minutes: Double, bpm: Int?,
                                 source: CardioDistanceSource)] = [
        (13, .outdoorRun, 4.0, 25.5, 148, .gps), (10, .outdoorRun, 4.4, 27.0, 151, .gps),
        (8, .outdoorRun, 4.2, 25.0, nil, .gps), (5, .outdoorRun, 4.8, 28.4, 150, .gps),
        (2, .outdoorRun, 5.2, 29.7, 152, .gps),
        (12, .rowing, 2.0, 11.0, 138, .phoneMotion), (6, .rowing, 2.2, 11.5, 141, .phoneMotion),
        (4, .rowing, 2.4, 12.0, 142, .phoneMotion),
    ]

    /// The Progress captures' cardio workouts (`-uiTestDesignProgress`).
    static func seedProgress(in context: ModelContext, now: Date = .now) throws {
        let calendar = Calendar.current
        for item in progressCardio {
            guard let day = calendar.date(byAdding: .day, value: -item.daysAgo, to: now) else { continue }
            let start = calendar.date(bySettingHour: 7, minute: 30, second: 0, of: day) ?? day
            let seconds = item.minutes * 60
            let workout = Workout(startedAt: start, finishedAt: start.addingTimeInterval(seconds + 120))
            context.insert(workout)
            let segment = CardioSegment(activity: item.activity, order: 0, workout: workout, at: start, unit: .km)
            context.insert(segment)
            segment.accumulatedActiveSeconds = seconds
            segment.activeStartedAt = nil
            segment.endedAt = start.addingTimeInterval(seconds)
            segment.lastCheckpointAt = start.addingTimeInterval(seconds)
            segment.automaticDistanceMeters = item.km * 1_000
            segment.distanceSourceRawValue = item.source.rawValue
            if let bpm = item.bpm {
                segment.heartRateCount = 100
                segment.heartRateTotal = bpm * 100
                segment.averageHeartRate = bpm
            }
        }
        try context.save()
    }

    /// The pins the Progress captures open on.
    static func progressPins(exercises: [Exercise]) -> [ProgressPin] {
        func lift(_ name: String) -> ProgressPin? {
            exercises.first { $0.name == name }.map {
                ProgressPin(subject: .lift(exerciseID: $0.id, variation: .mostUsed), metric: .bestSet)
            }
        }
        return [
            lift("Seated Chest Press"),
            ProgressPin(subject: .cardio(activity: CardioActivity.outdoorRun.rawValue), metric: .distance),
            lift("Leg Press"),
            ProgressPin(subject: .cardio(activity: CardioActivity.rowing.rawValue), metric: .distance),
        ].compactMap { $0 }
    }

    /// With `-uiTestPersonalDetails` too (nutrition N3, the goals captures): 176.4 lb (80 kg), 5 ft 11 in, born 30
    /// years ago (Mar 14), male — so a goal exists, calculated (2,759 cal, as `NutritionGoalsTests`' first example,
    /// give or take the height's inch rounding).
    static let personalDetailsArgument = "-uiTestPersonalDetails"
    static var personalDetailsIsEnabled: Bool {
        isEnabled && ProcessInfo.processInfo.arguments.contains(personalDetailsArgument)
    }

    static func seedPersonalDetails(in context: ModelContext, now: Date = .now) throws {
        let preferences = try AppPreferences.canonical(in: context)
        preferences.setHeight(value: 71, unit: .inches)
        let calendar = Calendar.current
        let year = calendar.component(.year, from: now) - 30
        let birthday = calendar.date(from: DateComponents(year: year, month: 3, day: 14))!
        preferences.birthDate = birthday <= calendar.date(byAdding: .year, value: -30, to: now)! ? birthday
            : calendar.date(byAdding: .year, value: -1, to: birthday)!
        preferences.sex = .male
        context.insert(BodyWeightEntry(measuredAt: now.addingTimeInterval(-3_600), value: 176.4, unit: .lb))
        try context.save()
        try NutritionGoalStore.update(in: context, now: now)
    }

    static var settingsIsEnabled: Bool {
        isEnabled && ProcessInfo.processInfo.arguments.contains(settingsArgument)
    }

    /// The Settings captures' preferences and last export (`-uiTestDesignSettings`).
    static func seedSettings(in context: ModelContext, now: Date = .now, defaults: UserDefaults = .standard) throws {
        let preferences = try AppPreferences.canonical(in: context)
        preferences.measuredMaxHeartRate = 185
        preferences.dumbbellHistoryMovedSets = 6
        preferences.dumbbellHistoryMovedAt = Calendar.current.date(byAdding: .day, value: -24, to: now)
        let yesterday = Calendar.current.date(byAdding: .day, value: -1, to: Calendar.current.startOfDay(for: now))!
        for hour in [7.0, 12.5] {
            let start = yesterday.addingTimeInterval(hour * 3600)
            context.insert(Workout(startedAt: start, finishedAt: start.addingTimeInterval(20 * 60), name: "Mobility"))
        }
        try context.save()
        let exported = Calendar.current.date(byAdding: .day, value: -5, to: Calendar.current.startOfDay(for: now))!
            .addingTimeInterval(20 * 3600 + 14 * 60)
        ExportRecord.write(ExportRecord(date: exported, format: .csv), defaults)
    }

    static var exercisesIsEnabled: Bool {
        isEnabled && ProcessInfo.processInfo.arguments.contains(exercisesArgument)
    }
    static var gymsIsEnabled: Bool {
        isEnabled && ProcessInfo.processInfo.arguments.contains(gymsArgument)
    }
    static var historyIsEnabled: Bool {
        isEnabled && ProcessInfo.processInfo.arguments.contains(historyArgument)
    }
    static var liveIsEnabled: Bool {
        isEnabled && ProcessInfo.processInfo.arguments.contains(liveArgument)
    }

    /// Machines at the gym: label, catalog model (manufacturer, model name), the exercise it serves.
    static let machines: [(label: String, manufacturer: String, model: String, exercise: String)] = [
        ("Chest Press 2", "Life Fitness", "Insignia Series Chest Press", "Seated Chest Press"),
        ("Incline Press", "Hammer Strength", "Iso-Lateral Incline Press", "Incline Chest Press"),
    ]

    static let gymName = "Iron Temple"

    /// The Gyms captures' extra machines at Iron Temple (`-uiTestDesignGyms`).
    static let gymMachines: [(label: String, manufacturer: String, model: String, exercise: String)] = [
        ("Lat Pulldown", "Life Fitness", "Insignia Series Pulldown", "Lat Pulldown"),
        ("Seated Row", "Life Fitness", "Insignia Series Row", "Seated Row"),
        ("Pec Deck", "Life Fitness", "Insignia Series Pectoral Fly/Rear Deltoid", "Rear Delt Fly"),
        ("Cable Station", "Life Fitness", "Dual Adjustable Pulley", "Triceps Pushdown"),
        ("Leg Press", "Life Fitness", "Plate Loaded Linear Leg Press", "Leg Press"),
        ("Leg Extension", "Life Fitness", "Insignia Series Leg Extension", "Leg Extension"),
        ("Seated Leg Curl", "Life Fitness", "Insignia Series Seated Leg Curl", "Seated Leg Curl"),
        ("Calf Raise", "Life Fitness", "Insignia Series Calf Extension", "Calf Raise"),
    ]

    /// Template name → seeded exercise names, in order.
    static let templates: [(name: String, exercises: [String])] = [
        ("Push Day", ["Seated Chest Press", "Incline Chest Press", "Machine Shoulder Press", "Lateral Raise", "Triceps Pushdown"]),
        ("Pull Day", ["Lat Pulldown", "Seated Row", "Rear Delt Fly", "Dumbbell Curl"]),
        ("Leg Day", ["Leg Press", "Leg Extension", "Seated Leg Curl", "Calf Raise"]),
    ]

    /// Finished workouts: days before today, template, minutes, (weight lb, reps) per working set.
    static let sessions: [(daysAgo: Int, template: String, minutes: Int)] = [
        (3, "Pull Day", 77), (1, "Leg Day", 55),
        (7, "Push Day", 62), (9, "Leg Day", 58), (11, "Pull Day", 70), (12, "Push Day", 49),
    ]

    /// Idempotent: a store that already holds a workout is left alone.
    /// `launchVariants: false` seeds the base sample only, whatever the launch arguments say — the guided tour's
    /// in-memory world (public beta ticket 02) must never get the live workout (it would be auto-opened and drive
    /// HealthKit, the Live Activity and notifications) or the Settings extras.
    static func seed(in context: ModelContext, now: Date = .now, launchVariants: Bool = true) throws {
        let gymsIsEnabled = launchVariants && Self.gymsIsEnabled
        let exercisesIsEnabled = launchVariants && Self.exercisesIsEnabled
        let historyIsEnabled = launchVariants && Self.historyIsEnabled
        let liveIsEnabled = launchVariants && Self.liveIsEnabled
        let machinesIsEnabled = launchVariants && Self.machinesIsEnabled
        let isEnabled = launchVariants && Self.isEnabled
        guard try context.fetch(FetchDescriptor<Workout>()).isEmpty else { return }
        let exercises = try context.fetch(FetchDescriptor<Exercise>())
        func exercise(_ name: String) -> Exercise? { exercises.first { $0.name == name } }

        let gym = Gym(name: gymName, city: "Seoul", defaultUnit: .lb)
        context.insert(gym)

        let models = try context.fetch(FetchDescriptor<EquipmentModel>())
        var machineFor: [String: MachineInstance] = [:]
        for spec in machines + (gymsIsEnabled ? gymMachines : []) {
            let model = models.first { $0.manufacturer == spec.manufacturer && $0.modelName == spec.model }
            let machine = MachineInstance(label: spec.label, gym: gym, model: model)
            context.insert(machine)
            if let exercise = exercise(spec.exercise) {
                machineFor[spec.exercise] = machine
                // The gym remembers the machine, so a template start resolves to it (D1/D6).
                context.insert(GymExerciseMemory(gymID: gym.id, exerciseID: exercise.id, machineID: machine.id))
            }
        }

        var byName: [String: WorkoutTemplate] = [:]
        for (name, names) in templates {
            let template = WorkoutTemplate(name: name)
            context.insert(template)
            for (order, exerciseName) in names.enumerated() {
                guard let exercise = exercise(exerciseName) else { continue }
                let item = TemplateItem(order: order, targetRepsBySet: [10, 8, 8], exercise: exercise)
                item.template = template
                context.insert(item)
            }
            byName[name] = template
        }

        let calendar = Calendar.current
        let oldPlates = isEnabled && ProcessInfo.processInfo.arguments.contains(oldPlatesArgument)
        for (daysAgo, templateName, minutes) in sessions {
            guard let template = byName[templateName],
                  let day = calendar.date(byAdding: .day, value: -daysAgo, to: now) else { continue }
            let start = calendar.date(bySettingHour: 18, minute: 10, second: 0, of: day) ?? day
            let workout = Workout(startedAt: start, sourceTemplateID: template.id,
                                  sourceTemplateName: template.name, snapshotGymName: gym.name, gym: gym)
            workout.finishedAt = start.addingTimeInterval(Double(minutes) * 60)
            context.insert(workout)
            if historyIsEnabled { decorate(workout, daysAgo: daysAgo, minutes: minutes) }
            let names = templates.first { $0.name == templateName }?.exercises ?? []
            for (order, name) in names.enumerated() {
                guard let exercise = exercise(name) else { continue }
                let machine = machineFor[name]
                let entry = ExerciseEntry(
                    order: order, workout: workout, exercise: exercise, machine: machine, snapshotCapturedAt: start,
                    snapshotExerciseID: exercise.id, snapshotMachineID: machine?.id, snapshotModelID: machine?.model?.id,
                    snapshotGymID: gym.id, snapshotLoadType: exercise.loadType,
                    snapshotExerciseName: exercise.name, snapshotMachineLabel: machine?.label,
                    snapshotModelName: machine?.model?.displayName, snapshotGymName: gym.name)
                context.insert(entry)
                // History captures: 5 lb more every few days, so newer sessions set new bests.
                let bump = historyIsEnabled ? Double((12 - daysAgo) / 3) * 5 : 0
                let base = 40.0 + Double(order * 15) + bump
                // One exercise logged in kg ("kg + lb" on its row).
                let inKg = historyIsEnabled && daysAgo == 9 && name == "Calf Raise"
                let rows: [(SetType, Double, Int)] = order == 0
                    ? [(.warmup, base * 0.5, 12), (.working, base, 10), (.working, base + 5, 8)]
                    : [(.working, base, 10), (.working, base, 8)]
                for (index, row) in rows.enumerated() {
                    let value = inKg ? (row.1 / 2.2).rounded() : row.1
                    let unit: WeightUnit = inKg ? .kg : .lb
                    let set = SetRecord(
                        order: index, type: row.0, reps: row.2, weightValue: value, weightUnit: unit,
                        normalizedKg: WeightMath.normalizedKg(value: value, unit: unit),
                        completedAt: start.addingTimeInterval(Double(order * 600 + index * 150)))
                    if machine?.shownEquipmentType == .plateLoaded, !oldPlates { set.weightEntry = .total }
                    set.entry = entry
                    context.insert(set)
                }
            }
        }
        if gymsIsEnabled { try addGymsExtras(to: gym, machines: machineFor, models: models, now: now, in: context) }
        if manyMachinesIsEnabled {
            for spec in manyMachines {
                let model = models.first { $0.manufacturer == spec.manufacturer && $0.modelName == spec.model }
                context.insert(MachineInstance(label: spec.label, gym: gym, model: model))
            }
            let grip = MachineInstance(label: "Grip Station", gym: gym)
            grip.equipmentType = .bodyweight
            context.insert(grip)
        }
        if exercisesIsEnabled {
            addExercisesExtras(at: gym, machines: machineFor, exercise: exercise, now: now, in: context)
        }
        if machinesIsEnabled, let press = exercise("Seated Chest Press") {
            try addMachinesExtras(press, at: gym, machine: machineFor["Seated Chest Press"], now: now, in: context)
        }
        try context.save()
        if launchVariants && isEnabled && ProcessInfo.processInfo.arguments.contains(machineLinksArgument) {
            for name in ["Face Pull", "External Rotation"] {
                context.insert(Exercise(name: name, loadType: .weighted, equipmentTypeTags: [.cable],
                                        muscleGroup: "Shoulders", isSeeded: false))
            }
            try context.save()
        }
        try GymSelection.remember(gym, in: context)
        let typed = launchVariants && typedMachinesIsEnabled ? try addTypedMachines(at: gym, exercise: exercise, in: context) : [:]
        let barBest = launchVariants && ProcessInfo.processInfo.arguments.contains(barBestArgument)
            ? exercise("Bench Press") : nil
        if liveIsEnabled, let bench = barBest {
            try logBench(bench, perSide: "22.5", at: gym, on: now.addingTimeInterval(-5 * 86_400), in: context)
        }
        if launchVariants, perSideIsEnabled, let incline = exercise("Incline Chest Press"), let machine = machineFor["Incline Chest Press"] {
            try logPerSide(incline, on: machine, at: gym, date: now.addingTimeInterval(-2 * 86_400), in: context)
        }
        if liveIsEnabled, let push = byName["Push Day"] {
            try startLive(push, at: gym, now: now, in: context)
            if let nautilus = typed["Nautilus"], let live = try context.fetch(
                FetchDescriptor<Workout>(predicate: #Predicate { $0.finishedAt == nil })).first,
               let entry = WorkoutSession.orderedEntries(of: live).first(where: { $0.exercise?.name == "Machine Shoulder Press" }) {
                try WorkoutSession(context: context).chooseEquipment(for: entry, machine: nautilus, freeWeightTag: nil)
            }
            if let bench = barBest, let live = try context.fetch(
                FetchDescriptor<Workout>(predicate: #Predicate { $0.finishedAt == nil })).first {
                try logBench(bench, perSide: "28.75", into: live, at: gym, on: now.addingTimeInterval(-60), in: context)
            }
        } else if isEnabled && ProcessInfo.processInfo.arguments.contains(emptyLiveArgument) {
            // An empty workout just started at the gym (the "Recent at" state).
            _ = try WorkoutSession(context: context).startWorkout(at: gym, on: now.addingTimeInterval(-40))
            try context.save()
        }
    }

    /// The Gyms captures' extras: a kg override, a machine with no model, a deleted machine, a
    /// second gym with one finished visit, and a deleted gym.
    private static func addGymsExtras(to gym: Gym, machines: [String: MachineInstance], models: [EquipmentModel],
                                      now: Date, in context: ModelContext) throws {
        machines["Calf Raise"]?.defaultUnit = .kg
        context.insert(MachineInstance(label: "Biceps Curl", gym: gym))
        let oldRow = models.first { $0.manufacturer == "Life Fitness" && $0.modelName == "Plate Loaded Row" }
        context.insert(MachineInstance(label: "Old Row", archived: true, gym: gym, model: oldRow))
        let hotel = Gym(name: "Hotel Gym", city: "New York")
        context.insert(hotel)
        let calendar = Calendar.current
        if let day = calendar.date(byAdding: .day, value: -24, to: now) {
            let start = calendar.date(bySettingHour: 7, minute: 30, second: 0, of: day) ?? day
            let visit = Workout(startedAt: start, snapshotGymName: hotel.name, gym: hotel)
            visit.finishedAt = start.addingTimeInterval(40 * 60)
            context.insert(visit)
        }
        context.insert(Gym(name: "Gangnam Fitness", city: "Seoul", defaultUnit: .kg, archived: true))
    }

    /// The Exercises captures' extras (`-uiTestDesignExercises`).
    private static func addExercisesExtras(at gym: Gym, machines: [String: MachineInstance],
                                           exercise: (String) -> Exercise?, now: Date, in context: ModelContext) {
        guard let press = exercise("Seated Chest Press") else { return }
        let narrow = ExercisePreset(name: "Narrow grip", order: 0, exercise: press)
        let wide = ExercisePreset(name: "Wide grip", order: 1, exercise: press)
        context.insert(narrow)
        context.insert(wide)
        let landmine = Exercise(name: "Landmine Press", loadType: .weighted, equipmentTypeTags: [.barbell],
                                muscleGroup: "Shoulders", isSeeded: false)
        context.insert(landmine)
        // (days ago, [(exercise, preset, machine, sets as (weight lb, reps))])
        let pull = exercise("Assisted Pull-Up"), dip = exercise("Dip")
        let days: [(Int, [(Exercise?, ExercisePreset?, MachineInstance?, [(Double, Int)])])] = [
            (5, [(press, narrow, machines["Seated Chest Press"], [(85, 10), (85, 10)]),
                 (pull, nil, nil, [(40, 8), (40, 8)]), (dip, nil, nil, [(10, 8), (0, 12)])]),
            (2, [(press, narrow, machines["Seated Chest Press"], [(90, 10), (90, 10), (90, 9)]),
                 (pull, nil, nil, [(35, 8), (25, 8)]), (dip, nil, nil, [(15, 8)]),
                 (landmine, nil, nil, [(45, 10), (50, 8)])]),
        ]
        let calendar = Calendar.current
        for (daysAgo, entries) in days {
            guard let day = calendar.date(byAdding: .day, value: -daysAgo, to: now) else { continue }
            let start = calendar.date(bySettingHour: 7, minute: 0, second: 0, of: day) ?? day
            let workout = Workout(startedAt: start, name: "Whole Body", snapshotGymName: gym.name, gym: gym)
            workout.finishedAt = start.addingTimeInterval(50 * 60)
            context.insert(workout)
            for (order, item) in entries.enumerated() {
                guard let lift = item.0 else { continue }
                let machine = item.2
                let entry = ExerciseEntry(
                    order: order, workout: workout, exercise: lift, machine: machine, preset: item.1,
                    snapshotCapturedAt: start, snapshotExerciseID: lift.id, snapshotMachineID: machine?.id,
                    snapshotModelID: machine?.model?.id, snapshotGymID: gym.id, snapshotLoadType: lift.loadType,
                    snapshotFreeWeightTag: machine == nil ? lift.equipmentTypeTags.first : nil,
                    snapshotExerciseName: lift.name, snapshotMachineLabel: machine?.label,
                    snapshotModelName: machine?.model?.displayName, snapshotGymName: gym.name,
                    snapshotPresetID: item.1?.id, snapshotPresetName: item.1?.name)
                context.insert(entry)
                for (index, row) in item.3.enumerated() {
                    let set = SetRecord(
                        order: index, type: .working, reps: row.1, weightValue: row.0, weightUnit: .lb,
                        normalizedKg: WeightMath.normalizedKg(value: row.0, unit: .lb),
                        completedAt: start.addingTimeInterval(Double(order * 600 + index * 150)))
                    set.entry = entry
                    context.insert(set)
                }
            }
        }
    }

    /// History captures: the newest workout's sensor data, a note, an edit mark.
    private static func decorate(_ workout: Workout, daysAgo: Int, minutes: Int) {
        switch daysAgo {
        case 1:
            let interval = HeartRateSeriesMath.defaultIntervalSeconds
            let full = HeartRateHistoryFixture.folded(intervalSeconds: interval)
            let count = min(full.mean.count, minutes * 60 / interval)
            let mean = Array(full.mean.prefix(count))
            let present = mean.filter { $0 > 0 }
            workout.heartRateSeries = mean
            workout.heartRateSeriesLow = Array(full.low.prefix(count))
            workout.heartRateSeriesHigh = Array(full.high.prefix(count))
            workout.heartRateSeriesIntervalSeconds = interval
            workout.averageHeartRate = present.isEmpty ? nil : present.reduce(0, +) / present.count
            workout.maxHeartRate = workout.heartRateSeriesHigh.max()
            workout.zoneSeconds = HeartRateHistoryFixture.zoneSeconds(of: mean, intervalSeconds: interval)
            workout.activeEnergyKilocalories = 318
            workout.basalEnergyKilocalories = 92
        case 3:
            workout.notes = "Rows felt strong. Last curl set was a grind."
        case 11:
            workout.historyEditedAt = workout.finishedAt?.addingTimeInterval(86_400)
        default:
            break
        }
    }

    /// The chart-by-machine captures' extras (`-uiTestDesignMachines`): the chest press on a second machine of the
    /// same model at Hotel Gym (heavier — another machine's numbers), and once more on Chest Press 2.
    private static func addMachinesExtras(_ press: Exercise, at gym: Gym, machine: MachineInstance?, now: Date,
                                          in context: ModelContext) throws {
        let hotelName = "Hotel Gym"
        let hotel = try context.fetch(FetchDescriptor<Gym>()).first { $0.name == hotelName }
            ?? Gym(name: hotelName, city: "New York", defaultUnit: .lb)
        if hotel.modelContext == nil { context.insert(hotel) }
        let away = MachineInstance(label: "Chest Press", gym: hotel, model: machine?.model)
        context.insert(away)
        let calendar = Calendar.current
        // (days ago, gym, machine, (weight lb, reps) per working set)
        let days: [(Int, Gym, MachineInstance?, [(Double, Int)])] = [
            (22, gym, machine, [(35, 10), (40, 8)]),
            (20, hotel, away, [(60, 10), (65, 8)]),
            (16, hotel, away, [(65, 10), (70, 8)]),
        ]
        for (daysAgo, place, used, sets) in days {
            guard let day = calendar.date(byAdding: .day, value: -daysAgo, to: now) else { continue }
            let start = calendar.date(bySettingHour: 7, minute: 30, second: 0, of: day) ?? day
            let workout = Workout(startedAt: start, snapshotGymName: place.name, gym: place)
            workout.finishedAt = start.addingTimeInterval(45 * 60)
            context.insert(workout)
            let entry = ExerciseEntry(
                order: 0, workout: workout, exercise: press, machine: used, snapshotCapturedAt: start,
                snapshotExerciseID: press.id, snapshotMachineID: used?.id, snapshotModelID: used?.model?.id,
                snapshotGymID: place.id, snapshotLoadType: press.loadType, snapshotExerciseName: press.name,
                snapshotMachineLabel: used?.label, snapshotModelName: used?.model?.displayName,
                snapshotGymName: place.name)
            context.insert(entry)
            for (index, row) in sets.enumerated() {
                let set = SetRecord(
                    order: index, type: .working, reps: row.1, weightValue: row.0, weightUnit: .lb,
                    normalizedKg: WeightMath.normalizedKg(value: row.0, unit: .lb),
                    completedAt: start.addingTimeInterval(Double(index * 150)))
                set.entry = entry
                context.insert(set)
            }
        }
    }

    /// One barbell Bench Press set of 10 on a 45 lb bar with `perSide` plates: a finished workout
    /// of its own on `date`, or appended to `workout` (completed at `date`).
    private static func logBench(_ bench: Exercise, perSide: String, into workout: Workout? = nil,
                                 at gym: Gym, on date: Date = .now, in context: ModelContext) throws {
        let session = WorkoutSession(context: context)
        let target = try workout ?? session.startWorkout(at: gym, on: date.addingTimeInterval(-600))
        let entry = try session.addEntry(for: bench, to: target, machine: nil, freeWeightTag: .barbell)
        try session.chooseBar(weight: 45, unit: .lb, for: entry)
        guard let set = WorkoutSession.orderedSets(of: entry).first(where: { $0.completedAt == nil }) else { return }
        set.weightUnit = .lb
        try session.commitPerSide(perSide, for: set)
        try session.commitReps("10", for: set)
        try session.toggleCompletion(of: set, at: date)
        if workout == nil { try session.finish(target, at: date.addingTimeInterval(300)) }
        try context.save()
    }

    /// A finished workout of one exercise on a plate-loaded machine, entered as plates on one side.
    private static func logPerSide(_ exercise: Exercise, on machine: MachineInstance, at gym: Gym, date: Date,
                                   in context: ModelContext) throws {
        let session = WorkoutSession(context: context)
        let workout = try session.startWorkout(at: gym, on: date.addingTimeInterval(-900))
        let entry = try session.addEntry(for: exercise, to: workout, machine: machine)
        try session.chooseWeightEntry(.perSide, for: entry)
        for (index, value) in [("45", "10"), ("45", "8"), ("47.5", "6")].enumerated() {
            let set = try index == 0 ? WorkoutSession.orderedSets(of: entry)[0] : session.addSet(to: entry)
            try session.commitPerSide(value.0, for: set)
            try session.commitReps(value.1, for: set)
            try session.toggleCompletion(of: set, at: date.addingTimeInterval(Double(index * 150 - 600)))
        }
        try session.finish(workout, at: date)
    }

    /// D98's captures (`-uiTestDesignTypedMachines`): three machines with no catalog model, as New Machine saves them.
    private static func addTypedMachines(at gym: Gym, exercise: (String) -> Exercise?,
                                         in context: ModelContext) throws -> [String: MachineInstance] {
        let specs: [(label: String, exercises: [String], type: EquipmentCategory)] = [
            ("Hammer", ["Leg Extension"], .plateLoaded),
            ("Nautilus", ["Machine Shoulder Press"], .selectorized),
            ("Hammer Strength", ["Lat Pulldown", "Seated Row"], .plateLoaded),
        ]
        var made: [String: MachineInstance] = [:]
        for spec in specs {
            let machine = MachineInstance(label: spec.label, gym: gym)
            machine.recognizedExerciseIDs = spec.exercises.compactMap { exercise($0)?.id }
            machine.equipmentType = spec.type
            context.insert(machine)
            made[spec.label] = machine
        }
        try context.save()
        return made
    }

    /// Push Day, 18 minutes in: the chest press's first two sets logged (the second a new best),
    /// its third carried forward and untouched, and the rest after set 2 running.
    private static func startLive(_ template: WorkoutTemplate, at gym: Gym, now: Date, in context: ModelContext) throws {
        let workout = try WorkoutTemplateService(context: context)
            .start(template, at: gym, on: now.addingTimeInterval(-18 * 60 - 42))
        let session = WorkoutSession(context: context)
        guard let first = WorkoutSession.orderedEntries(of: workout).first else { return }
        let sets = WorkoutSession.orderedSets(of: first)
        let values: [(String, String)] = [("100", "10"), ("110", "8"), ("110", "8")]
        for (index, set) in sets.enumerated() where index < values.count {
            try session.commitPerSide(values[index].0, for: set)
            try session.commitReps(values[index].1, for: set)
            if index < 2 {
                try session.toggleCompletion(of: set)
                if index == 1 { _ = try RestTimerService(context: context).handleCompletionChange(of: set, isCompleted: true) }
            } else {
                set.markFilled(from: .setBefore, at: now) // carried, not typed: grey
            }
        }
        try context.save()
    }
}
