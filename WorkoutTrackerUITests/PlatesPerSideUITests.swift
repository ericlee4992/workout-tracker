import XCTest

/// Gym logging 03: a plate-loaded machine takes the plates on one side. `-uiTestDesignLive`: Push Day, whose Incline Chest Press is
/// on the plate-loaded Incline Press, last logged as totals (55 × 10, 55 × 8); with `-uiTestDesignOldPlates`, from before the app
/// asked; with `-uiTestDesignPerSide`, two days ago at 45 a side.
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

    private func choose(_ way: String) {
        let button = app.buttons[way].firstMatch
        bringUp(button)
        button.tap()
        XCTAssertTrue(button.isSelected)
    }

    private func expect(_ field: XCUIElement, _ value: String, _ label: String, _ message: String = "",
                        file: StaticString = #filePath, line: UInt = #line) {
        let values = value.isEmpty ? ["", "–"] : [value]
        let shown = NSPredicate(format: "value IN %@ AND label == %@", values, label)
        let wait = XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: shown, object: field)], timeout: 5)
        XCTAssertEqual(wait, .completed, "\(message): \(field.label) = \(field.value ?? "nil")", file: file, line: line)
    }

    private func caption(_ index: Int) -> String { app.staticTexts.matching(identifier: "setRow.total").element(boundBy: index).label }
    private func previous(_ index: Int) -> String { app.staticTexts.matching(identifier: "setRow.previous").element(boundBy: index).label }

    /// Closes the app and opens it again on the same store, mid-workout.
    private func reopenTheApp() {
        app.terminate()
        app.launchArguments = ["-uiTestReset", "-uiTestKeepStore"]
        app.launch()
        let finish = app.buttons["finishWorkout"], resume = app.buttons["resumeWorkout"].firstMatch
        if !finish.waitForExistence(timeout: 8), resume.waitForExistence(timeout: 5) { resume.tap() }
        XCTAssertTrue(finish.waitForExistence(timeout: 10))
        let unfolded = app.buttons["entryFold"].firstMatch
        if unfolded.waitForExistence(timeout: 5) { unfolded.tap() }
        app.openCard("Incline Chest Press")
    }

    // MARK: Behaviour

    /// Old sets offer nothing; 45 a side logs 90; Add Set carries one side.
    func testOneSideIsTypedAndBothAreLogged() {
        launch(["-uiTestDesignOldPlates"])
        XCTAssertTrue(app.buttons["One side"].firstMatch.isSelected, "one side by default")
        expect(weight(first), "", "Plates per side", "an old number is not suggested")
        expect(reps(first), "", "Reps")
        XCTAssertEqual(previous(first), "55 lb × 10", "but shown as logged")
        XCTAssertFalse(check(first).isEnabled)
        type("45", in: weight(first))
        XCTAssertEqual(caption(first), "= 90 lb")
        type("10", in: reps(first))
        check(first).tap()
        skipRest()
        expect(weight(first), "45", "Plates per side", "logged")
        XCTAssertEqual(caption(first), "= 90 lb")
        bringUp(app.buttons["addSet"].firstMatch)
        app.buttons["addSet"].firstMatch.tap()
        expect(weight(first + 3), "45", "Plates per side, from the set before")
        XCTAssertEqual(caption(first + 3), "= 90 lb")
    }

    /// The switch keeps the weight and reads it again; it survives a fold and a relaunch, and the logged set stays as it was entered.
    func testTheSwitchKeepsTheWeightThroughAFoldAndARelaunch() {
        launch(["-uiTestDesignPerSide"])
        XCTAssertTrue(app.buttons["One side"].firstMatch.isSelected, "as last used")
        expect(weight(first), "45", "Plates per side, last time's")
        XCTAssertEqual(previous(first), "45 lb per side × 10, 90 lb × 10")
        check(first).tap()
        skipRest()
        choose("Total")
        func stillTotal(_ when: String) {
            expect(weight(first), "45", "Plates per side", when)
            expect(weight(first + 1), "90", "Weight, last time's", when)
            expect(weight(first + 2), "95", "Weight, last time's", when)
        }
        stillTotal("switched")
        app.buttons["entryFold"].firstMatch.tap()
        app.openCard("Incline Chest Press")
        stillTotal("after a fold")
        reopenTheApp()
        stillTotal("after a relaunch")
        type("100", in: weight(first + 1))
        choose("One side")
        expect(weight(first + 1), "50", "Plates per side", "100 in all")
        XCTAssertEqual(caption(first + 1), "= 100 lb")
        expect(weight(first + 2), "47.5", "Plates per side, last time's")
    }

    /// codex-review-03 #1: a set logged as a total and opened again joins the card's boxes, which take one side.
    func testAnUncheckedSetReadsLikeTheRest() {
        launch()
        XCTAssertTrue(app.buttons["Total"].firstMatch.isSelected)
        check(first).tap()
        skipRest()
        choose("One side")
        expect(weight(first), "55", "Weight", "logged as a total")
        bringUp(check(first))
        check(first).tap()
        expect(weight(first), "27.5", "Plates per side", "open again")
        XCTAssertEqual(caption(first), "= 55 lb")
        XCTAssertTrue(app.buttons["One side"].firstMatch.isSelected)
        type("45", in: weight(first + 1))
        XCTAssertEqual(caption(first + 1), "= 90 lb")
        choose("Total")
        expect(weight(first), "55", "Weight")
        expect(weight(first + 1), "90", "Weight")
    }

    /// Last logged as totals: the next workout starts there.
    func testTheMachineStartsAsItWasLastUsed() {
        launch()
        XCTAssertTrue(app.buttons["Total"].firstMatch.isSelected)
        expect(weight(first), "55", "Weight, last time's")
        XCTAssertEqual(app.staticTexts.matching(identifier: "setRow.total").count, 0)
        choose("One side")
        expect(weight(first), "27.5", "Plates per side, last time's")
        XCTAssertEqual(caption(first), "= 55 lb")
    }

    /// The number stays as typed in the other unit; it is still one side.
    func testTheUnitCanBeSwitchedWhileTypingOneSide() {
        launch(["-uiTestDesignPerSide"])
        weight(first).coordinate(withNormalizedOffset: CGVector(dx: 0.97, dy: 0.5)).tap()
        let units = app.segmentedControls["keyboardUnit"]
        XCTAssertTrue(units.waitForExistence(timeout: 5))
        weight(first).typeText("20")
        units.buttons["kg"].tap()
        XCTAssertEqual(caption(first), "= 40 kg")
        app.buttons["keyboardDone"].firstMatch.tap()
        expect(weight(first), "20", "Plates per side")
        XCTAssertEqual(caption(first), "= 40 kg")
    }

    // MARK: Captures

    private static let axl = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"]

    func testCaptureFirstTimeLight() { firstTime("light-default", ["-appearance", "light"]) }
    func testCaptureFirstTimeAccessibilityL() { firstTime("light-axl", ["-appearance", "light"] + Self.axl) }
    func testCaptureFirstTimeDark() { firstTime("dark-default", ["-appearance", "dark"]) }
    func testCaptureNextTimeLight() { nextTime("light-default", ["-appearance", "light"]) }
    func testCaptureNextTimeAccessibilityL() { nextTime("light-axl", ["-appearance", "light"] + Self.axl) }

    private func capture(_ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "gym03-\(name)"
        shot.lifetime = .keepAlways
        add(shot)
    }

    /// Scrolls by a measured drag until `element` is in the middle of the screen: a swipe can carry it past the top.
    private func bringUp(_ element: XCUIElement) { app.bringUp(element) }

    /// The first workout after the change: old sets under PREVIOUS; one side typed and logged; then the switch to the total.
    private func firstTime(_ look: String, _ arguments: [String]) {
        launch(arguments + ["-uiTestDesignOldPlates"])
        bringUp(weight(first + 1))
        capture("1-old-history-\(look)")
        type("45", in: weight(first))
        type("10", in: reps(first))
        check(first).tap()
        skipRest()
        bringUp(weight(first + 1))
        capture("2-one-side-logged-\(look)")
        type("50", in: weight(first + 1))
        capture("3-one-side-typed-\(look)")
        choose("Total")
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
