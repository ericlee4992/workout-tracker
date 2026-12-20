import SwiftUI
import UIKit

/// Test-only camera: the Simulator has none, so in Scan Machine's fixture (`TerraAccess.fixture`) this shows a drawn
/// scene as the real preview would (aspect fill) and answers the shutter through the same callback, with the same
/// full photo and preview size — so the cut to what was shown (D99) runs in the Simulator too.
struct ScanFixtureCamera: View {
    var captureRequest: UUID?
    var onPhoto: (CapturedLabel) -> Void

    var body: some View {
        GeometryReader { geo in
            Color.black
                .overlay { Image(uiImage: ScanFixture.scene).resizable().scaledToFill() }
                .clipped()
                .accessibilityHidden(true)
                // Its own element, so the frame a test reads is the preview's, not the overflowing picture's.
                .overlay { Color.clear.accessibilityElement().accessibilityIdentifier("scanFixtureCamera") }
                .onChange(of: captureRequest) { _, request in
                    guard let request else { return }
                    onPhoto(CapturedLabel(requestID: request, image: ScanFixture.scene, shownIn: geo.size))
                }
        }
    }
}

/// The fixture's pictures: `scene`, what the fixture camera sees, and `image()`, the name plate `LabelCrop`'s unit
/// tests cut. (Its own launch flag, `-uiTestScanFixture`, drove the on-device label reader removed in tester
/// feedback 01, D88.)
enum ScanFixture {
    /// The rendered plate's own edges as a framing box (Vision region,
    /// bottom-left origin): `plate` above, normalised on the canvas.
    static let plateRegion = CGRect(x: 0.1, y: 0.1875, width: 0.8, height: 0.625)

    /// A rendered name plate for a model the seeded catalog really contains,
    /// on a dark canvas around it — so the plate's box is a BOX: inset enough
    /// that `LabelCrop`'s margin still leaves canvas out (codex-review-05b; its
    /// unit tests crop this image).
    static func image() -> UIImage {
        let canvas = CGSize(width: 2_000, height: 800)
        let plate = CGRect(x: 200, y: 150, width: 1_600, height: 500)
        return UIGraphicsImageRenderer(size: canvas).image { context in
            UIColor.darkGray.setFill()
            context.fill(CGRect(origin: .zero, size: canvas))
            UIColor.white.setFill()
            context.fill(plate)
            draw("LIFE FITNESS", in: canvas, y: plate.minY + 60, fontSize: 64)
            draw("Insignia Series Chest Press", in: canvas, y: plate.minY + 200, fontSize: 88)
            draw("MAX 300 LB", in: canvas, y: plate.minY + 380, fontSize: 40)
        }
    }

    /// A 3:4 camera photo of a machine with its name plate, and an orange post along each side: a portrait phone's
    /// preview cuts the sides off, so the posts are in the full photo and never on the screen — orange in a later
    /// step means the photo was not cut to what was shown (`FloodlightScanUITests`).
    static let scene: UIImage = {
        let size = CGSize(width: 1_512, height: 2_016)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: size, format: format).image { context in
            func fill(_ color: UIColor, _ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat) {
                color.setFill()
                context.fill(CGRect(x: x, y: y, width: width, height: height))
            }
            // A white wall and a pale floor: the hardest background for the white controls.
            fill(UIColor(white: 0.97, alpha: 1), 0, 0, size.width, 1_560)
            fill(UIColor(white: 0.85, alpha: 1), 0, 1_560, size.width, 456)
            fill(postColor, 0, 0, postWidth, size.height)
            fill(postColor, size.width - postWidth, 0, postWidth, size.height)
            // The machine: frame, weight stack, seat.
            let steel = UIColor(white: 0.16, alpha: 1)
            fill(steel, 360, 380, 60, 1_260)
            fill(steel, 1_092, 380, 60, 1_260)
            fill(steel, 360, 380, 792, 60)
            fill(steel, 320, 1_600, 872, 60)
            for row in 0..<9 { fill(UIColor(white: 0.26, alpha: 1), 900, 900 + CGFloat(row) * 72, 170, 60) }
            fill(UIColor(white: 0.10, alpha: 1), 480, 820, 130, 420)
            fill(UIColor(white: 0.10, alpha: 1), 480, 1_240, 330, 110)
            // Its name plate.
            fill(UIColor(white: 0.75, alpha: 1), 436, 500, 640, 230)
            draw("LIFE FITNESS", in: size, y: 530, fontSize: 60)
            draw("Insignia Series Chest Press", in: size, y: 630, fontSize: 42)
        }
    }()

    static let postColor = UIColor(red: 1, green: 0.5, blue: 0, alpha: 1)
    /// Narrower than what any supported phone's preview cuts from each side of a 3:4 photo.
    static let postWidth: CGFloat = 120

    private static func draw(_ text: String, in size: CGSize, y: CGFloat, fontSize: CGFloat) {
        let font = UIFont.systemFont(ofSize: fontSize, weight: .semibold)
        let string = NSAttributedString(
            string: text, attributes: [.font: font, .foregroundColor: UIColor.black])
        string.draw(at: CGPoint(x: (size.width - string.size().width) / 2, y: y))
    }
}
