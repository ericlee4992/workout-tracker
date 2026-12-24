import XCTest

// Performance ticket P1, the second opinion's data question: a set row decides whether last session's numbers may
// fill it from its own `isDirty` state, which a new row does not have. Minimise and resume build every row anew, so a
// weight the user typed into an exercise with nothing logged yet must not be replaced by last session's on resume.
// `-uiTestDesignLive`: Push Day with the chest press's sets 1–2 logged (three rows); the Incline Chest Press below
// has nothing logged and last week's 55 lb to offer.
final class LivePrefillUITests: XCTestCase {
    private let app = XCUIApplication()

    override func setUp() {
        continueAfterFailure = false
        app.launchArguments = ["-uiTestReset", "-uiTestDesignSample", "-uiTestDesignLive"]
        app.launch()
        XCTAssertTrue(app.buttons["finishWorkout"].waitForExistence(timeout: 15))
    }

    func testATypedWeightSurvivesMinimiseAndResume() {
        // The rest slab covers the bottom of the list: skip the rest rather than scroll, so the field indices
        // below keep naming the same rows (scrolling drops off-screen rows from the element list).
        let skip = app.buttons["Skip"].firstMatch
        XCTAssertTrue(skip.waitForExistence(timeout: 5))
        skip.tap()
        app.openCard("Incline Chest Press") // folded at first (D100); unfolding is when its rows are filled
        let weights = app.textFields.matching(identifier: "setRow.weight")
        // The incline press's first row: after the chest press's three.
        let incline = weights.element(boundBy: 3)
        XCTAssertTrue(incline.waitForExistence(timeout: 5))
        XCTAssertEqual(incline.value as? String, "55", "last session's weight is offered first")
        XCTAssertTrue(incline.isHittable)
        incline.coordinate(withNormalizedOffset: CGVector(dx: 0.97, dy: 0.5)).tap()
        incline.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 3) + "77")
        XCTAssertEqual(incline.value as? String, "77")
        XCTAssertEqual(incline.label, "Weight", "typed, not suggested")
        app.buttons["keyboardDone"].firstMatch.tap()

        app.buttons["minimizeWorkout"].tap()
        let resume = app.buttons["resumeWorkout"].firstMatch
        XCTAssertTrue(resume.waitForExistence(timeout: 5))
        resume.tap()
        XCTAssertTrue(app.buttons["finishWorkout"].waitForExistence(timeout: 5))

        let again = app.textFields.matching(identifier: "setRow.weight").element(boundBy: 3)
        XCTAssertTrue(again.waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 1) // the row's prefill task runs as it appears
        XCTAssertEqual(again.value as? String, "77", "the typed weight must survive the rows being rebuilt")
        XCTAssertEqual(again.label, "Weight", "as typed, not as a suggestion")
    }

    /// Machine updates 02, codex-review-02b #2: a field tapped and left without typing is still last time's, so another
    /// machine empties it. A number typed is kept.
    func testAFieldOnlyLookedAtIsEmptiedByAnotherMachine() {
        let skip = app.buttons["Skip"].firstMatch
        XCTAssertTrue(skip.waitForExistence(timeout: 5))
        skip.tap()
        app.openCard("Incline Chest Press")
        let weights = app.textFields.matching(identifier: "setRow.weight"), reps = app.textFields.matching(identifier: "setRow.reps")
        let first = weights.element(boundBy: 3), second = weights.element(boundBy: 4)
        XCTAssertTrue(second.waitForExistence(timeout: 5))
        XCTAssertEqual(first.value as? String, "55")
        for field in [first, reps.element(boundBy: 3)] { // looked at, both of them
            field.coordinate(withNormalizedOffset: CGVector(dx: 0.97, dy: 0.5)).tap()
            XCTAssertTrue(app.buttons["keyboardDone"].firstMatch.waitForExistence(timeout: 5))
            app.buttons["keyboardDone"].firstMatch.tap()
            XCTAssertTrue(app.buttons["keyboardDone"].firstMatch.waitForNonExistence(timeout: 5))
        }
        second.coordinate(withNormalizedOffset: CGVector(dx: 0.97, dy: 0.5)).tap()
        second.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 3) + "77")
        app.buttons["keyboardDone"].firstMatch.tap()

        app.descendants(matching: .any).matching(identifier: "entryEquipment")
            .matching(NSPredicate(format: "label CONTAINS 'Incline Press'")).firstMatch.tap()
        let other = app.buttons["machineOption.Chest Press 2"].firstMatch
        XCTAssertTrue(other.waitForExistence(timeout: 5))
        other.tap()
        XCTAssertTrue(other.waitForNonExistence(timeout: 5), "the sheet closes")
        let emptied = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value != '55'"), object: first)
        XCTAssertEqual(XCTWaiter.wait(for: [emptied], timeout: 5), .completed, "the incline press was never done on it")
        XCTAssertNotEqual(reps.element(boundBy: 3).value as? String, "10")
        XCTAssertEqual(first.label, "Weight", "an empty box suggests nothing")
        XCTAssertEqual(second.value as? String, "77", "the typed weight stays")
        XCTAssertEqual(second.label, "Weight", "as typed, not as a suggestion")
        XCTAssertFalse(app.buttons.matching(identifier: "setRow.complete").element(boundBy: 3).isEnabled, "nothing to log")
    }
}
