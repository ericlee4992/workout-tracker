import SwiftData
import SwiftUI

/// One set in the live workout (Floodlight redesign, the Paper-structure live look): the round
/// set marker (a menu of set types), last time's value with a New best / First time mark, the
/// weight and reps fields in pencil→ink boxes (dashed while a draft, inked once logged), and the
/// round check that stamps the set done.
///
/// The behaviour is the pre-redesign row's, unchanged: keystrokes live here and reach the store
/// only on commit (end-editing or completion — SPEC's durability boundary); the check is live
/// only once the row says something true (A1); prefill comes only from the same history the
/// PREVIOUS column shows (D1/D11); swipe left (or the row's menu) deletes; bar mode takes the
/// plates on ONE end (D39/D40).
struct LiveSetRow: View {
    @Environment(\.modelContext) private var modelContext
    /// The live screen's shared finished history (P1); nil elsewhere, where the row reads it itself.
    @Environment(\.finishedHistory) private var finishedHistory
    @Environment(\.look) private var look
    /// The workout's runtime, which remembers the drafts the user edited across a rebuilt row (live-workout 05,
    /// codex-review-05 #1). Optional: previews and hosted tests draw rows without one. Read only in actions, never
    /// in `body`, so a fold does not redraw every row.
    @Environment(WorkoutHeartRateCoordinator.self) private var runtime: WorkoutHeartRateCoordinator?
    @Environment(\.setTyping) private var setTyping
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    var set: SetRecord
    /// The column's title says PER SIDE (it describes the sets still to be logged).
    var isUnderPerSide = false
    /// The working-set number the marker shows (ignored for W / F / D).
    var index: Int
    /// The entry's load type — decides which fields this row must carry before it may be logged (A1).
    var loadType: LoadType
    /// The next set to do in the whole workout.
    var isNextUp: Bool
    /// A rest is running (the next set's check waits, the rest slab leads).
    var isResting: Bool
    var badge: SetBadge?
    /// Called after either completion direction so the rest timer can start, replace, or cancel.
    var onCompletionChanged: (Bool) -> Void
    var onDelete: () -> Void

    @State private var weightBox: SetBoxText
    @State private var repsBox: SetBoxText
    @State private var previous: PreviousSetValue?
    /// Where the grey numbers come from, for VoiceOver.
    @State private var sources: [SetBox: SetNumberSource]
    /// What last time's values were last read for (`prefillTaskID`); nil in a new row.
    @State private var loadedFor: String?
    /// Swipe-to-delete: how far the row is pulled left (≤ 0) and whether it has settled open.
    /// Only an open row's button is tappable, so a half-swipe can never delete anything.
    @State private var swipeOffset: CGFloat = 0
    @State private var isSwipeOpen = false
    /// Increments on completion: drives the stamp, the ripple and the unboxing.
    @State private var stamp = 0
    @FocusState private var focusedField: Field?
    @ScaledMetric(relativeTo: .body) private var gridScale: CGFloat = 1

    private static let swipeDeleteWidth: CGFloat = 88
    private enum Field { case weight, reps }

    private var session: WorkoutSession { WorkoutSession(context: modelContext) }
    private var metrics: SetGridMetrics { .make(look, scale: gridScale) }

    init(set: SetRecord, index: Int, loadType: LoadType, isNextUp: Bool, isResting: Bool, badge: SetBadge?,
         isUnderPerSide: Bool = false,
         onCompletionChanged: @escaping (Bool) -> Void, onDelete: @escaping () -> Void) {
        self.set = set
        self.index = index
        self.loadType = loadType
        self.isNextUp = isNextUp
        self.isResting = isResting
        self.badge = badge
        self.isUnderPerSide = isUnderPerSide
        self.onCompletionChanged = onCompletionChanged
        self.onDelete = onDelete
        let suggested = set.suggestions
        _sources = State(initialValue: suggested)
        _weightBox = State(initialValue: Self.box(.weight, of: set, isSuggested: suggested[.weight] != nil))
        _repsBox = State(initialValue: Self.box(.reps, of: set, isSuggested: suggested[.reps] != nil))
    }

    private var isCompleted: Bool { !self.set.isDeleted && self.set.completedAt != nil }
    private var barWeight: Double? { self.set.isDeleted ? nil : self.set.barWeightValue }
    /// What the weight box's number means: the total, or the plates on one side of a bar or a plate-loaded machine.
    private var reading: WeightReading { self.set.weightReading }
    private var unit: WeightUnit { self.set.isDeleted ? .kg : self.set.weightUnit }

    /// The two facts that define what the weight field means. Watching only the numeric bar value
    /// misses 15 lb → 15 kg, even though that unit change must invalidate the old plate input.
    private struct BarInputContext: Equatable {
        var reading: WeightReading
        var unit: WeightUnit
    }

    private var barInputContext: BarInputContext { BarInputContext(reading: reading, unit: unit) }

    /// What the weight field shows: the plates on one end of a bar or a plate-loaded machine, the total otherwise.
    /// Through `WeightMath.displayNumber` (2 decimals): halving an odd total puts a second decimal
    /// there (47.5 → 23.75 a side). It can still be rounded, so only typed text is ever saved.
    static func weightFieldText(for set: SetRecord) -> String {
        guard let total = set.weightValue, let entered = set.weightReading.entered(from: total) else { return "" }
        return WeightMath.displayNumber(entered)
    }

    static func repsFieldText(for set: SetRecord) -> String { set.reps.map(String.init) ?? "" }

    /// One box as the store has it.
    static func box(_ box: SetBox, of set: SetRecord, isSuggested: Bool) -> SetBoxText {
        let stored = box == .weight ? weightFieldText(for: set) : repsFieldText(for: set)
        return isSuggested && !stored.isEmpty ? SetBoxText(suggesting: stored) : SetBoxText(showing: stored)
    }

    /// Reads the boxes off the store, grey where the value is a suggestion. A box being typed in is left alone unless
    /// `includingTyped` (its text was just saved, or no longer means anything).
    private func showStoredValues(_ boxes: Set<SetBox> = [.weight, .reps], includingTyped: Bool = false) {
        guard !set.isDeleted else { return }
        let suggested = set.suggestions
        sources = suggested
        if boxes.contains(.weight), includingTyped || !weightBox.isTyped {
            weightBox = Self.box(.weight, of: set, isSuggested: suggested[.weight] != nil)
        }
        if boxes.contains(.reps), includingTyped || !repsBox.isTyped {
            repsBox = Self.box(.reps, of: set, isSuggested: suggested[.reps] != nil)
        }
    }

    /// Only the keyboard writes through these; what the row itself shows goes through `showStoredValues`.
    private var weightText: Binding<String> {
        Binding(get: { weightBox.text }, set: { weightBox.type($0) })
    }
    private var repsText: Binding<String> {
        Binding(get: { repsBox.text }, set: { repsBox.type($0) })
    }

    var body: some View {
        ZStack(alignment: .trailing) {
            if swipeOffset < 0 { swipeDeleteButton }
            rowContent
                // Opaque while swiped, so the delete tile stays hidden until the swipe pulls it out.
                .background(swipeOffset < 0 ? look.surface : Color.clear)
                .offset(x: swipeOffset)
                .gesture(swipeToDelete)
        }
        // Field commit on end-editing (SPEC durability boundary).
        .onChange(of: focusedField) { _, _ in focusMoved() }
        .onDisappear { setTyping?.remove(set) }
        // Picking or clearing a bar, or one side ↔ total, changes what the weight MEANS, so the text is
        // re-read, and can empty suggested reps.
        .onChange(of: barInputContext) { _, _ in
            showStoredValues([.weight], includingTyped: true)
            showStoredValues([.reps])
        }
        // Preset/equipment changes select a different history context. The session clears
        // untouched inherited values in the model; mirror that before stale values can be logged.
        .onChange(of: prefillTaskID) { _, _ in showStoredValues() }
        .task(id: prefillTaskID) { loadPreviousAndPrefill() }
        .onChange(of: isCompleted) { _, done in
            if done { stamp += 1 }
            // Also Done on the Lock Screen: a logged set's numbers are ink.
            showStoredValues()
        }
        .sensoryFeedback(.setComplete, trigger: isCompleted) { _, completed in completed }
        .sensoryFeedback(.success, trigger: badge) { old, new in old == nil && new == .newBest }
        // B3: decimalPad/numberPad have no return key. Only the focused row contributes a bar.
        .toolbar {
            if focusedField != nil {
                ToolbarItemGroup(placement: .keyboard) {
                    // The unit switch lives here, not in the box: inside it, its 44 pt target
                    // took taps meant for the field (live-workout-fixes 01).
                    if focusedField == .weight { keyboardUnitPicker }
                    Spacer()
                    Button("Done") { focusedField = nil }
                        .accessibilityIdentifier("keyboardDone")
                }
            }
        }
        .contextMenu {
            Button("Delete Set", systemImage: "trash", role: .destructive) { onDelete() }
        }
    }

    // MARK: Layout

    @ViewBuilder private var rowContent: some View {
        if dynamicTypeSize.isAccessibilitySize { twoLine } else { oneLine }
    }

    private var oneLine: some View {
        let m = metrics
        return HStack(spacing: m.spacing) {
            marker(side: m.markerSide).frame(width: m.marker)
            previousColumn.frame(maxWidth: .infinity, alignment: .leading)
            weightInput.frame(width: m.weight)
            repsInput.frame(width: m.reps)
            checkButton
        }
        .frame(minHeight: 48)
        .padding(.vertical, 2)
    }

    /// AX sizes: marker, previous and the check on one line; the two fields under it.
    private var twoLine: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                marker(side: nil)
                previousColumn
                Spacer(minLength: 4)
                checkButton
            }
            HStack(alignment: .top, spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    columnLabel(weightTitle)
                    weightInput
                }
                VStack(alignment: .leading, spacing: 2) {
                    columnLabel("REPS")
                    repsInput
                }
                .frame(maxWidth: 120)
            }
        }
        .padding(.vertical, 6)
    }

    private var weightTitle: String {
        if reading.takesPlates { return "PER SIDE" }
        return loadType == .assisted ? "ASSIST" : "WEIGHT"
    }

    private func columnLabel(_ text: String) -> some View {
        Text(text).font(look.font.columnHeader).tracking(look.columnTracking).foregroundStyle(look.textSecondary)
    }

    // MARK: Marker → set type

    /// E5: the marker is a menu of named set types (W / # / F / D keep their footprint).
    private func marker(side: CGFloat?) -> some View {
        Menu {
            ForEach(SetType.allCases, id: \.self) { type in
                Button { apply(type) } label: {
                    if !set.isDeleted, set.type == type {
                        Label(type.displayName, systemImage: "checkmark")
                    } else {
                        Text(type.displayName)
                    }
                }
            }
        } label: {
            SetMarker(kind: set.isDeleted ? .working : set.type, number: index, done: isCompleted,
                      isNextUp: isNextUp, side: side)
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
        }
        .accessibilityIdentifier("setRow.setType")
        .accessibilityLabel("Set type: \(set.isDeleted ? "" : set.type.displayName.lowercased())")
    }

    // MARK: Previous

    private var previousColumn: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(previousText)
                .font(.system(.subheadline))
                .monospacedDigit()
                .foregroundStyle(look.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
                // At the accessibility sizes the line is its own: beside a New best mark it was cut to the mark's width.
                .fixedSize(horizontal: dynamicTypeSize.isAccessibilitySize, vertical: false)
                // Spoken in full, unit included ("60 lb × 10"): the short form leans on the row.
                .accessibilityLabel((reading == .perSide ? previous?.spokenPerSideLabel : previous?.displayLabel) ?? "No previous set")
                .accessibilityIdentifier("setRow.previous")
            if let badge {
                NewBestBadge(kind: badge)
                    .transition(reduceMotion ? .opacity : .scale(scale: 1.5).combined(with: .opacity))
                    .accessibilityIdentifier("setRow.badge")
            }
        }
        .animation(reduceMotion ? nil : .spring(response: 0.35, dampingFraction: 0.6), value: badge)
    }

    /// Last time's set: "105 × 8" when it matches this row's unit, "105 lb × 8" when not; the
    /// full label otherwise (bar breakdowns, reps only), "—" with no history.
    private var previousText: String {
        guard let previous else { return "—" }
        if reading == .perSide { return previous.perSideLabel(in: unit) }
        if previous.weightUnit == unit, previous.barWeight == nil, let weight = previous.weightValue, loadType.takesWeight {
            return "\(WeightMath.displayNumber(weight)) × \(previous.reps)"
        }
        return previous.displayLabel
    }

    // MARK: Fields

    /// Pencil → ink: a completed set's values stand inked (the box dissolves); a value the user
    /// typed sits in a soft-ruled box; a suggestion (grey) or an empty box is dashed.
    private func fieldStyle(_ box: SetBoxText) -> SetFieldBackground.Style {
        if isCompleted { return .done }
        if !box.text.isEmpty { return .typed }
        return box.suggestion == nil ? .empty : .draft
    }

    /// The box's grey: the suggested number, or the dash of an empty box.
    private func prompt(_ box: SetBoxText) -> Text {
        guard let suggestion = box.suggestion else { return Text("–").foregroundStyle(look.textTertiary.opacity(0.6)) }
        return Text(suggestion).foregroundStyle(contrast == .increased ? look.textTertiary : look.suggestion)
    }

    /// VoiceOver: a grey number is spoken as what it is. UI tests tell a suggestion from typed text by it.
    private func fieldLabel(_ name: String, _ kind: SetBox, _ box: SetBoxText) -> String {
        guard box.suggestion != nil else { return name }
        return "\(name), \((sources[kind] ?? .other).spoken)"
    }

    /// Said outright: the system reads a grey prompt as the box's value only some of the time.
    private func spokenValue(_ box: SetBoxText) -> String { box.text.isEmpty ? box.suggestion ?? "" : box.text }

    private var weightInput: some View {
        VStack(spacing: 2) {
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                // Sized to its number so the unit sits beside it ("110 lb"); the whole box focuses it.
                TextField("–", text: weightText, prompt: prompt(weightBox))
                    .keyboardType(.decimalPad)
                    .focused($focusedField, equals: .weight)
                    .multilineTextAlignment(.center)
                    .fixedSize()
                    .font(look.font.fieldNumber)
                    .foregroundStyle(look.textPrimary)
                    .tint(look.actionText)
                    .accessibilityLabel(fieldLabel(reading.takesPlates ? "Plates per side" : "Weight", .weight, weightBox))
                    .accessibilityValue(spokenValue(weightBox))
                    .accessibilityIdentifier("setRow.weight")
                    // VoiceOver reaches the switch without the keyboard bar; in bar mode the
                    // unit follows the bar (D40), so there is no action to offer.
                    .accessibilityActions {
                        if barWeight == nil {
                            Button("Switch to \(unit.toggled.label)") { toggleUnit() }
                        }
                    }
                // A label, not a control: every tap in the box focuses the field. The switch
                // is in the keyboard bar while this field is edited.
                Text(unit.label)
                    .font(.system(.caption, weight: .semibold))
                    .foregroundStyle(look.unit(unit))
                    .accessibilityIdentifier("setRow.unit")
            }
            .frame(maxWidth: .infinity, minHeight: 44)
            .background { SetFieldBackground(style: fieldStyle(weightBox), stamp: stamp).padding(.vertical, 2) }
            .contentShape(Rectangle())
            .onTapGesture { focusedField = .weight }
            if let totalCaption {
                Text(totalCaption)
                    .font(.system(.caption2, weight: .semibold))
                    .monospacedDigit()
                    .foregroundStyle(look.textSecondary)
                    .lineLimit(1)
                    .fixedSize()
                    .accessibilityIdentifier("setRow.total")
            }
        }
    }

    private var repsInput: some View {
        TextField("–", text: repsText, prompt: prompt(repsBox))
            .keyboardType(.numberPad)
            .focused($focusedField, equals: .reps)
            .multilineTextAlignment(.center)
            .font(look.font.fieldNumber)
            .foregroundStyle(look.textPrimary)
            .tint(look.actionText)
            .frame(maxWidth: .infinity, minHeight: 44)
            .background { SetFieldBackground(style: fieldStyle(repsBox), stamp: stamp).padding(.vertical, 2) }
            .accessibilityLabel(fieldLabel("Reps", .reps, repsBox))
            .accessibilityValue(spokenValue(repsBox))
            .accessibilityIdentifier("setRow.reps")
    }

    /// The focused weight field's unit, in the keyboard bar. Choosing the other unit is the old
    /// toggle — the number is re-read in that unit, never converted (D9/D25); a bar fixes it (D40).
    private var keyboardUnitPicker: some View {
        Picker("Unit", selection: Binding(
            get: { unit },
            set: { if $0 != unit { toggleUnit() } }
        )) {
            ForEach(WeightUnit.allCases.reversed()) { Text($0.label).tag($0) }
        }
        .pickerStyle(.segmented)
        .fixedSize()
        .disabled(barWeight != nil)
        .accessibilityIdentifier("keyboardUnit")
        .accessibilityHint(barWeight == nil ? "" : "The unit follows the bar. Change the bar to log in the other unit.")
    }

    /// Plates on one side: the running total before logging ("= 135 lb"); before there is a number, the bar alone, or that it
    /// counts twice. A set that takes the total says so where the column's title says PER SIDE (logged before the switch).
    private var totalCaption: String? {
        guard reading.takesPlates else {
            return isUnderPerSide && !dynamicTypeSize.isAccessibilitySize ? "total" : nil
        }
        let stored = weightBox.isTyped ? nil : WorkoutSession.platesPerSide(of: set)
        guard let perSide = stored ?? WorkoutSession.weightValue(from: weightBox.text) else {
            return barWeight.map { "\(WeightMath.displayNumber($0)) \(unit.rawValue) bar" } ?? "× 2"
        }
        let total = BarbellMath.totalLabel(barWeight: barWeight ?? 0, platesPerSide: perSide, unit: unit)
        // Logged by one side, under a column that says WEIGHT since the switch.
        return reading == .perSide && !isUnderPerSide && !dynamicTypeSize.isAccessibilitySize ? "per side \(total)" : total
    }

    // MARK: Check

    /// A1: live only once the row says something true — judged on what was typed, since the
    /// fields commit on end-editing and the tap itself is the commit, and on the stored value where
    /// nothing was. A completed row stays tappable so it can always be un-completed.
    private var canComplete: Bool {
        isCompleted || WorkoutSession.isLoggable(
            set, typedWeight: weightBox.typed, typedReps: repsBox.typed, loadType: loadType)
    }

    private var checkButton: some View {
        Button { toggleCompletion() } label: {
            SetCheck(done: isCompleted, warmup: !set.isDeleted && set.type == .warmup,
                     isNextUp: isNextUp && canComplete, isResting: isResting, stamp: stamp)
                .opacity(canComplete ? 1 : 0.45)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!canComplete)
        .accessibilityIdentifier("setRow.complete")
        .accessibilityLabel("Complete set")
        .accessibilityValue(isCompleted ? "Completed" : "Not completed")
        .accessibilityHint(canComplete ? "" : incompleteHint)
    }

    private var incompleteHint: String {
        loadType == .bodyweight
            ? "Enter reps to log this set"
            : "Enter \(loadType == .assisted ? "assistance" : "weight") and reps to log this set"
    }

    // MARK: Swipe to delete

    private var swipeToDelete: some Gesture {
        DragGesture(minimumDistance: 14)
            .onChanged { value in
                // Vertical drags belong to the scroll view.
                guard abs(value.translation.width) > abs(value.translation.height) else { return }
                swipeOffset = settledOffset(after: value.translation.width)
            }
            .onEnded { value in
                setSwipeOpen(settledOffset(after: value.translation.width) < -Self.swipeDeleteWidth / 2)
            }
    }

    private func settledOffset(after translation: CGFloat) -> CGFloat {
        let base: CGFloat = isSwipeOpen ? -Self.swipeDeleteWidth : 0
        return min(0, max(-Self.swipeDeleteWidth, base + translation))
    }

    private func setSwipeOpen(_ open: Bool) {
        isSwipeOpen = open
        withAnimation(reduceMotion ? nil : .snappy) { swipeOffset = open ? -Self.swipeDeleteWidth : 0 }
    }

    /// The delete tile: the destructive double rule with a solid trash disc.
    private var swipeDeleteButton: some View {
        Button(role: .destructive) {
            setSwipeOpen(false)
            onDelete()
        } label: {
            let shape = RoundedRectangle(cornerRadius: look.radius.row, style: .continuous)
            Image(systemName: "trash").font(.system(.footnote, weight: .bold))
                .foregroundStyle(look.surface)
                .frame(width: 30, height: 30)
                .background(look.destructive, in: Circle())
                .frame(width: Self.swipeDeleteWidth - 10, height: 44)
                .background(look.surface, in: shape)
                .overlay { shape.strokeBorder(look.destructive, lineWidth: 2) }
        }
        .buttonStyle(.plain)
        .allowsHitTesting(isSwipeOpen)
        .accessibilityIdentifier("setRow.swipeDelete")
        .accessibilityLabel("Delete set")
    }

    // MARK: Commits

    /// Saves what was typed in either box, whatever the weight box currently means: `commitPerSide` computes the total from
    /// the row's bar, and falls through to the total without one. A field only looked at — tapped, then Done — saves
    /// nothing: it would make last time's number a typed one, which a change of machine then keeps (codex-review-02b #2),
    /// and store the rounded figure.
    /// Returns false when a save failed; that box keeps its text, and the card tells the user (`SetTyping`).
    private func saveTyped() -> Bool {
        guard set.isLive else { return true }
        let weight = weightBox.save({ try session.commitPerSide($0, for: set) }, thenShow: { Self.weightFieldText(for: set) })
        let reps = repsBox.save({ try session.commitReps($0, for: set) }, thenShow: { Self.repsFieldText(for: set) })
        return weight && reps
    }

    private func focusMoved() {
        let isSaved = saveTyped()
        setTyping?.update(set, isTyping: focusedField != nil, isSaved: isSaved, save: saveTyped)
    }

    private func toggleUnit() {
        guard !set.isDeleted else { return }
        do {
            // What is being typed is saved in the new unit; an untouched weight keeps its exact number.
            try session.toggleUnit(of: set, typed: weightBox.typed)
            showStoredValues([.weight], includingTyped: true)
        } catch { reportFailure() }
    }

    private func apply(_ type: SetType) {
        // What is still being typed, in any row of the card, is saved first: it must not be taken for last time's.
        guard !set.isDeleted, setTyping?.flush() ?? true else { return }
        do {
            try session.setType(type, of: set, history: history, keepsBar: keepsBar)
        } catch { setTyping?.saveFailed = true }
    }

    private func toggleCompletion() {
        guard !set.isDeleted, canComplete else { return }
        // Open again, the set can change how the card's other boxes are read (`PlateLoading`): what is being typed there is saved as
        // what it meant when it was typed.
        if isCompleted, !(setTyping?.flush() ?? true) { return }
        switch Self.toggleCompletion(of: set, typedWeight: weightBox.typed, typedReps: repsBox.typed, session: session) {
        case .changed(let completed):
            showStoredValues(includingTyped: true)
            if completed { focusedField = nil }
            onCompletionChanged(completed)
        case .unchanged:
            // A1: the button is disabled until the row is loggable, so this is unreachable.
            break
        case .failed:
            reportFailure()
        }
    }

    /// The save that failed kept nothing; a number typed whose own save failed is still in its box, and waits there as after any
    /// failed save. (A number saved just before a check that failed stays saved.)
    private func reportFailure() {
        setTyping?.update(set, isTyping: focusedField != nil, isSaved: false, save: saveTyped)
    }

    enum CompletionOutcome {
        /// The set is now completed (true) or un-completed (false), and that is saved.
        case changed(Bool)
        case unchanged
        case failed(any Error)
    }

    /// The check's work: commit what was typed (completion is a commit boundary; nil is an untouched box, whose stored
    /// value stands), then toggle. Reports a change only when it happened AND was saved (codex-review-05 #3): the toggle stamps the set before its save,
    /// so after a failed save the stamp was still there, the caller was told "completed", and the rest and the
    /// auto-fold ran for a set that was never logged. A failure is rolled back whole, as the Lock Screen's Done
    /// does it — and like it, edits already pending in the context are saved FIRST (codex-review-05b #1): they are
    /// the user's, and a rollback after a failed field save would have taken them too. If that first save fails,
    /// nothing is rolled back: they stay pending for a retry.
    static func toggleCompletion(of set: SetRecord, typedWeight: String?, typedReps: String?,
                                 session: WorkoutSession) -> CompletionOutcome {
        let wasCompleted = set.completedAt != nil
        // Judged before anything is saved: a refused check must not have cleared the weight it refused.
        guard wasCompleted || WorkoutSession.isLoggable(
            set, typedWeight: typedWeight, typedReps: typedReps, loadType: WorkoutSession.loadType(of: set))
        else { return .unchanged }
        if session.context.hasChanges {
            do { try session.persist(session.context) }
            catch { return .failed(error) }
        }
        do {
            if let typedWeight { try session.commitPerSide(typedWeight, for: set) }
            if let typedReps { try session.commitReps(typedReps, for: set) }
            try session.toggleCompletion(of: set)
        } catch WorkoutSessionError.setNotLoggable {
            return .unchanged
        } catch {
            session.context.rollback()
            return .failed(error)
        }
        let completed = set.completedAt != nil
        return completed == wasCompleted ? .unchanged : .changed(completed)
    }

    private var history: PerformanceHistory {
        PerformanceHistory(context: modelContext, finishedEntries: try? finishedHistory?.finishedEntries(in: modelContext))
    }

    /// Whether the user picked the draft's bar (`CardFolds.choseBar`).
    private func keepsBar(_ set: SetRecord) -> Bool {
        set.entry?.workout.map { runtime?.cardFolds.choseBar(set, in: $0.id) ?? false } ?? false
    }

    /// Snapshot-keyed ticket-11 query. PREVIOUS always shows the selected historical row;
    /// values are applied only while this draft remains untouched, so a delayed refresh can
    /// never clobber typing.
    private func loadPreviousAndPrefill() {
        guard !set.isDeleted else { return }
        // Also when the row only scrolled away and back: the same set, type and equipment as last read.
        let isRebuilt = loadedFor == nil || loadedFor == prefillTaskID
        let history = history
        let candidate: PreviousSetValue?
        do { candidate = try history.reference(for: set) } catch {
            return assertionFailure("Failed to load previous performance: \(error)")
        }
        previous = candidate
        do {
            if let entry = set.entry { try history.settleWeightEntry(of: entry) }
            // Typed and not saved yet; what was saved, the set itself knows (`SetRecord.isTouched`).
            let isDirty = weightBox.isTyped || repsBox.isTyped
            // PREVIOUS stays beside a completed set; `applyPrefill` never touches one.
            if let candidate {
                try history.applyPrefill(candidate, to: set, isDirty: isDirty, isRebuilt: isRebuilt, keepsBar: keepsBar(set))
            } else {
                try history.clearObsoletePrefill(of: set, isDirty: isDirty)
            }
            loadedFor = prefillTaskID
        } catch {
            // Not filled or cleared: the set holds what it held, and is read again when the row next appears.
            setTyping?.saveFailed = true
        }
        // Filled, or emptied because the picked bar cannot carry it: the boxes show what the set holds, and which of it
        // is last time's.
        // Read the field back off the row: the prefill carries the bar too, so in bar mode
        // the field must show the plates it implies, not last session's total.
        showStoredValues()
    }

    /// Changing equipment, preset, set type, or the place among the sets of that type (an earlier set retyped or deleted,
    /// codex-review-02b #3) selects a new candidate.
    private var prefillTaskID: String {
        let entry = set.entry
        return [
            set.id.uuidString,
            entry.flatMap { PerformanceHistory.place(of: set, in: $0) }.map(String.init) ?? "-",
            set.type.rawValue,
            entry?.machine?.id.uuidString ?? "no-machine",
            entry?.freeWeightTag?.rawValue ?? "no-tag",
            entry?.preset?.id.uuidString ?? "no-preset",
            // The machine's category, edited during the workout (gym logging 03).
            entry.map(WorkoutSession.offersPerSide) == true ? "plates" : "-",
        ].joined(separator: "|")
    }
}

extension EnvironmentValues {
    /// The live workout's `FinishedHistoryCache`, so each set row's PREVIOUS does not read every entry ever
    /// logged (performance P1).
    @Entry var finishedHistory: FinishedHistoryCache?
}
