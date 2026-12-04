import XCTest

// Scan unknown machine 01 — captures of the flow the user called "too complicated" (2026-12-04): mid-workout
// Add Exercise → Machines → Add Machine… → Scan Machine → an unidentified answer → the result's Name →
// Use This Machine → New Machine's Catalog model → the catalog list → New Model…. Capture only (no assertions
// on the design); the ticket's "Current flow" names these screens.
final class UnknownMachineCaptureUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    private func shoot(_ name: String) {
        Thread.sleep(forTimeInterval: 0.7)
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    private func any(_ id: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: id).firstMatch
    }

    func testCaptureCurrentFlowDefault() { captureCurrentFlow(large: false) }
    func testCaptureCurrentFlowAccessibility() { captureCurrentFlow(large: true) }

    private func captureCurrentFlow(large: Bool) {
        app.launchArguments = ["-uiTestReset", "-uiTestDesignSample", "-uiTestDesignGyms", "-uiTestDesignLiveEmpty",
                               "-uiTestTerra", "-uiTestTerraUncertain", "-appearance", "light"]
        if large { app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"] }
        app.launch()
        let suffix = large ? "axl" : "default"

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
        XCTAssertTrue(addMachine.isHittable)
        shoot("current-01-machines-\(suffix)")
        addMachine.tap()

        let scan = app.buttons["scanMachineLabel"]
        XCTAssertTrue(scan.waitForExistence(timeout: 5))
        shoot("current-02-new-machine-\(suffix)")
        scan.tap()
        let shutter = app.buttons["scanShutter"]
        XCTAssertTrue(shutter.waitForExistence(timeout: 10))
        shutter.tap()
        let use = app.buttons["scanUseCandidate"]
        XCTAssertTrue(use.waitForExistence(timeout: 10))
        shoot("current-03-result-unidentified-\(suffix)")
        for _ in 0..<3 { app.swipeUp() }
        shoot("current-04-result-unidentified-scrolled-\(suffix)")

        // Name it and pick an exercise, so Use This Machine can hand it to the form.
        let name = any("identifiedMachineLabel")
        name.tap()
        name.typeText("Chest press")
        app.buttons["dismissEquipmentKeyboard"].tap()
        let change = any("scanChangeExercises")
        if !change.isHittable { app.swipeUp() }
        change.tap()
        let count = any("scanExerciseCount")
        XCTAssertTrue(count.waitForExistence(timeout: 5))
        shoot("current-05-change-exercises-\(suffix)")
        let search = app.textFields.firstMatch
        search.tap()
        search.typeText("Seated Chest Press")
        let row = any("scanExercise.Seated Chest Press")
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        row.tap()
        // Back: the picker's own bar (the sheet's other bars sit underneath).
        let back = app.navigationBars["Exercises"].buttons.element(boundBy: 0)
        if back.exists { back.tap() } else {
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.01, dy: 0.5))
                .press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)))
        }
        XCTAssertTrue(use.waitForExistence(timeout: 5))
        use.tap()

        let catalog = any("catalogModel")
        XCTAssertTrue(catalog.waitForExistence(timeout: 5))
        shoot("current-06-form-after-scan-\(suffix)")
        catalog.tap()
        let newModel = any("newModelFromSearch")
        XCTAssertTrue(newModel.waitForExistence(timeout: 10))
        shoot("current-07-catalog-model-\(suffix)")
        newModel.tap()
        XCTAssertTrue(any("saveNewModel").waitForExistence(timeout: 5))
        shoot("current-08-new-model-\(suffix)")
    }

    // MARK: Prototype (PROTOTYPE scan-unknown-machine 01)

    func testCapturePrototypeDefault() { capturePrototype(large: false) }
    func testCapturePrototypeAccessibility() { capturePrototype(large: true) }

    private func scanFromWorkout(_ extra: [String], large: Bool) {
        app.launchArguments = ["-uiTestReset", "-uiTestDesignSample", "-uiTestDesignGyms", "-uiTestDesignLiveEmpty",
                               "-uiTestTerra", "-unknownMachinePrototype", "-appearance", "light"] + extra
        if large { app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"] }
        app.launch()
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
        let scan = app.buttons["scanMachineLabel"]
        XCTAssertTrue(scan.waitForExistence(timeout: 5))
        scan.tap()
        let shutter = app.buttons["scanShutter"]
        XCTAssertTrue(shutter.waitForExistence(timeout: 10))
        shutter.tap()
        XCTAssertTrue(app.buttons["protoAdd"].waitForExistence(timeout: 10))
    }

    private func switchVariant(_ option: String) {
        any("protoSwitcher").tap()
        let item = app.buttons[option].firstMatch
        XCTAssertTrue(item.waitForExistence(timeout: 5))
        item.tap()
    }

    private func capturePrototype(large: Bool) {
        let suffix = large ? "axl" : "default"
        // Nothing read: empty, then typed.
        scanFromWorkout(["-uiTestTerraUncertain"], large: large)
        shoot("proto-01-unidentified-empty-\(suffix)")
        let exercise = any("protoExercise.0")
        exercise.tap()
        exercise.typeText("Seated Chest")
        shoot("proto-02-typing-new-or-existing-\(suffix)")
        app.buttons["dismissEquipmentKeyboard"].tap()
        let pick = app.buttons["Seated Chest Press"].firstMatch
        for _ in 0..<3 where !(pick.exists && pick.isHittable) { app.swipeUp() }
        pick.tap()
        app.swipeUp()
        app.buttons["Selectorized"].firstMatch.tap()
        shoot("proto-03-filled-equipment-type-\(suffix)")
        for _ in 0..<3 { app.swipeDown() }
        switchVariant("Body area")
        app.swipeUp()
        shoot("proto-04-category-body-area-\(suffix)")
        switchVariant("Several exercises")
        let another = any("protoAnotherExercise")
        for _ in 0..<3 where !another.isHittable { app.swipeUp() }
        another.tap()
        any("protoExercise.1").typeText("Incline Chest Press")
        app.buttons["dismissEquipmentKeyboard"].tap()
        shoot("proto-05-several-exercises-\(suffix)")
        switchVariant("Maker & model (optional)")
        for _ in 0..<4 { app.swipeUp() }
        shoot("proto-06-maker-optional-\(suffix)")

        // The AI's guess (the generic answer): name and exercise prefilled.
        app.terminate()
        scanFromWorkout([], large: large)
        shoot("proto-07-ai-guess-\(suffix)")
        app.swipeUp()
        shoot("proto-08-ai-guess-scrolled-\(suffix)")
    }

    func testCaptureModelFieldDefault() { captureModelField(large: false) }
    func testCaptureModelFieldAccessibility() { captureModelField(large: true) }

    /// Round 2 (the user, 2026-12-04: "For Machine, call it 'Model'"): exercise + who makes it.
    private func captureModelField(large: Bool) {
        let suffix = large ? "axl" : "default"
        scanFromWorkout(["-uiTestTerraUncertain"], large: large)
        let exercise = any("protoExercise.0")
        exercise.tap()
        exercise.typeText("Chest Press")
        let model = any("protoMachine")
        for _ in 0..<3 where !model.isHittable { app.swipeUp() }
        model.tap()
        model.typeText("Hammer Strength")
        app.buttons["dismissEquipmentKeyboard"].tap()
        shoot("proto-09-model-field-\(suffix)")
        app.swipeUp()
        app.buttons["Plate-loaded"].firstMatch.tap()
        shoot("proto-10-model-field-category-\(suffix)")
    }

    func testCaptureFormDefault() { captureForm(large: false) }
    func testCaptureFormAccessibility() { captureForm(large: true) }

    /// Round 4 (the user: keep the form — Scan Machine on top, fields for exercise and model, the unit as now).
    private func captureForm(large: Bool) {
        let suffix = large ? "axl" : "default"
        app.launchArguments = ["-uiTestReset", "-uiTestDesignSample", "-uiTestDesignGyms", "-uiTestDesignLiveEmpty",
                               "-uiTestTerra", "-uiTestTerraUncertain", "-unknownMachinePrototype", "-appearance", "light"]
        if large { app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"] }
        app.launch()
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
        XCTAssertTrue(app.buttons["protoAdd"].waitForExistence(timeout: 5))
        shoot("form-01-empty-\(suffix)")
        let exercise = any("protoExercise.0")
        exercise.tap()
        exercise.typeText("Chest Press")
        let model = any("protoMachine")
        for _ in 0..<3 where !model.isHittable { app.swipeUp() }
        model.tap()
        model.typeText("Hammer Strength")
        app.buttons["dismissEquipmentKeyboard"].firstMatch.tap()
        for _ in 0..<3 { app.swipeDown() }
        shoot("form-02-filled-\(suffix)")
        for _ in 0..<3 { app.swipeUp() }
        shoot("form-03-filled-scrolled-\(suffix)")
    }
}
