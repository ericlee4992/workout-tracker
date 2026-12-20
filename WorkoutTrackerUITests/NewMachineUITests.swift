import XCTest

// Scan unknown machine 01 (D96): a new machine is three answers — Exercise, Model, Category — typed on New Machine or
// filled in by a scan and edited. In a workout's Add Exercise → Machines, "Add and Log" saves the machine and logs its
// exercise. On record at Default and AccessibilityL (light), on the design sample's Iron Temple with an empty workout.
final class NewMachineUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    private func shoot(_ name: String) {
        Thread.sleep(forTimeInterval: 0.8)
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    private func any(_ id: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: id).firstMatch
    }

    private func launch(_ extra: [String] = [], large: Bool = false, appearance: String = "light") {
        app.launchArguments = ["-uiTestReset", "-uiTestDesignSample", "-uiTestDesignGyms", "-uiTestDesignLiveEmpty",
                               "-uiTestTerra", "-appearance", appearance] + extra
        if large { app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"] }
        app.launch()
    }

    /// Add Exercise → Machines → Add Machine…: New Machine.
    private func openNewMachine() {
        let addExercise = app.buttons["addExercise"]
        XCTAssertTrue(addExercise.waitForExistence(timeout: 15))
        addExercise.tap()
        let machines = app.buttons.matching(identifier: "addExerciseMode")
            .matching(NSPredicate(format: "label == 'Machines'")).firstMatch
        XCTAssertTrue(machines.waitForExistence(timeout: 5))
        machines.tap()
        let addMachine = app.buttons["Add Machine…"].firstMatch
        _ = addMachine.waitForExistence(timeout: 3)
        for _ in 0..<12 where !(addMachine.exists && addMachine.isHittable) { app.swipeUp() }
        addMachine.tap()
        XCTAssertTrue(app.buttons["saveMachine"].waitForExistence(timeout: 5), "New Machine")
    }

    private func reach(_ element: XCUIElement) {
        for _ in 0..<5 where !(element.exists && element.isHittable) { app.swipeUp() }
    }

    private func type(_ text: String, into id: String) {
        let field = any(id)
        reach(field)
        field.tap()
        field.typeText(text)
    }

    private func dismissKeyboard() {
        let done = app.buttons.matching(NSPredicate(format: "identifier IN %@",
                                                    ["dismissMachineKeyboard", "dismissEquipmentKeyboard"])).firstMatch
        if done.waitForExistence(timeout: 2) { done.tap() }
    }

    /// The workout's card for `exercise`, on the machine named `model`.
    private func assertLogged(_ exercise: String, on model: String, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(app.staticTexts[exercise].firstMatch.waitForExistence(timeout: 8), "\(exercise) is in the workout",
                      file: file, line: line)
        let equipment = any("entryEquipment")
        XCTAssertTrue(equipment.waitForExistence(timeout: 5), file: file, line: line)
        XCTAssertTrue(equipment.label.contains(model), "on \(model): \(equipment.label)", file: file, line: line)
    }

    // MARK: New Machine by hand

    func testTypedMachineIsAddedAndLoggedDefault() { typedMachine(large: false) }
    func testTypedMachineIsAddedAndLoggedAccessibility() { typedMachine(large: true) }

    private func typedMachine(large: Bool) {
        launch(large: large)
        let suffix = large ? "axl" : "default"
        openNewMachine()
        shoot("new-machine-01-empty-\(suffix)")
        let add = app.buttons["saveMachine"]
        XCTAssertEqual(add.label, "Add and Log")
        XCTAssertFalse(add.isEnabled, "nothing typed")
        type("Chest Press", into: "machineExercise.0")
        XCTAssertTrue(any("machineExerciseStatus.0").label.contains("New exercise"))
        dismissKeyboard()
        XCTAssertFalse(add.isEnabled, "the model is required")
        type("Hammer Strength", into: "machineModel")
        dismissKeyboard()
        let plate = any("machineCategory.plateLoaded")
        reach(plate)
        plate.tap()
        for _ in 0..<4 { app.swipeDown() }
        shoot("new-machine-02-filled-\(suffix)")
        XCTAssertTrue(add.isEnabled)
        add.tap()
        assertLogged("Chest Press", on: "Hammer Strength")
        shoot("new-machine-03-logged-\(suffix)")
    }

    func testAnExistingExerciseIsUsedNotCopied() {
        launch()
        openNewMachine()
        type("seated chest PRESS", into: "machineExercise.0")
        // D101: New Machine marks only a name that needs a choice; an existing one gets no "New exercise" line.
        let status = any("machineExerciseStatus.0")
        XCTAssertFalse(status.waitForExistence(timeout: 2), "an existing name is not new: \(status.label)")
        dismissKeyboard()
        type("Nautilus", into: "machineModel")
        dismissKeyboard()
        app.buttons["saveMachine"].tap()
        assertLogged("Seated Chest Press", on: "Nautilus")
    }

    func testCancelLeavesNoMachine() {
        launch()
        openNewMachine()
        type("Chest Press", into: "machineExercise.0")
        dismissKeyboard()
        type("Panatta", into: "machineModel")
        dismissKeyboard()
        app.buttons["Cancel"].firstMatch.tap()
        let addMachine = app.buttons["Add Machine…"].firstMatch
        XCTAssertTrue(addMachine.waitForExistence(timeout: 5), "back on Machines")
        XCTAssertFalse(any("machineOption.Panatta").exists, "nothing was saved")
    }

    // MARK: Scan from New Machine

    private func scanFromNewMachine(_ flag: String, also: [String] = [], large: Bool = false, appearance: String = "light") {
        launch([flag] + also, large: large, appearance: appearance)
        openNewMachine()
        let scan = app.buttons["scanMachineLabel"]
        XCTAssertTrue(scan.waitForExistence(timeout: 5))
        scan.tap()
        let shutter = app.buttons["scanShutter"]
        XCTAssertTrue(shutter.waitForExistence(timeout: 10))
        shutter.tap()
        XCTAssertTrue(app.buttons["scanUseCandidate"].waitForExistence(timeout: 10), "the result")
    }

    func testIdentifiedScanFillsTheAnswersDefault() { identifiedScan(large: false) }
    func testIdentifiedScanFillsTheAnswersAccessibility() { identifiedScan(large: true) }

    private func identifiedScan(large: Bool) {
        scanFromNewMachine("-uiTestTerraSpecific", large: large)
        let suffix = large ? "axl" : "default"
        XCTAssertEqual(any("scannedModel").value as? String, "Life Fitness Insignia Series Chest Press")
        XCTAssertEqual(any("scannedExercise.0").value as? String, "Seated Chest Press")
        XCTAssertEqual(any("scannedExerciseStatus.0").label, "Chest", "the existing exercise's body part (D101)")
        XCTAssertTrue(any("scannedCategory.selectorized").isSelected, "the AI's category guess")
        shoot("scan-01-identified-\(suffix)")
        app.swipeUp()
        shoot("scan-02-identified-scrolled-\(suffix)")
        let use = app.buttons["scanUseCandidate"]
        XCTAssertEqual(use.label, "Add and Log")
        use.tap()
        assertLogged("Seated Chest Press", on: "Life Fitness Insignia Series Chest Press")
    }

    func testNotIdentifiedScanIsFilledInByHandDefault() { notIdentifiedScan(large: false) }
    func testNotIdentifiedScanIsFilledInByHandAccessibility() { notIdentifiedScan(large: true) }

    private func notIdentifiedScan(large: Bool) {
        scanFromNewMachine("-uiTestTerraUncertain", large: large)
        let suffix = large ? "axl" : "default"
        let use = app.buttons["scanUseCandidate"]
        XCTAssertFalse(use.isEnabled)
        XCTAssertTrue(app.staticTexts["Not identified"].exists)
        shoot("scan-03-not-identified-\(suffix)")
        type("Leg Press", into: "scannedExercise.0")
        dismissKeyboard()
        type("Panatta", into: "scannedModel")
        dismissKeyboard()
        XCTAssertTrue(use.isEnabled)
        use.tap()
        assertLogged("Leg Press", on: "Panatta")
    }

    func testAMakerReadWithoutAModelPrefillsTheModel() {
        scanFromNewMachine("-uiTestTerraMakerOnly")
        XCTAssertEqual(any("scannedModel").value as? String, "Life Fitness")
    }

    func testTheGymPagesScanAddsTheMachine() {
        app.launchArguments = ["-uiTestReset", "-uiTestDesignSample", "-uiTestDesignGyms", "-uiTestTerra",
                               "-uiTestTerraUncertain", "-appearance", "light"]
        app.launch()
        app.openTrain("Gyms")
        let iron = any("gymRow.Iron Temple")
        XCTAssertTrue(iron.waitForExistence(timeout: 15))
        iron.tap()
        let scan = any("scanMachine")
        XCTAssertTrue(scan.waitForExistence(timeout: 10))
        scan.tap()
        let shutter = app.buttons["scanShutter"]
        XCTAssertTrue(shutter.waitForExistence(timeout: 10))
        shutter.tap()
        let use = app.buttons["scanUseCandidate"]
        XCTAssertTrue(use.waitForExistence(timeout: 10))
        XCTAssertEqual(use.label, "Add to Iron Temple")
        type("Hip Thrust", into: "scannedExercise.0")
        dismissKeyboard()
        type("Booty Builder", into: "scannedModel")
        dismissKeyboard()
        use.tap()
        XCTAssertTrue(app.staticTexts["Added to Iron Temple"].waitForExistence(timeout: 8))
    }

    // MARK: Retake never throws answers away (codex-review-03 #4)

    /// At AccessibilityL Retake photo ends the scroll; while a field is being typed in it is not there, and it comes
    /// back once the keyboard is put away.
    func testRetakeIsHiddenWhileTypingAtAccessibilitySize() {
        scanFromNewMachine("-uiTestTerraUncertain", large: true)
        let retake = app.buttons["scanRescan"]
        reach(retake)
        XCTAssertTrue(retake.exists, "the end of the scroll")
        type("Panatta", into: "scannedModel")
        for _ in 0..<4 { app.swipeUp() }
        XCTAssertFalse(retake.exists, "not while the Model is being typed")
        dismissKeyboard()
        reach(retake)
        XCTAssertTrue(retake.exists && retake.isHittable, "back once the keyboard is away")
    }

    /// Saved but not handed back: the answers are locked, nothing offers a retake, and the hero no longer says to fill
    /// it in or retake.
    func testLockedAnswersOfferNoRetake() {
        scanFromNewMachine("-uiTestTerraUncertain", also: ["-uiTestTerraHandBackFails"])
        type("Leg Press", into: "scannedExercise.0")
        dismissKeyboard()
        type("Panatta", into: "scannedModel")
        dismissKeyboard()
        let use = app.buttons["scanUseCandidate"]
        XCTAssertTrue(app.buttons["scanRescan"].exists, "before the save")
        use.tap()
        XCTAssertTrue(any("scanSaveFailure").waitForExistence(timeout: 5), "saved, not handed back")
        XCTAssertEqual(use.label, "Try Again")
        XCTAssertFalse(app.buttons["scanRescan"].exists, "no retake once saved")
        let hero = any("scanResultHero").label
        XCTAssertTrue(hero.contains("Not identified"), hero)
        XCTAssertFalse(hero.localizedCaseInsensitiveContains("retake"), hero)
    }

    // MARK: The redrawn pages (machine updates 03, D101), compared with the user's drawing

    func testCaptureMachinePagesLightDefault() { captureMachinePages(appearance: "light", large: false) }
    func testCaptureMachinePagesLightAccessibility() { captureMachinePages(appearance: "light", large: true) }
    func testCaptureMachinePagesDarkDefault() { captureMachinePages(appearance: "dark", large: false) }
    func testCaptureMachinePagesDarkAccessibility() { captureMachinePages(appearance: "dark", large: true) }

    private func captureMachinePages(appearance: String, large: Bool) {
        let suffix = "\(appearance)-\(large ? "axl" : "default")"

        // New Machine as it opens, then filled in: one tap picks the category.
        launch(large: large, appearance: appearance)
        openNewMachine()
        shoot("t03-new-machine-1-empty-\(suffix)")
        type("Incline Chest Press", into: "machineExercise.0")
        dismissKeyboard()
        type("Hammer Strength", into: "machineModel")
        dismissKeyboard()
        let plate = any("machineCategory.plateLoaded")
        reach(plate)
        plate.tap()
        XCTAssertTrue(plate.isSelected)
        XCTAssertEqual(plate.label, "Plate-loaded", "VoiceOver reads the full name")
        for _ in 0..<4 { app.swipeDown() }
        shoot("t03-new-machine-2-filled-\(suffix)")
        // A second, new name: it says so and offers close names.
        let another = any("machineAnotherExercise")
        reach(another)
        another.tap()
        any("machineExercise.1").typeText("Chest")
        XCTAssertEqual(any("machineExerciseStatus.1").label, "New exercise")
        let offered = app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier BEGINSWITH %@", "machineUseExercise.")).firstMatch
        XCTAssertTrue(offered.exists, "a close name is offered")
        dismissKeyboard()
        shoot("t03-new-machine-3-new-name-\(suffix)")

        // The scan of a cable station: six lines, Cable already picked.
        scanFromNewMachine("-uiTestTerraStation", large: large, appearance: appearance)
        XCTAssertTrue(any("scanResultHero").label.contains("Technogym Selection 900 Pulley"), any("scanResultHero").label)
        XCTAssertEqual(any("scannedExercise.5").value as? String, "Machine Biceps Curl")
        XCTAssertEqual(any("scannedExerciseStatus.0").label, "Back")
        XCTAssertTrue(any("scannedCategory.cable").isSelected)
        shoot("t03-scan-station-1-\(suffix)")
        // At six, Add exercise is there but off ("Up to 6"); ✕ frees a place, a new row fills it again.
        let addRow = any("scannedAnotherExercise")
        reach(addRow)
        XCTAssertFalse(addRow.isEnabled, "six is the most")
        XCTAssertTrue(addRow.label.contains("Up to 6") || addRow.label.contains("up to 6"), addRow.label)
        // The end of the page: at large text, Retake photo is the last thing in the scroll.
        if large { reach(app.buttons["scanRescan"]) }
        shoot("t03-scan-station-2-\(suffix)")
        let remove = any("scannedRemoveExercise.5")
        reach(remove)
        remove.tap()
        XCTAssertFalse(any("scannedExercise.5").exists, "the sixth line is gone")
        XCTAssertTrue(addRow.isEnabled, "a place is free")
        addRow.tap()
        XCTAssertTrue(any("scannedExercise.5").waitForExistence(timeout: 3), "a new empty line")
        dismissKeyboard()
        XCTAssertFalse(addRow.isEnabled, "six again")

        // One exercise.
        scanFromNewMachine("-uiTestTerraSpecific", large: large, appearance: appearance)
        XCTAssertTrue(any("scannedModel").waitForExistence(timeout: 5))
        shoot("t03-scan-one-\(suffix)")

        // Not identified: the same page, empty.
        scanFromNewMachine("-uiTestTerraUncertain", large: large, appearance: appearance)
        XCTAssertTrue(any("scanResultHero").label.contains("Not identified"), any("scanResultHero").label)
        shoot("t03-scan-none-\(suffix)")
    }
}
