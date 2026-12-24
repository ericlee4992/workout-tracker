import Foundation
import SwiftData

enum PerformanceLayerKind: String, Sendable, Hashable {
    case thisEquipment
    case sameModelElsewhere
    case anyEquipment
}

extension PerformanceLayerKind {
    /// Ticket 13: a layer with no history still renders a labeled explanation
    /// naming *this* layer — never a blank section. Kept beside the layer kind
    /// (Foundation-only, unit-tested) so the empty states cannot silently
    /// vanish from the sheet.
    func emptyHistoryMessage(hasMachine: Bool) -> String {
        switch self {
        case .thisEquipment:
            hasMachine
                ? "No completed sets on this machine yet."
                : "No completed sets with this equipment yet."
        case .sameModelElsewhere:
            "No other gyms with this model logged yet."
        case .anyEquipment:
            "No history for this exercise yet."
        }
    }

    /// Shown in place of a layer's records block when it has no eligible sets.
    static let emptyRecordsMessage = "No eligible records at this layer yet."
}

struct PreviousSetValue: Sendable, Equatable, Identifiable {
    var id: UUID
    var order: Int
    var type: SetType
    var reps: Int
    var weightValue: Double?
    var weightUnit: WeightUnit
    var normalizedKg: Double?
    /// The bar the source set was loaded on (D39), so a new session's first row
    /// arrives in bar mode with the plates in it rather than a total the user
    /// then has to decompose. `weightValue` is the total either way.
    var barWeight: BarWeight?
    /// How it was entered on a plate-loaded machine; nil for a set logged before the app asked.
    var weightEntry: WeightEntry? = nil
    var completedAt: Date

    var displayLabel: String {
        let repsLabel = "\(reps)"
        guard let weightValue else { return "\(repsLabel) reps" }
        return "\(Format.weight(weightValue)) \(weightUnit.rawValue) × \(repsLabel)"
    }

    /// The set as a row that takes one side shows it: "45/side × 10", with its unit when the row is in the other one. A set not
    /// entered that way — an old one, whose number may be either — is shown whole.
    func perSideLabel(in unit: WeightUnit) -> String {
        guard let side else { return displayLabel }
        return "\(WeightMath.displayNumber(side))\(weightUnit == unit ? "" : " \(weightUnit.rawValue)")/side × \(reps)"
    }

    /// VoiceOver's words for it, total included.
    var spokenPerSideLabel: String {
        guard let side else { return displayLabel }
        return "\(WeightMath.displayNumber(side)) \(weightUnit.rawValue) per side × \(reps), \(displayLabel)"
    }

    private var side: Double? {
        weightEntry == .perSide ? weightValue.flatMap { WeightReading.perSide.entered(from: $0) } : nil
    }
}

struct PreviousPerformanceSnapshot: Sendable, Equatable {
    var layer: PerformanceLayerKind
    var workoutID: UUID
    var workoutDate: Date
    var gymName: String?
    var equipmentLabel: String
    /// The same without the catalog model — "Chest Press 2 · Narrow grip" — for a place that names the gym beside it
    /// and has no room for a model line ("Last time", live-workout 03).
    var shortEquipmentLabel: String
    var sets: [PreviousSetValue]
}

struct PerformanceLayerResult: Sendable, Equatable, Identifiable {
    var kind: PerformanceLayerKind
    var snapshot: PreviousPerformanceSnapshot?
    var id: PerformanceLayerKind { kind }
}

struct RecordLayerSummary: Sendable, Equatable {
    var loadType: LoadType
    var repCountBests: [Int: RecordAchievement]
    var bodyweightBest: RecordAchievement?
    var estimatedOneRepMax: E1RMRecord?

    var isEmpty: Bool {
        repCountBests.isEmpty && bodyweightBest == nil && estimatedOneRepMax == nil
    }
}

/// Everything the performance sheet renders for one entry: each applicable
/// fallback layer's reference snapshot, and that layer's records.
struct PerformanceSummary: Sendable, Equatable {
    var layers: [PerformanceLayerResult]
    var records: [PerformanceLayerKind: RecordLayerSummary]
}

/// Ticket 11 history selection. Every grouping decision uses entry snapshots
/// (D23), and every source is a finished workout with completed sets only.
/// Live catalog relationships are used solely to identify the draft entry's
/// current context before its own snapshot is captured.
struct PerformanceHistory {
    let context: ModelContext
    /// Performance P1: the finished workouts' entries when the caller already holds them (the live workout's
    /// `FinishedHistoryCache`), so `reference`/`prefill` do not read every entry ever logged per row. Used only
    /// by `latestEntry(matching:)`, which picks a maximum over a total order, so the list's order cannot change
    /// the result.
    let finishedEntries: [ExerciseEntry]?
    /// The fills' save. Tests and the Lock Screen's commands inject theirs.
    var persist: (ModelContext) throws -> Void = { try $0.save() }

    init(context: ModelContext, finishedEntries: [ExerciseEntry]? = nil) {
        self.context = context
        self.finishedEntries = finishedEntries
    }

    /// Prefill source for one draft row, matched by exact set type and its
    /// zero-based ordinal among rows of that type — so every type, `drop`
    /// included (D26), is its own sequence: the nth drop set matches the
    /// previous session's nth drop set. The source entry is from the most
    /// recent finished matching workout; if that workout contains duplicates,
    /// the last entry by scalar order wins.
    func prefill(for target: SetRecord) throws -> PreviousSetValue? {
        guard target.completedAt == nil else { return nil }
        return try reference(for: target)
    }

    /// The set's zero-based place among the sets of its type in the card. The row itself, not its id: two sets can share one
    /// (codex-review-02 #6). A deleted set has no place, also before the delete is saved.
    static func place(of set: SetRecord, in entry: ExerciseEntry) -> Int? {
        WorkoutSession.orderedSets(of: entry).filter { $0.isLive && $0.type == set.type }.firstIndex { $0 === set }
    }

    /// The same historical row for any set, completed or not: the live row's PREVIOUS label
    /// stays beside a logged set (Floodlight L01/L03). Only `prefill` may seed values.
    func reference(for target: SetRecord) throws -> PreviousSetValue? {
        guard let entry = target.entry else { return nil }
        guard let ordinal = Self.place(of: target, in: entry),
              let source = try latestEntry(matching: layerOneMatch(for: entry)) else {
            return nil
        }
        let matchingSets = completedSets(of: source).filter { $0.type == target.type }
        guard matchingSets.indices.contains(ordinal) else { return nil }
        return value(from: matchingSets[ordinal])
    }

    /// Applies a previously selected candidate without completing the row.
    /// Callers pass their dirty state at the last possible moment; a dirty
    /// row is never overwritten by a delayed result.
    ///
    /// B1 (ticket 17): once the entry has a completed set, an empty draft is not
    /// filled from last time, and numbers Add Set carried from today's set are
    /// never replaced: today's outrank last week's. For those the candidate is a
    /// reference label only. A planned draft that already holds last time's
    /// numbers is not a carry: they stay last time's below a logged set, and
    /// follow the set's type and place (D107).
    ///
    /// `isRebuilt`: the row has only just been made (unfolded, back from minimise, the app opened again), so nothing
    /// about its set changed. Over the very values it already inherited it then writes nothing, bar included: a bar the
    /// user picked before the app was closed is known only from the draft. After a change of set type, order or
    /// equipment the row is not rebuilt, and equal numbers can still come with another bar (codex-review-02b #1).
    ///
    /// `keepsBar`: the user picked this draft's bar, or no bar, themselves (`CardFolds.choseBar`).
    @discardableResult
    func applyPrefill(
        _ value: PreviousSetValue,
        to target: SetRecord,
        isDirty: Bool,
        isRebuilt: Bool = false,
        keepsBar: Bool = false
    ) throws -> Bool {
        // Read before anything is saved, so a row with nothing to fill saves nothing.
        guard canPrefill(target, isDirty: isDirty) else { return false }
        guard let value = Self.offered(value, to: target) else {
            if target.isFilledFromLastTime { try clearObsoletePrefill(of: target, isDirty: isDirty) }
            return false
        }
        if isRebuilt, target.prefilledAt != nil, target.reps == value.reps, target.weightValue == value.weightValue,
           target.weightUnit == value.weightUnit {
            return true
        }
        // A type change or a delete has already brought the set along (`updatingDrafts`): nothing to write again.
        if holds(target, value, keepsBar: keepsBar) { return true }
        return try context.saveWhole(by: persist) { follow(target, to: value, keepsBar: keepsBar) }
    }

    /// What becomes of a draft's numbers nobody typed (`canPrefill`) when `reference` is what last time has for its type and place:
    /// they are replaced by it, or go when the picked bar cannot carry it. With nothing there, last time's go; numbers from an
    /// older build, which do not say whose they are, stay. The one rule for the set's row and for `updatingDrafts`: where the two
    /// differed, the store held numbers the row was about to take away (codex-review-02d #1, gym logging 02).
    ///
    /// Returns whether the draft now holds `reference`.
    @discardableResult
    private func follow(_ target: SetRecord, to reference: PreviousSetValue?, keepsBar: Bool) -> Bool {
        guard let reference = reference.flatMap({ Self.offered($0, to: target) }) else {
            if target.isFilledFromLastTime { target.emptyNumbers() }
            return false
        }
        if fill(target, with: reference, keepsBar: keepsBar) { return true }
        if target.prefilledAt != nil { target.emptyNumbers() }
        return false
    }

    /// Last time's set as it may be suggested (gym logging 03). On a plate-loaded machine a set logged before the app asked how its
    /// weight was entered may be one side or both: nothing of it is offered (the user, 2026-12-24), and PREVIOUS still shows it as
    /// logged. Any other number is a total, which the box reads its own way; a bar it was logged on (the machine was a rack then)
    /// stays behind.
    private static func offered(_ value: PreviousSetValue, to target: SetRecord) -> PreviousSetValue? {
        guard let entry = target.entry, WorkoutSession.offersPerSide(entry) else { return value }
        guard value.weightEntry != nil || value.barWeight != nil else { return nil }
        var value = value
        value.barWeight = nil
        return value
    }

    /// Gives a card's open sets its way of entering the weight (`PlateLoading`), when something gave it a plate-loaded machine
    /// without them: the machine's category edited during the workout, or a workout begun in an older build.
    func settleWeightEntry(of entry: ExerciseEntry) throws {
        guard !PlateLoading.isSettled(entry) else { return }
        try context.saveWhole(by: persist) {
            try PlateLoading.settle(entry, in: context)
        }
    }

    /// Whether the draft is just as `fill` would leave it, sources and bar included.
    private func holds(_ target: SetRecord, _ value: PreviousSetValue, keepsBar: Bool) -> Bool {
        target.prefilledAt != nil && target.repsSource == .lastTime
            && target.weightSource == (value.weightValue == nil ? nil : .lastTime)
            && target.reps == value.reps && target.weightValue == value.weightValue && target.weightUnit == value.weightUnit
            && target.normalizedKg == value.normalizedKg
            && (keepsBar || (target.barWeightValue == value.barWeight?.value
                             && target.barNormalizedKg == value.barWeight?.normalizedKg))
    }

    /// Last time has nothing for this set any more — its type or place changed, or there never was such a set: the numbers it was
    /// filled with belong to what it was, and must not be one tap from being logged as this (codex-review-02 #4). The user's own
    /// numbers stay, and so do the ones carried from a set logged in the card (B1).
    func clearObsoletePrefill(of target: SetRecord, isDirty: Bool) throws {
        guard canPrefill(target, isDirty: isDirty), target.isFilledFromLastTime else { return }
        try context.saveWhole(by: persist) { follow(target, to: nil, keepsBar: false) }
    }

    /// Runs `change`, which can give the card's drafts another place among the sets of their type (a type changed, a set
    /// deleted), and brings those to the set last time has for their new place, on screen or not (codex-review-02b #3). A draft whose
    /// place is the same is not touched: its bar can be one the user picked.
    ///
    /// Saves nothing: `WorkoutSession.setType` and `deleteSet` save the change and the drafts together. Between two saves, a draft
    /// still held its old place's reps, and an old Lock Screen card could log them (codex-review-02c #1).
    func updatingDrafts(of entry: ExerciseEntry, keepsBar: (SetRecord) -> Bool = { _ in false }, _ change: () throws -> Void) throws {
        let before = WorkoutSession.orderedSets(of: entry).filter { $0.completedAt == nil }
            .map { ($0, $0.type, Self.place(of: $0, in: entry)) }
        try change()
        for (set, type, place) in before where set.isLive {
            guard set.type != type || Self.place(of: set, in: entry) != place else { continue }
            if canPrefill(set, isDirty: false) {
                follow(set, to: try reference(for: set), keepsBar: keepsBar(set))
            } else if set.isTouched {
                set.forgetWhereFrom(.lastTime)
            }
        }
    }

    /// Where the set's numbers came from decides (codex-review-02b #2), not whether another set is logged: last time's may be
    /// replaced by last time's for what the set is now; the ones Add Set carried are today's, also once the set they came from
    /// is un-completed. An empty set is filled only until a set is logged in the card: then today's numbers lead (B1).
    private func canPrefill(_ target: SetRecord, isDirty: Bool) -> Bool {
        guard !isDirty, target.completedAt == nil, !Self.holdsTypedValues(target) else { return false }
        if target.isFilledFromLastTime { return true }
        if target.weightSource == .setBefore || target.repsSource == .setBefore { return false }
        return !entryHasOtherCompletedSet(than: target)
    }

    /// False, changing nothing, when the user's own bar cannot carry last time's total: another unit (D40), or a total
    /// lighter than the bar — the rule choosing a bar follows too.
    private func fill(_ target: SetRecord, with value: PreviousSetValue, keepsBar: Bool) -> Bool {
        if keepsBar, let bar = target.barWeightValue,
           value.weightUnit != target.weightUnit || (value.weightValue.map { $0 < bar } ?? false) {
            return false
        }
        target.reps = value.reps
        target.weightValue = value.weightValue
        target.weightUnit = value.weightUnit
        target.normalizedKg = value.normalizedKg
        // Where one side is offered, only a known total gets here, read as the card is; elsewhere it stays as known as it was.
        if target.entry.map(WorkoutSession.offersPerSide) != true { target.weightEntry = value.weightEntry == nil ? nil : .total }
        // The bar travels with the numbers it explains: without it the row would
        // show last session's *total* in a field the user reads as plates.
        if !keepsBar {
            target.barWeightValue = value.barWeight?.value
            target.barNormalizedKg = value.barWeight?.normalizedKg
        }
        // Inherited, not typed: a later change of variation or equipment clears
        // these rather than letting last session's other context be logged as
        // this one (D36).
        target.markFilled(from: .lastTime)
        return true
    }

    /// The drafts of `entry` with no weight and no reps that were never edited. What `prefillDrafts` may fill — unlike a
    /// row, it never replaces a value that is there.
    static func emptyDrafts(of entry: ExerciseEntry) -> [SetRecord] {
        let sets = WorkoutSession.orderedSets(of: entry).filter(\.isLive)
        // Once a set is logged in the card, today's numbers lead (B1).
        guard sets.allSatisfy({ $0.completedAt == nil }) else { return [] }
        return sets.filter { $0.reps == nil && $0.weightValue == nil && !$0.isTouched }
    }

    /// Last time's values in the empty drafts of `entry`, as its rows put them there when they appear. For a card whose
    /// rows are not on screen: it opened while the phone was locked, or is still folded (D100). One save for all of
    /// them, and a failed one fills none (codex-review-02 #4).
    func prefillDrafts(of entry: ExerciseEntry, keepsBar: (SetRecord) -> Bool = { _ in false }) throws {
        try context.saveWhole(by: persist) {
            try PlateLoading.settle(entry, in: context)
            for set in Self.emptyDrafts(of: entry) {
                guard let candidate = try prefill(for: set).flatMap({ Self.offered($0, to: set) }),
                      canPrefill(set, isDirty: false) else { continue }
                _ = fill(set, with: candidate, keepsBar: keepsBar(set))
            }
        }
    }

    /// Values the user typed: present without `prefilledAt` (every commit clears it; only prefill and
    /// carry-forward set it). Performance P1: `isDirty` is the ROW's memory, and a rebuilt row — minimise and
    /// resume, a relaunch — reports clean, so last session's numbers replaced a typed but not yet logged weight
    /// (reproduced by `LivePrefillUITests`). The model is the durable record of what was typed, and of what was emptied: a set
    /// with no numbers left that the user emptied is theirs too (codex-review-02 #3).
    static func holdsTypedValues(_ set: SetRecord) -> Bool {
        set.isTouched || (set.prefilledAt == nil && (set.weightValue != nil || set.reps != nil))
    }

    private func entryHasOtherCompletedSet(than target: SetRecord) -> Bool {
        guard let entry = target.entry else { return false }
        return (entry.sets ?? []).contains {
            $0 !== target && $0.isLive && $0.completedAt != nil
        }
    }

    /// Latest reference snapshot for each applicable fallback layer. A
    /// machine entry has three layers. A machineless entry has a tag-specific
    /// first layer and an exercise-wide reference layer.
    func layers(for entry: ExerciseEntry) throws -> [PerformanceLayerResult] {
        layers(for: entry, in: try historicalEntries())
    }

    /// Layers *and* their records from a single pass over history. The sheet
    /// shows both together, and each of the four values it used to request
    /// separately re-read the whole entry table (and re-grouped every set in
    /// it). Results are identical to calling the pieces one by one.
    func summary(for entry: ExerciseEntry) throws -> PerformanceSummary {
        let all = try historicalEntries()
        let grouped = RecordsMath.grouped(all.flatMap(recordInputs(from:)))
        let layers = layers(for: entry, in: all)
        return PerformanceSummary(
            layers: layers,
            records: Dictionary(uniqueKeysWithValues: layers.map { layer in
                (layer.kind, recordSummary(
                    for: entry, layer: layer.kind, in: grouped))
            }))
    }

    private func layers(
        for entry: ExerciseEntry,
        in all: [ExerciseEntry]
    ) -> [PerformanceLayerResult] {
        var results: [PerformanceLayerResult] = []
        // Every layer is scoped to the variation being performed (D36). The
        // record block under each layer already was; the *snapshot* rows above
        // it were not, so a narrow-grip sheet could headline a wide-grip
        // session while the table beneath it said something else entirely
        // (codex-review, finding 2).
        let presetID = currentPresetID(for: entry)

        results.append(PerformanceLayerResult(
            kind: .thisEquipment,
            snapshot: snapshot(
                layer: .thisEquipment,
                entry: latestEntry(in: all, matching: layerOneMatch(for: entry)))))

        if let modelID = entry.machine?.model?.id,
           let gymID = entry.workout?.gym?.id {
            results.append(PerformanceLayerResult(
                kind: .sameModelElsewhere,
                snapshot: snapshot(
                    layer: .sameModelElsewhere,
                    entry: latestEntry(in: all) { candidate in
                        candidate.snapshotExerciseID == currentExerciseID(for: entry)
                            && candidate.snapshotModelID == modelID
                            && candidate.snapshotGymID != gymID
                            && candidate.snapshotPresetID == presetID
                    })))
        }

        results.append(PerformanceLayerResult(
            kind: .anyEquipment,
            snapshot: snapshot(
                layer: .anyEquipment,
                entry: latestEntry(in: all) { candidate in
                    candidate.snapshotExerciseID == currentExerciseID(for: entry)
                        && candidate.snapshotPresetID == presetID
                })))
        return results
    }

    /// All completed values in a layer, used by ticket 13's record surface.
    func completedValues(
        for entry: ExerciseEntry,
        layer: PerformanceLayerKind
    ) throws -> [(entry: ExerciseEntry, set: PreviousSetValue)] {
        let all = try historicalEntries()
        let exerciseID = currentExerciseID(for: entry)
        let matches: (ExerciseEntry) -> Bool
        switch layer {
        case .thisEquipment:
            matches = layerOneMatch(for: entry)
        case .sameModelElsewhere:
            guard let modelID = entry.machine?.model?.id,
                  let gymID = entry.workout?.gym?.id else { return [] }
            let presetID = currentPresetID(for: entry)
            matches = {
                $0.snapshotExerciseID == exerciseID
                    && $0.snapshotModelID == modelID
                    && $0.snapshotGymID != gymID
                    && $0.snapshotPresetID == presetID
            }
        case .anyEquipment:
            let presetID = currentPresetID(for: entry)
            matches = {
                $0.snapshotExerciseID == exerciseID && $0.snapshotPresetID == presetID
            }
        }
        return all.filter(matches).flatMap { historicalEntry in
            completedSets(of: historicalEntry).map {
                (entry: historicalEntry, set: value(from: $0))
            }
        }
    }

    /// Ticket 13 bridge from SwiftData snapshots into ticket 12's pure
    /// records core. Group selection follows `RecordGroupKey`: machine,
    /// model, exercise, or tag-specific free weight. Thus barbell and
    /// dumbbell records never merge even though both share an exercise UUID.
    ///
    /// The summary's load type classifies *history*, so it is derived from
    /// the layer's own inputs' snapshot load types (D23), never from the live
    /// exercise: RecordsMath filters each input by its snapshot load type, so
    /// a catalog loadType edit would otherwise leave the summary's load type
    /// disagreeing with every one of its inputs and blank every past record
    /// at every layer. Live catalog reads survive only where they answer
    /// "which exercise/equipment is the user on right now" for the draft
    /// entry (`currentExerciseID`, `layerOneMatch`, `layers`); nothing that
    /// classifies or filters history reads a live relationship.
    func recordSummary(
        for entry: ExerciseEntry,
        layer: PerformanceLayerKind
    ) throws -> RecordLayerSummary {
        recordSummary(
            for: entry,
            layer: layer,
            in: RecordsMath.grouped(
                try historicalEntries().flatMap(recordInputs(from:))))
    }

    private func recordSummary(
        for entry: ExerciseEntry,
        layer: PerformanceLayerKind,
        in grouped: [RecordGroupKey: [RecordSetInput]]
    ) -> RecordLayerSummary {
        let exerciseID = currentExerciseID(for: entry)
        let presetID = currentPresetID(for: entry)
        let key: RecordGroupKey?
        // Set when the layer is scoped to gyms other than the current one.
        var elsewhereThanGymID: UUID?
        switch layer {
        case .thisEquipment:
            if let machineID = entry.machine?.id {
                key = .machine(machineID, preset: presetID)
            } else {
                key = .freeWeight(
                    exerciseID: exerciseID, tag: entry.freeWeightTag, preset: presetID)
            }
        case .sameModelElsewhere:
            // "Elsewhere" is part of the layer, not just its header: the model
            // group spans gyms, so the current gym's own sets are dropped —
            // the same rule `layers`/`completedValues` apply to snapshots.
            if let modelID = entry.machine?.model?.id,
               let gymID = entry.workout?.gym?.id {
                key = .model(modelID, preset: presetID)
                elsewhereThanGymID = gymID
            } else {
                key = nil
            }
        case .anyEquipment:
            // Layer 3 is "exercise anywhere" (ticket 11) — always the
            // exercise-wide key. Keying machineless entries by free-weight tag
            // made it byte-identical to layer 1, hiding all other equipment.
            key = .exercise(exerciseID, preset: presetID)
        }
        var inputs = key.flatMap { grouped[$0] } ?? []
        if let elsewhereThanGymID {
            inputs = inputs.filter { $0.gymID != elsewhereThanGymID }
        }
        let loadType = historicalLoadType(among: inputs) ?? entry.snapshotLoadType
        return RecordLayerSummary(
            loadType: loadType,
            repCountBests: RecordsMath.repCountBests(among: inputs, loadType: loadType),
            bodyweightBest: RecordsMath.mostRepsRecord(among: inputs),
            estimatedOneRepMax: RecordsMath.bestE1RM(among: inputs))
    }

    /// The load type a layer's history is recorded under: the dominant
    /// snapshot load type among its inputs, ties resolving to the most
    /// recently completed set's. nil when the layer has no history, leaving
    /// the caller to fall back to the entry's own snapshot load type.
    private func historicalLoadType(among inputs: [RecordSetInput]) -> LoadType? {
        var counts: [LoadType: Int] = [:]
        for input in inputs { counts[input.loadType, default: 0] += 1 }
        guard let topCount = counts.values.max() else { return nil }
        let leaders = Set(counts.filter { $0.value == topCount }.keys)
        if leaders.count == 1 { return leaders.first }
        return inputs
            .filter { leaders.contains($0.loadType) }
            .max { ($0.completedAt ?? .distantPast) < ($1.completedAt ?? .distantPast) }?
            .loadType
    }

    // MARK: Selection

    /// Performance P1: runs on every lookup (each set row's PREVIOUS, the Lock Screen card), over every entry
    /// ever logged. The completed-set test is `contains`, not `completedSets(of:)`, which sorted every
    /// entry's sets only to ask whether one was completed — same rows, without the sort.
    private func historicalEntries() throws -> [ExerciseEntry] {
        try context.fetch(FetchDescriptor<ExerciseEntry>()).filter(Self.isHistorical)
    }

    private func latestEntry(
        matching predicate: (ExerciseEntry) -> Bool
    ) throws -> ExerciseEntry? {
        latestEntry(in: try finishedEntries.map(Self.historical) ?? historicalEntries(), matching: predicate)
    }

    /// `historicalEntries()`'s rule applied to a finished workouts' entry list (same rows: an entry belongs to a
    /// finished workout exactly when its workout is finished).
    private static func historical(_ entries: [ExerciseEntry]) -> [ExerciseEntry] {
        entries.filter(isHistorical)
    }

    private static func isHistorical(_ entry: ExerciseEntry) -> Bool {
        entry.snapshotCapturedAt != nil
            && !entry.isDeleted
            && entry.workout?.finishedAt != nil
            && (entry.sets ?? []).contains { $0.completedAt != nil }
    }

    private func latestEntry(
        in entries: [ExerciseEntry],
        matching predicate: (ExerciseEntry) -> Bool
    ) -> ExerciseEntry? {
        // Max over (finishedAt, startedAt, workout id, entry order). Including
        // entry order last makes duplicate matches in one source workout
        // deterministically choose the final entry.
        entries.filter(predicate).max { lhs, rhs in
            entrySortKey(lhs) < entrySortKey(rhs)
        }
    }

    private func entrySortKey(_ entry: ExerciseEntry) -> (Date, Date, String, Int, String) {
        (
            entry.workout?.finishedAt ?? .distantPast,
            entry.workout?.startedAt ?? .distantPast,
            entry.workout?.id.uuidString ?? "",
            entry.order,
            entry.id.uuidString
        )
    }

    private func currentExerciseID(for entry: ExerciseEntry) -> UUID {
        entry.exercise?.id ?? entry.snapshotExerciseID
    }

    private func layerOneMatch(for entry: ExerciseEntry) -> (ExerciseEntry) -> Bool {
        let exerciseID = currentExerciseID(for: entry)
        // D36: the variation is part of "the same thing done before". Prefill
        // especially — seeding a narrow-grip row with wide-grip numbers asserts
        // a comparability the app exists to deny (D11's reasoning, one axis in).
        let presetID = currentPresetID(for: entry)
        if let machineID = entry.machine?.id {
            return {
                $0.snapshotExerciseID == exerciseID
                    && $0.snapshotMachineID == machineID
                    && $0.snapshotPresetID == presetID
            }
        }
        let tag = entry.freeWeightTag
        return {
            $0.snapshotExerciseID == exerciseID
                && $0.snapshotMachineID == nil
                && $0.snapshotFreeWeightTag == tag
                && $0.snapshotPresetID == presetID
        }
    }

    /// The preset the *draft* entry is set to right now — live until the
    /// snapshot freezes it, like the machine it sits beside.
    private func currentPresetID(for entry: ExerciseEntry) -> UUID? {
        entry.snapshotCapturedAt == nil ? entry.preset?.id : entry.snapshotPresetID
    }

    private func completedSets(of entry: ExerciseEntry) -> [SetRecord] {
        WorkoutSession.orderedSets(of: entry).filter { $0.completedAt != nil }
    }

    private func value(from set: SetRecord) -> PreviousSetValue {
        PreviousSetValue(
            id: set.id,
            order: set.order,
            type: set.type,
            reps: set.reps ?? 0,
            weightValue: set.weightValue,
            weightUnit: set.weightUnit,
            normalizedKg: set.normalizedKg,
            barWeight: set.resolvedBarWeight,
            weightEntry: set.weightEntry,
            completedAt: set.completedAt ?? .distantPast)
    }

    private func recordInputs(from entry: ExerciseEntry) -> [RecordSetInput] {
        completedSets(of: entry).map { set in
            RecordSetInput(
                loadType: entry.snapshotLoadType,
                exerciseID: entry.snapshotExerciseID,
                gymID: entry.snapshotGymID,
                machineID: entry.snapshotMachineID,
                modelID: entry.snapshotModelID,
                freeWeightTag: entry.snapshotFreeWeightTag,
                presetID: entry.snapshotPresetID,
                setType: set.type,
                reps: set.reps,
                weightValue: set.weightValue,
                weightUnit: set.weightUnit,
                normalizedKg: set.normalizedKg,
                completedAt: set.completedAt)
        }
    }

    private func snapshot(
        layer: PerformanceLayerKind,
        entry: ExerciseEntry?
    ) -> PreviousPerformanceSnapshot? {
        guard let entry, let workout = entry.workout else { return nil }
        return PreviousPerformanceSnapshot(
            layer: layer,
            workoutID: workout.id,
            workoutDate: workout.finishedAt ?? workout.startedAt,
            gymName: entry.snapshotGymName,
            equipmentLabel: entry.snapshotEquipmentLabel,
            shortEquipmentLabel: [entry.snapshotMachineLabel ?? entry.snapshotFreeWeightTag?.label ?? "No equipment",
                                  entry.snapshotPresetName].compactMap { $0 }.filter { !$0.isEmpty }
                .joined(separator: " · "),
            sets: completedSets(of: entry).map(value(from:)))
    }
}
