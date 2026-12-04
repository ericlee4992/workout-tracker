import XCTest

/// UI redesign (D54) — the review surface: one test per screen, each built
/// with the existing fixtures and ending in a named screenshot. Run on
/// `main` first for the "before" set, then on each ticket for the "after".
/// The tests assert only what they need to reach the screen.
final class RedesignScreenshotUITests: XCTestCase {
    private var app: XCUIApplication!
    private let gymName = "Iron Temple"
    private let machineLabel = "Chest Press"
    private let exerciseName = "Seated Chest Press"

    override func setUp() {
        super.setUp()
        continueAfterFailure = false
        app = XCUIApplication()
    }

    private func launch(_ arguments: [String] = [], env: [String: String] = [:]) {
        app.launchArguments = ["-uiTestReset"] + arguments
        app.launchEnvironment = env
        app.launch()
    }

    private func shoot(_ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    func testCardioStartChoicesDefault() { captureCardioStartChoices(large: false) }
    func testCardioStartChoicesAccessibility() { captureCardioStartChoices(large: true) }

    private func captureCardioStartChoices(large: Bool) {
        launch(large ? ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"] : [])
        app.openTrain()
        let lifting = app.trainStartButton("startEmptyWorkout")
        let cardio = app.trainStartButton("startCardio")
        XCTAssertTrue(lifting.waitForExistence(timeout: 5))
        XCTAssertTrue(cardio.isHittable)
        XCTAssertEqual(lifting.frame.height, cardio.frame.height, accuracy: 1)
        if large {
            XCTAssertEqual(lifting.frame.minX, cardio.frame.minX, accuracy: 1)
            XCTAssertLessThanOrEqual(lifting.frame.maxY, cardio.frame.minY)
        } else {
            XCTAssertEqual(lifting.frame.midY, cardio.frame.midY, accuracy: 1)
            XCTAssertLessThan(lifting.frame.maxX, cardio.frame.minX)
        }
        shoot("redesign-cardio-start-\(large ? "axl" : "default")")
    }

    func testUnitSystemDefault() { captureUnitSystem(large: false) }
    func testUnitSystemAccessibility() { captureUnitSystem(large: true) }

    private func captureUnitSystem(large: Bool) {
        launch(["-uiTestHeartRate"] + (large ? ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"] : []))
        app.openTrain()
        app.openProfileSettings()  // S6: Profile → Preferences
        selectUnitSystem("Metric")
        shoot("unit-settings-metric-\(large ? "axl" : "default")")
        selectUnitSystem("U.S. customary")
        shoot("unit-settings-us-\(large ? "axl" : "default")")
        selectUnitSystem("Metric")
        app.openTrain()  // S2: Profile is a tab (no Back)
        app.trainStartButton("startCardio").tap()
        anyElement("cardioActivity.indoorRun").tap()
        app.buttons["startSelectedCardio"].tap()
        XCTAssertTrue(anyElement("cardioTimer").waitForExistence(timeout: 10))
        XCTAssertTrue(labelled(" km").waitForExistence(timeout: 10))
        app.buttons["minimizeWorkout"].tap()
        app.openProfileSettings()
        selectUnitSystem("U.S. customary")
        app.openTrain()  // S2: Profile is a tab (no Back)
        let resume = anyElement("resumeWorkout")
        XCTAssertTrue(resume.waitForExistence(timeout: 10))
        resume.tap()
        XCTAssertTrue(labelled(" km").waitForExistence(timeout: 10), "Current activity retains its chosen unit")
        app.buttons["endCardio"].tap()
        let add = app.buttons["addCardio"]
        for _ in 0..<6 { guard !add.exists || !add.isHittable else { break }; app.swipeUp() }
        add.tap()
        let cycle = anyElement("cardioActivity.indoorCycle")
        XCTAssertTrue(cycle.waitForExistence(timeout: 5))
        cycle.tap()
        app.buttons["startSelectedCardio"].tap()
        XCTAssertTrue(anyElement("cardioTimer").waitForExistence(timeout: 10))
        XCTAssertTrue(labelled("mi/h").waitForExistence(timeout: 10))
        revealCardioSpeedUnit()
        shoot("unit-cardio-us-\(large ? "axl" : "default")")
    }

    /// An element whose label contains `text` (a cardio figure is one element: label, value, unit).
    private func labelled(_ text: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
    }

    private func revealCardioSpeedUnit() {
        let speedUnit = labelled("mi/h")
        func visible() -> Bool {
            guard speedUnit.exists && speedUnit.isHittable else { return false }
            return speedUnit.frame.minY > 120
                && speedUnit.frame.maxY < app.buttons["cardioPauseResume"].frame.minY
        }
        // A full swipe can skip the live metrics and land on an older segment at AXL.
        // Scroll in small steps until this value is actually above the pinned controls.
        for _ in 0..<8 { guard !visible() else { break };
            let down = speedUnit.exists && speedUnit.frame.minY < 120
            let from = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: down ? 0.4 : 0.6))
            let to = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: down ? 0.6 : 0.4))
            from.press(forDuration: 0.05, thenDragTo: to)
        }
        XCTAssertTrue(visible(), "New cycling speed uses the U.S. unit above the controls")
    }

    /// Floodlight ticket 09: the unit preference is two tiles (`appUnitPreference.<raw>`).
    private func selectUnitSystem(_ title: String) {
        let tile = app.buttons["appUnitPreference.\(title == "Metric" ? "metric" : "usCustomary")"]
        XCTAssertTrue(tile.waitForExistence(timeout: 5))
        if !tile.isSelected { tile.tap() }
        let selected = XCTNSPredicateExpectation(predicate: NSPredicate(format: "selected == true"), object: tile)
        XCTAssertEqual(XCTWaiter.wait(for: [selected], timeout: 5), .completed)
    }

    // MARK: - Screens

    /// Active workout with a live heart-rate feed, one set completed (rest
    /// bar showing) and a second set waiting; then the finish summary.
    func test02_activeWorkoutAndFinish() {
        launch(["-uiTestHeartRate"])
        createGym()
        addMachine()
        startEmptyWorkout()
        let addByMachine = app.buttons["addExercise"]
        XCTAssertTrue(addByMachine.waitForExistence(timeout: 10))
        addByMachine.tap()
        // Ticket 22: Add by Machine is the Add Exercise sheet's Machines tab.
        XCTAssertTrue(app.buttons["Machines"].waitForExistence(timeout: 5))
        app.buttons["Machines"].tap()
        let option = anyElement("machineOption.\(machineLabel)")
        XCTAssertTrue(option.waitForExistence(timeout: 5))
        option.tap()
        XCTAssertTrue(app.staticTexts[exerciseName].waitForExistence(timeout: 5))
        logSet(weight: "60", reps: "10")
        app.buttons["addSet"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Rest"].waitForExistence(timeout: 5) || app.buttons["Skip"].waitForExistence(timeout: 5))
        shoot("redesign-02-active-workout")

        app.buttons["finishWorkout"].tap()
        XCTAssertTrue(app.buttons["finishedDone"].waitForExistence(timeout: 10))
        shoot("redesign-03-finish-summary")
        captureFinishSummaryRemainder(prefix: "redesign-03-finish-summary")
    }

    /// Ticket 11 (codex-review-11b): the same fixture and state as
    /// `test02_activeWorkoutAndFinish` at AccessibilityL — the entry card
    /// without its muscle icon, the rest bar showing.
    func test02_activeWorkoutLargeText() {
        app.launchArguments = ["-uiTestReset", "-uiTestHeartRate",
                               "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"]
        app.launch()
        createGym()
        addMachine()
        startEmptyWorkout()
        let addByMachine = app.buttons["addExercise"]
        XCTAssertTrue(addByMachine.waitForExistence(timeout: 10))
        addByMachine.tap()
        // Ticket 22: Add by Machine is the Add Exercise sheet's Machines tab.
        XCTAssertTrue(app.buttons["Machines"].waitForExistence(timeout: 5))
        app.buttons["Machines"].tap()
        let option = anyElement("machineOption.\(machineLabel)")
        XCTAssertTrue(option.waitForExistence(timeout: 5))
        option.tap()
        XCTAssertTrue(app.staticTexts[exerciseName].waitForExistence(timeout: 5))
        logSet(weight: "60", reps: "10")
        app.buttons["addSet"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Rest"].waitForExistence(timeout: 5) || app.buttons["Skip"].waitForExistence(timeout: 5))
        // Back to the top so the header (ticket 16) is on record, then the card.
        app.swipeDown()
        app.swipeDown()
        shoot("redesign-02-active-workout-axl")
        // The rest of the card and the footer (codex-review-16): scroll until
        // Add Exercise sits above the pinned rest bar, shooting the set rows on
        // the way.
        app.swipeUp()
        shoot("redesign-02-active-workout-axl-2")
        let add = app.buttons["addExercise"]
        let restLabel = app.staticTexts["Rest"]
        for _ in 0..<6 { guard !(add.exists && add.isHittable && add.frame.maxY < restLabel.frame.minY) else { break }; app.swipeUp() }
        XCTAssertTrue(add.exists && add.isHittable, "Add Exercise reachable at AccessibilityL")
        XCTAssertLessThan(add.frame.maxY, restLabel.frame.minY, "Add Exercise clear of the pinned rest bar")
        shoot("redesign-02-active-workout-axl-3")
    }

    /// The same receipt fixture at AccessibilityL (the first accessibility
    /// size): capture the entire summary, including all six reordered tiles.
    func test03_finishSummaryLargeText() {
        app.launchArguments = ["-uiTestReset", "-uiTestHeartRate",
                               "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"]
        app.launch()
        createGym()
        addMachine()
        startEmptyWorkout()
        let addByMachine = app.buttons["addExercise"]
        XCTAssertTrue(addByMachine.waitForExistence(timeout: 10))
        addByMachine.tap()
        // Ticket 22: Add by Machine is the Add Exercise sheet's Machines tab.
        XCTAssertTrue(app.buttons["Machines"].waitForExistence(timeout: 5))
        app.buttons["Machines"].tap()
        let option = anyElement("machineOption.\(machineLabel)")
        XCTAssertTrue(option.waitForExistence(timeout: 5))
        option.tap()
        logSet(weight: "60", reps: "10")
        app.buttons["finishWorkout"].tap()
        XCTAssertTrue(app.buttons["finishedDone"].waitForExistence(timeout: 10))
        shoot("redesign-03-finish-summary-axl")
        captureFinishSummaryRemainder(prefix: "redesign-03-finish-summary-axl")
    }

    /// The Start tab with a gym chosen and a workout in progress (resume banner).
    func test04_start() {
        launch()
        createGym()
        startEmptyWorkout()
        XCTAssertTrue(app.buttons["minimizeWorkout"].waitForExistence(timeout: 10))
        app.buttons["minimizeWorkout"].tap()
        XCTAssertTrue(anyElement("resumeWorkout").waitForExistence(timeout: 5))
        shoot("redesign-04-start")
    }

    /// The Start tab at the default size with a five-exercise template, no
    /// gym (ticket 10): the capsule, the gym card, the template grid — the
    /// same state `test04_startLargeText` captures at AccessibilityL.
    func test04_startTemplates() {
        launch()
        app.openTrain()
        let newTemplate = app.buttons["New Template…"]
        XCTAssertTrue(newTemplate.waitForExistence(timeout: 10))
        newTemplate.tap()
        let field = app.textFields["Template name"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        // Return dismisses the keyboard: with it up, the swipes that bring
        // the lower options into the lazy List land on the keys.
        field.typeText("Full Session\n")
        app.addTemplateExercises(["Abdominal Crunch", "Assisted Dip", "Assisted Pull-Up", "Back Extension", "Belt Squat"])
        app.buttons["Save"].tap()
        XCTAssertTrue(anyElement("templateTile.Full Session").waitForExistence(timeout: 5))
        shoot("redesign-04-start-templates")
        // Ticket 11: the tile opens the template — its exercises, then Start.
        anyElement("templateTile.Full Session").tap()
        XCTAssertTrue(anyElement("startTemplate").waitForExistence(timeout: 5))
        XCTAssertTrue(anyElement("templateExercise.Belt Squat").exists)
        shoot("redesign-04-template-detail")
    }

    /// The Start tab at AccessibilityL with a five-exercise template
    /// (ticket 08, codex-review-08): the icon strip wraps, Start sits under
    /// the text, nothing leaves the card.
    func test04_startLargeText() {
        app.launchArguments = ["-uiTestReset",
                               "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"]
        app.launch()
        app.openTrain()
        let newTemplate = app.buttons["New Template…"]
        XCTAssertTrue(newTemplate.waitForExistence(timeout: 10))
        newTemplate.tap()
        let field = app.textFields["Template name"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        // Return dismisses the keyboard: with it up, the swipes that bring
        // the lower options into the lazy List land on the keys.
        field.typeText("Full Session\n")
        app.addTemplateExercises(["Abdominal Crunch", "Assisted Dip", "Assisted Pull-Up", "Back Extension", "Belt Squat"])
        app.buttons["Save"].tap()
        XCTAssertTrue(anyElement("templateTile.Full Session").waitForExistence(timeout: 5))
        shoot("redesign-04-start-axl")
        // The blocks under the fold — New Template and Ask AI — on record too
        // (ios-design step 6). The Floodlight redesign dropped the "Machines
        // resolve…" caption; the template detail now names each row's machine.
        // A tile half under the tab bar still counts as hittable, so scroll
        // unconditionally, then make sure the last make row is on screen.
        app.swipeUp()
        let ask = app.buttons["askAIRoutine"]
        for _ in 0..<4 { guard !(ask.exists && ask.isHittable) else { break }; app.swipeUp() }
        XCTAssertTrue(ask.exists && ask.isHittable, "Ask AI for Templates reachable at AccessibilityL")
        XCTAssertLessThanOrEqual(ask.frame.maxY, app.tabBars.firstMatch.frame.minY, "clear of the tab bar")
        shoot("redesign-04-start-axl-2")
        // Ticket 11: the same template opened, at AccessibilityL.
        for _ in 0..<4 { guard !app.buttons["templateTile.Full Session"].isHittable else { break }; app.swipeDown() }
        anyElement("templateTile.Full Session").tap()
        XCTAssertTrue(anyElement("startTemplate").waitForExistence(timeout: 5))
        shoot("redesign-04-template-detail-axl")
        // A row half under the capsule counts as hittable (ticket 10's
        // lesson), so scroll unconditionally: the list's end clears the
        // pinned capsule.
        app.swipeUp()
        app.swipeUp()
        XCTAssertTrue(anyElement("templateExercise.Belt Squat").exists, "the last exercise reachable at AccessibilityL")
        shoot("redesign-04-template-detail-axl-2")
    }

    /// Ticket 11 (codex-review-11): the seeded six-exercise template — five
    /// families and a superset pair — as a tile and opened, at the default
    /// size; `test04_templateFixtureLargeText` is the same at AccessibilityL.
    func test04_templateFixture() {
        launch(["-uiTestTemplate"])
        app.openTrain()
        let tile = anyElement("templateTile.Whole Body")
        XCTAssertTrue(tile.waitForExistence(timeout: 10))
        shoot("redesign-04-start-fixture")
        tile.tap()
        XCTAssertTrue(anyElement("startTemplate").waitForExistence(timeout: 5))
        XCTAssertTrue(anyElement("templateExercise.Abdominal Crunch").exists)
        shoot("redesign-04-template-detail-fixture")
    }

    func test04_templateFixtureLargeText() {
        app.launchArguments = ["-uiTestReset", "-uiTestTemplate",
                               "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"]
        app.launch()
        app.openTrain()
        let tile = anyElement("templateTile.Whole Body")
        XCTAssertTrue(tile.waitForExistence(timeout: 10))
        // The tile sits under the capsule at this size: scroll it up first.
        for _ in 0..<4 { guard !tile.isHittable else { break }; app.swipeUp() }
        shoot("redesign-04-start-fixture-axl")
        tile.tap()
        XCTAssertTrue(anyElement("startTemplate").waitForExistence(timeout: 5))
        shoot("redesign-04-template-detail-fixture-axl")
        app.swipeUp()
        app.swipeUp()
        XCTAssertTrue(anyElement("templateExercise.Abdominal Crunch").exists, "the last exercise reachable at AccessibilityL")
        shoot("redesign-04-template-detail-fixture-axl-2")
    }

    /// The live state at AccessibilityL — the same fixture as `test04_start`:
    /// the two-line Resume capsule must hold.
    func test04_startLiveLargeText() {
        app.launchArguments = ["-uiTestReset",
                               "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"]
        app.launch()
        createGym()
        startEmptyWorkout()
        XCTAssertTrue(app.buttons["minimizeWorkout"].waitForExistence(timeout: 10))
        app.buttons["minimizeWorkout"].tap()
        XCTAssertTrue(anyElement("resumeWorkout").waitForExistence(timeout: 5))
        shoot("redesign-04-start-live-axl")
    }

    /// Settings behind the gear on the Workout tab (ticket 05).
    func test05_settings() {
        launch()
        app.openProfile()
        XCTAssertTrue(anyElement("heartRateZonesSettings").waitForExistence(timeout: 5))
        shoot("redesign-05-settings")
    }

    /// History list, the calendar, a workout's detail and the progress chart,
    /// all from the chart fixture (four weeks of one exercise).
    func test05_history() {
        launch(["-uiTestChartHistory"])
        app.tabBars.buttons["History"].tap()
        XCTAssertTrue(anyElement("historyWorkoutRow").waitForExistence(timeout: 10))
        shoot("redesign-05-history")
        app.buttons["historyCalendar"].tap()
        XCTAssertTrue(anyElement("historyCalendarSheet").waitForExistence(timeout: 5))
        shoot("redesign-05-calendar")
        app.buttons["closeCalendar"].tap()
        anyElement("historyWorkoutRow").tap()
        XCTAssertTrue(anyElement("historySetLine").waitForExistence(timeout: 5))
        shoot("redesign-05-detail")

        app.openTrain("Exercises")
        let row = app.exercisesTabRow(exerciseName)
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        row.press(forDuration: 1.0)
        let progress = app.buttons["Progress…"].firstMatch
        XCTAssertTrue(progress.waitForExistence(timeout: 5))
        progress.tap()
        XCTAssertTrue(anyElement("progressChart").waitForExistence(timeout: 10))
        shoot("redesign-05-chart")
    }

    /// The History list and a workout's detail at AccessibilityL (ticket 06,
    /// codex-review-06): the day tile must grow with its text, the entry
    /// header wrap rather than clip. The chart fixture has a two-digit day
    /// (Aug 31) in its second month.
    func test05_historyLargeText() {
        app.launchArguments = ["-uiTestReset", "-uiTestChartHistory",
                               "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"]
        app.launch()
        app.tabBars.buttons["History"].tap()
        XCTAssertTrue(anyElement("historyWorkoutRow").waitForExistence(timeout: 10))
        shoot("redesign-05-history-axl")
        anyElement("historyWorkoutRow").tap()
        XCTAssertTrue(app.buttons["historyWorkoutName"].waitForExistence(timeout: 10))
        shoot("redesign-05-detail-axl")
        // The exercises sit under the hero and tiles; the lazy list builds them once scrolled.
        let setLine = anyElement("historySetLine")
        for _ in 0..<8 { guard !setLine.exists else { break }; app.swipeUp() }
        XCTAssertTrue(setLine.waitForExistence(timeout: 5))
        shoot("redesign-05-detail-axl-sets")
    }

    /// A finished hour with a full heart-rate series, in History.
    func test05_historyHeartRate() {
        launch(["-uiTestHeartRateHistory"])
        app.tabBars.buttons["History"].tap()
        let row = anyElement("historyWorkoutRow")
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        row.tap()
        XCTAssertTrue(anyElement("heartRateChart").waitForExistence(timeout: 10))
        shoot("redesign-05-detail-heart-rate")
        // Ticket 14: the zones card under the graph.
        app.swipeUp()
        XCTAssertTrue(anyElement("historyZoneCard").waitForExistence(timeout: 5))
        shoot("redesign-05-detail-heart-rate-zones")
    }

    /// The same fixture at AccessibilityL: the graph, then the zones card.
    func test05_historyHeartRateLargeText() {
        app.launchArguments = ["-uiTestReset", "-uiTestHeartRateHistory",
                               "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"]
        app.launch()
        app.tabBars.buttons["History"].tap()
        let row = anyElement("historyWorkoutRow")
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        row.tap()
        XCTAssertTrue(app.buttons["historyWorkoutName"].waitForExistence(timeout: 10))
        let section = anyElement("historyHeartRateSection")
        for _ in 0..<8 { guard !section.exists else { break }; app.swipeUp() }
        XCTAssertTrue(section.waitForExistence(timeout: 5))
        let chart = anyElement("heartRateChart")
        for _ in 0..<3 { guard !(chart.exists && chart.isHittable) else { break }; app.swipeUp() }
        XCTAssertTrue(chart.waitForExistence(timeout: 10))
        shoot("redesign-05-detail-heart-rate-axl")
        let zones = anyElement("historyZoneCard")
        for _ in 0..<4 { guard !zones.exists else { break }; app.swipeUp() }
        XCTAssertTrue(zones.exists, "the zones card reachable at AccessibilityL")
        // A card half under the tab bar counts as hittable (ticket 10's
        // lesson): scroll until its last row is on screen.
        let lastRow = app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'Zone 3'")).firstMatch
        for _ in 0..<4 { guard !(lastRow.exists && lastRow.isHittable) else { break }; app.swipeUp() }
        // The condition the loop was after, asserted (codex-review-14): the
        // last row hittable AND clear of the tab bar, so the capture is whole.
        XCTAssertTrue(lastRow.exists && lastRow.isHittable, "the last zone row visible at AccessibilityL")
        XCTAssertLessThan(lastRow.frame.maxY, app.tabBars.firstMatch.frame.minY, "the last zone row clear of the tab bar")
        shoot("redesign-05-detail-heart-rate-zones-axl")
    }

    /// The Gyms tab, a gym's detail, and the Exercises tab (Settings left the Gyms list in ticket 05).
    func test06_gymsAndExercises() {
        launch()
        createGym()
        addMachine()
        shoot("redesign-06-gym-detail")
        // Back, not the gym page's Edit Gym… pencil (Floodlight ticket 06 put it in the bar).
        app.navigationBars.buttons.matching(NSPredicate(format: "identifier != 'editGym'")).firstMatch.tap()
        XCTAssertTrue(anyElement("gymRow.\(gymName)").waitForExistence(timeout: 5))
        shoot("redesign-06-gyms")
        app.openTrain("Exercises")
        XCTAssertTrue(app.textFields["exerciseSearch"].waitForExistence(timeout: 10))
        shoot("redesign-07-exercises")
    }

    /// A gym's detail and the Gyms list at AccessibilityL (ticket 07,
    /// codex-review-07): the machine's model must stay whole — a caption
    /// there, not the chip — and the gym card's chips must not clip.
    func test06_gymsLargeText() {
        app.launchArguments = ["-uiTestReset",
                               "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"]
        app.launch()
        createGym()
        addMachine()
        XCTAssertTrue(anyElement("machineRow.\(machineLabel)").waitForExistence(timeout: 10))
        shoot("redesign-06-gym-detail-axl")
        // Back, not the gym page's Edit Gym… pencil (Floodlight ticket 06 put it in the bar).
        app.navigationBars.buttons.matching(NSPredicate(format: "identifier != 'editGym'")).firstMatch.tap()
        XCTAssertTrue(anyElement("gymRow.\(gymName)").waitForExistence(timeout: 5))
        shoot("redesign-06-gyms-axl")
    }

    /// The Exercises tab and the mid-workout exercise picker at AccessibilityL
    /// (ticket 08): icon, name, body area and tag chips must wrap, not clip.
    func test07_exercisesLargeText() {
        app.launchArguments = ["-uiTestReset",
                               "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"]
        app.launch()
        app.openTrain("Exercises")
        XCTAssertTrue(app.textFields["exerciseSearch"].waitForExistence(timeout: 10))
        shoot("redesign-07-exercises-axl")
    }

    /// Empty states: History and Gyms on a fresh store.
    func test08_emptyStates() {
        launch()
        app.tabBars.buttons["History"].tap()
        XCTAssertTrue(app.staticTexts["No workouts yet"].waitForExistence(timeout: 10))
        shoot("redesign-08-empty-history")
        app.openTrain("Gyms")
        XCTAssertTrue(app.buttons["addGym"].waitForExistence(timeout: 5))
        shoot("redesign-08-empty-gyms")
        app.openTrain()
        XCTAssertTrue(app.trainStartButton("startEmptyWorkout").waitForExistence(timeout: 5))
        shoot("redesign-01-root")
    }

    // MARK: - Helpers (mirroring CoreLoopUITests)

    /// Record each viewport so a jump to the last tile cannot skip the
    /// middle tiles. The last tile is now max HR, not volume (ticket 17).
    private func captureFinishSummaryRemainder(prefix: String) {
        let maximum = anyElement("summaryMaxHR")
        let exercise = anyElement("summaryExercise")
        var sawMaximum = maximum.exists && maximum.isHittable
        for index in 1...10 {
            if exercise.exists && exercise.isHittable && exercise.frame.maxY < app.frame.maxY - 40 { break }
            app.swipeUp()
            sawMaximum = sawMaximum || (maximum.exists && maximum.isHittable)
            shoot("\(prefix)-scroll-\(index)")
        }
        XCTAssertTrue(sawMaximum, "the final metric is reachable")
        XCTAssertTrue(exercise.exists && exercise.isHittable, "exercise summary is reachable")
        XCTAssertLessThan(exercise.frame.maxY, app.frame.maxY - 40, "the exercise summary is fully in view")
    }

    /// A lazy List materialises rows near the viewport only: an option below
    /// the fold is not in the hierarchy until the list scrolls. Scroll
    /// (bounded) until it exists and is hittable, then tap.
    private func anyElement(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: identifier).firstMatch
    }

    private func createGym() {
        app.openTrain("Gyms")
        app.buttons["addGym"].tap()
        let name = app.textFields["gymName"]
        XCTAssertTrue(name.waitForExistence(timeout: 5))
        name.tap()
        _ = app.keyboards.firstMatch.waitForExistence(timeout: 3)
        name.typeText(gymName)
        app.buttons["saveGym"].tap()
        XCTAssertTrue(anyElement("gymRow.\(gymName)").waitForExistence(timeout: 5))
    }

    private func addMachine() {
        anyElement("gymRow.\(gymName)").tap()
        let add = app.buttons["addMachine"]
        XCTAssertTrue(add.waitForExistence(timeout: 5))
        add.tap()
        // D96: New Machine is an exercise and a Model; the Model is the machine's label.
        XCTAssertTrue(app.buttons["saveMachine"].waitForExistence(timeout: 5), "New Machine")
        typeMachineField(exerciseName, into: "machineExercise.0")
        typeMachineField(machineLabel, into: "machineModel")
        app.buttons["saveMachine"].tap()
        XCTAssertTrue(anyElement("machineRow.\(machineLabel)").waitForExistence(timeout: 5))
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
        let picker = anyElement("gymPicker")
        XCTAssertTrue(picker.waitForExistence(timeout: 5))
        if !picker.label.contains(gymName) {
            picker.tap()
            let option = app.buttons[gymName].firstMatch
            XCTAssertTrue(option.waitForExistence(timeout: 5))
            option.tap()
        }
        app.trainStartButton("startEmptyWorkout").tap()
        XCTAssertTrue(app.buttons["finishWorkout"].waitForExistence(timeout: 10))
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
}
