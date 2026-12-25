import SwiftData
import SwiftUI
import UIKit

struct ActiveWorkoutView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.dynamicTypeSize) private var typeSize
    var workout: Workout
    /// C1: dismisses the cover while the workout keeps running — the Workout
    /// tab then shows a resume affordance. Defaults to a plain dismiss.
    var onMinimize: (() -> Void)?
    /// C2/A2: hands the finish result back so the presenter can confirm it.
    /// The finished workout when something was logged; `nil` when nothing
    /// survived cleanup and the workout was discarded instead (A2) — that
    /// outcome must be *said*, not silently vanish behind a "saved" sheet.
    var onFinished: ((Workout?) -> Void)?

    @State private var restEnd: Date?
    @State private var restTotal: Double = 120
    @State private var restExpiryCount = 0
    @State private var machinePickerEntry: ExerciseEntry?
    @State private var performanceEntry: ExerciseEntry?
    /// Add Exercise is open, with the line above its machines when a scan sent the user there (D104).
    @State private var addingExercise: AddExerciseLaunch?
    /// Machine updates 06 (D104): Scan Machine is open (with the scan to resume after Not this one on a card).
    @State private var scanning: ScanLaunch?
    /// A scan asked for the machine list: opened once the scan's sheet is gone (with its line, if any).
    @State private var pendingMachineList: AddExerciseLaunch?
    @State private var notThisOneFailed = false
    /// Finish was refused by the store: the workout is still running (`WorkoutSession.finish`).
    @State private var finishFailed = false
    @State private var showCardioPicker = false
    @State private var cardioFocus = false
    @State private var confirmingCancel = false
    /// Naming the workout mid-session (milestone 9, ticket 02).
    @State private var renamingWorkout = false
    @State private var renameText = ""
    /// The live rename was refused because the workout had already finished
    /// under this screen (a stale or racing view). Say so rather than closing
    /// the alert as if the name had been saved (codex-review 02b).
    @State private var renameRefused = false
    @State private var driftTemplate: WorkoutTemplate?
    @State private var choosingDriftResolution = false
    /// Owned by `RootView`, not by this screen (codex-review-2 #2): minimise
    /// dismisses this view while the workout keeps running, so a screen-owned
    /// session would either be orphaned or silently ended mid-workout.
    @Environment(WorkoutHeartRateCoordinator.self) private var heartRateCoordinator
    /// Owned by `RootView` for the same reason the heart-rate session is.
    @Environment(WorkoutActivityController.self) private var workoutActivity
    @State private var showMaxHeartRateSheet = false
    /// The rest that has already degraded to the standard timer. Once a rest
    /// falls back, a late sample must not turn it back into a heart-rate rest
    /// and fire a "recovered" alarm over the fallback one (codex-review-2 #4).
    /// Kept on the coordinator (the workout's runtime) since ticket 11, so it survives minimise
    /// and lock-screen commands read it too.
    private var degradedRestSetID: UUID? {
        get { heartRateCoordinator.degradedRestSetID }
        nonmutating set { heartRateCoordinator.degradedRestSetID = newValue }
    }
    /// How the last rest ended (Z03): recovered, or run out. Shown on the Lock Screen card until
    /// the next set is logged. On the coordinator for the same reason.
    private var lastRestResult: WorkoutActivityAttributes.RestResult? {
        get { heartRateCoordinator.lastRestResult }
        nonmutating set { heartRateCoordinator.lastRestResult = newValue }
    }
    /// The slow part of the card's content (next set, previous, new-best, rest kind: history
    /// queries), rebuilt only when its inputs change — the liveness tick pushes every 2 s.
    @State private var activityBase: (key: Int, state: WorkoutActivityAttributes.ContentState)?
    /// Drives `refreshLiveness`, so a sensor that goes quiet stops being
    /// reported as live rather than freezing on its last reading.
    private let livenessTick = Timer.publish(every: 2, on: .main, in: .common).autoconnect()
    // The rest alarm is deliberately NOT here. It lives on
    // `WorkoutHeartRateCoordinator`, because C1's minimise dismisses this screen
    // while the workout keeps running — a screen-owned alarm goes silent the
    // moment the user leaves the app, which is most of every rest.


    private func startPlannedCardio(_ target: PlannedCardio) {
        guard workout.canStart(target) else { return }
        heartRateCoordinator.cardio.start(target.activity, plannedTargetID: target.id)
        guard workout.unfinishedCardio != nil else { return }
        cardioFocus = true
        refreshRest()
        heartRateCoordinator.broadcastRest(endsAt: nil)
    }

    private var session: WorkoutSession { WorkoutSession(context: modelContext) }

    /// The live feed for this workout, resolved once in `.task`.
    ///
    /// NOT a computed property that asks the coordinator: `monitor(for:)`
    /// mutates observable state, and doing that during body evaluation loops
    /// the renderer and freezes every control on the screen. The coordinator
    /// keeps it across a minimise/resume cycle, so one workout stays one
    /// session with one continuous set of samples.
    @State private var heartRate: HeartRateMonitor?

    /// Live entries only (tester feedback 05): a delete that has been saved reports `isDeleted == false`, so `isLive`
    /// is what keeps a removed exercise out of the List and out of every loop that reads it.
    private var entries: [ExerciseEntry] {
        workout.isLive ? WorkoutSession.orderedEntries(of: workout).filter(\.isLive) : []
    }

    @Environment(\.look) private var appLook
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// New best / First time marks, per set (recomputed when their inputs change, not per frame).
    @State private var badges: [UUID: SetBadge] = [:]
    /// Performance P1: the finished history every reading on this screen judges against (marks, the fresh-best
    /// band, the Lock Screen card, each row's PREVIOUS), read once instead of by each of them on every commit.
    @State private var finishedHistory = FinishedHistoryCache()
    /// "Recent at <gym>" for an empty workout, read when the screen appears and when the gym changes (P1, Codex
    /// review P3): read in `body`, it walked the whole history on every redraw — each heart-rate sample — at a gym
    /// with little history. Finished history cannot change while this screen is up.
    @State private var recentAtGym: (gymID: UUID, exercises: [Exercise])?
    /// L03: the new best the user just logged, on the rest slab for a few seconds.
    @State private var freshBest: LiveFreshBest?

    /// The lifting workout is drawn in the Paper-structure live look (ticket 01's chosen design);
    /// cardio focus stays plain Floodlight.
    private var screenLook: Look {
        cardioFocus ? appLook : Look.live(dark: appLook.isDark)
    }

    var body: some View {
        NavigationStack {
            // A List, not a ScrollView, SO THAT EXERCISES CAN BE DRAGGED
            // (requested 2026-08-29). `.onMove` is List-only; every row is
            // stripped back to nothing and the cards draw their own surface.
            ScrollViewReader { list in
            List {
                header
                    .liveRow(top: 4, bottom: 6)

                // Cardio focus draws its own heart-rate plate (ticket 12); the strip is lifting's.
                if !cardioFocus {
                    vitals
                        .liveRow(top: 6, bottom: 8)
                }

                if workout.hasUnknownCardioTargets {
                    Text("Some cardio targets are unavailable in this version.")
                        .font(screenLook.font.footnote).foregroundStyle(screenLook.textSecondary)
                        .liveRow(top: 2, bottom: 6)
                }
                // In cardio focus the first unstarted target is the panel's own hero (ticket 12).
                if !workout.plannedCardio.isEmpty && !cardioFocus {
                    plannedCardio.liveRow(top: 6, bottom: 8)
                }
                if !workout.orderedCardio.isEmpty || cardioFocus {
                    Picker("Activity", selection: $cardioFocus) {
                        Text("Lifting").tag(false)
                        Text("Cardio").tag(true)
                    }
                    .pickerStyle(.segmented).accessibilityIdentifier("workoutActivityFocus")
                    .liveRow(top: 4, bottom: 6)
                }

                if cardioFocus {
                    CardioWorkoutSection(
                        workout: workout, recorder: heartRateCoordinator.cardio, monitor: heartRate,
                        editMaxHeartRate: { showMaxHeartRateSheet = true },
                        startPlanned: startPlannedCardio,
                        canStartPlanned: heartRate != nil)
                } else {
                    if let cardio = workout.unfinishedCardio {
                        Button { cardioFocus = true } label: {
                            HStack {
                                Label(cardio.activity.name, systemImage: cardio.activity.symbol)
                                Spacer()
                                Text(cardio.isRunning ? "Recording" : "Paused")
                            }
                            .font(screenLook.font.subhead).frame(minHeight: 44).contentShape(Rectangle())
                        }
                        .buttonStyle(.plain).foregroundStyle(screenLook.textSecondary)
                        .liveRow(top: 2, bottom: 8)
                    }

                    let nextID = WorkoutSession.nextSet(in: workout)?.persistentModelID
                    ForEach(entries) { entry in
                        ExerciseEntryCard(
                            entry: entry,
                            showMachinePicker: { machinePickerEntry = entry },
                            showPerformance: { performanceEntry = entry },
                            completionChanged: { set, completed in
                                updateRest(for: set, isCompleted: completed)
                                celebrateIfNewBest(set, completed: completed)
                                if completed { moveCards(after: set) }
                            },
                            isFolded: heartRateCoordinator.cardFolds.isFolded(entry.id, in: workout.id),
                            setFolded: { setFolded($0, entry) },
                            nextSetID: nextID,
                            isResting: restEnd != nil,
                            badges: badges,
                            scanned: heartRateCoordinator.scanNotes.note(for: entry).map { note in
                                .init(machineName: note.machineName) { notThisOne(entry, note) }
                            }
                        )
                        .liveRow(top: 6, bottom: 6)
                    }
                    .onMove(perform: moveEntries)

                    if entries.isEmpty, let gym = workout.isLive ? workout.gym : nil,
                       let cached = recentAtGym, cached.gymID == gym.id {
                        let recent = cached.exercises.filter(\.isLive)
                        if !recent.isEmpty {
                            LiveRecentSection(gymName: gym.name, exercises: recent) { addEntry(for: $0) }
                                .liveRow(top: 10, bottom: 8)
                        }
                    }
                }

                LiveAddBlock(
                    isResting: restEnd != nil, cardioFocus: cardioFocus,
                    addExercise: {
                        cardioFocus = false
                        addingExercise = AddExerciseLaunch()
                    },
                    scanMachine: workout.gymForMachines != nil && MachineRecognition.isOn ? {
                        cardioFocus = false
                        scanning = ScanLaunch()
                    } : nil,
                    saysWhyNoScan: MachineRecognition.isOn && workout.isLive && workout.gymForMachines == nil
                        && entries.isEmpty && !cardioFocus,
                    addCardio: { showCardioPicker = true })
                // The list now ends here (Discard moved to the toolbar): the end spacing it had.
                .liveRow(top: entries.isEmpty ? 10 : 18, bottom: 28)
            }
            .task(id: reveal) { await showRevealed(reveal, in: list) }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .environment(\.defaultMinListRowHeight, 0)
            .scrollDismissesKeyboard(.interactively)
            .background(screenLook.ground.ignoresSafeArea())
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if cardioFocus, let segment = workout.unfinishedCardio {
                    CardioControls(segment: segment, recorder: heartRateCoordinator.cardio)
                } else if cardioFocus, workout.isLive, !(workout.cardioSegments ?? []).isEmpty {
                    // Soft redesign S3 (Direction A): once the activity has ended, the tray's slot finishes the
                    // workout — the same action as the toolbar's Finish.
                    PrimaryButton("Finish Workout", symbol: "flag.checkered") { finishTapped() }
                        .accessibilityIdentifier("finishWorkoutBar")
                        .padding(.horizontal, 12)
                        .padding(.bottom, 6)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                } else if restEnd != nil || freshBest != nil {
                    LiveRestSlab(
                        restEnd: restEnd,
                        restTotal: restTotal,
                        next: nextLabel,
                        best: freshBest,
                        addFifteen: addFifteen,
                        skip: skipRest,
                        expired: {
                            restExpiryCount += 1
                            refreshRest()
                        },
                        openBest: {
                            performanceEntry = freshBest.flatMap { best in entries.first { $0.id == best.entryID } }
                        })
                    .transition(RestBar.transition(reduceMotion: reduceMotion))
                }
            }
            .animation(reduceMotion ? nil : .spring(response: 0.36, dampingFraction: 0.86), value: restEnd == nil && freshBest == nil)
            // L03: the band stays for its few seconds, then the slab is the rest alone (or goes).
            .task(id: freshBest?.setID) {
                guard freshBest != nil else { return }
                try? await Task.sleep(for: LiveFreshBest.window)
                if !Task.isCancelled { freshBest = nil }
            }
            // Inside the list and the rest slab only: the sheets over the cover stay Floodlight.
            .environment(\.look, screenLook)
            .environment(\.finishedHistory, finishedHistory)
            .sensoryFeedback(.restDone, trigger: restExpiryCount)
            .navigationTitle(workout.isLive ? workout.historyTitle : "Workout")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                // The title is the name, and tapping it edits the name. A
                // principal item replaces the bar's own title; the pencil says
                // it is tappable, because an inline title never looks like a
                // control on its own.
                ToolbarItem(placement: .principal) {
                    Button {
                        renameText = workout.isLive ? (workout.name ?? "") : ""
                        renamingWorkout = true
                    } label: {
                        HStack(spacing: 6) {
                            Text(workout.isLive ? workout.historyTitle : "Workout")
                                .font(screenLook.font.navTitle)
                                .foregroundStyle(screenLook.textPrimary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                            Image(systemName: "pencil")
                                .font(.system(.caption, weight: .semibold))
                                .foregroundStyle(screenLook.textSecondary)
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("workoutTitle")
                    // The visible title IS the label; the hint says it edits.
                    .accessibilityHint("Edits the workout name")
                }
                // C1: leaving an active workout no longer means finishing or
                // discarding it — minimise keeps it running behind the tabs.
                ToolbarItem(placement: .topBarLeading) {
                    Button { minimize() } label: {
                        Image(systemName: "chevron.down")
                            .font(.system(.body, weight: .semibold))
                            .foregroundStyle(screenLook.textPrimary)
                    }
                    .accessibilityIdentifier("minimizeWorkout")
                    .accessibilityLabel("Minimize workout")
                }
                // live-workout-fixes 02 (the user, 2026-10-10): Cancel sits top-left, beside
                // minimize but in its own capsule, instead of "Discard Workout…" at the end of the
                // list. Still confirmed by the same dialog.
                ToolbarSpacer(.fixed, placement: .topBarLeading)
                ToolbarItem(placement: .topBarLeading) {
                    // At accessibility sizes the word left the title "Push D…": the trash keeps it whole.
                    Button { confirmingCancel = true } label: {
                        if typeSize.isAccessibilitySize {
                            Image(systemName: "trash").font(.system(.body, weight: .semibold))
                        } else {
                            Text("Cancel")
                        }
                    }
                    .foregroundStyle(screenLook.destructive)
                    .accessibilityIdentifier("discardWorkout")
                    .accessibilityLabel("Cancel workout")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Finish") { finishTapped() }
                        .font(.system(.body, weight: .bold))
                        .foregroundStyle(screenLook.textPrimary)
                        .accessibilityIdentifier("finishWorkout")
                }
            }
            .alert("Workout Name", isPresented: $renamingWorkout) {
                TextField(workout.isLive ? workout.derivedTitle : "Workout", text: $renameText)
                    .accessibilityIdentifier("workoutNameField")
                Button("Save") {
                    do {
                        // false means the Domain refused: the workout is no
                        // longer running, so the live path must not name it.
                        if try !session.rename(workout, to: renameText),
                           workout.isLive, workout.finishedAt != nil,
                           Workout.normalizedName(renameText) != workout.name {
                            renameRefused = true
                        }
                    } catch {
                        assertionFailure("Failed to rename workout: \(error)")
                    }
                }
                .accessibilityIdentifier("saveWorkoutName")
                Button("Cancel", role: .cancel) {}
            }
            .alert("This workout has finished", isPresented: $renameRefused) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("It was not renamed. Rename it from History, where the change is recorded as an edit.")
            }
            .confirmationDialog(
                "Cancel this workout?",
                isPresented: $confirmingCancel,
                titleVisibility: .visible
            ) {
                Button("Discard Workout", role: .destructive) { cancelWorkout() }
                Button("Keep Logging", role: .cancel) {}
            } message: {
                Text("The workout and everything logged in it will be deleted.")
            }
            .templateDriftDialog(
                isPresented: $choosingDriftResolution,
                message: "This workout's completed exercises, set counts, or target reps differ from the template.",
                cancelLabel: "Keep Logging",
                resolve: finishTemplatedWorkout)
            .sheet(item: $machinePickerEntry) { entry in
                MachinePickerSheet(entry: entry)
                    .presentationDetents([.medium, .large])
            }
            // Live-workout 03 (D87): the chart, over the workout (which keeps running), with "Last time" on top
            // and opening on the machine in use. It replaced Previous performance; prefill is unchanged.
            .sheet(item: $performanceEntry) { entry in
                NavigationStack {
                    ExerciseProgressView(
                        exerciseID: entry.exercise?.id ?? entry.snapshotExerciseID,
                        exerciseName: entry.exercise?.name ?? entry.snapshotExerciseName,
                        initialVariation: .current(for: entry),
                        lastTime: entry)
                }
            }
            .sheet(isPresented: $showCardioPicker) {
                // Planned targets start only while nothing records (CardioSession refuses otherwise).
                CardioActivityPicker(
                    recording: workout.unfinishedCardio?.activity,
                    plans: workout.unfinishedCardio == nil ? workout.plannedCardio.filter { workout.canStart($0) } : []
                ) { choice in
                    switch choice {
                    case .plan(let target):
                        startPlannedCardio(target)
                    case .activity(let activity):
                        heartRateCoordinator.cardio.start(activity)
                        cardioFocus = true
                        refreshRest()
                        heartRateCoordinator.broadcastRest(endsAt: nil)
                    }
                }
            }
            .alert("Cardio could not be saved", isPresented: Binding(
                get: { heartRateCoordinator.cardio.errorMessage != nil },
                set: { if !$0 { heartRateCoordinator.cardio.errorMessage = nil } })) {
                    Button("OK", role: .cancel) { heartRateCoordinator.cardio.errorMessage = nil }
            } message: { Text(heartRateCoordinator.cardio.errorMessage ?? "") }
            .modifier(ScanWiring(view: self))
            .sheet(isPresented: $showMaxHeartRateSheet) {
                // Re-resolve on dismiss. `resolvedMaxHeartRate()` is otherwise
                // read only in `.task`, which runs once per appearance — so a
                // maximum entered mid-workout left the monitor's `maxHeartRate`
                // nil and the zone chip absent for the REST OF THE WORKOUT,
                // which reads as the setting having done nothing.
                heartRate?.maxHeartRate = resolvedMaxHeartRate()
            } content: {
                MaxHeartRateSheet()
            }
            // D104: notes the screen did not see change (a set from the Lock Screen while away) are reconciled.
            .onAppear { heartRateCoordinator.scanNotes.prune(entries, in: workout.persistentModelID) }
            // D100: before the first frame, so the folded cards are never seen open.
            .onAppear { heartRateCoordinator.cardFolds.begin(workout) }
            .onAppear(perform: refreshRest)
            // Minimised or dismissed: the runtime evaluates D43 itself and tells the Watch, alarm and card
            // (codex-review-04 R3) — a dismissed screen can no longer redraw or push anything.
            .onDisappear { heartRateCoordinator.releaseSamples(for: workout.id) }
            .onAppear(perform: refreshBadges)
            .onAppear(perform: loadRecentAtGym)
            .onChange(of: workout.isLive ? workout.gym?.id : nil) { _, _ in loadRecentAtGym() }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active { refreshRest() }
            }
            // The session starts with the workout screen and ends when the
            // workout does — `finish`/`cancel` both route through `endWorkout`.
            .task {
                let monitor = heartRateCoordinator.monitor(
                    for: workout, maxHeartRate: resolvedMaxHeartRate())
                // D43 is evaluated on sample arrival, not on a UI tick: samples
                // keep coming with the screen off, a SwiftUI timer does not
                // (codex-review 2.2). Re-attached on every appearance, so a
                // resumed workout keeps evaluating its rests.
                // The coordinator owns the sample tick and forwards it here.
                // The alarm hangs off its end, not this one, so it survives
                // this screen being dismissed.
                heartRateCoordinator.claimSamples(for: workout.id) { evaluateHeartRateRest() }
                pushActivityState()
                heartRate = monitor
                cardioFocus = workout.unfinishedCardio != nil || (!workout.orderedCardio.isEmpty && workout.entries?.isEmpty != false)
            }
            // Every path that changes the rest — starting one, +15s, skipping,
            // recovering, degrading, un-completing — moves `restEnd`. Mirroring
            // from here rather than from each of them is why the watch cannot
            // fall out of step with the phone.
            .onChange(of: restEnd) { _, newValue in
                // Also arms the audible alarm for this rest — the coordinator
                // needs the end date anyway to mirror it to the watch.
                heartRateCoordinator.broadcastRest(endsAt: newValue)
            }
            .onReceive(livenessTick) { _ in
                heartRate?.refreshLiveness()
                evaluateHeartRateRest()
                pushActivityState()
            }
            .onChange(of: restEnd) { _, _ in pushActivityState() }
            // +15s / Skip / Pause pressed on the Lock Screen or the island (ticket 11): the
            // command already changed the store; read the rest back from it.
            .onReceive(NotificationCenter.default.publisher(for: WorkoutActivityCommands.didApply)) { note in
                guard (note.object as? UUID) == workout.id else { return }
                if workout.restEndsAt == nil { lastRestResult = nil }
                refreshRest()
                pushActivityState()
            }
            .onChange(of: entries.count) { _, _ in
                heartRateCoordinator.cardio.sync()
            }
            // Every input of the marks — completion, set type, value, deletion, equipment or
            // variation — changes this, so a sticker can never outlive the data behind it.
            .onChange(of: badgeInputs) { _, _ in refreshBadges() }
        }
    }

    /// Ticket 16 (the user, 2026-09-17: "keep the current design, but move the timer next to
    /// the gym name, with seconds, and make the sets-completed indicator like Codex A's"): one
    /// status line — the gym, the running clock, and a small ring with "N/M sets".
    private var header: some View {
        let sets = entries.flatMap { WorkoutSession.orderedSets(of: $0) }
        let completed = sets.filter { $0.completedAt != nil }.count
        let live = workout.isLive
        // Ticket 17: the ring on the cardio screen IS the workout's time, so the header does not repeat it.
        let ringIsWorkoutTime = live && workout.cardioClockIsWorkoutTime
        return LiveHeaderLine(
            gym: live ? (workout.gym?.name ?? "No gym") : "",
            startedAt: live ? workout.startedAt : .now,
            elapsedAt: { workout.isLive ? workout.trainingSeconds(at: $0) : 0 },
            done: completed, total: sets.count, showsSets: !cardioFocus,
            showsClock: !(cardioFocus && ringIsWorkoutTime))
    }

    /// D41: live heart rate beside the workout's calories and volume, above the exercises —
    /// the numbers that change while you are not touching the screen.
    private var vitals: some View {
        LiveVitalsStrip(
            monitor: heartRate,
            recordsHeartRate: workout.isLive && workout.sensorConfiguration.recordsActivity,
            volume: WeightMath.convert(volumeKg, from: .kg, to: displayUnit),
            unit: displayUnit,
            editMaxHeartRate: { showMaxHeartRateSheet = true })
    }

    /// Σ(normalizedKg × reps) of this workout's completed weighted sets (D21, `RecordsMath`).
    private var volumeKg: Double {
        let inputs = entries.flatMap { entry in
            WorkoutSession.orderedSets(of: entry).map { set in
                RecordSetInput(
                    loadType: entry.effectiveLoadType, exerciseID: entry.snapshotExerciseID, gymID: nil,
                    machineID: nil, modelID: nil, freeWeightTag: nil, presetID: nil, setType: set.type,
                    reps: set.reps, weightValue: set.weightValue, weightUnit: set.weightUnit,
                    normalizedKg: set.normalizedKg, completedAt: set.completedAt)
            }
        }
        return RecordsMath.totalVolumeKg(among: inputs)
    }

    /// The gym's unit, else the app preference (T7), for the derived volume figure.
    private var displayUnit: WeightUnit {
        let rows = (try? modelContext.fetch(FetchDescriptor<AppPreferences>())) ?? []
        return UnitPrecedence.defaultUnit(
            machineUnit: nil,
            gymUnit: workout.isLive ? workout.gym?.defaultUnit : nil,
            appPreference: AppPreferences.canonical(of: rows)?.unitPreference)
    }

    /// Template cardio targets (D57): a prescription with an explicit Start, never automatic.
    private var plannedCardio: some View {
        VStack(alignment: .leading, spacing: screenLook.space.header) {
            SectionHeader("Cardio targets")
            LookList {
                ForEach(workout.plannedCardio) { target in
                    LookRow(target.activity.name, subtitle: target.summary, symbol: target.activity.symbol,
                            showsChevron: false) {
                        if workout.canStart(target) {
                            Button("Start") { startPlannedCardio(target) }
                                .font(.system(.subheadline, weight: .bold))
                                .foregroundStyle(screenLook.actionText)
                                .frame(minHeight: 44)
                                .disabled(workout.unfinishedCardio != nil || heartRate == nil)
                                .accessibilityIdentifier("startPlannedCardio")
                        } else {
                            Text("Started").font(screenLook.font.caption).foregroundStyle(screenLook.textSecondary)
                        }
                    }
                }
            }
        }
    }

    /// The rest slab's next line: "Next · Set 3 · 110 × 8" in the same exercise, else
    /// "Next · <exercise>" (rest comes after the last superset member, D48).
    private var nextLabel: String? {
        guard workout.isLive, let next = WorkoutSession.nextSet(in: workout), let entry = next.entry else { return nil }
        let startingEntryID = workout.restStartedBySetID.flatMap { restStartingSet($0) }?.entry?.id
        guard startingEntryID == entry.id else {
            return screenLook.nextExerciseLabel(entry.exercise?.name ?? entry.snapshotExerciseName)
        }
        let number = WorkoutSession.number(of: next, in: entry)
        let loadType = entry.effectiveLoadType
        var value: SetValue?
        if let reps = next.reps, !loadType.takesWeight || next.weightValue != nil {
            value = SetValue(weight: next.weightValue, unit: next.weightUnit, reps: reps)
        }
        if next.type == .warmup {
            return "Next · Warmup" + (value.map { " · \(screenLook.previousLabel($0, rowUnit: next.weightUnit, loadType: loadType))" } ?? "")
        }
        return screenLook.nextSetLabel(number: number, value: value, rowUnit: next.weightUnit, loadType: loadType)
    }

    /// What `SetBadgeMath` reads from this workout, hashed: the workout's start, each entry's
    /// scope (live exercise / machine / tag / preset and the frozen snapshot of each), its load
    /// type, and each set's identity, type, completion and value. Read in `body`, so SwiftData
    /// observation re-renders on any change to it and `refreshBadges` runs only then. Finished
    /// history is not in it: history cannot change while this screen is up (it is edited from
    /// History, and returning here refreshes on appear).
    private var badgeInputs: Int { Self.inputs(of: workout) }

    /// Also the key of the cached Lock Screen card, so a set's bar and its one side or total are in it: its Done is refused unless
    /// it names both as they are (`WorkoutActivityContent.logFingerprint`).
    static func inputs(of workout: Workout) -> Int {
        guard workout.isLive else { return 0 }
        var hasher = Hasher()
        hasher.combine(workout.startedAt)
        for entry in WorkoutSession.orderedEntries(of: workout) where entry.isLive {
            hasher.combine(entry.id)
            hasher.combine(entry.exercise?.id)
            hasher.combine(entry.machine?.id)
            hasher.combine(entry.freeWeightTag)
            hasher.combine(entry.preset?.id)
            hasher.combine(entry.effectiveLoadType)
            hasher.combine(entry.snapshotCapturedAt)
            hasher.combine(entry.snapshotExerciseID)
            hasher.combine(entry.snapshotMachineID)
            hasher.combine(entry.snapshotFreeWeightTag)
            hasher.combine(entry.snapshotPresetID)
            for set in entry.sets ?? [] where set.isLive {
                hasher.combine(set.id)
                hasher.combine(set.type)
                hasher.combine(set.completedAt)
                hasher.combine(set.reps)
                hasher.combine(set.weightValue)
                hasher.combine(set.weightUnit)
                hasher.combine(set.normalizedKg)
                hasher.combine(set.barWeightValue)
                hasher.combine(set.weightEntry)
            }
        }
        return hasher.finalize()
    }

    /// L03: completing a set that sets a new best docks the band on the slab; un-completing it
    /// takes the band away. Only a deliberate completion celebrates — never a refresh or appear.
    private func celebrateIfNewBest(_ set: SetRecord, completed: Bool) {
        guard completed else {
            if freshBest?.setID == set.id { freshBest = nil }
            return
        }
        if let best = freshBest(for: set) { freshBest = best }
    }

    /// The band's content for `set`, or nil when it is not (or no longer) a new best in its scope.
    private func freshBest(for set: SetRecord) -> LiveFreshBest? {
        guard set.isLive, set.completedAt != nil, let entry = set.entry, entry.isLive,
              let finished = try? finishedHistory.finishedEntries(in: modelContext),
              let outcome = SetBadgeMath.outcomes(for: entry, finishedEntries: finished)[set.id],
              outcome.badge == .newBest, let reps = set.reps else { return nil }
        return LiveFreshBest(
            setID: set.id, entryID: entry.id,
            exerciseName: entry.exercise?.name ?? entry.snapshotExerciseName,
            value: SetValue(weight: set.weightValue, unit: set.weightUnit, reps: reps),
            previous: outcome.previous.flatMap { previous in
                previous.reps.map { SetValue(weight: previous.weightValue, unit: previous.weightUnit, reps: $0) }
            },
            loadType: entry.effectiveLoadType)
    }

    /// Codex review 03b: the band follows its set like the stickers do. A set made a warmup,
    /// deleted, un-logged or corrected below the record takes the band away; a correction that
    /// keeps the record updates its numbers. Same set id, so the original 4 s expiry stands.
    private func reconcileFreshBest() {
        guard let current = freshBest else { return }
        let set = entries.lazy.flatMap { $0.sets ?? [] }.first { $0.id == current.setID }
        let updated = set.flatMap(freshBest(for:))
        if updated != current { freshBest = updated }
    }

    /// Reads "Recent at <gym>" for `recentAtGym`.
    private func loadRecentAtGym() {
        guard workout.isLive, let gym = workout.gym, gym.isLive else { recentAtGym = nil; return }
        recentAtGym = (gym.id, LiveRecentSection.exercises(at: gym, in: modelContext))
    }

    /// Recomputes the New best / First time marks (`SetBadgeMath`) and reconciles the fresh
    /// band. Called on appear and when `badgeInputs` changes — not per frame: it reads the
    /// scope's whole history.
    private func refreshBadges() {
        guard workout.isLive else { badges = [:]; freshBest = nil; return }
        var result: [UUID: SetBadge] = [:]
        // One history read for every entry (P1); a failed read marks nothing, as a failed read per entry did.
        if let finished = try? finishedHistory.finishedEntries(in: modelContext) {
            for entry in entries {
                result.merge(SetBadgeMath.badges(for: entry, finishedEntries: finished)) { first, _ in first }
            }
        }
        if result != badges {
            withAnimation(reduceMotion ? nil : .spring(response: 0.35, dampingFraction: 0.6)) { badges = result }
        }
        reconcileFreshBest()
    }

    private func elapsedSeconds(at date: Date) -> Int {
        workout.isLive ? Int(date.timeIntervalSince(workout.startedAt)) : 0
    }

    private func elapsedMinutes(at date: Date) -> Int {
        guard workout.isLive else { return 0 }
        return max(0, Int(date.timeIntervalSince(workout.startedAt) / 60))
    }

    // MARK: Actions

    // MARK: Folding a card (live-workout 05, D94)

    /// The chevron on the card, or a tap on a folded card. VoiceOver hears the new state.
    private func setFolded(_ folded: Bool, _ entry: ExerciseEntry) {
        guard workout.isLive, entry.isLive else { return }
        withAnimation(reduceMotion ? nil : .snappy(duration: 0.25)) {
            heartRateCoordinator.cardFolds.setFolded(folded, entry: entry, in: workout.id)
        }
        announceFold(entry, folded: folded)
    }

    /// A set was logged: the other finished cards fold (D94), and when its turn comes the next card opens (D100).
    private func moveCards(after set: SetRecord) {
        var moves = CardFolds.Moves()
        withAnimation(reduceMotion ? nil : .snappy(duration: 0.25)) {
            moves = heartRateCoordinator.cardFolds.noteCompleted(set)
        }
        for entry in moves.folded where entry.isLive { announceFold(entry, folded: true) }
        for entry in moves.opened where entry.isLive { announceFold(entry, folded: false) }
    }

    /// The card to scroll to, once the list can show it: not behind the Lock Screen, and not in cardio focus.
    private struct Reveal: Equatable {
        var entryID: UUID?
        var isShowingList: Bool
    }

    private var reveal: Reveal {
        Reveal(entryID: heartRateCoordinator.cardFolds.revealEntryID,
               isShowingList: scenePhase == .active && !cardioFocus)
    }

    /// D100: scrolls to the card that just opened, after it has unfolded and the rest slab has come in (the slab
    /// shortens the list). Only as far as needed, so the set just logged stays in view when both fit.
    private func showRevealed(_ reveal: Reveal, in list: ScrollViewProxy) async {
        guard let id = reveal.entryID, reveal.isShowingList else { return }
        try? await Task.sleep(for: .milliseconds(400))
        let folds = heartRateCoordinator.cardFolds
        guard !Task.isCancelled, folds.revealEntryID == id else { return }
        if entries.contains(where: { $0.id == id }), !folds.isFolded(id, in: workout.id) {
            withAnimation(reduceMotion ? nil : .snappy(duration: 0.35)) { list.scrollTo(id) }
        }
        heartRateCoordinator.cardFolds.revealed(id)
    }

    private func announceFold(_ entry: ExerciseEntry, folded: Bool) {
        let name = entry.exercise?.name ?? entry.snapshotExerciseName
        AccessibilityNotification.Announcement("\(name) \(folded ? "folded" : "unfolded")").post()
    }

    private func minimize() {
        // Deliberately nothing here: the workout is still running, so its
        // heart-rate session is too. `RootView` owns it (codex-review-2 #2).
        if let onMinimize {
            onMinimize()
        } else {
            dismiss()
        }
    }

    /// B2: Finish finishes. A from-scratch workout gets no pre-finish
    /// interrogation — save-as-template moved to the post-finish confirmation
    /// (C2), where it is offered once the workout is safely stored. The
    /// template-drift prompt (D18) survives, but only for workouts that
    /// actually came from a template.
    /// Ends the heart-rate session. Called on BOTH ways out of a workout: a
    /// session left running keeps the sensor powered and the battery draining
    /// for a workout that is over. The rest timer had this exact bug shape —
    /// correct only because every call site happened to tear down first.
    /// Ends the session and banks what it measured. Called on every path that
    /// ends the workout; minimise deliberately does NOT call it, because the
    /// workout is still running and so is its heart rate.
    private func stopHeartRate() {
        heartRateCoordinator.end(workout)
        // Ends the lock-screen card on the SAME path the sensor session ends
        // on. Hanging it here rather than on each finish/cancel/discard call
        // site is what stops one of them being forgotten — an activity that
        // outlives its workout shows a heart rate for a session nobody is
        // doing, the same defect as an orphaned sensor session.
        if workout.isLive { workoutActivity.end(workoutID: workout.id) }
        else { workoutActivity.endAny() }
    }

    /// D43 (the threshold ends a heart-rate rest early; no reading drops it to the standard timer), run by the
    /// workout's runtime — the same check a screenless runtime runs (live-workout 04). The screen only redraws.
    private func evaluateHeartRateRest() {
        do {
            switch try heartRateCoordinator.evaluateHeartRateRest(for: workout, restTimer: restTimer) {
            case .recovered:
                refreshRest()
            case .degraded(let state?):
                restEnd = state.end
                restTotal = state.total
            case .degraded(nil):
                refreshRest()
            case .unchanged:
                break
            }
        } catch {
            assertionFailure("Failed to evaluate the heart-rate rest: \(error)")
        }
    }

    /// Pushes the current state to the lock screen.
    ///
    /// D46: the app pushes, the SYSTEM renders and counts down. The rest
    /// countdown is a `timerInterval` ticked by the system, so a suspended app
    /// still shows a correct one — the trap that cost four attempts on the rest
    /// alarm does not apply here as long as nothing tries to tick it.
    private func pushActivityState() {
        // Ticket 21: once a cancel's deletion is saved, SwiftData reports the workout as not deleted
        // and not finished — only its context is gone. The controller also refuses an ended workout.
        guard workout.isLive, workout.finishedAt == nil else { return }
        workoutActivity.show(
            workoutID: workout.id,
            startedAt: workout.startedAt,
            gymName: workout.gym?.name,
            state: activityState())
    }

    /// What the Lock Screen card shows now (ticket 11): the slow part from `activityBase`, the
    /// heart reading and the cardio figures fresh.
    private func activityState() -> WorkoutActivityAttributes.ContentState {
        let heart = WorkoutActivityContent.Heart(
            bpm: heartRate?.isStale == true ? nil : heartRate?.current?.bpm, zone: heartRate?.currentZone)
        var hasher = Hasher()
        hasher.combine(badgeInputs)
        hasher.combine(workout.restEndsAt)
        hasher.combine(workout.restStartedBySetID)
        hasher.combine(degradedRestSetID)
        hasher.combine(lastRestResult)
        hasher.combine(workout.unfinishedCardio?.id)
        hasher.combine(workout.historyTitle)
        // The next set follows superset grouping (D48), which `badgeInputs` does not read
        // (codex-review-11 #2).
        for entry in entries where entry.isLive {
            hasher.combine(entry.id)
            hasher.combine(entry.supersetGroupID)
        }
        let key = hasher.finalize()
        var state: WorkoutActivityAttributes.ContentState
        if let base = activityBase, base.key == key {
            state = base.state
        } else {
            state = WorkoutActivityContent.make(for: workout, in: modelContext, heart: heart,
                                                restResult: lastRestResult, degradedRestSetID: degradedRestSetID,
                                                finishedEntries: try? finishedHistory.finishedEntries(in: modelContext))
            activityBase = (key, state)
        }
        return WorkoutActivityContent.refreshed(state, for: workout, heart: heart)
    }

    /// Drag-to-reorder. SwiftUI's own `IndexSet`/destination semantics go
    /// straight to the session, which owns the renumbering and the superset
    /// repair — translating them here is where an off-by-one would live.
    private func moveEntries(from source: IndexSet, to destination: Int) {
        guard workout.isLive else { return }
        do {
            try session.moveEntries(
                of: workout, fromOffsets: source, toOffset: destination)
        } catch {
            assertionFailure("Failed to reorder exercises: \(error)")
        }
    }

    private func restStartingSet(_ id: UUID) -> SetRecord? {
        for entry in entries {
            if let match = WorkoutSession.orderedSets(of: entry).first(where: { $0.id == id }) {
                return match
            }
        }
        return nil
    }

    /// The ceiling zones are computed against (D45): the user's measured
    /// maximum if they have entered one, otherwise 220−age flagged as an
    /// estimate, otherwise nothing at all.
    private func resolvedMaxHeartRate() -> MaxHeartRate? {
        MaxHeartRateResolver.current(in: modelContext)
    }

    private func finishTapped() {
        if workout.sourceTemplateID == nil {
            finishWorkout()
            return
        }
        do {
            let drift = TemplateDriftService(context: modelContext)
            if let template = try drift.sourceTemplate(for: workout),
               try drift.shouldPrompt(for: workout, template: template) {
                driftTemplate = template
                choosingDriftResolution = true
            } else {
                finishWorkout()
            }
        } catch {
            assertionFailure("Failed to inspect template drift: \(error)")
        }
    }

    // `session.finish` / `session.cancel` end the rest timer (state and
    // pending notification) themselves — call sites no longer skip first.
    private func finishWorkout() {
        do {
            stopHeartRate()
            let outcome = try session.finish(workout)
            heartRateCoordinator.scanNotes.clear(workout.persistentModelID)
            reportFinished(outcome)
        } catch {
            reopenActivity()
            finishFailed = true
        }
    }

    private func finishTemplatedWorkout(using resolution: TemplateDriftResolution) {
        defer { driftTemplate = nil }
        do {
            stopHeartRate()
            let outcome: WorkoutFinishOutcome
            if let driftTemplate {
                outcome = try TemplateDriftService(context: modelContext).resolve(
                    resolution, workout: workout, to: driftTemplate)
            } else {
                outcome = try session.finish(workout)
            }
            heartRateCoordinator.scanNotes.clear(workout.persistentModelID)
            reportFinished(outcome)
        } catch {
            reopenActivity()
            finishFailed = true
        }
    }

    /// C2/A2: hand the outcome to the presenter. A saved workout goes back so
    /// the confirmation can show what was logged; a discarded one goes back as
    /// `nil` so the same sheet can say that nothing was saved instead.
    private func reportFinished(_ outcome: WorkoutFinishOutcome) {
        guard let onFinished else {
            dismiss()
            return
        }
        let saved = outcome == .saved && workout.isLive
            && workout.finishedAt != nil
        onFinished(saved ? workout : nil)
    }

    private func cancelWorkout() {
        stopHeartRate()
        do {
            try session.cancel(workout)
            heartRateCoordinator.scanNotes.clear(workout.persistentModelID)
        } catch {
            reopenActivity()
            assertionFailure("Failed to cancel workout: \(error)")
        }
        dismiss()
    }

    /// Codex review 21 #1: the card was ended before a finish or cancel that then failed, so the
    /// workout is still live — let its card come back when the workout is next shown.
    private func reopenActivity() {
        guard workout.isLive, workout.finishedAt == nil else { return }
        workoutActivity.reopen(workoutID: workout.id)
    }

    // MARK: Scan Machine (machine updates 06, D104)

    /// Machine updates 06 (D104): Add Exercise (with a scan's line), Scan Machine and the scanned cards' notes — kept out
    /// of `body`'s chain, which the compiler can type-check only so long.
    fileprivate struct ScanWiring: ViewModifier {
        let view: ActiveWorkoutView

        func body(content: Content) -> some View {
            view.scanWiring(content)
        }
    }

    fileprivate func scanWiring(_ content: some View) -> some View {
        content
            .sheet(item: $addingExercise) { launch in
                // Ticket 22: Machines | Exercises (machine-first, D7) in one sheet. D104: the line travels with the
                // opening, so it is the one this opening was for.
                AddExerciseSheet(workout: workout, notice: launch.notice, onScanLogged: noteScan,
                                 onRevealEntry: revealCard) { exercise in
                    addEntry(for: exercise)
                }
            }
            .alert("Couldn’t Take It Out", isPresented: $notThisOneFailed) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("The exercise is still in the workout. Try again.")
            }
            .alert("Couldn’t Finish", isPresented: $finishFailed) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("The workout is still running, with everything you logged. Try again.")
            }
            // D104: a scanned card's note goes for good once its entry is gone, frozen or on another machine.
            .onChange(of: scanNoteSignature) { _, _ in
                heartRateCoordinator.scanNotes.prune(entries, in: workout.persistentModelID)
            }
            .sheet(item: $scanning, onDismiss: {
                // D104: the scan could not help — the machine list, with its line.
                if let launch = pendingMachineList {
                    pendingMachineList = nil
                    addingExercise = launch
                }
            }) { launch in
                if let gym = workout.gymForMachines {
                    IdentifyEquipmentSheet(addingTo: gym, defaultUnit: gym.defaultUnit, matching: .log(workout),
                                           resume: launch.resume, onLogged: noteScan, onRevealEntry: revealCard,
                                           onPickFromList: { pendingMachineList = AddExerciseLaunch(notice: $0) })
                }
            }
    }


    /// What a scan note depends on, per entry: its machine and whether it is frozen (an entry gone drops out).
    private struct ScanNoteKey: Equatable {
        var entry: PersistentIdentifier
        var machine: PersistentIdentifier?
        var frozen: Bool
    }

    private var scanNoteSignature: [ScanNoteKey] {
        entries.map { ScanNoteKey(entry: $0.persistentModelID, machine: $0.machine?.persistentModelID,
                                  frozen: $0.snapshotCapturedAt != nil) }
    }

    /// A scan logged `entry`: the card's line when it logged by itself.
    private func noteScan(_ entry: ExerciseEntry, _ note: ScanMatchNote?) {
        if let note { heartRateCoordinator.scanNotes.add(note) }
    }

    /// The scanned machine is already on this card: it opens, and the screen goes to it.
    private func revealCard(_ entry: ExerciseEntry) {
        guard workout.isLive, entry.isLive else { return }
        withAnimation(reduceMotion ? nil : .snappy(duration: 0.25)) {
            heartRateCoordinator.cardFolds.reveal(entry, in: workout.id)
        }
        let name = entry.exercise?.name ?? entry.snapshotExerciseName
        AccessibilityNotification.Announcement("\(name) is already in this workout").post()
    }

    /// Not this one: exactly this entry comes out (never frozen: D19 — the line is gone once a set completed), then the
    /// scan's other choices, from what it already answered.
    private func notThisOne(_ entry: ExerciseEntry, _ note: ScanMatchNote) {
        // Checked again at the tap: still this workout's running entry, its current note, not frozen (D19).
        guard workout.isLive, workout.finishedAt == nil, entry.isLive,
              entry.workout?.persistentModelID == workout.persistentModelID,
              heartRateCoordinator.scanNotes.note(for: entry) == note else { return }
        do {
            try session.deleteEntryExactly(entry)
        } catch {
            // Nothing changed: the card and its Not this one stay, to try again.
            notThisOneFailed = true
            return
        }
        heartRateCoordinator.scanNotes.remove(note.entryRow)
        scanning = ScanLaunch(resume: note)
    }

    private func addEntry(for exercise: Exercise) {
        do {
            try session.addEntry(
                for: exercise,
                to: workout,
                freeWeightTag: exercise.equipmentTypeTags.first { $0 != .machine })
        } catch {
            assertionFailure("Failed to add entry: \(error)")
        }
    }

    private var restTimer: RestTimerService {
        RestTimerService(context: modelContext)
    }

    private func updateRest(for set: SetRecord, isCompleted: Bool) {
        lastRestResult = nil
        defer {
            // The fallback belongs to its rest: keep it while that rest runs (a drop set or an
            // unrelated un-completion leaves it running, D26), drop it once another rest replaces it
            // or none runs (codex-review-11b #2).
            if let degraded = degradedRestSetID, workout.restEndsAt == nil || workout.restStartedBySetID != degraded {
                degradedRestSetID = nil
            }
        }
        // D48 (no rest between superset members) lives in `restAfterCompletionChange`, shared with the Lock Screen's
        // Done (live-workout 04). A skipped rest comes back as nil, which clears `restEnd` like the old path did.
        do {
            showRestTimer(try restTimer.restAfterCompletionChange(of: set, isCompleted: isCompleted))
        } catch {
            assertionFailure("Failed to update rest timer: \(error)")
        }
    }

    private func addFifteen() {
        do { showRestTimer(try restTimer.add(seconds: 15, to: workout)) }
        catch { assertionFailure("Failed to extend rest timer: \(error)") }
    }

    private func skipRest() {
        lastRestResult = nil
        do {
            try restTimer.skip(workout)
            restEnd = nil
        } catch {
            assertionFailure("Failed to skip rest timer: \(error)")
        }
    }

    /// Every path that can clear an expired rest comes through here (appear, foreground, the
    /// slab's expiry, a lock-screen command): say how it ended BEFORE `currentState` clears the
    /// facts it is read from (codex-review-11 #4).
    private func refreshRest() {
        if workout.isLive { heartRateCoordinator.noteRestFacts(for: workout.id) }
        if let end = workout.restEndsAt, end <= .now {
            lastRestResult = activityState().shownResult(at: .now, isStale: true)
        }
        do { showRestTimer(try restTimer.currentState(for: workout)) }
        catch { assertionFailure("Failed to restore rest timer: \(error)") }
    }

    /// Drives the rest bar from a timer state. The progress denominator is the
    /// state's *total* duration — using the remaining time would make a bar
    /// restored mid-rest jump straight back to full.
    private func showRestTimer(_ state: RestTimerState?) {
        restEnd = state?.end
        if let state { restTotal = max(1, state.total) }
    }
}

#Preview {
    let container = try! ModelContainer(
        for: WorkoutTrackerStore.schema,
        configurations: [ModelConfiguration(isStoredInMemoryOnly: true)])
    let context = container.mainContext
    let gym = Gym(name: "Gold's Gym Gangnam", city: "Seoul", defaultUnit: .kg)
    context.insert(gym)
    let workout = Workout(gym: gym)
    context.insert(workout)
    let exercise = Exercise(name: "Seated Chest Press")
    context.insert(exercise)
    try? WorkoutSession(context: context).addEntry(for: exercise, to: workout)
    return ActiveWorkoutView(workout: workout)
        .modelContainer(container)
        .environment(WorkoutHeartRateCoordinator())
}

private extension View {
    /// A bare list row: no separator, no background, the 20 pt margin.
    func liveRow(top: CGFloat, bottom: CGFloat) -> some View {
        listRowInsets(EdgeInsets(top: top, leading: 20, bottom: bottom, trailing: 20))
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
    }
}
