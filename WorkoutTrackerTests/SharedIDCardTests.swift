import Foundation
import SwiftData
import SwiftUI
import Testing
import UIKit
@testable import WorkoutTracker

/// codex-review-02b #4 (gym logging 02): two sets of one card that share an `id`. The real card, typed into: each number must
/// reach the row it was typed in.
@MainActor
@Suite(.serialized)
struct SharedIDCardTests {
    @Test(arguments: [false, true]) func whatIsTypedReachesItsOwnRow(sharedID: Bool) async throws {
        let schema = WorkoutTrackerStore.schema
        let container = try ModelContainer(
            for: schema, configurations: [ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)])
        let context = container.mainContext
        let exercise = Exercise(name: "Leg Press", loadType: .weighted)
        context.insert(exercise)
        let session = WorkoutSession(context: context)
        let entry = try session.addEntry(for: exercise, to: try session.startWorkout(at: nil))
        let first = try #require(WorkoutSession.orderedSets(of: entry).first)
        let second = try session.addSet(to: entry)
        if sharedID { second.id = first.id }
        for (set, weight, reps) in [(first, "61", "8"), (second, "33", "9")] {
            try session.commitWeight(weight, for: set)
            try session.commitReps(reps, for: set)
        }

        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        window.rootViewController = UIHostingController(
            rootView: ScrollView { ExerciseEntryCard(entry: entry, showMachinePicker: {}, showPerformance: {},
                                                    completionChanged: { _, _ in }) }.modelContainer(container))
        window.makeKeyAndVisible()
        defer { window.isHidden = true }
        try await settle()

        let boxes = fields(in: window)
        #expect(boxes.map(\.text) == ["61", "8", "33", "9"], "each row shows its own set")
        try #require(boxes.count == 4)
        try await type("77", in: boxes[0])
        try await type("12", in: boxes[3])
        window.endEditing(true)
        try await settle()
        #expect(first.weightValue == 77 && first.reps == 8)
        #expect(second.weightValue == 33 && second.reps == 12)
    }

    private func settle() async throws { try await Task.sleep(for: .milliseconds(500)) }

    private func type(_ text: String, in field: UITextField) async throws {
        #expect(field.becomeFirstResponder())
        try await settle()
        field.selectAll(nil)
        field.insertText(text)
        try await settle()
    }

    /// The card's boxes, top to bottom, then left to right.
    private func fields(in window: UIWindow) -> [UITextField] {
        var found: [(field: UITextField, origin: CGPoint)] = []
        func collect(_ view: UIView) {
            if let field = view as? UITextField { found.append((field, field.convert(CGPoint.zero, to: window))) }
            view.subviews.forEach(collect)
        }
        collect(window)
        found.sort { a, b in
            if abs(a.origin.y - b.origin.y) > 20 { return a.origin.y < b.origin.y }
            return a.origin.x < b.origin.x
        }
        return found.map(\.field)
    }
}
