import SwiftData
import SwiftUI

// PROTOTYPE (live-workout 05) — THROWAWAY. Folding an exercise card during a workout: what a folded card shows,
// how it folds, Fold all, auto-fold. Folds live in memory only (no stored-format change). Delete this file and every
// hook marked `PROTOTYPE (live-workout 05)` before the real build.
//
// Run: `-uiTestReset -uiTestDesignSample -uiTestDesignLive -uiTestDesignGyms -foldCardPrototype`
// Options (also on the switcher at the top of the workout):
//   `-foldProtoSummary name|progress|last`   what a folded card shows (default progress)
//   `-foldProtoControl chevron|header|menu`  how an open card folds (default chevron)
//   `-foldProtoAuto`                         fold a card when its last set is completed
//   `-foldProtoFolded all|0,1,…`             cards folded at launch (by position)
//   `-foldProtoCapture`                      hides the switcher (captures)
//   `-foldProtoScroll <points>`              scrolls the list down (captures)
@Observable
final class FoldCardPrototype {
    static let launchArgument = "-foldCardPrototype"
    static var isEnabled: Bool { WorkoutTrackerStore.fixtureIsEnabled(launchArgument) }
    static let shared = FoldCardPrototype()

    enum Summary: String, CaseIterable { case name, progress, last }
    enum Control: String, CaseIterable { case chevron, header, menu }

    var summary: Summary = .progress
    var control: Control = .chevron
    var autoFold = false
    var folded: Set<UUID> = []

    static var hidesSwitcher: Bool { ProcessInfo.processInfo.arguments.contains("-foldProtoCapture") }

    private static func value(_ flag: String) -> String? {
        let arguments = ProcessInfo.processInfo.arguments
        guard let index = arguments.firstIndex(of: flag), index + 1 < arguments.count else { return nil }
        return arguments[index + 1]
    }

    init() {
        if let raw = Self.value("-foldProtoSummary"), let value = Summary(rawValue: raw) { summary = value }
        if let raw = Self.value("-foldProtoControl"), let value = Control(rawValue: raw) { control = value }
        autoFold = ProcessInfo.processInfo.arguments.contains("-foldProtoAuto")
    }

    func isFolded(_ entry: ExerciseEntry) -> Bool { folded.contains(entry.id) }

    func toggle(_ entry: ExerciseEntry, reduceMotion: Bool) {
        withAnimation(reduceMotion ? nil : .snappy(duration: 0.25)) {
            if folded.contains(entry.id) { folded.remove(entry.id) } else { folded.insert(entry.id) }
        }
    }

    func setAll(_ entries: [ExerciseEntry], folded fold: Bool, reduceMotion: Bool) {
        withAnimation(reduceMotion ? nil : .snappy(duration: 0.25)) {
            folded = fold ? Set(entries.map(\.id)) : []
        }
    }

    /// Auto-fold: the card folds when its last open set is completed.
    func completionChanged(_ set: SetRecord, completed: Bool, reduceMotion: Bool) {
        guard autoFold, completed, let entry = set.entry, entry.isLive else { return }
        let sets = WorkoutSession.orderedSets(of: entry)
        guard !sets.isEmpty, sets.allSatisfy({ $0.completedAt != nil }) else { return }
        withAnimation(reduceMotion ? nil : .snappy(duration: 0.25)) { _ = folded.insert(entry.id) }
    }

    /// The sample for the captures, on the design sample's live Push Day: the chest press finished (3/3), the
    /// incline press started (1 done, holds the next set), shoulder press + lateral raise a superset, pushdown
    /// untouched.
    func seed(in context: ModelContext) throws {
        guard let workout = try context.fetch(
            FetchDescriptor<Workout>(predicate: #Predicate { $0.finishedAt == nil })).first else { return }
        let session = WorkoutSession(context: context)
        let entries = WorkoutSession.orderedEntries(of: workout)
        if let first = entries.first {
            for set in WorkoutSession.orderedSets(of: first) where set.completedAt == nil {
                if set.reps == nil {
                    try session.commitPerSide("110", for: set)
                    try session.commitReps("8", for: set)
                }
                try session.toggleCompletion(of: set)
            }
        }
        if entries.count > 1, let set = WorkoutSession.orderedSets(of: entries[1]).first {
            try session.commitWeight("70", for: set)
            try session.commitReps("10", for: set)
            try session.toggleCompletion(of: set)
        }
        if entries.count > 3 { Supersets.group([entries[2], entries[3]]) }
        try context.save()
        if let raw = Self.value("-foldProtoFolded") {
            if raw == "all" {
                folded = Set(entries.map(\.id))
            } else {
                let positions = raw.split(separator: ",").compactMap { Int($0) }
                folded = Set(positions.filter { entries.indices.contains($0) }.map { entries[$0].id })
            }
        }
    }
}

/// The folded card: the name (wraps), the superset letter, the chosen summary, and a chevron. The whole card unfolds.
struct FoldCardPrototypeFolded: View {
    var entry: ExerciseEntry
    var nextSetID: UUID?
    var supersetLabel: String?
    @Environment(\.look) private var look
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var proto: FoldCardPrototype { .shared }
    private var sets: [SetRecord] { WorkoutSession.orderedSets(of: entry) }
    private var name: String { entry.exercise?.name ?? entry.snapshotExerciseName }

    var body: some View {
        let sets = sets
        let done = sets.filter { $0.completedAt != nil }
        let allDone = !sets.isEmpty && done.count == sets.count
        let holdsNext = sets.contains { $0.id == nextSetID }
        Button { proto.toggle(entry, reduceMotion: reduceMotion) } label: {
            HStack(alignment: dynamicTypeSize.isAccessibilitySize ? .top : .center, spacing: 10) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        if let supersetLabel { TemplateSupersetTag(letter: supersetLabel) }
                        Text(name)
                            .font(look.font.cardTitle)
                            .foregroundStyle(allDone && proto.summary != .name ? look.textSecondary : look.textPrimary)
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    if proto.summary != .name {
                        summaryLine(sets: sets, done: done, allDone: allDone, holdsNext: holdsNext)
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
        .accessibilityElement(children: .combine)
        .accessibilityValue("Folded")
        .accessibilityHint("Unfolds the exercise")
    }

    /// "Done · 3 sets", "Next · 1 of 3 sets", "3 sets"; with `last`, the last completed set after it. Wraps.
    private func summaryLine(sets: [SetRecord], done: [SetRecord], allDone: Bool, holdsNext: Bool) -> some View {
        var text = ""
        if allDone {
            text = "Done · \(sets.count) \(sets.count == 1 ? "set" : "sets")"
        } else if done.isEmpty {
            text = "\(sets.count) \(sets.count == 1 ? "set" : "sets")"
        } else {
            text = "\(done.count) of \(sets.count) sets"
        }
        if proto.summary == .last, let last = done.last, let reps = last.reps {
            let value = SetValue(weight: last.weightValue, unit: last.weightUnit, reps: reps)
            text += " · last \(LookFormat.set(value, loadType: entry.effectiveLoadType))"
        }
        return HStack(alignment: .firstTextBaseline, spacing: 6) {
            if allDone {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(.subheadline, weight: .semibold))
                    .foregroundStyle(look.done)
            } else if holdsNext {
                Text("Next")
                    .font(.system(.caption, weight: .bold))
                    .foregroundStyle(look.onDone)
                    .padding(.horizontal, 7).padding(.vertical, 2)
                    .background { Capsule().fill(look.done) }
            }
            Text(text)
                .font(look.font.subhead)
                .foregroundStyle(look.textSecondary)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// "Fold all" / "Unfold all", above the first card.
struct FoldCardPrototypeFoldAllRow: View {
    var entries: [ExerciseEntry]
    @Environment(\.look) private var look
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let proto = FoldCardPrototype.shared
        let allFolded = !entries.isEmpty && entries.allSatisfy { proto.folded.contains($0.id) }
        HStack {
            Spacer(minLength: 0)
            Button {
                proto.setAll(entries, folded: !allFolded, reduceMotion: reduceMotion)
            } label: {
                Label(allFolded ? "Unfold all" : "Fold all",
                      systemImage: allFolded ? "rectangle.expand.vertical" : "rectangle.compress.vertical")
                    .font(.system(.subheadline, weight: .semibold))
                    .foregroundStyle(look.textSecondary)
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .background { FoldCardPrototypeCaptureScroll() }
    }
}

/// Captures only: `-foldProtoScroll <points>` scrolls the workout list down that far (finds the list's scroll view).
private struct FoldCardPrototypeCaptureScroll: UIViewRepresentable {
    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        let arguments = ProcessInfo.processInfo.arguments
        guard let index = arguments.firstIndex(of: "-foldProtoScroll"), index + 1 < arguments.count,
              let y = Double(arguments[index + 1]) else { return view }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
            var parent = view.superview
            while let current = parent, !(current is UIScrollView) { parent = current.superview }
            if let scroll = parent as? UIScrollView {
                scroll.setContentOffset(CGPoint(x: 0, y: y - scroll.adjustedContentInset.top), animated: false)
            }
        }
        return view
    }
    func updateUIView(_ uiView: UIView, context: Context) {}
}

/// The switcher (a tappable run): summary, control, auto-fold.
struct FoldCardPrototypeSwitcher: View {
    var body: some View {
        @Bindable var proto = FoldCardPrototype.shared
        VStack(spacing: 4) {
            Text("PROTOTYPE — folded card · fold control · auto-fold").font(.caption2.bold())
            HStack {
                Picker("Summary", selection: $proto.summary) {
                    ForEach(FoldCardPrototype.Summary.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                }
                Picker("Control", selection: $proto.control) {
                    ForEach(FoldCardPrototype.Control.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                }
                Toggle("Auto", isOn: $proto.autoFold).fixedSize()
            }
            .pickerStyle(.menu)
            .font(.caption)
        }
        .padding(8)
        .frame(maxWidth: .infinity)
        .background(.yellow.opacity(0.9))
    }
}

extension View {
    /// On the workout screen (a no-op without the flag, and in captures).
    @ViewBuilder func foldCardPrototypeSwitcher() -> some View {
        if FoldCardPrototype.isEnabled, !FoldCardPrototype.hidesSwitcher {
            safeAreaInset(edge: .top, spacing: 0) { FoldCardPrototypeSwitcher() }
        } else {
            self
        }
    }
}
