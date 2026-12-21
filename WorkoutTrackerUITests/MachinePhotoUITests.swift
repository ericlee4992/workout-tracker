import XCTest

// Machine updates 05 (D103): a machine added from Scan Machine keeps a small photo — on its page (with Replace and
// Remove) and in every list of machines; a machine typed in keeps its category's symbol and has no Photo row. The
// consent no longer says the photo is not kept. Captures of the lists and the page in light and dark, at Default and
// AccessibilityL, with two of the design sample's machines given drawn photos (`-uiTestDesignMachinePhotos`).
final class MachinePhotoUITests: XCTestCase {
    private var app: XCUIApplication!
    private var tag = ""

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    private func launch(_ extra: [String], appearance: String = "light", large: Bool = false) {
        tag = "\(appearance)-\(large ? "axl" : "default")"
        app.launchArguments = ["-uiTestReset", "-uiTestDesignSample", "-uiTestDesignHistory", "-uiTestDesignGyms",
                               "-appearance", appearance] + extra
            + (large ? ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"] : [])
        app.launch()
    }

    private func shoot(_ name: String) {
        Thread.sleep(forTimeInterval: 0.8)
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "t05-\(name)-\(tag)"
        shot.lifetime = .keepAlways
        add(shot)
    }

    private func any(_ id: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: id).firstMatch
    }

    private func reach(_ element: XCUIElement, limit: Int = 12) {
        for _ in 0..<limit where !(element.exists && element.isHittable) { app.swipeUp() }
    }

    private func openIronTemple() {
        app.openTrain("Gyms")
        let iron = any("gymRow.Iron Temple")
        XCTAssertTrue(iron.waitForExistence(timeout: 15))
        iron.tap()
        XCTAssertTrue(any("scanMachine").waitForExistence(timeout: 10), "Iron Temple's page")
    }

    private func openMachine(_ label: String) {
        let row = any("machineRow.\(label)")
        reach(row)
        XCTAssertTrue(row.exists, "\(label) is listed")
        row.tap()
        XCTAssertTrue(any("machineDetail.delete").waitForExistence(timeout: 8), "\(label)'s page")
    }

    private var photoRow: XCUIElement { any("machineDetail.photo") }

    // MARK: Behaviour

    /// Scan → Add: the machine's page has the Photo row; Remove asks, then the row is gone (its symbol is back).
    func testAScannedMachineKeepsItsPhotoUntilItIsRemoved() {
        launch(["-uiTestTerra"])
        openIronTemple()
        any("scanMachine").tap()
        app.buttons["scanShutter"].tap()
        let use = app.buttons["scanUseCandidate"]
        XCTAssertTrue(use.waitForExistence(timeout: 10))
        let model = any("scannedModel")
        for _ in 0..<8 where !(model.exists && model.isHittable && model.frame.maxY < use.frame.minY - 12) { app.swipeUp() }
        model.tap()
        model.typeText("Photo press")
        app.buttons["dismissEquipmentKeyboard"].tap()
        use.tap()
        XCTAssertTrue(app.buttons["scanDone"].waitForExistence(timeout: 5))
        app.buttons["scanDone"].tap()

        openMachine("Photo press")
        reach(photoRow)
        XCTAssertTrue(photoRow.exists, "a scanned machine's page offers its photo")
        photoRow.tap()
        let remove = app.buttons["Remove Photo…"]
        XCTAssertTrue(remove.waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Choose Photo"].exists, "Replace from the library (the Simulator has no camera)")
        remove.tap()
        let alert = app.alerts["Remove photo of Photo press?"]
        XCTAssertTrue(alert.waitForExistence(timeout: 5))
        alert.buttons["Cancel"].tap()
        XCTAssertTrue(photoRow.exists, "Cancel keeps it")

        photoRow.tap()
        XCTAssertTrue(remove.waitForExistence(timeout: 5))
        remove.tap()
        XCTAssertTrue(alert.waitForExistence(timeout: 5))
        alert.buttons["Remove Photo"].tap()
        XCTAssertTrue(photoRow.waitForNonExistence(timeout: 5), "removed: the page shows its symbol and no Photo row")
    }

    /// Choose Photo replaces the photo (a drawn stand-in for the library): the row then shows another photo row
    /// (its fixture-only marker changes, codex-review-05 #4), still after the page is closed and opened again.
    func testChoosePhotoReplacesIt() {
        launch([MachinePhotoArgs.design, MachinePhotoArgs.pick])
        openIronTemple()
        openMachine("Chest Press 2")
        reach(photoRow)
        XCTAssertTrue(photoRow.exists)
        let before = photoRow.value as? String ?? ""
        XCTAssertFalse(before.isEmpty, "the stand-in marks which photo the row shows")
        photoRow.tap()
        let choose = app.buttons["Choose Photo"]
        XCTAssertTrue(choose.waitForExistence(timeout: 5))
        choose.tap()
        XCTAssertFalse(app.alerts["Couldn’t Save"].waitForExistence(timeout: 2), "the photo was replaced")
        let changed = NSPredicate(format: "value != %@ AND value != ''", before)
        expectation(for: changed, evaluatedWith: photoRow)
        waitForExpectations(timeout: 5)
        let after = photoRow.value as? String ?? ""

        app.navigationBars.buttons.firstMatch.tap()
        openMachine("Chest Press 2")
        reach(photoRow)
        XCTAssertEqual(photoRow.value as? String, after, "the new photo is the one kept")
    }

    /// A machine typed in (or added before) shows its category's symbol: no Photo row to replace or remove.
    func testAMachineWithoutAPhotoHasNoPhotoRow() {
        launch([MachinePhotoArgs.design])
        openIronTemple()
        openMachine("Pec Deck")
        let unit = any("machineDetail.unit")
        reach(unit)
        XCTAssertTrue(unit.exists, "Setup is on screen")
        XCTAssertFalse(photoRow.exists)
    }

    private var keptFact: XCUIElement {
        app.staticTexts["A small copy stays on this iPhone if you add the machine. Stacked’s server keeps none."]
    }

    /// Scrolls the consent until the kept-copy fact is wholly above the pinned Allow button (codex-review-05 #5: at
    /// AccessibilityL it sat under the bar).
    private func revealKeptFact(file: StaticString = #filePath, line: UInt = #line) {
        let allow = app.buttons["allowAIPhotos"]
        XCTAssertTrue(allow.waitForExistence(timeout: 8), file: file, line: line)
        for _ in 0..<10 where !(keptFact.exists && keptFact.frame.maxY < allow.frame.minY - 8) {
            app.swipeUp()
            Thread.sleep(forTimeInterval: 0.3)
        }
        XCTAssertTrue(keptFact.exists, file: file, line: line)
        XCTAssertLessThan(keptFact.frame.maxY, allow.frame.minY - 8, "the fact is above the pinned button",
                          file: file, line: line)
    }

    /// The consent before the first scan says what now happens to the photo.
    func testTheConsentSaysACopyStaysOnThePhone() {
        launch(["-uiTestTerra", "-uiTestTerraNeedsConsent"])
        openIronTemple()
        any("scanMachine").tap()
        revealKeptFact()
        XCTAssertFalse(app.staticTexts["Photo not saved by the app or Stacked’s server"].exists)
    }

    // MARK: Captures

    func testCaptureLightDefault() { capture(appearance: "light", large: false) }
    func testCaptureLightAccessibility() { capture(appearance: "light", large: true) }
    func testCaptureDarkDefault() { capture(appearance: "dark", large: false) }
    func testCaptureDarkAccessibility() { capture(appearance: "dark", large: true) }

    private func capture(appearance: String, large: Bool) {
        launch([MachinePhotoArgs.design, "-uiTestDesignLive"], appearance: appearance, large: large)
        // Add Exercise → Machines in the live workout.
        let addExercise = app.buttons["addExercise"]
        _ = addExercise.waitForExistence(timeout: 15)
        reach(addExercise)
        addExercise.tap()
        let machines = app.addExercisePill("Machines")
        XCTAssertTrue(machines.waitForExistence(timeout: 5))
        if !machines.isSelected { machines.tap() }
        XCTAssertTrue(any("machineOption.Chest Press 2").waitForExistence(timeout: 5))
        shoot("1-add-exercise")
        app.buttons["Cancel"].firstMatch.tap()

        launch([MachinePhotoArgs.design], appearance: appearance, large: large)
        openIronTemple()
        reach(any("machineRow.Chest Press 2"))
        shoot("2-gym")
        reach(any("machineRow.Lat Pulldown"))
        shoot("3-gym-back")
        openMachine("Chest Press 2")
        shoot("4-machine-page")
        reach(photoRow)
        shoot("5-machine-photo-row")
        photoRow.tap()
        XCTAssertTrue(app.buttons["Remove Photo…"].waitForExistence(timeout: 5))
        shoot("6-photo-menu")
        app.buttons["Remove Photo…"].tap()
        XCTAssertTrue(app.alerts.firstMatch.waitForExistence(timeout: 5))
        shoot("7-remove-alert")
        app.alerts.firstMatch.buttons["Cancel"].tap()

        launch(["-uiTestTerra", "-uiTestTerraNeedsConsent"], appearance: appearance, large: large)
        openIronTemple()
        any("scanMachine").tap()
        revealKeptFact()
        shoot("8-consent")
    }
}

/// The app's launch arguments (`MachinePhotoFixture`), spelled here: the UI-test target does not link the app.
private enum MachinePhotoArgs {
    static let design = "-uiTestDesignMachinePhotos"
    static let pick = "-uiTestMachinePhotoPick"
}
