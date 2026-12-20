import XCTest

/// Nutrition N7 — Scan Food against the server's fixture (`-uiTestTerra`; the drawn meal and label stand in for the
/// camera): a meal photo's card (D82) becomes ONE entry named for the meal (D83) with its photo, whose items are edited
/// and which is deleted with Undo; a library photo logged at its own time; a label read into the food and logged; a
/// description logged at once; each failure's card; signed out; camera off. Then the captures, light at Default and
/// dark at AccessibilityL.
final class ScanFoodUITests: XCTestCase {
    private var app: XCUIApplication!
    private var tag = ""

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    private func shoot(_ name: String) {
        Thread.sleep(forTimeInterval: 0.8)
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "n7-\(name)-\(tag)"
        shot.lifetime = .keepAlways
        add(shot)
    }

    private func launch(_ appearance: String = "light", large: Bool = false, _ extra: [String] = [],
                        samples: Bool = true) {
        tag = "\(appearance)-\(large ? "axl" : "default")"
        app.launchArguments = ["-uiTestReset"] + (samples ? ["-uiTestDesignSample", "-uiTestFoodSample"] : [])
            + ["-uiTestTerra", "-appearance", appearance] + extra
        if large { app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"] }
        app.launch()
        XCTAssertTrue(app.buttons["logFoodPill"].waitForExistence(timeout: 15))
    }

    /// Scrolls Today until the element is on screen.
    private func reveal(_ element: XCUIElement, maxSwipes: Int = 8) {
        var swipes = 0
        while !(element.exists && element.isHittable) && swipes < maxSwipes {
            app.swipeUp()
            swipes += 1
        }
        XCTAssertTrue(element.exists, "not found: \(element)")
    }

    private var card: XCUIElement { app.descendants(matching: .any)["scanPending"] }

    private func openCamera() {
        app.buttons["scanFoodButton"].tap()
        XCTAssertTrue(app.buttons["scanFoodShutter"].waitForExistence(timeout: 5))
    }

    // MARK: Behaviour

    func testAMealPhotoIsLoggedAsOneEntryAndItsItemsEdit() {
        launch()
        openCamera()
        app.buttons["scanFoodShutter"].tap()
        // The camera closes at once and the card counts up on Today.
        XCTAssertTrue(card.waitForExistence(timeout: 5))
        let entry = app.buttons["todayEntry.Poke bowl"]
        XCTAssertTrue(entry.waitForExistence(timeout: 10), "the estimate is logged as one entry named for the meal")
        XCTAssertFalse(card.exists)
        reveal(entry)
        XCTAssertTrue(entry.label.contains("550 cal"), entry.label)

        // The items screen: remove an item, save — the entry's total follows.
        entry.tap()
        XCTAssertTrue(app.buttons["scanEntrySave"].waitForExistence(timeout: 5))
        let mango = app.buttons["scanItem.Mango"]
        if !mango.isHittable { app.swipeUp() }
        mango.tap()
        XCTAssertTrue(app.buttons["scanItemRemove"].waitForExistence(timeout: 5))
        app.buttons["scanItemRemove"].tap()
        XCTAssertFalse(app.buttons["scanItem.Mango"].waitForExistence(timeout: 2))
        app.buttons["scanEntrySave"].tap()
        XCTAssertTrue(entry.waitForExistence(timeout: 5))
        XCTAssertTrue(entry.label.contains("500 cal"), entry.label)

        // Delete with Undo: it comes back with its items.
        entry.tap()
        XCTAssertTrue(app.buttons["scanEntryDelete"].waitForExistence(timeout: 5))
        app.swipeUp()
        app.buttons["scanEntryDelete"].tap()
        XCTAssertTrue(app.buttons["todayUndoDelete"].waitForExistence(timeout: 5))
        app.buttons["todayUndoDelete"].tap()
        XCTAssertTrue(entry.waitForExistence(timeout: 5))
        reveal(entry)
        entry.tap()
        XCTAssertTrue(app.buttons["scanItem.Tuna poke"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["scanItem.Mango"].exists)
    }

    func testALibraryPhotoIsLoggedWhenItWasTaken() {
        launch()
        openCamera()
        app.buttons["scanFoodLibrary"].tap()
        let entry = app.buttons["todayEntry.Poke bowl"]
        XCTAssertTrue(entry.waitForExistence(timeout: 10))
        reveal(entry)
        // The fixture's picked photo was taken at 12:40 (or now, if that is still ahead).
        let hour = Calendar.current.component(.hour, from: .now)
        let minute = Calendar.current.component(.minute, from: .now)
        if hour * 60 + minute >= 12 * 60 + 40 {
            XCTAssertTrue(entry.label.contains("12:40"), entry.label)
            XCTAssertTrue(app.descendants(matching: .any)["todayMeal.lunch"].exists)
        }
    }

    /// codex-review-n7 S2: a photo taken yesterday is logged to yesterday; its card stays on Today with Open.
    func testAPhotoFromAnEarlierDayStaysReachable() {
        launch("light", large: false, ["-uiTestFoodScanYesterday"])
        openCamera()
        app.buttons["scanFoodLibrary"].tap()
        let title = app.staticTexts["scanLoggedEarlierTitle"]
        XCTAssertTrue(title.waitForExistence(timeout: 10))
        XCTAssertEqual(title.label, "Poke bowl")
        XCTAssertFalse(app.buttons["todayEntry.Poke bowl"].exists, "not today's")
        reveal(app.buttons["scanOpenEarlier"])
        app.buttons["scanOpenEarlier"].tap()
        XCTAssertTrue(app.buttons["scanEntrySave"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["scanItem.Tuna poke"].exists)
    }

    /// codex-review-n7b R2-S1: the earlier-day card follows its entry through Delete and Undo, and Open edits the restored
    /// entry.
    func testAnEarlierDayCardFollowsItsEntryThroughDeleteAndUndo() {
        launch("light", large: false, ["-uiTestFoodScanYesterday"])
        openCamera()
        app.buttons["scanFoodLibrary"].tap()
        let open = app.buttons["scanOpenEarlier"]
        XCTAssertTrue(open.waitForExistence(timeout: 10))
        reveal(open)
        open.tap()
        XCTAssertTrue(app.buttons["scanEntryDelete"].waitForExistence(timeout: 5))
        app.swipeUp()
        app.buttons["scanEntryDelete"].tap()
        XCTAssertTrue(app.buttons["todayUndoDelete"].waitForExistence(timeout: 5))
        XCTAssertFalse(open.exists, "deleted: its card is hidden")
        app.buttons["todayUndoDelete"].tap()
        XCTAssertTrue(open.waitForExistence(timeout: 5), "Undo brings the card back")
        reveal(open)
        open.tap()
        // Edit the restored entry: remove an item and save; reopening shows the edit.
        let mango = app.buttons["scanItem.Mango"]
        XCTAssertTrue(mango.waitForExistence(timeout: 5))
        if !mango.isHittable { app.swipeUp() }
        mango.tap()
        app.buttons["scanItemRemove"].tap()
        app.buttons["scanEntrySave"].tap()
        XCTAssertTrue(open.waitForExistence(timeout: 5))
        reveal(open)
        open.tap()
        XCTAssertTrue(app.buttons["scanItem.Tuna poke"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["scanItem.Mango"].exists, "the edit landed on the restored entry")
    }

    /// codex-review-n7c R3-S1: on an otherwise empty Today, deleting the earlier-day result shows the empty state (its
    /// hidden card does not suppress it); Undo brings the card back.
    func testDeletingAnEarlierDayResultLeavesTodaysEmptyState() {
        launch("light", large: false, ["-uiTestFoodScanYesterday"], samples: false)
        let empty = app.staticTexts["Nothing logged yet today."]
        openCamera()
        app.buttons["scanFoodLibrary"].tap()
        let open = app.buttons["scanOpenEarlier"]
        XCTAssertTrue(open.waitForExistence(timeout: 10))
        XCTAssertFalse(empty.exists, "the card is today's log for now")
        reveal(open)
        open.tap()
        XCTAssertTrue(app.buttons["scanEntryDelete"].waitForExistence(timeout: 5))
        app.swipeUp()
        app.buttons["scanEntryDelete"].tap()
        XCTAssertTrue(app.buttons["todayUndoDelete"].waitForExistence(timeout: 5))
        reveal(empty)
        XCTAssertTrue(empty.exists, "deleted: the empty state shows")
        XCTAssertFalse(open.exists)
        app.buttons["todayUndoDelete"].tap()
        XCTAssertTrue(open.waitForExistence(timeout: 5), "Undo brings the card back")
        XCTAssertFalse(empty.exists)
    }

    /// codex-review-n7b R2-S2: a photo still on its way when Cancel is tapped is not sent or logged.
    func testCancelDropsAPhotoStillOnItsWay() {
        launch("light", large: false, ["-uiTestFoodScanSlowShutter"])
        openCamera()
        app.buttons["scanFoodShutter"].tap()
        app.buttons["scanFoodCancel"].tap()
        XCTAssertTrue(app.buttons["logFoodPill"].waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 4)
        XCTAssertFalse(card.exists, "nothing was sent")
        XCTAssertFalse(app.buttons["todayEntry.Poke bowl"].exists, "nothing was logged")
    }

    /// codex-review-n7 S1: signed out, Estimate asks to sign in and sends nothing.
    func testASignedOutDescriptionAsksToSignInFirst() {
        launch("light", large: false, ["-uiTestProfileSignedOut"])
        app.buttons["logFoodPill"].tap()
        let search = app.textFields["logFoodSearch"]
        XCTAssertTrue(search.waitForExistence(timeout: 5))
        search.tap()
        search.typeText("2 eggs and toast")
        app.buttons["logFoodDescribe"].tap()
        XCTAssertTrue(app.buttons["signInWithApple"].waitForExistence(timeout: 5))
        app.buttons["signInClose"].tap()
        XCTAssertTrue(app.buttons["logFoodDescribe"].waitForExistence(timeout: 5), "still on Log food, words kept")
    }

    /// codex-review-n7 S1: a session that expires during the request leaves a card with Sign In.
    func testAnExpiredSessionsCardOffersSignIn() {
        launch("light", large: false, ["-uiTestFoodScanFail", "signedOut"])
        openCamera()
        app.buttons["scanFoodShutter"].tap()
        let title = app.staticTexts["scanFailedTitle"]
        XCTAssertTrue(title.waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["scanSignIn"].exists)
        app.buttons["scanSignIn"].tap()
        XCTAssertTrue(app.buttons["signInWithApple"].waitForExistence(timeout: 5))
    }

    func testALabelIsReadIntoTheFoodAndLogged() {
        launch()
        openCamera()
        app.buttons["scanFoodMode.label"].tap()
        app.buttons["scanFoodShutter"].tap()
        let log = app.buttons["labelFoodLog"]
        XCTAssertTrue(log.waitForExistence(timeout: 10))
        XCTAssertFalse(log.isEnabled, "a label has no name: the user's")
        let name = app.textFields["labelFoodName"]
        name.tap()
        name.typeText("Maple granola")
        app.buttons["labelFoodLog"].tap()
        let entry = app.buttons["todayEntry.Maple granola"]
        XCTAssertTrue(entry.waitForExistence(timeout: 5))
        // Save to My foods was on: it is one of My foods now.
        app.buttons["logFoodPill"].tap()
        app.buttons["logFoodTab.My foods"].firstMatch.tap()
        XCTAssertTrue(app.buttons["logFoodRow.Maple granola"].waitForExistence(timeout: 5))
    }

    func testADescriptionIsLoggedAtOnce() {
        launch()
        let pill = app.buttons["logFoodPill"]
        XCTAssertTrue(pill.waitForExistence(timeout: 5) && pill.isHittable)
        pill.tap()
        let search = app.textFields["logFoodSearch"]
        // Under two parallel workers the first tap has twice been lost while Today settled (codex-review-n7/n7b):
        // tap again once rather than fail on navigation this test is not about.
        if !search.waitForExistence(timeout: 5) { pill.tap() }
        XCTAssertTrue(search.waitForExistence(timeout: 10))
        search.tap()
        search.typeText("2 eggs and toast")
        app.buttons["logFoodDescribe"].tap()
        XCTAssertTrue(app.buttons["todayEntry.Eggs and toast"].waitForExistence(timeout: 10))
    }

    func testEachFailureKeepsItsCard() {
        for (flag, expected, action) in [("nothing", "No food found", "scanManualAdd"),
                                         ("limit", "Daily limit reached", "scanManualAdd"),
                                         ("offline", "Couldn't analyze", "scanTryAgain")] {
            launch("light", large: false, ["-uiTestFoodScanFail", flag])
            openCamera()
            app.buttons["scanFoodShutter"].tap()
            let title = app.staticTexts["scanFailedTitle"]
            XCTAssertTrue(title.waitForExistence(timeout: 10), flag)
            XCTAssertEqual(title.label, expected, flag)
            XCTAssertTrue(app.buttons[action].exists, flag)
            XCTAssertFalse(app.buttons["todayEntry.Poke bowl"].exists, flag)
        }
        // Remove takes the card away.
        app.buttons["scanPendingRemove"].tap()
        XCTAssertFalse(card.waitForExistence(timeout: 2))
    }

    // MARK: Captures

    func testCaptureLightDefault() { capture("light", large: false) }
    func testCaptureDarkAccessibility() { capture("dark", large: true) }

    /// Machine updates 01 (codex-review-01 #2): the label's photo fills the width, and at the default size the height
    /// down to the card under it — never a square in the middle.
    private func assertLabelPhotoFillsItsSpace(above card: XCUIElement, large: Bool) {
        let photo = app.images["The photo you took"].firstMatch
        XCTAssertTrue(photo.waitForExistence(timeout: 5))
        XCTAssertTrue(card.exists, "the card under the photo")
        let window = app.windows.firstMatch.frame
        XCTAssertGreaterThan(photo.frame.width, window.width - 50, "the photo fills the width")
        XCTAssertLessThan(card.frame.minY - photo.frame.maxY, 60, "no gap under the photo")
        if large {
            XCTAssertEqual(photo.frame.height, 300, accuracy: 1)
        } else {
            XCTAssertGreaterThan(photo.frame.height, photo.frame.width * 1.2, "taller than a square")
        }
    }

    private func capture(_ appearance: String, large: Bool) {
        // 1. Today's buttons, the camera's three modes.
        launch(appearance, large: large, ["-uiTestFoodScanHold", "-uiTestBarcodeNoRead"])
        shoot("today-buttons")
        openCamera()
        shoot("camera-meal")
        app.buttons["scanFoodMode.barcode"].tap()
        shoot("camera-barcode")
        app.buttons["scanFoodMode.label"].tap()
        shoot("camera-label")

        // 2. A meal photo: the card, held.
        app.buttons["scanFoodMode.meal"].tap()
        app.buttons["scanFoodShutter"].tap()
        XCTAssertTrue(card.waitForExistence(timeout: 5))
        reveal(card)
        shoot("today-card")

        // 3. Logged: the entry with its photo, its items screen and an item.
        launch(appearance, large: large)
        openCamera()
        app.buttons["scanFoodShutter"].tap()
        let entry = app.buttons["todayEntry.Poke bowl"]
        XCTAssertTrue(entry.waitForExistence(timeout: 10))
        reveal(entry)
        shoot("today-logged")
        entry.tap()
        XCTAssertTrue(app.buttons["scanEntrySave"].waitForExistence(timeout: 5))
        shoot("entry")
        app.swipeUp()
        shoot("entry-2")
        let item = app.buttons["scanItem.Tuna poke"]
        if !item.isHittable { app.swipeDown() }
        item.tap()
        XCTAssertTrue(app.buttons["scanItemRemove"].waitForExistence(timeout: 5))
        shoot("item")

        // 4. A label: reading (held), then the food.
        launch(appearance, large: large, ["-uiTestFoodScanHold"])
        openCamera()
        app.buttons["scanFoodMode.label"].tap()
        app.buttons["scanFoodShutter"].tap()
        XCTAssertTrue(app.buttons["scanFoodRetake"].waitForExistence(timeout: 5))
        assertLabelPhotoFillsItsSpace(above: app.descendants(matching: .any)["Reading the label…"].firstMatch, large: large)
        shoot("label-reading")
        launch(appearance, large: large)
        openCamera()
        app.buttons["scanFoodMode.label"].tap()
        app.buttons["scanFoodShutter"].tap()
        XCTAssertTrue(app.buttons["labelFoodLog"].waitForExistence(timeout: 10))
        shoot("label-food")
        app.swipeUp()
        shoot("label-food-2")

        // 5. The failures.
        for flag in ["nothing", "limit", "offline"] {
            launch(appearance, large: large, ["-uiTestFoodScanFail", flag])
            openCamera()
            app.buttons["scanFoodShutter"].tap()
            XCTAssertTrue(app.staticTexts["scanFailedTitle"].waitForExistence(timeout: 10))
            reveal(card)
            shoot("today-failed-\(flag)")
        }
        launch(appearance, large: large, ["-uiTestFoodScanFail", "nothing"])
        openCamera()
        app.buttons["scanFoodMode.label"].tap()
        app.buttons["scanFoodShutter"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["scanFoodLabelFailure"].waitForExistence(timeout: 10))
        assertLabelPhotoFillsItsSpace(above: app.descendants(matching: .any)["scanFoodLabelFailure"].firstMatch, large: large)
        shoot("label-not-found")

        // 6. Signed out; camera off.
        launch(appearance, large: large, ["-uiTestProfileSignedOut"])
        app.buttons["scanFoodButton"].tap()
        XCTAssertTrue(app.buttons["scanFoodSignIn"].waitForExistence(timeout: 5))
        shoot("signed-out")
        launch(appearance, large: large, ["-uiTestFoodScanNoCamera"])
        app.buttons["scanFoodButton"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["scanFoodCameraOff"].waitForExistence(timeout: 5))
        shoot("camera-off")

        // 7. Log food: the estimate row, then its card on Today (held).
        launch(appearance, large: large, ["-uiTestFoodScanHold"])
        app.buttons["logFoodPill"].tap()
        let search = app.textFields["logFoodSearch"]
        XCTAssertTrue(search.waitForExistence(timeout: 5))
        search.tap()
        search.typeText("2 eggs and toast")
        XCTAssertTrue(app.buttons["logFoodDescribe"].waitForExistence(timeout: 5))
        shoot("describe")
        app.buttons["logFoodDescribe"].tap()
        XCTAssertTrue(card.waitForExistence(timeout: 5))
        reveal(card)
        shoot("today-describe-card")
    }

    // MARK: N15 — a meal photo saves as a meal, its items as foods (D87)

    func testAMealPhotoSavesAsAMealAndAnItemAsAFood() { saveAMealPhoto("light", large: false) }
    func testCaptureSavedMealDarkAccessibility() { saveAMealPhoto("dark", large: true) }

    private func saveAMealPhoto(_ appearance: String, large: Bool) {
        launch(appearance, large: large)
        openCamera()
        app.buttons["scanFoodShutter"].tap()
        let entry = app.buttons["todayEntry.Poke bowl"]
        XCTAssertTrue(entry.waitForExistence(timeout: 10))
        reveal(entry)
        entry.tap()
        let saveMeal = app.buttons["scanEntrySaveMeal"]
        XCTAssertTrue(saveMeal.waitForExistence(timeout: 5), "a meal photo offers the bookmark")
        XCTAssertEqual(saveMeal.label, "Save to My meals")
        saveMeal.tap()
        XCTAssertEqual(saveMeal.label, "Remove from My meals")
        shoot("n15-meal-saved")

        let tuna = app.buttons["scanItem.Tuna poke"]
        for _ in 0..<4 where !tuna.isHittable { app.swipeUp() }
        tuna.tap()
        let saveItem = app.buttons["scanItemSaveFood"]
        XCTAssertTrue(saveItem.waitForExistence(timeout: 5), "each item offers the bookmark")
        XCTAssertEqual(saveItem.label, "Save to Saved foods")
        saveItem.tap()
        XCTAssertEqual(saveItem.label, "Remove from Saved foods")
        shoot("n15-item-saved")
        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(saveMeal.waitForExistence(timeout: 5))
        XCTAssertEqual(saveMeal.label, "Remove from My meals", "the meal is still the one in My meals")
        app.buttons["Cancel"].tap()
        guard !large else { return }

        let pill = app.buttons["logFoodPill"]
        for _ in 0..<6 where !(pill.exists && pill.isHittable) { app.swipeDown() }
        pill.tap()
        let meals = app.buttons["logFoodTab.My meals"].firstMatch
        XCTAssertTrue(meals.waitForExistence(timeout: 5))
        meals.tap()
        XCTAssertTrue(app.buttons["logFoodRow.meal.Poke bowl"].waitForExistence(timeout: 5), "one meal in My meals")
        app.buttons["logFoodTab.Saved foods"].firstMatch.tap()
        XCTAssertTrue(app.buttons["logFoodRow.Tuna poke"].waitForExistence(timeout: 5), "the item in Saved foods")
    }
}
