import Foundation
import SwiftData

// Floodlight redesign ticket 11 — what the Lock Screen card and the Dynamic Island are told.
//
// One builder for every pusher: the live screen (with its heart-rate monitor and the rest
// result it saw) and `WorkoutActivityCommands` (a command pressed on the card while the
// workout is minimised or the app is in the background). The rules match the live screen's:
// the next set (`WorkoutSession.nextSet`), its line (the rest bar's, with the unit), the new-best mark
// (`SetBadgeMath`). Live-workout 04: the card shows the current set only, so last time's value is no longer read here.

enum WorkoutActivityContent {
    struct Heart {
        var bpm: Int?
        var zone: HeartRateZone?
    }

    static func make(
        for workout: Workout,
        in context: ModelContext,
        heart: Heart?,
        restResult: WorkoutActivityAttributes.RestResult? = nil,
        degradedRestSetID: UUID? = nil,
        now: Date = .now,
        finishedEntries: [ExerciseEntry]? = nil
    ) -> WorkoutActivityAttributes.ContentState {
        // `finishedEntries`: the live screen's `FinishedHistoryCache` (P1), so the card does not read the whole
        // history again on each commit; the Lock Screen commands, which run without the screen, read it here.
        let entries = WorkoutSession.orderedEntries(of: workout).filter { !$0.isDeleted }
        let sets = entries.flatMap { WorkoutSession.orderedSets(of: $0) }
        let completed = sets.filter { $0.completedAt != nil }.count
        let restSet = workout.restStartedBySetID.flatMap { id in sets.first { $0.id == id } }

        var state = WorkoutActivityAttributes.ContentState(
            heartRateBpm: heart?.bpm,
            // D45: a zone only with a maximum to compute it against — the monitor's rule.
            zoneLabel: heart?.bpm == nil ? nil : heart?.zone?.label,
            restEndsAt: workout.restEndsAt,
            completedSets: completed,
            currentExercise: currentExercise(workout, entries: entries),
            zoneLevel: heart?.bpm == nil ? nil : heart?.zone?.rawValue,
            totalSets: sets.count,
            restStartedAt: workout.restEndsAt == nil ? nil : workout.restStartedAt,
            workoutTitle: workout.historyTitle)

        if workout.restEndsAt != nil, let restSet {
            state.rest = restKind(for: restSet, in: context, degradedRestSetID: degradedRestSetID)
            if let entry = restSet.entry,
               let badges = finishedEntries.map({ SetBadgeMath.badges(for: entry, finishedEntries: $0) })
                    ?? (try? SetBadgeMath.badges(for: entry, in: context)) {
                state.restFollowsNewBest = badges[restSet.id] == .newBest
            }
        }
        state.restResult = restResult
        state.next = nextSet(in: workout, restEntryID: restSet?.entry?.id)
        if let segment = workout.unfinishedCardio {
            state.cardio = cardio(segment, in: workout, now: now)
        }
        state.workoutClock = workoutClock(workout, now: now)
        return state
    }

    /// The parts of a cached card that change without its key changing: the heart reading, the
    /// cardio figures and the workout's clock (a pause or resume changes both; codex-review-17 #1).
    static func refreshed(_ base: WorkoutActivityAttributes.ContentState, for workout: Workout, heart: Heart,
                          now: Date = .now) -> WorkoutActivityAttributes.ContentState {
        var state = base
        state.heartRateBpm = heart.bpm
        state.zoneLabel = heart.bpm == nil ? nil : heart.zone?.label
        state.zoneLevel = heart.bpm == nil ? nil : heart.zone?.rawValue
        state.cardio = workout.unfinishedCardio.map { cardio($0, in: workout, now: now) }
        state.workoutClock = workoutClock(workout, now: now)
        return state
    }

    /// nil (the whole session) unless the workout is cardio-only (ticket 17, D64).
    static func workoutClock(_ workout: Workout, now: Date) -> WorkoutActivityAttributes.WorkoutClock? {
        guard workout.isCardioOnly else { return nil }
        if workout.cardioClockIsWorkoutTime { return .hidden }
        if let open = workout.unfinishedCardio, let start = open.activeStartedAt {
            // Every segment's active time before this stretch began: a fixed instant, so the
            // 2-second tick does not push a new card for a clock the system already ticks.
            return .running(since: start.addingTimeInterval(-workout.cardioActiveSeconds(at: start)))
        }
        return .stopped(seconds: Int(workout.trainingSeconds(at: now)))
    }

    /// The cardio activity, else the last exercise with a completed set, else the last exercise
    /// (the pre-redesign rule).
    static func currentExercise(_ workout: Workout, entries: [ExerciseEntry]) -> String? {
        if let cardio = workout.unfinishedCardio { return cardio.activity.name }
        return entries.last { entry in
            WorkoutSession.orderedSets(of: entry).contains { $0.completedAt != nil }
        }?.snapshotExerciseName ?? entries.last.map { $0.exercise?.name ?? $0.snapshotExerciseName }
    }

    static func restKind(for set: SetRecord, in context: ModelContext,
                         degradedRestSetID: UUID?) -> WorkoutActivityAttributes.RestKind {
        guard let plan = try? RestTimerService(context: context).restPlan(for: set),
              plan.mode == .heartRate, let rule = plan.rule else { return .timer }
        return degradedRestSetID == set.id ? .fallback : .heartRate(targetBpm: rule.thresholdBpm)
    }

    static func nextSet(in workout: Workout, restEntryID: UUID?) -> WorkoutActivityAttributes.NextSet? {
        guard let next = WorkoutSession.nextSet(in: workout), let entry = next.entry else { return nil }
        let name = entry.exercise?.name ?? entry.snapshotExerciseName
        let number = WorkoutSession.number(of: next, in: entry)
        let loadType = entry.effectiveLoadType
        var value: SetValue?
        // One side or both, and nobody typed it: not shown as what comes next, and no Done (`isLoggable`).
        let isUnknown = PlateLoading.holdsOldSuggestion(next)
        if let reps = next.reps, !isUnknown, !loadType.takesWeight || next.weightValue != nil {
            value = SetValue(weight: next.weightValue, unit: next.weightUnit, reps: reps)
        }
        // The rest bar's line, Floodlight's form (the unit stays: no row to carry it here).
        let look = Look.softDark
        let line: String
        if let restEntryID, restEntryID != entry.id {
            line = look.nextExerciseLabel(name)
        } else if next.type == .warmup {
            line = "Next · Warmup" + (value.map { " · \(look.previousLabel($0, rowUnit: next.weightUnit, loadType: loadType))" } ?? "")
        } else {
            line = look.nextSetLabel(number: number, value: value, rowUnit: next.weightUnit, loadType: loadType)
        }
        // The card names its set by `id`. When another set of the workout has the same one, a card shown before could log either
        // (codex-review-02c #3, gym logging 02): such a set has no Done; it is logged in the app.
        let isOnlyOne = !(workout.entries ?? []).contains { entry in
            (entry.sets ?? []).contains { $0 !== next && $0.isLive && $0.id == next.id }
        }
        let hasDone = isOnlyOne && WorkoutSession.isLoggable(next)
        let showsWeight = loadType.takesWeight && next.weightValue != nil && !isUnknown
        return WorkoutActivityAttributes.NextSet(
            marker: next.type.marker ?? "\(number)",
            supersetLetter: Supersets.memberLabel(for: entry, in: workout),
            exerciseName: name,
            line: line,
            weight: showsWeight ? next.weightValue.map { WeightMath.displayNumber($0) } : nil,
            unit: showsWeight ? next.weightUnit.rawValue : nil,
            reps: isUnknown ? nil : next.reps,
            // Only a set the row's check could log gets Done (a weight without reps cannot be logged, A1).
            setID: hasDone ? next.id : nil,
            fingerprint: hasDone ? logFingerprint(of: next) : nil)
    }

    /// Everything that decides what logging `set` records (codex-review-04 #3): the set and its type, the exact stored
    /// weight (bit pattern — the card's string rounds), unit, reps, bar, one side or total, and the entry's exercise, its effective load type
    /// (the frozen snapshot once captured, D23 — codex-review-04 R2 #1), machine, preset and free-weight tag. A Done
    /// whose fingerprint no longer matches the store logs nothing.
    static func logFingerprint(of set: SetRecord) -> String {
        let entry = set.entry
        return [
            set.id.uuidString,
            set.type.rawValue,
            set.weightValue.map { String($0.bitPattern) } ?? "-",
            set.weightUnit.rawValue,
            set.reps.map(String.init) ?? "-",
            set.barWeightValue.map { String($0.bitPattern) } ?? "-",
            set.weightEntry?.rawValue ?? "-",
            entry?.id.uuidString ?? "-",
            entry?.exercise?.id.uuidString ?? entry?.snapshotExerciseID.uuidString ?? "-",
            entry.map { $0.effectiveLoadType.rawValue } ?? "-",
            entry?.machine?.id.uuidString ?? "-",
            entry?.preset?.id.uuidString ?? "-",
            entry?.freeWeightTag?.rawValue ?? "-",
        ].joined(separator: "|")
    }

    static func cardio(_ segment: CardioSegment, in workout: Workout, now: Date) -> WorkoutActivityAttributes.Cardio {
        let active = segment.activeDuration(at: now)
        let unit = segment.unit
        var rate: String?
        var rateUnit: String?
        if let meters = segment.distanceMeters, meters > 0, active > 0 {
            if segment.activity.usesSpeed {
                rate = String(format: "%.1f", meters / active * 3_600 / unit.metersPerUnit)
                rateUnit = "\(unit.rawValue)/h"
            } else if let pace = CardioMath.pace(seconds: active, meters: meters, unit: unit) {
                rate = CardioMath.paceText(pace)
                rateUnit = "/\(unit.rawValue)"
            }
        }
        return WorkoutActivityAttributes.Cardio(
            activity: segment.activity.name,
            symbol: segment.activity.symbol,
            isPaused: !segment.isRunning,
            // Fixed while the segment runs (its active start less the time banked before it), so
            // the 2-second tick does not push a new card for a clock the system already ticks.
            clockStart: segment.activeStartedAt.map { $0.addingTimeInterval(-max(0, segment.accumulatedActiveSeconds)) },
            elapsedSeconds: Int(segment.isRunning ? max(0, segment.accumulatedActiveSeconds) : active),
            distance: segment.distanceMeters.map { String(format: "%.2f", $0 / unit.metersPerUnit) },
            distanceUnit: segment.distanceMeters == nil ? nil : unit.rawValue,
            rate: rate,
            rateUnit: rateUnit,
            targetMinutes: workout.plannedCardio.first { $0.segmentID == segment.id }?.minutes)
    }
}
