import CoreGraphics
import Foundation
import ImageIO
import Vision

/// Machine updates 06 (D104): the text the phone itself reads in a scanned photo — the app's own evidence for "sure",
/// independent of the AI (whose text fields saw the machine list and could echo it). On the phone, nothing sent.
enum PhotoText {
    /// The lines of text recognised in the JPEG, most confident reading of each; empty when none or the image cannot
    /// be read (then a scan is never "sure" — the choice list is the safe side).
    static func lines(in jpeg: Data) async -> [String] {
        guard let source = CGImageSourceCreateWithData(jpeg as CFData, nil),
              let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else { return [] }
        return await Task.detached(priority: .userInitiated) { recognise(image) }.value
    }

    private static func recognise(_ image: CGImage) -> [String] {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        // Makers' and models' names are not dictionary words: no correction toward one.
        request.usesLanguageCorrection = false
        request.recognitionLanguages = ["en-US"]
        do {
            try VNImageRequestHandler(cgImage: image, options: [:]).perform([request])
        } catch {
            return []
        }
        return (request.results ?? []).compactMap { $0.topCandidates(1).first?.string }
    }

    /// The words of `lines` as the decision compares them (`MachineRecognition.words`).
    static func words(_ lines: [String]) -> Set<String> {
        lines.reduce(into: Set<String>()) { $0.formUnion(MachineRecognition.words($1)) }
    }
}
