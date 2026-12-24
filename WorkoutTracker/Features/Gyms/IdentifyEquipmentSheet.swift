import SwiftUI
import SwiftData
import UIKit

/// One photograph, one AI request through the app's server (D56, D60), then the machine's three answers filled in.
///
/// Floodlight redesign ticket 07: one "Scan Machine" sheet driven by its step — sign in (ticket 06) → camera →
/// identifying → error / result → added. No permission page comes first (D105, the user 2026-12-21: people using the
/// app already know a scan goes to OpenAI): the photo is sent when it is taken or chosen.
/// Scan unknown machine 01 (D96): the result is always the editable Exercise / Model / Category screen and the sheet
/// always saves the machine itself (one save, `MachineCreation`). From the gym page and AI routine setup it then shows
/// the Added step; from New Machine (`onAdded`) it hands the machine back — in a workout, to be logged — and closes.
///
/// Machine updates 06 (D104): with `matching` (and `MachineRecognition.isOn`) the gym's machines go with the photo
/// and the answer may be one of them — sure (logged in a workout, shown on a gym's page), a few choices, or new (the
/// result page, as before). See `MachineRecognition` for when it is sure.
struct IdentifyEquipmentSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(\.look) private var look
    @Query(sort: \Exercise.name) private var exercises: [Exercise]
    @Query private var models: [EquipmentModel]
    @Environment(AccountStore.self) private var account
    /// The gym the machine is saved at.
    var gym: Gym
    /// What New Machine already had (typed answers, its unit): the scan fills only what it left empty.
    var seed: MachineDraft
    /// What a workout's New Machine opened with: answers changed since are the user's and win over the scan's (D106). Nil
    /// elsewhere: `seed` only fills what the scan left empty.
    var seedStart: MachineDraft?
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
    /// D104: what a scan does with a machine the gym already has.
    var matching: ScanMatching = .off
    /// Not this one on a card: start on the choices, from what that scan already answered (nothing is asked again).
    var resume: ScanMatchNote?
    /// A workout's scan logged `entry` (with the card's note when it logged by itself, nil when the user picked).
    var onLogged: ((ExerciseEntry, ScanMatchNote?) -> Void)?
    /// The machine is already on a card in this workout: open that card rather than a second one.
    var onRevealEntry: ((ExerciseEntry) -> Void)?
    /// The way out to the gym's machine list, with the line saying why (nil: just the list). With `onManual` too (New
    /// Machine in a workout, a gym's page), a scan that cannot help goes back to typing; only the choices offer the list.
    var onPickFromList: ((String?) -> Void)?
    /// A gym's page: open the machine found (nil: Ask AI's step, where "Done" closes).
    var onOpenMachine: ((MachineInstance) -> Void)?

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
    // D104's state: the request the answer's numbers belong to, where it was asked, the phone's own reading of the
    // photo, whether it came from the camera, the choices on screen (nil: none), the machines said "not this one" to,
    // the machine found on a gym's page and the station whose exercise is being picked.
    @State private var scanRequest = MachineRecognition.Request.empty
    @State private var scope: MachineRecognition.Scope?
    @State private var readWords: Set<String> = []
    @State private var fromCamera = false
    @State private var choiceIDs: [UUID]?
    @State private var excluded: Set<UUID> = []
    @State private var found: MachineInstance?
    @State private var station: StationPick?
    @State private var choiceFailure: String?
    @State private var resumed = false
    @State private var logFailure: String?

    @FocusState private var focusedField: MachineDraftField?

    /// Saves the machine at `gym`. `onAdded` nil (the gym page, AI routine setup): the Added step follows.
    init(addingTo gym: Gym, seed: MachineDraft = MachineDraft(), seedStart: MachineDraft? = nil,
         defaultUnit: WeightUnit? = nil,
         commitTitle: String? = nil, onAdded: ((MachineInstance, [Exercise]) -> Void)? = nil,
         onManual: (() -> Void)? = nil, sharedAttempt: Binding<MachineAddAttempt>? = nil,
         matching: ScanMatching = .off, resume: ScanMatchNote? = nil,
         onLogged: ((ExerciseEntry, ScanMatchNote?) -> Void)? = nil, onRevealEntry: ((ExerciseEntry) -> Void)? = nil,
         onPickFromList: ((String?) -> Void)? = nil, onOpenMachine: ((MachineInstance) -> Void)? = nil) {
        self.gym = gym
        // A resumed scan has what its New Machine had, not this opening's (D106).
        self.seed = resume?.seed ?? seed
        self.seedStart = resume.map(\.seedStart) ?? seedStart
        self.defaultUnit = resume.map(\.defaultUnit) ?? defaultUnit
        self.commitTitle = commitTitle ?? (matching.workout != nil ? "Add and Log" : "Add to \(gym.name)")
        self.onAdded = onAdded
        self.onManual = onManual
        self.sharedAttempt = sharedAttempt
        self.matching = matching
        self.resume = resume
        self.onLogged = onLogged
        self.onRevealEntry = onRevealEntry
        self.onPickFromList = onPickFromList
        self.onOpenMachine = onOpenMachine
    }

    enum Step: Hashable { case signIn, camera, identifying, error, result, added, choices, found }

    /// D104: this scan sends the gym's machines and may find one (on since D106; `.off` for New Machine outside a workout).
    private var recognising: Bool { matching != .off && MachineRecognition.isOn }

    private var step: Step {
        // Not this one from a card: the choices need no AI or account (nothing is sent again).
        if !resumed, !TerraAccess.ready(account) { return .signIn }
        if added != nil { return .added }
        if busy { return .identifying }
        if identifyError != nil { return .error }
        if found != nil { return .found }
        if choiceIDs != nil { return .choices }
        if answer != nil { return .result }
        return .camera
    }

    /// The station whose exercise is being picked after a scan found it, and whether the scan was sure (only then is
    /// Not this one offered there, and a note left on the card).
    struct StationPick: Hashable {
        var choice: AddByMachineSheet.ExerciseChoice
        var sure: Bool
    }

    var body: some View {
        NavigationStack {
            ZStack {
                switch step {
                case .signIn:
                    ScanSignInStep(onCancel: close, onSignIn: { signingIn = true },
                                   onManual: { chooseManually(line: ScanFallbackLine.signedOut) },
                                   manualTitle: manualTitle)
                        .transition(stepTransition)
                case .camera:
                    ScanCameraStep(gymName: gym.name, machineCount: machineCount, started: started,
                                   notice: cameraNotice, captureID: captureID, torch: $torch,
                                   onCancel: close, onShutter: shutter, onLibrary: {
                                       // UI tests: the library's photo without the system picker (D104: never sure).
                                       if TerraAccess.fixture, ProcessInfo.processInfo.arguments.contains("-uiTestTerraLibraryPhoto") {
                                           identify(ScanFixture.scene, fromCamera: false)
                                       } else { showingLibrary = true }
                                   },
                                   onPhoto: { captured in
                                       guard captureID == captured.requestID else { return }
                                       captureID = nil; work?.cancel()
                                       identify(EquipmentPhoto.asShown(captured), fromCamera: true)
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
                                  onRetake: reset, onManual: { chooseManually(line: ScanFallbackLine.failed) },
                                  manualTitle: manualTitle)
                        .transition(stepTransition)
                case .result:
                    if let answer {
                        ScanResultStep(draft: $draft, answer: answer, photo: photo, gym: gym,
                                       commitTitle: machineSaved ? "Try Again" : commitTitle, locked: machineSaved,
                                       exercises: exerciseOptions, saveFailure: saveFailure, focus: $focusedField,
                                       onCancel: close, onRetake: reset, onCommit: commit)
                        .transition(stepTransition)
                    }
                case .choices:
                    ScanChoicesStep(photo: photo, gymName: gym.name, machines: choiceMachines, names: exerciseNames,
                                    onAllMachines: onPickFromList.map { pick in { leave { pick(nil) } } },
                                    failure: choiceFailure, onPick: { use($0.id, sure: false) },
                                    onNew: { withAnimation(stepAnimation) { choiceIDs = nil; choiceFailure = nil } },
                                    onCancel: close, onRetake: resumed ? nil : reset)
                        .transition(stepTransition)
                case .found:
                    if let found {
                        ScanFoundStep(photo: photo, gymName: gym.name, machine: found, names: exerciseNames,
                                      onOpen: onOpenMachine.map { open in { openFound(found, open) } },
                                      onDone: close, onNotThisOne: { notThisOne(found.id) }, onCancel: close)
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
            .navigationDestination(item: $station) { pick in
                // As a tap on a station does (D7): its exercises; picking one logs it (D104).
                MachineExerciseList(choice: pick.choice,
                                    onNotThisOne: pick.sure ? { notThisOne(pick.choice.machine.id) } : nil) { exercise in
                    log(exercise, on: pick.choice.machine.id, sure: pick.sure)
                }
                .toolbar(.visible, for: .navigationBar)
            }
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
        .alert("Couldn’t Add to the Workout", isPresented: Binding(get: { logFailure != nil },
                                                                 set: { if !$0 { logFailure = nil } })) {
            Button("OK") { logFailure = nil }
        } message: {
            Text(logFailure ?? "")
        }
        .sheet(isPresented: $signingIn, onDismiss: { start() }) { AccountSignInSheet() }
        .sheet(isPresented: $showingLibrary) {
            ImagePicker(source: .photoLibrary) { image in
                showingLibrary = false
                if let image { identify(image, fromCamera: false) }
            }
        }
        .onAppear {
            if let resume, !resumed { begin(resume) }
            else { start() }
        }
        .onDisappear { cancel() }
        // Signed out or another session meanwhile: a request still out is abandoned, not shown later.
        .onChange(of: account.token) { _, _ in if busy { cancel(); photo = nil } }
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

    /// The AI's answer as the screen's answers, with what New Machine already had: for anything the scan left empty and,
    /// in a workout, whatever the user typed there (D106).
    private func filledDraft(from answer: EquipmentIdentification) -> MachineDraft {
        let match = MachineDraft.catalogMatch(for: answer, among: models, exerciseNames: seededNames)
        let names = Dictionary(exercises.map { ($0.id, $0.name) }, uniquingKeysWith: { first, _ in first })
        return MachineDraft.from(answer, catalogMatch: match, exerciseNames: names)
            .filling(from: seed, openedWith: seedStart)
    }

    // MARK: Actions

    private func close() {
        cancel()
        dismiss()
    }

    /// The way out when the scan cannot help: in a workout the machine list (with the line saying why), elsewhere New
    /// Machine.
    private func chooseManually(line: String) {
        if picksFromList, let onPickFromList { leave { onPickFromList(line) }; return }
        cancel()
        dismiss()
        onManual?()
    }

    private var picksFromList: Bool { onPickFromList != nil && onManual == nil }

    private var manualTitle: String { picksFromList ? "Pick from Machines" : "Type it in instead" }

    /// Hands over and closes: the caller records what to do and does it once this sheet is gone (its `onDismiss` —
    /// a sheet or alert presented while this one is still up is lost).
    private func leave(_ then: () -> Void) {
        cancel()
        then()
        dismiss()
    }

    /// D96: one save of the machine and any new exercise; a failure keeps every answer, and Add again reuses a machine
    /// already saved (the hand-back or the workout's log failed after it).
    private func commit() {
        guard draft.canSave else { return }
        focusedField = nil
        // D104: in a workout, the scan's own workout and gym — checked before anything is saved (codex-review-06 #4).
        let logScope = matching.workout.map { scope ?? .init(gym: gym, workout: $0) }
        if let workout = matching.workout, let logScope, (sharedAttempt?.wrappedValue ?? ownAttempt).created == nil,
           !MachineRecognition.workoutStillHolds(logScope, workout: workout, gym: gym) {
            saveFailure = "The workout changed meanwhile. Nothing was saved."
            return
        }
        let gymID = gym.id
        let gymRow = gym.persistentModelID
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
                create: { try MachineCreation.create(draft, at: gymID, gymRow: gymRow, defaultUnit: unit,
                                                  photo: try EquipmentPhoto.keptData(for: shown),
                                                  in: modelContext.container) },
                then: { created -> MachineInstance in
                    // UI tests only: the machine is saved but cannot be handed back, so the locked answers show.
                    if TerraAccess.fixture, ProcessInfo.processInfo.arguments.contains("-uiTestTerraHandBackFails") {
                        throw CocoaError(.fileReadUnknown)
                    }
                    if let workout = matching.workout, let logScope, onAdded == nil {
                        // D104 "It's new" in a workout: Add and Log, as New Machine does (D96) — only into the workout
                        // the scan was asked in, while it still runs at this gym, on the machine as it is now.
                        let (machine, entry) = try MachineRecognition.logNew(created, scope: logScope, workout: workout,
                                                                             gym: gym, in: modelContext)
                        onLogged?(entry, nil)
                        return machine
                    }
                    let (machine, exercises) = try MachineCreation.resolve(created, in: modelContext)
                    onAdded?(machine, exercises)
                    return machine
                })
            saveFailure = nil
            if onAdded != nil || matching.workout != nil { dismiss() } else { withAnimation(stepAnimation) { added = machine } }
        } catch {
            saveFailure = (error as? ScanLogError)?.errorDescription
                ?? MachineCreation.failureText(error, saved: attempt.created != nil)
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
        scanRequest = .empty; scope = nil; readWords = []; choiceIDs = nil; excluded = []; found = nil; station = nil
        choiceFailure = nil
        // A new photo is a new scan: the account is checked again (a resumed sheet skipped it).
        resumed = false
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
    private func identify(_ image: UIImage, fromCamera: Bool) {
        cancel(); busy = true; cameraNotice = nil; identifyError = nil
        photo = image
        let id = UUID(); requestID = id
        let jpeg = EquipmentPhoto.jpeg(image)
        // D104: the gym's machines, numbered for this request only, and where it was asked. A store that cannot be read
        // sends none, and the answer then goes to the choices (empty: All machines, It's new) — never read as "no
        // machines here", which would offer the machine as new.
        let listed = recognising ? try? MachineRecognition.request(at: gym, in: modelContext) : ([], .empty)
        let listUnreadable = listed == nil
        let (candidates, request) = listed ?? ([], .empty)
        scanRequest = request
        scope = MachineRecognition.Scope(gym: gym, workout: matching.workout)
        self.fromCamera = fromCamera
        readWords = []
        let recognising = recognising && !request.machines.isEmpty
        let fixtureRead = ScanMatchFixture.readLines(candidates: candidates)
        let exerciseList = exercises.filter(\.isSeeded).map { (id: $0.id, name: $0.name, loadType: $0.loadType.rawValue) }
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
                // The phone's own reading of the photo (D104), while the AI is asked.
                async let lines = Self.readText(recognising: recognising, fixture: fixtureRead, jpeg: jpeg)
                if TerraAccess.fixture, recognising, let json = ScanMatchFixture.reply(request: request, candidates: candidates,
                                                                                         fallbackExercise: fixtureID) {
                    // D104's fixture answers as the server does — raw JSON through decode, validation and the decision.
                    try await TerraAccess.fixtureDelay()
                    answer = try JSONDecoder().decode(EquipmentIdentification.self, from: json)
                        .validated(allowed: fixtureAllowed)
                } else if TerraAccess.fixture {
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
                    let data: Data
                    do {
                        data = try await client.complete(.scanMachine, json: AIServerClient.scanBody(
                            exercises: exerciseList, jpeg: jpeg, machines: recognising ? request.json : []))
                    } catch let error as AIServerError where recognising && MachineRecognition.isShapeRejection(error) {
                        // The server refused the request's shape with the list (it refuses before spending an attempt):
                        // asked again without it, the scan is as before 06 (D104).
                        data = try await client.complete(.scanMachine,
                                                         json: AIServerClient.scanBody(exercises: exerciseList, jpeg: jpeg))
                    }
                    answer = try JSONDecoder().decode(EquipmentIdentification.self, from: data).validated(allowed: allowed)
                }
                let read = await lines
                guard !Task.isCancelled, requestID == id, session.isCurrent() else { return }
                draft = filledDraft(from: answer); self.answer = answer
                saveFailure = nil; busy = false
                readWords = PhotoText.words(read)
                if listUnreadable { choiceIDs = [] } else if recognising { decide(answer) }
            } catch {
                guard !Task.isCancelled, requestID == id, session.isCurrent() else { return }
                // Refused session: signed out, so the sheet shows its sign-in step (the client's 401 does the same).
                // No error is kept for it: once signed in again the camera is ready (codex-review-06-app-c C2).
                if case AIServerError.signedOut = error, let refused = session.token {
                    account.invalidate(token: refused)
                    busy = false; photo = nil
                    return
                }
                // D104: offline or out of scans in a workout — the machine list, with the line saying why.
                if picksFromList, let line = ScanFallbackLine.direct(for: error) {
                    busy = false
                    chooseManually(line: line)
                    return
                }
                identifyError = error.localizedDescription; busy = false
            }
        }
    }

    // MARK: Recognition (D104)

    /// The phone's own reading of the photo; the fixture's stand-in in UI tests; nothing when not recognising.
    private static func readText(recognising: Bool, fixture: [String], jpeg: Data?) async -> [String] {
        guard recognising else { return [] }
        if TerraAccess.fixture { return fixture }
        guard let jpeg else { return [] }
        return await PhotoText.lines(in: jpeg)
    }

    private var session: WorkoutSession { WorkoutSession(context: modelContext) }

    private var exerciseNames: [UUID: String] { ExerciseByID.names(exercises) }

    /// The choices still usable, in their order (one deleted or moved meanwhile drops out).
    private var choiceMachines: [MachineInstance] {
        guard let scope else { return [] }
        return (choiceIDs ?? []).compactMap {
            MachineRecognition.listedMachine($0, scope: scope, workout: matching.workout, gym: gym)
        }
    }

    /// The machine to use now, or nil with the reason on the choices: gone or replaced (no longer a choice), or its
    /// store unreadable (still one, to try again).
    private func usable(_ id: UUID) -> MachineInstance? {
        let nothing = matching.workout == nil ? "" : " Nothing was logged."
        do {
            if let scope, let machine = try MachineRecognition.usableMachine(id, scope: scope, workout: matching.workout,
                                                                             gym: gym) { return machine }
            choiceFailure = matching.workout == nil ? "That machine isn’t at \(gym.name) any more."
                : "That machine isn’t at \(gym.name) any more, or the workout changed." + nothing
            choiceIDs = (choiceIDs ?? []).filter { $0 != id }
        } catch {
            choiceIDs = choiceIDs ?? [id]
            choiceFailure = "Your machines couldn’t be read. Try again." + nothing
        }
        return nil
    }

    /// The decision on the machines as they are NOW (re-read here, not as sent), minus any the user said "not this one"
    /// to. A store that cannot be read is no decision: the choices, empty, with the way to the list — never "new".
    private func outcome(for answer: EquipmentIdentification) -> MachineRecognition.Outcome? {
        guard let current = try? MachineRecognition.candidates(at: gym, in: modelContext),
              let shared = try? MachineRecognition.sharedIDs(among: current, in: modelContext),
              let generic = try? MachineRecognition.genericWords(in: modelContext),
              let makers = try? MachineRecognition.makers(in: modelContext, genericWords: generic) else { return nil }
        var request = scanRequest
        request.ambiguousIDs.formUnion(shared)
        return MachineRecognition.decide(answer, request: request,
                                         current: current.filter { !excluded.contains($0.machineID) },
                                         readWords: readWords, fromCamera: fromCamera, genericWords: generic,
                                         makers: makers)
    }

    private func decide(_ answer: EquipmentIdentification) {
        scope?.see(gym)
        switch outcome(for: answer) {
        case nil: choiceIDs = []
        case .new: break
        case .choices(let ids): choiceIDs = ids
        case .sure(let id): use(id, sure: true)
        }
    }

    /// After Not this one: the other choices — never a second "sure" (the user has just said the sure one was wrong).
    private func offerOthers() {
        guard let answer else { return }
        scope?.see(gym)
        switch outcome(for: answer) {
        case nil, .new: choiceIDs = []
        case .choices(let ids): choiceIDs = ids
        case .sure(let id): choiceIDs = [id]
        }
    }

    /// A gym's page, Open Machine: the machine shown, checked again at the tap; gone or replaced meanwhile, that is said.
    private func openFound(_ machine: MachineInstance, _ open: @escaping (MachineInstance) -> Void) {
        guard usable(machine.id) != nil else {
            found = nil
            return
        }
        leave { open(machine) }
    }

    private func use(_ id: UUID, sure: Bool) {
        guard let machine = usable(id) else { return }
        choiceFailure = nil
        guard let workout = matching.workout else {
            // A gym's page: shown, never added twice.
            withAnimation(stepAnimation) { found = machine; choiceIDs = nil }
            return
        }
        let offered: [Exercise]
        do { offered = try session.exercisesFor(machine: machine) } catch {
            // Its exercises can't be read: said, never taken as "none" (codex-review-06 #5).
            choiceFailure = "\(machine.label)’s exercises couldn’t be read. Try again."
            choiceIDs = choiceIDs ?? [machine.id]
            return
        }
        // Already on exactly one card in this workout (its one exercise): that card opens, no second entry.
        if offered.count == 1,
           let entry = MachineRecognition.cardToOpen(in: WorkoutSession.orderedEntries(of: workout),
                                                     machine: machine, exercise: offered[0]) {
            leave { onRevealEntry?(entry) }
            return
        }
        if offered.count == 1 {
            log(offered[0], on: machine.id, sure: sure)
        } else {
            // A station (or a machine with no list of its own): its exercises, as a tap does (D7). Under it, the
            // choices — Back from the list is "not yet", never the new-machine page.
            if choiceIDs == nil { choiceIDs = [machine.id] }
            station = StationPick(choice: .init(machine: machine, linked: offered.isEmpty ? nil : offered), sure: sure)
        }
    }

    /// Logs `exercise` on the machine in the workout the scan was asked in — checked again now.
    private func log(_ exercise: Exercise, on machineID: UUID, sure: Bool) {
        guard let workout = matching.workout, let machine = usable(machineID) else {
            station = nil
            return
        }
        do {
            let entry = try session.addEntry(machine: machine, exercise: exercise, to: workout)
            let note = sure ? ScanMatchNote(
                entryRow: entry.persistentModelID, workoutRow: workout.persistentModelID, machineID: machine.id,
                machineRow: machine.persistentModelID, machineName: machine.label,
                photoJPEG: photo.flatMap(EquipmentPhoto.jpeg), answer: answer ?? draftAnswer, request: scanRequest,
                scope: scope ?? .init(gym: gym, workout: workout), readWords: readWords,
                fromCamera: fromCamera, seed: seed, seedStart: seedStart, defaultUnit: defaultUnit) : nil
            leave { onLogged?(entry, note) }
        } catch {
            logFailure = "\(exercise.name) couldn’t be added to the workout. Try again."
        }
    }

    /// An empty answer (never used: a logged scan always has its answer).
    private var draftAnswer: EquipmentIdentification {
        EquipmentIdentification(identity: "uncertain", label: "", manufacturer: "", modelName: "", visibleText: "",
                                exerciseIDs: [])
    }

    private func notThisOne(_ machineID: UUID) {
        excluded.insert(machineID)
        withAnimation(stepAnimation) {
            station = nil
            found = nil
            offerOthers()
        }
    }

    /// Not this one on a card (the entry already taken out): this scan's photo, answer and request, on the choices.
    private func begin(_ note: ScanMatchNote) {
        resumed = true
        photo = note.photoJPEG.flatMap(UIImage.init(data:))
        answer = note.answer
        draft = filledDraft(from: note.answer)
        scanRequest = note.request
        scope = note.scope
        readWords = note.readWords
        fromCamera = note.fromCamera
        excluded = [note.machineID]
        offerOthers()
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
