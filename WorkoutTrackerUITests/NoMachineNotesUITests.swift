import XCTest

/// Machine settings 02 (D97): My settings is gone. The workout card's "⋯" menu keeps its other commands and has no
/// "My Settings…"; the card has no notes line or "Add My Settings" chip; a machine's page has no "My settings" rows.
/// On the design sample's live Push Day at Iron Temple (Seated Chest Press on Chest Press 2). Captures the menu and the
/// machine page, light/dark × Default/AccessibilityL.
final class NoMachineNotesUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    private func any(_ id: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: id).firstMatch
    }

    /// Any text on screen that mentions the removed feature, by its old words.
    private var notesText: XCUIElementQuery {
        app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS[c] 'my settings'"))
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
                               "-appearance", appearance]
        if large { app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"] }
        app.launch()
        XCTAssertTrue(any("entryTitle.Seated Chest Press").waitForExistence(timeout: 20), "the live workout opens")
    }

    /// The first card's "⋯" (Seated Chest Press, on a machine).
    private func openFirstCardMenu() {
        let options = app.buttons["Exercise options"].firstMatch
        XCTAssertTrue(options.waitForExistence(timeout: 5))
        options.tap()
        XCTAssertTrue(app.buttons["Rest Durations…"].waitForExistence(timeout: 5), "the menu is open")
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
        for _ in 0..<10 { guard !(row.exists && row.isHittable
                                  && row.frame.maxY < app.tabBars.firstMatch.frame.minY - 8) else { break }; app.swipeUp() }
        row.staticTexts[label].tap()
        XCTAssertTrue(any("machineDetail.name").waitForExistence(timeout: 10), "\(label)'s page")
    }

    /// Swipes up until the machine page's Setup has gone by and its Exercises list shows.
    private func scrollPastSetup() {
        let target = any("machineDetail.addExercise").exists ? any("machineDetail.addExercise") : any("machineDetail.unit")
        for _ in 0..<8 {
            guard !(target.exists && target.isHittable && target.frame.maxY < app.frame.maxY - 160) else { break }
            app.swipeUp()
            Thread.sleep(forTimeInterval: 0.4)
        }
    }

    func testTheCardMenuKeepsItsCommandsAndHasNoMySettings() {
        launch()
        XCTAssertEqual(notesText.count, 0, "no notes line or Add My Settings chip on the cards")
        openFirstCardMenu()
        for command in ["Rest Durations…", "Add Preset…", "Superset with next", "Delete Exercise"] {
            XCTAssertTrue(app.buttons[command].exists, "the menu keeps \(command)")
        }
        XCTAssertFalse(app.buttons["My Settings…"].exists)
        XCTAssertFalse(any("mySettings.menuItem").exists)
        XCTAssertEqual(notesText.count, 0)
    }

    /// The old chip's own condition (codex-review-02 #2): a machine never used for the exercise. Machine Shoulder Press
    /// has no machine in the sample; Pec Deck has never been used for it — the old card offered "Add My Settings" here.
    func testAMachineUsedForTheFirstTimeOffersNoMySettings() {
        launch()
        app.openCard("Machine Shoulder Press")
        let title = any("entryTitle.Machine Shoulder Press")
        for _ in 0..<10 { guard !(title.exists && title.isHittable) else { break }; app.swipeUp() }
        XCTAssertTrue(title.exists)
        let equipment = app.descendants(matching: .any).matching(identifier: "entryEquipment")
            .matching(NSPredicate(format: "label CONTAINS 'Choose equipment'")).firstMatch
        XCTAssertTrue(equipment.waitForExistence(timeout: 5), "the shoulder press has no equipment yet")
        XCTAssertGreaterThan(equipment.frame.minY, title.frame.minY, "the card under the shoulder press title")
        equipment.tap()
        let pecDeck = app.staticTexts["Pec Deck"].firstMatch
        for _ in 0..<6 { guard !(pecDeck.exists && pecDeck.isHittable) else { break }; app.swipeUp() }
        XCTAssertTrue(pecDeck.waitForExistence(timeout: 5), "Iron Temple's Pec Deck in the picker")
        pecDeck.tap()
        let onPecDeck = app.descendants(matching: .any).matching(identifier: "entryEquipment")
            .matching(NSPredicate(format: "label CONTAINS 'Pec Deck'")).firstMatch
        XCTAssertTrue(onPecDeck.waitForExistence(timeout: 8), "the shoulder press is on the Pec Deck")
        for _ in 0..<4 { guard !(onPecDeck.isHittable && onPecDeck.frame.maxY < app.frame.maxY - 260) else { break }
                         app.swipeUp() }
        Thread.sleep(forTimeInterval: 1.5)  // the old chip waited for a history fetch
        XCTAssertEqual(notesText.count, 0, "no Add My Settings on a first use")
        shoot("ms02-first-use-light-default")
    }

    func testTheMachinePageHasNoMySettingsRows() {
        launch()
        openMachine("Chest Press 2")
        for _ in 0..<6 { app.swipeUp(); Thread.sleep(forTimeInterval: 0.3) }
        XCTAssertTrue(any("machineDetail.unit").exists || any("machineDetail.addExercise").exists, "Setup was reached")
        XCTAssertEqual(notesText.count, 0, "no My settings row on a one-exercise machine")
        app.navigationBars.buttons.firstMatch.tap()
        openStationPage()
        for _ in 0..<6 { app.swipeUp(); Thread.sleep(forTimeInterval: 0.3) }
        XCTAssertEqual(notesText.count, 0, "none per exercise on a station either")
    }

    private func openStationPage() {
        let row = any("machineRow.Cable Station")
        for _ in 0..<10 { guard !(row.exists && row.isHittable
                                  && row.frame.maxY < app.tabBars.firstMatch.frame.minY - 8) else { break }; app.swipeUp() }
        row.staticTexts["Cable Station"].tap()
        XCTAssertTrue(any("machineDetail.name").waitForExistence(timeout: 10), "the Cable Station's page")
    }

    // MARK: Captures

    func testCaptureLightDefault() { capture(appearance: "light", large: false) }
    func testCaptureLightAccessibility() { capture(appearance: "light", large: true) }
    func testCaptureDarkDefault() { capture(appearance: "dark", large: false) }
    func testCaptureDarkAccessibility() { capture(appearance: "dark", large: true) }

    private func capture(appearance: String, large: Bool) {
        let tag = "\(appearance)-\(large ? "axl" : "default")"
        launch(appearance: appearance, large: large)
        shoot("ms02-card-\(tag)")
        openFirstCardMenu()
        shoot("ms02-card-menu-\(tag)")

        launch(appearance: appearance, large: large)
        openMachine("Chest Press 2")
        // Small drags until the Setup heading and the Default unit control are both on screen (codex-review-02 #3: a
        // whole swipe carried Setup under the navigation bar at AccessibilityL).
        let unit = any("machineDetail.unit")
        let heading = app.staticTexts["Setup"].firstMatch
        let top = { self.app.navigationBars.firstMatch.frame.maxY }
        let bottom = { self.app.tabBars.firstMatch.exists ? self.app.tabBars.firstMatch.frame.minY : self.app.frame.maxY }
        let setupShows = { heading.exists && heading.frame.minY >= top() && unit.exists && unit.frame.minY < bottom() - 60 }
        for _ in 0..<24 {
            guard !setupShows() else { break }
            let up = !(heading.exists && heading.frame.minY < top())
            let from = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: up ? 0.62 : 0.42))
            from.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: up ? 0.48 : 0.56)))
            Thread.sleep(forTimeInterval: 0.4)
        }
        XCTAssertTrue(setupShows(), "Setup's heading and Default unit are in view")
        shoot("ms02-machine-setup-\(tag)")
        scrollPastSetup()
        shoot("ms02-machine-exercises-\(tag)")
    }
}
