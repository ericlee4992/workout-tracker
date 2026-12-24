import XCTest

/// Gym logging 03: a plate-loaded machine takes the plates on one side. `-uiTestDesignLive`: Push Day, whose Incline Chest Press is
/// on the plate-loaded Incline Press. Its history is from before the app asked how a weight was entered (55 × 10, 55 × 8); with
/// `-uiTestDesignPerSide` it was last used two days ago at 45 a side.
final class PlatesPerSideUITests: XCTestCase {
    private let app = XCUIApplication()
    override func setUp() { continueAfterFailure = false }

    /// The Incline Chest Press's first set: the card above is folded, so no other rows count, on screen or not.
    private let first = 0

    private func launch(_ extra: [String] = []) {
        app.launchArguments = ["-uiTestReset", "-uiTestDesignSample", "-uiTestDesignLive"] + extra
        app.launch()
        XCTAssertTrue(app.buttons["finishWorkout"].waitForExistence(timeout: 15))
        skipRest()
        app.buttons["entryFold"].firstMatch.tap()
        XCTAssertTrue(app.descendants(matching: .any)["entryFolded.Seated Chest Press"].waitForExistence(timeout: 5))
        app.openCard("Incline Chest Press")
        XCTAssertTrue(weight(first).waitForExistence(timeout: 5))
    }

    private func skipRest() {
        let skip = app.buttons["Skip"].firstMatch
        if skip.waitForExistence(timeout: 5) { skip.tap() }
    }

    private func weight(_ index: Int) -> XCUIElement { app.textFields.matching(identifier: "setRow.weight").element(boundBy: index) }
    private func reps(_ index: Int) -> XCUIElement { app.textFields.matching(identifier: "setRow.reps").element(boundBy: index) }
    private func check(_ index: Int) -> XCUIElement { app.buttons.matching(identifier: "setRow.complete").element(boundBy: index) }

    private func type(_ text: String, in field: XCUIElement) {
        field.coordinate(withNormalizedOffset: CGVector(dx: 0.97, dy: 0.5)).tap()
        let done = app.buttons["keyboardDone"].firstMatch
        XCTAssertTrue(done.waitForExistence(timeout: 5))
        field.typeText(text)
        done.tap()
        XCTAssertTrue(done.waitForNonExistence(timeout: 5))
    }

    // MARK: Captures

    private static let axl = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"]

    func testCaptureFirstTimeLight() { firstTime("light-default", ["-appearance", "light"]) }
    func testCaptureFirstTimeAccessibilityL() { firstTime("light-axl", ["-appearance", "light"] + Self.axl) }
    func testCaptureFirstTimeDark() { firstTime("dark-default", ["-appearance", "dark"]) }
    func testCaptureNextTimeLight() { nextTime("light-default", ["-appearance", "light"]) }
    func testCaptureNextTimeAccessibilityL() { nextTime("light-axl", ["-appearance", "light"] + Self.axl) }
    func testCaptureChip() { firstTime("chip", ["-appearance", "light", "-gym03Chip"]) }

    private func capture(_ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "gym03-\(name)"
        shot.lifetime = .keepAlways
        add(shot)
    }

    /// Scrolls by a measured drag until `element` is in the middle of the screen: a swipe can carry it past the top.
    private func bringUp(_ element: XCUIElement) {
        let height = app.frame.height
        for _ in 0..<10 {
            let y = element.exists ? element.frame.midY : height * 1.2
            if y > height * 0.3, y < height * 0.7 { return }
            let move = max(-0.35, min(0.35, (height * 0.5 - y) / height))
            let from = app.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.5 - move / 2))
            from.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.5 + move / 2)),
                       withVelocity: .slow, thenHoldForDuration: 0.1)
        }
        XCTFail("\(element) is not on screen")
    }

    /// The first workout after the change: old sets under PREVIOUS; one side typed and logged; then the switch to the total.
    private func firstTime(_ look: String, _ arguments: [String]) {
        launch(arguments)
        bringUp(weight(first + 1))
        capture("1-old-history-\(look)")
        type("45", in: weight(first))
        check(first).tap()
        skipRest()
        bringUp(weight(first + 1))
        capture("2-one-side-logged-\(look)")
        type("50", in: weight(first + 1))
        capture("3-one-side-typed-\(look)")
        let total = app.buttons["Total"].firstMatch, chip = app.buttons["Plates on one side"].firstMatch
        let control = total.exists ? total : chip
        bringUp(control)
        control.tap()
        sleep(1)
        capture("4-switched-to-total-\(look)")
    }

    /// The next workout on the machine: last time was one side.
    private func nextTime(_ look: String, _ arguments: [String]) {
        launch(arguments + ["-uiTestDesignPerSide"])
        bringUp(weight(first + 1))
        capture("5-next-time-\(look)")
        check(first).tap()
        skipRest()
        app.buttons["finishWorkout"].tap()
        let keep = app.buttons["Keep Original"].firstMatch
        if keep.waitForExistence(timeout: 5) { keep.tap() }
        let done = app.buttons["Done"].firstMatch
        XCTAssertTrue(done.waitForExistence(timeout: 10))
        sleep(2)
        capture("6-receipt-\(look)")
        done.tap()
        app.tabBars.buttons["History"].tap()
        let day = app.staticTexts["Push Day"].firstMatch
        XCTAssertTrue(day.waitForExistence(timeout: 5))
        day.tap()
        let line = app.descendants(matching: .any).matching(identifier: "historySetLine").element(boundBy: 2)
        bringUp(line)
        capture("7-history-\(look)")
    }
}
