import XCTest
import Vision

final class AskAIUITests: XCTestCase {
    private var app: XCUIApplication!
    override func setUp() { continueAfterFailure = false; app = XCUIApplication() }
    private func launch(_ extra: [String] = [], large: Bool = false) {
        app.launchArguments = ["-uiTestReset", "-uiTestTerra"] + extra
        if large { app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"] }
        app.launch()
    }
    private func any(_ id: String) -> XCUIElement { app.descendants(matching: .any).matching(identifier: id).firstMatch }
    private func reach(_ element: XCUIElement) {
        for _ in 0..<20 {
            // The Ask AI flow (Floodlight ticket 10) pins its own bars: under its top bar and above its
            // step command, not the navigation bar and tab bar.
            let pinned = ["routineNext", "generateAIRoutine", "routineSignIn", "saveAIRoutine"]
                .map { app.buttons[$0] }.first { $0.exists && element.identifier != $0.identifier }
            let flowTop = app.buttons["routineCancel"].exists ? app.buttons["routineCancel"].frame.maxY + 56 : 0
            let top = max(app.navigationBars.firstMatch.frame.maxY + 8, flowTop)
            let bottom = app.keyboards.firstMatch.exists ? app.keyboards.firstMatch.frame.minY - 8
                : (pinned.map { $0.frame.minY - 12 } ?? app.frame.maxY - 85)
            if element.exists && element.isHittable && element.frame.minY >= top && element.frame.maxY <= bottom { return }
            let down = element.exists && element.frame.minY < top
            let from = app.coordinate(withNormalizedOffset: CGVector(dx: 0.45, dy: down ? 0.4 : 0.65))
            let to = app.coordinate(withNormalizedOffset: CGVector(dx: 0.45, dy: down ? 0.65 : 0.4))
            from.press(forDuration: 0.1, thenDragTo: to)
        }
        XCTAssertTrue(element.exists && element.isHittable)
    }
    /// The scan sheet's commit is pinned at the sheet's foot (Floodlight ticket 07): it never
    /// scrolls, and at AX sizes it sits below `reach`'s tab-bar margin, so it is only required to
    /// be hittable.
    private func pinned(_ element: XCUIElement) {
        XCTAssertTrue(element.waitForExistence(timeout: 5) && element.isHittable)
    }
    private func enable(_ id: String) {
        let control = app.switches[id].firstMatch; reach(control)
        if control.value as? String != "1" { control.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)).tap() }
        XCTAssertEqual(control.value as? String, "1")
    }
    private func shot(_ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot()); attachment.name = name; attachment.lifetime = .keepAlways; add(attachment)
    }
    // Floodlight ticket 10: the routine flow is stepped — Goals (Next) → Equipment (Generate) → Your week.
    private var routineGoals: XCUIElement {
        app.textViews["routineGoals"].exists ? app.textViews["routineGoals"] : app.textFields["routineGoals"]
    }
    private func typeGoals(_ text: String) {
        let goals = routineGoals; XCTAssertTrue(goals.waitForExistence(timeout: 5)); goals.tap()
        _ = app.keyboards.firstMatch.waitForExistence(timeout: 3); goals.typeText(text)
        // AX can briefly report the first word while the recording already shows the complete text (beta 13).
        // Await the exact value; never retype or advance with a partial goal.
        let entered = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", text), object: routineGoals)
        XCTAssertEqual(XCTWaiter.wait(for: [entered], timeout: 5), .completed)
        // Beta 13: Return is reliable even when the floating toolbar Done is absent on a phone.
        goals.typeText("\n")
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: 5))
        XCTAssertEqual(routineGoals.value as? String, text, "Return must not become part of the goal")
    }
    private func toEquipment() {
        let next = app.buttons["routineNext"]; XCTAssertTrue(next.waitForExistence(timeout: 5)); next.tap()
        XCTAssertTrue(any("routineGym").waitForExistence(timeout: 5))
    }
    /// Equipment and cardio are tiles (buttons with the selected trait), not switches.
    private func choose(_ id: String) {
        let tile = app.buttons[id].firstMatch; reach(tile)
        if !tile.isSelected { tile.tap() }
        XCTAssertTrue(tile.isSelected, "\(id) chosen")
    }
    private func chooseGym(_ name: String) {
        let menu = any("routineGym"); reach(menu); menu.tap()
        let item = app.buttons[name].firstMatch; XCTAssertTrue(item.waitForExistence(timeout: 5)); item.tap()
    }
    private func addGymFromRoutine(_ name: String) {
        let menu = any("routineGym"); reach(menu); menu.tap()
        let add = app.buttons["Add Gym…"].firstMatch; XCTAssertTrue(add.waitForExistence(timeout: 5)); add.tap()
        let field = app.textFields["gymName"]; XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap(); field.typeText(name); app.buttons["saveGym"].tap()
    }
    /// Cancel from Your week asks first (ticket 10, decision 3).
    private func discardWeekAndClose() {
        app.buttons["routineCancel"].tap()
        let discard = app.buttons["Discard Week"].firstMatch; XCTAssertTrue(discard.waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 0.6); discard.tap()
    }
    private func scanner() {
        app.openTrain("Gyms"); app.buttons["addGym"].tap()
        let field = app.textFields["gymName"]; XCTAssertTrue(field.waitForExistence(timeout: 5)); field.tap(); field.typeText("AI Gym")
        app.buttons["saveGym"].tap()
        let row = any("gymRow.AI Gym"); XCTAssertTrue(row.waitForExistence(timeout: 5)); row.tap()
        app.buttons["addMachine"].tap()
        app.buttons["scanMachineLabel"].tap()
    }
    /// D96: types into one of the scan result's fields (ids `scanned…`) and closes the keyboard.
    private func typeScanned(_ text: String, into id: String) {
        let field = any(id); XCTAssertTrue(field.waitForExistence(timeout: 5))
        for _ in 0..<5 where !field.isHittable { app.swipeUp() }
        field.tap(); _ = app.keyboards.firstMatch.waitForExistence(timeout: 3); field.typeText(text)
        let done = app.buttons["dismissEquipmentKeyboard"]; if done.waitForExistence(timeout: 2) { done.tap() }
        XCTAssertEqual(any(id).value as? String, text)
    }
    /// D96: clears a filled scan field (tapped at its end, so the deletes reach every character) and types `text`.
    private func retypeScanned(_ text: String, into id: String) {
        let field = any(id); XCTAssertTrue(field.waitForExistence(timeout: 5))
        let commit = app.buttons["scanUseCandidate"]
        for _ in 0..<6 { guard !(field.isHittable && field.frame.maxY < commit.frame.minY - 20) else { break }; app.swipeUp() }
        XCTAssertLessThan(field.frame.maxY, commit.frame.minY - 20, "the field is clear of the pinned bar")
        // At the trailing edge of the field's LAST line (a long model wraps), so the deletes reach every character.
        let old = field.value as? String ?? ""
        field.coordinate(withNormalizedOffset: CGVector(dx: 0.95, dy: 0.85)).tap()
        _ = app.keyboards.firstMatch.waitForExistence(timeout: 3)
        // Typed at the app, not the element: a wrapped field shrinks as it empties, and an element-targeted typeText
        // can stop there.
        app.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: old.count + 2))
        let cleared = any(id).value as? String ?? ""
        XCTAssertTrue(cleared.isEmpty || cleared == any(id).placeholderValue, "cleared: \(cleared)")
        app.typeText(text)
        app.buttons["dismissEquipmentKeyboard"].tap()
        XCTAssertEqual(any(id).value as? String, text)
    }
    func testGenericScanConfirmsBeforeSavingDefault() { genericScan(large: false) }
    func testGenericScanConfirmsBeforeSavingAccessibility() { genericScan(large: true) }
    private func genericScan(large: Bool) {
        launch(large: large); scanner()
        let shutter = app.buttons["scanShutter"]; XCTAssertTrue(shutter.waitForExistence(timeout: 5)); shutter.tap()
        let use = app.buttons["scanUseCandidate"]; XCTAssertTrue(use.waitForExistence(timeout: 10))
        shot("ai-scan-proposal-\(large ? "axl" : "default")")
        // D96: a generic answer proposes the exercise but no model — Add waits until the user types one.
        XCTAssertEqual(any("scannedExercise.0").value as? String, "Seated Chest Press")
        XCTAssertFalse(use.isEnabled, "the model is required")
        typeScanned("Chest press", into: "scannedModel")
        pinned(use); XCTAssertTrue(use.isEnabled); use.tap()
        // The scan saves the machine and closes New Machine too.
        XCTAssertTrue(app.buttons["saveMachine"].waitForNonExistence(timeout: 5), "New Machine closed")
        XCTAssertTrue(any("machineRow.Chest press").waitForExistence(timeout: 5))
    }
    func testScanFailureAndRescanRemainUsable() {
        launch(["-uiTestTerraOffline"]); scanner(); app.buttons["scanShutter"].tap()
        XCTAssertTrue(any("scanAIError").waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["scanUseCandidate"].exists)
        // Floodlight ticket 07: the error sits beside the photo; Take another photo re-arms the camera.
        app.buttons["scanRescan"].tap()
        let shutter = app.buttons["scanShutter"]; XCTAssertTrue(shutter.waitForExistence(timeout: 5))
        XCTAssertTrue(shutter.isEnabled)
    }
    func testRescanDropsLateAIResponse() {
        launch(["-uiTestTerraSlow"]); scanner(); app.buttons["scanShutter"].tap()
        let rescan = app.buttons["scanRescan"]; XCTAssertTrue(rescan.waitForExistence(timeout: 2)); rescan.tap()
        XCTAssertTrue(app.buttons["scanShutter"].waitForExistence(timeout: 5))
        let noResult = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == true"), object: app.buttons["scanUseCandidate"])
        noResult.isInverted = true
        XCTAssertEqual(XCTWaiter.wait(for: [noResult], timeout: 5), .completed)
    }
    func testEmptyStartScreenDrawsDefault() { emptyStartCapture(large: false) }
    func testEmptyStartScreenDrawsAccessibility() { emptyStartCapture(large: true) }
    private func emptyStartCapture(large: Bool) {
        launch(large: large); app.openTrain()
        let lifting = app.trainStartButton("startEmptyWorkout")
        XCTAssertTrue(lifting.waitForExistence(timeout: 5)); reach(lifting)
        assertDrawn("Start Lifting", in: lifting)
        let cardio = app.trainStartButton("startCardio"); reach(cardio); assertDrawn("Start Cardio", in: cardio)
        shot("followup-start-top-\(large ? "axl" : "default")")
        let ask = app.buttons["askAIRoutine"]; reach(ask); assertDrawn("Templates", in: ask)
        shot("followup-start-\(large ? "axl" : "default")")
    }

    func testAllThreeGeneratedTemplatesAppearWithoutRestart() { allThreeTemplates() }
    func testAllThreeGeneratedTemplatesInPopulatedListDefault() { allThreeTemplates(populated: true) }
    func testAllThreeGeneratedTemplatesInPopulatedListAccessibility() { allThreeTemplates(populated: true, large: true) }
    private func allThreeTemplates(populated: Bool = false, large: Bool = false) {
        launch(populated ? ["-uiTestTemplate", "-uiTestTerraFullRoutine"] : [], large: large); app.openTrain()
        if populated {
            app.openTrain("Gyms"); app.buttons["addGym"].tap()
            let name = app.textFields["gymName"]; XCTAssertTrue(name.waitForExistence(timeout: 5))
            name.tap(); name.typeText("Template Gym"); app.buttons["saveGym"].tap()
            app.openTrain(); app.buttons["gymPicker"].tap()
            app.buttons["Template Gym"].tap()
        }
        let ask = app.buttons["askAIRoutine"]; reach(ask); ask.tap()
        typeGoals("Build strength"); toEquipment()
        choose("routineEquipment.dumbbells")
        let generate = app.buttons["generateAIRoutine"]; generate.tap()
        XCTAssertTrue(any("routineDay.2").waitForExistence(timeout: 10))
        app.buttons["saveAIRoutine"].tap()
        // Floodlight ticket 10: the Saved step lists the three templates; Done closes the flow.
        let done = app.buttons["routineSavedDone"]; XCTAssertTrue(done.waitForExistence(timeout: 10))
        XCTAssertTrue(any("routineSavedTitle").label.hasPrefix("3 templates saved"))
        done.tap()
        XCTAssertTrue(app.navigationBars["Train"].waitForExistence(timeout: 10))
        for day in 1...3 {
            for _ in 0..<4 { app.swipeDown() }
            let tile = app.buttons["templateTile.Day \(day) — Fitness"]
            reach(tile)
            shot("ai-immediate-template-\(day)-\(large ? "axl" : "default")")
            assertDrawn("Day \(day)", in: tile)
            XCTAssertEqual(app.buttons.matching(identifier: "templateTile.Day \(day) — Fitness").count, 1)
            tile.tap()
            XCTAssertTrue(app.buttons["startTemplate"].waitForExistence(timeout: 5))
            app.navigationBars.buttons.element(boundBy: 0).tap()
        }
    }

    /// Accessibility can report an invisible lazy-grid cell as present. Inspect rendered pixels too.
    private func assertDrawn(_ text: String, in element: XCUIElement) {
        let screenshot = app.screenshot().image
        guard let pixels = screenshot.cgImage else { return XCTFail("Screenshot has no pixels") }
        let frame = element.frame.intersection(app.frame)
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.regionOfInterest = CGRect(x: frame.minX / app.frame.width,
                                         y: 1 - frame.maxY / app.frame.height,
                                         width: frame.width / app.frame.width,
                                         height: frame.height / app.frame.height)
        do { try VNImageRequestHandler(cgImage: pixels).perform([request]) }
        catch { return XCTFail("Screenshot OCR failed: \(error)") }
        let visible = (request.results ?? []).compactMap { $0.topCandidates(1).first?.string }.joined(separator: " ")
        print("Rendered template OCR: \(visible)")
        XCTAssertTrue(visible.contains(text), "Card exists in accessibility but its title is not drawn: \(text). Pixels read: \(visible)")
    }

    func testScanMachinesDuringRoutineSetupDefault() { scanDuringRoutine(large: false) }
    func testScanMachinesDuringRoutineSetupAccessibility() { scanDuringRoutine(large: true) }
    private func scanDuringRoutine(large: Bool) {
        launch(large: large); app.openTrain()
        let ask = app.buttons["askAIRoutine"]; reach(ask)
        XCTAssertEqual(ask.label, "Ask AI for Templates")
        shot("followup-start-\(large ? "axl" : "default")"); ask.tap()
        typeGoals("Build strength with my machines"); toEquipment()
        shot("followup-no-gym-\(large ? "axl" : "default")")
        addGymFromRoutine("Routine Gym")
        let scan = app.buttons["routineScanMachine"]; XCTAssertTrue(scan.waitForExistence(timeout: 5)); reach(scan)
        XCTAssertEqual(any("routineMachineCount").label, "0 saved machines")
        shot("followup-empty-gym-\(large ? "axl" : "default")")
        for count in 1...2 {
            scan.tap()
            let shutter = app.buttons["scanShutter"]; XCTAssertTrue(shutter.waitForExistence(timeout: 5))
            XCTAssertTrue(app.staticTexts["Scan a machine or its label"].exists)
            shot("followup-capture-\(large ? "axl" : "default")"); shutter.tap()
            let use = app.buttons["scanUseCandidate"]; XCTAssertTrue(use.waitForExistence(timeout: 10)); pinned(use)
            shot("followup-proposal-\(large ? "axl" : "default")")
            // D96: the generic answer leaves Model for the user.
            XCTAssertFalse(use.isEnabled, "the model is required")
            typeScanned("Chest press", into: "scannedModel")
            pinned(use); use.tap()
            // Floodlight ticket 07: the scan adds the machine itself and ends on the Added step.
            let done = app.buttons["scanDone"]; XCTAssertTrue(done.waitForExistence(timeout: 5))
            shot("followup-added-\(large ? "axl" : "default")"); done.tap()
            XCTAssertTrue(scan.waitForExistence(timeout: 5)); reach(scan)
            // Floodlight ticket 10: "1 saved machine" (singular), "2 saved machines".
            XCTAssertEqual(any("routineMachineCount").label, "\(count) saved \(count == 1 ? "machine" : "machines")")
        }
        shot("followup-scanned-equipment-\(large ? "axl" : "default")")
        scan.tap(); XCTAssertTrue(app.buttons["scanShutter"].waitForExistence(timeout: 5))
        app.buttons["scanCancel"].tap()
        XCTAssertTrue(scan.waitForExistence(timeout: 5))
        XCTAssertEqual(any("routineMachineCount").label, "2 saved machines")
        // Back to Goals keeps the goal; Next returns.
        app.buttons["routineBack"].tap()
        XCTAssertTrue(routineGoals.waitForExistence(timeout: 5))
        XCTAssertEqual(routineGoals.value as? String, "Build strength with my machines")
        toEquipment()
        let generate = app.buttons["generateAIRoutine"]; XCTAssertTrue(generate.waitForExistence(timeout: 5))
        XCTAssertTrue(generate.isEnabled); generate.tap()
        XCTAssertTrue(any("routineDay.2").waitForExistence(timeout: 10))
        let firstDay = any("routineDay.0"); reach(firstDay)
        firstDay.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: min(0.5, 40 / max(1, firstDay.frame.height)))).tap()
        XCTAssertTrue(app.staticTexts["Seated Chest Press"].firstMatch.waitForExistence(timeout: 5))
        app.buttons["routineBack"].tap()
        discardWeekAndClose()
        XCTAssertTrue(app.navigationBars["Train"].waitForExistence(timeout: 5))
        for _ in 0..<6 { app.swipeDown() }
        XCTAssertTrue(app.buttons["gymPicker"].label.contains("Routine Gym"))
        app.openTrain("Gyms")
        let gymRow = any("gymRow.Routine Gym"); XCTAssertTrue(gymRow.waitForExistence(timeout: 5)); gymRow.tap()
        XCTAssertEqual(app.staticTexts.matching(identifier: "Chest press").count, 2,
                       "Explicitly added machines survive cancelling the unsaved routine")
    }

    func testRoutineGymPickerRemembersExistingGymAndNoGym() {
        launch(); app.openTrain("Gyms")
        for name in ["First Gym", "Second Gym"] {
            app.buttons["addGym"].tap()
            let field = app.textFields["gymName"]; XCTAssertTrue(field.waitForExistence(timeout: 5))
            field.tap(); field.typeText(name); app.buttons["saveGym"].tap()
        }
        app.openTrain()
        let ask = app.buttons["askAIRoutine"]; reach(ask); ask.tap()
        typeGoals("Pick a gym"); toEquipment()
        chooseGym("Second Gym")
        let scan = app.buttons["routineScanMachine"]; XCTAssertTrue(scan.waitForExistence(timeout: 5))
        XCTAssertEqual(any("routineMachineCount").label, "0 saved machines")
        app.buttons["routineCancel"].tap()
        XCTAssertTrue(app.navigationBars["Train"].waitForExistence(timeout: 5))
        for _ in 0..<4 { app.swipeDown() }
        XCTAssertTrue(app.buttons["gymPicker"].label.contains("Second Gym"))
        reach(ask); ask.tap(); typeGoals("Pick a gym"); toEquipment(); chooseGym("No gym")
        XCTAssertFalse(scan.exists)
        XCTAssertTrue(app.staticTexts["Choose or add a gym to save scanned machines."].exists)
        app.buttons["routineCancel"].tap()
        XCTAssertTrue(app.navigationBars["Train"].waitForExistence(timeout: 5))
        for _ in 0..<4 { app.swipeDown() }
        XCTAssertTrue(app.buttons["gymPicker"].label.contains("No gym"))
    }

    /// D105: the routine's Scan Machine opens the camera at once (no permission page); `-uiTestTerraNeedsConsent` keeps
    /// the routine's own consent switch off, as a first-time user has it.
    func testRoutineScannerOpensTheCameraAndFailureKeepsPreferences() {
        launch(["-uiTestTerraNeedsConsent", "-uiTestTerraOffline"])
        app.openTrain()
        let ask = app.buttons["askAIRoutine"]; reach(ask); ask.tap()
        typeGoals("Keep these preferences"); toEquipment()
        choose("routineEquipment.dumbbells"); choose("routineCardio.outdoorWalk")
        for _ in 0..<5 { app.swipeDown() }
        addGymFromRoutine("Consent Gym")
        let scan = app.buttons["routineScanMachine"]; XCTAssertTrue(scan.waitForExistence(timeout: 5)); reach(scan); scan.tap()
        let shutter = app.buttons["scanShutter"]; XCTAssertTrue(shutter.waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["allowAIPhotos"].exists, "no permission page (D105)")
        app.buttons["scanCancel"].tap()
        XCTAssertTrue(scan.waitForExistence(timeout: 5)); XCTAssertEqual(any("routineMachineCount").label, "0 saved machines")
        scan.tap(); XCTAssertTrue(shutter.waitForExistence(timeout: 5)); shutter.tap()
        XCTAssertTrue(any("scanAIError").waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["scanUseCandidate"].exists)
        app.buttons["scanCancel"].tap()
        XCTAssertTrue(scan.waitForExistence(timeout: 5)); XCTAssertEqual(any("routineMachineCount").label, "0 saved machines")
        let dumbbells = app.buttons["routineEquipment.dumbbells"].firstMatch; reach(dumbbells); XCTAssertTrue(dumbbells.isSelected)
        let cardio = app.buttons["routineCardio.outdoorWalk"].firstMatch; reach(cardio); XCTAssertTrue(cardio.isSelected)
        let consent = app.switches["allowAIRoutine"].firstMatch; reach(consent); XCTAssertEqual(consent.value as? String, "0")
        // Off without consent: still actionable (it points at the switch), its value says so (ticket 10).
        XCTAssertEqual(app.buttons["generateAIRoutine"].value as? String, "Unavailable")
        app.buttons["routineBack"].tap()
        XCTAssertTrue(routineGoals.waitForExistence(timeout: 5))
        XCTAssertEqual(routineGoals.value as? String, "Keep these preferences")
    }

    func testWeeklyRoutineDefault() { routine(large: false) }
    func testWeeklyRoutineAccessibility() { routine(large: true) }
    func testEditingGeneratedWeekKeepsRowsAndSavesOnlyOnce() { routine(large: false, edit: true) }
    private func routine(large: Bool, edit: Bool = false) {
        launch(large: large); app.openTrain()
        let ask = app.buttons["askAIRoutine"]; reach(ask); shot("ai-start-\(large ? "axl" : "default")"); ask.tap()
        typeGoals("Build strength and endurance")
        shot("ai-routine-goals-\(large ? "axl" : "default")")
        toEquipment()
        choose("routineEquipment.dumbbells")
        shot("ai-routine-inputs-\(large ? "axl" : "default")")
        choose("routineCardio.outdoorWalk")
        shot("ai-routine-cardio-\(large ? "axl" : "default")")
        let generate = app.buttons["generateAIRoutine"]; XCTAssertTrue(generate.isEnabled); generate.tap()
        let day = any("routineDay.0"); XCTAssertTrue(day.waitForExistence(timeout: 10))
        shot("ai-week-preview-\(large ? "axl" : "default")")
        reach(day)
        // Near its top: at AX sizes a card's centre can sit under the pinned Save button.
        day.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: min(0.5, 40 / max(1, day.frame.height)))).tap()
        shot("ai-day-edit-\(large ? "axl" : "default")")
        reach(any("routineAddCardio")); shot("ai-day-cardio-\(large ? "axl" : "default")")
        if edit {
            // Add from the picker, remove it again (the undo bar shows), add another, then reorder.
            let add = any("routineAddExercise"); reach(add); add.tap()
            let pick = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'routinePick.'")).firstMatch
            XCTAssertTrue(pick.waitForExistence(timeout: 5)); pick.tap()
            let remove = app.buttons["routineRemoveItem"]; XCTAssertTrue(remove.waitForExistence(timeout: 5)); reach(remove); remove.tap()
            XCTAssertTrue(app.buttons["routineUndo"].waitForExistence(timeout: 3))
            reach(add); add.tap()
            XCTAssertTrue(pick.waitForExistence(timeout: 5)); pick.tap()
            let first = any("routineItem.0"), second = any("routineItem.1")
            XCTAssertTrue(second.waitForExistence(timeout: 5))
            for _ in 0..<3 { app.swipeDown() }
            let before = second.label
            XCTAssertFalse(before.isEmpty); XCTAssertNotEqual(before, first.label)
            // A long press lifts the row; a slow drag onto the first row's top places it there.
            second.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.3))
                .press(forDuration: 1.2, thenDragTo: first.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.1)),
                       withVelocity: .slow, thenHoldForDuration: 0.6)
            let moved = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label == %@", before), object: first)
            XCTAssertEqual(XCTWaiter.wait(for: [moved], timeout: 5), .completed, "the dragged exercise leads the session")
        }
        app.buttons["routineBack"].tap()
        let saveWeek = app.buttons["saveAIRoutine"]; XCTAssertTrue(saveWeek.waitForExistence(timeout: 5))
        if edit { saveWeek.doubleTap() } else { saveWeek.tap() }
        let done = app.buttons["routineSavedDone"]; XCTAssertTrue(done.waitForExistence(timeout: 10)); done.tap()
        let tile = app.buttons["templateTile.Day 1 — Fitness"]; XCTAssertTrue(tile.waitForExistence(timeout: 10))
        XCTAssertEqual(app.buttons.matching(identifier: "templateTile.Day 1 — Fitness").count, 1)
        reach(tile); tile.tap()
        shot("ai-template-detail-\(large ? "axl" : "default")")
        app.buttons["editTemplate"].tap()
        let save = app.navigationBars.buttons["Save"]; XCTAssertTrue(save.waitForExistence(timeout: 5))
        shot("ai-template-editor-\(large ? "axl" : "default")")
        // The editor sheet's last row: no tab bar under a sheet, so it only has to be on screen (with an
        // edited, longer week it sits at the sheet's foot, below `reach`'s tab-bar margin).
        let addTarget = app.buttons["Add Cardio Target"]
        for _ in 0..<5 { guard !addTarget.isHittable else { break }; app.swipeUp() }
        XCTAssertTrue(addTarget.isHittable); shot("ai-template-cardio-editor-\(large ? "axl" : "default")")
        save.tap()
        app.buttons["startTemplate"].tap()
        let start = app.buttons["startPlannedCardio"]; XCTAssertTrue(start.waitForExistence(timeout: 10)); reach(start)
        shot("ai-planned-cardio-\(large ? "axl" : "default")")
        XCTAssertFalse(any("cardioTimer").exists)
        start.tap()
        XCTAssertTrue(any("cardioTimer").waitForExistence(timeout: 10))
    }
    func testExistingTemplateDefaultRestDefault() { defaultRestCapture(large: false) }
    func testExistingTemplateDefaultRestAccessibility() { defaultRestCapture(large: true) }
    private func defaultRestCapture(large: Bool) {
        launch(["-uiTestTemplate"], large: large); app.openTrain()
        let tile = app.buttons["templateTile.Whole Body"]; reach(tile); tile.tap()
        app.buttons["editTemplate"].tap()
        // The template follows the exercise's own rest: its rest chip reads "Default, m:ss".
        let rest = app.buttons["templateRest"].firstMatch; reach(rest)
        XCTAssertTrue(((rest.value as? String) ?? "").hasPrefix("Default"), "rest follows the default")
        shot("ai-template-default-rest-\(large ? "axl" : "default")")
        app.navigationBars.buttons["Cancel"].firstMatch.tap()
        app.buttons["startTemplate"].tap()
        XCTAssertTrue(app.staticTexts["Bench Press"].firstMatch.waitForExistence(timeout: 10))
        XCTAssertFalse(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Target:")).firstMatch.exists)
        shot("ai-existing-log-\(large ? "axl" : "default")")
    }

    /// D96: the scan's Model is prefilled from the catalog match and stays the user's to edit — the edited text is the
    /// machine's name, not the catalog's.
    func testEditedProposalLabelSurvivesCatalogSelection() {
        launch(["-uiTestTerraSpecific"]); scanner(); app.buttons["scanShutter"].tap()
        let model = any("scannedModel")
        XCTAssertTrue(model.waitForExistence(timeout: 10))
        XCTAssertEqual(model.value as? String, "Life Fitness Insignia Series Chest Press")
        retypeScanned("Press by window", into: "scannedModel")
        let use = app.buttons["scanUseCandidate"]; pinned(use); use.tap()
        XCTAssertTrue(app.buttons["saveMachine"].waitForNonExistence(timeout: 5), "New Machine closed")
        XCTAssertTrue(app.staticTexts["Press by window"].waitForExistence(timeout: 5))
    }

    func testSpecificIdentityDefault() { identityCapture("Specific", large: false) }
    func testSpecificIdentityAccessibility() { identityCapture("Specific", large: true) }
    func testNewModelIdentityDefault() { identityCapture("NewModel", large: false) }
    func testNewModelIdentityAccessibility() { identityCapture("NewModel", large: true) }
    func testAmbiguousIdentityDefault() { identityCapture("Ambiguous", large: false) }
    func testAmbiguousIdentityAccessibility() { identityCapture("Ambiguous", large: true) }
    func testUncertainIdentityDefault() { identityCapture("Uncertain", large: false) }
    func testUncertainIdentityAccessibility() { identityCapture("Uncertain", large: true) }
    private func identityCapture(_ kind: String, large: Bool) {
        launch(["-uiTestTerra" + kind], large: large); scanner(); app.buttons["scanShutter"].tap()
        let field = any("scannedModel"); XCTAssertTrue(field.waitForExistence(timeout: 10))
        let use = app.buttons["scanUseCandidate"]
        shot("ai-identity-\(kind.lowercased())-\(large ? "axl" : "default")")
        pinned(use)
        shot("ai-identity-action-\(kind.lowercased())-\(large ? "axl" : "default")")
        if kind == "Uncertain" {
            XCTAssertFalse(use.isEnabled)
            XCTAssertTrue(any("scanResultHero").label.contains("Not identified"), any("scanResultHero").label)
        } else {
            // D96: the Model as read (maker + model) is the machine's name.
            let savedName = field.value as? String ?? ""
            XCTAssertEqual(savedName, kind == "NewModel" ? "Fixture Brand Printed Test Press" : "Life Fitness Insignia Series Chest Press")
            XCTAssertEqual(any("scannedExercise.0").value as? String, "Seated Chest Press")
            use.tap()
            XCTAssertTrue(app.buttons["saveMachine"].waitForNonExistence(timeout: 5), "New Machine closed")
            let row = any("machineRow.\(savedName)")
            XCTAssertTrue(row.waitForExistence(timeout: 5))
            // The gym page's row: a machine on a catalog model whose name it carries has no subtitle; one with no
            // catalog model (a model the catalog lacks, or two that match, D56) names its exercise instead.
            if kind == "Specific" { XCTAssertFalse(row.staticTexts["Seated Chest Press"].exists, "linked to the catalog model") }
            else { XCTAssertTrue(row.staticTexts["Seated Chest Press"].exists, "no catalog model: the row names its exercise") }
        }
    }

    func testScanOpensTheCameraWithNoPermissionPageDefault() { noPermissionPage(large: false) }
    func testScanOpensTheCameraWithNoPermissionPageAccessibility() { noPermissionPage(large: true) }
    /// D105: a first-time scan (New Machine's) goes straight to the camera. `-uiTestTerraNeedsConsent` turns off the
    /// fixture's consent bypass, and the two old keys read false (the argument domain), as on a fresh install — the
    /// state in which the removed page used to show.
    private func noPermissionPage(large: Bool) {
        launch(["-uiTestTerraNeedsConsent", "-openai.photoConsent.v1", "NO", "-openai.machineListConsent.v1", "NO"],
               large: large)
        scanner()
        XCTAssertTrue(app.buttons["scanShutter"].waitForExistence(timeout: 5), "the camera first")
        XCTAssertFalse(app.buttons["allowAIPhotos"].exists, "no permission page")
        XCTAssertFalse(app.staticTexts["Send equipment photos to OpenAI?"].exists)
        shot("ai-scan-camera-\(large ? "axl" : "default")")
    }

    func testSignedOutRoutineOffersSignIn() { signedOutRoutine(large: false) }
    func testSignedOutRoutineAccessibility() { signedOutRoutine(large: true) }
    /// Public beta ticket 06: no key anywhere. Signed out, Equipment offers Sign In instead of Generate (the sign-in
    /// sheet); N14: no Ask AI row.
    private func signedOutRoutine(large: Bool) {
        app.launchArguments = ["-uiTestReset"] + (large ? ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"] : [])
        app.launch(); app.openTrain()
        reach(app.buttons["askAIRoutine"]); app.buttons["askAIRoutine"].tap()
        typeGoals("Build strength"); toEquipment()
        let signIn = app.buttons["routineSignIn"]; XCTAssertTrue(signIn.waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["generateAIRoutine"].exists)
        signIn.tap()
        XCTAssertTrue(any("signInWithApple").waitForExistence(timeout: 5))
        app.buttons["signInClose"].tap()
        XCTAssertTrue(any("signInWithApple").waitForNonExistence(timeout: 5))
        // N14 (D85): no Ask AI row (and no sheet) — Sign In above is the way in.
        XCTAssertFalse(any("routineAskAIRow").exists)
        XCTAssertFalse(app.secureTextFields.firstMatch.exists, "no key field")
    }
}
