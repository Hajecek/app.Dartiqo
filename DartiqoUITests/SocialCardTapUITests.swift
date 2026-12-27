import XCTest

/// Klepnutí v kartě příspěvku na ukázkových datech (`-socialDemo`): autor, detail, lajk dvojklikem, anketa a štítek.
final class SocialCardTapUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws { continueAfterFailure = false }

    @MainActor private func launch(_ screen: String) {
        app = XCUIApplication()
        app.launchArguments = ["-socialDemo", "-AppleLanguages", "(cs)", "-AppleLocale", "cs_CZ"]
        app.launchEnvironment = ["DARTIQO_SOCIAL_DEMO": screen]
        app.launch()
    }

    // MARK: Karta zapisuje, co klepnutí spustilo

    @MainActor private var log: XCUIElement { app.descendants(matching: .any)["log"].firstMatch }

    /// Klepne a počká, až karta zapíše právě tohle. Pak zápis smaže.
    @MainActor private func expect(_ expected: String, line: UInt = #line, _ tap: () -> Void) {
        tap()
        _ = log.wait(for: \.label, toEqual: expected, timeout: 3)
        // Jedno klepnutí čeká na druhé: chvíli navíc, ať se ukáže i akce, která přijít neměla.
        Thread.sleep(forTimeInterval: 0.6)
        XCTAssertEqual(log.label, expected, line: line)
        log.tap()
        XCTAssertTrue(log.wait(for: \.label, toEqual: "nic", timeout: 3), line: line)
    }

    /// Klepnutí během úvodní animace propadne.
    @MainActor private func openCards() {
        launch("cards")
        XCTAssertTrue(log.waitForExistence(timeout: 20))
        let name = app.buttons["Anna Nováková"].firstMatch
        XCTAssertTrue(name.waitForExistence(timeout: 10))
        Thread.sleep(forTimeInterval: 3)
    }

    @MainActor func testAuthorOpensProfile() {
        openCards()
        expect("author anna180") { app.buttons["Anna Nováková"].firstMatch.tap() }
        expect("author anna180") { app.buttons["Profil Anna Nováková"].firstMatch.tap() }
        // Anketa má gesto jen na hlavičce a otázce.
        expect("author petr_d") { app.buttons["Petr Dvořák"].firstMatch.tap() }
        expect("author petr_d") { app.buttons["Profil Petr Dvořák"].firstMatch.tap() }
        // Dvojklik na jméno je pořád lajk a profil u toho neotevře.
        expect("like anna180") { app.buttons["Anna Nováková"].firstMatch.doubleTap() }
    }

    @MainActor func testRestOfTheCardStillOpensAndLikes() {
        openCards()
        let text = app.staticTexts["Dnes padla první 180!"].firstMatch
        expect("open anna180") { text.tap() }
        expect("like anna180") { text.doubleTap() }
        let question = app.staticTexts["Kdo vyhraje čtvrteční ligu?"].firstMatch
        expect("open petr_d") { question.tap() }
        expect("like petr_d") { question.doubleTap() }
        let photo = app.images["Fotka"].firstMatch
        for _ in 0..<4 where !photo.isHittable { app.swipeUp() }
        expect("open jan") { photo.tap() }
        expect("like jan") { photo.doubleTap() }
    }

    @MainActor func testPollAnswersNeverLike() {
        openCards()
        app.buttons.matching(NSPredicate(format: "label CONTAINS 'Domácí'")).firstMatch.doubleTap()
        Thread.sleep(forTimeInterval: 1.5)
        XCTAssertTrue(log.label.contains("vote petr_d"), log.label)
        XCTAssertFalse(log.label.contains("like"), log.label)
        XCTAssertFalse(log.label.contains("open"), log.label)
    }

    @MainActor func testMenuAndStatusChipWork() {
        openCards()
        app.buttons["Možnosti příspěvku"].firstMatch.tap()
        let report = app.buttons["Nahlásit"].firstMatch
        XCTAssertTrue(report.waitForExistence(timeout: 5), app.debugDescription)
        app.coordinate(withNormalizedOffset: .init(dx: 0.5, dy: 0.95)).tap()
        XCTAssertTrue(report.waitForNonExistence(timeout: 5))
        XCTAssertEqual(log.label, "nic")
        let chip = app.buttons["Neschváleno"].firstMatch
        XCTAssertTrue(chip.waitForExistence(timeout: 5), app.debugDescription)
        chip.tap()
        XCTAssertTrue(app.staticTexts["Příspěvek neprošel kontrolou"].waitForExistence(timeout: 5), log.label)
        XCTAssertEqual(log.label, "nic")
    }

    // MARK: Skutečné obrazovky

    /// Profil má v liště samotnou přezdívku; na kartách za ní vždycky následuje čas.
    @MainActor private func expectProfile(_ username: String, line: UInt = #line) {
        XCTAssertTrue(app.staticTexts["@\(username)"].firstMatch.waitForExistence(timeout: 8), app.debugDescription, line: line)
    }

    @MainActor func testFeedOpensTheProfile() {
        launch("feed")
        let name = app.buttons["Petr Dvořák"].firstMatch
        XCTAssertTrue(name.waitForExistence(timeout: 20))
        Thread.sleep(forTimeInterval: 3)
        name.tap()
        expectProfile("petr_d")
    }

    @MainActor func testDetailOpensTheProfile() {
        launch("feed")
        let text = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Kdo jde ve čtvrtek'")).firstMatch
        XCTAssertTrue(text.waitForExistence(timeout: 20))
        Thread.sleep(forTimeInterval: 3)
        // Uprostřed textu je odkaz #liga, proto klepnutí na jeho začátek.
        text.coordinate(withNormalizedOffset: .init(dx: 0.1, dy: 0.25)).tap()
        // V detailu je menu ⋯ v liště, ne na kartě.
        XCTAssertTrue(app.navigationBars.buttons["Možnosti příspěvku"].waitForExistence(timeout: 8), app.debugDescription)
        Thread.sleep(forTimeInterval: 1)
        // Na iPadu je stejná karta i v seznamu vlevo: poslední je ta v detailu.
        let names = app.buttons.matching(identifier: "Petr Dvořák").allElementsBoundByIndex.filter(\.isHittable)
        names.max { $0.frame.minX < $1.frame.minX }?.tap()
        expectProfile("petr_d")
    }

    @MainActor func testTagFeedOpensTheProfile() {
        launch("tag")
        let name = app.buttons["Petr Dvořák"].firstMatch
        XCTAssertTrue(name.waitForExistence(timeout: 20))
        Thread.sleep(forTimeInterval: 3)
        name.tap()
        expectProfile("petr_d")
    }
}
