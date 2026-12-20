import Testing

@testable import WorkoutTracker

/// Machine updates 01 (D99): Add Exercise's tabs, in a workout and in a template.
struct AddExerciseTabTests {
    @Test func machinesIsFirstAndOpensUnlessThereIsNoGym() {
        #expect(AddExerciseTab.allCases.map(\.title) == ["Machines", "Exercises"])
        #expect(AddExerciseTab.opening(hasGym: true) == .machines)
        #expect(AddExerciseTab.opening(hasGym: false) == .exercises)
    }
}
