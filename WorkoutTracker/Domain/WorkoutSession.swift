import Foundation
import SwiftData

// Ticket 07 — the core logging loop as a UI-free service over ModelContext.
// Every mutation persists via an explicit `context.save()` at the defined
// boundary (SPEC "Recording experience"): set completion toggle, set
// add/delete, entry add/delete/move, equipment choice, unit toggle, and
// text-field commit on end-editing. In-progress keystrokes are not
// durability-guaranteed — views hold them in local state until commit.
//
// Views construct a `WorkoutSession` around the environment's ModelContext;
// tests construct one around a disk-backed container's context and reopen
// the store to prove durability.

/// How a finish resolved (A2, ticket 17).
enum WorkoutFinishOutcome: Equatable {
    /// At least one entry survived cleanup carrying a completed set: the
    /// workout is stamped `finishedAt` and is now history.
    case saved
    /// Nothing was ever logged, so the workout was deleted rather than
    /// finished. An empty row in History is litter, not a record — and a
    /// caller that says "saved" about it would be lying.
    case discardedEmpty
}

/// Errors the logging service refuses to paper over.
enum WorkoutSessionError: Error, Equatable {
    /// A1 (ticket 17): completion was attempted on a row that does not carry
    /// the values its load type requires. The UI disables the checkmark until
    /// the row is loggable, so reaching this is a programming error — but the
    /// service is the honest boundary, not the view.
    case setNotLoggable
}

extension ExerciseEntry {
    /// The load type this entry's sets are judged and displayed under. Once
    /// the entry's snapshot is frozen (D19) that snapshot decides — a catalog
    /// reconciliation (D24) or an exercise edit mid-workout must not make
    /// later sets validate under different rules than the ones they enter
    /// history with. A weighted snapshot silently accepting reps-only would
    /// put `— × reps` rows back into history, which is exactly what A1 exists
    /// to prevent. Before the freeze the live exercise still owns the answer.
    var effectiveLoadType: LoadType {
        guard snapshotCapturedAt == nil else { return snapshotLoadType }
        return exercise?.loadType ?? snapshotLoadType
    }
}

struct WorkoutSession {

    let context: ModelContext
    /// The completion toggle's save. Tests inject a failing one (live-workout 04, codex-review-04 #1).
    var persist: (ModelContext) throws -> Void = { try $0.save() }
    /// Owns rest-timer teardown so ending a workout can never leave a pending
    /// local notification behind (it used to be correct only because every
    /// call site happened to skip the timer first).
    private let restTimer: RestTimerService

    init(
        context: ModelContext,
        notifications: any RestNotificationScheduling = UserNotificationScheduler.shared
    ) {
        self.context = context
        self.restTimer = RestTimerService(context: context, notifications: notifications)
    }

    // MARK: - Lifecycle

    /// Starts a persisted empty workout at `gym` (or no gym). Enforces the
    /// at-most-one-active invariant: any still-active workouts are finished
    /// first (with finish cleanup) — the UI offers Resume before calling this.
    @discardableResult
    func startWorkout(at gym: Gym?, on date: Date = .now) throws -> Workout {
        for stray in try activeWorkouts() {
            try finishInPlace(stray, at: date)
        }
        // D23: the gym's name is snapshotted here, so a later rename cannot
        // rewrite what this workout's history row says.
        let workout = Workout(
            startedAt: date, snapshotGymName: gym?.name, gym: gym)
        context.insert(workout)
        try context.save()
        return workout
    }

    /// Newest-active-wins recovery: returns the most recently started active
    /// workout (nil when none) and auto-finishes older strays, stamping their
    /// `finishedAt` and applying finish cleanup so only completed data
    /// reaches history.
    func resumableWorkout(at date: Date = .now) throws -> Workout? {
        let active = try activeWorkouts()
        guard let newest = active.first else { return nil }
        let strays = active.dropFirst()
        guard !strays.isEmpty else { return newest }
        for stray in strays {
            try finishInPlace(stray, at: date)
        }
        try context.save()
        return newest
    }

    /// Finish: deletes uncompleted draft set rows and entries with zero
    /// completed sets, then stamps `finishedAt` — only completed data
    /// reaches history.
    ///
    /// A2 (ticket 17): when nothing survives that cleanup the workout is
    /// *deleted* instead of finished, and the outcome says so, so the caller
    /// can tell "here is what you logged" from "there was nothing to log"
    /// rather than confirming a save that never happened.
    @discardableResult
    func finish(_ workout: Workout, at date: Date = .now) throws -> WorkoutFinishOutcome {
        let outcome = try finishInPlace(workout, at: date)
        try context.save()
        return outcome
    }

    /// Cancel: deletes the workout and its whole graph (entries cascade to
    /// sets). The UI confirms before calling this.
    /// Names (or un-names, with blank) a workout that is still running. NOT
    /// a history edit: the workout has not been logged yet, so nothing is
    /// marked — `HistoryEditing.rename` is the after-the-fact path (D50).
    ///
    /// Refuses a FINISHED workout (returns false, changes nothing): renaming
    /// logged history without the edit mark is the dishonest case, and the
    /// guard belongs here, not in whichever screen happened to call
    /// (codex-review 02, medium).
    @discardableResult
    func rename(_ workout: Workout, to name: String) throws -> Bool {
        guard !workout.isDeleted, workout.finishedAt == nil else { return false }
        let next = Workout.normalizedName(name)
        guard next != workout.name else { return false }
        workout.name = next
        try context.save()
        return true
    }

    func cancel(_ workout: Workout) throws {
        try restTimer.skip(workout)
        context.delete(workout)
        try context.save()
    }

    /// Active workouts, newest `startedAt` first.
    private func activeWorkouts() throws -> [Workout] {
        try context.fetch(FetchDescriptor<Workout>(
            predicate: #Predicate { $0.finishedAt == nil },
            sortBy: [SortDescriptor(\.startedAt, order: .reverse)]))
    }

    @discardableResult
    private func finishInPlace(
        _ workout: Workout, at date: Date
    ) throws -> WorkoutFinishOutcome {
        // Ending the workout ends its rest: clearing the persisted timer and
        // cancelling the pending notification are one operation, owned by the
        // rest-timer service.
        try restTimer.skip(workout)
        var survivors = 0
        for entry in workout.entries ?? [] {
            let sets = entry.sets ?? []
            let completed = sets.filter { $0.completedAt != nil }
            for draft in sets where draft.completedAt == nil {
                context.delete(draft)
            }
            if completed.isEmpty {
                context.delete(entry)
            } else {
                survivors += 1
            }
        }
        for segment in workout.orderedCardio {
            segment.end(at: date)
            if !segment.hasRecordedActivity { context.delete(segment) }
        }
        // A2: Start → Finish with nothing logged used to leave a permanent
        // empty row in History. Nothing survived cleanup → nothing happened.
        // Cardio must survive without fake strength sets or it would be silently lost.
        guard survivors > 0 || !workout.recordedCardio.isEmpty else {
            context.delete(workout)
            return .discardedEmpty
        }
        workout.captureSensorCheckpoint(at: date, in: context)
        workout.finishedAt = date
        return .saved
    }

    // MARK: - Entries

    /// Appends an entry for `exercise` with one draft set whose unit follows
    /// the precedence chain (machine → gym → app preference).
    @discardableResult
    func addEntry(
        for exercise: Exercise,
        to workout: Workout,
        machine: MachineInstance? = nil,
        freeWeightTag: EquipmentTag? = nil,
        save: (ModelContext) throws -> Void = { try $0.save() }
    ) throws -> ExerciseEntry {
        let order = (Self.orderedEntries(of: workout).last?.order).map { $0 + 1 } ?? 0
        let entry = ExerciseEntry(
            order: order,
            freeWeightTag: machine == nil ? freeWeightTag : nil,
            workout: workout,
            exercise: exercise,
            machine: machine,
            // D38: the machine's usual variation is preselected, never binding.
            preset: usualPreset(of: machine, for: exercise),
            // Provisional values; authoritative capture happens when the
            // first set completes (D23).
            snapshotExerciseID: exercise.id,
            snapshotLoadType: exercise.loadType,
            snapshotExerciseName: exercise.name)
        context.insert(entry)
        let set = SetRecord(order: 0, weightUnit: defaultUnit(for: entry), entry: entry)
        context.insert(set)
        do {
            try PlateLoading.settle(entry, in: context)
            try save(context)
        } catch {
            // Scan unknown machine 01 (codex-review-01 #1): undo exactly this insertion on a failed save — never
            // `rollback()`, which would drop the workout's other pending edits — so a retry adds ONE entry and a later
            // save cannot write this one behind the user's back.
            set.entry = nil
            context.delete(set)
            entry.workout = nil
            entry.exercise = nil
            entry.machine = nil
            entry.preset = nil
            context.delete(entry)
            throw error
        }
        return entry
    }

    /// The preset if it belongs to this entry's exercise, otherwise nil.
    private func validated(_ preset: ExercisePreset?, for entry: ExerciseEntry) -> ExercisePreset? {
        guard let preset else { return nil }
        let exerciseID = entry.exercise?.id ?? entry.snapshotExerciseID
        return preset.exercise?.id == exerciseID ? preset : nil
    }

    /// Clears weight/reps on draft rows that still hold auto-prefilled values.
    ///
    /// Prefill writes into the draft row itself, so changing the variation (or
    /// the equipment) leaves last session's *other* context sitting in the
    /// inputs, one tap from being logged as this one. A row the user has
    /// touched is left alone — `prefilledAt` is set only by the prefill path
    /// and cleared by any commit.
    ///
    /// The row's **bar** survives this (D39): a bar is equipment, and changing
    /// grip does not put a different bar in the user's hands. Clearing it would
    /// mean re-picking the bar on every preset tap to log the same barbell.
    private func clearUntouchedDrafts(of entry: ExerciseEntry) {
        for set in Self.orderedSets(of: entry) { set.leaveContext() }
    }

    /// Drops bar mode from an entry's uncompleted rows. Called when the
    /// *equipment* changes: a bar belongs to the barbell it came from, so
    /// carrying a 45 lb bar onto a machine — or onto a Smith, whose carriage
    /// weighs whatever it weighs — would add a bar's weight to sets performed
    /// without one. Completed rows keep theirs; they record what happened.
    private func clearBars(of entry: ExerciseEntry) {
        for set in Self.orderedSets(of: entry) where set.completedAt == nil {
            set.barWeightValue = nil
            set.barNormalizedKg = nil
        }
    }

    /// The machine's usual preset (D38), resolved against the exercise that is
    /// actually being logged — a stale id pointing at another exercise's preset,
    /// or at one since deleted, degrades to "none chosen" rather than attaching
    /// a variation from a different movement.
    func usualPreset(of machine: MachineInstance?, for exercise: Exercise) -> ExercisePreset? {
        guard let presetID = machine?.defaultPresetID else { return nil }
        return (exercise.presets ?? []).first { $0.id == presetID }
    }

    /// Machine-first logging (D7): the exercises linked to `machine`'s
    /// equipment model, resolved from the model's scalar `exerciseIDs` in
    /// link order. Exactly one → the UI auto-fills it with zero extra
    /// prompts; several → the UI offers a chooser restricted to these; empty
    /// (model-less machine, or no link resolves) → the UI falls back to the
    /// full exercise picker.
    func exercisesFor(machine: MachineInstance) throws -> [Exercise] {
        // D93: its own list, then the exercises the user added (this machine's, and every cable station's).
        let ids = try MachineExerciseLinking(context: context).offeredIDs(on: machine)
        guard !ids.isEmpty else { return [] }
        let fetched = try context.fetch(FetchDescriptor<Exercise>(
            predicate: #Predicate { ids.contains($0.id) }))
        // The same row for an id as every machine row shows (D98, codex-review-02 #3).
        let byID = ExerciseByID.resolve(fetched)
        return ids.compactMap { byID[$0] }
    }

    /// Machine-first add (D7): appends an entry with the machine already
    /// set. `exercise` is the machine's single linked exercise (auto-fill),
    /// the one chosen from a multi-exercise station's chooser, or any
    /// exercise from the full picker when the machine has no model.
    @discardableResult
    func addEntry(
        machine: MachineInstance,
        exercise: Exercise,
        to workout: Workout
    ) throws -> ExerciseEntry {
        try addEntry(for: exercise, to: workout, machine: machine)
    }

    /// Deletes an entry, then repairs any superset left holding a single
    /// member.
    ///
    /// codex-review 2 (high): `Supersets.pruneOrphanGroups` existed and NOTHING
    /// CALLED IT — the absence-of-a-caller bug, for the fifth time in this
    /// repo, in a ticket whose own notes warned about that exact shape. A
    /// deleted member left a stale group id that export and template capture
    /// then faithfully preserved.
    func deleteEntry(_ entry: ExerciseEntry) throws {
        let workout = entry.workout
        context.delete(entry)
        if let workout, !workout.isDeleted { Supersets.pruneOrphanGroups(in: workout) }
        if let workout {
            renumber(Self.orderedEntries(of: workout).filter { $0 !== entry })
        }
        try context.save()
    }

    /// Machine updates 06 (D104), Not this one: deletes `entry` so that a failed save changes nothing — anything else
    /// pending is saved first (a failure there deletes nothing), then the delete is saved or undone exactly
    /// (codex-review-06 #7: a failed delete left pending would come back after a relaunch without its Not this one).
    func deleteEntryExactly(_ entry: ExerciseEntry, save: (ModelContext) throws -> Void = { try $0.save() }) throws {
        if context.hasChanges { try save(context) }
        let workout = entry.workout
        context.delete(entry)
        if let workout, !workout.isDeleted { Supersets.pruneOrphanGroups(in: workout) }
        if let workout { renumber(Self.orderedEntries(of: workout).filter { $0 !== entry }) }
        do {
            try save(context)
        } catch {
            // Only this delete is pending (everything else was saved above): rolling back undoes exactly it.
            context.rollback()
            throw error
        }
    }

    /// Moves `entry` to `index` within its workout's ordered entries.
    /// Reorders a workout's exercises, taking SwiftUI's own move semantics
    /// (`IndexSet` + destination) so the drag gesture needs no translation
    /// layer that could get the off-by-one wrong.
    ///
    /// Replaces a `moveEntry(_:toIndex:)` that existed from milestone 2 and was
    /// never called by anything — dead code kept alive by its own tests. One
    /// mover, used by the one caller that needs it.
    func moveEntries(
        of workout: Workout, fromOffsets source: IndexSet, toOffset destination: Int
    ) throws {
        guard !workout.isDeleted else { return }
        var entries = Self.orderedEntries(of: workout).filter { !$0.isDeleted }
        entries.move(fromOffsets: source, toOffset: destination)
        renumber(entries)
        // D48 groups supersets by ADJACENCY, so a move can split a group or
        // leave one holding a single member. Repairing here keeps a badge from
        // surviving on an exercise that is no longer supersetted.
        Supersets.pruneOrphanGroups(in: workout)
        try context.save()
    }

    /// Equipment choice (D19). Pass a machine, a free-weight tag, or neither.
    /// While the entry is a draft (no set ever completed) the choice edits it
    /// in place. Once frozen, choosing different equipment starts a NEW entry
    /// right after it: uncompleted draft rows move over, completed sets and
    /// the old entry's snapshot stay untouched. Returns the entry now holding
    /// the draft rows (the new entry when a split happened).
    @discardableResult
    func chooseEquipment(
        for entry: ExerciseEntry,
        machine: MachineInstance?,
        freeWeightTag: EquipmentTag?
    ) throws -> ExerciseEntry {
        let tag = machine == nil ? freeWeightTag : nil
        if entry.machine?.id == machine?.id && entry.freeWeightTag == tag {
            return entry // no change
        }
        guard entry.snapshotCapturedAt != nil else {
            let before = (machine: entry.machine, tag: entry.freeWeightTag,
                          drafts: Self.orderedSets(of: entry).map { ($0, DraftValues($0)) })
            entry.machine = machine
            entry.freeWeightTag = tag
            clearBars(of: entry)
            // Last time's numbers on the old machine say nothing about this one (D11): its rows, or the Lock Screen's
            // Done, would log them here (machine updates 02, codex-review-02 #2).
            clearUntouchedDrafts(of: entry)
            do {
                try PlateLoading.equipmentChanged(entry, in: context)
                try persist(context)
            } catch {
                // Only what this changed is put back, as for a preset; unrelated pending edits survive for a retry
                // (codex-review-02b #4).
                entry.machine = before.machine
                entry.freeWeightTag = before.tag
                for (set, values) in before.drafts { values.apply(to: set) }
                throw error
            }
            return entry
        }

        // Frozen: split into a new entry ordered right after the old one. The
        // variation follows the user across the equipment change; the new
        // machine's usual preset does not override a deliberate pick.
        return try split(entry, machine: machine, freeWeightTag: tag, preset: entry.preset)
    }

    /// Picks the variation performed (D36–D38).
    ///
    /// Same freeze rule as equipment (D19), for the same reason: once a set has
    /// completed, its snapshot says which variation it was, and records key on
    /// that. Switching afterwards therefore starts a new entry rather than
    /// relabelling completed work — a wide-grip set must never become a
    /// narrow-grip set because the user changed handles for their next three.
    @discardableResult
    func choosePreset(_ preset: ExercisePreset?, for entry: ExerciseEntry) throws
        -> ExerciseEntry {
        // A preset belongs to one exercise (D37). Accepting a foreign one would
        // snapshot and group a Leg Press variation onto a Seated Row — the
        // service owns that rule, not whichever view happens to call it
        // (codex-review, finding 4).
        //
        // The entry and workout are checked before anything is read from them: a late choice after Finish
        // (codex-review-05 #1) changes nothing (`acceptsPresetChange`). A preset that is not usable here — deleted
        // while the choice was pending, or another exercise's — is refused rather than read as None, which would
        // split a named entry to None (codex-review-05b #3). None itself is only ever an explicit `nil`.
        guard Self.acceptsPresetChange(entry) else { return entry }
        let target: ExercisePreset?
        if let preset {
            guard let usable = Self.usablePreset(preset, for: entry) else { return entry }
            target = usable
        } else {
            target = nil
        }
        // Compared with what the entry is filed under: once a set is logged that is the frozen snapshot, which keeps
        // naming a preset deleted since (its relationship is then nil). Comparing with the relationship made None a
        // no-op there, and the next sets kept counting toward the deleted preset (codex-review-05c #2).
        let current = entry.snapshotCapturedAt == nil ? entry.preset?.id : entry.snapshotPresetID
        guard current != target?.id else { return entry }
        guard entry.snapshotCapturedAt != nil else {
            let before = (preset: entry.preset, drafts: Self.orderedSets(of: entry).map { ($0, DraftValues($0)) })
            entry.preset = target
            // Values auto-filled for the previous variation are not evidence
            // about this one (finding 3).
            clearUntouchedDrafts(of: entry)
            do {
                try persist(context)
            } catch {
                // Only what this changed is put back, so unrelated pending edits survive for a retry (05b #4).
                entry.preset = before.preset
                for (set, values) in before.drafts { values.apply(to: set) }
                throw error
            }
            return entry
        }

        return try split(
            entry, machine: entry.machine, freeWeightTag: entry.freeWeightTag, preset: target)
    }

    /// `preset` if it still exists and belongs to this entry's exercise (D37); nil when it was deleted (saved or not)
    /// or is foreign. Liveness is checked before any relationship is read.
    static func usablePreset(_ preset: ExercisePreset, for entry: ExerciseEntry) -> ExercisePreset? {
        guard preset.isLive, entry.isLive, let owner = preset.exercise, owner.isLive else { return nil }
        let exerciseID = entry.exercise?.id ?? entry.snapshotExerciseID
        return owner.id == exerciseID ? preset : nil
    }

    /// Whether a preset may still be chosen or adopted for `entry`: it and its workout exist and the workout is not
    /// finished. A choice that lands late — the add sheet dismissed, or the "already logged" question answered, after
    /// Finish elsewhere (Lock Screen, another card) — must not split a new draft entry into saved history
    /// (exercise-presets 05, codex-review-05 #1). Finished history changes only by D47's marked edits.
    static func acceptsPresetChange(_ entry: ExerciseEntry) -> Bool {
        guard entry.isLive, let workout = entry.workout, workout.isLive else { return false }
        return workout.finishedAt == nil
    }

    /// Whether choosing a preset for `entry` should first ask if the sets already logged were that preset too
    /// (exercise-presets 05, the user's option B): only when completed sets are filed under "None". Switching from one
    /// named preset to another never asks — that is D36's new entry.
    static func asksToAdoptLoggedSets(_ entry: ExerciseEntry) -> Bool {
        acceptsPresetChange(entry) && entry.snapshotCapturedAt != nil
            && entry.snapshotPresetID == nil && orderedSets(of: entry).contains { $0.completedAt != nil }
    }

    /// The user's answer "yes, those sets were <preset> too" (exercise-presets 05, option B, amending D36): files the
    /// entry — and so every set already logged in it — under `preset`, so their records, "last time" and prefill count
    /// there. D36's rule that a logged set is never relabelled into a variation it was not performed in still holds:
    /// this runs only on the user's own word, and only from "None" (`asksToAdoptLoggedSets`). Returns false, changing
    /// nothing, when that does not hold or the preset belongs to another exercise (D37).
    ///
    /// Untouched inherited drafts take their weight and reps from the entry's own last completed set, as B1's
    /// carry-forward does (`addSet`): those sets are now this preset's, so their numbers are evidence about it — while
    /// a value prefilled from earlier None workouts is not (codex-review-05 #4). Typed values are left alone, and so
    /// is each row's bar (05b #1).
    ///
    /// A failed save puts back everything this changed — and nothing else — and rethrows, so the entry never reads as
    /// adopted while the store says otherwise, and a later unrelated save cannot persist half of it (codex-review-05 #8).
    @discardableResult
    func adoptPreset(
        _ preset: ExercisePreset, forLoggedSetsOf entry: ExerciseEntry, confirmedSetIDs: Set<PersistentIdentifier>? = nil
    ) throws -> Bool {
        guard Self.asksToAdoptLoggedSets(entry), let preset = Self.usablePreset(preset, for: entry) else { return false }
        // The user answered about the sets the question named. A set completed since — the Lock Screen's Done while
        // the question or a retry was up — was not part of that answer, so nothing moves and the card asks again
        // (codex-review-05c #4).
        if let confirmedSetIDs, confirmedSetIDs != Self.completedSetIDs(of: entry) { return false }
        let sets = Self.orderedSets(of: entry)
        guard let source = sets.last(where: { $0.completedAt != nil }) else { return false }
        let drafts = sets.filter { $0.completedAt == nil }
        let before = (preset: entry.preset, id: entry.snapshotPresetID, name: entry.snapshotPresetName,
                      drafts: drafts.map(DraftValues.init))

        entry.preset = preset
        entry.snapshotPresetID = preset.id
        entry.snapshotPresetName = preset.name
        for draft in drafts {
            guard draft.prefilledAt != nil else {
                draft.forgetWhereFrom() // the set is the user's; what is still a suggestion in it is not this preset's
                continue
            }
            // The numbers come from the adopted set; the row's bar and unit stay its own. A bar the user picked or
            // cleared on this row keeps `prefilledAt` (the total did not change), and putting the source's bar back
            // would silently change the plates per side (codex-review-05b #1). A row in another unit cannot take the
            // number as it stands, so it is emptied, as any context change does (`clearUntouchedDrafts`).
            // The same check as picking a bar (`applyBar`): a total lighter than the row's bar is no weight at all —
            // its plates per side would be negative (codex-review-05c #1) — so the row is left empty to type.
            let fitsBar = draft.barWeightValue.map { bar in (source.weightValue ?? 0) >= bar } ?? true
            // On a plate-loaded machine, one side or both when nobody knows which: not a number to carry (gym logging 03).
            if draft.weightUnit == source.weightUnit, fitsBar, !PlateLoading.isUnknown(source) {
                draft.reps = source.reps
                draft.weightValue = source.weightValue
                draft.normalizedKg = source.normalizedKg
                if !Self.offersPerSide(entry) { draft.weightEntry = source.weightEntry == nil ? nil : .total }
                draft.markFilled(from: .setBefore)
            } else {
                draft.emptyNumbers()
            }
        }
        do {
            try persist(context)
        } catch {
            entry.preset = before.preset
            entry.snapshotPresetID = before.id
            entry.snapshotPresetName = before.name
            for (draft, values) in zip(drafts, before.drafts) { values.apply(to: draft) }
            throw error
        }
        return true
    }

    /// The completed sets of `entry` — what the "already logged" question is about. The rows themselves: two sets can share an
    /// `id`, and one logged since must count as another (codex-review-02c #3, gym logging 02).
    static func completedSetIDs(of entry: ExerciseEntry) -> Set<PersistentIdentifier> {
        Set(orderedSets(of: entry).filter { $0.completedAt != nil }.map(\.persistentModelID))
    }

    /// The inheritable fields of a set row, for re-seeding and restoring drafts.
    private struct DraftValues {
        var reps: Int?
        var weightValue: Double?
        var weightUnit: WeightUnit
        var normalizedKg: Double?
        var barWeightValue: Double?
        var barNormalizedKg: Double?
        var prefilledAt: Date?
        var weightSource: SetNumberSource?
        var repsSource: SetNumberSource?
        var weightEntry: WeightEntry?

        init(reps: Int?, weightValue: Double?, weightUnit: WeightUnit, normalizedKg: Double?,
             barWeightValue: Double?, barNormalizedKg: Double?, prefilledAt: Date?) {
            self.reps = reps; self.weightValue = weightValue; self.weightUnit = weightUnit
            self.normalizedKg = normalizedKg; self.barWeightValue = barWeightValue
            self.barNormalizedKg = barNormalizedKg; self.prefilledAt = prefilledAt
        }

        init(_ set: SetRecord) {
            self.init(reps: set.reps, weightValue: set.weightValue, weightUnit: set.weightUnit,
                      normalizedKg: set.normalizedKg, barWeightValue: set.barWeightValue,
                      barNormalizedKg: set.barNormalizedKg, prefilledAt: set.prefilledAt)
            (weightSource, repsSource, weightEntry) = (set.weightSource, set.repsSource, set.weightEntry)
        }

        func apply(to set: SetRecord) {
            set.reps = reps; set.weightValue = weightValue; set.weightUnit = weightUnit
            set.normalizedKg = normalizedKg; set.barWeightValue = barWeightValue
            set.barNormalizedKg = barNormalizedKg; set.prefilledAt = prefilledAt
            (set.weightSource, set.repsSource, set.weightEntry) = (weightSource, repsSource, weightEntry)
        }
    }

    /// Starts a new entry carrying `machine`/`freeWeightTag`/`preset`, ordered
    /// right after `entry`, and moves its uncompleted rows across.
    ///
    /// One implementation, because there are two ways to change an entry's
    /// context (equipment, D19; variation, D36) and they must behave
    /// identically. They did not: the duplicate let the "inherited values do
    /// not cross a context change" rule be written once and missed once
    /// (codex-review, standards finding 2).
    /// Re-files a draft-or-running entry under its dumbbell counterpart
    /// (milestone 9, ticket 04): the equipment sheet offers "Log as Dumbbell
    /// Bench Press instead" where it used to offer the Dumbbell tag, so the
    /// old split — dumbbell sets under a barbell-named exercise — cannot
    /// re-grow. Same lifecycle rule as `chooseEquipment` (D19): a draft entry
    /// is edited in place; a frozen one gets a NEW entry for the counterpart
    /// and its draft rows move over. The preset is dropped either way — a
    /// preset belongs to its exercise (D37).
    ///
    /// Deliberately NOT a general "switch exercise": it only accepts an entry
    /// whose exercise has a mapped counterpart present in the store, and
    /// returns nil otherwise (codex-review 04). The tag is `.dumbbell` by
    /// definition of the operation, not guessed from the target's tags.
    @discardableResult
    func switchToDumbbellCounterpart(of entry: ExerciseEntry) throws -> ExerciseEntry? {
        guard !entry.isDeleted,
              let sourceID = entry.exercise?.id,
              let targetID = DumbbellCounterparts.counterpart(of: sourceID)
        else { return nil }
        let descriptor = FetchDescriptor<Exercise>(predicate: #Predicate { $0.id == targetID })
        // The same row the Equipment sheet names when several share the id (`ExerciseByID`, codex-review-04b #1) — never
        // whichever the fetch returned first.
        guard let exercise = ExerciseByID.resolve(try context.fetch(descriptor))[targetID] else { return nil }
        let tag: EquipmentTag? = .dumbbell
        guard entry.snapshotCapturedAt != nil else {
            try context.saveWhole(by: persist) {
                entry.exercise = exercise
                entry.machine = nil
                entry.freeWeightTag = tag
                entry.preset = nil
                // Provisional snapshot, exactly as `addEntry` sets it; the
                // authoritative capture still happens at first completion (D23).
                entry.snapshotExerciseID = exercise.id
                entry.snapshotLoadType = exercise.loadType
                entry.snapshotExerciseName = exercise.name
                clearBars(of: entry)
                clearUntouchedDrafts(of: entry)
                try PlateLoading.settle(entry, in: context) // no machine: no sides
            }
            return entry
        }
        return try split(entry, machine: nil, freeWeightTag: tag, preset: nil, exercise: exercise)
    }

    private func split(
        _ entry: ExerciseEntry,
        machine: MachineInstance?,
        freeWeightTag: EquipmentTag?,
        preset: ExercisePreset?,
        exercise newExercise: Exercise? = nil
    ) throws -> ExerciseEntry {
        guard let workout = entry.workout, let exercise = newExercise ?? entry.exercise else { return entry }
        // What this changes, so a failed save can put exactly that back — leaving unrelated pending edits for a retry
        // (codex-review-05b #4): every entry's order and superset group, and every set of this entry.
        let entriesBefore = Self.orderedEntries(of: workout).map { ($0, $0.order, $0.supersetGroupID) }
        let setsBefore = Self.orderedSets(of: entry).map { ($0, $0.order, DraftValues($0)) }
        var createdSet: SetRecord?
        // The new entry sits right after the old one, so carrying the group id
        // keeps a superset's adjacency run intact (D48). Without this, a
        // split inside a superset severed it and changed when rest was taken
        // (codex-review 04, high). Carried ONLY when the source is genuinely
        // grouped: copying a stale one-member group would make the pair a
        // two-entry "superset" that the prune below then believes
        // (codex-review 04b). Prune afterwards regardless.
        let supersetGroupID = Supersets.isGrouped(entry, in: workout) ? entry.supersetGroupID : nil
        // A preset change leaves the bar in the user's hands; an equipment
        // change does not (see `clearBars`). One split serves both, so the
        // difference has to be read from the arguments rather than assumed.
        let equipmentChanged =
            entry.machine?.id != machine?.id || entry.freeWeightTag != freeWeightTag
        var entries = Self.orderedEntries(of: workout)
        let newEntry = ExerciseEntry(
            order: 0,
            freeWeightTag: machine == nil ? freeWeightTag : nil,
            workout: workout,
            exercise: exercise,
            machine: machine,
            preset: validated(preset, for: entry),
            snapshotExerciseID: exercise.id,
            snapshotLoadType: exercise.loadType,
            snapshotExerciseName: exercise.name)
        newEntry.supersetGroupID = supersetGroupID
        context.insert(newEntry)
        if let position = entries.firstIndex(where: { $0.id == entry.id }) {
            entries.insert(newEntry, at: position + 1)
        } else {
            entries.append(newEntry)
        }
        renumber(entries)
        Supersets.pruneOrphanGroups(in: workout)

        // Draft rows move to the new entry, preserving relative order;
        // completed sets stay behind. Values the row *inherited* — cross-workout
        // prefill or within-session carry-forward — describe the context being
        // left, so the row moves and the false comparison does not (D36).
        let drafts = Self.orderedSets(of: entry).filter { $0.completedAt == nil }
        // Each draft takes its own target with it (D100): logging the last of them finishes the planned exercise. By the
        // set's place in the card, since sets can be logged out of order; a set beyond the plan has none. The old entry
        // keeps the plan it was started from.
        newEntry.plannedRepsBySet = zip(Self.orderedSets(of: entry), entry.plannedRepsBySet)
            .filter { $0.0.completedAt == nil }.map(\.1)
        for (offset, draft) in drafts.enumerated() {
            draft.entry = newEntry
            draft.order = offset
            if equipmentChanged {
                draft.barWeightValue = nil
                draft.barNormalizedKg = nil
            }
            draft.leaveContext()
        }
        renumber(sets: Self.orderedSets(of: entry))
        if drafts.isEmpty {
            let set = SetRecord(
                order: 0, weightUnit: defaultUnit(for: newEntry), entry: newEntry)
            context.insert(set)
            createdSet = set
        }
        do {
            if equipmentChanged {
                try PlateLoading.equipmentChanged(newEntry, in: context)
            } else {
                try PlateLoading.settle(newEntry, in: context)
            }
            try persist(context)
        } catch {
            for (set, order, values) in setsBefore {
                set.entry = entry
                set.order = order
                values.apply(to: set)
            }
            // Detached first: an unsaved delete can linger in the inverse arrays until the next save.
            if let createdSet { createdSet.entry = nil; context.delete(createdSet) }
            newEntry.workout = nil
            newEntry.exercise = nil
            newEntry.machine = nil
            newEntry.preset = nil
            context.delete(newEntry)
            for (other, order, group) in entriesBefore {
                other.order = order
                other.supersetGroupID = group
            }
            throw error
        }
        return newEntry
    }

    // MARK: - Sets

    /// Appends a draft set.
    ///
    /// B1 (ticket 17) — within-session carry-forward: the row is seeded from
    /// the entry's last **completed** set (weight value, unit, reps) and
    /// arrives uncompleted, so a repeat set costs one tap — the same contract
    /// as ticket 11's cross-workout prefill. On a 4-set exercise the numbers
    /// are typed once.
    ///
    /// With nothing completed yet the old behaviour stands: the last row's
    /// unit as entered (else the precedence chain machine → gym → app
    /// preference) and no values, leaving ticket 11's prefill to populate the
    /// row from previous workouts.
    @discardableResult
    func addSet(to entry: ExerciseEntry) throws -> SetRecord {
        try saveNewSet(in: entry)
    }

    /// Saves a new row, or takes exactly it back. Never `rollback()`: before iOS 27.3, undoing an insert that way empties the
    /// entry's links nobody has read yet (its workout, exercise, machine and preset) until it is loaded again. What is already
    /// pending is saved first, as in `saveWhole`; a row taken back leaves the context changed, with nothing in it to write —
    /// except when the store itself refused the row: a later save can then still write it (work-record/refused-saves).
    @discardableResult
    private func saveNewSet(in entry: ExerciseEntry, _ fill: (SetRecord) -> Void = { _ in }) throws -> SetRecord {
        if context.hasChanges { try persist(context) }
        let before = Self.orderedSets(of: entry).map { ($0, DraftValues($0)) }
        let set = stageSet(in: entry)
        do {
            try PlateLoading.settle(entry, in: context)
            fill(set)
            try persist(context)
        } catch {
            for (other, values) in before { values.apply(to: other) }
            set.entry = nil
            context.delete(set)
            throw error
        }
        return set
    }

    /// Add Set's new row, not saved.
    private func stageSet(in entry: ExerciseEntry) -> SetRecord {
        let existing = Self.orderedSets(of: entry)
        let lastLogged = existing.last { $0.completedAt != nil }
        // One side or both, and nobody knows which (gym logging 03): not a number to carry, nor its reps.
        let carryForward = lastLogged.flatMap { PlateLoading.isUnknown($0) ? nil : $0 }
        // Every inherited field comes from one row. Falling back only the bar
        // to a differently configured draft can pair 45 lb with a kg total.
        let source = lastLogged ?? existing.last
        let unit = source?.weightUnit
            ?? defaultUnit(for: entry)
        // The bar comes from the same row as the unit, so the two always agree
        // (D40) — a bar's weight is stated in its own unit, and pairing a 20 kg
        // bar with an lb row would read as a 20 lb one.
        let set = SetRecord(
            order: (existing.last?.order).map { $0 + 1 } ?? 0,
            type: existing.last?.type ?? .working,
            reps: carryForward?.reps,
            weightValue: carryForward?.weightValue,
            weightUnit: unit,
            // Carried from the same source set, so it already matches `unit`.
            normalizedKg: carryForward?.normalizedKg,
            barWeightValue: source?.barWeightValue,
            barNormalizedKg: source?.resolvedBarWeight?.normalizedKg,
            // Carry-forward is inherited too: it comes from a completed set of
            // *this* entry, which is exactly the context a preset switch leaves
            // behind (D36).
            entry: entry)
        if carryForward != nil { set.markFilled(from: .setBefore) }
        // With the number, so it is known for a total; `PlateLoading.settle` then reads it as the card's open sets are read.
        set.weightEntry = carryForward?.weightEntry
        context.insert(set)
        return set
    }

    /// Deletes `set`. The drafts after it move up a place and take last time's numbers for it, in the same save
    /// (`PerformanceHistory.updatingDrafts`). `history`: the caller's, when it already holds the finished entries.
    func deleteSet(_ set: SetRecord, history: PerformanceHistory? = nil,
                   keepsBar: (SetRecord) -> Bool = { _ in false }) throws {
        try context.saveWhole(by: persist) {
            guard let entry = set.entry else { return context.delete(set) }
            try (history ?? PerformanceHistory(context: context)).updatingDrafts(of: entry, keepsBar: keepsBar) {
                context.delete(set)
                renumber(sets: Self.orderedSets(of: entry).filter { $0 !== set })
            }
        }
    }

    /// Set-type cycle: working → warmup → failure → drop → working. The row's
    /// marker is a menu now (E5), so this is the keep-it-honest fallback path
    /// rather than the primary control — it still has to visit every type.
    func cycleSetType(_ set: SetRecord) throws {
        let next: SetType = switch set.type {
        case .working: .warmup
        case .warmup: .failure
        case .failure: .drop
        case .drop: .working
        }
        try setType(next, of: set)
    }

    /// Direct set-type pick (E5, ticket 17): the row's marker is a menu with
    /// named options, so the type can be chosen instead of cycled blindly.
    /// Another type changes which of last time's sets this one and the card's other drafts stand for: they follow in the same save,
    /// as for `deleteSet`.
    func setType(_ type: SetType, of set: SetRecord, history: PerformanceHistory? = nil,
                 keepsBar: (SetRecord) -> Bool = { _ in false }) throws {
        guard set.type != type else { return }
        try context.saveWhole(by: persist) {
            guard let entry = set.entry else { return set.type = type }
            try (history ?? PerformanceHistory(context: context)).updatingDrafts(of: entry, keepsBar: keepsBar) {
                set.type = type
            }
        }
    }

    /// Weight-field commit (end-editing). Empty or unparseable input clears
    /// the draft value; a valid value recomputes `normalizedKg` atomically
    /// through `StoredWeight` (D25).
    func commitWeight(_ text: String, for set: SetRecord) throws {
        try saveValues(of: set) {
            let stored = Self.weightValue(from: text).flatMap { StoredWeight(value: $0, unit: set.weightUnit) }
            set.weightValue = stored?.value
            set.normalizedKg = stored?.normalizedKg
            markTypedTotal(set)
            // Typed, not inherited — a context change must not clear this.
            set.markOwn(.weight)
        }
    }

    /// Typed in a box that took the total, or on a bar, on any equipment: whatever the number before it meant, this one is known
    /// (`PlateLoading`). An emptied box says nothing, except on a plate-loaded machine, where it is read as the card is.
    /// Open sets only: a logged one, corrected in its row, keeps what logging it decided (codex-review-03d #3).
    private func markTypedTotal(_ set: SetRecord) {
        guard set.completedAt == nil else { return }
        let isAsked = set.entry.map(Self.offersPerSide) ?? false
        set.weightEntry = set.weightValue != nil || isAsked ? .total : nil
    }

    /// Reps-field commit (end-editing).
    func commitReps(_ text: String, for set: SetRecord) throws {
        try saveValues(of: set) {
            set.reps = Self.repsValue(from: text)
            set.markOwn(.reps)
        }
    }

    /// Changes what a set's boxes hold and saves it. After a failed save the set holds what it held before, so the screen
    /// does not go on from a value the store never got, and no later save slips it in. Only this set's own values are put
    /// back: other edits waiting in the context are not this one's to undo (weight precision 01, codex-review-01b #2).
    private func saveValues(of set: SetRecord, _ change: () -> Void) throws {
        let before = DraftValues(set)
        change()
        do { try persist(context) } catch {
            before.apply(to: set)
            throw error
        }
    }

    /// kg/lb toggle: reinterprets the as-entered value in the other unit —
    /// never a silent conversion — recomputing `normalizedKg` (D25).
    ///
    /// Refused in bar mode (D40): the row's unit follows its bar, and
    /// reinterpreting "20" in the other unit would turn a 20 kg bar into a
    /// 20 lb one — a different piece of equipment, chosen by a stray tap. The
    /// UI disables the badge, so reaching this is a programming error; the
    /// service is the honest boundary, not the view.
    ///
    /// `typed`: text in the weight box not saved yet. It is saved with the switch or not at all — a number stored in the
    /// unit the user has just left would be a wrong weight (weight precision 01, codex-review-01c #1).
    func toggleUnit(of set: SetRecord, typed: String? = nil) throws {
        guard set.barWeightValue == nil else { return }
        try saveValues(of: set) {
            set.weightUnit = set.weightUnit.toggled
            // On a plate-loaded machine what is typed is one side, in either unit.
            if let typed {
                set.weightValue = Self.total(fromTyped: typed, for: set)
                if !set.weightReading.takesPlates { markTypedTotal(set) }
            }
            if set.weightValue == nil { set.normalizedKg = nil }
            if let value = set.weightValue {
                set.normalizedKg = StoredWeight(value: value, unit: set.weightUnit)?.normalizedKg
            }
            // The user's own reading of the number: no longer last time's, so a change of machine must not empty it.
            set.markOwn(.weight)
        }
    }

    // MARK: Bar mode (D39–D40)

    /// Whether a bar may be chosen for this entry: barbell and Smith work is
    /// loaded by hanging plates on a bar of known weight, and nothing else in
    /// the app is. A bar row on a cable pulldown would be noise.
    ///
    /// Two ways to be barbell work, because the app offers two ways to record
    /// it: the free-weight tag (D7 — barbells are not machines), and a machine
    /// instance whose category (its own, D96, or its catalog model's) is a rack or Smith (D24's `rackOrSmith`).
    /// Missing the second would hide the bar exactly where it is least
    /// guessable — a Smith carriage's weight is not written on it, and a squat
    /// rack picked from the catalog is a barbell station by any other name.
    static func offersBar(_ entry: ExerciseEntry) -> Bool {
        guard !entry.isDeleted else { return false }
        if let machine = entry.machine {
            return machine.shownEquipmentType == .rackOrSmith  // D96: a category the user gave counts too
        }
        switch entry.freeWeightTag {
        case .barbell, .smith: return true
        default: return false
        }
    }

    /// Picks the bar for `entry` (D39), or clears bar mode with nil.
    ///
    /// Applies to the entry's **uncompleted** rows only. A completed set keeps
    /// the bar it was logged under for the same reason it keeps its weight —
    /// changing history is not what picking up a different bar means.
    ///
    /// The stored weight is the total either way, so switching modes never
    /// rewrites it: clearing a bar leaves the same total sitting in the field,
    /// and choosing one re-reads that total as bar + plates. The value is
    /// dropped only when it cannot honestly be re-read — a row entered in the
    /// other unit (D25 forbids converting it silently, D40 forbids
    /// reinterpreting it) or a total lighter than the bar itself.
    func chooseBar(_ bar: BarPreset?, for entry: ExerciseEntry) throws {
        try applyBar(bar?.barWeight, for: entry)
    }

    /// Picker entry point: a validated bar travels as one domain value rather
    /// than a loose value/unit pair.
    func chooseBar(_ bar: BarWeight, for entry: ExerciseEntry) throws {
        try applyBar(bar, for: entry)
    }

    func clearBar(for entry: ExerciseEntry) throws {
        try applyBar(nil, for: entry)
    }

    /// Custom-bar entry point: any positive weight in either unit.
    func chooseBar(weight: Double?, unit: WeightUnit, for entry: ExerciseEntry) throws {
        try applyBar(weight.flatMap { BarWeight(value: $0, unit: unit) }, for: entry)
    }

    /// One storage boundary for preset and custom bars. `BarWeight` keeps the
    /// entered value, unit, and normalized value together before any row is
    /// touched, so they are written and carried as one fact.
    private func applyBar(_ bar: BarWeight?, for entry: ExerciseEntry) throws {
        let sets = Self.orderedSets(of: entry)
        // With every row already logged — the ordinary state after finishing a
        // set, since rows are only ever added deliberately — the pick has
        // nothing to land on, and a control that silently does nothing is the
        // failure mode this codebase keeps rediscovering. Picking a bar is a
        // statement about the next set, so make one.
        if sets.allSatisfy({ $0.completedAt != nil }) {
            try saveNewSet(in: entry) { stageBar(bar, on: $0) }
        } else {
            try context.saveWhole(by: persist) {
                for set in sets where set.completedAt == nil { stageBar(bar, on: set) }
            }
        }
    }

    private func stageBar(_ bar: BarWeight?, on set: SetRecord) {
        guard let bar else {
            // Bar cleared: the number in the field was always the total, so
            // it stays exactly as it is and only its *label* changes.
            set.barWeightValue = nil
            set.barNormalizedKg = nil
            return
        }
        if set.weightUnit != bar.unit
            || (set.weightValue.map { $0 < bar.value } ?? false) {
            // Numbers nobody typed go together: the reps left behind would pass for the user's own, and keep the next
            // preset's or machine's from being offered (codex-review-02 #2).
            if set.prefilledAt != nil {
                set.emptyNumbers()
            } else {
                set.weightValue = nil
                set.normalizedKg = nil
                if set.weightSource != .own { set.weightSource = nil }
            }
        }
        set.weightUnit = bar.unit
        set.barWeightValue = bar.value
        set.barNormalizedKg = bar.normalizedKg
    }

    /// The weight box's commit (end-editing), in whatever the box means (`SetRecord.weightReading`): on a bar or a
    /// plate-loaded machine the text is what the user hung on **one** side, and what gets stored is the total
    /// (`BarbellMath.total`) — the invariant every record in the app depends on.
    ///
    /// Any other row's text is its total: falling through to `commitWeight` keeps a mode change mid-edit from
    /// silently doubling the user's number.
    func commitPerSide(_ text: String, for set: SetRecord) throws {
        let reading = set.weightReading
        guard reading.takesPlates else {
            return try commitWeight(text, for: set)
        }
        try saveValues(of: set) {
            let stored = Self.weightValue(from: text).flatMap {
                StoredWeight(value: reading.total(from: $0), unit: set.weightUnit)
            }
            set.weightValue = stored?.value
            set.normalizedKg = stored?.normalizedKg
            if set.barWeightValue != nil { markTypedTotal(set) }
            // Typed, not inherited — a context change must not clear this.
            set.markOwn(.weight)
        }
    }

    /// The plates on one side a row is showing, derived from its stored total.
    /// nil when the row takes a total, has no weight yet, or holds a total lighter than its
    /// own bar (`BarbellMath.platesPerSide` refuses to invent negative plates).
    static func platesPerSide(of set: SetRecord) -> Double? {
        guard !set.isDeleted, set.weightReading.takesPlates, let total = set.weightValue
        else { return nil }
        return set.weightReading.entered(from: total)
    }

    // MARK: One side or the total (gym logging 03)

    /// Whether this entry's weight can be entered as the plates on one side: a plate-loaded machine (its own category, D96, or its
    /// model's) and an exercise whose weight is what is lifted. Assistance, added weight and reps-only exercises have no sides.
    static func offersPerSide(_ entry: ExerciseEntry) -> Bool {
        guard entry.isLive, let machine = entry.machine, machine.isLive else { return false }
        return machine.shownEquipmentType == .plateLoaded && entry.effectiveLoadType == .weighted
    }

    /// The card's switch, for the sets still to be logged. A number in the box stays the same weight and is only read again, as
    /// when a bar is cleared; logged sets keep how they were entered. The exception is an old number of unknown meaning, which *One
    /// side* empties (`PlateLoading.choose`). With every set logged it adds one, as picking a bar does.
    ///
    /// That emptying is why a refused save is put back value by value and not with `saveWhole`: the old numbers assigned again also
    /// replace what Core Data may have kept of the change, which a later save wrote after a `rollback()` (codex-review-03e #1).
    func chooseWeightEntry(_ way: WeightEntry, for entry: ExerciseEntry) throws {
        guard Self.offersPerSide(entry) else { return }
        let sets = Self.orderedSets(of: entry)
        if sets.allSatisfy({ $0.completedAt != nil }) {
            try saveNewSet(in: entry) { $0.weightEntry = way }
        } else {
            if context.hasChanges { try persist(context) }
            let before = sets.filter { $0.completedAt == nil }.map { ($0, DraftValues($0)) }
            do {
                try PlateLoading.choose(way, for: entry, in: context)
                if context.hasChanges { try persist(context) }
            } catch {
                for (set, values) in before { values.apply(to: set) }
                throw error
            }
        }
    }

    // MARK: Loggability (A1)

    /// A1 (ticket 17) — the honesty gate on completion. A row may only be
    /// logged once it says something true: positive reps always, plus a
    /// weight *value* for every load type that carries one.
    ///
    /// `bodyweight` needs reps alone. `assisted` and `bodyweightPlus` need a
    /// value but accept `0` — zero assistance and zero added weight are both
    /// meaningful (they mirror ticket 12's record eligibility, `RecordsMath.
    /// isEligible`), whereas *nil* is simply an unanswered question.
    static func isLoggable(
        reps: Int?,
        weightValue: Double?,
        loadType: LoadType
    ) -> Bool {
        guard let reps, reps > 0 else { return false }
        switch loadType {
        case .bodyweight:
            return true
        case .weighted, .assisted, .bodyweightPlus:
            return weightValue != nil
        }
    }

    /// The load type a row is logged under (D19/D23) — see
    /// `ExerciseEntry.effectiveLoadType`.
    static func loadType(of set: SetRecord) -> LoadType {
        guard !set.isDeleted, let entry = set.entry, !entry.isDeleted else {
            return .weighted
        }
        return entry.effectiveLoadType
    }

    static func isLoggable(_ set: SetRecord) -> Bool {
        guard !set.isDeleted else { return false }
        // In bar mode the stored weight is the total (D39); a total lighter than its bar is not a lift that happened,
        // whatever put it there (codex-review-05c #1). Same unit by construction: picking a bar sets the row's unit.
        if let bar = set.barWeightValue, let total = set.weightValue, total < bar { return false }
        // Nor is a number nobody typed that may be one side or both (gym logging 03).
        if PlateLoading.holdsOldSuggestion(set) { return false }
        return isLoggable(
            reps: set.reps,
            weightValue: set.weightValue,
            loadType: loadType(of: set))
    }

    /// A1, asked of a live row: its boxes commit on end-editing and the completing tap is itself the commit, so a typed box
    /// is judged on its text, and an untouched one (nil), which is never saved, on the stored value. Parsing lives here
    /// rather than in the view, and the TOTAL is what is judged, so the check can never enable on input the store will then
    /// refuse. A total lighter than its bar is not a lift, whatever the load type (as `isLoggable(_:)` has it).
    static func isLoggable(_ set: SetRecord, typedWeight: String?, typedReps: String?, loadType: LoadType) -> Bool {
        guard !set.isDeleted else { return false }
        let weight = typedWeight.map { total(fromTyped: $0, for: set) } ?? set.weightValue
        if let bar = set.barWeightValue, let weight, weight < bar { return false }
        if typedWeight == nil, PlateLoading.holdsOldSuggestion(set) { return false }
        return isLoggable(reps: typedReps.map { repsValue(from: $0) } ?? set.reps, weightValue: weight, loadType: loadType)
    }

    /// The total a typed box stands for, as `commitPerSide` stores it (`SetRecord.weightReading`). Nil
    /// for text that is no weight, and for plates whose total is none (too large to be a number).
    static func total(fromTyped text: String, for set: SetRecord) -> Double? {
        guard let value = weightValue(from: text) else { return nil }
        let total = set.weightReading.total(from: value)
        return WeightMath.isValidInput(total) ? total : nil
    }

    /// The weight a field's text stands for: decimal comma accepted, and only
    /// values `StoredWeight` will accept come back — a negative, NaN, or
    /// infinite entry is not a weight, so it reads as *no* value rather than
    /// as a present one the store would silently reject.
    static func weightValue(from text: String) -> Double? {
        guard let value = Double(
                text.trimmingCharacters(in: .whitespaces)
                    .replacingOccurrences(of: ",", with: ".")),
              WeightMath.isValidInput(value) else { return nil }
        return value
    }

    static func repsValue(from text: String) -> Int? {
        Int(text.trimmingCharacters(in: .whitespaces))
    }

    /// Completion toggle. Completing stamps `completedAt`, captures the
    /// entry's context snapshot when it is the first-ever completion (D23),
    /// and upserts GymExerciseMemory. Un-completing clears the stamp and marks
    /// both boxes the user's own (D107); the equipment freeze survives (D19).
    ///
    /// A1: completing an empty (or under-specified) row throws
    /// `WorkoutSessionError.setNotLoggable` — an unlogged set is honest, a set
    /// reading `— × —` in history and feeding records is not. The guard only
    /// ever blocks the completing direction; an already-completed row can
    /// always be un-completed.
    func toggleCompletion(of set: SetRecord, at date: Date = .now) throws {
        if set.completedAt == nil {
            guard Self.isLoggable(set) else {
                throw WorkoutSessionError.setNotLoggable
            }
            // How it was entered is kept for a plate-loaded machine only, and decided here once (`PlateLoading`): the machine's
            // category can be edited later. On a bar, or where the category was edited since, the box did not ask.
            if set.weightEntry != nil, set.barWeightValue != nil || set.entry.map(Self.offersPerSide) != true { set.weightEntry = nil }
            set.completedAt = date
            // Logged as it stood: today's numbers now, also when the user typed none of them and also after an
            // un-complete, so a change of machine or preset no longer empties them.
            set.clearSources()
            if let entry = set.entry {
                if entry.snapshotCapturedAt == nil {
                    captureSnapshot(of: entry, at: date)
                }
                upsertMemory(for: entry, at: date)
            }
            try persist(context)
        } else {
            try context.saveWhole(by: persist) {
                // As the card reads before this set is open again: it joins the others, and its weight is read their way.
                let way = try set.entry.flatMap { Self.offersPerSide($0) ? try PlateLoading.current(of: $0, in: context) : nil }
                set.completedAt = nil
                // What the draft holds now is the user's: logged or corrected, and also emptied, which would otherwise pass for a
                // new set and be filled again after a relaunch (codex-review-02c #2, gym logging 02).
                set.markOwn(.weight)
                set.markOwn(.reps)
                if let entry = set.entry { try PlateLoading.settle(entry, to: way, in: context) }
            }
        }
    }

    // MARK: - Notes

    /// Workout-notes commit (end-editing).
    func commitNotes(_ text: String, for workout: Workout) throws {
        workout.notes = text
        try context.save()
    }

    // MARK: - Snapshot & memory

    /// D23: stable UUIDs + loadType + freeWeightTag + display strings, taken
    /// from the live relationships at first completion and never rewritten.
    private func captureSnapshot(of entry: ExerciseEntry, at date: Date) {
        entry.snapshotCapturedAt = date
        entry.snapshotExerciseID = entry.exercise?.id ?? entry.snapshotExerciseID
        entry.snapshotMachineID = entry.machine?.id
        entry.snapshotModelID = entry.machine?.model?.id
        entry.snapshotGymID = entry.workout?.gym?.id
        entry.snapshotLoadType = entry.exercise?.loadType ?? entry.snapshotLoadType
        entry.snapshotFreeWeightTag = entry.freeWeightTag
        entry.snapshotExerciseName = entry.exercise?.name ?? entry.snapshotExerciseName
        entry.snapshotMachineLabel = entry.machine?.label
        entry.snapshotModelName = entry.machine?.model?.displayName
        entry.snapshotGymName = entry.workout?.gym?.name
        entry.snapshotPresetID = entry.preset?.id
        entry.snapshotPresetName = entry.preset?.name
    }

    /// App-level upsert (no unique constraints under CloudKit): among
    /// existing (gym, exercise) rows the latest `updatedAt` wins (ties by id)
    /// and is updated in place — duplicates are never added to.
    private func upsertMemory(for entry: ExerciseEntry, at date: Date) {
        guard let gymID = entry.workout?.gym?.id,
              let exerciseID = entry.exercise?.id else { return }
        upsertMemory(gymID: gymID, exerciseID: exerciseID, machineID: entry.machine?.id, at: date)
    }

    /// Ticket 23 (the user, 2026-10-23; D66): a machine picked for an exercise while building a template becomes the
    /// user's machine for that exercise at the machine's gym — the memory a template start resolves from (D6), as
    /// if they had logged a set on it. The caller saves.
    func rememberMachine(_ machine: MachineInstance, for exercise: Exercise, at date: Date = .now) {
        guard !machine.archived, let gym = machine.gym, !gym.archived else { return }
        upsertMemory(gymID: gym.id, exerciseID: exercise.id, machineID: machine.id, at: date)
    }

    /// The template editor's picks, staged for the save that writes the template (codex-review-23 #3): returns what
    /// puts every touched memory row back as it was — the caller runs it when that save fails, so a template that
    /// never saved changes no gym's machine. The caller saves.
    func stageMachineMemory(_ picks: [(machine: MachineInstance, exercise: Exercise)], at date: Date = .now) -> () -> Void {
        var restores: [() -> Void] = []
        for pick in picks {
            guard !pick.machine.archived, let gym = pick.machine.gym, !gym.archived else { continue }
            let change = upsertMemory(gymID: gym.id, exerciseID: pick.exercise.id, machineID: pick.machine.id, at: date)
            switch change {
            case .updated(let row, let machineID, let updatedAt):
                restores.append { row.machineID = machineID; row.updatedAt = updatedAt }
            case .inserted(let row):
                restores.append { [context] in context.delete(row) }
            }
        }
        // Newest first, so a row touched twice ends with its original values.
        return { for restore in restores.reversed() { restore() } }
    }

    /// What an upsert changed: the canonical row's previous values, or the row it inserted.
    private enum MemoryChange {
        case updated(GymExerciseMemory, machineID: UUID?, updatedAt: Date)
        case inserted(GymExerciseMemory)
    }

    @discardableResult
    private func upsertMemory(gymID: UUID, exerciseID: UUID, machineID: UUID?, at date: Date) -> MemoryChange {
        let rows = (try? context.fetch(FetchDescriptor<GymExerciseMemory>(
            predicate: #Predicate { $0.gymID == gymID && $0.exerciseID == exerciseID }
        ))) ?? []
        if let canonical = rows.canonical {
            let previous = MemoryChange.updated(canonical, machineID: canonical.machineID, updatedAt: canonical.updatedAt)
            canonical.machineID = machineID
            canonical.updatedAt = date
            return previous
        } else {
            let row = GymExerciseMemory(
                gymID: gymID, exerciseID: exerciseID, machineID: machineID,
                updatedAt: date)
            context.insert(row)
            return .inserted(row)
        }
    }

    // MARK: - Defaults & ordering

    /// Unit-default precedence for a new set (T7, ticket 05 function):
    /// machine → gym → app preference.
    func defaultUnit(for entry: ExerciseEntry) -> WeightUnit {
        let rows = (try? context.fetch(FetchDescriptor<AppPreferences>())) ?? []
        return UnitPrecedence.defaultUnit(
            machine: entry.machine,
            gym: entry.workout?.gym,
            appPreference: AppPreferences.canonical(of: rows)?.unitPreference)
    }

    static func orderedEntries(of workout: Workout) -> [ExerciseEntry] {
        (workout.entries ?? []).sorted { $0.order < $1.order }
    }

    static func orderedSets(of entry: ExerciseEntry) -> [SetRecord] {
        (entry.sets ?? []).sorted { $0.order < $1.order }
    }

    /// The number a set has in its card: warmups are not counted (D26). By the row itself, since two sets can share an `id`.
    static func number(of set: SetRecord, in entry: ExerciseEntry) -> Int {
        orderedSets(of: entry).prefix { $0 !== set }.filter { $0.type != .warmup }.count + 1
    }

    private func renumber(_ entries: [ExerciseEntry]) {
        for (offset, entry) in entries.enumerated() where entry.order != offset {
            entry.order = offset
        }
    }

    private func renumber(sets: [SetRecord]) {
        for (offset, set) in sets.enumerated() where set.order != offset {
            set.order = offset
        }
    }
}
