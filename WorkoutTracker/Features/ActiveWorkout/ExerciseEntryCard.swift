import SwiftData
import SwiftUI

extension ExerciseEntry {
    /// Display label for the entry's current equipment choice.
    var equipmentDisplayLabel: String {
        if let machine { return machine.label }
        if let freeWeightTag { return freeWeightTag.label }
        return "Choose equipment"
    }
}

/// A preset change from the card: choose one (or None; after a logged set under another preset this splits, D36), or
/// file the sets already logged under None under it (D95's Yes).
enum PresetChange {
    case choose(ExercisePreset?)
    /// The completed sets the user was asked about: Yes covers those and no others (codex-review-05c #4).
    case adopt(ExercisePreset, confirmedSetIDs: Set<PersistentIdentifier>)
}

/// What the card asks after a preset change: the "already logged" question, or "Couldn't Save" with Try Again.
enum PresetPrompt {
    case question(ExercisePreset)
    case failure(PresetChange)
}

/// The "were the sets already logged also <preset>?" question, with the sets it is about.
struct AdoptQuestion {
    var preset: ExercisePreset
    var setIDs: Set<PersistentIdentifier>
}

struct ExerciseEntryCard: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.finishedHistory) private var finishedHistory
    /// The workout's runtime, which remembers the bars the user picked. Optional, as for the set rows.
    @Environment(WorkoutHeartRateCoordinator.self) private var runtime: WorkoutHeartRateCoordinator?
    var entry: ExerciseEntry
    var showMachinePicker: () -> Void
    var showPerformance: () -> Void
    var completionChanged: (SetRecord, Bool) -> Void
    /// Live-workout 05 (D94): folded, the card is its name and a one-line summary. The fold is the workout screen's
    /// (kept on the workout's runtime), so the card only reports the tap.
    var isFolded: Bool = false
    var setFolded: (Bool) -> Void = { _ in }
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var showingRestSettings = false
    @State private var showingBarPicker = false
    /// The picked bar was not saved: said once the picker has gone, since nothing can be presented over it.
    @State private var barNotSaved = false
    /// The row being typed in, saved before the bar, the equipment or the preset changes under it.
    @State private var setTyping = SetTyping()
    /// Exercise-presets 05 (D95): the add sheet ("⋯" → Add Preset…), a preset it added (selected once the sheet is
    /// gone), and a preset waiting on "were the sets already logged this too?" (asked only for sets under None; Cancel
    /// leaves the entry as it was — an added preset stays added, unselected).
    @State private var showingAddPreset = false
    @State private var addedPreset: ExercisePreset?
    @State private var adopting: AdoptQuestion?
    /// A preset change whose save failed, offered again (codex-review-05b #4). The change itself was undone.
    @State private var failedPresetChange: PresetChange?
    /// The question or error that follows one being answered — shown once that one has gone (codex-review-05d #1).
    @State private var nextPrompt: PresetPrompt?
    /// While a question or error is being dismissed, nothing new can be presented; `nextPrompt` stays replaceable
    /// until then, and the newest choice wins (codex-review-05e #1). The wait is owned here so it can be cancelled.
    @State private var promptSettling = false
    @State private var settleTask: Task<Void, Never>?

    private var session: WorkoutSession { WorkoutSession(context: modelContext) }

    private var orderedSets: [SetRecord] {
        entry.isLive ? WorkoutSession.orderedSets(of: entry) : []
    }

    /// D19/D23: the snapshot's load type once the entry is frozen, so the
    /// rules the rows validate and render under cannot change under a
    /// half-logged exercise.
    private var loadType: LoadType {
        entry.isLive ? entry.effectiveLoadType : .weighted
    }

    /// Environment-free inputs from the workout screen: the next set to do (whole workout), whether
    /// a rest is running, and the New best / First time marks.
    var nextSetID: PersistentIdentifier?
    var isResting: Bool = false
    var badges: [UUID: SetBadge] = [:]
    /// Machine updates 06 (D104): a scan logged this card by itself — "Scanned · <machine>" and Not this one, until its
    /// first set completes (the screen passes nil from then on).
    var scanned: ScannedLine? = nil

    struct ScannedLine {
        var machineName: String
        var notThisOne: () -> Void
    }

    @Environment(\.look) private var look
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Tester feedback 05 (TestFlight crash, build 10): Finish, Delete Exercise or Cancel deletes and saves this entry
    /// while the List still holds its row, and the row can redraw once more before it goes. A saved delete reports
    /// `isDeleted == false`, and reading `plannedRepsBySet` off the detached entry trapped — so the card checks
    /// `isLive` and draws nothing for a gone entry.
    var body: some View {
        if entry.isLive {
            // The sheets hang off both forms: a finished card that folds itself (a set logged elsewhere from the
            // Lock Screen) must not drop a sheet that is open.
            Group {
                if isFolded { foldedCard } else { card }
            }
            // A card that goes away (deleted, finished, folded) drops a question or error still waiting to be shown.
            .onDisappear { cancelPendingPrompt() }
            .sheet(isPresented: $showingRestSettings) {
                Group {
                    if let exercise = entry.exercise {
                        ExerciseRestSettingsSheet(exercise: exercise)
                    }
                }
                .floodlightSheet(from: look)
            }
            .sheet(isPresented: $showingAddPreset, onDismiss: {
                // The entry or its workout can be gone or finished by now (Finish, Delete Exercise or Cancel elsewhere;
                // tester-feedback 05, codex-review-05 #1): then the preset stays added, and nothing is chosen.
                if let preset = addedPreset {
                    addedPreset = nil
                    if WorkoutSession.acceptsPresetChange(entry) { choose(preset) }
                }
            }) {
                if let exercise = entry.exercise {
                    ExercisePresetsSheet(
                        exercise: exercise, machineCategory: entry.machine?.shownEquipmentType,
                        machineExerciseIDs: entry.machine?.model?.exerciseIDs ?? [],
                        freeWeightTag: entry.machine == nil ? entry.freeWeightTag : nil,
                        onAdd: { addedPreset = $0 })
                    .floodlightSheet(from: look)
                }
            }
            .confirmationDialog(
                adoptQuestion, isPresented: Binding(get: { adopting != nil },
                                                    set: { if !$0 { adopting = nil; showNextPrompt() } }),
                titleVisibility: .visible, presenting: adopting
            ) { question in
                Button("Yes, they were \(question.preset.name)") {
                    apply(.adopt(question.preset, confirmedSetIDs: question.setIDs))
                }
                .accessibilityIdentifier("presetAdoptYes")
                Button("No, start \(question.preset.name) from the next set") { apply(.choose(question.preset)) }
                    .accessibilityIdentifier("presetAdoptNo")
                Button("Cancel", role: .cancel) {}
            } message: { question in
                Text("Yes counts them toward \(question.preset.name) records. No keeps them under None.")
            }
            .alert(
                "Couldn't Save", isPresented: Binding(get: { failedPresetChange != nil },
                                                      set: { if !$0 { failedPresetChange = nil; showNextPrompt() } }),
                presenting: failedPresetChange
            ) { change in
                Button("Try Again") { retry(change) }
                Button("Cancel", role: .cancel) {}
            } message: { _ in
                Text("The preset change wasn't saved. Your sets are as they were.")
            }
            .alert("Couldn't Save", isPresented: $setTyping.saveFailed) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("The last change wasn't saved. Any number you typed is still in its box. Try again.")
            }
            .sheet(isPresented: $showingBarPicker, onDismiss: {
                if barNotSaved { barNotSaved = false; setTyping.saveFailed = true }
            }) {
                BarPickerSheet(
                    barWeight: currentBar,
                    initialUnit: currentBar?.unit ?? draftUnit,
                    onSelect: chooseBar)
                .floodlightSheet(from: look)
            }
        } else {
            Color.clear.frame(height: 0)
        }
    }

    /// D104: how this card came to be — and the way back if the scan was wrong.
    @ViewBuilder private func scannedRow(_ scanned: ScannedLine) -> some View {
        let label = Label("Scanned · \(scanned.machineName)", systemImage: "camera.viewfinder")
            .font(look.font.footnote)
            .foregroundStyle(look.textSecondary)
            .fixedSize(horizontal: false, vertical: true)
        let button = Button(action: scanned.notThisOne) {
            Text("Not this one")
                .font(.system(.footnote, weight: .semibold))
                .foregroundStyle(look.textPrimary)
                .frame(minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityHint("Takes this exercise back out and shows the other machines")
        .accessibilityIdentifier("scanNotThisOne")
        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 0) { label; button }
        } else {
            HStack(spacing: 8) { label; Spacer(minLength: 8); button }
        }
    }

    private var card: some View {
        VStack(alignment: .leading, spacing: 10) {
            titleRow
            if entry.plannedRestSeconds != nil, !entry.plannedRepsBySet.isEmpty {
                Text("Target: " + TemplateTargets(repsBySet: entry.plannedRepsBySet).summary)
                    .font(look.font.subhead).foregroundStyle(look.textSecondary)
            }
            machineRow
            if let scanned { scannedRow(scanned) }
            barRow
            sidesRow

            if loadType == .assisted {
                Label("Assisted: lower weight = harder. Records track least assistance.", systemImage: "arrow.down.right.circle")
                    .font(look.font.caption)
                    .foregroundStyle(look.textSecondary)
            }

            SetColumnHeader(weightTitle: weightHeader).padding(.top, 4)

            VStack(spacing: 4) {
                // By the row itself: two sets can share an `id`, and an edit must reach the one it was typed in
                // (codex-review-02b #4).
                ForEach(orderedSets, id: \.persistentModelID) { set in
                    LiveSetRow(
                        set: set,
                        index: workingIndex(of: set),
                        loadType: loadType,
                        isNextUp: set.persistentModelID == nextSetID,
                        isResting: isResting,
                        badge: badges[set.id],
                        isUnderPerSide: readsPerSide && WorkoutSession.offersPerSide(entry),
                        onCompletionChanged: { completed in
                            completionChanged(set, completed)
                        },
                        onDelete: { deleteSet(set) })
                    .transition(reduceMotion ? .opacity : .asymmetric(
                        insertion: .move(edge: .top).combined(with: .opacity),
                        removal: .opacity.combined(with: .scale(scale: 0.96, anchor: .trailing))))
                }
            }
            .environment(\.setTyping, setTyping)

            presetRow

            // Rows are only ever created deliberately (2026-08-22).
            AddSetRow { addSet() }
                .accessibilityIdentifier("addSet")
                .padding(.top, 2)
        }
        .padding(.horizontal, 14)
        .padding(.top, 12)
        .padding(.bottom, 14)
        .lookSurface(.panel)
    }

    // MARK: Folded (live-workout 05, D94)

    private var entryName: String { entry.exercise?.name ?? entry.snapshotExerciseName }

    /// The folded card: the name (wraps), the superset letter, "Done · 3 sets" / "1 of 3 sets" / "3 sets" with a
    /// "Next" tag when the workout's next set is in here, and a chevron. The whole card unfolds; it is one VoiceOver
    /// element (the name, then "Folded, …"). Dragging to reorder works as on an open card.
    private var foldedCard: some View {
        let summary = FoldedCardSummary(entry: entry, nextSetID: nextSetID)
        return Button { setFolded(false) } label: {
            HStack(alignment: dynamicTypeSize.isAccessibilitySize ? .top : .center, spacing: 10) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        if let member = supersetLabel { TemplateSupersetTag(letter: member) }
                        Text(entryName)
                            .font(look.font.cardTitle)
                            .foregroundStyle(summary.isDone ? look.textSecondary : look.textPrimary)
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        if summary.isDone {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(.subheadline, weight: .semibold))
                                .foregroundStyle(look.done)
                        } else if summary.holdsNext {
                            Text("Next")
                                .font(.system(.caption, weight: .bold))
                                .foregroundStyle(look.onDone)
                                .padding(.horizontal, 7).padding(.vertical, 2)
                                .background { Capsule().fill(look.done) }
                        }
                        Text(summary.text)
                            .font(look.font.subhead)
                            .foregroundStyle(look.textSecondary)
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                CardIconFace(symbol: "chevron.down")
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .lookSurface(.panel)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(supersetLabel.map { "\(entryName), superset position \($0)" } ?? entryName)
        .accessibilityValue(summary.spoken)
        .accessibilityHint("Unfolds the exercise")
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier("entryFolded.\(entryName)")
    }

    /// D39: the bar this entry's plates go on. Offered wherever the entry is
    /// barbell work — the barbell/Smith tags, or a rack/Smith catalog machine
    /// (`WorkoutSession.offersBar`). A bar row on a cable pulldown would be
    /// noise.
    @ViewBuilder
    private var barRow: some View {
        if WorkoutSession.offersBar(entry) {
            HStack {
                Chip(barLabel, symbol: "figure.strengthtraining.traditional") {
                    if setTyping.flush() { showingBarPicker = true }
                }
                    .accessibilityIdentifier("barPicker")
                    .accessibilityHint("Changes the bar")
                Spacer(minLength: 0)
            }
        }
    }

    private var barLabel: String {
        guard let bar = currentBar else { return "No bar — enter total weight" }
        return "Bar: \(WeightMath.displayNumber(bar.value)) \(bar.unit.rawValue)"
    }

    /// The bar the user is typing against: the first row still to be logged,
    /// falling back to the last row once everything is completed. Completed
    /// rows keep whatever bar they were logged under, so this describes the
    /// *input*, which is what the picker and the column header are about.
    private var currentBar: BarWeight? {
        draftOrLastSet?.resolvedBarWeight
    }

    /// The column takes the plates on one side: of a bar, or of a plate-loaded machine.
    private var readsPerSide: Bool { draftOrLastSet?.weightReading.takesPlates ?? false }

    /// Gym logging 03: one side or the whole weight, on a plate-loaded machine.
    @ViewBuilder
    private var sidesRow: some View {
        if WorkoutSession.offersPerSide(entry) {
            let isPerSide = draftOrLastSet?.weightReading == .perSide
            if ProcessInfo.processInfo.arguments.contains("-gym03Chip") {
                HStack {
                    Chip(isPerSide ? "Plates on one side" : "Total weight", symbol: "arrow.left.arrow.right") {
                        chooseWeightEntry(isPerSide ? .total : .perSide)
                    }
                    Spacer(minLength: 0)
                }
            } else {
                SegmentedPills(["One side", "Total"], selection: Binding(
                    get: { isPerSide ? 0 : 1 },
                    set: { chooseWeightEntry($0 == 0 ? .perSide : .total) }))
                    .accessibilityElement(children: .contain)
                    .accessibilityLabel("Weight is")
                    .accessibilityIdentifier("weightEntry")
            }
        }
    }

    private func chooseWeightEntry(_ way: WeightEntry) {
        // What is being typed is saved as what it meant when it was typed.
        guard draftOrLastSet?.weightEntry != way, setTyping.flush() else { return }
        do { try session.chooseWeightEntry(way, for: entry) } catch { setTyping.saveFailed = true }
    }

    private var draftUnit: WeightUnit {
        draftOrLastSet?.weightUnit ?? session.defaultUnit(for: entry)
    }

    private var draftOrLastSet: SetRecord? {
        let sets = orderedSets
        return sets.first { $0.completedAt == nil } ?? sets.last
    }

    private func chooseBar(_ bar: BarWeight?) {
        guard setTyping.flush() else { return }
        do {
            if let bar {
                try session.chooseBar(bar, for: entry)
            } else {
                try session.clearBar(for: entry)
            }
            if let workoutID = entry.workout?.id { runtime?.cardFolds.noteBarChosen(for: entry, in: workoutID) }
        } catch {
            barNotSaved = true
        }
    }

    /// D36–D38: the variation performed. Chips rather than a menu because this
    /// is switched mid-workout with one hand — and because seeing the
    /// alternatives is the point: the user is choosing which record table this
    /// set belongs to. A new one is added from "⋯" → Add Preset… (exercise-presets 05, D95).
    ///
    /// One scrolling row at the regular sizes; at accessibility sizes the chips wrap instead, so none is cut off at the
    /// edge where a sideways scroll is easy to miss.
    @ViewBuilder
    private var presetRow: some View {
        let presets = orderedPresets
        // Also when the entry is filed under a preset deleted since: None must stay reachable, or the next sets keep
        // counting toward the deleted one (codex-review-05c #2).
        if !presets.isEmpty || selectedPresetID != nil {
            if dynamicTypeSize.isAccessibilitySize {
                WrapLayout(spacing: 8, lineSpacing: 2) { presetChips(presets) }
                    .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) { presetChips(presets) }
                        .padding(.vertical, 1)
                }
            }
        }
    }

    @ViewBuilder
    private func presetChips(_ presets: [ExercisePreset]) -> some View {
        ForEach(presets) { preset in
            presetChip(preset.name, isSelected: selectedPresetID == preset.id) {
                choose(preset)
            }
            .accessibilityIdentifier("presetChip.\(preset.name)")
        }
        // Escape hatch: the user did something the presets do not
        // describe, and pretending otherwise would file the set
        // under a variation they did not perform.
        presetChip("None", isSelected: selectedPresetID == nil) {
            choose(nil)
        }
        .accessibilityIdentifier("presetChip.None")
    }

    /// A name too long for the card wraps inside its chip at accessibility sizes (codex-review-05 #9).
    private func presetChip(
        _ title: String, isSelected: Bool, action: @escaping () -> Void
    ) -> some View {
        Chip(title, isSelected: isSelected, wrapsTitle: dynamicTypeSize.isAccessibilitySize, action: action)
    }

    /// The exercise's presets, in the order the user arranged them.
    private var orderedPresets: [ExercisePreset] {
        guard entry.isLive, let exercise = entry.exercise else { return [] }
        return (exercise.presets ?? []).sorted { ($0.order, $0.name) < ($1.order, $1.name) }
    }

    /// What is selected right now: the live pick while the entry is a draft,
    /// the frozen snapshot once a set has completed (D19/D23).
    private var selectedPresetID: UUID? {
        entry.snapshotCapturedAt == nil ? entry.preset?.id : entry.snapshotPresetID
    }

    private var adoptQuestion: String {
        let count = adopting?.setIDs.count ?? 0
        let sets = count == 1 ? "the set" : "the \(count) sets"
        return "Were \(sets) already logged also \(adopting?.preset.name ?? "this")?"
    }

    /// Asks about the sets logged under None right now.
    private func ask(_ preset: ExercisePreset) { prompt(.question(preset)) }

    /// Shows a question or error now, or — when one is on screen (this comes from its button) or still going away —
    /// once it has gone. Setting the new one straight from the old one's button was lost: the dismissal that followed
    /// cleared the very state just set (codex-review-05d #1). A later request replaces a waiting one.
    private func prompt(_ next: PresetPrompt) {
        if adopting != nil || failedPresetChange != nil || promptSettling {
            nextPrompt = next
        } else {
            present(next)
        }
    }

    /// Called when a question or error has been dismissed: nothing is presented until the dismissal has finished (a
    /// presentation started during it is dropped). Whatever `nextPrompt` holds *then* is shown — the user's newest
    /// choice in that window replaces or clears it (codex-review-05e #1) — and is checked again first.
    private func showNextPrompt() {
        settleTask?.cancel()
        promptSettling = true
        settleTask = Task { @MainActor in
            do { try await Task.sleep(for: .milliseconds(450)) } catch { return }
            promptSettling = false
            settleTask = nil
            guard let next = nextPrompt else { return }
            nextPrompt = nil
            present(next)
        }
    }

    /// The user made a newer choice (or the card went away): whatever was waiting to be shown is out of date.
    private func cancelPendingPrompt() {
        nextPrompt = nil
    }

    private func present(_ next: PresetPrompt) {
        guard WorkoutSession.acceptsPresetChange(entry) else { return }
        switch next {
        case .question(let preset):
            // About the sets logged under None right now.
            guard WorkoutSession.usablePreset(preset, for: entry) != nil, WorkoutSession.asksToAdoptLoggedSets(entry)
            else { return }
            adopting = AdoptQuestion(preset: preset, setIDs: WorkoutSession.completedSetIDs(of: entry))
        case .failure(let change):
            failedPresetChange = change
        }
    }

    private func choose(_ preset: ExercisePreset?) {
        guard setTyping.flush() else { return }
        // The newest choice wins: a question or error still waiting from an earlier one is dropped — an explicit None
        // included, even when None is already selected (codex-review-05e #1).
        cancelPendingPrompt()
        // A preset deleted while this choice was pending is not "None" (codex-review-05b #3): nothing happens.
        if let preset, WorkoutSession.usablePreset(preset, for: entry) == nil { return }
        // Exercise-presets 05 (option B): sets already logged under None — ask whether they were this preset too.
        if let preset, preset.id != selectedPresetID, WorkoutSession.asksToAdoptLoggedSets(entry) {
            ask(preset)
            return
        }
        // Switching after a set has completed splits the entry rather than
        // relabelling completed work — the service owns that rule.
        apply(.choose(preset))
    }

    /// A failed save is undone by the service and offered again here, never just swallowed (codex-review-05b #4). A Yes
    /// the service refuses because the sets changed since the question was asked is asked again, about the sets there
    /// are now (codex-review-05c #4).
    private func apply(_ change: PresetChange) {
        switch Self.apply(change, to: entry, session: session) {
        case .applied: break
        case .failed: prompt(.failure(change))
        case .refused:
            if case .adopt(let preset, _) = change { ask(preset) }
        }
    }

    /// Try Again goes back through the same decisions as a first attempt: a choice re-checks whether the sets logged
    /// meanwhile need the question; a Yes still covers only the sets it named.
    private func retry(_ change: PresetChange) {
        switch change {
        case .choose(let preset): choose(preset)
        case .adopt: apply(change)
        }
    }

    enum PresetChangeOutcome: Equatable { case applied, failed, refused }

    /// The card's preset changes, testable with a session whose save fails.
    static func apply(_ change: PresetChange, to entry: ExerciseEntry, session: WorkoutSession) -> PresetChangeOutcome {
        do {
            switch change {
            case .choose(let preset):
                _ = try session.choosePreset(preset, for: entry)
                return .applied
            case .adopt(let preset, let ids):
                return try session.adoptPreset(preset, forLoggedSetsOf: entry, confirmedSetIDs: ids) ? .applied : .refused
            }
        } catch {
            return .failed
        }
    }

    /// A/B/C position when this entry is in a superset of two or more.
    private var supersetLabel: String? {
        guard entry.isLive, let workout = entry.workout, workout.isLive
        else { return nil }
        return Supersets.memberLabel(for: entry, in: workout)
    }

    /// Groups this entry with the one after it. "With next" rather than a
    /// multi-select: the pair is what a superset almost always is, and building
    /// a selection mode for the rare three-way would cost more screen than it
    /// earns. A third exercise joins by supersetting the second with it.
    private func groupWithNext() {
        guard entry.isLive, let workout = entry.workout, workout.isLive else { return }
        let entries = WorkoutSession.orderedEntries(of: workout).filter(\.isLive)
        guard let index = entries.firstIndex(where: { $0.id == entry.id }),
              index + 1 < entries.count
        else { return }
        let next = entries[index + 1]
        // Join whichever side already has a group, so A+B then B+C reads as one
        // A/B/C superset rather than two rival pairs.
        if let mine = entry.supersetGroupID {
            next.supersetGroupID = mine
        } else if let theirs = next.supersetGroupID {
            entry.supersetGroupID = theirs
        } else {
            Supersets.group([entry, next])
        }
        save()
    }

    private func ungroup() {
        guard entry.isLive, let workout = entry.workout, workout.isLive else { return }
        Supersets.ungroup(entry, in: workout)
        save()
    }

    private func save() {
        do { try modelContext.save() }
        catch { assertionFailure("Failed to save superset change: \(error)") }
    }

    /// The name (wraps, never truncates) with the superset letter, and the previous-performance
    /// and "…" buttons. No muscle icon beside the name (ticket 11 — the user: "They don't match").
    ///
    /// Live-workout 05: with the fold chevron there are three buttons, and at accessibility sizes they left the name
    /// a column one word wide — so there the buttons take their own row under the name.
    @ViewBuilder
    private var titleRow: some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 8) {
                titleName
                HStack {
                    Spacer(minLength: 0)
                    titleActions
                }
            }
        } else {
            HStack(alignment: .center, spacing: 10) {
                titleName
                titleActions
            }
        }
    }

    private var titleName: some View {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                if let member = supersetLabel {
                    TemplateSupersetTag(letter: member)
                        .accessibilityIdentifier("supersetBadge")
                }
                Text(entry.exercise?.name ?? entry.snapshotExerciseName)
                    .font(look.font.cardTitle)
                    .foregroundStyle(look.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier(
                        "entryTitle.\(entry.exercise?.name ?? entry.snapshotExerciseName)")
            }
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var titleActions: some View {
        HStack(spacing: 10) {
            CardIconButton(look.previousPerformanceSymbol, accessibilityLabel: "Progress",
                           action: showPerformance)
                .accessibilityIdentifier("entryChart")
            CardIconButton("chevron.up", accessibilityLabel: "Fold") { if setTyping.flush() { setFolded(true) } }
                .accessibilityHint("Shows only the name and the sets done")
                .accessibilityIdentifier("entryFold")
            Menu {
                if entry.exercise != nil {
                    Button("Rest Durations…", systemImage: "timer") {
                        showingRestSettings = true
                    }
                }
                // Exercise-presets 05 (D95): add a preset without leaving the workout; the new one is selected here.
                if entry.exercise != nil {
                    Button("Add Preset…", systemImage: "plus") { showingAddPreset = true }
                        .accessibilityIdentifier("presetAddMenu")
                }
                // Offered whether or not this entry is ALREADY grouped.
                // codex-review 2 (high): hiding it once grouped meant B could
                // not add C, so the resolution's three-member claim was false.
                Button("Superset with next", systemImage: "arrow.triangle.merge") {
                    groupWithNext()
                }
                .accessibilityIdentifier("supersetWithNext")
                if supersetLabel != nil {
                    Button("Break superset", systemImage: "arrow.triangle.branch") {
                        ungroup()
                    }
                    .accessibilityIdentifier("breakSuperset")
                }
                Button("Delete Exercise", systemImage: "trash", role: .destructive) {
                    deleteEntry()
                }
            } label: {
                CardIconFace(symbol: "ellipsis")
            }
            .accessibilityLabel("Exercise options")
        }
    }

    /// The equipment row: the machine (weight-stack glyph) or free weight, with the model under it.
    private var machineRow: some View {
        let machine = entry.isLive ? entry.machine.flatMap { $0.isLive ? $0 : nil } : nil
        return EquipmentPill(entry: entry, machine: machine) { if setTyping.flush() { showMachinePicker() } }
            .accessibilityIdentifier("entryEquipment")
    }

    /// In bar mode the field takes the plates on **one** end, so the header has
    /// to say so — a column labelled WEIGHT that means half the plates and none
    /// of the bar is how a 135 lb set gets logged as 45.
    private var weightHeader: String {
        if readsPerSide { return "PER SIDE" }
        return loadType == .assisted ? "ASSIST" : "WEIGHT"
    }

    /// The number a marker-less row shows. Only warmups sit outside the
    /// count — failure and drop rows are numbered work like any other, they
    /// just display their letter instead of the number (D26).
    private func workingIndex(of set: SetRecord) -> Int {
        var index = 0
        for s in orderedSets {
            if s.type != .warmup { index += 1 }
            if s === set { break }
        }
        return index
    }

    // MARK: Actions

    private func addSet() {
        do {
            let set = try session.addSet(to: entry)
            if let workoutID = entry.workout?.id { runtime?.cardFolds.noteAdded(set, in: workoutID) }
        } catch {
            setTyping.saveFailed = true
        }
    }

    private func deleteSet(_ set: SetRecord) {
        // The other rows' typing is saved first: the drafts after this one move up a place (`WorkoutSession.deleteSet`).
        guard setTyping.flush(deleting: set) else { return }
        do {
            let folds = runtime?.cardFolds
            let workoutID = entry.workout?.id
            try session.deleteSet(
                set, history: PerformanceHistory(
                    context: modelContext, finishedEntries: try? finishedHistory?.finishedEntries(in: modelContext)),
                keepsBar: { set in workoutID.map { folds?.choseBar(set, in: $0) ?? false } ?? false })
            setTyping.remove(set)
        } catch {
            setTyping.saveFailed = true
        }
    }

    private func deleteEntry() {
        do {
            try session.deleteEntry(entry)
        } catch {
            assertionFailure("Failed to delete entry: \(error)")
        }
    }
}

/// The card's equipment row. D98: a machine with no catalog model that offers one exercise reads that exercise over its
/// Model ("Machine Shoulder Press" over "Nautilus") — the machine's own exercise, whichever exercise the entry is —
/// exactly as the machine lists do (`MachineRowText`, `ExerciseByID`). Its exercises come from a query of just this
/// machine's offered ids, so a rename shows at once and an id whose exercise is gone does not count
/// (codex-review-02 #1, #2). Otherwise the row is as before: the machine (or free weight) over its catalog model.
private struct EquipmentPill: View {
    var entry: ExerciseEntry
    var machine: MachineInstance?
    var action: () -> Void
    @Query private var offered: [Exercise]

    init(entry: ExerciseEntry, machine: MachineInstance?, action: @escaping () -> Void) {
        self.entry = entry
        self.machine = machine
        self.action = action
        // Only a model-less machine can read exercise-first; anything else queries nothing.
        let ids = machine.flatMap { $0.model == nil ? $0.offeredExerciseIDs(stationWide: []) : nil } ?? []
        _offered = Query(filter: #Predicate<Exercise> { ids.contains($0.id) })
    }

    var body: some View {
        let names = ExerciseByID.names(offered)
        let text = machine.map { MachineRowText.make(for: $0) { names[$0] } }
        if let text, text.exerciseFirst {
            EquipmentRow(title: text.title, subtitle: text.subtitle, symbol: LookIcon.machine, action: action)
        } else {
            EquipmentRow(
                title: entry.equipmentDisplayLabel,
                // D96: not repeated when the machine is named after its catalog model.
                subtitle: entry.machine?.model.flatMap { model in
                    ExerciseNames.comparable(model.displayName) == ExerciseNames.comparable(entry.equipmentDisplayLabel)
                        ? nil : model.displayName
                },
                symbol: entry.machine != nil ? LookIcon.machine : "dumbbell",
                action: action)
        }
    }
}
