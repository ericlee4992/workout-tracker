import SwiftData

extension PersistentModel {
    /// Still in a context and not deleted. `isDeleted` alone is not enough: once a delete is saved, SwiftData reports
    /// `isDeleted == false` and the model has left its context (`modelContext == nil`). Reading an attribute it never
    /// loaded then traps — tester feedback 05, a workout card redrawn after Finish deleted its exercise.
    var isLive: Bool { modelContext != nil && !isDeleted }
}
