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

    private func launch(_ extra: [String] = [], large: Bool = false) {
        app.launchArguments = ["-uiTestReset", "-uiTestDesignSample", "-uiTestDesignGyms", "-uiTestDesignLiveEmpty",
                               "-uiTestTerra", "-appearance", "light"] + extra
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
        XCTAssertTrue(any("machineSavedAs").label.contains("Chest Press, on Hammer Strength"))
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
        let status = any("machineExerciseStatus.0")
        XCTAssertTrue(status.waitForExistence(timeout: 3))
        XCTAssertTrue(status.label.contains("Your exercise “Seated Chest Press”"), status.label)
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

    private func scanFromNewMachine(_ flag: String, large: Bool = false) {
        launch([flag], large: large)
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
        XCTAssertTrue(any("scannedExerciseStatus.0").label.contains("Your exercise"))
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
}
