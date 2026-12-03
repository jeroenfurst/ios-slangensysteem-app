import XCTest

/// Smoke test of the main flow on an empty in-memory store: team, six players, line-up, game mode, review.
final class GameFlowTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func testCreateTeamPlayersLineupAndReview() throws {
        let app = XCUIApplication()
        app.launchEnvironment["SLANGENWISSEL_LOCAL_TESTS"] = "1"
        app.launchArguments = ["-AppleLanguages", "(nl)", "-AppleLocale", "nl_NL"]
        app.launch()

        let teamName = app.textFields["team.name"]
        XCTAssertTrue(teamName.waitForExistence(timeout: 20))
        XCTAssertFalse(app.buttons["team.create"].isEnabled)
        teamName.tap()
        teamName.typeText("U12 Testers")
        app.buttons["team.create"].tap()

        app.buttons["home.manageTeam"].tap()
        for index in 1...6 {
            XCTAssertTrue(app.buttons["player.add"].waitForExistence(timeout: 5))
            app.buttons["player.add"].tap()
            let name = app.textFields["player.name"]
            XCTAssertTrue(name.waitForExistence(timeout: 5))
            name.tap()
            name.typeText("Speler \(index)")
            app.buttons["player.save"].tap()
        }
        let sixth = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", "Speler 6")).firstMatch
        XCTAssertTrue(sixth.waitForExistence(timeout: 5))
        app.navigationBars.buttons.element(boundBy: 0).tap()

        app.buttons["home.newGame"].tap()
        let opponent = app.textFields["match.opponent"]
        XCTAssertTrue(opponent.waitForExistence(timeout: 5))
        opponent.tap()
        opponent.typeText("Lions")
        app.buttons["game.primary"].tap()
        app.buttons["game.primary"].tap()

        let start = app.buttons["game.start"]
        XCTAssertTrue(start.waitForExistence(timeout: 10))
        start.tap()

        // The progress dots carry the selected trait, so this proves the swipe changed the page
        // (a paged TabView may already have the neighbouring page's texts in the hierarchy).
        let firstDot = app.buttons["Achtste 1 van 8"]
        let secondDot = app.buttons["Achtste 2 van 8"]
        XCTAssertTrue(firstDot.waitForExistence(timeout: 5))
        XCTAssertTrue(firstDot.isSelected)
        app.swipeLeft()
        XCTAssertTrue(secondDot.wait(for: \.isSelected, toEqual: true, timeout: 5))
        app.swipeRight()
        XCTAssertTrue(firstDot.wait(for: \.isSelected, toEqual: true, timeout: 5))
        for _ in 1..<8 { app.buttons["period.next"].tap() }
        XCTAssertTrue(app.buttons["Achtste 8 van 8"].wait(for: \.isSelected, toEqual: true, timeout: 5))
        app.buttons["period.next"].tap()

        let fourStars = app.buttons["review.star.4"]
        XCTAssertTrue(fourStars.waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["review.save"].isEnabled)
        fourStars.tap()
        app.buttons["review.save"].tap()

        XCTAssertTrue(app.buttons["game.start"].waitForExistence(timeout: 10))
        XCTAssertEqual(app.buttons["game.start"].label, "Wedstrijd bekijken")

        // Finished games are read-only and can be deleted from the actions menu.
        app.buttons["game.actions"].tap()
        let menuDelete = app.buttons["Verwijder wedstrijd"]
        XCTAssertTrue(menuDelete.waitForExistence(timeout: 5))
        menuDelete.tap()
        XCTAssertTrue(app.staticTexts["Wedstrijd verwijderen?"].waitForExistence(timeout: 5))
        let confirmDelete = app.buttons["Verwijder wedstrijd"].firstMatch
        XCTAssertTrue(confirmDelete.waitForExistence(timeout: 5))
        confirmDelete.tap()
        XCTAssertTrue(app.buttons["home.newGame"].waitForExistence(timeout: 10))
        let deletedRow = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", "Lions")).firstMatch
        XCTAssertFalse(deletedRow.waitForExistence(timeout: 2))
    }
}
