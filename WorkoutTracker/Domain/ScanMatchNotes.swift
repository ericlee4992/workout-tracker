import Foundation

/// Machine updates 06 (D104): a scan that logged a machine by itself leaves a line on the new card — "Scanned ·
/// <machine>" with Not this one — until the card's first set completes (D19's freeze) or the machine on it changes.
/// Kept on the workout's runtime like the card folds (`WorkoutHeartRateCoordinator.scanNotes`), so minimise and resume
/// keep it; never stored, so closing the app forgets it.
struct ScanMatchNote: Equatable {
    var entryID: UUID
    var workoutID: UUID
    /// The machine the scan logged on: the line shows only while the card is still on it.
    var machineID: UUID
    var machineName: String
    /// What Not this one needs to offer the other choices without asking the AI again: the photo the AI got, its
    /// answer, the request its numbers belong to, where it was asked, and the phone's own reading of the photo.
    var photoJPEG: Data?
    var answer: EquipmentIdentification
    var request: MachineRecognition.Request
    var scope: MachineRecognition.Scope
    var readWords: Set<String>
    var fromCamera: Bool
    /// What New Machine already had when its scan logged this (D106): It's new after Not this one still starts from it.
    var seed = MachineDraft()
    /// What that New Machine opened with: a changed answer is the user's and wins (`MachineDraft.filling`).
    var seedStart: MachineDraft?
    var defaultUnit: WeightUnit?
}

struct ScanMatchNotes: Equatable {
    private(set) var workoutID: UUID?
    private var notes: [UUID: ScanMatchNote] = [:]

    /// The note for `entry`, only while it still says something true: same workout, the entry not frozen (D19: a
    /// completed set — even one later undone — freezes the equipment for good), and still on the scanned machine.
    func note(for entry: ExerciseEntry) -> ScanMatchNote? {
        guard let workout = entry.workout, workout.id == workoutID, let note = notes[entry.id],
              note.workoutID == workout.id, entry.snapshotCapturedAt == nil, entry.machine?.id == note.machineID
        else { return nil }
        return note
    }

    mutating func add(_ note: ScanMatchNote) {
        if workoutID != note.workoutID { workoutID = note.workoutID; notes = [:] }
        notes[note.entryID] = note
    }

    mutating func remove(entryID: UUID) { notes[entryID] = nil }

    /// Drops, for good, every note that no longer says something true: its entry gone, frozen (D19), or moved to another
    /// machine — so switching the card back to the scanned machine never brings Not this one back (codex-review-06 #6).
    mutating func prune(_ entries: [ExerciseEntry], in workoutID: UUID) {
        guard self.workoutID == workoutID else { return }
        let byID = Dictionary(entries.filter(\.isLive).map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        notes = notes.filter { id, note in
            guard let entry = byID[id] else { return false }
            return entry.snapshotCapturedAt == nil && entry.machine?.id == note.machineID
        }
    }

    /// Another workout took over the runtime (a finish from elsewhere, "Finish It & Start New"): every other workout's
    /// notes — and the scan photos they hold — go (codex-review-06b #6).
    mutating func keepOnly(workoutID: UUID) {
        guard self.workoutID != workoutID else { return }
        self.workoutID = nil
        notes = [:]
    }

    /// The workout finished or was cancelled: its notes (and the scan's photo they hold) go.
    mutating func clear(workoutID: UUID) {
        guard self.workoutID == workoutID else { return }
        notes = [:]
    }
}
