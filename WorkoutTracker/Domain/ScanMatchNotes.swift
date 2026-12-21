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
}
