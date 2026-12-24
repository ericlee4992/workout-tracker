import XCTest

/// Live-workout 05 (D94): folding an exercise card during a workout, on the design sample's live Push Day (Seated
/// Chest Press: two of three sets done, the third drafted and next). The chevron folds; a tap on the folded card
/// unfolds; the fold survives minimise and resume; logging works after unfolding; a finished card folds when a set
/// is logged in another exercise.
/// Machine updates 02 (D100): only the card with the next set starts open; a card's last set opens the next card.
/// Captures light/dark × Default/AccessibilityL.
final class FoldCardUITests: XCTestCase {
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
                               "-appearance", appearance]
        if large { app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"] }
        app.launch()
        XCTAssertTrue(pressTitle.waitForExistence(timeout: 40), "the live workout opens")
    }

    private var pressTitle: XCUIElement { any("entryTitle.Seated Chest Press") }
    private var pressFolded: XCUIElement { any("entryFolded.Seated Chest Press") }
    private var inclineFolded: XCUIElement { any("entryFolded.Incline Chest Press") }
    private var inclineTitle: XCUIElement { any("entryTitle.Incline Chest Press") }
    /// The first open card's chevron (the chest press while it is open).
    private var firstFold: XCUIElement { app.buttons.matching(identifier: "entryFold").firstMatch }

    private func scroll(to element: XCUIElement, limit: Int = 8) {
        for _ in 0..<limit {
            if element.exists && element.isHittable && element.frame.maxY < app.frame.maxY - 220 { return }
            drag(fromY: 0.62, toY: 0.38)
        }
    }

    /// Scrolls the list by a drag in the gutter left of the cards: a slow swipe over a set row is taken by the row's
    /// swipe-to-delete and scrolls nothing.
    private func drag(fromY: CGFloat, toY: CGFloat) {
        let from = app.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: fromY))
        let to = app.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: toY))
        from.press(forDuration: 0.05, thenDragTo: to, withVelocity: .default, thenHoldForDuration: 0.2)
        Thread.sleep(forTimeInterval: 0.4)
    }

    func testFoldUnfoldAndTheFoldSurvivesMinimise() {
        launch()
        XCTAssertFalse(pressFolded.exists, "the card with the next set starts open")
        XCTAssertEqual(inclineFolded.value as? String, "Folded, 3 sets", "the others start folded")
        XCTAssertEqual(firstFold.label, "Fold")
        firstFold.tap()

        XCTAssertTrue(pressFolded.waitForExistence(timeout: 5), "the card folds")
        XCTAssertTrue(pressTitle.waitForNonExistence(timeout: 5), "the open card is gone")
        XCTAssertEqual(pressFolded.label, "Seated Chest Press")
        XCTAssertEqual(pressFolded.value as? String, "Folded, Next, 2 of 3 sets done")
        XCTAssertTrue(inclineFolded.exists, "the other cards stay as they are")

        app.buttons["minimizeWorkout"].tap()
        let resume = app.buttons["resumeWorkout"].firstMatch
        XCTAssertTrue(resume.waitForExistence(timeout: 5))
        resume.tap()
        XCTAssertTrue(app.buttons["finishWorkout"].waitForExistence(timeout: 5))
        XCTAssertTrue(pressFolded.waitForExistence(timeout: 5), "still folded after minimise and resume")
        XCTAssertFalse(pressTitle.exists)

        pressFolded.tap()
        XCTAssertTrue(pressTitle.waitForExistence(timeout: 5), "a tap unfolds it")
        XCTAssertFalse(pressFolded.exists)
        XCTAssertEqual(app.buttons.matching(identifier: "setRow.complete").element(boundBy: 2).exists, true,
                       "its set rows are back")
    }

    /// Checks the first set row on screen that is not completed yet: the workout's next set. Found by its state, not
    /// its position — the List builds rows lazily, so a scroll changes which row an index means — and scrolled clear
    /// of the rest slab, which would take the tap.
    private func completeNextOpenSet(file: StaticString = #filePath, line: UInt = #line) {
        let check = app.buttons.matching(NSPredicate(
            format: "identifier == %@ AND value == %@", "setRow.complete", "Not completed")).firstMatch
        XCTAssertTrue(check.waitForExistence(timeout: 5), "an open set row", file: file, line: line)
        scroll(to: check)
        check.tap()
    }

    /// Back to the top of the list: a card scrolled off screen is not in the lazy List's hierarchy, folded or open.
    private func scrollBackToChestPress() {
        Thread.sleep(forTimeInterval: 0.6)
        for _ in 0..<8 {
            if (pressFolded.exists && pressFolded.isHittable) || (pressTitle.exists && pressTitle.isHittable) { return }
            drag(fromY: 0.38, toY: 0.62)
        }
    }

    /// Logging works after unfolding; a finished card stays open until a set is logged in another exercise, then
    /// folds; reopened by hand it stays open.
    func testLoggingAfterUnfoldingAndAFinishedCardFoldsWhenTheUserMovesOn() {
        launch()
        firstFold.tap()
        XCTAssertTrue(pressFolded.waitForExistence(timeout: 5))
        pressFolded.tap()
        XCTAssertTrue(pressTitle.waitForExistence(timeout: 5))

        // The chest press's third set (drafted 110 × 8 by the sample): its check logs it — the card's last open set.
        completeNextOpenSet()
        Thread.sleep(forTimeInterval: 1)
        XCTAssertFalse(pressFolded.exists, "its own last set does not fold the card")
        XCTAssertTrue(inclineTitle.waitForExistence(timeout: 5), "the next card opens")
        XCTAssertFalse(inclineFolded.exists)
        scrollBackToChestPress()
        XCTAssertTrue(pressTitle.waitForExistence(timeout: 5), "the finished card is still open")
        XCTAssertFalse(pressFolded.exists)

        // The incline press's first set (prefilled from history): a set in another exercise folds the finished card.
        completeNextOpenSet()
        scrollBackToChestPress()
        XCTAssertTrue(pressFolded.waitForExistence(timeout: 5), "moved on: the finished card folds")
        XCTAssertFalse(pressTitle.exists)
        XCTAssertEqual(pressFolded.value as? String, "Folded, Done, 3 sets")
        XCTAssertTrue(any("entryTitle.Incline Chest Press").exists, "the card just logged in stays open")

        // Reopened by hand, it stays open through the next set logged elsewhere.
        pressFolded.tap()
        XCTAssertTrue(pressTitle.waitForExistence(timeout: 5))
        completeNextOpenSet()
        scrollBackToChestPress()
        XCTAssertTrue(pressTitle.exists, "a card the user reopened stays open")
        XCTAssertFalse(pressFolded.exists)
    }

    /// A weight typed and still in edit when the chevron folds the card is kept: removing the row ends its editing,
    /// which commits the field (a guard — it passed without any change to the row).
    func testATypedValueSurvivesFoldingWhileItsFieldIsInEdit() {
        launch()
        let weight = app.textFields.matching(identifier: "setRow.weight").element(boundBy: 2)
        XCTAssertTrue(weight.waitForExistence(timeout: 5))
        XCTAssertEqual(weight.value as? String, "110", "the sample's drafted third set")
        weight.coordinate(withNormalizedOffset: CGVector(dx: 0.97, dy: 0.5)).tap()
        weight.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 4) + "125")
        let typed = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", "125"), object: weight)
        XCTAssertEqual(XCTWaiter.wait(for: [typed], timeout: 5), .completed, "the field shows what was typed")

        // The list scrolls as the keyboard comes up: a tap aimed before it settles lands on the row that moved under it
        // (it once opened the equipment sheet).
        Thread.sleep(forTimeInterval: 1.5)
        XCTAssertTrue(firstFold.isHittable, "the chevron is above the keyboard")
        firstFold.tap()
        XCTAssertTrue(pressFolded.waitForExistence(timeout: 5))
        pressFolded.tap()
        XCTAssertTrue(pressTitle.waitForExistence(timeout: 5))
        let again = app.textFields.matching(identifier: "setRow.weight").element(boundBy: 2)
        XCTAssertTrue(again.waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 1) // the row's prefill task runs as it appears
        XCTAssertEqual(again.value as? String, "125", "the typed weight survived the fold")
        XCTAssertEqual(again.label, "Weight", "as typed, not as a suggestion")
    }

    /// Taps the field's trailing edge (the cursor after its text) until it has the keyboard.
    private func focus(_ field: XCUIElement) {
        for _ in 0..<3 {
            field.coordinate(withNormalizedOffset: CGVector(dx: 0.97, dy: 0.5)).tap()
            Thread.sleep(forTimeInterval: 0.5)
            if (field.value(forKey: "hasKeyboardFocus") as? Bool) == true { return }
        }
    }

    /// codex-review-05 #1: fields the user cleared stay cleared through a fold. The incline press has history and no
    /// completed set, so a rebuilt row that forgot the edit prefills 55 × 10 again (red with the runtime's memory
    /// switched off, once the fold is followed by minimise and resume).
    func testClearedFieldsStayClearedThroughAFold() {
        launch()
        // Fold the chest press first: the incline press's rows come up clear of the rest slab and are the first rows.
        firstFold.tap()
        XCTAssertTrue(pressFolded.waitForExistence(timeout: 5))
        app.openCard("Incline Chest Press")
        let weight = app.textFields.matching(identifier: "setRow.weight").firstMatch
        let reps = app.textFields.matching(identifier: "setRow.reps").firstMatch
        XCTAssertTrue(weight.waitForExistence(timeout: 5))
        let filled = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", "55"), object: weight)
        XCTAssertEqual(XCTWaiter.wait(for: [filled], timeout: 5), .completed, "prefilled from last time")
        XCTAssertEqual(reps.value as? String, "10")
        // The grey numbers are not text: typed over, then deleted, the boxes are empty (gym logging 02).
        for field in [weight, reps] {
            focus(field)
            field.typeText("7" + XCUIKeyboardKey.delete.rawValue)
        }
        app.buttons["keyboardDone"].firstMatch.tap()
        XCTAssertNotEqual(weight.value as? String, "55", "the weight is cleared")
        XCTAssertNotEqual(reps.value as? String, "10", "the reps are cleared")

        firstFold.tap() // the incline press: the first open card
        let folded = any("entryFolded.Incline Chest Press")
        XCTAssertTrue(folded.waitForExistence(timeout: 5))
        // An immediate unfold is not enough (codex-review-05b #3: SwiftUI kept the row's own dirty flag): minimise
        // and resume while folded rebuilds the row with none, so only the runtime's memory protects the clear.
        app.buttons["minimizeWorkout"].tap()
        let resume = app.buttons["resumeWorkout"].firstMatch
        XCTAssertTrue(resume.waitForExistence(timeout: 5))
        resume.tap()
        XCTAssertTrue(app.buttons["finishWorkout"].waitForExistence(timeout: 5))
        XCTAssertTrue(folded.waitForExistence(timeout: 5), "still folded")
        folded.tap()
        XCTAssertTrue(any("entryTitle.Incline Chest Press").waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 1.5) // the rebuilt row's prefill task runs as it appears

        let weightAgain = app.textFields.matching(identifier: "setRow.weight").firstMatch
        let repsAgain = app.textFields.matching(identifier: "setRow.reps").firstMatch
        XCTAssertTrue(weightAgain.waitForExistence(timeout: 5))
        XCTAssertNotEqual(weightAgain.value as? String, "55", "the cleared weight is not prefilled again")
        XCTAssertNotEqual(repsAgain.value as? String, "10", "nor the reps")
        let check = app.buttons.matching(identifier: "setRow.complete").firstMatch
        XCTAssertFalse(check.isEnabled, "an empty row cannot be logged")
    }

    func testDeletingAndSupersetsStillWorkAroundAFoldedCard() {
        launch()
        firstFold.tap()
        XCTAssertTrue(pressFolded.waitForExistence(timeout: 5))

        // The folded chest press, then Incline open: superset Incline with the next card, then delete it.
        app.openCard("Incline Chest Press")
        let options = app.buttons.matching(NSPredicate(format: "label == %@", "Exercise options")).firstMatch
        XCTAssertTrue(options.waitForExistence(timeout: 5))
        options.tap()
        app.buttons["supersetWithNext"].tap()
        XCTAssertTrue(any("supersetBadge").waitForExistence(timeout: 5), "the open card joined a superset")
        // Fold a superset member: the folded card says its position.
        firstFold.tap()
        XCTAssertTrue(inclineFolded.waitForExistence(timeout: 5))
        XCTAssertEqual(inclineFolded.label, "Incline Chest Press, superset position A")
        inclineFolded.tap()
        XCTAssertTrue(any("entryTitle.Incline Chest Press").waitForExistence(timeout: 5))

        options.tap()
        app.buttons["Delete Exercise"].tap()
        XCTAssertTrue(any("entryTitle.Incline Chest Press").waitForNonExistence(timeout: 5))
        XCTAssertTrue(pressFolded.exists, "the folded card is untouched")
    }

    /// A folded card is dragged to reorder like an open one (a long press, then the drag).
    func testAFoldedCardIsDraggedToReorder() {
        launch()
        firstFold.tap()
        XCTAssertTrue(pressFolded.waitForExistence(timeout: 5))
        XCTAssertTrue(inclineFolded.waitForExistence(timeout: 5), "folded since the start")
        XCTAssertLessThan(pressFolded.frame.minY, inclineFolded.frame.minY, "the chest press starts first")

        // The drag is a synthesized long press: under load (parallel clones) the List sometimes does not pick the row
        // up, so it is tried again while the order is unchanged.
        for _ in 0..<3 where pressFolded.frame.minY < inclineFolded.frame.minY {
            let from = pressFolded.coordinate(withNormalizedOffset: CGVector(dx: 0.4, dy: 0.5))
            let to = inclineFolded.coordinate(withNormalizedOffset: CGVector(dx: 0.4, dy: 1.6))
            from.press(forDuration: 1.5, thenDragTo: to, withVelocity: .slow, thenHoldForDuration: 0.8)
            Thread.sleep(forTimeInterval: 1)
        }
        XCTAssertTrue(pressFolded.exists && inclineFolded.exists, "both stay folded")
        XCTAssertLessThan(inclineFolded.frame.minY, pressFolded.frame.minY, "the chest press moved below the incline press")
    }

    // MARK: Machine updates 02 (D100): folded at the start, the next card opens

    /// Starts Push Day from Today: five exercises of three sets, filled with last time's values (it had two each).
    private func startPushDay(appearance: String = "light", large: Bool = false) {
        app.launchArguments = ["-uiTestReset", "-uiTestDesignSample", "-uiTestDesignGyms", "-appearance", appearance]
        if large { app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"] }
        app.launch()
        let start = app.buttons["todayStartUpNext"]
        XCTAssertTrue(start.waitForExistence(timeout: 40))
        for _ in 0..<6 { guard !start.isHittable else { break }; app.swipeUp() }
        XCTAssertEqual(start.label, "Start Push Day")
        start.tap()
        XCTAssertTrue(pressTitle.waitForExistence(timeout: 10), "the first card is open")
    }

    /// Logs the chest press: two sets filled from last time, the third (last time had two) typed as 50 × 6.
    private func logThirdSet() {
        for (field, text) in [("setRow.weight", "50"), ("setRow.reps", "6")] {
            let box = app.textFields.matching(identifier: field).element(boundBy: 2)
            XCTAssertTrue(box.waitForExistence(timeout: 5))
            scroll(to: box)
            focus(box)
            box.typeText(text)
        }
        app.buttons["keyboardDone"].firstMatch.tap()
        completeNextOpenSet()
    }

    func testATemplateStartsFoldedAndFinishingACardOpensTheNext() {
        startPushDay()
        let titles = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'entryTitle.'"))
        let folded = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'entryFolded.'"))
        XCTAssertEqual(titles.count, 1, "only the first card is open")
        XCTAssertGreaterThanOrEqual(folded.count, 2, "the rest are folded, and fit the screen")
        XCTAssertEqual(inclineFolded.value as? String, "Folded, 3 sets")

        completeNextOpenSet()
        completeNextOpenSet()
        XCTAssertTrue(inclineFolded.exists, "a set is left: nothing moves")
        logThirdSet()
        XCTAssertTrue(inclineTitle.waitForExistence(timeout: 5), "the next card opens")
        Thread.sleep(forTimeInterval: 1.2) // the scroll, after the unfold
        XCTAssertFalse(pressFolded.exists, "the card just finished does not fold under the finger")
        let nextCheck = app.buttons.matching(NSPredicate(
            format: "identifier == %@ AND value == %@", "setRow.complete", "Not completed")).firstMatch
        XCTAssertTrue(nextCheck.isHittable, "scrolled to: its first set is in reach")
        XCTAssertLessThan(nextCheck.frame.maxY, app.buttons["Skip"].firstMatch.frame.minY, "above the rest slab")

        nextCheck.tap()
        scrollBackToChestPress()
        XCTAssertTrue(pressFolded.waitForExistence(timeout: 5), "moved on: the finished card folds")
        XCTAssertEqual(pressFolded.value as? String, "Folded, Done, 3 sets")

        app.buttons["minimizeWorkout"].tap()
        let resume = app.buttons["resumeWorkout"].firstMatch
        XCTAssertTrue(resume.waitForExistence(timeout: 5))
        resume.tap()
        XCTAssertTrue(inclineTitle.waitForExistence(timeout: 5), "still open after minimise and resume")
        XCTAssertTrue(pressFolded.exists)
    }

    func testCaptureStartLightDefault() { captureStart(appearance: "light", large: false) }
    func testCaptureStartLightAccessibility() { captureStart(appearance: "light", large: true) }
    func testCaptureStartDarkDefault() { captureStart(appearance: "dark", large: false) }
    func testCaptureStartDarkAccessibility() { captureStart(appearance: "dark", large: true) }

    private func captureStart(appearance: String, large: Bool) {
        let tag = "\(appearance)-\(large ? "axl" : "default")"
        startPushDay(appearance: appearance, large: large)
        shoot("machine-02-start-\(tag)")
        for _ in 0..<2 { completeNextOpenSet() }
        logThirdSet()
        XCTAssertTrue(inclineTitle.waitForExistence(timeout: 5), "the next card opens")
        Thread.sleep(forTimeInterval: 1)
        shoot("machine-02-next-\(tag)")
    }

    // MARK: Captures

    func testCaptureLightDefault() { capture(appearance: "light", large: false) }
    func testCaptureLightAccessibility() { capture(appearance: "light", large: true) }
    func testCaptureDarkDefault() { capture(appearance: "dark", large: false) }
    func testCaptureDarkAccessibility() { capture(appearance: "dark", large: true) }

    private func capture(appearance: String, large: Bool) {
        let tag = "\(appearance)-\(large ? "axl" : "default")"
        launch(appearance: appearance, large: large)
        scroll(to: firstFold)
        shoot("lw05-open-\(tag)")
        firstFold.tap()
        XCTAssertTrue(pressFolded.waitForExistence(timeout: 5))
        shoot("lw05-folded-next-\(tag)")
        // Finish the chest press, then log the incline press's first set: the finished card folds ("Done · 3 sets").
        pressFolded.tap()
        XCTAssertTrue(pressTitle.waitForExistence(timeout: 5))
        completeNextOpenSet()
        completeNextOpenSet()
        scrollBackToChestPress()
        XCTAssertTrue(pressFolded.waitForExistence(timeout: 5))
        XCTAssertEqual(pressFolded.value as? String, "Folded, Done, 3 sets")
        shoot("lw05-folded-done-\(tag)")
    }
}
