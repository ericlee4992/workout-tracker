import SwiftData

extension PersistentModel {
    /// Still in a context and not deleted. `isDeleted` alone is not enough: once a delete is saved, SwiftData reports
    /// `isDeleted == false` and the model has left its context (`modelContext == nil`). Reading an attribute it never
    /// loaded then traps — tester feedback 05, a workout card redrawn after Finish deleted its exercise.
    var isLive: Bool { modelContext != nil && !isDeleted }
}

extension ModelContext {
    /// Saves all of `change` in one save, or none of it (codex-review-02c, gym logging 02): closed halfway, the store holds what it
    /// held before, and after a failed save SwiftData has nothing pending (but see the known gap). What is already pending is not this
    /// change's to undo, so it is saved first; if that fails, nothing changes and it stays pending.
    /// `change` must not insert: see `WorkoutSession.saveNewSet`.
    /// **Known gap** (codex-review-03d, work-record/refused-saves): when the store itself refuses the write, Core Data can keep the
    /// change below what `rollback()` undoes, and a later save of this context can write all or part of it.
    @discardableResult
    func saveWhole<T>(by save: (ModelContext) throws -> Void = { try $0.save() }, _ change: () throws -> T) throws -> T {
        if hasChanges { try save(self) }
        do {
            let result = try change()
            if hasChanges { try save(self) }
            return result
        } catch {
            rollback()
            throw error
        }
    }
}
