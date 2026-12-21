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
/// 1. the machine's link changes AND the old row's bytes are cleared, in one save — undone exactly (link and bytes put
///    back) when it fails, leaving everything as it was. Once it is saved the old picture is gone from the store
///    (codex-review-05 #2: an unlinked row that kept its bytes, after a failed second save or a crash between the two,
///    was a gym photo nothing could reach or remove);
/// 2. the emptied row is deleted. Should this save fail, or the app stop before it, the row is empty and unlinked:
///    `sweepEmptyOrphans` deletes it at the next launch, or the context's next save writes the pending deletion.
@MainActor
struct MachinePhotos {
    let context: ModelContext
    var save: (ModelContext) throws -> Void = { try $0.save() }

    /// The machine's photo becomes `jpeg`. A NEW row, so anything keyed by the photo's id (the thumbnail cache) cannot
    /// show the old picture.
    func replace(on machine: MachineInstance, with jpeg: Data) throws {
        let old = machine.photo
        let oldBytes = old?.data
        let photo = MachinePhoto(data: jpeg)
        context.insert(photo)
        machine.photo = photo
        old?.data = nil
        do {
            try save(context)
        } catch {
            old?.data = oldBytes
            machine.photo = old
            photo.machine = nil
            context.delete(photo)
            throw error
        }
        if let old { deleteEmptied(old) }
    }

    /// The machine goes back to its category symbol. The row is emptied and deleted, not just unlinked.
    func remove(from machine: MachineInstance) throws {
        guard let photo = machine.photo else { return }
        let bytes = photo.data
        machine.photo = nil
        photo.data = nil
        do {
            try save(context)
        } catch {
            photo.data = bytes
            machine.photo = photo
            throw error
        }
        deleteEmptied(photo)
    }

    /// Deletes photo rows that belong to no machine and hold no bytes — what step 2 leaves when it fails or the app
    /// stops before it. A row with bytes is never touched here. Run at launch; returns how many went.
    @discardableResult
    func sweepEmptyOrphans() throws -> Int {
        // Only unlinked rows are fetched (normally none), so a launch never loads every machine's photo.
        let orphans = try context.fetch(FetchDescriptor<MachinePhoto>(predicate: #Predicate { $0.machine == nil }))
            .filter { $0.data == nil }
        guard !orphans.isEmpty else { return 0 }
        for orphan in orphans { context.delete(orphan) }
        try save(context)
        return orphans.count
    }

    private func deleteEmptied(_ photo: MachinePhoto) {
        context.delete(photo)
        // Its bytes are already gone (step 1 saved); a failure leaves an empty, unlinked row for the next save or the
        // next launch's sweep rather than an error for a change the user already sees.
        try? save(context)
    }
}
