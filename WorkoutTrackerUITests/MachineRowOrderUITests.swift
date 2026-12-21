import XCTest

/// Scan unknown machine 02 (D98): a machine added the D96 way with one exercise reads "<exercise>" over "<Model>" in
/// Add Exercise → Machines, the Equipment sheet, the gym's machine list and the workout card's pill; a several-exercise
/// one ("Hammer Strength": Lat Pulldown, Seated Row) and the catalog machines read as before. On the design sample's
/// live Push Day with `-uiTestDesignTypedMachines` ("Hammer": Leg Extension; "Nautilus": Machine Shoulder Press, which
/// the live shoulder press is on). Captures light/dark × Default/AccessibilityL.
final class MachineRowOrderUITests: XCTestCase {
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
                               "-uiTestDesignTypedMachines", "-appearance", appearance]
        if large { app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"] }
        app.launch()
        XCTAssertTrue(any("entryTitle.Seated Chest Press").waitForExistence(timeout: 20), "the live workout opens")
    }

    private func scroll(to element: XCUIElement, limit: Int = 12) {
        for _ in 0..<limit {
            if element.exists && element.isHittable && element.frame.maxY < app.frame.maxY - 160 { return }
            app.swipeUp()
            Thread.sleep(forTimeInterval: 0.4)
        }
    }

    /// `top` is drawn above `bottom` inside `row` (both texts present).
    private func assertReads(_ row: XCUIElement, _ top: String, over bottom: String,
                             file: StaticString = #filePath, line: UInt = #line) {
        let upper = row.staticTexts[top].firstMatch, lower = row.staticTexts[bottom].firstMatch
        XCTAssertTrue(upper.exists, "\(top) in the row", file: file, line: line)
        XCTAssertTrue(lower.exists, "\(bottom) in the row", file: file, line: line)
        XCTAssertLessThan(upper.frame.midY, lower.frame.midY, "\(top) over \(bottom)", file: file, line: line)
    }

    /// A text in the Equipment sheet (below its bar), never the card behind it.
    private func sheetText(_ label: String) -> XCUIElement? {
        let bar = app.navigationBars["Equipment"].firstMatch
        guard bar.exists else { return nil }
        return app.staticTexts.matching(NSPredicate(format: "label == %@", label)).allElementsBoundByIndex
            .first { $0.isHittable && $0.frame.minY > bar.frame.maxY && $0.frame.maxY < app.frame.maxY - 40 }
    }

    /// Drags the Equipment sheet's list (the first drag lifts the sheet to full height) until `label` shows in it.
    @discardableResult
    private func revealInSheet(_ label: String) -> XCUIElement? {
        for _ in 0..<12 {
            if let found = sheetText(label) { return found }
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.85))
                .press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.55)))
            Thread.sleep(forTimeInterval: 0.4)
        }
        return sheetText(label)
    }

    /// The live shoulder press card's machine pill.
    private var shoulderPill: XCUIElement {
        app.descendants(matching: .any).matching(identifier: "entryEquipment")
            .matching(NSPredicate(format: "label CONTAINS 'Nautilus'")).firstMatch
    }

    func testTheCardPillReadsExerciseOverModel() {
        launch()
        app.openCard("Machine Shoulder Press") // folded at the start (D100)
        let pill = shoulderPill
        scroll(to: pill)
        XCTAssertTrue(pill.waitForExistence(timeout: 5))
        let label = pill.label
        let exercise = label.range(of: "Machine Shoulder Press"), model = label.range(of: "Nautilus")
        XCTAssertNotNil(exercise, label)
        XCTAssertTrue(exercise.map { e in model.map { e.lowerBound < $0.lowerBound } ?? false } ?? false,
                      "VoiceOver reads the exercise, then the model: \(label)")
    }

    func testAddExerciseMachinesAndTheEquipmentSheetReadTheNewOrder() {
        launch()
        // The Equipment sheet from the shoulder press card.
        app.openCard("Machine Shoulder Press") // folded at the start (D100)
        let pill = shoulderPill
        scroll(to: pill)
        pill.tap()
        XCTAssertTrue(app.navigationBars["Equipment"].waitForExistence(timeout: 5))
        let nautilus = revealInSheet("Nautilus")
        XCTAssertNotNil(nautilus, "the Nautilus row in the Equipment sheet")
        let over = nautilus.flatMap { row in
            app.staticTexts.matching(NSPredicate(format: "label == 'Machine Shoulder Press'")).allElementsBoundByIndex
                .first { abs($0.frame.minX - row.frame.minX) < 4 && $0.frame.maxY <= row.frame.minY + 2
                         && row.frame.minY - $0.frame.maxY < 40 }
        }
        XCTAssertNotNil(over, "Machine Shoulder Press over Nautilus in the Equipment sheet's row")
        app.buttons["Done"].firstMatch.tap()

        // Add Exercise → Machines.
        let add = app.buttons["addExercise"]
        scroll(to: add)
        add.tap()
        XCTAssertTrue(app.buttons["Machines"].waitForExistence(timeout: 5))
        app.buttons["Machines"].tap()
        // D102: by body part — the station (Lat Pulldown, Seated Row) under Back, then Leg Extension / Hammer under Legs.
        let station = any("machineOption.Hammer Strength")
        scroll(to: station)
        assertReads(station, "Hammer Strength", over: "Lat Pulldown, Seated Row")
        let hammer = any("machineOption.Hammer")
        scroll(to: hammer)
        XCTAssertTrue(hammer.waitForExistence(timeout: 5), "the typed machine keeps its id (its label)")
        assertReads(hammer, "Leg Extension", over: "Hammer")
        let legPress = any("machineOption.Leg Press")
        scroll(to: legPress)
        assertReads(legPress, "Leg Press", over: "Life Fitness Plate Loaded Linear Leg Press")
        // A one-exercise row adds its exercise on a tap (the row reads what it does).
        for _ in 0..<12 { guard !(hammer.exists && hammer.isHittable) else { break }; app.swipeDown() }
        hammer.tap()
        XCTAssertTrue(any("entryTitle.Leg Extension").waitForExistence(timeout: 8), "Leg Extension added on Hammer")
    }

    /// codex-review-02 #2: switching the card to another one-exercise machine re-reads the pill — the new machine's own
    /// exercise (Leg Extension) over its Model, though the entry is the shoulder press.
    func testSwitchingTheMachineRereadsThePill() {
        launch()
        app.openCard("Machine Shoulder Press") // folded at the start (D100)
        let pill = shoulderPill
        scroll(to: pill)
        pill.tap()
        XCTAssertTrue(app.navigationBars["Equipment"].waitForExistence(timeout: 5))
        let hammer = revealInSheet("Hammer")
        XCTAssertNotNil(hammer, "Leg Extension / Hammer in the Equipment sheet")
        hammer?.tap()
        // Choosing a machine closes the sheet; Done only if it stayed.
        if !app.navigationBars["Equipment"].waitForNonExistence(timeout: 3) { app.buttons["Done"].firstMatch.tap() }
        let onHammer = app.descendants(matching: .any).matching(identifier: "entryEquipment")
            .matching(NSPredicate(format: "label CONTAINS 'Hammer' AND NOT label CONTAINS 'Hammer Strength'")).firstMatch
        XCTAssertTrue(onHammer.waitForExistence(timeout: 8), "the shoulder press is on Hammer")
        let label = onHammer.label
        let exercise = label.range(of: "Leg Extension"), model = label.range(of: "Hammer")
        XCTAssertTrue(exercise.map { e in model.map { e.lowerBound < $0.lowerBound } ?? false } ?? false,
                      "the new machine's exercise, then its Model: \(label)")
        XCTAssertFalse(label.contains("Nautilus") || label.contains("Machine Shoulder Press"), "nothing of the old pill: \(label)")
    }

    func testTheGymListReadsTheNewOrder() {
        launch()
        any("minimizeWorkout").tap()
        app.openTrain("Gyms")
        let iron = any("gymRow.Iron Temple")
        XCTAssertTrue(iron.waitForExistence(timeout: 10))
        iron.tap()
        let row = any("machineRow.Hammer")
        for _ in 0..<10 { guard !(row.exists && row.isHittable) else { break }; app.swipeUp() }
        assertReads(row, "Leg Extension", over: "Hammer")
    }

    // MARK: Captures

    func testCaptureLightDefault() { capture(appearance: "light", large: false) }
    func testCaptureLightAccessibility() { capture(appearance: "light", large: true) }
    func testCaptureDarkDefault() { capture(appearance: "dark", large: false) }
    func testCaptureDarkAccessibility() { capture(appearance: "dark", large: true) }

    private func capture(appearance: String, large: Bool) {
        let tag = "\(appearance)-\(large ? "axl" : "default")"
        launch(appearance: appearance, large: large)
        app.openCard("Machine Shoulder Press") // folded at the start (D100)
        let pill = shoulderPill
        scroll(to: pill)
        XCTAssertTrue(pill.exists)
        shoot("sum02-card-pill-\(tag)")

        pill.tap()
        XCTAssertTrue(app.navigationBars["Equipment"].waitForExistence(timeout: 5))
        shoot("sum02-equipment-\(tag)")
        // "Machine Shoulder Press / Nautilus", on top under "For Machine Shoulder Press" (D102).
        XCTAssertNotNil(revealInSheet("Nautilus"), "the Nautilus row in the Equipment sheet")
        shoot("sum02-equipment-nautilus-\(tag)")
        if large {
            // At AccessibilityL the two rows — in different groups (Back and Legs, D102), and taller since each row has
            // its picture (D103) — no longer fit one screen: each is shown and shot on its own, top to bottom, as the
            // Add Exercise half below does.
            XCTAssertNotNil(revealInSheet("Hammer Strength"), "the station in the Equipment sheet")
            shoot("sum02-equipment-station-\(tag)")
            XCTAssertNotNil(revealInSheet("Hammer"), "Leg Extension / Hammer in the Equipment sheet")
            shoot("sum02-equipment-more-\(tag)")
            app.buttons["Done"].firstMatch.tap()
            addExerciseCaptures(tag)
            return
        }
        // The sheet's own rows, side by side (codex-review-02 #6): the station "Hammer Strength" at the top, then down
        // to "Leg Extension / Hammer" and the catalog Leg Extension.
        XCTAssertNotNil(revealInSheet("Hammer"), "Leg Extension / Hammer in the Equipment sheet")
        // Small drags either way until the station (above) and Leg Extension / Hammer are both in view.
        for _ in 0..<10 {
            let station = sheetText("Hammer Strength"), typed = sheetText("Hammer")
            if station != nil && typed != nil { break }
            let down = station == nil  // the station is above: bring it down
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: down ? 0.5 : 0.7))
                .press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.6)))
            Thread.sleep(forTimeInterval: 0.4)
        }
        XCTAssertNotNil(sheetText("Hammer Strength"), "the station is in view")
        XCTAssertNotNil(sheetText("Hammer"), "Leg Extension / Hammer is in view with it")
        shoot("sum02-equipment-more-\(tag)")
        app.buttons["Done"].firstMatch.tap()
        addExerciseCaptures(tag)
    }

    private func addExerciseCaptures(_ tag: String) {
        let add = app.buttons["addExercise"]
        scroll(to: add)
        add.tap()
        XCTAssertTrue(app.buttons["Machines"].waitForExistence(timeout: 5))
        app.buttons["Machines"].tap()
        // Rows sort by the line they show inside their group (D102), so "Leg Extension / Hammer" sits under Legs, below the fold.
        let typed = any("machineOption.Hammer")
        for _ in 0..<10 { guard !(typed.exists && typed.isHittable) else { break }; app.swipeUp(); Thread.sleep(forTimeInterval: 0.3) }
        XCTAssertTrue(typed.exists)
        shoot("sum02-add-machines-\(tag)")
        // The station ("Hammer Strength", under Back) above it.
        let station = any("machineOption.Hammer Strength")
        for _ in 0..<10 { guard !(station.exists && station.isHittable) else { break }; app.swipeDown(); Thread.sleep(forTimeInterval: 0.3) }
        XCTAssertTrue(station.exists)
        shoot("sum02-add-machines-more-\(tag)")
    }
}
