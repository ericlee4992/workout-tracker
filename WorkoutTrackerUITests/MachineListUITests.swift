import XCTest

// Machine updates 04 (D102): every list of a gym's machines is grouped Chest, Back, Shoulders, Arms, Legs, Core, then
// Cable & multi-use (and Other when needed), with a search on top that finds machines by body part, maker, model,
// exercise or category without the exact name. On the design sample's Iron Temple with a long list
// (`-uiTestDesignManyMachines`: Hammer Strength, Nautilus, Technogym, Life Fitness, Matrix and Cybex machines).
final class MachineListUITests: XCTestCase {
    private var app: XCUIApplication!
    private var tag = ""

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    private func launch(_ extra: [String], large: Bool = false, appearance: String = "light") {
        tag = "\(appearance)-\(large ? "axl" : "default")"
        app.launchArguments = ["-uiTestReset", "-uiTestDesignSample", "-uiTestDesignGyms", "-uiTestDesignManyMachines",
                               "-appearance", appearance] + extra
            + (large ? ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"] : [])
        app.launch()
    }

    private func shoot(_ name: String) {
        Thread.sleep(forTimeInterval: 0.8)
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "t04-\(name)-\(tag)"
        shot.lifetime = .keepAlways
        add(shot)
    }

    private func any(_ id: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: id).firstMatch
    }

    private func machine(_ label: String) -> XCUIElement { any("machineOption.\(label)") }

    private var search: XCUIElement { app.textFields["machineSearch"] }

    /// Types `text` into the machine search, replacing what is there, and ends editing so the list is in view.
    /// Back to the top, only until the search shows: one more swipe at the top would close a sheet.
    private func toTop() {
        // Hittable is not enough on a page (the gym's): under the navigation bar a tap lands on the bar.
        for _ in 0..<12 where !(search.exists && search.isHittable && search.frame.minY > 130) { app.swipeDown() }
    }

    private func find(_ text: String, file: StaticString = #filePath, line: UInt = #line) {
        toTop()
        XCTAssertTrue(search.waitForExistence(timeout: 8), "the search is on top", file: file, line: line)
        let clear = app.buttons["Clear"].firstMatch
        if clear.exists && clear.isHittable { clear.tap() }
        search.tap()
        if (search.value(forKey: "hasKeyboardFocus") as? Bool) != true { search.tap() }
        search.typeText(text + "\n")
    }

    private func reach(_ element: XCUIElement) {
        for _ in 0..<12 where !(element.exists && element.isHittable) { app.swipeUp() }
    }

    /// `ids` exist and read in this order down the list. Scrolls down only (from where the list is): each one is reached
    /// in turn, and the one before it, when still loaded, is above it. One out of order is scrolled past and not found.
    private func assertTopToBottom(_ ids: [String], file: StaticString = #filePath, line: UInt = #line) {
        var previous: XCUIElement?
        for id in ids {
            let element = any(id)
            reach(element)
            XCTAssertTrue(element.exists, "\(id) is listed, below the one before", file: file, line: line)
            if let previous, previous.exists {
                XCTAssertLessThan(previous.frame.minY, element.frame.minY, "\(previous.identifier) above \(id)",
                                  file: file, line: line)
            }
            previous = element
        }
    }

    private func openAddExerciseMachines() {
        let addExercise = app.buttons["addExercise"]
        // Under a running workout's cards.
        _ = addExercise.waitForExistence(timeout: 15)
        reach(addExercise)
        XCTAssertTrue(addExercise.isHittable)
        addExercise.tap()
        let machines = app.addExercisePill("Machines")
        XCTAssertTrue(machines.waitForExistence(timeout: 5))
        if !machines.isSelected { machines.tap() }
    }

    private func openGymPage() {
        app.openTrain("Gyms")
        let gym = any("gymRow.Iron Temple")
        XCTAssertTrue(gym.waitForExistence(timeout: 10))
        gym.tap()
        XCTAssertTrue(any("scanMachine").waitForExistence(timeout: 8), "Iron Temple's page")
    }

    private func openTemplateMachines() {
        app.openTrain()
        let new = app.buttons["New Template…"].firstMatch
        reach(new)
        new.tap()
        let add = app.buttons["addTemplateExercise"]
        reach(add)
        add.tap()
        XCTAssertTrue(app.addExercisePill("Machines").waitForExistence(timeout: 5))
        XCTAssertTrue(app.addExercisePill("Machines").isSelected, "with a gym it opens on Machines")
    }

    // MARK: Add Exercise → Machines

    func testAddExerciseMachinesAreGroupedAndSearchable() {
        launch(["-uiTestDesignLiveEmpty"])
        openAddExerciseMachines()
        // The search, then Add Machine…, then the groups in the user's order.
        XCTAssertTrue(search.waitForExistence(timeout: 5))
        app.assertAddMachineIsOnTop("addMachineHere")
        XCTAssertLessThan(search.frame.maxY, app.buttons["addMachineHere"].frame.minY, "search on top")
        assertTopToBottom(["machineGroup.Chest", "machineGroup.Back", "machineGroup.Shoulders", "machineGroup.Arms",
                           "machineGroup.Legs", "machineGroup.Core", "machineGroup.Cable & multi-use",
                           "machineGroup.Other"])
        // A cable lat pulldown is a back machine; a cable station and a Smith rack are Cable & multi-use.
        toTop()
        assertTopToBottom(["machineGroup.Back", "machineOption.MG-921 Pulldown", "machineGroup.Shoulders"])
        toTop()
        assertTopToBottom(["machineGroup.Cable & multi-use", "machineOption.Dual Pulley", "machineOption.Smith Rack",
                           "machineGroup.Other", "machineOption.Grip Station"])

        // A maker: only its machines, under their groups; empty groups hide.
        find("nautilus")
        for label in ["Impact Shoulder Press", "Impact Leg Press", "Inspiration Chest Press"] {
            XCTAssertTrue(machine(label).waitForExistence(timeout: 3), label)
        }
        XCTAssertFalse(machine("MTS Chest Press").exists)
        XCTAssertFalse(any("machineGroup.Back").exists, "an empty group hides")
        XCTAssertTrue(any("machineGroup.Chest").exists && any("machineGroup.Legs").exists)
        // A typo in a long word is forgiven…
        find("hammr")
        XCTAssertTrue(machine("MTS Chest Press").waitForExistence(timeout: 3))
        XCTAssertTrue(machine("Hack Squat").exists)
        XCTAssertFalse(machine("Impact Leg Press").exists)
        // …a near miss in a short one is not.
        find("bow")
        XCTAssertTrue(any("machineNoMatch").waitForExistence(timeout: 3), "row against bow")
        XCTAssertFalse(machine("Plate-Loaded Row").exists)
        // A body part, words in any order.
        find("press chest")
        XCTAssertTrue(machine("MTS Chest Press").waitForExistence(timeout: 3))
        XCTAssertFalse(machine("Impact Leg Press").exists)

        // The search survives a switch to Exercises and back.
        app.addExercisePill("Exercises").tap()
        XCTAssertTrue(app.addExercisePill("Exercises").isSelected)
        XCTAssertFalse(search.exists, "the Exercises tab is showing")
        app.addExercisePill("Machines").tap()
        XCTAssertTrue(search.waitForExistence(timeout: 5))
        XCTAssertEqual(search.value as? String, "press chest", "kept across the tab switch")

        // Nothing found: Add Machine… opens with a maker typed there in Model.
        find("hoist")
        XCTAssertTrue(any("machineNoMatch").waitForExistence(timeout: 3))
        app.buttons["addMachineHere"].tap()
        let model = app.textFields["machineModel"]
        XCTAssertTrue(model.waitForExistence(timeout: 5), "New Machine")
        XCTAssertEqual(model.value as? String, "Hoist")
    }

    // MARK: The Equipment sheet

    func testEquipmentSheetPutsTheExercisesMachinesFirst() {
        launch(["-uiTestDesignLive"])
        let equipment = any("entryEquipment")
        XCTAssertTrue(equipment.waitForExistence(timeout: 15))
        equipment.tap()
        XCTAssertTrue(search.waitForExistence(timeout: 5), "the search is on top")
        app.assertAddMachineIsOnTop("addMachineHere")
        // The machines for the card's exercise first, then the rest by body part, each machine once.
        assertTopToBottom(["machineGroup.suggested", "machineOption.MTS Chest Press", "machineGroup.Back"])
        XCTAssertEqual(app.descendants(matching: .any).matching(identifier: "machineOption.MTS Chest Press").count, 1)
        XCTAssertTrue(machine("Inspiration Chest Press").exists)
        // Searching narrows the machines; free weights stay only when they match.
        find("nautilus")
        XCTAssertTrue(machine("Inspiration Chest Press").waitForExistence(timeout: 3))
        XCTAssertTrue(machine("Impact Leg Press").exists)
        XCTAssertFalse(machine("MTS Chest Press").exists)
        XCTAssertFalse(app.staticTexts["Barbell"].exists, "free weights hide while they do not match")
        find("barbell")
        XCTAssertTrue(app.staticTexts["Barbell"].waitForExistence(timeout: 3))
        XCTAssertFalse(app.staticTexts["Dumbbell"].exists)
        XCTAssertTrue(any("machineNoMatch").exists, "no machine is called barbell")
        // Choosing still works from a searched list: two sets are logged on the press, so the change continues in a new
        // entry on the chosen machine (D19).
        find("impact leg")
        // The lock note stays while the search hides every free weight (codex-review-04 #5).
        XCTAssertTrue(any("equipmentLockNote").exists, "a completed set locks equipment: said before the tap")
        XCTAssertFalse(app.staticTexts["Barbell"].exists)
        machine("Impact Leg Press").tap()
        XCTAssertFalse(search.waitForExistence(timeout: 2) && search.isHittable, "the sheet closed")
        let onIt = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'Impact Leg Press'"))
        XCTAssertTrue(onIt.firstMatch.waitForExistence(timeout: 5), "a card on the chosen machine")
    }

    /// codex-review-04 #4: the dumbbell slot is the movement's own dumbbell exercise (D51); a search for it keeps it.
    func testSearchKeepsTheDumbbellCounterpart() {
        launch(["-uiTestDesignLive", "-uiTestDesignBarBest"])
        app.openCard("Bench Press")
        let equipment = app.descendants(matching: .any).matching(identifier: "entryEquipment")
            .matching(NSPredicate(format: "label CONTAINS 'Barbell'")).firstMatch
        reach(equipment)
        XCTAssertTrue(equipment.exists, "the bench press card's equipment")
        equipment.tap()
        let counterpart = app.buttons["logAsCounterpart"]
        reach(counterpart)
        XCTAssertTrue(counterpart.exists && counterpart.label.contains("Dumbbell Bench Press"), counterpart.label)
        for text in ["bench", "dumbbell bench", "dumbbell"] {
            find(text)
            reach(counterpart)
            XCTAssertTrue(counterpart.exists, "“\(text)” keeps Log as Dumbbell Bench Press")
        }
        find("nautilus")
        XCTAssertTrue(machine("Impact Leg Press").waitForExistence(timeout: 3))
        XCTAssertFalse(counterpart.exists, "a search for something else hides it")
    }

    /// codex-review-04 #1: a search whose list is gone (the last machine deleted) fills nothing and narrows nothing.
    func testDeletingTheLastMachineWhileSearchingClearsTheSearch() {
        app.launchArguments = ["-uiTestReset", "-uiTestDesignSample", "-uiTestDesignGyms", "-uiTestDesignMachines"]
        app.launch()
        app.openTrain("Gyms")
        let hotel = any("gymRow.Hotel Gym")
        XCTAssertTrue(hotel.waitForExistence(timeout: 10))
        hotel.tap()
        // "chest press" would fill Exercise if it still counted (codex-review-04b #3).
        find("chest press")
        let row = any("machineRow.Chest Press")
        XCTAssertTrue(row.waitForExistence(timeout: 5), "Hotel Gym's one machine")
        row.swipeLeft()
        let delete = app.buttons["deleteMachine.Chest Press"]
        XCTAssertTrue(delete.waitForExistence(timeout: 5))
        delete.tap()
        XCTAssertTrue(app.buttons["Delete Machine"].waitForExistence(timeout: 5))
        app.buttons["Delete Machine"].tap()
        XCTAssertTrue(any("addMachine").waitForExistence(timeout: 5))
        XCTAssertFalse(search.exists, "no machines, no search")
        XCTAssertFalse(any("machineNoMatch").exists)
        let add = any("addMachine")
        reach(add)
        add.tap()
        let exercise = any("machineExercise.0")
        XCTAssertTrue(exercise.waitForExistence(timeout: 5), "New Machine")
        XCTAssertNotEqual(exercise.value as? String, "chest press", "a search nobody can see fills nothing")
        XCTAssertNotEqual(app.textFields["machineModel"].value as? String, "chest press")
        // A new machine: the search is back, empty, and the new row shows (the old text would hide it).
        exercise.tap()
        exercise.typeText("Seated Row")
        let model = app.textFields["machineModel"]
        reach(model)
        model.tap()
        model.typeText("Hotel Row")
        let dismiss = app.buttons["dismissMachineKeyboard"]
        if dismiss.waitForExistence(timeout: 2) { dismiss.tap() }
        app.buttons["saveMachine"].tap()
        XCTAssertTrue(any("machineRow.Hotel Row").waitForExistence(timeout: 8), "the new machine is listed")
        XCTAssertTrue(search.waitForExistence(timeout: 5))
        XCTAssertNotEqual(search.value as? String, "chest press", "the search starts empty")
    }

    /// codex-review-04 #1: a template's search belongs to the gym it was typed at.
    func testATemplatesSearchBelongsToItsGym() {
        launch([])
        app.openTrain("Gyms")
        app.buttons["addGym"].tap()
        let name = app.textFields["gymName"]
        XCTAssertTrue(name.waitForExistence(timeout: 5))
        name.tap()
        name.typeText("Second Gym")
        app.buttons["saveGym"].tap()
        XCTAssertTrue(any("gymRow.Second Gym").waitForExistence(timeout: 5))
        openTemplateMachines()
        find("belt squat")
        XCTAssertTrue(any("machineNoMatch").waitForExistence(timeout: 3))
        // To the gym with no machines: no search there, and Add Machine… opens empty.
        func pickGym(_ gym: String) {
            let menu = any("templateMachinesGym")
            for _ in 0..<6 where !(menu.exists && menu.isHittable) { app.swipeDown() }
            menu.tap()
            let option = app.buttons[gym].firstMatch
            XCTAssertTrue(option.waitForExistence(timeout: 5), gym)
            option.tap()
            XCTAssertTrue(any("templateMachinesGym").label.contains(gym))
        }
        pickGym("Second Gym")
        XCTAssertFalse(search.exists, "no machines, no search")
        XCTAssertFalse(any("machineNoMatch").exists)
        app.buttons["templateAddMachine"].tap()
        let exercise = any("machineExercise.0")
        XCTAssertTrue(exercise.waitForExistence(timeout: 5), "New Machine")
        XCTAssertNotEqual(exercise.value as? String, "belt squat", "the other gym's text fills nothing")
        app.buttons["Cancel"].firstMatch.tap()
        // Back at Iron Temple: the search starts empty, the whole list shows.
        pickGym("Iron Temple")
        XCTAssertTrue(search.waitForExistence(timeout: 5))
        XCTAssertNotEqual(search.value as? String, "belt squat")
        XCTAssertTrue(machine("MTS Chest Press").waitForExistence(timeout: 5))
    }

    // MARK: A template's Machines tab

    func testTemplateMachinesTabGroupsAndKeepsTheSearch() {
        launch([])
        openTemplateMachines()
        app.assertAddMachineIsOnTop("templateAddMachine")
        XCTAssertLessThan(search.frame.maxY, app.buttons["templateAddMachine"].frame.minY, "search on top")
        assertTopToBottom(["machineOption.MTS Chest Press", "machineOption.Selection Lat Pulldown",
                           "machineOption.Impact Shoulder Press", "machineOption.Eagle Arm Curl",
                           "machineOption.Impact Leg Press", "machineOption.Ab Crunch", "machineOption.Dual Pulley",
                           "machineOption.Grip Station"])
        find("technogym")
        XCTAssertTrue(machine("Selection Lat Pulldown").waitForExistence(timeout: 3))
        XCTAssertTrue(machine("Dual Pulley").exists)
        XCTAssertFalse(machine("MTS Chest Press").exists)
        app.addExercisePill("Exercises").tap()
        app.addExercisePill("Machines").tap()
        XCTAssertEqual(search.value as? String, "technogym", "kept across the tab switch")
        // A pick from the searched list adds it.
        machine("Selection Lat Pulldown").tap()
        XCTAssertEqual(machine("Selection Lat Pulldown").value as? String, "Added")
        // Nothing found: an exercise name goes to New Machine's Exercise.
        find("belt squat")
        XCTAssertTrue(any("machineNoMatch").waitForExistence(timeout: 3))
        app.buttons["templateAddMachine"].tap()
        let exercise = any("machineExercise.0")
        XCTAssertTrue(exercise.waitForExistence(timeout: 5))
        XCTAssertEqual(exercise.value as? String, "belt squat")
    }

    // MARK: The gym's page

    func testGymPageGroupsByBodyPartByDefault() {
        launch([])
        openGymPage()
        let bodyArea = any("machineGrouping.bodyArea")
        reach(bodyArea)
        XCTAssertTrue(bodyArea.isSelected, "body part is the default")
        assertTopToBottom(["machineRow.MTS Chest Press", "machineRow.Selection Lat Pulldown",
                           "machineRow.Impact Shoulder Press", "machineRow.Eagle Arm Curl",
                           "machineRow.Impact Leg Press", "machineRow.Ab Crunch", "machineRow.Dual Pulley",
                           "machineRow.Grip Station"])
        XCTAssertEqual(app.descendants(matching: .any).matching(identifier: "machineRow.Dual Pulley").count, 1,
                       "a station is listed once")
        // Under Cable & multi-use a best would be one of several exercises', unnamed: only the last use shows
        // (codex-review-04 #6). The Cable Station has history (Triceps Pushdown); Chest Press 2 under Chest keeps its best.
        let station = any("machineRow.Cable Station")
        reach(station)
        XCTAssertTrue(station.exists)
        let bestPredicate = NSPredicate(format: "label BEGINSWITH 'Best'")
        XCTAssertEqual(station.descendants(matching: .any).matching(bestPredicate).count, 0, "no unnamed best")
        // The last-used clock (its symbol's spoken name, as in the row's hierarchy).
        XCTAssertGreaterThan(station.descendants(matching: .any)
            .matching(NSPredicate(format: "label == 'Clock With A Circular Arrow'")).count, 0, "its last use stays")
        find("chest")
        let press = any("machineRow.Chest Press 2")
        XCTAssertTrue(press.waitForExistence(timeout: 3))
        XCTAssertGreaterThan(press.descendants(matching: .any).matching(bestPredicate).count, 0, "a chest machine's best")
        find("grip")
        XCTAssertTrue(any("machineRow.Grip Station").waitForExistence(timeout: 3))
        XCTAssertFalse(any("machineRow.MTS Chest Press").exists)
        // The search works in the other groupings too.
        find("leg press")
        let exercise = any("machineGrouping.exercise")
        reach(exercise)
        exercise.tap()
        XCTAssertTrue(any("machineRow.Impact Leg Press").waitForExistence(timeout: 3))
        XCTAssertFalse(any("machineRow.MTS Chest Press").exists)
        find("zzz")
        XCTAssertTrue(any("machineNoMatch").waitForExistence(timeout: 3))
    }

    // MARK: Captures

    func testCaptureListsLightDefault() { captureLists(appearance: "light", large: false) }
    func testCaptureListsLightAccessibility() { captureLists(appearance: "light", large: true) }
    func testCaptureListsDarkDefault() { captureLists(appearance: "dark", large: false) }
    func testCaptureListsDarkAccessibility() { captureLists(appearance: "dark", large: true) }

    private func captureLists(appearance: String, large: Bool) {
        launch(["-uiTestDesignLive"], large: large, appearance: appearance)
        // The Equipment sheet first: the card it opens from is at the top of the workout.
        let equipment = any("entryEquipment")
        XCTAssertTrue(equipment.waitForExistence(timeout: 10))
        equipment.tap()
        XCTAssertTrue(search.waitForExistence(timeout: 5))
        shoot("equipment-1-top")
        find("cable")
        shoot("equipment-2-cable")
        app.buttons["Done"].firstMatch.tap()

        openAddExerciseMachines()
        XCTAssertTrue(search.waitForExistence(timeout: 5))
        shoot("add-exercise-1-top")
        reach(machine("Grip Station"))
        shoot("add-exercise-2-end")
        find("hammer")
        shoot("add-exercise-3-hammer")
        find("hoist")
        XCTAssertTrue(any("machineNoMatch").waitForExistence(timeout: 3))
        shoot("add-exercise-4-nothing")

        launch([], large: large, appearance: appearance)
        openTemplateMachines()
        XCTAssertTrue(search.waitForExistence(timeout: 5))
        shoot("template-1-top")
        find("nautilus")
        shoot("template-2-nautilus")

        launch([], large: large, appearance: appearance)
        openGymPage()
        // The top of the groups: the search under the grouping (at AccessibilityL the grouping is a menu, codex-review-04 #9).
        reach(search)
        XCTAssertTrue(search.isHittable)
        shoot("gym-1-groups")
        reach(any("machineRow.Grip Station"))
        shoot("gym-2-end")
        find("chest")
        shoot("gym-3-chest")
    }
}
