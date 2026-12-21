import ImageIO
import SwiftData
import SwiftUI
import UIKit

// Machine updates 05 (D103): a machine added from Scan Machine keeps a small copy of its photo, shown wherever the
// machine is listed and on its page, where it can be replaced or removed. Machines typed in, or added before, show
// their category's symbol (`EquipmentTile`).

extension EquipmentPhoto {
    /// The kept copy's longest side, in pixels: a thumbnail on the machine page is 60 pt (180 px at 3×), and ticket 06's
    /// choice list shows it a little larger. About 40–80 KB per machine.
    static let keptLongSide: CGFloat = 600

    /// The copy kept with a machine: redrawn upright at most `keptLongSide` pixels, as a JPEG. Redrawing the pixels
    /// writes no EXIF or GPS metadata, so neither the photo's location nor its camera details are kept (the same as
    /// the photo sent to the AI, `jpeg(_:)`).
    static func keepable(_ image: UIImage) -> Data? {
        render(image, longSide: keptLongSide, quality: 0.72)
    }

    /// The scan's photo as kept with a new machine: nil only when there is no photo; a photo that cannot be encoded is
    /// an error (`MachineCreationError.photoUnreadable`), so Add saves nothing and can be retried rather than adding a
    /// scanned machine without its photo (codex-review-05 #3).
    static func keptData(for image: UIImage?, encode: (UIImage) -> Data? = keepable) throws -> Data? {
        guard let image else { return nil }
        guard let data = encode(image) else { throw MachineCreationError.photoUnreadable }
        return data
    }
}

/// Decoded thumbnails, by the photo row's id and pixel size: a list re-rendered on every search keystroke decodes
/// each photo once. A replaced photo is a new row with a new id (`MachinePhotos.replace`), so it can never show the
/// old picture.
@MainActor
enum MachinePhotoThumbnails {
    private static let cache: NSCache<NSString, UIImage> = {
        let cache = NSCache<NSString, UIImage>()
        cache.countLimit = 200
        return cache
    }()

    static func image(for photo: MachinePhoto, pixels: CGFloat) -> UIImage? {
        // Buckets of 60 px, so a few sizes share one decode.
        let bucket = max(60, (pixels / 60).rounded(.up) * 60)
        let key = "\(photo.id.uuidString)-\(Int(bucket))" as NSString
        if let hit = cache.object(forKey: key) { return hit }
        guard let data = photo.data, let image = downsample(data, maxPixels: bucket) else { return nil }
        cache.setObject(image, forKey: key)
        return image
    }

    /// Decodes at most `maxPixels` on the long side, without inflating the whole JPEG first.
    nonisolated static func downsample(_ data: Data, maxPixels: CGFloat) -> UIImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, [kCGImageSourceShouldCache: false] as CFDictionary)
        else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixels,
        ]
        guard let cgImage = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { return nil }
        return UIImage(cgImage: cgImage)
    }
}

/// A machine's picture in a list or on its page: its photo when it has one, else its category's tile. The same
/// rounded square and the same size either way, so a list's titles line up. Decorative (hidden from VoiceOver), as
/// the tile it replaces; the machine page's Photo row is the photo's accessible control.
struct MachineThumbnail: View {
    var machine: MachineInstance
    var size: CGFloat = 40
    var dimmed = false
    @Environment(\.displayScale) private var displayScale
    @ScaledMetric(relativeTo: .body) private var scale: CGFloat = 1

    var body: some View {
        let side = size * min(scale, 1.5)
        if let photo = machine.photo, !photo.isDeleted,
           let image = MachinePhotoThumbnails.image(for: photo, pixels: side * displayScale) {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
                .frame(width: side, height: side)
                .clipShape(RoundedRectangle(cornerRadius: side * 0.26, style: .continuous))
                .opacity(dimmed ? 0.72 : 1)
                .accessibilityHidden(true)
        } else {
            EquipmentTile(category: machine.shownEquipmentType, size: size, dimmed: dimmed)
        }
    }
}

// MARK: - UI-test stand-ins

/// Drawn photos for UI tests and captures (the Simulator has no camera). UI-test stores only (`-uiTestReset`).
enum MachinePhotoFixture {
    /// Choose Photo on a machine's page hands back `drawn(variant: 1)` instead of opening the photo library.
    static let pickArgument = "-uiTestMachinePhotoPick"
    /// The design sample's first machines get drawn photos (captures of lists with photos in them).
    static let designArgument = "-uiTestDesignMachinePhotos"

    static var pickIsEnabled: Bool { WorkoutTrackerStore.fixtureIsEnabled(pickArgument) }
    static var designIsEnabled: Bool { WorkoutTrackerStore.fixtureIsEnabled(designArgument) }

    /// UI tests only (either stand-in on): the machine page's Photo row reports which photo row it shows, so a test
    /// sees Choose Photo really replace it (codex-review-05 #4). Empty otherwise.
    static func marker(for photo: MachinePhoto?) -> String {
        guard pickIsEnabled || designIsEnabled, let photo else { return "" }
        return String(photo.id.uuidString.prefix(8))
    }

    /// The design sample's machines that get a photo: two at the gym, with different drawings.
    static let designMachines = ["Chest Press 2", "Lat Pulldown"]

    @MainActor
    static func seedDesignPhotos(in context: ModelContext) throws {
        let machines = try context.fetch(FetchDescriptor<MachineInstance>())
        for (index, label) in designMachines.enumerated() {
            guard let machine = machines.first(where: { $0.label == label && !$0.archived }), machine.photo == nil,
                  let jpeg = EquipmentPhoto.keepable(drawn(variant: index + 2)) else { continue }
            let photo = MachinePhoto(data: jpeg)
            context.insert(photo)
            machine.photo = photo
        }
        try context.save()
    }

    /// A gym machine on a wall, its frame and accent changing with `variant`, so two photos are told apart.
    static func drawn(variant: Int) -> UIImage {
        let size = CGSize(width: 600, height: 800)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let accents: [UIColor] = [
            UIColor(red: 1, green: 0.5, blue: 0, alpha: 1), UIColor(red: 0.15, green: 0.45, blue: 0.95, alpha: 1),
            UIColor(red: 0.85, green: 0.15, blue: 0.2, alpha: 1), UIColor(red: 0.1, green: 0.65, blue: 0.4, alpha: 1),
        ]
        let accent = accents[abs(variant) % accents.count]
        return UIGraphicsImageRenderer(size: size, format: format).image { context in
            func fill(_ color: UIColor, _ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat) {
                color.setFill()
                context.fill(CGRect(x: x, y: y, width: width, height: height))
            }
            fill(UIColor(white: 0.93, alpha: 1), 0, 0, size.width, 620)
            fill(UIColor(white: 0.78, alpha: 1), 0, 620, size.width, 180)
            let steel = UIColor(white: 0.18, alpha: 1)
            fill(steel, 120, 120, 28, 520)
            fill(steel, 452, 120, 28, 520)
            fill(steel, 120, 120, 360, 28)
            fill(steel, 100, 630, 400, 28)
            if variant % 2 == 0 {
                // A weight stack.
                for row in 0..<8 { fill(UIColor(white: 0.3, alpha: 1), 330, 300 + CGFloat(row) * 34, 90, 28) }
            } else {
                // Plates on a horn.
                for plate in 0..<3 { fill(UIColor(white: 0.12, alpha: 1), 340 + CGFloat(plate) * 22, 330, 16, 170) }
            }
            fill(accent, 180, 340, 90, 200)
            fill(accent, 180, 520, 200, 50)
        }
    }
}
