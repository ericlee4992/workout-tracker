import Foundation
import SwiftData

// Milestone 8, ticket 03 — editing and deleting logged history.
//
// THE DECISION THIS FILE IMPLEMENTS (D47). D23 froze history so the past could
// not be *silently* rewritten: renaming a machine today must not restate what
// you did in March. Editing history deliberately is a different act, and the
// difference has to be written down or D23 quietly dies:
//
//   1. CORRECTING what you actually did — a typo'd weight, a missed rep — is
//      legitimate. The log should describe reality.
//   2. SNAPSHOTS STAY FROZEN. An edit touches the numbers on a set. It must
//      never re-resolve the entry's exercise/machine/gym snapshot to today's
//      values, because that is the drift D23 exists to prevent.
//   3. EDITS ARE MARKED. A silently altered history claims a certainty it does
//      not have, which is the one thing this app refuses to do.
//
// What breaks if 2 is dropped: correct a weight typo on a March set, and the
// row silently re-labels itself with the machine's *current* name and the
// exercise's *current* load type — so a supported dip corrected today would
// restate every March set as assisted. The user would have no way to see it
// happened.

enum HistoryEditing {

    /// A single set's editable numbers. Deliberately NOT the snapshot fields:
    /// there is no path here that can re-point a row at today's catalog.
    struct SetEdit: Equatable {
        var reps: Int?
        var weightValue: Double?
        var weightUnit: WeightUnit
        var setType: SetType
    }

    /// The Edit Set sheet's boxes: filled from a logged set, read back as an edit. The weight box shows two decimals (D25);
    /// left as it was, the exact stored weight is kept, not the rounded text (weight precision 01).
    struct SetDraft: Equatable {
        var repsText = ""
        /// Written only by the user after `init`: any change, also one that ends at the same rounded number, is an edit.
        var weightText = "" { didSet { if weightText != oldValue { weightIsEdited = true } } }
        var unit = WeightUnit.kg
        var setType = SetType.working
        private var storedWeight: Double?
        private var weightIsEdited = false

        /// Before the sheet has read its set.
        init() {}

        init(_ set: SetRecord) {
            repsText = set.reps.map(String.init) ?? ""
            weightText = set.weightValue.map { WeightMath.displayNumber($0) } ?? ""
            storedWeight = set.weightValue
            weightIsEdited = false
            unit = set.weightUnit
            setType = set.type
        }

        var reps: Int? { WorkoutSession.repsValue(from: repsText) }
        var weight: Double? {
            weightIsEdited ? WorkoutSession.weightValue(from: weightText) : storedWeight
        }

        func edit(loadType: LoadType) -> SetEdit {
            // A type that shows no weight box cannot have had its weight edited: a set logged with one keeps it.
            SetEdit(reps: reps, weightValue: loadType.takesWeight ? weight : storedWeight, weightUnit: unit, setType: setType)
        }
    }

    /// Applies an edit to one logged set, re-deriving `normalizedKg` from the
    /// pair it belongs to (D25: value and unit and normalization move together
    /// or the record maths silently disagrees with the display).
    ///
    /// Returns false and changes nothing when the result would not be loggable
    /// — an edit must not be able to put a `— × reps` row into history, which
    /// is what A1 exists to prevent.
    @discardableResult
    static func apply(
        _ edit: SetEdit, to set: SetRecord, at date: Date = .now
    ) -> Bool {
        guard !set.isDeleted else { return false }
        let loadType = WorkoutSession.loadType(of: set)
        guard WorkoutSession.isLoggable(
            reps: edit.reps, weightValue: edit.weightValue, loadType: loadType)
        else { return false }

        // VALIDATE through `StoredWeight`, not by trusting a parsed Double.
        //
        // codex-review (critical): the first version asked only whether the
        // value was non-nil, so a pasted negative, NaN or infinite load was
        // accepted, normalized and written into finished history — poisoning
        // records and potentially breaking JSON encoding of the backup.
        // `StoredWeight` is the type that owns "a weight is valid and its
        // normalization is derived atomically" (D25); going around it was the
        // whole bug.
        var stored: StoredWeight?
        if let value = edit.weightValue {
            guard let valid = StoredWeight(value: value, unit: edit.weightUnit) else {
                return false
            }
            stored = valid
        }

        // BAR PROVENANCE (D39): `weightValue` is the TOTAL and `barWeightValue`
        // is what the bar contributed. codex-review (high): editing the total
        // or the unit while leaving the bar fields alone relabels a 45 lb bar
        // as 45 kg and exports its stale normalization, and can leave a total
        // below the bar it supposedly includes. An edit that cannot keep the
        // pair coherent drops the provenance rather than lying about it.
        if let bar = set.barWeightValue {
            let unitChanged = edit.weightUnit != set.weightUnit
            let totalBelowBar = (edit.weightValue ?? 0) < bar
            if unitChanged || totalBelowBar {
                set.barWeightValue = nil
                set.barNormalizedKg = nil
            }
        }

        set.reps = edit.reps
        // Value, unit and normalization move together or the record maths
        // silently disagrees with what the row displays (D25) — and none of them
        // moves when the user changed neither the number nor its unit.
        if edit.weightValue != set.weightValue || edit.weightUnit != set.weightUnit {
            set.weightValue = stored?.value
            set.weightUnit = edit.weightUnit
            set.normalizedKg = stored?.normalizedKg
        }
        set.type = edit.setType
        markEdited(set.entry?.workout, at: date)
        return true
    }

    /// Deletes one logged set. Returns the entry it belonged to, so a caller
    /// can clean up an entry left with nothing in it.
    @discardableResult
    static func deleteSet(
        _ set: SetRecord, in context: ModelContext, at date: Date = .now
    ) -> ExerciseEntry? {
        guard !set.isDeleted else { return nil }
        let entry = set.entry
        let workout = entry?.workout
        context.delete(set)
        markEdited(workout, at: date)
        return entry
    }

    /// True when this entry has no sets left worth keeping.
    ///
    /// Deleting the last set of an exercise must not leave an entry behind:
    /// history would show the exercise with nothing under it, which reads as a
    /// bug and exports as an empty group.
    static func isEmpty(_ entry: ExerciseEntry) -> Bool {
        guard !entry.isDeleted else { return false }
        return (entry.sets ?? []).filter { !$0.isDeleted }.isEmpty
    }

    /// Re-types ONE historical entry, for the case ticket 02 could not reach.
    ///
    /// codex-review (critical): correcting an exercise's load type fixes only
    /// future sets, because frozen entries keep `snapshotLoadType` (D23/D47).
    /// That left sets already logged under a wrong type permanently ranked in
    /// the wrong direction — a supported dip logged as `weighted` stayed
    /// heaviest-wins forever — which was the user's original complaint.
    ///
    /// This is deliberately NARROW, and the narrowness is the decision:
    ///
    /// - It changes ONE entry, chosen by the user on that workout's screen. It
    ///   is not a bulk re-type of every past entry, because a bulk operation
    ///   over history is the thing D23 exists to prevent.
    /// - It changes ONLY the load type. Exercise identity, machine, gym and
    ///   name stay frozen: re-pointing a row at a different exercise would
    ///   split or merge records silently (D36).
    /// - It marks the workout as edited, like every other correction.
    ///
    /// The set's stored numbers are untouched — what changes is how they are
    /// RANKED. An assisted 30 kg was always 30 kg of assistance; it was only
    /// ever the interpretation that was wrong.
    @discardableResult
    static func retype(
        _ entry: ExerciseEntry, to loadType: LoadType, at date: Date = .now
    ) -> Bool {
        guard !entry.isDeleted, entry.snapshotLoadType != loadType else { return false }
        // Refuse a re-type that would strand sets the new type cannot express:
        // a weighted set with no weight cannot become... it can, but a set with
        // no reps is not loggable under any type, and re-typing must not create
        // a row the store would refuse (A1).
        let sets = (entry.sets ?? []).filter { !$0.isDeleted && $0.completedAt != nil }
        for set in sets {
            guard WorkoutSession.isLoggable(
                reps: set.reps, weightValue: set.weightValue, loadType: loadType)
            else { return false }
        }
        entry.snapshotLoadType = loadType
        markEdited(entry.workout, at: date)
        return true
    }

    /// Adds an exercise to a workout that is already finished.
    ///
    /// Requested 2026-08-29: "for editing history I should not only be able to
    /// edit exercises but also be able to add or remove exercises from a
    /// session." The honest case is forgetting to log something you actually
    /// did, which the log should be able to describe.
    ///
    /// The snapshot is captured IMMEDIATELY, from today's exercise definition.
    /// That needs saying plainly: a live workout freezes its snapshot when the
    /// first set completes (D19), but there is no live phase here, so the best
    /// available answer is what the exercise means now. It is the same
    /// compromise a user makes by adding the row at all — and the workout is
    /// marked as edited, so the log never claims this was captured live.
    ///
    /// Equipment is deliberately left nil rather than guessed at. The app does
    /// not know which machine was used weeks ago, and inventing one would be
    /// the fabricated context D23 exists to prevent.
    ///
    /// Returns the entry and its one draft set; the caller must give that set
    /// real values or delete the pair — an entry with no loggable set would
    /// show in history as an exercise with nothing under it.
    static func addEntry(
        for exercise: Exercise,
        to workout: Workout,
        in context: ModelContext,
        at date: Date = .now
    ) -> (entry: ExerciseEntry, set: SetRecord)? {
        guard !workout.isDeleted, !exercise.isDeleted else { return nil }
        let order = (WorkoutSession.orderedEntries(of: workout).last?.order).map { $0 + 1 } ?? 0
        let entry = ExerciseEntry(
            order: order,
            workout: workout,
            exercise: exercise,
            snapshotCapturedAt: date,
            snapshotExerciseID: exercise.id,
            snapshotLoadType: exercise.loadType,
            snapshotExerciseName: exercise.name)
        context.insert(entry)
        let set = SetRecord(order: 0, type: .working, entry: entry)
        set.completedAt = date
        context.insert(set)
        markEdited(workout, at: date)
        return (entry, set)
    }

    /// Adds one set to an exercise of a finished workout (Floodlight ticket 05: the exercise's
    /// menu offers Add Set, as Add Exercise already could). The new set is completed at `date`,
    /// working, in the unit of the exercise's last set and with no numbers yet: the caller opens
    /// it in the set editor and removes it again if the user leaves without values
    /// (`pruneAbandonedSet`), so history never shows an empty row. Marked as an edit.
    static func addSet(
        to entry: ExerciseEntry, in context: ModelContext, at date: Date = .now
    ) -> SetRecord? {
        guard !entry.isDeleted, let workout = entry.workout, !workout.isDeleted,
              workout.finishedAt != nil else { return nil }
        let sets = WorkoutSession.orderedSets(of: entry)
        let set = SetRecord(order: (sets.last?.order).map { $0 + 1 } ?? 0, type: .working, entry: entry)
        if let unit = sets.last?.weightUnit { set.weightUnit = unit }
        // As the sets beside it (gym logging 03). The editor takes the total and says "45 × 2 = 90 lb" under it.
        set.weightEntry = sets.last?.weightEntry
        set.completedAt = date
        context.insert(set)
        markEdited(workout, at: date)
        return set
    }

    /// Removes a set the user added and abandoned without loggable values, and its exercise
    /// when that leaves it empty. Returns true when something was removed.
    @discardableResult
    static func pruneAbandonedSet(_ set: SetRecord, in context: ModelContext) -> Bool {
        guard !set.isDeleted, !WorkoutSession.isLoggable(set) else { return false }
        let entry = set.entry
        context.delete(set)
        if let entry { pruneIfEmpty(entry, in: context) }
        return true
    }

    /// The workout's notes, edited in History — reopening D47 for a third non-number field (the
    /// user's decision, 2026-09-27, as D50 did for the name): notes are authored, not captured,
    /// and nothing downstream reads them, but a workout whose note changed later says so. Marked
    /// like every other edit; refuses a running workout (not history yet). Surrounding
    /// whitespace is trimmed; returns false when nothing would change.
    @discardableResult
    static func setNotes(_ workout: Workout, to text: String, at date: Date = .now) -> Bool {
        guard !workout.isDeleted, workout.finishedAt != nil else { return false }
        let next = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard next != workout.notes else { return false }
        workout.notes = next
        markEdited(workout, at: date)
        return true
    }

    /// Removes a whole exercise, and every set under it, from a past workout.
    @discardableResult
    static func deleteEntry(
        _ entry: ExerciseEntry, in context: ModelContext, at date: Date = .now
    ) -> Bool {
        guard !entry.isDeleted else { return false }
        let workout = entry.workout
        context.delete(entry)
        markEdited(workout, at: date)
        // D48 groups by adjacency, so removing a member can leave a superset
        // holding one. Same repair the active workout does on delete.
        if let workout, !workout.isDeleted { Supersets.pruneOrphanGroups(in: workout) }
        return true
    }

    /// Ticket 20 (the user, 2026-10-18): removes one recorded cardio activity from a past workout —
    /// its time, distance, route and splits go with it; the workout's heart-rate samples and its
    /// other content stay. Refuses a running workout (not history yet) and the workout's only
    /// content (`isOnlyContent`): a workout with nothing left in it is deleted as a workout instead,
    /// through the confirmation that names what goes. The caller saves.
    @discardableResult
    static func deleteCardio(
        _ segment: CardioSegment, in context: ModelContext, at date: Date = .now
    ) -> Bool {
        guard !segment.isDeleted, let workout = segment.workout, !workout.isDeleted,
              workout.finishedAt != nil, !isOnlyContent(segment) else { return false }
        context.delete(segment)
        markEdited(workout, at: date)
        return true
    }

    /// True when deleting `segment` would leave its workout with no completed set and no other
    /// recorded cardio.
    static func isOnlyContent(_ segment: CardioSegment) -> Bool {
        guard let workout = segment.workout, !workout.isDeleted else { return true }
        return workout.completedSets.isEmpty && workout.recordedCardio.allSatisfy { $0.id == segment.id }
    }

    /// Removes an entry that has been emptied by deletions.
    static func pruneIfEmpty(_ entry: ExerciseEntry, in context: ModelContext) {
        guard isEmpty(entry) else { return }
        context.delete(entry)
    }

    /// What a whole-workout deletion destroys, so the confirmation can name it
    /// rather than asking "are you sure?" about an unknown quantity. This is
    /// the user's only copy of their training history.
    struct DeletionImpact: Equatable {
        var exercises: Int
        var sets: Int
        var volumeKg: Double
    }

    static func impact(ofDeleting workout: Workout) -> DeletionImpact {
        guard !workout.isDeleted else { return DeletionImpact(exercises: 0, sets: 0, volumeKg: 0) }
        let entries = (workout.entries ?? []).filter { !$0.isDeleted }
        var sets = 0
        var inputs: [RecordSetInput] = []
        for entry in entries {
            for set in (entry.sets ?? []) where !set.isDeleted && set.completedAt != nil {
                sets += 1
                inputs.append(RecordSetInput(
                    loadType: entry.snapshotLoadType,
                    exerciseID: entry.snapshotExerciseID,
                    gymID: entry.snapshotGymID,
                    machineID: entry.snapshotMachineID,
                    modelID: entry.snapshotModelID,
                    freeWeightTag: entry.snapshotFreeWeightTag,
                    presetID: entry.snapshotPresetID,
                    setType: set.type, reps: set.reps,
                    weightValue: set.weightValue, weightUnit: set.weightUnit,
                    normalizedKg: set.normalizedKg, completedAt: set.completedAt))
            }
        }
        // `RecordsMath.totalVolumeKg`, NOT a second implementation.
        // codex-review (high): the first version summed every load type, so an
        // assisted set's ASSISTANCE counted as volume — the number quoted to
        // the user would have been larger than the volume they actually lose,
        // and would disagree with every other volume figure in the app.
        return DeletionImpact(
            exercises: entries.count, sets: sets,
            volumeKg: RecordsMath.totalVolumeKg(among: inputs))
    }

    /// Renames a LOGGED workout (D50, reopening D47's "only its numbers" for
    /// this one field). Blank clears the name, returning the title to its
    /// derived form. A rename is an edit to history like any other and is
    /// marked — a workout that quietly changed what it was called claims a
    /// certainty it does not have. Returns false, and marks nothing, when the
    /// stored value would not change.
    ///
    /// Refuses a workout that is still RUNNING: that is not history yet, and
    /// stamping it "edited" would be false. `WorkoutSession.rename` is the
    /// live path (codex-review 02, medium). The caller saves, as every other
    /// mutation in this file expects.
    @discardableResult
    static func rename(_ workout: Workout, to name: String, at date: Date = .now) -> Bool {
        guard !workout.isDeleted, workout.finishedAt != nil else { return false }
        let next = Workout.normalizedName(name)
        guard next != workout.name else { return false }
        workout.name = next
        markEdited(workout, at: date)
        return true
    }

    /// Stamps the workout as edited. Every mutating path above routes through
    /// this — an unmarked edit is the dishonest case.
    private static func markEdited(_ workout: Workout?, at date: Date) {
        guard let workout, !workout.isDeleted else { return }
        workout.historyEditedAt = date
    }
}
