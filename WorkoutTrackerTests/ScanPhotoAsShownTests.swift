import Testing
import UIKit

@testable import WorkoutTracker

/// Machine updates 01 (D99): Scan Machine's photo is cut to what the preview showed, in the UPRIGHT photo, before it
/// is sent or shown. Checked on pixels, with the sideways pixels a portrait photo really has.
@MainActor
struct ScanPhotoAsShownTests {

    /// An upright picture: red left sixth, blue right sixth, green between; its top tenth white.
    private func picture(_ size: CGSize, scale: CGFloat = 1) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = scale
        return UIGraphicsImageRenderer(size: size, format: format).image { context in
            UIColor.green.setFill(); context.fill(CGRect(origin: .zero, size: size))
            UIColor.red.setFill(); context.fill(CGRect(x: 0, y: 0, width: size.width / 6, height: size.height))
            UIColor.blue.setFill()
            context.fill(CGRect(x: size.width * 5 / 6, y: 0, width: size.width / 6, height: size.height))
            UIColor.white.setFill(); context.fill(CGRect(x: 0, y: 0, width: size.width, height: size.height / 10))
        }
    }

    /// The same upright picture as the camera stores it: pixels in the sensor's landscape, with a `.right` tag.
    private func sideways(_ size: CGSize) throws -> UIImage {
        let upright = picture(size)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let turned = UIGraphicsImageRenderer(size: CGSize(width: size.height, height: size.width), format: format).image { context in
            // A quarter turn anticlockwise: `.right` turns it back.
            context.cgContext.translateBy(x: 0, y: size.width)
            context.cgContext.rotate(by: -.pi / 2)
            upright.draw(at: .zero)
        }
        return UIImage(cgImage: try #require(turned.cgImage), scale: 1, orientation: .right)
    }

    private func color(_ image: UIImage, x: CGFloat, y: CGFloat) throws -> [Int] {
        var bytes = [UInt8](repeating: 0, count: 4)
        let context = try #require(CGContext(data: &bytes, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
                                             space: CGColorSpaceCreateDeviceRGB(),
                                             bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        let pixels = try #require(image.cgImage)
        let column = (CGFloat(pixels.width) * x).rounded(.down), row = (CGFloat(pixels.height) * y).rounded(.down)
        context.draw(pixels, in: CGRect(x: -column, y: -(CGFloat(pixels.height) - 1 - row),
                                        width: CGFloat(pixels.width), height: CGFloat(pixels.height)))
        return bytes.prefix(3).map { $0 > 127 ? 1 : 0 }
    }

    private func expectTheMiddle(_ shown: UIImage, sourceLocation: SourceLocation = #_sourceLocation) throws {
        #expect(shown.imageOrientation == .up, sourceLocation: sourceLocation)
        for x in [0.02, 0.5, 0.98] {
            #expect(try color(shown, x: x, y: 0.5) == [0, 1, 0], "green edge to edge: the sides are gone", sourceLocation: sourceLocation)
            #expect(try color(shown, x: x, y: 0.03) == [1, 1, 1], "the top is still the top", sourceLocation: sourceLocation)
            #expect(try color(shown, x: x, y: 0.97) == [0, 1, 0], sourceLocation: sourceLocation)
        }
    }

    /// A 400 × 800 view over a 600 × 800 photo shows its middle 400.
    @Test func aSidewaysCameraPhotoIsCutInTheUprightPicture() throws {
        let photo = try sideways(CGSize(width: 600, height: 800))
        #expect(photo.size == CGSize(width: 600, height: 800))
        #expect(try color(photo, x: 0.5, y: 0.97) == [1, 0, 0], "its stored pixels really are sideways")
        let shown = EquipmentPhoto.asShown(CapturedLabel(requestID: UUID(), image: photo,
                                                         shownIn: CGSize(width: 400, height: 800)))
        #expect(shown.size == CGSize(width: 400, height: 800))
        try expectTheMiddle(shown)
    }

    @Test func aPhotoWithAScaleKeepsItsPixels() throws {
        let shown = EquipmentPhoto.asShown(CapturedLabel(requestID: UUID(), image: picture(CGSize(width: 300, height: 400), scale: 2),
                                                         shownIn: CGSize(width: 200, height: 400)))
        #expect(shown.size == CGSize(width: 200, height: 400))
        #expect(shown.cgImage?.width == 400)
        try expectTheMiddle(shown)
    }

    /// What is sent is made from the cut photo: its shape, not the camera's.
    @Test func theJPEGSentHasTheShownShape() throws {
        let shown = EquipmentPhoto.asShown(CapturedLabel(requestID: UUID(), image: try sideways(CGSize(width: 600, height: 800)),
                                                         shownIn: CGSize(width: 400, height: 800)))
        let sent = try #require(EquipmentPhoto.jpeg(shown).flatMap(UIImage.init(data:)))
        #expect(sent.size == CGSize(width: 400, height: 800))
        #expect(try color(sent, x: 0.02, y: 0.5) == [0, 1, 0])
    }

    /// Not from a preview (or a preview with no size): left as it is.
    @Test func withoutAPreviewNothingIsCut() {
        let photo = picture(CGSize(width: 60, height: 80))
        #expect(EquipmentPhoto.asShown(CapturedLabel(requestID: UUID(), image: photo)) === photo)
        let noView = EquipmentPhoto.asShown(CapturedLabel(requestID: UUID(), image: photo, shownIn: .zero))
        #expect(noView.size == photo.size)
    }

    /// Scan Food maps its own box into the full photo: the capture it gets is never cut.
    @Test func theCaptureItselfKeepsTheFullPhoto() {
        let photo = picture(CGSize(width: 60, height: 80))
        #expect(CapturedLabel(requestID: UUID(), image: photo, shownIn: CGSize(width: 10, height: 80)).image === photo)
    }
}

/// codex-review-01 #1: the sheet gives up on a slow photo after ten seconds and lets the user tap again; the first one
/// may still arrive. Tap A, then tap B (another machine, another preview size): only B's own photo answers B.
@MainActor
struct ShutterInFlightTests {
    private let a = UUID(), b = UUID()
    private let sizeA = CGSize(width: 10, height: 20), sizeB = CGSize(width: 30, height: 40)

    private final class Heard {
        var photos: [CapturedLabel] = []
        var failures: [UUID?] = []
    }

    private func twoTaps() -> (LabelCameraController, Heard) {
        let controller = LabelCameraController(), heard = Heard()
        controller.onPhoto = { heard.photos.append($0) }
        controller.onFailure = { id, _ in heard.failures.append(id) }
        controller.begin(a, photoID: 1, shownIn: sizeA)
        controller.begin(b, photoID: 2, shownIn: sizeB)
        return (controller, heard)
    }

    @Test func aLatePhotoIsNotTakenForTheNextTap() {
        let (controller, heard) = twoTaps()
        controller.finish(photoID: 1, image: UIImage(), failure: nil)
        #expect(heard.photos.isEmpty && heard.failures.isEmpty)
        let image = UIImage()
        controller.finish(photoID: 2, image: image, failure: nil)
        #expect(heard.photos.map(\.requestID) == [b])
        #expect(heard.photos.first?.image === image)
        #expect(heard.photos.first?.shownIn == sizeB)
        #expect(heard.failures.isEmpty)
    }

    @Test func aLateFailureDoesNotFailTheNextTap() {
        let (controller, heard) = twoTaps()
        controller.finish(photoID: 1, image: nil, failure: "late")
        #expect(heard.failures.isEmpty)
        controller.finish(photoID: 2, image: UIImage(), failure: nil)
        #expect(heard.photos.map(\.requestID) == [b])
    }

    @Test func aTapIsAnsweredOnce_andItsFailureIsItsOwn() {
        let (controller, heard) = twoTaps()
        controller.finish(photoID: 2, image: nil, failure: nil)
        controller.finish(photoID: 2, image: UIImage(), failure: nil)
        #expect(heard.failures == [b] && heard.photos.isEmpty)
    }

    @Test func nothingAnswersAfterTheCameraStops() {
        let (controller, heard) = twoTaps()
        controller.stop()
        controller.finish(photoID: 2, image: UIImage(), failure: nil)
        #expect(heard.photos.isEmpty && heard.failures.isEmpty)
    }
}
