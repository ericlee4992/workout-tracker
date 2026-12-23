import SwiftData
import SwiftUI

// Pieces of the live workout screen (Floodlight redesign; the prototype's Screens/Live). The
// kept skeleton (ticket 16): gym · clock with seconds · N/M sets on one line, then the vitals,
// the exercise cards, the add block, and the rest slab at the thumb.

// MARK: - Header line

/// Gym · clock with seconds · N/M sets ring on ONE line. Past an hour the clock steps down a
/// size, then the word "sets" goes, before anything wraps. AX sizes: two lines (gym, then clock
/// and ring). The ring's fraction equals the count (ticket 18).
struct LiveHeaderLine: View {
    var gym: String
    var startedAt: Date
    /// The workout's time at a date (`Workout.trainingSeconds`): a cardio-only workout's stops
    /// while its cardio is paused (ticket 17).
    var elapsedAt: (Date) -> TimeInterval
    var done: Int
    var total: Int
    var showsSets: Bool
    /// Off on the cardio screen of a cardio-only workout, whose ring shows the same time.
    var showsClock = true
    @Environment(\.look) private var look
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        TimelineView(.periodic(from: startedAt, by: 1)) { timeline in
            let elapsed = max(0, Int(elapsedAt(timeline.date)))
            if typeSize.isAccessibilitySize {
                twoLines(elapsed)
            } else {
                ViewThatFits(in: .horizontal) {
                    line(elapsed, clockFont: look.font.timer, word: true)
                    line(elapsed, clockFont: look.font.statNumber, word: true)
                    line(elapsed, clockFont: look.font.statNumber, word: false)
                    twoLines(elapsed)
                }
            }
        }
    }

    private func line(_ elapsed: Int, clockFont: Font, word: Bool) -> some View {
        HStack(spacing: 8) {
            LiveGymTag(name: gym).fixedSize()
            if showsClock { clock(elapsed, font: clockFont).fixedSize() }
            Spacer(minLength: 4)
            if showsSets { sets(word: word).fixedSize() }
        }
    }

    private func twoLines(_ elapsed: Int) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            LiveGymTag(name: gym)
            HStack {
                if showsClock { clock(elapsed, font: look.font.timer) }
                Spacer(minLength: 8)
                if showsSets { sets(word: true) }
            }
        }
    }

    private func clock(_ elapsed: Int, font: Font) -> some View {
        Text(LookFormat.elapsed(elapsed))
            .font(font)
            .foregroundStyle(look.textPrimary)
            .contentTransition(.numericText(countsDown: false))
            .lineLimit(1)
            .accessibilityLabel("Elapsed \(LookFormat.spokenElapsed(elapsed))")
            .accessibilityIdentifier("workoutClock")
    }

    private func sets(word: Bool) -> some View {
        HStack(spacing: 7) {
            SetsRing(done: done, total: total)
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text("\(done)/\(total)")
                    .font(Font.system(.headline, weight: .semibold).monospacedDigit())
                    .foregroundStyle(look.textPrimary)
                    .contentTransition(.numericText(value: Double(done)))
                    .celebrate(done)
                if word { Text("sets").font(look.font.subhead).foregroundStyle(look.textSecondary) }
            }
            .lineLimit(1)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(done) completed sets, \(total) total")
    }
}

/// The gym as a label (it opens nothing): pin · name in a soft-ruled capsule.
struct LiveGymTag: View {
    var name: String
    @Environment(\.look) private var look
    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric(relativeTo: .subheadline) private var height: CGFloat = 36

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: look.gymSymbol)
                .font(.system(.footnote, weight: .semibold))
                .foregroundStyle(look.id.isPaperClub ? look.textPrimary : look.textSecondary)
            Text(name)
                .font(.system(.subheadline, weight: .semibold))
                .foregroundStyle(look.textPrimary)
                .lineLimit(typeSize.isAccessibilitySize ? 2 : 1)
        }
        .padding(.horizontal, 11)
        .frame(minHeight: height)
        .background(look.id.isPaperClub ? look.surface : look.chipFill, in: Capsule())
        .overlay { Capsule().strokeBorder(look.hairline, lineWidth: look.id.isPaperClub ? 1.5 : 1) }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Gym, \(name)")
    }
}

// MARK: - Vitals

/// Heart rate · Active calories · Total volume in one strip (D41). Missing facts are absent,
/// never 0. Under it, one quiet line keeps what the old heart-rate bar said: the SOURCE of the
/// number (always named — an unattributed number invites trust the user cannot check), how
/// stale it is, and the way into zone setup (a gate that hides zones ships its own way in, D45).
/// Permission and device states render as their message instead of the heart cell.
struct LiveVitalsStrip: View {
    var monitor: HeartRateMonitor?
    /// Whether this workout records sensor activity at all (no heart cell otherwise).
    var recordsHeartRate: Bool
    /// Weighted volume so far, in `unit`.
    var volume: Double
    var unit: WeightUnit
    var editMaxHeartRate: () -> Void

    @Environment(\.look) private var look
    @Environment(\.dynamicTypeSize) private var typeSize

    private var liveMonitor: HeartRateMonitor? {
        guard recordsHeartRate, let monitor else { return nil }
        switch monitor.state {
        case .waitingForSensor, .live: return monitor
        default: return nil
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Group {
                if typeSize.isAccessibilitySize { rows } else { strip }
            }
            .fixedSize(horizontal: false, vertical: true)
            .lookSurface(.stat, radius: 16)
            if let liveMonitor { sourceLine(liveMonitor) }
            if recordsHeartRate, let monitor, let text = message(monitor) {
                Label(text.0, systemImage: text.1)
                    .font(look.font.caption)
                    .foregroundStyle(look.textSecondary)
                    .accessibilityIdentifier("hrMessage")
            }
        }
    }

    // MARK: Layouts

    private var strip: some View {
        HStack(spacing: 0) {
            if let liveMonitor {
                Button(action: editMaxHeartRate) { heartCell(liveMonitor) }
                    .buttonStyle(.plain)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityHint("Edits zones")
                LookDivider(vertical: true)
                if let calories = liveMonitor.activeEnergyKilocalories {
                    caloriesCell(calories)
                    LookDivider(vertical: true)
                }
            }
            volumeCell
        }
    }

    /// AX: heart rate on its own row, then calories and volume side by side when they fit (so the
    /// header and vitals stay near a third of the screen), else stacked.
    private var rows: some View {
        VStack(spacing: 0) {
            if let liveMonitor {
                Button(action: editMaxHeartRate) { heartCell(liveMonitor) }
                    .buttonStyle(.plain)
                    .accessibilityHint("Edits zones")
                LookDivider()
            }
            let calories = liveMonitor?.activeEnergyKilocalories
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 0) {
                    if let calories {
                        caloriesCell(calories).fixedSize()
                        LookDivider(vertical: true)
                    }
                    volumeCell.fixedSize()
                    Spacer(minLength: 0)
                }
                .fixedSize(horizontal: false, vertical: true)
                VStack(spacing: 0) {
                    if let calories {
                        caloriesCell(calories)
                        LookDivider()
                    }
                    volumeCell
                }
            }
        }
    }

    // MARK: Cells

    private func heartCell(_ monitor: HeartRateMonitor) -> some View {
        let stale = monitor.isStale
        return VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline, spacing: 3) {
                // Not beating when stale: a pulsing heart beside a number that stopped updating
                // is the app performing liveness it does not have.
                BeatingHeart(bpm: monitor.current?.bpm, isFresh: !stale && monitor.current != nil,
                             font: .system(.footnote, weight: .bold))
                if let current = monitor.current {
                    Text("\(current.bpm)").font(look.font.smallNumber)
                        .foregroundStyle(stale ? look.textTertiary : (look.id.isPaperClub ? look.textPrimary : look.heartRate))
                        .contentTransition(.numericText(value: Double(current.bpm)))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    Text("bpm").font(unitFont).foregroundStyle(look.textSecondary)
                } else {
                    Text("Looking for a sensor…").font(look.font.footnote).foregroundStyle(look.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("hrBpm")
            .accessibilityLabel(bpmSpoken(monitor))
            if let zone = stale ? nil : monitor.currentZone {
                HStack(spacing: 6) {
                    ZoneMeter(zone: zone)
                    Text(zone.label).font(labelFont).foregroundStyle(look.id.isPaperClub ? look.textPrimary : look.textSecondary)
                        .lineLimit(1)
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("hrZone")
                .accessibilityLabel("\(zone.label), \(zone.descriptionText)")
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func caloriesCell(_ calories: Double) -> some View {
        let value = Int(calories.rounded())
        return cell(value: Text("\(value)"), unit: "cal", label: "Active calories")
            .accessibilityElement(children: .ignore)
            .accessibilityIdentifier("hrCalories")
            .accessibilityLabel("\(value) active calories")
    }

    private var volumeCell: some View {
        cell(value: CountUpText(volume, countsFromZero: false) { LookFormat.grouped($0) }
                .celebrate(look.id.isPaperClub ? volume : 0),
             unit: unit.label, label: "Total volume")
            .accessibilityIdentifier("liveVolume")
    }

    private func cell<V: View>(value: V, unit: String, label: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                value.font(look.font.smallNumber).foregroundStyle(look.textPrimary).lineLimit(1).minimumScaleFactor(0.7)
                Text(unit).font(unitFont).foregroundStyle(look.textSecondary)
            }
            Text(label).font(labelFont).foregroundStyle(look.textSecondary).lineLimit(1).minimumScaleFactor(0.85)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    // MARK: Source line

    private func sourceLine(_ monitor: HeartRateMonitor) -> some View {
        HStack(spacing: 6) {
            Text(sourceLabel(monitor))
                .accessibilityIdentifier("hrSource")
            if monitor.isStale, let current = monitor.current {
                // The age, not just the word: it tells the user whether to wait or reseat an earbud.
                Text("· \(Int(current.age(asOf: .now)))s ago")
            }
            if monitor.maxHeartRate == nil {
                // No measured max and no date of birth: D45 shows no zone, and says so here —
                // the absent zone would otherwise look broken, and this is the way in.
                Button(action: editMaxHeartRate) { Text("· set up zones").underline() }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("hrZoneSetup")
            } else if monitor.maxHeartRate?.isEstimated == true, monitor.currentZone != nil {
                // The zone is from 220−age; the tap goes to the field that replaces the formula.
                Button(action: editMaxHeartRate) { Text("· edit zones").underline() }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("hrZoneEdit")
            }
        }
        .font(look.font.caption)
        .foregroundStyle(look.textSecondary)
        .padding(.horizontal, 4)
    }

    /// The source of the number actually on screen — read from `current`, not from the feed
    /// state, so the label can never name a different sensor than the reading (codex-review 3.3).
    private func sourceLabel(_ monitor: HeartRateMonitor) -> String {
        if let source = monitor.current?.source, !monitor.isStale { return source.label }
        if case .waitingForSensor = monitor.state {
            return monitor.current == nil ? "No sensor reporting" : "Not reporting"
        }
        return monitor.current?.source.label ?? ""
    }

    private func bpmSpoken(_ monitor: HeartRateMonitor) -> String {
        guard let current = monitor.current else { return "Looking for a sensor" }
        return monitor.isStale
            ? "\(current.bpm) beats per minute, \(Int(current.age(asOf: .now))) seconds ago"
            : "\(current.bpm) beats per minute"
    }

    private func message(_ monitor: HeartRateMonitor) -> (String, String)? {
        switch monitor.state {
        case .needsAuthorization: ("Heart rate needs permission in Health", "heart.text.square")
        case .denied: ("Heart rate is off. Turn it on in Settings › Health › Data Access.", "heart.slash")
        case .unavailable: ("This device can't measure heart rate", "heart.slash")
        default: nil
        }
    }

    private var unitFont: Font { .system(.footnote, weight: .medium) }
    private var labelFont: Font {
        look.id.isPaperClub ? .system(.caption, weight: .semibold) : .system(.footnote)
    }
}

// MARK: - Rest slab

/// A new best that just landed (L03): shown on the slab for `LiveFreshBest.window` seconds.
struct LiveFreshBest: Equatable {
    /// The celebration's length (the prototype's `celebrationWindow`). UI tests that change the
    /// set during the celebration hold it for 30 s (`-uiTestLongCelebration`), so the band can
    /// only disappear because it followed its set — never because it timed out mid-test.
    static let window: Duration = ProcessInfo.processInfo.arguments.contains("-uiTestLongCelebration")
        ? .seconds(30) : .seconds(4)

    var setID: UUID
    var entryID: UUID
    var exerciseName: String
    var value: SetValue
    /// The best it beat — history or an earlier set of this workout.
    var previous: SetValue?
    var loadType: LoadType
}

/// The thumb slab: the NEW BEST band docked on top while a best is fresh, over the pinned rest
/// (AX sizes with a rest: the band does not stack — for its seconds it takes the place of the
/// Rest/time text, `LiveBestCompact`, so the slab stays within about a fifth of the screen)
/// (draining ring with its hourglass, "Rest" over the time, what is next, +15s and Skip —
/// the live workout's inverse ink slab, `RestBar`). One unit: shared background and edge.
/// D46: the beep and notification are scheduled with the system; this only draws the countdown.
struct LiveRestSlab: View {
    var restEnd: Date?
    var restTotal: Double
    var next: String?
    var best: LiveFreshBest?
    var addFifteen: () -> Void
    var skip: () -> Void
    var expired: () -> Void
    var openBest: () -> Void

    private let tick = Timer.publish(every: 0.5, on: .main, in: .common).autoconnect()
    @State private var now = Date()
    @Environment(\.look) private var look
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let compact = typeSize.isAccessibilitySize && restEnd != nil
        VStack(spacing: 0) {
            if let best, !compact {
                LiveBestBand(best: best, action: openBest)
                    .transition(reduceMotion ? .opacity
                                : .asymmetric(insertion: .move(edge: .bottom).combined(with: .opacity), removal: .opacity))
                if restEnd != nil { LookDivider().padding(.horizontal, 14) }
            }
            if let restEnd {
                let remaining = max(0, Int(restEnd.timeIntervalSince(now).rounded(.up)))
                RestBar(remaining: remaining, total: max(1, Int(restTotal.rounded())), next: next,
                        onAdd15: addFifteen, onSkip: skip, drawsBackground: false,
                        axTimeReplacement: compact ? best.map { AnyView(LiveBestCompact(best: $0, action: openBest)) } : nil)
            }
        }
        .environment(\.lookOnSlab, look.id.isPaperClub)
        .clipShape(RoundedRectangle(cornerRadius: look.radius.bar, style: .continuous))
        .background { RestBar.slabBackground(look) }
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .animation(reduceMotion ? nil : .spring(response: 0.4, dampingFraction: 0.8), value: best?.setID)
        .sensoryFeedback(trigger: best?.setID) { _, new in new == nil ? nil : .success }
        .padding(.horizontal, look.space.margin)
        .padding(.bottom, 8)
        .onReceive(tick) { date in
            now = date
            if let restEnd, restEnd <= date { expired() }
        }
    }
}

extension LiveBestBand {
    /// "New best, Seated Chest Press, 115 lb × 8, up from 110 lb × 8".
    static func spokenLabel(_ best: LiveFreshBest) -> String {
        "New best, \(best.exerciseName), \(LookFormat.set(best.value, loadType: best.loadType))"
            + (best.previous.map { ", up from \(LookFormat.set($0, loadType: best.loadType))" } ?? "")
    }
}

/// L03's band: the look's New best mark, the exercise, today's set and — dimmed, with an up
/// arrow — the best it beat. Tapping opens previous performance. The mark lands with a slap and
/// the value is swiped in highlighter; Reduce Motion: it simply appears.
struct LiveBestBand: View {
    var best: LiveFreshBest
    var action: () -> Void

    @Environment(\.look) private var look
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var landed = 0

    var body: some View {
        let now = look.previousLabel(best.value, rowUnit: best.value.unit, loadType: best.loadType)
        let was = best.previous.map { look.previousLabel($0, rowUnit: best.value.unit, loadType: best.loadType) }
        let secondary = look.id.isPaperClub ? look.onSlabSecondary : look.textSecondary
        Button(action: action) {
            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 6) {
                    NewBestBadge(kind: .newBest)
                        .modifier(LiveLandEffect(trigger: landed, look: look))
                    Text(best.exerciseName)
                        .font(.system(.subheadline, weight: .semibold))
                        .foregroundStyle(secondary)
                        .lineLimit(1)
                }
                Spacer(minLength: 8)
                VStack(alignment: .trailing, spacing: 3) {
                    LiveBestValue(text: now, trigger: landed)
                    if let was {
                        HStack(spacing: 3) {
                            Image(systemName: "arrow.up").font(.system(.caption2, weight: .heavy))
                            Text(was).font(.system(.footnote, weight: .medium)).monospacedDigit()
                        }
                        .foregroundStyle(secondary.opacity(0.85))
                        .lineLimit(1)
                        .fixedSize()
                    }
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 11)
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onAppear { if !reduceMotion { landed += 1 } }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Self.spokenLabel(best))
        .accessibilityHint("Opens previous performance")
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier("liveNewBest")
    }
}

/// AX sizes: the band's few seconds in place of the Rest/time text — the value swiped in
/// highlighter and the exercise. Same label, hint and tap as the band.
private struct LiveBestCompact: View {
    var best: LiveFreshBest
    var action: () -> Void
    @Environment(\.look) private var look
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var landed = 0

    var body: some View {
        let now = look.previousLabel(best.value, rowUnit: best.value.unit, loadType: best.loadType)
        Button(action: action) {
            VStack(alignment: .leading, spacing: 4) {
                NewBestBadge(kind: .newBest)
                    .modifier(LiveLandEffect(trigger: landed, look: look))
                LiveBestValue(text: now, trigger: landed)
                Text(best.exerciseName)
                    .font(.system(.subheadline, weight: .semibold))
                    .foregroundStyle(look.id.isPaperClub ? look.onSlabSecondary : look.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onAppear { if !reduceMotion { landed += 1 } }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(LiveBestBand.spokenLabel(best))
        .accessibilityHint("Opens previous performance")
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier("liveNewBest")
    }
}

/// Today's best value: the live (Paper-structure) look swipes it in highlighter, ink on yellow;
/// plain Floodlight draws the figure.
private struct LiveBestValue: View {
    var text: String
    var trigger: Int
    @Environment(\.look) private var look

    var body: some View {
        if look.id.isPaperClub {
            Text(text).font(look.font.smallNumber).foregroundStyle(look.onPositive)
                .lineLimit(1)
                .padding(.horizontal, 6).padding(.vertical, 1)
                .background { LiveHighlighterSwipe(trigger: trigger) }
                .fixedSize()
        } else {
            Text(text).font(look.font.smallNumber).foregroundStyle(look.textPrimary).lineLimit(1).fixedSize()
        }
    }
}

/// How the mark lands: the Paper sticker slaps on with a twist; Floodlight drops in.
private struct LiveLandEffect: ViewModifier {
    var trigger: Int
    var look: Look

    struct Value { var scale: CGFloat = 1; var rotation: Double = 0; var y: CGFloat = 0 }

    /// (start scale, overshoot, start rotation, overshoot rotation, start y, first leg, settle leg)
    private var params: (CGFloat, CGFloat, Double, Double, CGFloat, Double, Double) {
        look.id.isPaperClub ? (1.5, 0.97, -6, 1.2, 0, 0.18, 0.14) : (1.3, 0.96, 0, 0, -8, 0.2, 0.22)
    }

    func body(content: Content) -> some View {
        let p = params
        return content.keyframeAnimator(initialValue: Value(), trigger: trigger) { view, v in
            view.scaleEffect(v.scale).rotationEffect(.degrees(v.rotation)).offset(y: v.y)
        } keyframes: { _ in
            KeyframeTrack(\.scale) {
                MoveKeyframe(p.0)
                CubicKeyframe(p.1, duration: p.5)
                CubicKeyframe(1, duration: p.6)
            }
            KeyframeTrack(\.rotation) {
                MoveKeyframe(p.2)
                CubicKeyframe(p.3, duration: p.5)
                CubicKeyframe(0, duration: p.6)
            }
            KeyframeTrack(\.y) {
                MoveKeyframe(p.4)
                CubicKeyframe(0, duration: p.5 + p.6)
            }
        }
    }
}

/// The highlighter swipes left to right behind the value (no swipe before it lands, or with
/// Reduce Motion: the trigger stays 0).
private struct LiveHighlighterSwipe: View {
    var trigger: Int
    @Environment(\.look) private var look

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 3, style: .continuous)
        if trigger == 0 {
            shape.fill(look.positive)
        } else {
            shape.fill(look.positive)
                .keyframeAnimator(initialValue: 1.0, trigger: trigger) { view, fraction in
                    view.scaleEffect(x: fraction, y: 1, anchor: .leading)
                } keyframes: { _ in
                    KeyframeTrack {
                        MoveKeyframe(0.0)
                        CubicKeyframe(1.0, duration: 0.4)
                    }
                }
        }
    }
}

// MARK: - Add block

/// Add Exercise (the filled command unless a rest is running) and Add Cardio. Public beta ticket 22: Add by
/// Machine became the Add Exercise sheet's Machines tab (`AddExerciseSheet`), which says why when there is no gym.
struct LiveAddBlock: View {
    var isResting: Bool
    var cardioFocus: Bool
    var addExercise: () -> Void
    /// Machine updates 06 (D104): Scan Machine beside Add Exercise, a camera with no text (D106, the user) — nil when the
    /// workout has no gym (nothing to find a machine in or add one to) or recognition is off.
    var scanMachine: (() -> Void)? = nil
    /// D106: an empty workout with no gym says why there is no Scan Machine (the gym is picked before the workout starts).
    var saysWhyNoScan = false
    var addCardio: () -> Void
    @Environment(\.look) private var look
    @Environment(\.dynamicTypeSize) private var typeSize
    /// The filled Add Exercise's height (`PrimaryButton`) and the outlined one's (`SecondaryButtonStyle`).
    @ScaledMetric(relativeTo: .headline) private var filledHeight: CGFloat = 56
    @ScaledMetric(relativeTo: .headline) private var outlinedHeight: CGFloat = 50

    var body: some View {
        VStack(spacing: 10) {
            // At the accessibility sizes the camera sits beside Add Cardio: Add Exercise's words need the whole row.
            HStack(spacing: 10) {
                addExerciseButton
                if let scanMachine, !typeSize.isAccessibilitySize {
                    scanButton(scanMachine, size: isResting || cardioFocus ? outlinedHeight
                                                : filledHeight + (look.id.isPaperClub ? 6 : 0))
                }
            }
            HStack(spacing: 10) {
                Button(action: addCardio) { peerLabel("Add Cardio", symbol: "figure.run") }
                    .buttonStyle(.lookSecondary)
                    .accessibilityIdentifier("addCardio")
                if let scanMachine, typeSize.isAccessibilitySize { scanButton(scanMachine, size: 64) }
            }
            if saysWhyNoScan {
                Text("To scan machines, pick your gym before you start a workout.")
                    .font(look.font.footnote)
                    .foregroundStyle(look.textSecondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 4)
                    .accessibilityIdentifier("scanNeedsGym")
            }
        }
    }

    private var addExerciseButton: some View {
        Group {
            if isResting || cardioFocus {
                Button(action: addExercise) { peerLabel("Add Exercise", symbol: "plus") }
                    .buttonStyle(.lookSecondary)
            } else {
                PrimaryButton("Add Exercise", symbol: "plus", action: addExercise)
            }
        }
        .accessibilityIdentifier("addExercise")
    }

    /// A circle as tall as the button beside it, outlined like the secondary capsules.
    /// Never under 44 pt (the outlined capsule's own floor): the smallest text sizes scale both below it.
    private func scanButton(_ action: @escaping () -> Void, size scaled: CGFloat) -> some View {
        let size = max(44, scaled)
        return Button(action: action) {
            Image(systemName: "camera.viewfinder")
                .font(.system(size: size * 0.4, weight: .semibold))
                .foregroundStyle(look.textPrimary)
                .frame(width: size, height: size)
                .background(look.surface, in: Circle())
                .overlay { Circle().strokeBorder(look.outline, lineWidth: look.stroke.pressable) }
                .contentShape(Circle())
        }
        .buttonStyle(.lookPressable)
        .accessibilityLabel("Scan Machine")
        .accessibilityIdentifier("scanMachineInWorkout")
    }

    private func peerLabel(_ title: String, symbol: String) -> some View {
        HStack(spacing: 8) {
            IconDisc(symbol: symbol, size: 30, context: .onSurface)
            Text(title)
                .lineLimit(typeSize.isAccessibilitySize ? 2 : 1)
                .fixedSize(horizontal: !typeSize.isAccessibilitySize, vertical: true)
        }
        .padding(.horizontal, -12)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
    }
}

// MARK: - Empty workout: recent at this gym

/// An empty workout is not half a screen of nothing: the exercises last done at this gym,
/// newest first, each one tap from a card (the same entry Add Exercise would make).
struct LiveRecentSection: View {
    var gymName: String
    var exercises: [Exercise]
    var add: (Exercise) -> Void
    @Environment(\.look) private var look

    var body: some View {
        VStack(alignment: .leading, spacing: look.space.header) {
            SectionHeader("Recent at \(gymName)")
            LookList {
                ForEach(exercises) { exercise in
                    LookRow(exercise.name, symbol: "plus.circle", showsChevron: false) { add(exercise) }
                        .accessibilityIdentifier("recentExercise.\(exercise.name)")
                }
            }
        }
    }

    /// Distinct exercises from finished workouts at `gym` (by the entry's gym snapshot), newest
    /// first. Live exercise rows only: a deleted exercise cannot be added again.
    static func exercises(at gym: Gym, in context: ModelContext, limit: Int = 5) -> [Exercise] {
        let gymID = gym.id
        let finished = (try? context.fetch(FetchDescriptor<Workout>(
            predicate: #Predicate { $0.finishedAt != nil },
            sortBy: [SortDescriptor(\Workout.startedAt, order: .reverse)]))) ?? []
        var seen = Set<UUID>()
        var result: [Exercise] = []
        for workout in finished {
            for entry in WorkoutSession.orderedEntries(of: workout) where entry.snapshotGymID == gymID {
                guard let exercise = entry.exercise, seen.insert(exercise.id).inserted else { continue }
                result.append(exercise)
                if result.count == limit { return result }
            }
        }
        return result
    }
}
