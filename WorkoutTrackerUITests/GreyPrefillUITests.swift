import XCTest

/// Gym logging 02: numbers the user did not type are grey suggestions. `-uiTestDesignLive`: Push Day with the chest press's
/// sets 1–2 logged (110 lb × 8 last) and its third carried from them; the Incline Chest Press below offers last week's
/// 55 × 10.
///
/// A box's spoken `value` is its number, grey or typed, so `value` alone cannot tell a suggestion from typed text: the
/// field's label does ("Weight, last time's").
final class GreyPrefillUITests: XCTestCase {
    private let app = XCUIApplication()
    override func setUp() { continueAfterFailure = false }

    private func launch(_ extra: [String] = []) {
        app.launchArguments = ["-uiTestReset", "-uiTestDesignSample", "-uiTestDesignLive"] + extra
        app.launch()
        XCTAssertTrue(app.buttons["finishWorkout"].waitForExistence(timeout: 15))
        let skip = app.buttons["Skip"].firstMatch
        if skip.waitForExistence(timeout: 5) { skip.tap() }
    }

    private func weight(_ index: Int) -> XCUIElement { app.textFields.matching(identifier: "setRow.weight").element(boundBy: index) }
    private func reps(_ index: Int) -> XCUIElement { app.textFields.matching(identifier: "setRow.reps").element(boundBy: index) }
    private func check(_ index: Int) -> XCUIElement { app.buttons.matching(identifier: "setRow.complete").element(boundBy: index) }

    /// Taps the box, types (no deleting first) and leaves it.
    private func type(_ text: String, in field: XCUIElement) {
        app.bringUp(field)
        field.coordinate(withNormalizedOffset: CGVector(dx: 0.97, dy: 0.5)).tap()
        let done = app.buttons["keyboardDone"].firstMatch
        XCTAssertTrue(done.waitForExistence(timeout: 5))
        if !text.isEmpty { field.typeText(text) }
        done.tap()
        XCTAssertTrue(done.waitForNonExistence(timeout: 5))
    }

    private func expect(_ field: XCUIElement, _ value: String, _ label: String, _ message: String = "",
                        file: StaticString = #filePath, line: UInt = #line) {
        let values = value.isEmpty ? ["", "–"] : [value] // an empty box's dash is read as its value some of the time
        let shown = NSPredicate(format: "value IN %@ AND label == %@", values, label)
        let wait = XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: shown, object: field)], timeout: 5)
        XCTAssertEqual(wait, .completed, "\(message): \(field.label) = \(field.value ?? "nil")", file: file, line: line)
    }

    private func minimiseAndResume() {
        app.buttons["minimizeWorkout"].tap()
        let resume = app.buttons["resumeWorkout"].firstMatch
        XCTAssertTrue(resume.waitForExistence(timeout: 5))
        resume.tap()
        XCTAssertTrue(app.buttons["finishWorkout"].waitForExistence(timeout: 5))
    }

    /// Closes the app and opens it again on the same store, mid-workout.
    private func reopenTheApp() {
        app.terminate()
        app.launchArguments = ["-uiTestReset", "-uiTestKeepStore"]
        app.launch()
        let finish = app.buttons["finishWorkout"], resume = app.buttons["resumeWorkout"].firstMatch
        if !finish.waitForExistence(timeout: 8), resume.waitForExistence(timeout: 5) { resume.tap() }
        XCTAssertTrue(finish.waitForExistence(timeout: 10))
    }

    private static func deletes(_ count: Int) -> String { String(repeating: XCUIKeyboardKey.delete.rawValue, count: count) }

    // MARK: Behaviour

    func testABoxOnlyLookedAtStaysGreyAndTheCheckLogsIt() {
        launch()
        expect(weight(2), "110", "Weight, from the set before")
        type("", in: weight(2))
        type("", in: reps(2))
        expect(weight(2), "110", "Weight, from the set before", "tapped and left")
        expect(reps(2), "8", "Reps, from the set before")
        XCTAssertTrue(check(2).isEnabled, "live while grey")
        check(2).tap()
        expect(weight(2), "110", "Weight", "logged: like any logged set")
        expect(reps(2), "8", "Reps")
        XCTAssertEqual(check(2).value as? String, "Completed")

        // Un-completed: real numbers, not suggestions.
        for _ in 0..<3 where !check(2).isHittable { app.swipeDown(velocity: .slow) }
        check(2).tap()
        XCTAssertEqual(check(2).value as? String, "Not completed")
        expect(weight(2), "110", "Weight", "un-completed")
        expect(reps(2), "8", "Reps")
    }

    func testATypedWeightLeavesTheRepsGreyThroughFoldMinimiseAndRelaunch() {
        launch()
        app.openCard("Incline Chest Press")
        expect(weight(3), "55", "Weight, last time's")
        expect(reps(3), "10", "Reps, last time's")
        type("60", in: weight(3))
        func stillSo(_ when: String) {
            expect(weight(3), "60", "Weight", when)
            expect(reps(3), "10", "Reps, last time's", when)
            expect(weight(4), "55", "Weight, last time's", when)
        }
        stillSo("typed")

        app.buttons.matching(identifier: "entryFold").element(boundBy: 1).tap()
        XCTAssertTrue(app.descendants(matching: .any)["entryFolded.Incline Chest Press"].waitForExistence(timeout: 5))
        app.openCard("Incline Chest Press")
        stillSo("after a fold")
        minimiseAndResume()
        stillSo("after minimise and resume")

        reopenTheApp()
        app.openCard("Seated Chest Press")
        app.openCard("Incline Chest Press")
        stillSo("after a relaunch")
        type("55", in: weight(4)) // the very number suggested
        minimiseAndResume()
        expect(weight(4), "55", "Weight", "typed the same as suggested is typed")
        expect(reps(4), "8", "Reps, last time's")
        check(3).tap()
        expect(weight(3), "60", "Weight", "logged together")
        expect(reps(3), "10", "Reps")
    }

    /// The user, 2026-12-23: typed, then deleted, the box stays empty.
    func testATypedNumberDeletedLeavesTheBoxEmpty() {
        launch()
        type("115" + String(repeating: XCUIKeyboardKey.delete.rawValue, count: 3), in: weight(2))
        expect(weight(2), "", "Weight", "emptied")
        expect(reps(2), "8", "Reps, from the set before")
        XCTAssertFalse(check(2).isEnabled, "nothing to log until a weight is typed")
        minimiseAndResume()
        expect(weight(2), "", "Weight", "still empty")
        type("120", in: weight(2))
        XCTAssertTrue(check(2).isEnabled)
    }

    /// codex-review-02 #1: the set the numbers came from is corrected. The grey reps stay a suggestion, so typing 7 is 7, not 87.
    func testCorrectingTheSetBeforeLeavesTheReps() {
        launch()
        type("115", in: weight(2))
        type(Self.deletes(2) + "12", in: reps(1))
        expect(reps(1), "12", "Reps", "the second set is corrected")
        minimiseAndResume()
        expect(weight(2), "115", "Weight")
        expect(reps(2), "8", "Reps, from the set before", "still what Add Set carried")
        type("7", in: reps(2))
        expect(reps(2), "7", "Reps", "replaced")
        check(2).tap()
        expect(reps(2), "7", "Reps", "logged")
    }

    /// codex-review-02 #3: "Stay empty" also holds when the app is closed and opened again.
    func testBothBoxesEmptiedStayEmptyAfterARelaunch() {
        launch()
        app.openCard("Incline Chest Press")
        expect(weight(3), "55", "Weight, last time's")
        type("7" + Self.deletes(1), in: weight(3))
        type("7" + Self.deletes(1), in: reps(3))
        expect(weight(3), "", "Weight", "emptied")
        expect(reps(3), "", "Reps", "emptied")
        reopenTheApp()
        app.openCard("Seated Chest Press")
        app.openCard("Incline Chest Press")
        expect(weight(4), "55", "Weight, last time's", "the untouched set below is offered as before")
        expect(weight(3), "", "Weight", "still empty")
        expect(reps(3), "", "Reps", "still empty")
        XCTAssertFalse(check(3).isEnabled, "nothing to log")
    }

    /// codex-review-02c #2: logged, then emptied as a correction, then un-completed: "Stay empty" holds here too.
    func testALoggedSetEmptiedAndUncompletedStaysEmptyAfterARelaunch() {
        launch()
        app.openCard("Incline Chest Press")
        check(3).tap()
        let skip = app.buttons["Skip"].firstMatch
        XCTAssertTrue(skip.waitForExistence(timeout: 5))
        skip.tap()
        type(Self.deletes(3), in: weight(3))
        type(Self.deletes(3), in: reps(3))
        check(3).tap()
        XCTAssertEqual(check(3).value as? String, "Not completed")
        expect(weight(3), "", "Weight", "emptied")
        reopenTheApp()
        app.openCard("Seated Chest Press")
        app.openCard("Incline Chest Press")
        expect(weight(4), "55", "Weight, last time's", "the untouched set below is offered as before")
        expect(weight(3), "", "Weight", "still empty")
        expect(reps(3), "", "Reps", "still empty")
        XCTAssertFalse(check(3).isEnabled, "nothing to log")
    }

    /// codex-review-02 #4: last time had no warmup, so a warmup is offered nothing.
    func testAWarmupIsNotOfferedTheWorkingSetsNumbers() {
        launch()
        app.openCard("Incline Chest Press")
        expect(weight(3), "55", "Weight, last time's")
        app.buttons.matching(identifier: "setRow.setType").element(boundBy: 3).tap()
        app.buttons["Warmup"].firstMatch.tap()
        expect(weight(3), "", "Weight", "no such set last time")
        expect(reps(3), "", "Reps")
        XCTAssertFalse(check(3).isEnabled, "nothing to log")
    }

    /// codex-review-02 #5: the next set holds last time's 55 × 8. Logging 60 × 8 above it does not make it "the set before"'s.
    func testEqualRepsDoNotChangeWhereTheWeightCameFrom() {
        launch()
        app.openCard("Incline Chest Press")
        expect(weight(4), "55", "Weight, last time's")
        type("60", in: weight(3))
        type("8", in: reps(3))
        check(3).tap()
        let skip = app.buttons["Skip"].firstMatch
        XCTAssertTrue(skip.waitForExistence(timeout: 5))
        skip.tap()
        minimiseAndResume()
        expect(weight(4), "55", "Weight, last time's")
        expect(reps(4), "8", "Reps, last time's")
    }

    /// Types without leaving the box: the number is not saved.
    private func typeWithoutLeaving(_ text: String, in field: XCUIElement) {
        field.coordinate(withNormalizedOffset: CGVector(dx: 0.97, dy: 0.5)).tap()
        XCTAssertTrue(app.buttons["keyboardDone"].firstMatch.waitForExistence(timeout: 5))
        field.typeText(text)
    }

    private func setType(_ index: Int, to name: String) {
        app.buttons.matching(identifier: "setRow.setType").element(boundBy: index).tap()
        app.buttons[name].firstMatch.tap()
    }

    /// codex-review-02b #1: the weight is saved, then the app is closed while the reps are being typed. The unsaved 9 is gone; the
    /// saved 8 is still a suggestion, so typing 7 is 7, not 87.
    func testASecondEditInterruptedLeavesTheSavedRepsGrey() {
        launch()
        type("115", in: weight(2))
        typeWithoutLeaving("9", in: reps(2))
        reopenTheApp()
        expect(weight(2), "115", "Weight", "saved")
        expect(reps(2), "8", "Reps, from the set before", "never saved over")
        type("7", in: reps(2))
        expect(reps(2), "7", "Reps", "replaced")
        check(2).tap()
        expect(weight(2), "115", "Weight", "logged")
        expect(reps(2), "7", "Reps", "logged")
    }

    /// codex-review-02b #1: closed during the first edit, the set is as nobody had touched it: another type is offered nothing.
    func testAFirstEditInterruptedLeavesTheSetUntouched() {
        launch()
        app.openCard("Incline Chest Press")
        typeWithoutLeaving("9", in: weight(3))
        reopenTheApp()
        app.openCard("Seated Chest Press")
        app.openCard("Incline Chest Press")
        expect(weight(3), "55", "Weight, last time's")
        expect(reps(3), "10", "Reps, last time's")
        setType(3, to: "Warmup")
        expect(weight(3), "", "Weight", "no such set last time")
        XCTAssertFalse(check(3).isEnabled, "nothing to log")
    }

    /// codex-review-02b #2: a set logged above does not turn last time's numbers into today's.
    func testAWarmupBelowALoggedSetIsNotOfferedTheWorkingSetsNumbers() {
        launch()
        app.openCard("Incline Chest Press")
        type("60", in: weight(3))
        check(3).tap()
        let skip = app.buttons["Skip"].firstMatch
        XCTAssertTrue(skip.waitForExistence(timeout: 5))
        skip.tap()
        expect(weight(4), "55", "Weight, last time's")
        setType(4, to: "Warmup")
        expect(weight(4), "", "Weight", "no such set last time")
        expect(reps(4), "", "Reps")
        XCTAssertFalse(check(4).isEnabled, "nothing to log")
    }

    /// codex-review-02b #2, the other way round: what Add Set carried is today's, also once the sets it came from are un-completed.
    func testUncompletingTheSetsBeforeKeepsWhatAddSetCarried() {
        launch()
        for index in [1, 0] {
            for _ in 0..<3 where !check(index).isHittable { app.swipeDown(velocity: .slow) }
            check(index).tap()
            XCTAssertEqual(check(index).value as? String, "Not completed")
        }
        setType(2, to: "Warmup")
        expect(weight(2), "110", "Weight, from the set before")
        expect(reps(2), "8", "Reps, from the set before")
    }

    /// codex-review-02b #3: with the first set a warmup, the second is the first working set: last time's first, 55 × 10.
    func testRetaggingTheFirstSetMovesTheNextOneUp() {
        launch()
        app.openCard("Incline Chest Press")
        expect(reps(4), "8", "Reps, last time's")
        setType(3, to: "Warmup")
        expect(weight(4), "55", "Weight, last time's")
        expect(reps(4), "10", "Reps, last time's", "the first working set now")
        setType(3, to: "Working")
        expect(reps(4), "8", "Reps, last time's", "the second again")
        expect(reps(3), "10", "Reps, last time's")
    }

    // MARK: Captures

    private static let axl = ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"]

    func testCaptureLight() { captures("light-default", ["-appearance", "light"]) }
    func testCaptureDark() { captures("dark-default", ["-appearance", "dark"]) }
    func testCaptureLightAccessibilityL() { captures("light-axl", ["-appearance", "light"] + Self.axl) }
    func testCaptureDarkAccessibilityL() { captures("dark-axl", ["-appearance", "dark"] + Self.axl) }

    private func capture(_ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "gym02-\(name)"
        shot.lifetime = .keepAlways
        add(shot)
    }

    /// Grey; one typed and one grey; logged.
    private func captures(_ look: String, _ arguments: [String]) {
        launch(arguments)
        XCTAssertTrue(weight(2).waitForExistence(timeout: 5))
        for _ in 0..<4 where !weight(2).isHittable || weight(2).frame.maxY > app.frame.height * 0.8 { app.swipeUp(velocity: .slow) }
        capture("1-grey-\(look)")
        type("115", in: weight(2))
        expect(reps(2), "8", "Reps, from the set before")
        capture("2-one-typed-\(look)")
        check(2).tap()
        expect(reps(2), "8", "Reps")
        sleep(4) // the New best band goes
        app.swipeDown(velocity: .slow)
        capture("3-logged-\(look)")
    }

    func testCaptureBarMode() {
        launch(["-appearance", "light", "-uiTestDesignBarBest"])
        app.openCard("Bench Press")
        let add = app.buttons.matching(identifier: "addSet")
        for _ in 0..<4 where !(add.count > 0 && add.element(boundBy: add.count - 1).isHittable) { app.swipeUp(velocity: .slow) }
        add.element(boundBy: add.count - 1).tap()
        app.swipeUp(velocity: .slow)
        let plates = app.textFields.matching(identifier: "setRow.weight").matching(NSPredicate(format: "label == %@",
                                                                                             "Plates per side, from the set before"))
        XCTAssertEqual(plates.firstMatch.value as? String, "28.75")
        capture("4-bar-light-default")
    }
}
