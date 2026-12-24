import XCTest

// Machine updates 06 (D104): Scan Machine finds a machine the gym already has. Every answer here is the fixture's raw
// JSON (`ScanMatchFixture`) going through the app's own decode, checks and decision — the fixture never decides. The
// design sample's Iron Temple has "Chest Press 2" (Life Fitness Insignia Series Chest Press) and "Incline Press"
// (Hammer Strength); with `-uiTestDesignGyms` six more Life Fitness Insignia machines share its maker and series, so the
// same scan is no longer sure. Gym logging 01 (D106) turned recognition on, and New Machine's scan in a workout has it too.
final class MachineRecognitionUITests: XCTestCase {
    private var app: XCUIApplication!
    private var tag = ""

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    private func launch(_ extra: [String], appearance: String = "light", large: Bool = false) {
        tag = "\(appearance)-\(large ? "axl" : "default")"
        app.launchArguments = ["-uiTestReset", "-uiTestDesignSample", "-uiTestTerra", "-appearance", appearance]
            + extra
            + (large ? ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"] : [])
        app.launch()
    }

    private func shoot(_ name: String) {
        Thread.sleep(forTimeInterval: 0.8)
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "gym01-\(name)-\(tag)"
        shot.lifetime = .keepAlways
        add(shot)
    }

    private func any(_ id: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: id).firstMatch
    }

    private func reach(_ element: XCUIElement, limit: Int = 12) {
        for _ in 0..<limit where !(element.exists && element.isHittable) { app.swipeUp() }
    }

    private var scanButton: XCUIElement { app.buttons["scanMachineInWorkout"] }

    /// The running workout's Scan Machine, then the shutter.
    private func scanInWorkout() {
        XCTAssertTrue(scanButton.waitForExistence(timeout: 15), "Scan Machine beside Add Exercise")
        reach(scanButton)
        scanButton.tap()
        let shutter = app.buttons["scanShutter"]
        XCTAssertTrue(shutter.waitForExistence(timeout: 10))
        shutter.tap()
    }

    private func cardCount(_ exercise: String) -> Int {
        app.descendants(matching: .any).matching(identifier: "entryTitle.\(exercise)").count
    }

    // MARK: In a workout

    /// Sure: logged at once, the sheet gone, the card saying so; Not this one takes it back out and offers the rest.
    func testASureScanLogsItAndNotThisOneTakesItBack() {
        launch(["-uiTestDesignLiveEmpty", "-uiTestTerraMatch", "Chest Press 2"])
        scanInWorkout()
        let card = any("entryTitle.Seated Chest Press")
        XCTAssertTrue(card.waitForExistence(timeout: 10), "logged straight away")
        XCTAssertFalse(app.buttons["scanShutter"].exists, "the scan's sheet closed")
        let notThisOne = app.buttons["scanNotThisOne"]
        XCTAssertTrue(notThisOne.waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Scanned · Chest Press 2"].exists || any("Scanned · Chest Press 2").exists,
                      "the card names the machine")
        notThisOne.tap()
        XCTAssertTrue(any("scanChoicesHeader").waitForExistence(timeout: 5), "the choices, without asking again")
        XCTAssertFalse(any("scanChoice.Chest Press 2").exists, "not the one just refused")
        XCTAssertEqual(cardCount("Seated Chest Press"), 0, "the entry is out")
        // It's new: the result page, filled from the same answer.
        app.buttons["scanItsNew"].tap()
        XCTAssertTrue(app.buttons["scanUseCandidate"].waitForExistence(timeout: 5))
    }

    /// The card's line goes once a set is logged on it (D19: the equipment is frozen), so Not this one cannot move sets.
    func testTheLineGoesOnceASetIsLogged() {
        launch(["-uiTestDesignLiveEmpty", "-uiTestTerraMatch", "Chest Press 2"])
        scanInWorkout()
        XCTAssertTrue(app.buttons["scanNotThisOne"].waitForExistence(timeout: 10))
        let done = app.buttons["setRow.complete"].firstMatch
        XCTAssertTrue(done.waitForExistence(timeout: 5))
        reach(done)
        if !done.isEnabled {
            // No last time to fill it in: type a set.
            let weight = app.textFields["setRow.weight"].firstMatch
            weight.tap(); weight.typeText("50")
            let reps = app.textFields["setRow.reps"].firstMatch
            reps.tap(); reps.typeText("10")
            if app.buttons["keyboardDone"].exists { app.buttons["keyboardDone"].tap() }
        }
        done.tap()
        let gone = NSPredicate(format: "exists == false")
        expectation(for: gone, evaluatedWith: app.buttons["scanNotThisOne"])
        waitForExpectations(timeout: 5)
    }

    /// The AI is certain, the app is not (six Life Fitness Insignia machines fit what was read): the choices.
    /// Picking one logs it — with no "Scanned" line, since the user chose.
    func testWhenTheAppDisagreesItOffersChoices() {
        launch(["-uiTestDesignGyms", "-uiTestDesignLiveEmpty", "-uiTestTerraMatch", "Chest Press 2"])
        scanInWorkout()
        XCTAssertTrue(any("scanChoicesHeader").waitForExistence(timeout: 10), "not sure")
        let choice = any("scanChoice.Chest Press 2")
        XCTAssertTrue(choice.exists, "the AI's pick is first among the choices")
        XCTAssertTrue(app.buttons["scanAllMachines"].exists)
        choice.tap()
        XCTAssertTrue(any("entryTitle.Seated Chest Press").waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["scanNotThisOne"].exists, "picked, not logged by itself")
    }

    /// A library photo never logs itself, however sure the answer.
    func testALibraryPhotoOffersChoices() {
        launch(["-uiTestDesignLiveEmpty", "-uiTestTerraMatch", "Chest Press 2", "-uiTestTerraLibraryPhoto"])
        XCTAssertTrue(scanButton.waitForExistence(timeout: 15))
        reach(scanButton)
        scanButton.tap()
        let library = app.buttons["scanChoosePhoto"]
        XCTAssertTrue(library.waitForExistence(timeout: 10))
        library.tap()
        XCTAssertTrue(any("scanChoicesHeader").waitForExistence(timeout: 15))
        XCTAssertEqual(cardCount("Seated Chest Press"), 0)
    }

    /// The phone read nothing on the machine: whatever the AI says, a choice.
    func testNothingReadIsNeverSure() {
        launch(["-uiTestDesignLiveEmpty", "-uiTestTerraMatch", "Chest Press 2", "-uiTestTerraReadNothing"])
        scanInWorkout()
        XCTAssertTrue(any("scanChoicesHeader").waitForExistence(timeout: 10))
        XCTAssertEqual(cardCount("Seated Chest Press"), 0)
    }

    /// The server as deployed (no match fields): today's result page; Add and Log saves the machine and logs it in
    /// this workout (codex-review-06b #1: it must not say the workout changed).
    func testTheServerAsDeployedGivesTheNewMachinePageAndAddAndLogLogsIt() {
        launch(["-uiTestDesignLiveEmpty", "-uiTestTerraNoMatchFields"])
        scanInWorkout()
        let use = app.buttons["scanUseCandidate"]
        XCTAssertTrue(use.waitForExistence(timeout: 10))
        XCTAssertEqual(use.label, "Add and Log")
        XCTAssertFalse(any("scanChoicesHeader").exists)
        let model = any("scannedModel")
        for _ in 0..<8 where !(model.exists && model.isHittable && model.frame.maxY < use.frame.minY - 12) { app.swipeUp() }
        model.tap()
        model.typeText("Fresh Press")
        app.buttons["dismissEquipmentKeyboard"].tap()
        use.tap()
        XCTAssertTrue(any("entryTitle.Seated Chest Press").waitForExistence(timeout: 10), "logged on the new machine")
        XCTAssertFalse(use.exists, "the sheet closed — no \"workout changed\"")
        XCTAssertTrue(app.staticTexts["Fresh Press"].exists || any("Fresh Press").exists)
    }

    /// A machine already on a card: its card, not a second one — and the folded card opens.
    func testAMachineAlreadyOnACardIsNotLoggedTwice() {
        launch(["-uiTestDesignLive", "-uiTestTerraMatch", "Chest Press 2"])
        let folded = any("entryFolded.Seated Chest Press")
        XCTAssertTrue(any("entryTitle.Seated Chest Press").waitForExistence(timeout: 15))
        app.buttons.matching(identifier: "entryFold").firstMatch.tap()
        XCTAssertTrue(folded.waitForExistence(timeout: 5), "folded first")
        scanInWorkout()
        XCTAssertTrue(app.buttons["scanShutter"].waitForNonExistence(timeout: 10), "back on the workout")
        for _ in 0..<12 where !any("entryTitle.Seated Chest Press").exists { app.swipeDown() }
        XCTAssertTrue(any("entryTitle.Seated Chest Press").waitForExistence(timeout: 5))
        XCTAssertFalse(folded.exists, "its card is open")
        XCTAssertTrue(app.buttons["setRow.complete"].firstMatch.exists, "with its sets")
        XCTAssertEqual(cardCount("Seated Chest Press"), 1)
    }

    /// Gym logging 01 (codex-review-01 #5): at the smallest text size, while resting (the outlined row), the camera is
    /// still a 44 pt target, level with Add Exercise.
    func testTheCameraIsNeverUnder44PointsWhileResting() {
        launch(["-uiTestDesignLive", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryXS"])
        XCTAssertTrue(any("entryTitle.Seated Chest Press").waitForExistence(timeout: 15))
        reach(scanButton)
        let camera = scanButton.frame, add = app.buttons["addExercise"].frame
        XCTAssertGreaterThanOrEqual(camera.width, 43.9)
        XCTAssertGreaterThanOrEqual(camera.height, 43.9)
        XCTAssertLessThan(camera.height, 50, "the resting row, not the filled one")
        XCTAssertEqual(camera.midY, add.midY, accuracy: 1)
        XCTAssertEqual(camera.height, add.height, accuracy: 1)
    }

    /// Offline: the machine list, with the line saying why.
    func testOfflineShowsTheMachineListWithWhy() {
        launch(["-uiTestDesignLiveEmpty", "-uiTestTerraMatch", "Chest Press 2", "-uiTestTerraOffline"])
        scanInWorkout()
        let line = any("machinesNotice")
        XCTAssertTrue(line.waitForExistence(timeout: 10))
        XCTAssertTrue(line.label.contains("Couldn’t reach the server"), line.label)
        XCTAssertTrue(app.buttons["machineOption.Chest Press 2"].exists, "the list to pick from")
    }

    /// Add Exercise → Machines has its own Scan Machine; a sure scan there logs and closes both sheets.
    func testTheMachinesTabScanLogsAndCloses() {
        launch(["-uiTestDesignLiveEmpty", "-uiTestTerraMatch", "Chest Press 2"])
        let addExercise = app.buttons["addExercise"]
        XCTAssertTrue(addExercise.waitForExistence(timeout: 15))
        reach(addExercise)
        addExercise.tap()
        let scan = app.buttons["scanMachineHere"]
        XCTAssertTrue(scan.waitForExistence(timeout: 5))
        XCTAssertLessThan(scan.frame.minY, app.buttons["addMachineHere"].frame.maxY, "beside Add Machine…")
        scan.tap()
        let shutter = app.buttons["scanShutter"]
        XCTAssertTrue(shutter.waitForExistence(timeout: 10))
        shutter.tap()
        XCTAssertTrue(any("entryTitle.Seated Chest Press").waitForExistence(timeout: 10))
        expectation(for: NSPredicate(format: "exists == false"), evaluatedWith: app.buttons["scanMachineHere"])
        waitForExpectations(timeout: 8)  // Add Exercise closed too
        XCTAssertTrue(app.buttons["scanNotThisOne"].exists)
    }

    // MARK: New Machine's scan in a workout (gym logging 01, D106)

    private func openNewMachine(file: StaticString = #filePath, line: UInt = #line) {
        let addExercise = app.buttons["addExercise"]
        XCTAssertTrue(addExercise.waitForExistence(timeout: 15), file: file, line: line)
        reach(addExercise)
        addExercise.tap()
        let addMachine = app.buttons["addMachineHere"]
        XCTAssertTrue(addMachine.waitForExistence(timeout: 5), file: file, line: line)
        addMachine.tap()
        XCTAssertTrue(app.buttons["scanMachineLabel"].waitForExistence(timeout: 5), "New Machine", file: file, line: line)
    }

    /// Add Exercise → Add Machine… → Scan Machine, then the shutter.
    private func scanInNewMachine(typedModel: String? = nil) {
        openNewMachine()
        if let typedModel {
            type(typedModel, into: "machineModel", done: "dismissMachineKeyboard")
            for _ in 0..<4 { guard !app.buttons["scanMachineLabel"].isHittable else { break }; app.swipeDown() }
        }
        app.buttons["scanMachineLabel"].tap()
        let shutter = app.buttons["scanShutter"]
        XCTAssertTrue(shutter.waitForExistence(timeout: 10))
        shutter.tap()
    }

    private func type(_ text: String, into id: String, done: String) {
        let field = any(id)
        for _ in 0..<8 { guard !(field.exists && field.isHittable) else { break }; app.swipeUp() }
        field.tap()
        field.typeText(text)
        app.buttons[done].tap()
    }

    /// Every sheet the scan was in has closed: the workout itself is on screen.
    private func assertBackOnTheWorkout(file: StaticString = #filePath, line: UInt = #line) {
        for id in ["scanShutter", "scanMachineLabel", "scanMachineHere", "scanUseCandidate"] {
            XCTAssertTrue(app.buttons[id].waitForNonExistence(timeout: 8), "\(id) is gone", file: file, line: line)
        }
        XCTAssertTrue(app.buttons["discardWorkout"].isHittable, "the workout is in front", file: file, line: line)
    }

    private func deleteCard(_ exercise: String) {
        app.buttons["Exercise options"].firstMatch.tap()
        app.buttons["Delete Exercise"].tap()
        XCTAssertTrue(any("entryTitle.\(exercise)").waitForNonExistence(timeout: 5))
    }

    /// The user's own path (2026-12-23): a machine added by scanning it, scanned again — from Scan Machine and from Add
    /// Machine… → Scan Machine. While it is on a card that card is the answer, never the new-machine page or a second
    /// card; once the card is gone, each way logs it.
    func testAMachineAddedByScanningIsRecognisedFromBothPlaces() {
        launch(["-uiTestDesignLiveEmpty", "-uiTestTerraMatch", "Panatta"])
        scanInNewMachine()
        XCTAssertTrue(app.buttons["scanUseCandidate"].waitForExistence(timeout: 10), "the first time it is new")
        type("Panatta", into: "scannedModel", done: "dismissEquipmentKeyboard")
        app.buttons["scanUseCandidate"].tap()
        XCTAssertTrue(any("entryTitle.Seated Chest Press").waitForExistence(timeout: 10))
        assertBackOnTheWorkout()
        XCTAssertEqual(cardCount("Seated Chest Press"), 1)
        XCTAssertFalse(app.buttons["scanNotThisOne"].exists, "added, not recognised")

        scanInNewMachine()
        assertBackOnTheWorkout()
        XCTAssertEqual(cardCount("Seated Chest Press"), 1, "its card, not a second one")
        scanInWorkout()
        assertBackOnTheWorkout()
        XCTAssertEqual(cardCount("Seated Chest Press"), 1)

        for scan in [{ self.scanInNewMachine() }, { self.scanInWorkout() }] {
            deleteCard("Seated Chest Press")
            scan()
            XCTAssertTrue(any("entryTitle.Seated Chest Press").waitForExistence(timeout: 10), "logged")
            assertBackOnTheWorkout()
            XCTAssertEqual(cardCount("Seated Chest Press"), 1)
            XCTAssertTrue(app.buttons["scanNotThisOne"].waitForExistence(timeout: 5), "logged by itself")
            XCTAssertTrue(any("Scanned · Panatta").exists || app.staticTexts["Scanned · Panatta"].exists)
        }
    }

    /// A station from New Machine's scan: its exercises, then logged and everything closes.
    func testAStationFromNewMachinesScanAsksWhichExercise() {
        launch(["-uiTestDesignLiveEmpty", "-uiTestDesignManyMachines", "-uiTestTerraMatch", "Dual Pulley"])
        scanInNewMachine()
        let pick = any("exerciseOption.Cable Crossover")
        XCTAssertTrue(pick.waitForExistence(timeout: 10), "the station's exercises")
        XCTAssertTrue(app.buttons["scanNotThisOne"].exists)
        pick.tap()
        XCTAssertTrue(any("entryTitle.Cable Crossover").waitForExistence(timeout: 10))
        assertBackOnTheWorkout()
        XCTAssertTrue(any("Scanned · Dual Pulley").exists || app.staticTexts["Scanned · Dual Pulley"].exists)
    }

    /// Not sure from New Machine's scan: the choices; All machines goes back to the gym's list, a pick logs.
    func testNotSureFromNewMachinesScanOffersChoices() {
        launch(["-uiTestDesignGyms", "-uiTestDesignLiveEmpty", "-uiTestTerraMatch", "Chest Press 2"])
        scanInNewMachine()
        XCTAssertTrue(any("scanChoicesHeader").waitForExistence(timeout: 10), "not sure")
        app.buttons["scanAllMachines"].tap()
        XCTAssertTrue(app.buttons["scanMachineLabel"].waitForNonExistence(timeout: 8), "New Machine closed too")
        XCTAssertTrue(app.buttons["machineOption.Chest Press 2"].waitForExistence(timeout: 5), "the gym's list")
        app.buttons["addMachineHere"].tap()
        app.buttons["scanMachineLabel"].tap()
        XCTAssertTrue(app.buttons["scanShutter"].waitForExistence(timeout: 10))
        app.buttons["scanShutter"].tap()
        XCTAssertTrue(any("scanChoice.Chest Press 2").waitForExistence(timeout: 10))
        any("scanChoice.Chest Press 2").tap()
        XCTAssertTrue(any("entryTitle.Seated Chest Press").waitForExistence(timeout: 10))
        assertBackOnTheWorkout()
        XCTAssertFalse(app.buttons["scanNotThisOne"].exists, "picked, not logged by itself")
    }

    /// New: the page as before with what was typed, saved once and logged once.
    func testANewMachineFromNewMachinesScanKeepsWhatWasTyped() {
        launch(["-uiTestDesignLiveEmpty", "-uiTestTerraMatchNone"])
        scanInNewMachine(typedModel: "Fresh Press")
        let use = app.buttons["scanUseCandidate"]
        XCTAssertTrue(use.waitForExistence(timeout: 10))
        XCTAssertEqual(any("scannedModel").value as? String, "Fresh Press")
        XCTAssertEqual(use.label, "Add and Log")
        use.tap()
        XCTAssertTrue(any("entryTitle.Seated Chest Press").waitForExistence(timeout: 10))
        assertBackOnTheWorkout()
        XCTAssertEqual(cardCount("Seated Chest Press"), 1, "logged once")
    }

    /// A wrong match after typing: Not this one, then It's new, still has what New Machine had.
    func testNotThisOneAfterNewMachinesScanKeepsWhatWasTyped() {
        launch(["-uiTestDesignLiveEmpty", "-uiTestTerraMatch", "Chest Press 2"])
        scanInNewMachine(typedModel: "Fresh Press")
        let notThisOne = app.buttons["scanNotThisOne"]
        XCTAssertTrue(notThisOne.waitForExistence(timeout: 10))
        assertBackOnTheWorkout()
        notThisOne.tap()
        XCTAssertTrue(app.buttons["scanItsNew"].waitForExistence(timeout: 5))
        app.buttons["scanItsNew"].tap()
        XCTAssertTrue(app.buttons["scanUseCandidate"].waitForExistence(timeout: 5))
        XCTAssertEqual(any("scannedModel").value as? String, "Fresh Press")
    }

    /// Typed answers the scan disagrees with (codex-review-01 #3): Model, exercise, category and unit all stay the user's, on
    /// the new-machine page and after Not this one, and the typed exercise is the one logged.
    func testTypedAnswersWinOverTheScans() {
        for match in [["-uiTestTerraMatchNone"], ["-uiTestTerraMatch", "Chest Press 2"]] {
            launch(["-uiTestDesignLiveEmpty", "-uiTestTerraMaker", "Life Fitness"] + match)
            openNewMachine()
            type("Leg Press", into: "machineExercise.0", done: "dismissMachineKeyboard")
            type("Fresh Press", into: "machineModel", done: "dismissMachineKeyboard")
            let plates = app.buttons["machineCategory.plateLoaded"]
            for _ in 0..<6 { guard !plates.isHittable else { break }; app.swipeUp() }
            plates.tap()
            let unit = any("machineUnitPicker")
            for _ in 0..<6 { guard !unit.isHittable else { break }; app.swipeUp() }
            unit.tap()
            let kg = app.buttons["kg"].firstMatch  // the gym's own unit is lb
            XCTAssertTrue(kg.waitForExistence(timeout: 5))
            kg.tap()
            for _ in 0..<6 { guard !app.buttons["scanMachineLabel"].isHittable else { break }; app.swipeDown() }
            app.buttons["scanMachineLabel"].tap()
            XCTAssertTrue(app.buttons["scanShutter"].waitForExistence(timeout: 10))
            app.buttons["scanShutter"].tap()
            if match.count == 2 {
                XCTAssertTrue(app.buttons["scanNotThisOne"].waitForExistence(timeout: 10), "a wrong match, logged")
                assertBackOnTheWorkout()
                app.buttons["scanNotThisOne"].tap()
                XCTAssertTrue(app.buttons["scanItsNew"].waitForExistence(timeout: 5))
                app.buttons["scanItsNew"].tap()
            }
            let use = app.buttons["scanUseCandidate"]
            XCTAssertTrue(use.waitForExistence(timeout: 10))
            XCTAssertEqual(any("scannedModel").value as? String, "Fresh Press")
            XCTAssertEqual(any("scannedExercise.0").value as? String, "Leg Press")
            XCTAssertFalse(any("scannedExercise.1").exists, "only the typed exercise")
            XCTAssertTrue(app.buttons["scannedCategory.plateLoaded"].isSelected, "Plates, as picked")
            use.tap()
            XCTAssertTrue(any("entryTitle.Leg Press").waitForExistence(timeout: 10), "the typed exercise is logged")
            assertBackOnTheWorkout()
            XCTAssertEqual(cardCount("Seated Chest Press"), 0)
            XCTAssertEqual(app.staticTexts["setRow.unit"].firstMatch.label, "kg", "New Machine's unit")
        }
    }

    /// All machines after a search that found nothing: the gym's whole list, not the empty search (codex-review-01 #4).
    func testAllMachinesClearsTheSearch() {
        launch(["-uiTestDesignGyms", "-uiTestDesignLiveEmpty", "-uiTestTerraMatch", "Chest Press 2"])
        for button in ["addMachineHere", "scanMachineHere"] {
            let addExercise = app.buttons["addExercise"]
            XCTAssertTrue(addExercise.waitForExistence(timeout: 15))
            reach(addExercise)
            addExercise.tap()
            let search = any("machineSearch")
            XCTAssertTrue(search.waitForExistence(timeout: 5))
            search.tap()
            search.typeText("Panatta\n")
            XCTAssertTrue(app.buttons["machineOption.Chest Press 2"].waitForNonExistence(timeout: 5), "nothing found")
            app.buttons[button].tap()
            if button == "addMachineHere" {
                XCTAssertTrue(app.buttons["scanMachineLabel"].waitForExistence(timeout: 5))
                app.buttons["scanMachineLabel"].tap()
            }
            XCTAssertTrue(app.buttons["scanShutter"].waitForExistence(timeout: 10))
            app.buttons["scanShutter"].tap()
            XCTAssertTrue(app.buttons["scanAllMachines"].waitForExistence(timeout: 10), "not sure")
            app.buttons["scanAllMachines"].tap()
            XCTAssertTrue(app.buttons["scanAllMachines"].waitForNonExistence(timeout: 8))
            XCTAssertTrue(app.buttons["machineOption.Chest Press 2"].waitForExistence(timeout: 5), "the whole list")
            app.buttons["Cancel"].firstMatch.tap()
        }
    }

    /// Offline from New Machine: back to typing, with what was typed.
    func testOfflineFromNewMachinesScanGoesBackToTyping() {
        launch(["-uiTestDesignLiveEmpty", "-uiTestTerraMatch", "Chest Press 2", "-uiTestTerraOffline"])
        scanInNewMachine(typedModel: "Fresh Press")
        let manual = app.buttons["scanManual"]
        XCTAssertTrue(manual.waitForExistence(timeout: 10))
        XCTAssertEqual(manual.label, "Type it in instead")
        manual.tap()
        XCTAssertTrue(app.buttons["scanMachineLabel"].waitForExistence(timeout: 5), "New Machine again")
        XCTAssertEqual(any("machineModel").value as? String, "Fresh Press")
    }

    /// Outside a workout New Machine's scan still adds: a gym's page → Add Machine… → Scan Machine.
    func testNewMachinesScanOnAGymsPageStillAdds() {
        launch(["-uiTestTerraMatch", "Chest Press 2"])
        app.openTrain("Gyms")
        let iron = any("gymRow.Iron Temple")
        XCTAssertTrue(iron.waitForExistence(timeout: 15))
        iron.tap()
        let add = app.buttons["addMachine"].firstMatch
        XCTAssertTrue(any("scanMachine").waitForExistence(timeout: 10))
        for _ in 0..<8 { guard !(add.exists && add.isHittable) else { break }; app.swipeUp() }
        add.tap()
        app.buttons["scanMachineLabel"].tap()
        XCTAssertTrue(app.buttons["scanShutter"].waitForExistence(timeout: 10))
        app.buttons["scanShutter"].tap()
        XCTAssertTrue(app.buttons["scanUseCandidate"].waitForExistence(timeout: 10), "the new-machine page")
        XCTAssertFalse(any("scanFoundHeader").exists)
    }

    // MARK: No gym

    private func startWithNoGym() {
        let picker = app.buttons["gymPicker"]
        app.openTrain()
        XCTAssertTrue(picker.waitForExistence(timeout: 15))
        if !picker.label.contains("No gym") {
            picker.tap()
            app.buttons["No gym"].firstMatch.tap()
        }
        let start = app.trainStartButton("startEmptyWorkout")
        XCTAssertTrue(start.waitForExistence(timeout: 5))
        start.tap()
        XCTAssertTrue(app.buttons["addExercise"].waitForExistence(timeout: 10))
    }

    /// No gym, no machines: no Scan Machine, and the empty workout says why until it has an exercise.
    func testAWorkoutWithNoGymSaysWhyThereIsNoScan() {
        launch([])
        startWithNoGym()
        XCTAssertFalse(scanButton.exists)
        XCTAssertTrue(any("scanNeedsGym").exists)
        app.buttons["addExercise"].tap()
        let first = app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier BEGINSWITH 'exerciseOption.'")).firstMatch
        XCTAssertTrue(first.waitForExistence(timeout: 5))
        first.tap()
        XCTAssertTrue(app.buttons["setRow.complete"].firstMatch.waitForExistence(timeout: 8))
        XCTAssertFalse(any("scanNeedsGym").exists)
    }

    /// At a gym: Scan Machine, and no such line.
    func testAWorkoutAtAGymHasScanMachine() {
        launch(["-uiTestDesignLiveEmpty"])
        XCTAssertTrue(scanButton.waitForExistence(timeout: 15))
        XCTAssertFalse(any("scanNeedsGym").exists)
        app.buttons["addExercise"].tap()
        XCTAssertTrue(app.buttons["scanMachineHere"].waitForExistence(timeout: 5))
    }

    /// D105: with recognition on, both of a workout's Scan Machine buttons (beside Add Exercise, and on Add Exercise →
    /// Machines) open the camera at once — no machine-list permission page, even for someone who agreed to the old
    /// photo page but not to the list (the case D104's second key asked again). `-uiTestTerraNeedsConsent` turns off the
    /// fixture's bypass; the argument domain sets the two old keys.
    func testAWorkoutScanOpensTheCameraWithNoPermissionPage() {
        launch(["-uiTestDesignLiveEmpty", "-uiTestTerraNeedsConsent",
                "-openai.photoConsent.v1", "YES", "-openai.machineListConsent.v1", "NO"])
        XCTAssertTrue(scanButton.waitForExistence(timeout: 15))
        reach(scanButton)
        scanButton.tap()
        expectCameraFirst()
        app.buttons["scanCancel"].tap()
        let addExercise = app.buttons["addExercise"]
        XCTAssertTrue(addExercise.waitForExistence(timeout: 5))
        reach(addExercise)
        addExercise.tap()
        let here = app.buttons["scanMachineHere"]
        XCTAssertTrue(here.waitForExistence(timeout: 5))
        here.tap()
        expectCameraFirst()
    }

    /// The camera is the scan's first page: no permission page, no machine-list fact.
    private func expectCameraFirst(file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(app.buttons["scanShutter"].waitForExistence(timeout: 10), "the camera first", file: file, line: line)
        XCTAssertFalse(app.buttons["allowAIPhotos"].exists, "no permission page", file: file, line: line)
        XCTAssertFalse(any("consentMachineList").exists, file: file, line: line)
    }

    // MARK: A gym's page

    /// The gym's page shows the machine it has and opens it, instead of adding it twice.
    func testTheGymPageOpensAMachineItHas() {
        launch(["-uiTestTerraMatch", "Chest Press 2"])
        app.openTrain("Gyms")
        let iron = any("gymRow.Iron Temple")
        XCTAssertTrue(iron.waitForExistence(timeout: 15))
        iron.tap()
        let scan = any("scanMachine")
        XCTAssertTrue(scan.waitForExistence(timeout: 10))
        scan.tap()
        app.buttons["scanShutter"].tap()
        XCTAssertTrue(any("scanFoundHeader").waitForExistence(timeout: 10))
        XCTAssertTrue(any("scanFoundMachine").exists)
        app.buttons["scanOpenMachine"].tap()
        XCTAssertTrue(any("machineDetail.delete").waitForExistence(timeout: 8), "the machine's page")
    }

    /// The gym page's All machines clears its search too (codex-review-01b #5); Cancel keeps it.
    func testTheGymPagesAllMachinesClearsTheSearch() {
        launch(["-uiTestDesignGyms", "-uiTestTerraMatch", "Chest Press 2"])
        app.openTrain("Gyms")
        let iron = any("gymRow.Iron Temple")
        XCTAssertTrue(iron.waitForExistence(timeout: 15))
        iron.tap()
        let search = app.textFields["machineSearch"]
        XCTAssertTrue(any("scanMachine").waitForExistence(timeout: 10))
        for _ in 0..<6 { guard !(search.exists && search.isHittable) else { break }; app.swipeUp() }
        search.tap()
        search.typeText("Panatta\n")
        XCTAssertTrue(any("machineNoMatch").waitForExistence(timeout: 5))
        for button in ["scanCancel", "scanAllMachines"] {
            for _ in 0..<6 { guard !any("scanMachine").isHittable else { break }; app.swipeDown() }
            any("scanMachine").tap()
            XCTAssertTrue(app.buttons["scanShutter"].waitForExistence(timeout: 10))
            if button == "scanAllMachines" { app.buttons["scanShutter"].tap() }
            XCTAssertTrue(app.buttons[button].waitForExistence(timeout: 10))
            app.buttons[button].tap()
            XCTAssertTrue(app.buttons[button].waitForNonExistence(timeout: 8))
            XCTAssertEqual(search.value as? String == "Panatta", button == "scanCancel", button)
        }
        XCTAssertFalse(any("machineNoMatch").exists, "the whole list")
    }

    // MARK: Captures (light and dark, Default and AccessibilityL)

    func testCapturesLightDefault() { captures("light", large: false) }
    func testCapturesDarkDefault() { captures("dark", large: false) }
    func testCapturesLightAccessibility() { captures("light", large: true) }
    func testCapturesDarkAccessibility() { captures("dark", large: true) }

    private func captures(_ appearance: String, large: Bool) {
        // The add block and the card's line.
        launch(["-uiTestDesignLiveEmpty", "-uiTestTerraMatch", "Chest Press 2"], appearance: appearance, large: large)
        XCTAssertTrue(scanButton.waitForExistence(timeout: 15))
        reach(scanButton)
        shoot("workout-add")
        scanInWorkout()
        XCTAssertTrue(app.buttons["scanNotThisOne"].waitForExistence(timeout: 10))
        shoot("card-scanned")
        app.buttons["scanNotThisOne"].tap()
        XCTAssertTrue(any("scanChoicesHeader").waitForExistence(timeout: 5))
        shoot("choices-after-not-this-one")
        app.terminate()

        // Not sure: the choices.
        launch(["-uiTestDesignGyms", "-uiTestDesignMachinePhotos", "-uiTestDesignLiveEmpty",
                "-uiTestTerraMatchLikely", "Chest Press 2"], appearance: appearance, large: large)
        scanInWorkout()
        XCTAssertTrue(any("scanChoicesHeader").waitForExistence(timeout: 10))
        shoot("choices")
        app.buttons["Cancel"].firstMatch.tap()
        // The Machines tab's row.
        let addExercise = app.buttons["addExercise"]
        reach(addExercise)
        addExercise.tap()
        XCTAssertTrue(app.buttons["scanMachineHere"].waitForExistence(timeout: 5))
        shoot("machines-tab")
        // D105: its Scan Machine opens the camera, with no permission page first.
        app.buttons["scanMachineHere"].tap()
        expectCameraFirst()
        shoot("camera-from-machines-tab")
        app.terminate()

        // D106: no gym — the line instead of Scan Machine.
        launch([], appearance: appearance, large: large)
        startWithNoGym()
        reach(any("scanNeedsGym"))
        shoot("no-gym")
        app.terminate()

        // A gym's page: found.
        launch(["-uiTestDesignMachinePhotos", "-uiTestTerraMatch", "Chest Press 2"], appearance: appearance, large: large)
        app.openTrain("Gyms")
        let iron = any("gymRow.Iron Temple")
        XCTAssertTrue(iron.waitForExistence(timeout: 15))
        iron.tap()
        XCTAssertTrue(any("scanMachine").waitForExistence(timeout: 10))
        any("scanMachine").tap()
        app.buttons["scanShutter"].tap()
        XCTAssertTrue(any("scanFoundHeader").waitForExistence(timeout: 10))
        shoot("found")
        app.terminate()

        // D105: the workout's Scan Machine opens the camera, with no permission page first.
        launch(["-uiTestDesignLiveEmpty", "-uiTestTerraNeedsConsent"], appearance: appearance, large: large)
        XCTAssertTrue(scanButton.waitForExistence(timeout: 15))
        reach(scanButton)
        scanButton.tap()
        expectCameraFirst()
        shoot("camera-from-workout")
        app.terminate()
    }
}
