import XCTest

// Floodlight redesign ticket 07: the Scan sheets — Scan Machine (consent, camera, identifying,
// the result for each answer (D96: one editable Exercise / Model / Category screen), the error, sign in (public
// beta 06), Added), the machine
// form's one scan row (tester feedback 01) and Correct Model — on record in light and dark at Default and
// AccessibilityL on the design sample's Iron Temple; plus the direct-add and correction flows.
final class FloodlightScanUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    private func shoot(_ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    private func any(_ id: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: id).firstMatch
    }

    private func launch(_ extra: [String], appearance: String, large: Bool) {
        app.launchArguments = ["-uiTestReset", "-uiTestDesignSample", "-uiTestDesignHistory", "-uiTestDesignGyms"]
            + extra + ["-appearance", appearance]
        if large { app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"] }
        app.launch()
    }

    private func openIronTemple() {
        app.openTrain("Gyms")
        let iron = any("gymRow.Iron Temple")
        XCTAssertTrue(iron.waitForExistence(timeout: 15))
        iron.tap()
        XCTAssertTrue(any("scanMachine").waitForExistence(timeout: 10))
    }

    /// The camera's gym chip: "Iron Temple, N machines".
    private func machineCount() -> Int? {
        let chip = app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", "Iron Temple,")).firstMatch
        guard chip.waitForExistence(timeout: 3) else { return nil }
        return chip.label.split(separator: " ").compactMap { Int($0) }.first
    }

    /// An empty text field reports its placeholder as its value.
    private func isEmpty(_ field: XCUIElement) -> Bool {
        let value = field.value as? String ?? ""
        return value.isEmpty || value == field.placeholderValue
    }

    private func openScan() {
        openIronTemple()
        any("scanMachine").tap()
    }

    /// Swipes up inside the sheet until `element` is on screen and clear of the pinned bar.
    private func reach(_ element: XCUIElement, bar: XCUIElement? = nil, name: String? = nil, limit: Int = 8) {
        var page = 2
        func clear() -> Bool {
            guard element.exists, element.isHittable else { return false }
            let floor = bar.map { $0.frame.minY - 12 } ?? app.frame.maxY - 100
            return element.frame.maxY <= floor
        }
        while !clear(), page <= limit + 1 {
            app.swipeUp()
            Thread.sleep(forTimeInterval: 0.5)
            if let name { shoot("\(name)-\(page)") }
            page += 1
        }
    }

    // MARK: Scan Machine: consent → camera → identifying → result → Added

    func testCaptureScanLightDefault() { captureScan(appearance: "light", large: false) }
    func testCaptureScanLightAccessibility() { captureScan(appearance: "light", large: true) }
    func testCaptureScanDarkDefault() { captureScan(appearance: "dark", large: false) }
    func testCaptureScanDarkAccessibility() { captureScan(appearance: "dark", large: true) }

    private func captureScan(appearance: String, large: Bool) {
        launch(["-uiTestTerra", "-uiTestTerraSpecific", "-uiTestTerraNeedsConsent", "-uiTestTerraSlow"],
               appearance: appearance, large: large)
        let suffix = "\(appearance)-\(large ? "axl" : "default")"
        openScan()

        // S02: consent comes first (user decision 2), before the camera.
        let allow = app.buttons["allowAIPhotos"]
        XCTAssertTrue(allow.waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["scanShutter"].exists)
        Thread.sleep(forTimeInterval: 1.6)
        shoot("floodlight-07-consent-\(suffix)-1")
        reach(any("OpenAI data policies"), bar: allow, name: "floodlight-07-consent-\(suffix)", limit: 2)
        allow.tap()

        // S01: the camera (the fixture's drawn machine stands in), the gym chip with the count.
        let shutter = app.buttons["scanShutter"]
        XCTAssertTrue(shutter.waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Scan a machine or its label"].exists)
        let before = machineCount()
        XCTAssertNotNil(before, "the gym chip names the gym and its machine count")
        Thread.sleep(forTimeInterval: 1.0)
        shoot("floodlight-07-camera-\(suffix)")
        shutter.tap()

        // S03: identifying (the slow fixture holds it ~4 s).
        XCTAssertTrue(app.staticTexts["Identifying equipment…"].waitForExistence(timeout: 3)
                      || any("scanRescan").waitForExistence(timeout: 1))
        Thread.sleep(forTimeInterval: 1.0)
        shoot("floodlight-07-identifying-\(suffix)")

        // S04 (D96): the scan's answers filled in and editable — Model, Exercise, Category — with the duplicate
        // warning (Chest Press 2 is on this catalog model).
        let use = app.buttons["scanUseCandidate"]
        XCTAssertTrue(use.waitForExistence(timeout: 12))
        XCTAssertTrue(use.label.contains("Add to Iron Temple"), use.label)
        let model = any("scannedModel")
        XCTAssertTrue(model.waitForExistence(timeout: 5))
        XCTAssertEqual(model.value as? String, "Life Fitness Insignia Series Chest Press")
        XCTAssertEqual(any("scannedExercise.0").value as? String, "Seated Chest Press")
        XCTAssertEqual(any("scannedExerciseStatus.0").label, "Chest", "the existing exercise's body part (D101)")
        XCTAssertTrue(any("scannedCategory.selectorized").isSelected, "the AI's category guess")
        // D101: the hero names the machine by its Model, its category and the gym.
        let hero = any("scanResultHero").label
        XCTAssertTrue(hero.contains("Life Fitness Insignia Series Chest Press") && hero.contains("Selectorized")
                      && hero.contains("Iron Temple"), hero)
        XCTAssertTrue(use.isEnabled)
        Thread.sleep(forTimeInterval: 1.2)
        shoot("floodlight-07-result-specific-\(suffix)-1")
        let duplicate = any("scanDuplicate")
        XCTAssertTrue(duplicate.exists, "Chest Press 2 is already on this model")
        reach(any("scannedCategory.bodyweight"), bar: use, name: "floodlight-07-result-specific-\(suffix)", limit: 4)

        // Added: the machine is saved at Iron Temple and the count moves up by one.
        use.tap()
        let done = app.buttons["scanDone"]
        XCTAssertTrue(done.waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Added to Iron Temple"].exists)
        Thread.sleep(forTimeInterval: 1.6)
        shoot("floodlight-07-added-\(suffix)")

        // Scan another machine returns to the camera, the gym counting one more.
        app.buttons["scanAnother"].tap()
        XCTAssertTrue(shutter.waitForExistence(timeout: 5))
        XCTAssertEqual(machineCount(), before.map { $0 + 1 }, "the gym chip counts the added machine")
        app.buttons["scanCancel"].tap()
        XCTAssertTrue(any("scanMachine").waitForExistence(timeout: 5))
    }

    // MARK: The photo is what the camera showed (D99)

    /// The fixture's full photo has an orange post down each side that the preview cuts off. The picture shown while
    /// identifying is the cut photo, whole: the plate is in it, a post is not, and it has the preview's shape.
    func testThePhotoIsWhatTheCameraShowed() throws {
        launch(["-uiTestTerra", "-uiTestTerraSlow"], appearance: "light", large: false)
        openScan()
        let camera = any("scanFixtureCamera")
        XCTAssertTrue(camera.waitForExistence(timeout: 10))
        Thread.sleep(forTimeInterval: 1)
        let preview = camera.frame
        XCTAssertEqual(try orangeShare(of: app.screenshot()), 0, accuracy: 0.0005, "the posts are off the screen")
        app.buttons["scanShutter"].tap()
        let photo = app.images["The photo you took"].firstMatch
        XCTAssertTrue(photo.waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 0.8)
        XCTAssertEqual(photo.frame.width / photo.frame.height, preview.width / preview.height, accuracy: 0.02,
                       "the whole cut photo, in the preview's shape")
        XCTAssertEqual(try orangeShare(of: app.screenshot()), 0, accuracy: 0.0005, "nothing that was off the screen")
    }

    /// The share of the screen that is the fixture posts' orange.
    private func orangeShare(of shot: XCUIScreenshot) throws -> Double {
        let image = try XCTUnwrap(shot.image.cgImage)
        let width = image.width / 4, height = image.height / 4
        var bytes = [UInt8](repeating: 0, count: width * height * 4)
        let context = try XCTUnwrap(CGContext(data: &bytes, width: width, height: height, bitsPerComponent: 8,
                                              bytesPerRow: width * 4, space: CGColorSpaceCreateDeviceRGB(),
                                              bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        let orange = stride(from: 0, to: bytes.count, by: 4).filter {
            bytes[$0] > 200 && (90...170).contains(bytes[$0 + 1]) && bytes[$0 + 2] < 80
        }.count
        return Double(orange) / Double(width * height)
    }

    // MARK: The other answers, the error, sign in (public beta 06)

    func testCaptureOutcomesLightDefault() { captureOutcomes(appearance: "light", large: false) }
    func testCaptureOutcomesLightAccessibility() { captureOutcomes(appearance: "light", large: true) }
    func testCaptureOutcomesDarkDefault() { captureOutcomes(appearance: "dark", large: false) }
    func testCaptureOutcomesDarkAccessibility() { captureOutcomes(appearance: "dark", large: true) }

    private func scanTo(_ kind: String?, appearance: String, large: Bool) -> XCUIElement {
        launch(["-uiTestTerra"] + (kind.map { ["-uiTestTerra" + $0] } ?? []), appearance: appearance, large: large)
        openScan()
        let shutter = app.buttons["scanShutter"]
        XCTAssertTrue(shutter.waitForExistence(timeout: 10))
        shutter.tap()
        return app.buttons["scanUseCandidate"]
    }

    private func captureOutcomes(appearance: String, large: Bool) {
        let suffix = "\(appearance)-\(large ? "axl" : "default")"

        // New model (D96): a maker/model the catalog lacks fills Model in as read; no catalog model, so no duplicate.
        var use = scanTo("NewModel", appearance: appearance, large: large)
        XCTAssertTrue(use.waitForExistence(timeout: 10))
        XCTAssertEqual(any("scannedModel").value as? String, "Fixture Brand Printed Test Press")
        XCTAssertEqual(any("scannedExercise.0").value as? String, "Seated Chest Press")
        XCTAssertTrue(any("scannedCategory.plateLoaded").isSelected, "the AI's category guess")
        XCTAssertTrue(use.isEnabled)
        XCTAssertFalse(any("scanDuplicate").exists)
        Thread.sleep(forTimeInterval: 1.2)
        shoot("floodlight-07-result-newmodel-\(suffix)")

        // Ambiguous: two catalog rows share the name — Model still says what was read, but nothing is linked (D56),
        // so Chest Press 2 (on one of them) is not called a duplicate.
        use = scanTo("Ambiguous", appearance: appearance, large: large)
        XCTAssertTrue(use.waitForExistence(timeout: 10))
        XCTAssertEqual(any("scannedModel").value as? String, "Life Fitness Insignia Series Chest Press")
        XCTAssertTrue(use.isEnabled)
        XCTAssertFalse(any("scanDuplicate").exists, "no catalog model is linked, so no duplicate")
        Thread.sleep(forTimeInterval: 1.2)
        shoot("floodlight-07-result-ambiguous-\(suffix)")

        // Generic: the exercise is proposed, Model is left empty and required; Another exercise adds a row.
        use = scanTo(nil, appearance: appearance, large: large)
        XCTAssertTrue(use.waitForExistence(timeout: 10))
        XCTAssertEqual(any("scannedExercise.0").value as? String, "Seated Chest Press")
        XCTAssertTrue(isEmpty(any("scannedModel")), "a generic answer names no model")
        XCTAssertFalse(use.isEnabled, "the model is required")
        Thread.sleep(forTimeInterval: 1.2)
        shoot("floodlight-07-result-generic-\(suffix)-1")
        let another = any("scannedAnotherExercise")
        reach(another, bar: use, name: "floodlight-07-result-generic-\(suffix)", limit: 4)
        another.tap()
        XCTAssertTrue(any("scannedExercise.1").waitForExistence(timeout: 5), "a second exercise row")

        // Uncertain: nothing read, nothing filled in — Add stays disabled.
        use = scanTo("Uncertain", appearance: appearance, large: large)
        XCTAssertTrue(use.waitForExistence(timeout: 10))
        XCTAssertFalse(use.isEnabled)
        XCTAssertTrue(any("scanResultHero").label.contains("Not identified"), any("scanResultHero").label)
        Thread.sleep(forTimeInterval: 1.2)
        shoot("floodlight-07-result-uncertain-\(suffix)")

        // The error, beside the photo.
        _ = scanTo("Offline", appearance: appearance, large: large)
        XCTAssertTrue(any("scanAIError").waitForExistence(timeout: 10))
        Thread.sleep(forTimeInterval: 1.0)
        shoot("floodlight-07-error-\(suffix)")

        // Signed out (ticket 06): consent first, then the sign-in step (no Terra fixture, no account).
        launch([], appearance: appearance, large: large)
        openScan()
        // Photo consent may already be stored on this simulator; the sign-in step follows it either way.
        let allow = app.buttons["allowAIPhotos"]
        if allow.waitForExistence(timeout: 5) { allow.tap() }
        XCTAssertTrue(app.buttons["scannerSignIn"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["scanManual"].exists)
        Thread.sleep(forTimeInterval: 0.8)
        shoot("floodlight-07-signin-\(suffix)")
        // Type it in instead hands over to New Machine (D96).
        XCTAssertEqual(app.buttons["scanManual"].label, "Type it in instead")
        app.buttons["scanManual"].tap()
        XCTAssertTrue(app.buttons["saveMachine"].waitForExistence(timeout: 5), "New Machine")
        XCTAssertTrue(any("machineModel").exists)
    }

    // MARK: The machine form (tester feedback 01: one scan, the GPT flow; no on-device label reader)

    func testCaptureMachineFormLightDefault() { captureMachineForm(appearance: "light", large: false) }
    func testCaptureMachineFormLightAccessibility() { captureMachineForm(appearance: "light", large: true) }
    func testCaptureMachineFormDarkDefault() { captureMachineForm(appearance: "dark", large: false) }
    func testCaptureMachineFormDarkAccessibility() { captureMachineForm(appearance: "dark", large: true) }

    private func captureMachineForm(appearance: String, large: Bool) {
        launch([], appearance: appearance, large: large)
        let suffix = "\(appearance)-\(large ? "axl" : "default")"
        openIronTemple()
        let add = any("addMachine")
        reach(add)
        add.tap()
        let scan = app.buttons["scanMachineLabel"]
        XCTAssertTrue(scan.waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 1.5) // the sheet slides up; let it land
        shoot("tf01-machine-form-\(suffix)-1")
        reach(any("machineUnitPicker"), name: "tf01-machine-form-\(suffix)", limit: 3)
    }

    // MARK: Correct Model

    func testCaptureCorrectionLightDefault() { captureCorrection(appearance: "light", large: false) }
    func testCaptureCorrectionLightAccessibility() { captureCorrection(appearance: "light", large: true) }
    func testCaptureCorrectionDarkDefault() { captureCorrection(appearance: "dark", large: false) }
    func testCaptureCorrectionDarkAccessibility() { captureCorrection(appearance: "dark", large: true) }

    private func openCorrection() {
        openIronTemple()
        let chest = any("machineRow.Chest Press 2")
        for _ in 0..<8 { guard !(chest.exists && chest.isHittable
                               && chest.frame.maxY < app.tabBars.firstMatch.frame.minY - 8) else { break }; app.swipeUp() }
        chest.staticTexts["Chest Press 2"].tap()
        let correct = any("machineDetail.correctModel")
        XCTAssertTrue(any("machineDetail.best.0").waitForExistence(timeout: 10))
        reach(correct)
        correct.tap()
        XCTAssertTrue(any("correctModel.commit").waitForExistence(timeout: 5))
    }

    /// The first suggested model that is not the current one.
    private var suggestion: XCUIElement {
        app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@ AND NOT identifier ENDSWITH %@",
                                         "correctModel.option.", "Insignia Series Chest Press")).firstMatch
    }

    private func captureCorrection(appearance: String, large: Bool) {
        launch([], appearance: appearance, large: large)
        let suffix = "\(appearance)-\(large ? "axl" : "default")"
        openCorrection()
        let commit = any("correctModel.commit")
        XCTAssertFalse(commit.isEnabled, "nothing to correct until the model changes")
        Thread.sleep(forTimeInterval: 1.0)
        shoot("floodlight-07-correct-\(suffix)-1")
        let pick = suggestion
        XCTAssertTrue(pick.waitForExistence(timeout: 5), "a likely correction is suggested")
        reach(pick, bar: commit)
        pick.tap()
        let past = any("correctModel.scope.applyToPast")
        reach(past, bar: commit)
        past.tap()
        XCTAssertTrue(commit.isEnabled)
        Thread.sleep(forTimeInterval: 1.0)
        shoot("floodlight-07-correct-picked-\(suffix)")
        commit.tap()
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Change the model in")).firstMatch
                        .waitForExistence(timeout: 5), "past workouts are rewritten only after asking")
        Thread.sleep(forTimeInterval: 0.6)
        shoot("floodlight-07-correct-confirm-\(suffix)")
        // Dismiss the question (a popover with no Cancel button at the default size) by a tap
        // outside it; the sheet stays.
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.2)).tap()
        XCTAssertTrue(commit.waitForExistence(timeout: 5), "cancelling the question keeps the sheet")
    }

    // MARK: Flows

    /// What a finished workout says Chest Press 2 was: the history detail's snapshot equipment
    /// line ("Chest Press 2 · <model at log time>", D23). Opens the recent workouts until one used
    /// it, reads the line, and comes back to the Gyms tab where it was.
    private func historyEquipment(_ machine: String = "Chest Press 2") -> String? {
        // Right after a sheet closes the tab bar is still settling; a tap then has no hit point.
        let tab = app.tabBars.buttons["History"]
        for _ in 0..<10 { guard !tab.isHittable else { break }; Thread.sleep(forTimeInterval: 0.5) }
        Thread.sleep(forTimeInterval: 0.6)
        tab.tap()
        // Back to Train with ONE tap: the page left pushed there (the machine) stays. `openTrain` would tap again when
        // the switcher is hidden by a pushed page, popping the machine (S2; the check after Cancel needs that page).
        defer { app.tabBars.buttons["Train"].tap() }
        let rows = app.buttons.matching(identifier: "historyWorkoutRow")
        // The list's rows stay in the accessibility tree under a pushed detail, so "back on the
        // list" means no Back button: pop until there is none.
        let back = app.navigationBars.buttons["BackButton"]
        func popToList() {
            for _ in 0..<4 { guard back.exists else { break };
                back.firstMatch.tap()
                Thread.sleep(forTimeInterval: 0.8)
            }
        }
        popToList()
        XCTAssertTrue(rows.firstMatch.waitForExistence(timeout: 10))
        for index in 0..<5 {
            let row = rows.element(boundBy: index)
            guard row.exists else { break }
            for _ in 0..<4 { guard !(row.isHittable && row.frame.maxY < app.tabBars.firstMatch.frame.minY - 8) else { break }; app.swipeUp() }
            row.tap()
            let line = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "\(machine) · ")).firstMatch
            let found = line.waitForExistence(timeout: 3) ? line.label : nil
            popToList()
            XCTAssertFalse(back.exists, "back on the History list")
            if let found { return found }
        }
        return nil
    }

    private var currentModel: String { "Insignia Series Chest Press" }

    /// The machine page exists UNDER the sheet too, so "closed" means the sheet's own commit is gone.
    private func assertSheetClosed() {
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: any("correctModel.commit"))
        XCTAssertEqual(XCTWaiter.wait(for: [gone], timeout: 5), .completed, "the Correct Model sheet closed")
        XCTAssertTrue(any("machineDetail.correctModel").waitForExistence(timeout: 5))
    }

    /// The suggestion's model name, from its identifier ("correctModel.option.<maker model>").
    private func pickSuggestion() -> String {
        let pick = suggestion
        XCTAssertTrue(pick.waitForExistence(timeout: 5), "a likely correction is suggested")
        let displayName = pick.identifier.replacingOccurrences(of: "correctModel.option.", with: "")
        reach(pick, bar: any("correctModel.commit"))
        pick.tap()
        return displayName
    }

    /// Future-only needs no question, changes the machine's model, and leaves history as logged.
    func testFutureOnlyCorrectionAppliesWithoutAsking() {
        launch([], appearance: "dark", large: false)
        let before = historyEquipment()
        XCTAssertTrue(before?.contains(currentModel) == true, "history names the model at log time: \(String(describing: before))")
        openCorrection()
        let chosen = pickSuggestion()
        any("correctModel.commit").tap()
        XCTAssertFalse(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Change the model in")).firstMatch.exists)
        assertSheetClosed()
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", chosen)).firstMatch
                        .waitForExistence(timeout: 5), "the machine page shows \(chosen)")
        XCTAssertEqual(historyEquipment(), before, "future-only leaves logged workouts on the old model")
    }

    /// Apply to Past asks first; cancelling the question (and the sheet) changes nothing; confirming
    /// rewrites this machine's logged workouts to the new model.
    func testPastCorrectionAsksThenApplies() {
        launch([], appearance: "light", large: false)
        let before = historyEquipment()
        XCTAssertTrue(before?.contains(currentModel) == true, "history names the model at log time: \(String(describing: before))")
        openCorrection()
        let chosen = pickSuggestion()
        let past = any("correctModel.scope.applyToPast")
        reach(past, bar: any("correctModel.commit"))
        XCTAssertTrue(past.value.map { "\($0)" }?.hasPrefix("Rewrites") == true, "\(String(describing: past.value))")
        past.tap()
        any("correctModel.commit").tap()
        // The scope tile carries the same label; the question's button is the one that is not the tile.
        let confirm = app.buttons.matching(NSPredicate(format: "label == %@ AND identifier != %@",
                                                       "Apply to Past Workouts Too", "correctModel.scope.applyToPast")).firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))

        // Cancel the question (on iOS 27 a popover on the tile, with no Cancel button: a tap
        // outside it), then the sheet: nothing changed.
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.2)).tap()
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: confirm)
        XCTAssertEqual(XCTWaiter.wait(for: [gone], timeout: 5), .completed, "the question closed")
        XCTAssertTrue(any("correctModel.commit").waitForExistence(timeout: 5), "cancelling the question keeps the sheet")
        app.buttons["scanCancel"].tap()
        assertSheetClosed()
        XCTAssertFalse(app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", chosen)).firstMatch.exists,
                       "the machine keeps its model")
        XCTAssertEqual(historyEquipment(), before, "cancelling leaves history alone")

        // Now confirm it.
        any("machineDetail.correctModel").tap()
        XCTAssertTrue(any("correctModel.commit").waitForExistence(timeout: 5))
        XCTAssertEqual(pickSuggestion(), chosen)
        reach(past, bar: any("correctModel.commit"))
        past.tap()
        any("correctModel.commit").tap()
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        confirm.tap()
        assertSheetClosed()
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", chosen)).firstMatch
                        .waitForExistence(timeout: 5), "the machine page shows \(chosen)")
        let after = historyEquipment()
        XCTAssertEqual(after, "Chest Press 2 · \(chosen)", "the logged workouts now name the corrected model")
    }

    /// D96: the scan's Model is the user's to edit. Clearing it disables the commit and drops the duplicate line;
    /// another model typed there is saved as typed, with no catalog model linked (the machine row then names its
    /// exercise, not a model) — from New Machine, both sheets close onto the gym page.
    func testEditingTheScannedModelSavesItAsTypedWithoutTheLink() {
        launch(["-uiTestTerra", "-uiTestTerraSpecific"], appearance: "dark", large: false)
        openIronTemple()
        let add = any("addMachine")
        reach(add)
        add.tap()
        let scan = app.buttons["scanMachineLabel"]
        XCTAssertTrue(scan.waitForExistence(timeout: 5))
        scan.tap()
        let shutter = app.buttons["scanShutter"]
        XCTAssertTrue(shutter.waitForExistence(timeout: 10))
        shutter.tap()
        let use = app.buttons["scanUseCandidate"]
        XCTAssertTrue(use.waitForExistence(timeout: 10))
        XCTAssertEqual(use.label, "Add")
        XCTAssertEqual(any("scannedExercise.0").value as? String, "Seated Chest Press")
        XCTAssertTrue(any("scanDuplicate").exists, "the linked model is already at Iron Temple")
        let model = any("scannedModel")
        reach(model, bar: use)
        let old = model.value as? String ?? ""
        XCTAssertEqual(old, "Life Fitness Insignia Series Chest Press")
        // At the trailing edge of the field's LAST line (the long model wraps), so the deletes reach every character.
        // Typed at the app, not the element. Seen on 2026-12-04's runs: as the field shrinks from two lines to one the
        // software keyboard can drop away mid-typing (the field keeps focus), so the rest is deleted after a re-tap.
        for attempt in 0..<4 {
            let left = any("scannedModel").value as? String ?? ""
            guard !isEmpty(any("scannedModel")) else { break }
            if !app.keyboards.firstMatch.exists {
                if attempt > 0 { print("scannedModel: keyboard gone with \(left.count) characters left") }
                any("scannedModel").coordinate(withNormalizedOffset: CGVector(dx: 0.95, dy: 0.85)).tap()
                _ = app.keyboards.firstMatch.waitForExistence(timeout: 3)
            }
            app.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: left.count + 2))
        }
        XCTAssertTrue(isEmpty(any("scannedModel")), "Model cleared")
        XCTAssertFalse(use.isEnabled, "the model is required")
        XCTAssertFalse(any("scanDuplicate").exists, "an empty model links nothing")
        if !app.keyboards.firstMatch.exists { any("scannedModel").tap(); _ = app.keyboards.firstMatch.waitForExistence(timeout: 3) }
        app.typeText("Insignia Series Shoulder Press")
        app.buttons["dismissEquipmentKeyboard"].tap()
        XCTAssertEqual(any("scannedModel").value as? String, "Insignia Series Shoulder Press")
        XCTAssertFalse(any("scanDuplicate").exists, "an edited model is not the linked one")
        XCTAssertTrue(use.isEnabled)
        use.tap()
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: app.buttons["saveMachine"])
        XCTAssertEqual(XCTWaiter.wait(for: [gone], timeout: 5), .completed, "the scan closed New Machine too")
        // D102: the machine (its exercise is Seated Chest Press) is under Chest, near the top; the page may be anywhere,
        // so back to the top first, then down (codex-review-04 #8).
        let row = any("machineRow.Insignia Series Shoulder Press")
        for _ in 0..<10 { guard !row.exists else { break }; app.swipeDown() }
        for _ in 0..<10 { guard !row.exists else { break }; app.swipeUp() }
        XCTAssertTrue(row.waitForExistence(timeout: 5), "the machine is saved under the typed model")
        XCTAssertTrue(row.staticTexts["Seated Chest Press"].exists, "no catalog model: the row names its exercise")
    }

    /// The generic answer proposes the exercise; with a Model typed it is added straight to the gym and listed.
    func testScanMachineAddsTheMachineDirectly() {
        launch(["-uiTestTerra"], appearance: "dark", large: false)
        openScan()
        app.buttons["scanShutter"].tap()
        let use = app.buttons["scanUseCandidate"]
        XCTAssertTrue(use.waitForExistence(timeout: 10))
        XCTAssertEqual(any("scannedExercise.0").value as? String, "Seated Chest Press")
        XCTAssertFalse(use.isEnabled, "the model is required")
        let model = any("scannedModel")
        reach(model, bar: use)
        model.tap()
        model.typeText("Chest press")
        app.buttons["dismissEquipmentKeyboard"].tap()
        XCTAssertEqual(any("scannedModel").value as? String, "Chest press")
        use.tap()
        XCTAssertTrue(app.buttons["scanDone"].waitForExistence(timeout: 5))
        app.buttons["scanDone"].tap()
        let row = any("machineRow.Chest press")
        for _ in 0..<10 { guard !row.exists else { break }; app.swipeUp() }
        XCTAssertTrue(row.waitForExistence(timeout: 5), "the scanned machine is at Iron Temple")
    }
}
