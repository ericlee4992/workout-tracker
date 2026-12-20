import XCTest

/// End-to-end walkthrough of the product's core claim: create a gym and a
/// machine, log a set on it, finish, and prove the *second* workout on the
/// same machine arrives prefilled and needs a single tap to log the repeat
/// set (ticket 11 / SPEC "Speed bar").
///
/// The app is launched with `-uiTestReset` so every run starts from an empty
/// store (only the seeded catalog is present).
final class CoreLoopUITests: XCTestCase {
    private var app: XCUIApplication!

    private let gymName = "Gangnam Fitness"
    private let machineLabel = "Chest Press 2"
    private let exerciseName = "Seated Chest Press"

    override func setUp() {
        super.setUp()
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["-uiTestReset"]
        app.launch()
    }

    // MARK: - The walkthrough

    func testCoreLoopFromEmptyStoreToOneTapRepeatSet() {
        createGym()
        addMachine()

        // --- First workout -------------------------------------------------
        startEmptyWorkout()
        addByMachine()

        // D7: a single-exercise machine fills its exercise in with zero
        // further prompts — the sheet closes straight onto the entry.
        XCTAssertTrue(
            app.staticTexts[exerciseName].waitForExistence(timeout: 5),
            "Picking a single-exercise machine should auto-fill its exercise")
        // D96: a model-less machine's row in the picker names its exercise too, so prove the entry itself.
        let equipment = anyElement("entryEquipment")
        XCTAssertTrue(equipment.waitForExistence(timeout: 5), "the entry is logged on the machine")
        XCTAssertTrue(equipment.label.contains(machineLabel), equipment.label)

        let weight = app.textFields["setRow.weight"].firstMatch
        XCTAssertTrue(weight.waitForExistence(timeout: 5))
        weight.tap()
        weight.typeText("60")

        let reps = app.textFields["setRow.reps"].firstMatch
        reps.tap()
        reps.typeText("10")

        // The gym default is kg. The unit sits in the weight box as a label: a tap there edits
        // the weight and never switches the unit (live-workout-fixes 01).
        let unitLabel = app.staticTexts["setRow.unit"].firstMatch
        XCTAssertEqual(unitLabel.label, "kg", "Gym default unit should seed the set")
        unitLabel.tap()
        XCTAssertEqual(unitLabel.label, "kg", "A tap in the weight box must not switch the unit")
        // The switch is in the keyboard bar while the weight is edited; one tap makes this set lb.
        let unitSwitch = app.segmentedControls["keyboardUnit"]
        XCTAssertTrue(unitSwitch.waitForExistence(timeout: 5), "Tapping the unit should edit the weight")
        unitSwitch.buttons["lb"].tap()
        XCTAssertEqual(unitLabel.label, "lb", "The keyboard bar's switch should switch the set to lb")

        let complete = app.buttons["setRow.complete"].firstMatch
        complete.tap()
        XCTAssertEqual(completeValue(of: complete), "Completed")

        finishWorkout()

        // --- History -------------------------------------------------------
        tab("History").tap()
        // E1/E2 (ticket 17): the row is headlined by what was performed, not
        // by the gym, and the counts agree with their nouns.
        XCTAssertTrue(
            app.staticTexts[exerciseName].waitForExistence(timeout: 5),
            "The history row should be titled by the exercise performed")
        // Floodlight ticket 05: the row reads "<time> · <duration> · 1 set".
        let summary = app.staticTexts.matching(
            NSPredicate(format: "label ENDSWITH %@", " · 1 set")).firstMatch
        XCTAssertTrue(
            summary.waitForExistence(timeout: 5),
            "The finished workout should appear in History with 1 set")

        // --- Second workout on the same machine ----------------------------
        startEmptyWorkout()
        addByMachine()

        let previous = app.staticTexts["setRow.previous"].firstMatch
        XCTAssertTrue(previous.waitForExistence(timeout: 5))
        XCTAssertEqual(
            previous.label, "60 lb × 10",
            "The PREVIOUS column should show last session's set on this machine")

        let repeatWeight = app.textFields["setRow.weight"].firstMatch
        XCTAssertEqual(value(of: repeatWeight), "60", "Prefill should populate the weight field")
        XCTAssertEqual(
            value(of: app.textFields["setRow.reps"].firstMatch), "10",
            "Prefill should populate the reps field")
        XCTAssertEqual(
            app.staticTexts["setRow.unit"].firstMatch.label, "lb",
            "Prefill should keep the unit as entered last time")

        // The one-tap guarantee: an untouched prefilled row is logged by a
        // single tap on the checkmark — no typing, no extra confirmation.
        let repeatComplete = app.buttons["setRow.complete"].firstMatch
        XCTAssertEqual(completeValue(of: repeatComplete), "Not completed")
        repeatComplete.tap()
        XCTAssertEqual(
            completeValue(of: repeatComplete), "Completed",
            "One tap on the checkmark should log the repeat set")

        finishWorkout()

        tab("History").tap()
        let rows = app.staticTexts.matching(
            NSPredicate(format: "label ENDSWITH %@", " · 1 set"))
        XCTAssertEqual(rows.count, 2, "Both workouts should be in History")
    }

    // MARK: - A2: an empty workout never reaches History

    /// Ticket 17 A2: Start → Finish with nothing logged leaves no trace, and
    /// says so rather than confirming a save that never happened.
    func testFinishingAnEmptyWorkoutDiscardsItAndSaysSo() {
        app.openTrain()
        app.trainStartButton("startEmptyWorkout").tap()
        XCTAssertTrue(app.buttons["finishWorkout"].waitForExistence(timeout: 5))

        // D1, moved by public beta ticket 22: with no gym the machine-first path stays
        // visible — Add Exercise's Machines tab — and explains itself instead of
        // silently disappearing.
        XCTAssertFalse(app.buttons["addByMachine"].exists, "one Add Exercise button (ticket 22)")
        app.buttons["addExercise"].tap()
        app.assertMachinesPillIsFirst()
        let machines = app.buttons["Machines"]
        XCTAssertTrue(machines.waitForExistence(timeout: 5), "the Machines tab stays without a gym")
        // D99: no gym, no machines — it opens on Exercises.
        XCTAssertTrue(app.addExercisePill("Exercises").isSelected, "without a gym it opens on Exercises")
        machines.tap()
        XCTAssertTrue(
            anyElement("addByMachineUnavailable").waitForExistence(timeout: 5),
            "…with a short explanation of why")
        app.buttons["Cancel"].firstMatch.tap()

        app.buttons["finishWorkout"].tap()
        let summary = app.staticTexts["finishedSummary"]
        XCTAssertTrue(summary.waitForExistence(timeout: 5))
        XCTAssertTrue(
            summary.label.contains("wasn't saved"),
            "Finishing an empty workout should say nothing was saved, got: \(summary.label)")
        app.buttons["finishedDone"].tap()

        tab("History").tap()
        XCTAssertTrue(
            app.staticTexts["No workouts yet"].waitForExistence(timeout: 5),
            "An empty workout must never reach History")
    }

    // MARK: - C2: the receipt links to the workout, not just the tab

    /// Ticket 17 C2 (post-review): "View in History" used to select the
    /// History tab and stop there. It must open the workout just logged.
    func testViewInHistoryOpensTheWorkoutJustLogged() {
        createGym()
        addMachine()
        startEmptyWorkout()
        addByMachine()

        let weight = app.textFields["setRow.weight"].firstMatch
        XCTAssertTrue(weight.waitForExistence(timeout: 5))
        weight.tap()
        weight.typeText("70")
        let reps = app.textFields["setRow.reps"].firstMatch
        reps.tap()
        reps.typeText("8")
        app.buttons["setRow.complete"].firstMatch.tap()

        app.buttons["finishWorkout"].tap()
        let link = app.buttons["viewFinishedWorkout"]
        XCTAssertTrue(link.waitForExistence(timeout: 5))
        link.tap()

        // The workout detail screen, not the History list: it renders the
        // snapshot equipment label and the per-workout unit toggle.
        XCTAssertTrue(
            app.buttons["As entered"].waitForExistence(timeout: 5),
            "View in History should push the finished workout's detail")
        let setLine = app.descendants(matching: .any).matching(identifier: "historySetLine").firstMatch
        XCTAssertTrue(setLine.waitForExistence(timeout: 5))
        XCTAssertTrue(setLine.label.contains("70 kg × 8"), "The opened workout should show the set just logged, got '\(setLine.label)'")
    }

    // MARK: - D2/D3: gyms and machines are editable

    /// Ticket 17 D2: a gym's unit and city are corrections, not one-shot
    /// choices. D96 (replacing D3's catalog pick): the typed Model names the machine, and Add needs an exercise and a
    /// model.
    func testGymSettingsAreEditableAndModelNamesTheMachine() {
        createGym()

        anyElement("gymRow.\(gymName)").tap()
        app.buttons["editGym"].tap()
        let city = app.textFields["gymCity"]
        XCTAssertTrue(city.waitForExistence(timeout: 5))
        city.tap()
        city.typeText("Seoul")
        tapOption("lb")
        app.buttons["saveGym"].tap()

        XCTAssertTrue(
            app.staticTexts["Seoul · lb"].waitForExistence(timeout: 5),
            "The edited city and unit should show on the gym")

        // D96: Add needs an exercise and a Model; the Model is the machine's name.
        app.buttons["addMachine"].tap()
        let save = app.buttons["saveMachine"]
        XCTAssertTrue(save.waitForExistence(timeout: 5))
        XCTAssertFalse(save.isEnabled, "An exercise-less, model-less machine cannot be added")
        typeMachineField(exerciseName, into: "machineExercise.0")
        XCTAssertFalse(save.isEnabled, "The model is required")
        typeMachineField("Hammer Strength", into: "machineModel")
        XCTAssertTrue(save.isEnabled, "An exercise and a model are enough")
        save.tap()

        // D2: the machine's default unit is editable after creation.
        let machineRow = app.staticTexts["Hammer Strength"]
        XCTAssertTrue(
            machineRow.waitForExistence(timeout: 5),
            "The machine should be labelled with the model typed")
        XCTAssertTrue(
            anyElement("machineRow.Hammer Strength").staticTexts[exerciseName].exists,
            "A machine without a catalog model names its exercise under it")
        machineRow.press(forDuration: 1.2)
        app.buttons["Edit Machine…"].tap()
        XCTAssertTrue(anyElement("machineUnitPicker").waitForExistence(timeout: 5))
        anyElement("machineUnitPicker").tap()
        tapOption("kg")
        app.buttons["saveMachine"].tap()
        XCTAssertTrue(machineRow.waitForExistence(timeout: 5))
    }

    // MARK: - Ticket 21: reaching one model in a 1887-model catalog

    /// The catalog is far too long to scroll (ticket 20). Filtering it by
    /// equipment type and searching manufacturer + model together must land on
    /// the exact machine in seconds — and the filter must actually bite: the
    /// selectorized "MTS Iso-Lateral Incline Press" answers the same search and
    /// must be gone while "Plate-loaded" is on. D96: New Machine no longer
    /// picks a catalog model; the picker is reached from a machine's page
    /// (Correct Model… → Catalog Model).
    func testModelPickerFiltersAndSearchesDownToOneModel() {
        let plateLoaded = "Hammer Strength Iso-Lateral Incline Press"
        let selectorized = "Hammer Strength MTS Iso-Lateral Incline Press"

        createGym()
        addMachine()
        let row = anyElement("machineRow.\(machineLabel)")
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        row.staticTexts[machineLabel].tap()
        let correct = anyElement("machineDetail.correctModel")
        XCTAssertTrue(correct.waitForExistence(timeout: 10))
        for _ in 0..<6 where !(correct.exists && correct.isHittable) { app.swipeUp() }
        correct.tap()
        let catalog = anyElement("correctModel.catalog")
        XCTAssertTrue(catalog.waitForExistence(timeout: 5))
        for _ in 0..<6 where !(catalog.exists && catalog.isHittable) { app.swipeUp() }
        catalog.tap()

        // Floodlight ticket 06: the equipment type is a visible chip (the iOS 27 submenu of the
        // browse menu never opened — the failure this test had at :252).
        XCTAssertTrue(
            anyElement("modelBrowseMenu").waitForExistence(timeout: 5),
            "The model picker should offer grouping and filtering")
        let plateLoadedFilter = anyElement("modelFilter.type.plateLoaded")
        XCTAssertTrue(
            plateLoadedFilter.waitForExistence(timeout: 5),
            "The equipment-type chips should offer the seeded types")
        plateLoadedFilter.tap()

        XCTAssertTrue(
            app.buttons["clearModelFilters"].waitForExistence(timeout: 5),
            "An active filter should be visible, with a way out of it")

        typeInSearchField("hammer incline")

        let modelRow = anyElement("modelOption.\(plateLoaded)")
        XCTAssertTrue(
            modelRow.waitForExistence(timeout: 10),
            "Searching manufacturer + model should reach the row")
        XCTAssertFalse(
            anyElement("modelOption.\(selectorized)").exists,
            "The equipment-type filter should exclude the selectorized machine")

        modelRow.tap()

        // Back on Correct Model: the pick is a change to commit (a never-used machine: nothing past to ask about).
        let commit = anyElement("correctModel.commit")
        XCTAssertTrue(commit.waitForExistence(timeout: 5))
        XCTAssertTrue(commit.isEnabled, "Picking a model is a correction to make")
        commit.tap()
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: commit)
        XCTAssertEqual(XCTWaiter.wait(for: [gone], timeout: 5), .completed, "Correct Model closed")
        XCTAssertTrue(
            app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@ AND NOT label CONTAINS %@",
                                                 "Iso-Lateral Incline Press", "MTS")).firstMatch
                .waitForExistence(timeout: 5),
            "The machine's page should show the model picked from the filtered catalog")
    }

    // MARK: - B1: within-session carry-forward

    /// Ticket 17 B1: the second set of an exercise must not be retyped. Add
    /// Set inherits the last completed row's weight, unit and reps, arrives
    /// uncompleted, and logs in a single tap.
    func testAddSetCarriesForwardTheLastCompletedSet() {
        createGym()
        addMachine()
        startEmptyWorkout()
        addByMachine()

        let weight = app.textFields["setRow.weight"].firstMatch
        XCTAssertTrue(weight.waitForExistence(timeout: 5))
        weight.tap()
        weight.typeText("80")
        let reps = app.textFields["setRow.reps"].firstMatch
        reps.tap()
        reps.typeText("12")
        weight.tap()
        app.segmentedControls["keyboardUnit"].buttons["lb"].tap() // kg → lb, as entered
        app.buttons["setRow.complete"].firstMatch.tap()

        app.buttons["addSet"].firstMatch.tap()

        let secondWeight = app.textFields.matching(identifier: "setRow.weight")
            .element(boundBy: 1)
        XCTAssertTrue(
            secondWeight.waitForExistence(timeout: 5), "Add Set should append a row")
        XCTAssertEqual(
            value(of: secondWeight), "80",
            "The new set should inherit the last completed set's weight")
        XCTAssertEqual(
            value(of: app.textFields.matching(identifier: "setRow.reps").element(boundBy: 1)),
            "12",
            "The new set should inherit the last completed set's reps")
        XCTAssertEqual(
            app.staticTexts.matching(identifier: "setRow.unit").element(boundBy: 1).label, "lb",
            "The new set should inherit the unit as entered")

        // Populated but uncompleted: one tap logs it, no typing.
        let secondComplete = app.buttons.matching(identifier: "setRow.complete")
            .element(boundBy: 1)
        XCTAssertEqual(completeValue(of: secondComplete), "Not completed")
        secondComplete.tap()
        XCTAssertEqual(
            completeValue(of: secondComplete), "Completed",
            "One tap should log the carried-forward set")

        finishWorkout()
    }

    // MARK: - Ticket 18 B: swipe-to-delete on a set row

    /// Deleting a set was always possible from the row's menu; nobody found
    /// it. The swipe is the discoverable half of the same action — and
    /// deleting an entry's *last* set must leave the exercise standing, not
    /// quietly remove it mid-workout.
    func testSwipeToDeleteRemovesASetAndLeavesTheExerciseIntact() {
        createGym()
        addMachine()
        startEmptyWorkout()
        addByMachine()

        XCTAssertTrue(
            app.textFields["setRow.weight"].firstMatch.waitForExistence(timeout: 5))
        app.buttons["addSet"].firstMatch.tap()
        XCTAssertEqual(setRowCount(), 2, "Add Set should append a second row")

        swipeLeftOnSetRow(at: 1)
        let delete = app.buttons["setRow.swipeDelete"].firstMatch
        XCTAssertTrue(
            delete.waitForExistence(timeout: 5),
            "Swiping a set row left should reveal a Delete action")
        delete.tap()
        XCTAssertTrue(
            waitForSetRowCount(1), "Swipe-to-delete should remove the swiped set")

        // The last remaining set: the exercise stays, ready to log again.
        swipeLeftOnSetRow(at: 0)
        let deleteLast = app.buttons["setRow.swipeDelete"].firstMatch
        XCTAssertTrue(deleteLast.waitForExistence(timeout: 5))
        deleteLast.tap()
        XCTAssertTrue(
            waitForSetRowCount(0), "The last set should be deletable too")
        XCTAssertTrue(
            app.staticTexts[exerciseName].exists,
            "Deleting the last set must not remove the exercise mid-workout")
        XCTAssertTrue(
            app.buttons["addSet"].firstMatch.exists,
            "The emptied exercise must stay usable")

        // Leave nothing behind.
        app.discardActiveWorkout()
        XCTAssertTrue(tab("History").waitForExistence(timeout: 5))
    }

    private func setRowCount() -> Int {
        app.textFields.matching(identifier: "setRow.weight").count
    }

    private func waitForSetRowCount(_ expected: Int, timeout: TimeInterval = 5) -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            if setRowCount() == expected { return true }
            _ = app.wait(for: .runningForeground, timeout: 0.2)
        }
        return setRowCount() == expected
    }

    /// A horizontal drag across the row's PREVIOUS column — the one wide part
    /// of the row that is neither a text field nor a button.
    private func swipeLeftOnSetRow(at index: Int) {
        let label = app.staticTexts.matching(identifier: "setRow.previous")
            .element(boundBy: index)
        XCTAssertTrue(label.waitForExistence(timeout: 5))
        let start = label.coordinate(withNormalizedOffset: CGVector(dx: 1, dy: 0.5))
        start.press(
            forDuration: 0.1,
            thenDragTo: start.withOffset(CGVector(dx: -140, dy: 0)))
    }

    // MARK: - Ticket 19: inventing an exercise mid-workout

    /// The movement isn't in the catalog and the workout is already running.
    /// Searching for it offers to create it under the name just typed, and the
    /// new exercise is selected for the entry straight away — from "not
    /// listed" to a logged set without leaving the workout.
    func testCreatingAnExerciseMidWorkoutLogsASetAndReachesHistory() {
        let newExercise = "Landmine Press \(Int.random(in: 100...999))"

        app.openTrain()
        app.trainStartButton("startEmptyWorkout").tap()
        XCTAssertTrue(app.buttons["finishWorkout"].waitForExistence(timeout: 5))

        app.buttons["addExercise"].tap()
        let search = app.searchFields.firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 5))
        search.tap()
        search.typeText(newExercise)

        // Nothing matches — the picker offers the name typed rather than
        // making the field be cleared and retyped.
        let createRow = anyElement("createExerciseFromSearch")
        XCTAssertTrue(
            createRow.waitForExistence(timeout: 5),
            "A search matching nothing should offer to create that exact name")
        createRow.tap()

        let nameField = app.textFields["newExerciseName"]
        XCTAssertTrue(nameField.waitForExistence(timeout: 5))
        XCTAssertEqual(
            value(of: nameField), newExercise,
            "The creation form should arrive prefilled with the searched name")
        app.buttons["saveNewExercise"].tap()

        // Created and selected for the entry being added: a set row is ready.
        XCTAssertTrue(
            app.staticTexts[newExercise].waitForExistence(timeout: 5),
            "The created exercise should be selected for the entry immediately")
        let weight = app.textFields["setRow.weight"].firstMatch
        XCTAssertTrue(weight.waitForExistence(timeout: 5))
        weight.tap()
        weight.typeText("45")
        let reps = app.textFields["setRow.reps"].firstMatch
        reps.tap()
        reps.typeText("6")
        let complete = app.buttons["setRow.complete"].firstMatch
        complete.tap()
        XCTAssertEqual(completeValue(of: complete), "Completed")

        finishWorkout()

        tab("History").tap()
        XCTAssertTrue(
            app.staticTexts[newExercise].waitForExistence(timeout: 5),
            "The workout logged against the new exercise should be in History")

        // D24: it is a user-created row and lives in the Exercises tab too.
        // The seeded catalog is long (ticket 20), so search for it rather than
        // relying on the row being on screen.
        app.openTrain("Exercises")
        XCTAssertTrue(
            app.exercisesTabRow(newExercise).waitForExistence(timeout: 5),
            "A mid-workout creation should appear in the Exercises tab")
    }

    // MARK: - C1: leaving and resuming an active workout

    /// Ticket 17 C1: the active workout is no longer a trap — it can be
    /// minimised, the tabs are usable, and the Workout tab offers the way
    /// back in.
    func testMinimizeKeepsTheWorkoutActiveAndResumeReopensIt() {
        app.openTrain()
        app.trainStartButton("startEmptyWorkout").tap()
        XCTAssertTrue(app.buttons["finishWorkout"].waitForExistence(timeout: 5))

        app.buttons["minimizeWorkout"].tap()

        let resume = app.buttons["resumeWorkout"]
        XCTAssertTrue(
            resume.waitForExistence(timeout: 5),
            "Minimising should reveal a resume affordance on the Workout tab")

        // The tab bar is genuinely usable again.
        let history = tab("History")
        XCTAssertTrue(history.isHittable, "The tab bar should be hittable once minimised")
        history.tap()
        app.openTrain()

        XCTAssertTrue(resume.waitForExistence(timeout: 5))
        resume.tap()
        XCTAssertTrue(
            app.buttons["finishWorkout"].waitForExistence(timeout: 5),
            "Resuming should reopen the still-active workout")

        // Leave nothing behind.
        app.discardActiveWorkout()
        XCTAssertTrue(tab("History").waitForExistence(timeout: 5))
    }

    // MARK: - Flow helpers

    private func createGym() {
        app.openTrain("Gyms")
        app.buttons["addGym"].tap()

        let name = app.textFields["gymName"]
        XCTAssertTrue(name.waitForExistence(timeout: 5))
        name.tap()
        name.typeText(gymName)

        tapOption("kg")

        app.buttons["saveGym"].tap()
        XCTAssertTrue(
            anyElement("gymRow.\(gymName)").waitForExistence(timeout: 5),
            "The new gym should be listed")
    }

    /// D96: New Machine is an exercise and a Model; the Model is the machine's label.
    private func addMachine() {
        anyElement("gymRow.\(gymName)").tap()
        let add = app.buttons["addMachine"]
        XCTAssertTrue(add.waitForExistence(timeout: 5))
        add.tap()

        XCTAssertTrue(app.buttons["saveMachine"].waitForExistence(timeout: 5), "New Machine")
        typeMachineField(exerciseName, into: "machineExercise.0")
        typeMachineField(machineLabel, into: "machineModel")

        app.buttons["saveMachine"].tap()
        XCTAssertTrue(
            app.staticTexts[machineLabel].waitForExistence(timeout: 5),
            "The new machine should be listed at the gym")
    }

    /// Types into one of New Machine's fields, then closes the keyboard.
    private func typeMachineField(_ text: String, into identifier: String) {
        let field = anyElement(identifier)
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        for _ in 0..<5 where !(field.exists && field.isHittable) { app.swipeUp() }
        field.tap()
        _ = app.keyboards.firstMatch.waitForExistence(timeout: 3)
        field.typeText(text)
        let done = app.buttons["dismissMachineKeyboard"]
        if done.waitForExistence(timeout: 2) { done.tap() }
        XCTAssertEqual(anyElement(identifier).value as? String, text)
    }

    private func startEmptyWorkout() {
        app.openTrain()
        // Pick the gym (the picker resets to "No gym" on a fresh screen).
        let picker = anyElement("gymPicker")
        XCTAssertTrue(picker.waitForExistence(timeout: 5))
        if !picker.label.contains(gymName) {
            picker.tap()
            tapOption(gymName)
        }
        app.trainStartButton("startEmptyWorkout").tap()
    }

    private func addByMachine() {
        let addByMachine = app.buttons["addExercise"]
        XCTAssertTrue(
            addByMachine.waitForExistence(timeout: 5),
            "The active workout should offer the machine-first path at a gym")
        addByMachine.tap()
        // Ticket 22: Add by Machine is the Add Exercise sheet's Machines tab.
        XCTAssertTrue(app.buttons["Machines"].waitForExistence(timeout: 5))
        app.buttons["Machines"].tap()

        let machine = anyElement("machineOption.\(machineLabel)")
        XCTAssertTrue(machine.waitForExistence(timeout: 5))
        machine.tap()
    }

    private func finishWorkout() {
        app.buttons["finishWorkout"].tap()
        // B2/C2 (ticket 17): Finish finishes on the first tap; what follows
        // is a confirmation of what was saved, not a question blocking it.
        let done = app.buttons["finishedDone"]
        XCTAssertTrue(
            done.waitForExistence(timeout: 5),
            "Finishing should confirm what was saved")
        done.tap()
        XCTAssertTrue(
            tab("History").waitForExistence(timeout: 5),
            "Finishing should return to the tab bar")
    }

    // MARK: - Element helpers

    private func tab(_ name: String) -> XCUIElement {
        app.tabBars.buttons[name]
    }

    /// Types into the screen's search field. The seeded catalog is ~1900 models
    /// and ~75 exercises (ticket 20), so a target row is usually only rendered
    /// once a search has narrowed the list.
    private func typeInSearchField(_ text: String) {
        let field = app.revealedSearchField()
        field.tap()
        field.typeText(text)
    }

    /// Identifier lookup that does not care which element type SwiftUI chose
    /// for a row, picker, or menu.
    private func anyElement(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: identifier).firstMatch
    }

    /// Taps an option by its visible label, whether it renders as a menu
    /// item, a pushed list row, or a plain cell.
    private func tapOption(_ label: String) {
        let button = app.buttons[label]
        if button.waitForExistence(timeout: 3) {
            button.tap()
            return
        }
        let text = app.staticTexts[label]
        XCTAssertTrue(text.waitForExistence(timeout: 3), "No option labelled \(label)")
        text.tap()
    }

    private func value(of element: XCUIElement) -> String? {
        element.value as? String
    }

    private func completeValue(of element: XCUIElement) -> String? {
        value(of: element)
    }
}
