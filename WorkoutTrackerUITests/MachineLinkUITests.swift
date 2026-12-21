import XCTest

/// Tester feedback 04 (D93): an exercise that already exists is added to a machine by typing its name in New Exercise
/// ("Use “Face Pull” at Cable Station"), from the Machines tab's station list and from the machine page's Add
/// Exercise…; an added row says "Added by you" and can be removed. On the design sample's live Push Day with the user's
/// own "Face Pull" and "External Rotation" (`-uiTestDesignMachineLinks`). Captures light/dark × Default/AccessibilityL.
final class MachineLinkUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    private func any(_ id: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: id).firstMatch
    }

    private func shoot(_ name: String) {
        Thread.sleep(forTimeInterval: 0.8)
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    private func launch(appearance: String = "light", large: Bool = false) {
        app.launchArguments = ["-uiTestReset", "-uiTestDesignSample", "-uiTestDesignLive", "-uiTestDesignGyms",
                               "-uiTestDesignMachineLinks", "-appearance", appearance]
        if large { app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"] }
        app.launch()
        XCTAssertTrue(any("entryTitle.Seated Chest Press").waitForExistence(timeout: 20), "the live workout opens")
    }

    /// Swipes up until `element` is on screen and clear of the bottom, up to `limit` times.
    private func scroll(to element: XCUIElement, limit: Int = 12) {
        for _ in 0..<limit {
            if element.exists && element.isHittable && element.frame.maxY < app.frame.maxY - 160 { return }
            app.swipeUp()
            Thread.sleep(forTimeInterval: 0.4)
        }
    }

    /// Add Exercise → Machines → the Cable Station's list.
    private func openStation() {
        let add = app.buttons["addExercise"]
        scroll(to: add)
        XCTAssertTrue(add.waitForExistence(timeout: 5))
        add.tap()
        XCTAssertTrue(app.buttons["Machines"].waitForExistence(timeout: 5))
        app.buttons["Machines"].tap()
        let station = any("machineOption.Cable Station")
        scroll(to: station)
        XCTAssertTrue(station.waitForExistence(timeout: 5))
        station.tap()
        XCTAssertTrue(any("exerciseOption.Triceps Pushdown").waitForExistence(timeout: 5), "the station asks which")
    }

    /// New Exercise from where it is open, the name typed.
    private func typeName(_ name: String) {
        let field = any("newExerciseName")
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        field.typeText(name)
    }

    private func openMachine(_ label: String) {
        let minimize = any("minimizeWorkout")
        XCTAssertTrue(minimize.waitForExistence(timeout: 5))
        minimize.tap()
        app.openTrain("Gyms")
        let iron = any("gymRow.Iron Temple")
        XCTAssertTrue(iron.waitForExistence(timeout: 10))
        iron.tap()
        let row = any("machineRow.\(label)")
        // D102: a station is under Cable & multi-use, near the end of the list: half-screen drags, so it is not skipped.
        for _ in 0..<20 { guard !(row.exists && row.isHittable
                                  && row.frame.maxY < app.tabBars.firstMatch.frame.minY - 8) else { break }
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.7))
                .press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.35)))
        }
        row.staticTexts[label].tap()
        XCTAssertTrue(any("machineDetail.name").waitForExistence(timeout: 10), "\(label)'s page")
    }

    // MARK: The station list (the tester's case)

    func testTypingAnExistingNameAtTheStationUsesItAndOffersItNextTime() {
        launch()
        openStation()
        XCTAssertFalse(any("exerciseOption.Face Pull").exists, "not on the station yet")
        app.buttons["newExercise"].tap()
        typeName("face pull")
        XCTAssertTrue(any("newExerciseTaken").waitForExistence(timeout: 5), "still refused as a new exercise")
        XCTAssertFalse(app.buttons["saveNewExercise"].isEnabled, "never a second Face Pull")
        let use = app.buttons["useExistingExercise"]
        XCTAssertTrue(use.waitForExistence(timeout: 5))
        XCTAssertEqual(use.label, "Use “Face Pull” at Cable Station")
        use.tap()

        // Logged on the station, as the existing exercise.
        XCTAssertTrue(any("entryTitle.Face Pull").waitForExistence(timeout: 10), "Face Pull joins the workout")

        // Next time the station offers it.
        openStation()
        XCTAssertTrue(any("exerciseOption.Face Pull").waitForExistence(timeout: 5), "the station offers Face Pull now")
    }

    // MARK: The machine page

    func testMachinePageAddsAndRemovesOnEveryCableStation() {
        launch()
        openMachine("Cable Station")
        let addRow = any("machineDetail.addExercise")
        scroll(to: addRow)
        XCTAssertTrue(addRow.exists)
        addRow.tap()
        typeName("External Rotation")
        let use = app.buttons["useExistingExercise"]
        XCTAssertTrue(use.waitForExistence(timeout: 5))
        XCTAssertEqual(use.label, "Use “External Rotation” at Cable Station")
        use.tap()

        let row = any("machineExercise.External Rotation")
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        scroll(to: row)
        XCTAssertTrue(row.staticTexts["Added by you"].exists, "it says the user added it")
        XCTAssertFalse(any("machineExercise.Cable Crossover").staticTexts["Added by you"].exists, "catalog rows do not")

        row.press(forDuration: 1.2)
        let remove = app.buttons["Remove from Every Cable Station"]
        XCTAssertTrue(remove.waitForExistence(timeout: 5), "the label says it leaves every station")
        remove.tap()
        XCTAssertTrue(row.waitForNonExistence(timeout: 5), "removed")
        XCTAssertTrue(any("machineExercise.Cable Crossover").exists, "the machine's own list stays")
    }

    func testAOneExerciseMachineTakesASecondOnItsOwn() {
        launch()
        openMachine("Chest Press 2")
        let addRow = any("machineDetail.addExercise")
        scroll(to: addRow)
        addRow.tap()
        typeName("Bench Press")
        let use = app.buttons["useExistingExercise"]
        XCTAssertTrue(use.waitForExistence(timeout: 5))
        XCTAssertEqual(use.label, "Use “Bench Press” at Chest Press 2")
        use.tap()
        let row = any("machineExercise.Bench Press")
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        scroll(to: row)
        row.press(forDuration: 1.2)
        XCTAssertTrue(app.buttons["Remove from Chest Press 2"].waitForExistence(timeout: 5),
                      "not a cable station: this machine only")
    }

    // MARK: Captures

    func testCaptureLightDefault() { capture(appearance: "light", large: false) }
    func testCaptureLightAccessibility() { capture(appearance: "light", large: true) }
    func testCaptureDarkDefault() { capture(appearance: "dark", large: false) }
    func testCaptureDarkAccessibility() { capture(appearance: "dark", large: true) }

    private func capture(appearance: String, large: Bool) {
        let tag = "\(appearance)-\(large ? "axl" : "default")"
        launch(appearance: appearance, large: large)
        openStation()
        app.buttons["newExercise"].tap()
        typeName("Face Pull")
        XCTAssertTrue(app.buttons["useExistingExercise"].waitForExistence(timeout: 5))
        shoot("tf04-new-exercise-use-\(tag)")
        app.buttons["useExistingExercise"].tap()
        XCTAssertTrue(any("entryTitle.Face Pull").waitForExistence(timeout: 10))

        openMachine("Cable Station")
        let face = any("machineExercise.Face Pull")
        scroll(to: any("machineDetail.addExercise"))
        XCTAssertTrue(face.exists)
        shoot("tf04-page-station-\(tag)")
        face.press(forDuration: 1.2)
        XCTAssertTrue(app.buttons["Remove from Every Cable Station"].waitForExistence(timeout: 5))
        shoot("tf04-page-remove-\(tag)")
    }
}
