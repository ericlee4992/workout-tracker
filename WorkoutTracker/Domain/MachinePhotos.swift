import Foundation
import SwiftData

// Machine updates 05 (D103; reopens D34 and D56's "does not retain photos", for machines): a machine added from Scan
// Machine keeps a small copy of its photo on the phone. Stored like a meal's photo (`FoodPhoto`, D82): its own row,
// owned by the machine, so a list of machines never loads photo bytes until a thumbnail asks; the bytes live in the
// database file, not `.externalStorage`, so N1's safety copy (the SQLite files only) carries them.

/// A machine's photo: a small JPEG, upright, without location or camera details (`EquipmentPhoto.keepable`). Never in
/// the JSON export (which says only that one exists) and never sent anywhere.
@Model
final class MachinePhoto {
    var id: UUID = UUID()
    var data: Data?
    var machine: MachineInstance?

    init(id: UUID = UUID(), data: Data) {
        self.id = id
        self.data = data
    }
}

/// Replacing and removing a machine's photo in the screen's own context, so the page redraws from it at once (a change
/// saved in another context was not seen by an object the screen already held). Two saves each, so a failure never
/// needs `rollback()` (which would drop unrelated pending edits) and nothing deleted has to come back:
/// 1. the machine's link changes — undone exactly when this save fails, leaving everything as it was;
/// 2. the old row is deleted. Should only this save fail, the old row is already unlinked from every machine and its
///    deletion stays pending in the context, written by its next save.
/// Each old row is deleted explicitly: setting `machine.photo = nil` alone would only unlink it, and an unlinked photo
/// of a gym (which may show other people) would stay in the store unseen.
@MainActor
struct MachinePhotos {
    let context: ModelContext
    var save: (ModelContext) throws -> Void = { try $0.save() }

    /// The machine's photo becomes `jpeg`. A NEW row, so anything keyed by the photo's id (the thumbnail cache) cannot
    /// show the old picture.
    func replace(on machine: MachineInstance, with jpeg: Data) throws {
        let old = machine.photo
        let photo = MachinePhoto(data: jpeg)
        context.insert(photo)
        machine.photo = photo
        do {
            try save(context)
        } catch {
            machine.photo = old
            photo.machine = nil
            context.delete(photo)
            throw error
        }
        if let old { deleteUnlinked(old) }
    }

    /// The machine goes back to its category symbol. The row is deleted, not just unlinked.
    func remove(from machine: MachineInstance) throws {
        guard let photo = machine.photo else { return }
        machine.photo = nil
        do {
            try save(context)
        } catch {
            machine.photo = photo
            throw error
        }
        deleteUnlinked(photo)
    }

    private func deleteUnlinked(_ photo: MachinePhoto) {
        context.delete(photo)
        // The photo is already off the machine (step 1 saved); a failure here leaves the deletion pending for the
        // context's next save rather than showing an error for a change the user already sees.
        try? save(context)
    }
}
