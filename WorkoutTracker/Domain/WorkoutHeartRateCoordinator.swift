import Foundation
import Observation
import SwiftData

// codex-review-2 #2 (critical) — who owns the heart-rate session.
//
// It used to be the workout SCREEN. That screen is dismissed by C1's minimise
// while the workout keeps running, so minimising either orphaned a live session
// (sensor powered, nobody watching) or — after the first patch — quietly ended
// heart-rate tracking half way through a workout and replaced the banked
// summary on resume.
//
// The session belongs to the WORKOUT, so it is owned at the same level the
// workout is: `RootView`, which survives minimise. The screen borrows it.
//
// The invariant: at most one monitor exists, and it belongs to exactly one
// workout id. Starting a session for a different workout ends the previous one
// first — an orphaned session is a sensor running for a workout nobody is doing.

@MainActor
@Observable
final class WorkoutHeartRateCoordinator {

    let cardio: CardioRecorder
    private(set) var workoutID: UUID?
    private(set) var monitor: HeartRateMonitor?
    private var finalizationTask: Task<Void, Never>?
    /// The running monitor's start (its providers), so a lock-screen command can wait for the
    /// runtime it attached (ticket 11).
    private var startTask: Task<Void, Never>?
    /// The workout the running monitor belongs to, so a REPLACEMENT can bank
    /// its summary before the monitor is thrown away. Weak: the coordinator
    /// outlives workouts and must not keep a deleted one alive.
    private weak var currentWorkout: Workout?

    // The rest alarm lives HERE, not on the workout screen, for the same reason
    // the session does (codex-review-2 #2): C1's minimise dismisses that screen
    // while the workout keeps running. An alarm owned by the screen dies on
    // minimise — its `@State` goes with it — so the user who backgrounds the app
    // mid-rest, which is every user, gets silence.
    private let alarm: any RestAlarmSounding
    /// The rest end the phone is currently counting down to, mirrored here by
    /// `broadcastRest` — the screen already tells us on every change.
    private var restEndsAt: Date?
    /// The end already announced, so the alarm sounds once per rest rather than
    /// once per sample.
    private var lastSoundedRestEnd: Date?
    /// Forwarded to the screen when it is on screen. Nil after minimise, which
    /// is fine: the alarm above does not depend on it. Claimed and released by the live screen
    /// (`claimSamples` / `releaseSamples`, codex-review-04 R3: a dismissed screen used to keep it, so the runtime
    /// believed a screen was still evaluating D43).
    var onSample: (() -> Void)?
    /// The workout whose live screen holds `onSample`.
    @ObservationIgnored private(set) var sampleOwner: UUID?

    /// The live screen for `workoutID` takes the sample tick (it evaluates D43 and redraws).
    func claimSamples(for workoutID: UUID, _ handler: @escaping () -> Void) {
        onSample = handler
        sampleOwner = workoutID
    }

    /// The live screen for `workoutID` went away (minimised, dismissed): the runtime's own `restEvaluator` takes over.
    /// A screen for another workout keeps its claim.
    func releaseSamples(for workoutID: UUID) {
        guard sampleOwner == workoutID else { return }
        onSample = nil
        sampleOwner = nil
    }
    /// Live-workout 04: D43's check for a runtime no screen has claimed (`onSample` nil) — a minimised workout, or a
    /// Done on the Lock Screen after a cold launch. Installed once by `WorkoutActivityCommands` for the app's life. The
    /// runtime's own tick (codex-review-04 R2 #3, R3) runs whichever check owns the workout — the screen's or this one —
    /// while a workout is attached: the no-reading fallback needs time to pass, not a sample.
    @ObservationIgnored
    var restEvaluator: (() -> Void)? {
        didSet { restartRestEvaluatorTicks() }
    }
    /// The screenless tick's period (the screen's liveness tick is 2 s; a fallback a few seconds late is harmless).
    @ObservationIgnored
    var restEvaluatorInterval: Duration = .seconds(5)
    /// The clock D43 is judged against. Tests move it.
    @ObservationIgnored
    var now: () -> Date = { .now }
    @ObservationIgnored
    private var restEvaluatorTicks: Task<Void, Never>?

    private func restartRestEvaluatorTicks() {
        restEvaluatorTicks?.cancel()
        restEvaluatorTicks = nil
        guard restEvaluator != nil else { return }
        restEvaluatorTicks = Task { @MainActor [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: self?.restEvaluatorInterval ?? .seconds(5))
                guard let self, !Task.isCancelled else { return }
                guard self.workoutID != nil else { continue }
                // The same hand-off as a sample: the screen's check when it owns the workout, else the runtime's.
                if let onSample = self.onSample { onSample() } else { self.restEvaluator?() }
            }
        }
    }
    /// The heart-rate rest that already fell back to the timer (D43). Kept on the workout's
    /// runtime, not the screen, so a late sample after minimise and resume cannot turn it back
    /// into a heart-rate rest, and the Lock Screen card keeps calling it a fallback
    /// (Floodlight ticket 11, codex-review-11 #3).
    var degradedRestSetID: UUID?
    /// How the last rest ended, once it has (Z03), until the next set is logged. Here for the
    /// same reason: the card keeps it across minimise, resume and lock-screen commands
    /// (codex-review-11 #4).
    var lastRestResult: WorkoutActivityAttributes.RestResult?
    /// The workout the rest facts above belong to: set when a workout is attached, or by
    /// `noteRestFacts(for:)` (the live screen, before its first attachment after a relaunch).
    /// Tearing a workout down clears only facts that are ITS own (codex-review-11d #1).
    private var restFactsWorkoutID: UUID?
    /// Live-workout 05 (D94): which exercise cards are folded. On the runtime, not the screen, so the folds survive
    /// minimise and resume; never stored, so closing the app forgets them. Not cleared when the runtime ends, since a
    /// finish can fail and leave the workout running; another workout replaces them. What the user typed or emptied in the
    /// boxes is kept over a relaunch too (`boxNotesStore`, D107).
    var cardFolds: CardFolds {
        didSet { if cardFolds.savedNotes != oldValue.savedNotes { boxNotesStore?.save(cardFolds.savedNotes) } }
    }
    /// Nil in tests and previews, which must not share the app's.
    private let boxNotesStore: SetBoxNotesStore?
    /// Machine updates 06 (D104): the "Scanned · <machine>" lines on cards a scan logged by itself. View state of the
    /// running workout like `cardFolds`: never stored.
    var scanNotes = ScanMatchNotes()

    /// Marks the rest facts as this workout's (the live screen writes them before its first
    /// attachment after a relaunch).
    func noteRestFacts(for workoutID: UUID) {
        if restFactsWorkoutID != workoutID {
            lastRestResult = nil
            degradedRestSetID = nil
        }
        restFactsWorkoutID = workoutID
    }

    /// Builds the sensor provider for a workout; tests inject a fake (the default starts
    /// HealthKit / the Watch session).
    private let makeProvider: (Workout) -> any HeartRateProviding

    init(alarm: (any RestAlarmSounding)? = nil, makeProvider: ((Workout) -> any HeartRateProviding)? = nil,
         cardio: CardioRecorder? = nil, boxNotesStore: SetBoxNotesStore? = nil) {
        self.boxNotesStore = boxNotesStore
        cardFolds = CardFolds(restoring: boxNotesStore?.load())
        self.alarm = alarm ?? RestAlarms.make()
        self.cardio = cardio ?? CardioRecorder()
        self.makeProvider = makeProvider ?? { workout in
            HeartRateProviders.make(workoutID: workout.id.uuidString,
                configuration: workout.sensorConfiguration,
                initialActiveEnergy: workout.sensorActiveEnergyCheckpoint,
                initialBasalEnergy: workout.sensorBasalEnergyCheckpoint)
        }
    }

    /// The monitor for this workout, started if it is not already running.
    ///
    /// Idempotent: calling it again for the same workout returns the same
    /// monitor with its samples intact, which is what makes minimise and resume
    /// continue one session rather than start a second.
    @discardableResult
    func monitor(for workout: Workout, maxHeartRate: MaxHeartRate?) -> HeartRateMonitor {
        if let monitor, workoutID == workout.id {
            monitor.maxHeartRate = maxHeartRate
            return monitor
        }
        // A different workout: BANK the old one, then end its session. This
        // used to stop the old monitor and discard its samples, so "Finish it
        // and start new" — which auto-finishes the active workout in
        // WorkoutSession.startWorkout, out of this coordinator's sight — saved
        // that workout with no heart-rate summary at all (codex-review 05,
        // critical). Capturing here is the safety net; StartWorkoutView also
        // calls `end` explicitly before starting the replacement.
        // D104: another workout's scan notes (and their photos) go with it (codex-review-06b #6).
        scanNotes.keepOnly(workout.persistentModelID)
        if let previous = currentWorkout, previous.id == workoutID {
            end(previous)
        } else if let existing = monitor {
            existing.onSample = nil
            Task { await existing.stop() }
        }
        // After the previous workout's teardown: another workout's rest facts must not reach this
        // one's card (codex-review-11b #3); this workout's own, restored before its first attachment
        // (a relaunch: the screen's `refreshRest` runs on appear, the attachment in its task), are
        // kept (codex-review-11c #2).
        noteRestFacts(for: workout.id)
        let fresh = HeartRateMonitor(
            provider: makeProvider(workout),
            initialSamples: workout.checkpointSamples)
        fresh.maxHeartRate = maxHeartRate
        // The sample tick is owned here and forwarded on, rather than being
        // handed to the screen: this is the only tick that survives both
        // minimise and the screen going off, so it is the only one the alarm
        // can hang from.
        fresh.onSample = { [weak self] in
            // The single most diagnostic line in the app: if these stop while
            // the phone is locked, the process is being suspended and NO
            // amount of audio work will make the alarm fire.
            restAlarmLog.debug("sample tick")
            self?.soundRestAlarmIfDue()
            self?.cardio.refresh()
            if let onSample = self?.onSample { onSample() } else { self?.restEvaluator?() }
        }
        monitor = fresh
        workoutID = workout.id
        currentWorkout = workout
        // Hold the audio session open for the workout. Activating one from a
        // suspended background app is unreliable; activating it while the user
        // is still looking at the screen, and keeping it, is not.
        alarm.beginSession()
        cardio.attach(to: workout, monitor: fresh)
        let previousFinalization = finalizationTask
        let id = workout.id
        startTask = Task { [weak self] in
            await previousFinalization?.value
            guard let self, self.workoutID == id, self.monitor === fresh else { return }
            await fresh.start()
        }
        return fresh
    }

    /// Banks what the sensor saw onto the workout and ends the session.
    ///
    /// Called on every path that ends a workout — finish, templated finish,
    /// cancel, and the "finish it and start new" recovery in `StartWorkoutView`
    /// (explicitly there since codex-review 05, and as a net in `monitor(for:)`
    /// when a different workout arrives).
    func end(_ workout: Workout, capture: Bool = true) {
        guard workoutID == workout.id, let monitor else { return }
        cardio.stop()
        if capture, !workout.isDeleted {
            // The finish boundary: take the provider's LATEST energy figures,
            // both halves together, rather than whatever the last sample tick
            // happened to copy (codex-review 05, high).
            monitor.refreshEnergy()
            // ONE bounded collection for aggregates AND series: the workout's
            // own span, ending at the recorded finish when there is one (a
            // replacement banked late) — so a reading that arrived after the
            // finish can change neither the chart nor the average under it
            // (codex-review 05c: the series was bounded, the vitals were not).
            let end = workout.finishedAt ?? Date()
            let bounded = monitor.summarySamples(from: workout.startedAt, to: end)
            WorkoutSummaryBuilder.capture(
                vitals: WorkoutVitalsMath.vitals(from: bounded, zoningAgainst: monitor.maxHeartRate),
                activeEnergyKilocalories: monitor.activeEnergyKilocalories,
                basalEnergyKilocalories: monitor.basalEnergyKilocalories,
                samples: bounded,
                zonesEstimated: monitor.maxHeartRate?.isEstimated ?? false,
                onto: workout,
                now: end)
        }
        monitor.onSample = nil
        let ending = monitor
        let previousFinalization = finalizationTask
        finalizationTask = Task {
            await previousFinalization?.value
            await ending.stop()
            guard capture, !workout.isDeleted else { return }
            // End collection can publish one final energy statistic. Keep the same
            // workout identity while finalising, never overwrite a new workout's totals.
            ending.refreshEnergy()
            workout.activeEnergyKilocalories = ending.activeEnergyKilocalories
            workout.basalEnergyKilocalories = ending.basalEnergyKilocalories
            if workout.finishedAt != nil {
                if let context = workout.modelContext { workout.clearSensorCheckpoint(in: context) }
            } else {
                workout.sensorActiveEnergyCheckpoint = ending.activeEnergyKilocalories
                workout.sensorBasalEnergyCheckpoint = ending.basalEnergyKilocalories
            }
            try? workout.modelContext?.save()
        }
        self.monitor = nil
        self.workoutID = nil
        self.currentWorkout = nil
        releaseAlarm(ending: workout.id)
    }

    /// Test seam: arms a rest without a screen present.
    func armForTesting(restEndsAt: Date?) {
        broadcastRest(endsAt: restEndsAt)
    }

    /// Test seam: runs the alarm check at a chosen instant, as a sample would.
    func evaluateAlarmForTesting(now: Date) {
        soundRestAlarmIfDue(now: now)
    }

    /// Test seam: installs a monitor without opening a real session.
    func adoptForTesting(monitor: HeartRateMonitor, workoutID: UUID) {
        self.monitor = monitor
        self.workoutID = workoutID
    }

    /// Mirrors the phone's rest timer onto the watch, if one is listening, and
    /// arms the audible alarm for that rest.
    enum HeartRateRestOutcome: Equatable {
        case unchanged
        /// The reading came under the target: the rest is over (`lastRestResult` says how).
        case recovered
        /// No reading: the rest fell back to the standard timer (nil when that timer had already run out).
        case degraded(RestTimerState?)
    }

    /// D43: while a heart-rate rest runs, the threshold can end it before its cap, and a missing reading drops it to
    /// the standard timer. The cap itself is the persisted `restEndsAt`, so it still fires through the ordinary path —
    /// after a relaunch or in the background; this only ever ends a rest EARLY or shortens it. Moved here from the live
    /// screen (live-workout 04) so the screen and a screenless runtime run the same check.
    ///
    /// Saves (codex-review-04 R2 #2): edits already pending are the user's and are saved first; a failed recovery or
    /// fallback save is rolled back — the rest stays as it was saved, its notification and alarm untouched — and the
    /// fallback mark is set only once saved, so the next sample or tick tries again.
    @discardableResult
    func evaluateHeartRateRest(for workout: Workout, restTimer: RestTimerService, now: Date? = nil) throws -> HeartRateRestOutcome {
        let now = now ?? self.now()
        guard !workout.isDeleted,
              let start = workout.restStartedAt,
              workout.restEndsAt != nil,
              let setID = workout.restStartedBySetID,
              let set = (workout.entries ?? []).lazy.flatMap({ $0.sets ?? [] }).first(where: { $0.id == setID && !$0.isDeleted }),
              let plan = try? restTimer.restPlan(for: set),
              let rule = plan.rule,
              degradedRestSetID != setID,
              let monitor, self.workoutID == workout.id
        else { return .unchanged }
        let context = restTimer.context
        switch rule.evaluate(samples: monitor.samplesFromCurrentSource, start: start, asOf: now) {
        case .finished(.recovered(_, let bpm)):
            if context.hasChanges { try restTimer.persist(context) }
            do { try restTimer.finishRecovered(workout, bpm: bpm) } catch { context.rollback(); throw error }
            lastRestResult = .recovered(bpm: bpm, targetBpm: rule.thresholdBpm)
            // `finishRecovered` clears `restEndsAt`, so the cap alarm can no longer fire for this rest — the two
            // endings cannot both sound.
            soundRecovered()
            return .recovered
        case .degraded:
            // codex-review 2.1 (critical): the cap is not the standard timer; the user's standard rest is shorter.
            if context.hasChanges { try restTimer.persist(context) }
            let state: RestTimerState?
            do { state = try restTimer.degradeToStandard(workout, set: set) } catch { context.rollback(); throw error }
            degradedRestSetID = setID
            return .degraded(state)
        case .resting, .finished(.cap):
            return .unchanged
        }
    }

    func broadcastRest(endsAt: Date?) {
        (monitor?.provider as? WatchRestBroadcasting)?.sendRest(endsAt: endsAt)
        restEndsAt = endsAt
        // A new rest re-arms. Without this the second rest of a workout would be
        // silent, the gate still holding the first one's end.
        if let endsAt, endsAt != lastSoundedRestEnd {
            lastSoundedRestEnd = nil
        }
        // QUEUE THE BEEP NOW, for the deadline we already know.
        //
        // This is the fix for three builds' worth of "it only beeps when the
        // app is on screen". The old design needed the app to be executing at
        // the instant the rest ended — iOS promises a backgrounded app no such
        // thing. Handing the audio pipeline a track that plays silence and then
        // beeps means the deadline needs no code at all.
        //
        // Called on every change to the deadline, so +15s re-queues and skip
        // cancels.
        if let endsAt {
            alarm.scheduleBeep(inSeconds: endsAt.timeIntervalSinceNow, pattern: .cap)
        } else {
            alarm.cancelScheduledBeep()
        }
    }

    /// The heart rate came down, so this rest ended early (D43). Sounds the
    /// "recovered" pattern and disarms, so the cap cannot also fire.
    func soundRecovered() {
        // The cap track is queued and would still beep later; this rest is over.
        alarm.cancelScheduledBeep()
        alarm.sound(.recovered)
        restEndsAt = nil
        lastSoundedRestEnd = nil
    }

    /// Sounds the cap pattern once, when a rest runs its full length.
    ///
    /// Evaluated on every sample — roughly once a second — so the gate is what
    /// keeps a face-down phone from beeping every second.
    private func soundRestAlarmIfDue(now: Date = .now) {
        guard RestAlarmDecision.shouldSound(
            restEndsAt: restEndsAt, lastSounded: lastSoundedRestEnd, now: now)
        else { return }
        lastSoundedRestEnd = restEndsAt
        // The queued track has already beeped by itself if the audio pipeline
        // survived. This is the belt-and-braces path for the case where it did
        // not — an interruption, a route change — and it is cheap: at worst the
        // user hears the same beep twice, which is better than not at all.
        restAlarmLog.notice("cap deadline reached while executing")
        guard !alarm.hasQueuedBeep else { return }
        alarm.sound(.cap)
    }

    /// Ends whatever is running, whichever workout it belongs to. Used when the
    /// app cannot name the workout being replaced.
    func waitForFinalization() async { await finalizationTask?.value }

    func endAny() {
        if let currentWorkout, !currentWorkout.isDeleted {
            cardio.pause()
            end(currentWorkout)
            return
        }
        cardio.stop()
        guard let monitor else { return }
        monitor.onSample = nil
        let ending = monitor
        Task { await ending.stop() }
        let endingID = workoutID
        self.monitor = nil
        self.workoutID = nil
        releaseAlarm(ending: endingID)
    }

    /// Waits until the running monitor's providers have started and match the workout's current
    /// phase (a pause or resume reconfigures them asynchronously; codex-review-11c #1).
    func ready() async {
        await startTask?.value
        await cardio.configured()
    }
    /// Waits for the start and any banking still in flight (tests end a workout, then wait).
    func settled() async {
        await startTask?.value
        await finalizationTask?.value
    }

    /// Hands the audio session back when the workout ends. Holding it open for
    /// a workout nobody is doing is the audio equivalent of leaving the sensor
    /// powered.
    private func releaseAlarm(ending endingID: UUID?) {
        restEndsAt = nil
        lastSoundedRestEnd = nil
        // The workout's rest facts end with it (codex-review-11b #3) — not another workout's that
        // already took them over (codex-review-11d #1).
        if restFactsWorkoutID == nil || restFactsWorkoutID == endingID {
            lastRestResult = nil
            degradedRestSetID = nil
            restFactsWorkoutID = nil
        }
        onSample = nil
        sampleOwner = nil
        alarm.endSession()
    }
}
