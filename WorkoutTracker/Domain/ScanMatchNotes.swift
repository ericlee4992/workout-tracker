import Foundation
import SwiftData

/// Machine updates 06 (D104): a scan that logged a machine by itself leaves a line on the new card — "Scanned ·
/// <machine>" with Not this one — until the card's first set completes (D19's freeze) or the machine on it changes.
/// Kept on the workout's runtime like the card folds (`WorkoutHeartRateCoordinator.scanNotes`), so minimise and resume
/// keep it; never stored, so closing the app forgets it.
struct ScanMatchNote: Equatable {
    /// The card itself, not its id: another card sharing it must never show or take Not this one (gym logging 01,
    /// codex-review-01b #3).
    var entryRow: PersistentIdentifier
    var workoutRow: PersistentIdentifier
    /// The machine the scan logged on: the line shows only while the card is still on it.
    var machineID: UUID
    var machineRow: PersistentIdentifier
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
    private(set) var workoutRow: PersistentIdentifier?
    private var notes: [PersistentIdentifier: ScanMatchNote] = [:]

    /// The note for `entry`, only while it still says something true: same workout, the entry not frozen (D19: a
    /// completed set — even one later undone — freezes the equipment for good), and still on the scanned machine.
    func note(for entry: ExerciseEntry) -> ScanMatchNote? {
        guard let workout = entry.workout, workout.persistentModelID == workoutRow, let note = notes[entry.persistentModelID],
              note.workoutRow == workout.persistentModelID, entry.snapshotCapturedAt == nil,
              entry.machine?.persistentModelID == note.machineRow
        else { return nil }
        return note
    }

    mutating func add(_ note: ScanMatchNote) {
        if workoutRow != note.workoutRow { workoutRow = note.workoutRow; notes = [:] }
        notes[note.entryRow] = note
    }

    mutating func remove(_ entry: PersistentIdentifier) { notes[entry] = nil }

    /// Drops, for good, every note that no longer says something true: its entry gone, frozen (D19), or moved to another
    /// machine — so switching the card back to the scanned machine never brings Not this one back (codex-review-06 #6).
    mutating func prune(_ entries: [ExerciseEntry], in workout: PersistentIdentifier) {
        guard workoutRow == workout else { return }
        let byRow = Dictionary(entries.filter(\.isLive).map { ($0.persistentModelID, $0) }, uniquingKeysWith: { first, _ in first })
        notes = notes.filter { row, note in
            guard let entry = byRow[row] else { return false }
            return entry.snapshotCapturedAt == nil && entry.machine?.persistentModelID == note.machineRow
        }
    }

    /// Another workout took over the runtime (a finish from elsewhere, "Finish It & Start New"): every other workout's
    /// notes — and the scan photos they hold — go (codex-review-06b #6).
    mutating func keepOnly(_ workout: PersistentIdentifier) {
        guard workoutRow != workout else { return }
        workoutRow = nil
        notes = [:]
    }

    /// The workout finished or was cancelled: its notes (and the scan's photo they hold) go.
    mutating func clear(_ workout: PersistentIdentifier) {
        guard workoutRow == workout else { return }
        notes = [:]
    }
}
