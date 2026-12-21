import AVFoundation
import SwiftUI
import UIKit

/// A still from the shutter, with the tap it answers. (It also carried the framing box's region for the on-device
/// label reader; that reader was removed in tester feedback 01, D88, and Scan Food maps its own box.)
struct CapturedLabel {
    /// The shutter tap this still answers, so a late arrival cannot be
    /// mistaken for a newer request's (codex-review-03b).
    let requestID: UUID
    let image: UIImage
    /// The preview's size at the shutter tap. The preview fills it and cuts what overflows, while `image` is the full
    /// photo; Scan Machine cuts the photo to match (`EquipmentPhoto.asShown`, D99). Nil: not from a preview.
    var shownIn: CGSize? = nil
}

/// The shutter tap waiting for its photo. A photo, or a failure, answers the tap it was taken for and no other: the
/// sheet gives up on a slow one and lets the user tap again, and that one may still arrive first — it must not be taken
/// for the new tap's, with the new tap's preview size (codex-review-01 #1).
struct ShutterInFlight {
    private var tap: (photoID: Int64, request: UUID, shownIn: CGSize)?

    var isEmpty: Bool { tap == nil }

    /// `photoID` is the capture settings' `uniqueID`, which the photo carries back.
    mutating func begin(photoID: Int64, request: UUID, shownIn: CGSize) { tap = (photoID, request, shownIn) }

    /// The tap this photo answers, once; nil for a photo of an earlier tap, which leaves the waiting one waiting.
    mutating func answer(photoID: Int64) -> (request: UUID, shownIn: CGSize)? {
        guard let tap, tap.photoID == photoID else { return nil }
        self.tap = nil
        return (tap.request, tap.shownIn)
    }

    mutating func clear() { tap = nil }
}

/// Scanner accuracy, ticket 03 — the camera as a viewfinder with a shutter.
///
/// The previous scanner read every video frame and settled when two
/// consecutive reads agreed on a top row whatever its score, so it settled on
/// half-read plates and kept resetting while the camera moved; the user
/// called it slow and asked to capture first. Now nothing is read until the
/// shutter: one still at the camera's photo resolution, focused on the
/// framing box at the tap. This view writes no photo anywhere (D34) — it exists
/// in memory until the caller sends or crops it; a caller may keep a copy (a
/// machine added from Scan Machine, D103; a logged meal, D82).
struct LabelCameraView: UIViewControllerRepresentable {
    /// Identifies the shutter tap the sheet wants honoured; nil = none. A
    /// fresh coordinator adopts the CURRENT value, so recreating the camera
    /// after "Scan again" never replays an old tap (codex-review-03).
    let captureRequest: UUID?
    let onPhoto: (CapturedLabel) -> Void
    /// The request that failed, or nil for a failure of the camera itself
    /// (configuration), which is not tied to any tap.
    let onFailure: (UUID?, String) -> Void
    let torchOn: Bool
    /// Nutrition N8: while set, product barcodes (EAN-13 — UPC-A reads as one —, EAN-8, UPC-E) whose outline lies in
    /// this band of the view are reported to `onBarcode`; nil reads none (Scan Machine, a meal, a label).
    var barcodeBand: CGRect? = nil
    var onBarcode: ((String, AVMetadataObject.ObjectType) -> Void)? = nil

    func makeCoordinator() -> Coordinator { Coordinator(honoured: captureRequest) }

    func makeUIViewController(context: Context) -> LabelCameraController {
        let controller = LabelCameraController()
        controller.onPhoto = onPhoto
        controller.onFailure = onFailure
        return controller
    }

    func updateUIViewController(_ controller: LabelCameraController, context: Context) {
        controller.onPhoto = onPhoto
        controller.onFailure = onFailure
        controller.onBarcode = onBarcode
        controller.setBarcodeBand(barcodeBand)
        controller.setTorch(torchOn)
        if let request = captureRequest, request != context.coordinator.honoured {
            context.coordinator.honoured = request
            controller.capture(request)
        }
    }

    static func dismantleUIViewController(_ controller: LabelCameraController, coordinator: Coordinator) {
        controller.stop()
    }

    final class Coordinator {
        var honoured: UUID?
        init(honoured: UUID?) { self.honoured = honoured }
    }
}

/// Owns the capture session, the preview and the photo output.
final class LabelCameraController: UIViewController {
    var onPhoto: ((CapturedLabel) -> Void)?
    var onFailure: ((UUID?, String) -> Void)?
    var onBarcode: ((String, AVMetadataObject.ObjectType) -> Void)?

    private let session = AVCaptureSession()
    /// N8: barcodes, only while a band is set (`setBarcodeBand`). Its delegate runs on the main queue.
    private let metadataOutput = AVCaptureMetadataOutput()
    private var barcodeBand: CGRect?
    static let barcodeTypes: [AVMetadataObject.ObjectType] = [.ean13, .ean8, .upce]
    private let sessionQueue = DispatchQueue(label: "machine-label-scan.session")
    private let photoOutput = AVCapturePhotoOutput()
    private var previewLayer: AVCaptureVideoPreviewLayer?
    private var device: AVCaptureDevice?
    /// The shutter tap in flight. Main queue.
    private(set) var inFlight = ShutterInFlight()
    /// The one-shot focus is observed as a STARTED-then-SETTLED transition:
    /// `isAdjustingFocus` / `isAdjustingExposure` are current state, not a
    /// promise, and read false in the instant before the cycle begins
    /// (codex-review-03b, 03c). Up to `focusStartBudget` is allowed for the
    /// cycle to start (a lens already on target may never adjust), and up to
    /// `focusBudget` in total for it to settle; then the photo is taken anyway.
    private let focusStartBudget: TimeInterval = 0.3
    private let focusBudget: TimeInterval = 1.0
    private let focusPoll: TimeInterval = 0.03
    /// Bumped by `stop()` ON THE SESSION QUEUE, and only ever read there, so a
    /// focus wait from an earlier generation does nothing when it wakes and a
    /// dismissed sheet never takes a photo (codex-review-03c: the first cut
    /// bumped it on main and raced the read).
    private var generation = 0

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        configureSession()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        previewLayer?.frame = view.bounds
    }

    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        stop()
    }

    // MARK: - Session

    private func configureSession() {
        guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back) else {
            onFailure?(nil, "This device has no usable camera.")
            return
        }
        self.device = device

        let layer = AVCaptureVideoPreviewLayer(session: session)
        layer.videoGravity = .resizeAspectFill
        layer.frame = view.bounds
        view.layer.addSublayer(layer)
        previewLayer = layer

        sessionQueue.async { [weak self] in
            guard let self else { return }
            session.beginConfiguration()
            session.sessionPreset = .photo
            do {
                let input = try AVCaptureDeviceInput(device: device)
                guard session.canAddInput(input) else { throw NSError(domain: "scan", code: 1) }
                session.addInput(input)
                guard session.canAddOutput(photoOutput) else { throw NSError(domain: "scan", code: 2) }
                session.addOutput(photoOutput)
                // N8: optional — a camera without metadata output still takes photos.
                if session.canAddOutput(metadataOutput) {
                    session.addOutput(metadataOutput)
                    metadataOutput.setMetadataObjectsDelegate(self, queue: .main)
                }
            } catch {
                session.commitConfiguration()
                DispatchQueue.main.async {
                    self.onFailure?(nil, "Could not open the camera: \(error.localizedDescription)")
                }
                return
            }
            // Portrait-only app: preview and photo are both presented upright.
            // The photo's pixels stay in sensor orientation with an EXIF tag,
            // which `UIImage(data:)` carries, so callers get the UPRIGHT image.
            for connection in [photoOutput.connection(with: .video), layer.connection].compactMap({ $0 })
            where connection.isVideoRotationAngleSupported(90) {
                connection.videoRotationAngle = 90
            }
            // Text at arm's length on a name plate is close-focus work.
            try? device.lockForConfiguration()
            if device.isFocusModeSupported(.continuousAutoFocus) { device.focusMode = .continuousAutoFocus }
            if device.isAutoFocusRangeRestrictionSupported { device.autoFocusRangeRestriction = .near }
            device.unlockForConfiguration()
            session.commitConfiguration()
            session.startRunning()
            DispatchQueue.main.async { self.applyBarcodeTypes() }
        }
    }

    /// The shutter: a one-shot focus and exposure on the box, then one still.
    func capture(_ request: UUID) {
        guard view.bounds.width > 0, view.bounds.height > 0, let previewLayer else {
            onFailure?(request, "The camera is not ready yet.")
            return
        }
        let box = LabelFramingBox.rect(in: view.bounds.size)
        let point = previewLayer.captureDevicePointConverted(fromLayerPoint: CGPoint(x: box.midX, y: box.midY))
        let settings = AVCapturePhotoSettings()
        settings.flashMode = .off  // the torch is the only light in a gym
        begin(request, photoID: settings.uniqueID, shownIn: view.bounds.size)
        sessionQueue.async { [weak self] in
            guard let self, session.isRunning, session.outputs.contains(photoOutput) else {
                DispatchQueue.main.async {
                    self?.finish(photoID: settings.uniqueID, image: nil, failure: "The camera is not running.")
                }
                return
            }
            let generation = self.generation
            focusOnce(at: point)
            let started = Date()
            waitForFocus(
                started: started, sawAdjusting: false
            ) { [weak self] in
                // Re-checked at the last moment, on the session queue: the
                // sheet may have been dismissed (and the session stopped)
                // while the lens moved.
                guard let self, self.generation == generation, session.isRunning else { return }
                photoOutput.capturePhoto(with: settings, delegate: self)
            }
        }
    }

    /// One-shot focus and exposure at the box (ticket: "locked on the box on
    /// tap"); continuous mode resumes after the photo is taken.
    private func focusOnce(at point: CGPoint) {
        guard let device, (try? device.lockForConfiguration()) != nil else { return }
        if device.isFocusPointOfInterestSupported { device.focusPointOfInterest = point }
        if device.isFocusModeSupported(.autoFocus) { device.focusMode = .autoFocus }
        if device.isExposurePointOfInterestSupported { device.exposurePointOfInterest = point }
        if device.isExposureModeSupported(.autoExpose) { device.exposureMode = .autoExpose }
        device.unlockForConfiguration()
    }

    /// Polls on the session queue for the one-shot cycle to START and then
    /// SETTLE, then runs `then` on the session queue. Falls through when the
    /// cycle never starts within `focusStartBudget` (the lens was already on
    /// target) or has not settled by `focusBudget`.
    private func waitForFocus(started: Date, sawAdjusting: Bool, then: @escaping () -> Void) {
        guard let device else { then(); return }
        let adjusting = device.isAdjustingFocus || device.isAdjustingExposure
        let elapsed = Date().timeIntervalSince(started)
        let seen = sawAdjusting || adjusting
        if seen, !adjusting { then(); return }           // started, then settled
        if !seen, elapsed >= focusStartBudget { then(); return }  // never started
        if elapsed >= focusBudget { then(); return }     // still hunting: take it anyway
        sessionQueue.asyncAfter(deadline: .now() + focusPoll) { [weak self] in
            self?.waitForFocus(started: started, sawAdjusting: seen, then: then)
        }
    }

    private func resumeContinuousFocus() {
        guard let device, (try? device.lockForConfiguration()) != nil else { return }
        if device.isFocusModeSupported(.continuousAutoFocus) { device.focusMode = .continuousAutoFocus }
        if device.isExposureModeSupported(.continuousAutoExposure) { device.exposureMode = .continuousAutoExposure }
        device.unlockForConfiguration()
    }

    /// Main queue: the tap `capture` sent, then whatever comes back for it.
    func begin(_ request: UUID, photoID: Int64, shownIn: CGSize) {
        inFlight.begin(photoID: photoID, request: request, shownIn: shownIn)
    }

    func finish(photoID: Int64, image: UIImage?, failure: String?) {
        let answered = inFlight.answer(photoID: photoID)
        // Not while a newer tap is focusing: continuous focus would end its one-shot.
        if inFlight.isEmpty { sessionQueue.async { [weak self] in self?.resumeContinuousFocus() } }
        guard let answered else { return }  // stopped or superseded: nothing to report
        if let image, failure == nil {
            onPhoto?(CapturedLabel(requestID: answered.request, image: image, shownIn: answered.shownIn))
        } else {
            onFailure?(answered.request, failure ?? "The photo could not be read.")
        }
    }

    /// Main queue, like everything that touches `inFlight`.
    func stop() {
        inFlight.clear()
        setTorch(false)
        sessionQueue.async { [weak self] in
            guard let self else { return }
            generation += 1
            if session.isRunning { session.stopRunning() }
        }
    }

    /// N8: reads barcodes inside `band` (view coordinates), or none for nil. The types are switched on the session
    /// queue, after the configuration that added the output.
    func setBarcodeBand(_ band: CGRect?) {
        guard band != barcodeBand else { return }
        let wasOn = barcodeBand != nil
        barcodeBand = band
        guard wasOn != (band != nil) else { return }
        applyBarcodeTypes()
    }

    /// On main: the band's on/off, applied on the session queue — again once the session is configured, in case the
    /// band was set before the output was added.
    private func applyBarcodeTypes() {
        let on = barcodeBand != nil
        sessionQueue.async { [weak self] in
            guard let self, session.outputs.contains(metadataOutput) else { return }
            let available = metadataOutput.availableMetadataObjectTypes
            metadataOutput.metadataObjectTypes = on ? Self.barcodeTypes.filter(available.contains) : []
        }
    }

    func setTorch(_ on: Bool) {
        guard let device, device.hasTorch, device.isTorchAvailable else { return }
        sessionQueue.async {
            try? device.lockForConfiguration()
            device.torchMode = on ? .on : .off
            device.unlockForConfiguration()
        }
    }
}

extension LabelCameraController: AVCapturePhotoCaptureDelegate {
    func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: Error?) {
        // The encoded representation carries the orientation the photo was
        // taken at; `UIImage(data:)` keeps it, so the image arrives upright.
        let decoded = error == nil ? photo.fileDataRepresentation().flatMap(UIImage.init(data:)) : nil
        let failure = error.map { "Could not take the photo: \($0.localizedDescription)" }
        let photoID = photo.resolvedSettings.uniqueID
        DispatchQueue.main.async { self.finish(photoID: photoID, image: decoded, failure: failure) }
    }
}

extension LabelCameraController: AVCaptureMetadataOutputObjectsDelegate {
    /// N8: the first product code whose outline, as the preview shows it, lies inside the band — a code elsewhere in
    /// the picture (a neighbouring product) is not read.
    func metadataOutput(_ output: AVCaptureMetadataOutput, didOutput metadataObjects: [AVMetadataObject],
                        from connection: AVCaptureConnection) {
        guard let band = barcodeBand, let previewLayer else { return }
        for object in metadataObjects {
            guard let code = object as? AVMetadataMachineReadableCodeObject, let value = code.stringValue,
                  Self.barcodeTypes.contains(code.type),
                  let shown = previewLayer.transformedMetadataObject(for: code),
                  band.insetBy(dx: -12, dy: -12).contains(CGPoint(x: shown.bounds.midX, y: shown.bounds.midY))
            else { continue }
            onBarcode?(value, code.type)
            return
        }
    }
}
