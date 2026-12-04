import XCTest

/// Exercise presets (D36–D38) end to end: define one, make it a machine's
/// usual, and switch it mid-workout.
///
/// The switch is the part worth driving through the real UI — it is the only
/// place where the D19 freeze rule is visible to a person: change grips after
/// logging a set and you get a *second* exercise card, not a relabelled one.
final class ExercisePresetUITests: XCTestCase {
    private var app: XCUIApplication!

    private let gymName = "Preset Test Gym"
    private let machineLabel = "Cable Row 2"
    private let exerciseName = "Seated Row"

    override func setUp() {
        super.setUp()
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["-uiTestReset"]
        app.launch()
    }

    func testPresetsAreDefinedChosenAndFrozenOnceLogged() {
        definePresets()
        createGym()
        addMachine()

        // --- Log on the machine's usual preset ------------------------------
        startEmptyWorkout()
        addByMachine()

        let wideChip = anyElement("presetChip.Wide grip")
        XCTAssertTrue(
            wideChip.waitForExistence(timeout: 5),
            "The entry card should offer the exercise's presets")
        XCTAssertTrue(
            anyElement("presetChip.Narrow grip").exists,
            "Every preset should be one tap away, not buried in a menu")

        logSet(weight: "70", reps: "8")

        // --- Switching after a logged set splits the entry (D19 + D36) ------
        anyElement("presetChip.Narrow grip").tap()

        let cards = app.staticTexts.matching(
            NSPredicate(format: "label == %@", exerciseName))
        XCTAssertTrue(
            cards.count >= 2,
            "Switching preset after a logged set must start a new entry, "
                + "not relabel the one holding completed sets")

        finishWorkout()

        // --- History names the variation ------------------------------------
        tab("History").tap()
        let row = app.staticTexts[exerciseName].firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5), "The workout should be in History")
        row.tap()

        // The equipment line in the workout detail is snapshot-rendered, so
        // this is the preset as it was recorded, not as it is named now.
        let equipment = app.staticTexts.matching(
            NSPredicate(format: "label CONTAINS %@", "Wide grip")).firstMatch
        XCTAssertTrue(
            equipment.waitForExistence(timeout: 5),
            "The logged set should say which variation it was performed in")
    }

    func testChangingPresetClearsPrefilledInputsBeforeTheyCanBeLogged() {
        definePresets()
        createGym()
        addMachine()

        startEmptyWorkout()
        addByMachine()
        logSet(weight: "70", reps: "8")
        finishWorkout()

        // The same machine and its usual Wide grip preset should prefill the
        // previous performance into the next workout.
        startEmptyWorkout()
        addByMachine()
        let weight = app.textFields["setRow.weight"].firstMatch
        let reps = app.textFields["setRow.reps"].firstMatch
        XCTAssertTrue(weight.waitForExistence(timeout: 5))
        XCTAssertEqual(weight.value as? String, "70")
        XCTAssertEqual(reps.value as? String, "8")

        anyElement("presetChip.Narrow grip").tap()

        XCTAssertTrue(
            ["", "–"].contains(weight.value as? String ?? "<missing>"),
            "Wide-grip prefill must leave the field when Narrow grip is chosen")
        XCTAssertTrue(["", "–"].contains(reps.value as? String ?? "<missing>"))
        XCTAssertFalse(
            app.buttons["setRow.complete"].firstMatch.isEnabled,
            "stale prefill must not remain one tap from being logged under another preset")
    }

    /// Exercise-presets 05 (D95): during a workout, "⋯" → Add Preset… adds one from suggestions that fit the exercise
    /// and the machine (a seated row: grips; foot positions wait under More) and selects it. With a set already logged under None, the app asks once; Yes
    /// files that set under the new preset — one card — and keeps the next row's carried numbers (#4). A second set is
    /// then logged under the preset (#6), and History shows both as that preset.
    func testAPresetAddedMidWorkoutIsSelectedAndCanTakeTheSetAlreadyLogged() {
        createGym()
        addMachine(usualPreset: false)
        startEmptyWorkout()
        addByMachine()
        XCTAssertTrue(app.textFields["setRow.weight"].firstMatch.waitForExistence(timeout: 5))
        XCTAssertFalse(anyElement("presetChip.None").exists, "no presets yet: no chip row")
        logSet(weight: "70", reps: "8")
        // A second row, carried from the first (B1).
        anyElement("addSet").tap()
        let weights = app.textFields.matching(identifier: "setRow.weight")
        XCTAssertTrue(weights.element(boundBy: 1).waitForExistence(timeout: 5))

        app.buttons["Exercise options"].firstMatch.tap()
        let addPreset = app.buttons["Add Preset…"].firstMatch
        XCTAssertTrue(addPreset.waitForExistence(timeout: 5), "the card's menu offers Add Preset…")
        addPreset.tap()

        let neutral = anyElement("presetSuggestion.Neutral grip")
        XCTAssertTrue(neutral.waitForExistence(timeout: 5), "a seated row is offered grips")
        XCTAssertFalse(anyElement("presetSuggestion.Feet high").exists, "foot positions wait under More")
        XCTAssertTrue(anyElement("presetSuggestionsMore").exists)
        neutral.tap()

        let yes = app.buttons["presetAdoptYes"].firstMatch
        XCTAssertTrue(yes.waitForExistence(timeout: 5), "the set already logged under None prompts the question")
        XCTAssertTrue(app.buttons["presetAdoptNo"].firstMatch.exists)
        yes.tap()

        let chip = anyElement("presetChip.Neutral grip")
        XCTAssertTrue(chip.waitForExistence(timeout: 5), "the new preset is on the card")
        XCTAssertTrue(chip.isSelected, "and selected")
        XCTAssertFalse(anyElement("presetChip.None").isSelected)
        // The card titles (the name also appears elsewhere on a card, so count titles, not texts).
        let cards = app.descendants(matching: .any).matching(identifier: "entryTitle.\(exerciseName)")
        XCTAssertEqual(cards.count, 1, "Yes keeps one card: the logged set moved, nothing split")
        let next = weights.element(boundBy: 1)
        XCTAssertEqual(next.value as? String, "70", "Yes keeps the numbers carried from the set it adopted")

        // Log a different second set under the preset.
        replace(next, with: "75")
        let reps = app.textFields.matching(identifier: "setRow.reps").element(boundBy: 1)
        replace(reps, with: "6")
        app.buttons.matching(identifier: "setRow.complete").element(boundBy: 1).tap()
        XCTAssertEqual(cards.count, 1, "a set logged under the preset stays on its card")

        finishWorkout()
        tab("History").tap()
        let row = app.staticTexts[exerciseName].firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        row.tap()
        let equipment = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "Neutral grip")).firstMatch
        XCTAssertTrue(equipment.waitForExistence(timeout: 5), "the sets are Neutral grip sets")
        // Exactly the two sets, each with its own weight and reps (codex-review-05b #5): the row's first two
        // comma-separated parts, compared whole, so "× 68" cannot pass for "× 6" (05c #5). Badges come after them.
        let lines = app.descendants(matching: .any).matching(identifier: "historySetLine")
        XCTAssertTrue(lines.firstMatch.waitForExistence(timeout: 5))
        let rows = lines.allElementsBoundByIndex.map { $0.label.components(separatedBy: ", ").prefix(2).joined(separator: ", ") }
        XCTAssertEqual(rows, ["Set 1, 70 lb × 8", "Set 2, 75 lb × 6"], "the saved sets, exactly")
        XCTAssertEqual(lines.count, 2, "two sets in the workout, nothing lost or split off")
    }

    /// codex-review-05 #3: an exercise with nothing that fits first (a crunch) opens with "More suggestions" closed —
    /// not every group at once — and the groups appear when it is tapped.
    func testMoreStaysClosedWhenNothingFitsFirst() {
        app.openTrain("Exercises")
        let row = app.exercisesTabRow("Abdominal Crunch")
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        row.press(forDuration: 1.2)
        app.buttons["Presets…"].firstMatch.tap()
        XCTAssertTrue(anyElement("noPresets").waitForExistence(timeout: 5))
        let more = anyElement("presetSuggestionsMore")
        XCTAssertTrue(more.waitForExistence(timeout: 5), "the rest is one tap away")
        XCTAssertFalse(anyElement("presetSuggestion.Wide grip").exists, "nothing is listed before More")
        XCTAssertFalse(anyElement("presetSuggestion.Rope").exists)
        more.tap()
        XCTAssertTrue(anyElement("presetSuggestion.Wide grip").waitForExistence(timeout: 5))
        XCTAssertTrue(anyElement("presetSuggestion.Single leg").exists)
    }

    // MARK: - Steps

    private func definePresets() {
        app.openTrain("Exercises")
        let row = app.exercisesTabRow(exerciseName)
        XCTAssertTrue(row.waitForExistence(timeout: 5), "The seeded exercise should be listed")
        row.press(forDuration: 1.2)
        app.buttons["Presets…"].firstMatch.tap()

        XCTAssertTrue(
            anyElement("noPresets").waitForExistence(timeout: 5),
            "A fresh exercise has no presets")
        // One from the suggestions, one typed — both paths matter at a gym.
        anyElement("presetSuggestion.Wide grip").tap()
        let name = app.textFields["newPresetName"]
        name.tap()
        name.typeText("Narrow grip")
        // The sheet rises with the keyboard: a tap at once lands where Add was.
        Thread.sleep(forTimeInterval: 1.0)
        app.buttons["addPreset"].tap()

        XCTAssertTrue(anyElement("preset.Wide grip").waitForExistence(timeout: 5))
        XCTAssertTrue(anyElement("preset.Narrow grip").waitForExistence(timeout: 5))
        // The sheet's Done (the keyboard's return key is "Done" too).
        app.buttons["sheetDone"].tap()
        // A tab tap during the sheet's dismissal is lost (ticket 07): wait until it has gone.
        XCTAssertTrue(app.buttons["sheetDone"].waitForNonExistence(timeout: 5))
    }

    private func createGym() {
        app.openTrain("Gyms")
        app.buttons["addGym"].tap()
        let name = app.textFields["gymName"]
        XCTAssertTrue(name.waitForExistence(timeout: 5))
        name.tap()
        name.typeText(gymName)
        app.buttons["saveGym"].tap()
        XCTAssertTrue(anyElement("gymRow.\(gymName)").waitForExistence(timeout: 5))
    }

    /// D96: New Machine is an exercise and a Model (the Model is the machine's label); the machine's usual preset is
    /// then chosen on Edit Machine, offered because the machine serves exactly one exercise (D38).
    private func addMachine(usualPreset: Bool = true) {
        anyElement("gymRow.\(gymName)").tap()
        let add = app.buttons["addMachine"]
        XCTAssertTrue(add.waitForExistence(timeout: 5))
        add.tap()

        XCTAssertTrue(app.buttons["saveMachine"].waitForExistence(timeout: 5), "New Machine")
        typeMachineField(exerciseName, into: "machineExercise.0")
        typeMachineField(machineLabel, into: "machineModel")
        app.buttons["saveMachine"].tap()
        let row = app.staticTexts[machineLabel]
        XCTAssertTrue(row.waitForExistence(timeout: 5))

        // D38: the machine's usual preset, offered because this machine serves
        // exactly one exercise (and only when it has presets).
        if usualPreset {
            row.press(forDuration: 1.2)
            app.buttons["Edit Machine…"].tap()
            let picker = anyElement("machinePresetPicker")
            XCTAssertTrue(
                picker.waitForExistence(timeout: 5),
                "A single-exercise machine should offer that exercise's presets")
            picker.tap()
            app.buttons["Wide grip"].firstMatch.tap()
            app.buttons["saveMachine"].tap()
            XCTAssertTrue(row.waitForExistence(timeout: 5))
        }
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
        // The picker resets to "No gym" on a fresh screen, and Add by Machine
        // only lists the machines of the workout's gym.
        let picker = anyElement("gymPicker")
        XCTAssertTrue(picker.waitForExistence(timeout: 5))
        if !picker.label.contains(gymName) {
            picker.tap()
            tapOption(gymName)
        }
        app.trainStartButton("startEmptyWorkout").tap()
    }

    /// Taps an option however SwiftUI rendered it — menu item, pushed row, or
    /// plain cell.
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

    private func addByMachine() {
        let add = app.buttons["addExercise"]
        XCTAssertTrue(add.waitForExistence(timeout: 5))
        add.tap()
        // Ticket 22: Add by Machine is the Add Exercise sheet's Machines tab.
        XCTAssertTrue(app.buttons["Machines"].waitForExistence(timeout: 5))
        app.buttons["Machines"].tap()
        let machine = anyElement("machineOption.\(machineLabel)")
        XCTAssertTrue(machine.waitForExistence(timeout: 5))
        machine.tap()
    }

    /// Replaces a field's carried value. A plain tap can leave the cursor before the text, where deletes do nothing
    /// and the new digits are prepended ("7570"): tap at the trailing edge so the cursor lands after it.
    private func replace(_ field: XCUIElement, with text: String) {
        field.coordinate(withNormalizedOffset: CGVector(dx: 0.95, dy: 0.5)).tap()
        let current = (field.value as? String) ?? ""
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: max(current.count, 1) + 2) + text)
        XCTAssertEqual(field.value as? String, text, "the field holds only the new value")
    }

    private func logSet(weight: String, reps: String) {
        let weightField = app.textFields["setRow.weight"].firstMatch
        XCTAssertTrue(weightField.waitForExistence(timeout: 5))
        weightField.tap()
        weightField.typeText(weight)
        let repsField = app.textFields["setRow.reps"].firstMatch
        repsField.tap()
        repsField.typeText(reps)
        app.buttons["setRow.complete"].firstMatch.tap()
    }

    private func finishWorkout() {
        app.buttons["finishWorkout"].tap()
        let done = app.buttons["Done"].firstMatch
        if done.waitForExistence(timeout: 5) { done.tap() }
    }

    private func tab(_ name: String) -> XCUIElement {
        app.tabBars.buttons[name]
    }

    private func anyElement(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: identifier).firstMatch
    }
}
