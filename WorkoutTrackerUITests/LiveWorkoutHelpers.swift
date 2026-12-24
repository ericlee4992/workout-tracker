import XCTest

// UI-test helpers shared by the Floodlight redesign's tickets.
// Discarding a workout: Cancel at the top left of the live workout (live-workout-fixes 02; the
// Floodlight redesign had it as "Discard Workout…" at the end of the list), confirmed by a dialog.
extension XCUIApplication {
    func discardActiveWorkout(file: StaticString = #filePath, line: UInt = #line) {
        let discard = buttons["discardWorkout"]
        XCTAssertTrue(discard.waitForExistence(timeout: 5) && discard.isHittable, "Cancel at the top left", file: file, line: line)
        discard.tap()
        let confirm = buttons["Discard Workout"].firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: 5), "the discard is confirmed", file: file, line: line)
        confirm.tap()
    }

    /// Opens an exercise's card in the running workout: one started with several exercises has only the first open (D100).
    /// Scrolls in small steps, in the gutter left of the cards: a swipe over a set row belongs to the row.
    func openCard(_ name: String, file: StaticString = #filePath, line: UInt = #line) {
        let folded = descendants(matching: .any).matching(identifier: "entryFolded.\(name)").firstMatch
        let title = descendants(matching: .any).matching(identifier: "entryTitle.\(name)").firstMatch
        for _ in 0..<10 {
            guard !title.exists else { return }
            if folded.exists && folded.isHittable && folded.frame.maxY < frame.maxY - 140 { break }
            let from = coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.62))
            from.press(forDuration: 0.05, thenDragTo: coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.42)),
                       withVelocity: .default, thenHoldForDuration: 0.2)
        }
        XCTAssertTrue(folded.exists, "\(name) is in the workout, folded", file: file, line: line)
        folded.tap()
        XCTAssertTrue(title.waitForExistence(timeout: 5), "\(name) opens", file: file, line: line)
    }

    /// Scrolls until `element` is in the middle of the screen, by measured drags in the gutter: never tapped at the screen's edge,
    /// never swiped past.
    func bringUp(_ element: XCUIElement) {
        let height = frame.height
        for _ in 0..<10 {
            let y = element.exists ? element.frame.midY : height * 1.2
            if y > height * 0.3, y < height * 0.7 { return }
            let move = max(-0.35, min(0.35, (height * 0.5 - y) / height))
            let from = coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.5 - move / 2))
            from.press(forDuration: 0.05, thenDragTo: coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.5 + move / 2)),
                       withVelocity: .slow, thenHoldForDuration: 0.1)
        }
        XCTFail("\(element) is not on screen")
    }

    /// One pill of Add Exercise's Machines | Exercises switch, in a workout or a template. The pills carry the
    /// switch's identifier: the tab bar also has an "Exercises" button.
    func addExercisePill(_ title: String) -> XCUIElement {
        buttons.matching(identifier: "addExerciseMode").matching(NSPredicate(format: "label == %@", title)).firstMatch
    }

    /// Add Exercise opened at a gym is on Machines (D99): switches to the exercise list.
    func showAddExerciseList(file: StaticString = #filePath, line: UInt = #line) {
        let exercises = addExercisePill("Exercises")
        XCTAssertTrue(exercises.waitForExistence(timeout: 5), "the Machines | Exercises switch", file: file, line: line)
        if !exercises.isSelected { exercises.tap() }
    }

    /// Add Exercise's switch reads Machines, then Exercises, left to right.
    func assertMachinesPillIsFirst(file: StaticString = #filePath, line: UInt = #line) {
        let machines = addExercisePill("Machines"), exercises = addExercisePill("Exercises")
        XCTAssertTrue(machines.waitForExistence(timeout: 5) && exercises.exists, "the switch", file: file, line: line)
        XCTAssertLessThan(machines.frame.maxX, exercises.frame.midX, "Machines is the first tab", file: file, line: line)
    }

    /// Add Machine… sits above the first machine, both on screen without scrolling.
    func assertAddMachineIsOnTop(_ id: String, file: StaticString = #filePath, line: UInt = #line) {
        let add = buttons[id]
        let first = descendants(matching: .any)
            .matching(NSPredicate(format: "identifier BEGINSWITH 'machineOption.'")).firstMatch
        XCTAssertTrue(first.waitForExistence(timeout: 5), "the machines are listed", file: file, line: line)
        XCTAssertTrue(add.exists && add.isHittable, "Add Machine… without scrolling", file: file, line: line)
        XCTAssertLessThanOrEqual(add.frame.maxY, first.frame.minY, "Add Machine… above the list", file: file, line: line)
    }

    /// A tab root's search field: iOS 27 keeps a large-title list's search in the navigation
    /// bar's drawer, hidden until the list is pulled down (it failed on main a0364f2, the
    /// Exercises tab). A sheet's field is already visible, so this is a no-op there.
    /// Floodlight ticket 08: the Exercises tab searches in its own field under the title (not the
    /// bar's drawer), and each row is one element named by its identifier. Types `name` and
    /// returns that row.
    func exercisesTabRow(_ name: String, file: StaticString = #filePath, line: UInt = #line) -> XCUIElement {
        let field = textFields["exerciseSearch"]
        XCTAssertTrue(field.waitForExistence(timeout: 10), "The Exercises tab should be searchable", file: file, line: line)
        field.tap()
        // Search ends editing: with the field still focused, closing a sheet opened from the row
        // gives the keyboard back, and it covers the tab bar (ExercisePreset's next tab tap).
        field.typeText(name + "\n")
        return descendants(matching: .any).matching(identifier: "exerciseRow.\(name)").firstMatch
    }

    func revealedSearchField(file: StaticString = #filePath, line: UInt = #line) -> XCUIElement {
        let field = searchFields.firstMatch
        for _ in 0..<3 { guard !field.waitForExistence(timeout: 2) else { break };
            let top = navigationBars.firstMatch.exists ? navigationBars.firstMatch : windows.firstMatch
            top.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 1.2))
                .press(forDuration: 0.05, thenDragTo: top.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 4)))
        }
        XCTAssertTrue(field.exists, "This screen should be searchable", file: file, line: line)
        return field
    }
}
