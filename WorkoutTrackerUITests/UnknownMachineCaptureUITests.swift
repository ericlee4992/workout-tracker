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
}
