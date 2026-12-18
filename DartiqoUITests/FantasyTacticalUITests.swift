import XCTest

/// Průchod Tactical Five na ukázkových datech (`-fantasyDemo`): sestavení týmu, výměna pozic, rozbor, trh, kolo,
/// žebříčky a klub. Z každé obrazovky zůstane snímek v přílohách testu.
final class FantasyTacticalUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws { continueAfterFailure = false }

    @MainActor private func launch(_ mode: String = "tactical") {
        app = XCUIApplication()
        app.launchArguments = ["-fantasyDemo", "-AppleLanguages", "(cs)", "-AppleLocale", "cs_CZ"]
        app.launchEnvironment = ["DARTIQO_FANTASY_DEMO": "club", "DARTIQO_FANTASY_MODE": mode]
        app.launch()
    }

    @MainActor private func shot(_ name: String) {
        let a = XCTAttachment(screenshot: app.screenshot())
        a.name = name
        a.lifetime = .keepAlways
        add(a)
    }

    @MainActor private func button(_ start: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", start)).firstMatch
    }

    /// Klepnutí během načítání po startu může propadnout, proto opakovaně.
    @MainActor private func tab(_ name: String) {
        let item = app.tabBars.buttons[name].firstMatch
        for _ in 0..<4 {
            item.tap()
            if item.wait(for: \.isSelected, toEqual: true, timeout: 2) { return }
        }
        XCTFail("Záložka \(name) se nevybrala")
    }

    /// Posouvá, dokud prvek není vidět nad lištou.
    @MainActor private func reveal(_ e: XCUIElement, line: UInt = #line) {
        for _ in 0..<8 where !(e.exists && e.frame.maxY < app.frame.height - 110 && e.frame.minY > 100) {
            let up = !e.exists || e.frame.maxY >= app.frame.height - 110
            app.coordinate(withNormalizedOffset: .init(dx: 0.02, dy: up ? 0.65 : 0.35)).press(forDuration: 0.01, thenDragTo: app.coordinate(withNormalizedOffset: .init(dx: 0.02, dy: up ? 0.4 : 0.6)))
        }
        XCTAssertTrue(e.exists, "\(e)", line: line)
    }

    @MainActor private func buildTeam() {
        XCTAssertTrue(app.buttons["Akce"].waitForExistence(timeout: 20))
        XCTAssertTrue(button("Captain").waitForExistence(timeout: 10))
        XCTAssertFalse(app.staticTexts["Tactical Five"].exists)
        shot("00 Prázdná sestava")
        app.buttons["Akce"].tap()
        app.buttons["Navrhnout sestavu"].tap()
        let take = app.buttons["Převzít návrh"]
        XCTAssertTrue(take.waitForExistence(timeout: 5))
        app.swipeUp()
        take.tap()
        app.buttons["Uložit"].tap()
        XCTAssertTrue(app.staticTexts["Sestava uložena"].waitForExistence(timeout: 5))
    }

    @MainActor func testTeamPositionsAndAnalysis() {
        launch()
        buildTeam()
        reveal(button("Warrior"))
        shot("01 Sestava")
        let power = button("Power"), warrior = button("Warrior")
        let before = (power.label, warrior.label)
        power.press(forDuration: 0.6, thenDragTo: warrior, withVelocity: .slow, thenHoldForDuration: 0.4)
        let changed = NSPredicate(format: "label CONTAINS %@", before.0.components(separatedBy: ",")[0].replacingOccurrences(of: "Power: ", with: ""))
        wait(for: [expectation(for: changed, evaluatedWith: button("Warrior"))], timeout: 4)
        XCTAssertNotEqual(button("Power").label, before.0, "Výměna tažením")
        // A zpátky přes jinou dvojici: cíl se nesmí plést s taženou kartou
        for (from, to) in [("Warrior", "Captain"), ("Captain", "Warrior")] {
            let was = button(to).label
            button(from).press(forDuration: 0.6, thenDragTo: button(to), withVelocity: .slow, thenHoldForDuration: 0.4)
            wait(for: [expectation(for: NSPredicate(format: "label != %@", was), evaluatedWith: button(to))], timeout: 4)
        }
        shot("02 Po výměně tažením")
        app.buttons["Uložit"].tap()
        XCTAssertTrue(app.staticTexts["Sestava uložena"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["−4"].exists, "Výměna pozic není přestup")

        let analysis = app.buttons["Rozbor sestavy"]
        reveal(analysis)
        analysis.tap()
        XCTAssertTrue(app.staticTexts["Síla pozic"].waitForExistence(timeout: 5))
        shot("03 Rozbor")
        app.swipeUp()
        shot("04 Rozbor dole")
        app.swipeDown()
        let adopt = app.buttons["Převzít rozmístění"]
        XCTAssertTrue(adopt.exists, "Po zhoršující výměně musí optimizer navrhnout lepší")
        adopt.tap()
        XCTAssertTrue(app.buttons["Uložit"].waitForExistence(timeout: 5))
        shot("05 Převzaté rozmístění")
    }

    @MainActor func testScoringMarketAndPlayer() {
        launch()
        buildTeam()
        app.buttons["Akce"].tap()
        sleep(1) // nabídka se rozbaluje, dřívější klepnutí propadne
        app.buttons["Jak pozice bodují"].tap()
        XCTAssertTrue(app.staticTexts["Nine-darter"].waitForExistence(timeout: 5))
        app.swipeUp()
        shot("06 Bodování")
        app.buttons["Zavřít"].firstMatch.tap()

        tab("Přestupy")
        sleep(2)
        shot("07 Trh")
        app.buttons["Filtry"].firstMatch.tap()
        sleep(1)
        shot("08 Filtry")
        app.swipeUp()
        shot("09 Filtry dole")
    }

    @MainActor func testGameweekLeaderboardsAndClub() {
        launch()
        buildTeam()
        tab("Kolo")
        sleep(2)
        let round = button("Kolo 6")
        if round.waitForExistence(timeout: 5) { round.tap() }
        sleep(1)
        shot("10 Kolo")
        let captain = button("Captain")
        XCTAssertTrue(captain.waitForExistence(timeout: 5))
        captain.tap()
        XCTAssertTrue(app.staticTexts["Zápasy v kole"].waitForExistence(timeout: 5))
        shot("11 Body hráče")
        app.swipeUp()
        shot("12 Body hráče dole")
        app.terminate()

        launch()
        XCTAssertTrue(app.buttons["Akce"].waitForExistence(timeout: 20))
        button("POŘADÍ").tap()
        sleep(2)
        shot("13 Žebříček")
        let scope = app.buttons["Pozice"].firstMatch
        XCTAssertTrue(scope.waitForExistence(timeout: 5))
        scope.tap()
        sleep(1)
        shot("14 Žebříček pozic")
        app.terminate()

        launch()
        XCTAssertTrue(app.buttons["Akce"].waitForExistence(timeout: 20))
        tab("Klub")
        sleep(2)
        let tactics = button("Taktika sezóny")
        reveal(tactics)
        shot("15 Klub")
        tactics.tap()
        XCTAssertTrue(app.staticTexts["Průměr pozic na kolo"].waitForExistence(timeout: 5))
        shot("16 Taktika sezóny")
        app.swipeUp()
        shot("17 Taktika sezóny dole")
    }

    @MainActor func testClassicModeStillWorks() {
        launch("classic")
        XCTAssertTrue(app.buttons["Akce"].waitForExistence(timeout: 20))
        sleep(1)
        XCTAssertTrue(button("Superstar").exists)
        shot("20 Klasický režim")
        tab("Přestupy")
        sleep(2)
        shot("21 Klasický trh")
    }
}
