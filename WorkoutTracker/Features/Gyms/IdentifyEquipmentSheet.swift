import SwiftUI
import SwiftData
import UIKit

/// One photograph, one AI request through the app's server (D56, D60), then the machine's three answers filled in.
///
/// Floodlight redesign ticket 07: one "Scan Machine" sheet driven by its step — consent (before
/// the camera, user decision 2) → sign in (ticket 06) → camera → identifying → error / result → added.
/// Scan unknown machine 01 (D96): the result is always the editable Exercise / Model / Category screen and the sheet
/// always saves the machine itself (one save, `MachineCreation`). From the gym page and AI routine setup it then shows
/// the Added step; from New Machine (`onAdded`) it hands the machine back — in a workout, to be logged — and closes.
struct IdentifyEquipmentSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(\.look) private var look
    @Query(sort: \Exercise.name) private var exercises: [Exercise]
    @Query private var models: [EquipmentModel]
    @AppStorage(TerraAccess.photoConsentKey) private var consent = false
    @Environment(AccountStore.self) private var account
    /// The gym the machine is saved at.
    var gym: Gym
    /// What New Machine already had (typed answers, its unit): the scan fills only what it left empty.
    var seed: MachineDraft
    var defaultUnit: WeightUnit?
    var commitTitle: String
    /// From New Machine: the saved machine and its exercises (the first is the one a workout logs, reporting its own
    /// failure), then the sheet closes. Nil: the Added step.
    var onAdded: ((MachineInstance, [Exercise]) -> Void)?
    /// "Type it in instead" (signed out, error): the gym page hands over to New Machine; from the form, back to it.
    var onManual: (() -> Void)?
    /// New Machine's Add attempt: a machine this scan saved (but could not hand back or log) is the one the form's own
    /// Add then uses — never a second machine after Cancel here.
    var sharedAttempt: Binding<MachineAddAttempt>?

    @State private var signingIn = false
    @State private var showingLibrary = false
    @State private var started = false
    @State private var captureID: UUID?
    @State private var work: Task<Void, Never>?
    @State private var requestID: UUID?
    @State private var busy = false
    /// Why the camera cannot take a photo (shown on the camera step).
    @State private var cameraNotice: String?
    /// Why identification failed (the error step, beside the photo).
    @State private var identifyError: String?
    @State private var photo: UIImage?
    /// The AI's answer (what it read) and the answers it filled in, which the user edits.
    @State private var answer: EquipmentIdentification?
    @State private var draft = MachineDraft()
    /// The sheet's own Add attempt (the gym page); New Machine shares its own instead (`sharedAttempt`).
    @State private var ownAttempt = MachineAddAttempt()
    @State private var added: MachineInstance?
    @State private var saveFailure: String?
    @State private var torch = false
    @State private var shutterTaps = 0

    @FocusState private var focusedField: MachineDraftField?

    /// Saves the machine at `gym`. `onAdded` nil (the gym page, AI routine setup): the Added step follows.
    init(addingTo gym: Gym, seed: MachineDraft = MachineDraft(), defaultUnit: WeightUnit? = nil,
         commitTitle: String? = nil, onAdded: ((MachineInstance, [Exercise]) -> Void)? = nil,
         onManual: (() -> Void)? = nil, sharedAttempt: Binding<MachineAddAttempt>? = nil) {
        self.gym = gym
        self.seed = seed
        self.defaultUnit = defaultUnit
        self.commitTitle = commitTitle ?? "Add to \(gym.name)"
        self.onAdded = onAdded
        self.onManual = onManual
        self.sharedAttempt = sharedAttempt
    }

    enum Step: Hashable { case consent, signIn, camera, identifying, error, result, added }

    private var step: Step {
        if !consent && !TerraAccess.bypassesConsent { return .consent }
        if !TerraAccess.ready(account) { return .signIn }
        if added != nil { return .added }
        if busy { return .identifying }
        if identifyError != nil { return .error }
        if answer != nil { return .result }
        return .camera
    }

    var body: some View {
        NavigationStack {
            ZStack {
                switch step {
                case .consent:
                    ScanConsentStep(onCancel: close) {
                        consent = true
                        start()
                    }
                    .transition(stepTransition)
                case .signIn:
                    ScanSignInStep(onCancel: close, onSignIn: { signingIn = true }, onManual: chooseManually)
                        .transition(stepTransition)
                case .camera:
                    ScanCameraStep(gymName: gym.name, machineCount: machineCount, started: started,
                                   notice: cameraNotice, captureID: captureID, torch: $torch,
                                   onCancel: close, onShutter: shutter, onLibrary: { showingLibrary = true },
                                   onPhoto: { captured in
                                       guard captureID == captured.requestID else { return }
                                       captureID = nil; work?.cancel(); identify(EquipmentPhoto.asShown(captured))
                                   },
                                   onFailure: { id, message in
                                       // Camera teardown after a photo must not cancel the AI request or overwrite its result.
                                       guard !busy, answer == nil else { return }
                                       if let id, id != captureID { return }
                                       captureID = nil; work?.cancel(); cameraNotice = message
                                   })
                    .transition(stepTransition)
                case .identifying:
                    ScanIdentifyingStep(photo: photo, onCancel: close, onRetake: reset)
                        .transition(stepTransition)
                case .error:
                    ScanErrorStep(photo: photo, message: identifyError ?? "", onCancel: close,
                                  onRetake: reset, onManual: chooseManually)
                        .transition(stepTransition)
                case .result:
                    if let answer {
                        ScanResultStep(draft: $draft, answer: answer, photo: photo, gym: gym,
                                       commitTitle: machineSaved ? "Try Again" : commitTitle, locked: machineSaved,
                                       exercises: exerciseOptions, saveFailure: saveFailure, focus: $focusedField,
                                       onCancel: close, onRetake: reset, onCommit: commit)
                        .transition(stepTransition)
                    }
                case .added:
                    if let added {
                        ScanAddedStep(machine: added, photo: photo, gymName: gym.name, machineCount: machineCount,
                                      exerciseNames: names(of: added.supportedExerciseIDs),
                                      onDone: { dismiss() }, onScanAnother: scanAnother)
                        .transition(stepTransition)
                    }
                }
            }
            .animation(stepAnimation, value: step)
            .toolbar(.hidden, for: .navigationBar)
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") { focusedField = nil }.accessibilityIdentifier("dismissEquipmentKeyboard")
                }
            }
        }
        .lookSheetGround()
        .presentationBackground(step == .camera ? Color.black : look.groundSheet)
        .interactiveDismissDisabled(step == .result || step == .identifying)
        .sheet(isPresented: $signingIn, onDismiss: { start() }) { AccountSignInSheet() }
        .sheet(isPresented: $showingLibrary) {
            ImagePicker(source: .photoLibrary) { image in
                showingLibrary = false
                if let image { identify(image) }
            }
        }
        .onAppear { if consent || TerraAccess.bypassesConsent { start() } }
        .onDisappear { cancel() }
        // Signed out or another session meanwhile: a request still out is abandoned, not shown later.
        .onChange(of: account.token) { _, _ in if busy { cancel(); photo = nil } }
        .onChange(of: consent) { _, allowed in if !allowed { cancel(); answer = nil } }
        .sensoryFeedback(.success, trigger: added?.id)
    }

    private var stepAnimation: Animation {
        UIAccessibility.isReduceMotionEnabled ? .easeInOut(duration: 0.2) : .spring(response: 0.5, dampingFraction: 0.86)
    }

    /// Out first, then in: the old step's pinned buttons never sit under the new step's.
    private var stepTransition: AnyTransition {
        if UIAccessibility.isReduceMotionEnabled { return .opacity.animation(.easeInOut(duration: 0.18)) }
        return .asymmetric(insertion: .opacity.animation(.easeOut(duration: 0.3).delay(0.08)),
                           removal: .opacity.animation(.easeIn(duration: 0.1)))
    }

    /// The machine is saved but could not be handed back: the answers are locked and the command retries it.
    private var machineSaved: Bool { (sharedAttempt?.wrappedValue ?? ownAttempt).created != nil }

    private var machineCount: Int {
        (gym.machines ?? []).filter { !$0.archived }.count
    }

    private func names(of ids: [UUID]) -> [String] {
        ids.compactMap { id in exercises.first { $0.id == id }?.name }
    }

    // MARK: Answers

    private var seededNames: [String] { exercises.filter(\.isSeeded).map(\.name) }

    private var exerciseOptions: [ExerciseNameOption] { ExerciseNameOption.options(from: exercises) }

    /// The AI's answer as the screen's answers, then what New Machine already had for anything the scan left empty.
    private func filledDraft(from answer: EquipmentIdentification) -> MachineDraft {
        let match = MachineDraft.catalogMatch(for: answer, among: models, exerciseNames: seededNames)
        let names = Dictionary(exercises.map { ($0.id, $0.name) }, uniquingKeysWith: { first, _ in first })
        var filled = MachineDraft.from(answer, catalogMatch: match, exerciseNames: names)
        if filled.trimmedModel.isEmpty { filled.model = seed.model }
        if filled.filledRows.isEmpty, !seed.filledRows.isEmpty { filled.exercises = seed.exercises }
        if filled.equipmentType == nil { filled.equipmentType = seed.equipmentType }
        return filled
    }

    // MARK: Actions

    private func close() {
        cancel()
        dismiss()
    }

    private func chooseManually() {
        cancel()
        dismiss()
        onManual?()
    }

    /// D96: one save of the machine and any new exercise; a failure keeps every answer, and Add again reuses a machine
    /// already saved (the hand-back or the workout's log failed after it).
    private func commit() {
        guard draft.canSave else { return }
        focusedField = nil
        let gymID = gym.id
        let unit = defaultUnit
        let draft = draft
        // D103: the photo on screen now (after any Retake) is the one kept; a machine already saved (Try Again) keeps
        // the one it was saved with — `create` does not run again.
        let shown = photo
        var attempt = sharedAttempt?.wrappedValue ?? ownAttempt
        // The attempt is written back whatever happens: a machine saved before a failure is the one Add uses next.
        defer { if let sharedAttempt { sharedAttempt.wrappedValue = attempt } else { ownAttempt = attempt } }
        do {
            let machine = try attempt.run(
                create: { try MachineCreation.create(draft, at: gymID, defaultUnit: unit,
                                                  photo: try EquipmentPhoto.keptData(for: shown),
                                                  in: modelContext.container) },
                then: { created -> MachineInstance in
                    // UI tests only: the machine is saved but cannot be handed back, so the locked answers show.
                    if TerraAccess.fixture, ProcessInfo.processInfo.arguments.contains("-uiTestTerraHandBackFails") {
                        throw CocoaError(.fileReadUnknown)
                    }
                    let (machine, exercises) = try MachineCreation.resolve(created, in: modelContext)
                    onAdded?(machine, exercises)
                    return machine
                })
            saveFailure = nil
            if onAdded != nil { dismiss() } else { withAnimation(stepAnimation) { added = machine } }
        } catch {
            saveFailure = MachineCreation.failureText(error, saved: attempt.created != nil)
        }
    }

    private func scanAnother() {
        ownAttempt = MachineAddAttempt()  // the machine before was saved and shown: the next is a new one
        withAnimation(stepAnimation) {
            added = nil
            reset()
        }
    }

    private func start() {
        started = true
        if !TerraAccess.fixture { cameraNotice = CaptureAvailability.resolve().reason }
    }
    private func cancel() { work?.cancel(); work = nil; requestID = nil; captureID = nil; busy = false }
    private func reset() {
        cancel(); answer = nil; draft = MachineDraft(); cameraNotice = nil; identifyError = nil; photo = nil
        saveFailure = nil
        start()
    }
    private func shutter() {
        shutterTaps += 1
        let id = UUID(); captureID = id
        work = Task {
            try? await Task.sleep(for: .seconds(10))
            guard !Task.isCancelled, captureID == id else { return }
            captureID = nil; cameraNotice = "The camera did not return a photo. Try again."
        }
    }
    private func identify(_ image: UIImage) {
        guard consent || TerraAccess.bypassesConsent else { return }
        cancel(); busy = true; cameraNotice = nil; identifyError = nil
        photo = image
        let id = UUID(); requestID = id
        let jpeg = EquipmentPhoto.jpeg(image)
        let candidates = exercises.filter(\.isSeeded).map { (id: $0.id, name: $0.name, loadType: $0.loadType.rawValue) }
        let client = TerraAccess.client(account)
        // The reply belongs to this session: one that ends or is replaced meanwhile drops it (codex-review-06-app F2).
        let session = AISessionBinding.bind(account)
        let allowed = Set(exercises.filter(\.isSeeded).map(\.id))
        let fixtureID = exercises.first { $0.name == "Seated Chest Press" }?.id ?? exercises.first?.id
        let fixtureAllowed = Set(exercises.map(\.id))
        // A cable station's six exercises (D101's drawing), by their seeded names, in this order.
        let stationIDs = ["Seated Row", "Cable Crossover", "Lat Pulldown", "Low Row", "Triceps Pushdown", "Machine Biceps Curl"]
            .compactMap { name in exercises.first { $0.isSeeded && $0.name == name }?.id }
        work = Task {
            do {
                let answer: EquipmentIdentification
                if TerraAccess.fixture {
                    try await TerraAccess.fixtureDelay()
                    let flags = ProcessInfo.processInfo.arguments
                    let proposed = fixtureID.map { [$0] } ?? []
                    let fixture: EquipmentIdentification
                    if flags.contains("-uiTestTerraUncertain") {
                        fixture = EquipmentIdentification(identity: "uncertain", label: "", manufacturer: "", modelName: "", visibleText: "", exerciseIDs: [], equipmentType: "unknown")
                    } else if flags.contains("-uiTestTerraSpecific") || flags.contains("-uiTestTerraAmbiguous") {
                        fixture = EquipmentIdentification(identity: "specific", label: "Chest press", manufacturer: "Life Fitness", modelName: "Insignia Series Chest Press", visibleText: "Life Fitness Insignia Series Chest Press", exerciseIDs: proposed, equipmentType: "selectorized")
                    } else if flags.contains("-uiTestTerraStation") {
                        // Machine updates 03: a cable station — several exercises, a maker and model the catalog lacks.
                        fixture = EquipmentIdentification(identity: "specific", label: "Cable station", manufacturer: "Technogym", modelName: "Selection 900 Pulley", visibleText: "TECHNOGYM Selection 900", exerciseIDs: stationIDs, equipmentType: "cable")
                    } else if flags.contains("-uiTestTerraNewModel") {
                        fixture = EquipmentIdentification(identity: "specific", label: "Chest press", manufacturer: "Fixture Brand", modelName: "Printed Test Press", visibleText: "Fixture Brand Printed Test Press", exerciseIDs: proposed, equipmentType: "plateLoaded")
                    } else if flags.contains("-uiTestTerraMakerOnly") {
                        // D96: a maker read on the frame, no model — it prefills Model.
                        fixture = EquipmentIdentification(identity: "specific", label: "Chest press", manufacturer: "Life Fitness", modelName: "", visibleText: "LIFE FITNESS", exerciseIDs: proposed, equipmentType: "selectorized")
                    } else {
                        fixture = EquipmentIdentification(identity: "generic", label: "Chest press", manufacturer: "", modelName: "", visibleText: "", exerciseIDs: proposed, equipmentType: "selectorized")
                    }
                    answer = try fixture.validated(allowed: fixtureAllowed)
                } else {
                    guard let client else { throw AIServerError.signedOut }
                    guard let jpeg else { throw AIServerError.invalid }
                    let data = try await client.complete(.scanMachine,
                                                         json: AIServerClient.scanBody(exercises: candidates, jpeg: jpeg))
                    answer = try JSONDecoder().decode(EquipmentIdentification.self, from: data).validated(allowed: allowed)
                }
                guard !Task.isCancelled, requestID == id, session.isCurrent() else { return }
                draft = filledDraft(from: answer); self.answer = answer
                saveFailure = nil; busy = false
            } catch {
                guard !Task.isCancelled, requestID == id, session.isCurrent() else { return }
                // Refused session: signed out, so the sheet shows its sign-in step (the client's 401 does the same).
                // No error is kept for it: once signed in again the camera is ready (codex-review-06-app-c C2).
                if case AIServerError.signedOut = error, let refused = session.token {
                    account.invalidate(token: refused)
                    busy = false; photo = nil
                    return
                }
                identifyError = error.localizedDescription; busy = false
            }
        }
    }

}

/// Upright pixel rendering deliberately strips the original EXIF/GPS metadata.
enum EquipmentPhoto {
    /// The camera's photo cut to what the preview showed at the shutter (D99): the picture sent, and shown from then
    /// on. The controls drawn over the preview do not count as cut off. Drawn upright, so the cut is in the photo as
    /// the user saw it, never in the sensor's sideways pixels.
    static func asShown(_ captured: CapturedLabel) -> UIImage {
        let image = captured.image
        guard let shownIn = captured.shownIn else { return image }
        let region = LabelFramingBox.visibleRegion(viewSize: shownIn, imageSize: image.size)
        let size = CGSize(width: image.size.width * region.width, height: image.size.height * region.height)
        guard size.width >= 1, size.height >= 1 else { return image }
        let format = UIGraphicsImageRendererFormat(); format.scale = image.scale; format.opaque = true
        return UIGraphicsImageRenderer(size: size, format: format).image { _ in
            image.draw(at: CGPoint(x: -image.size.width * region.minX, y: -image.size.height * region.minY))
        }
    }

    static func jpeg(_ image: UIImage) -> Data? {
        render(image, longSide: 1568, quality: 0.85)
    }

    /// Redrawn upright at most `longSide` pixels: the new pixels carry none of the original's EXIF or GPS metadata.
    static func render(_ image: UIImage, longSide: CGFloat, quality: CGFloat) -> Data? {
        guard image.size.width > 0, image.size.height > 0 else { return nil }
        let scale = min(1, longSide / max(image.size.width, image.size.height))
        let format = UIGraphicsImageRendererFormat(); format.scale = 1; format.opaque = true
        let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        return UIGraphicsImageRenderer(size: size, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }.jpegData(compressionQuality: quality)
    }
}
