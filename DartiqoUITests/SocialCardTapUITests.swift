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
        // Střed zápisu je pod Dynamic Islandem, který si při hrajícím videu bere klepnutí sám.
        log.coordinate(withNormalizedOffset: .init(dx: 0.2, dy: 0.85)).tap()
        XCTAssertTrue(log.wait(for: \.label, toEqual: "nic", timeout: 3), line: line)
    }

    /// Klepnutí během úvodní animace propadne.
    @MainActor private func openCards(_ screen: String = "cards") {
        launch(screen)
        XCTAssertTrue(log.waitForExistence(timeout: 20))
        XCTAssertTrue(app.buttons["Možnosti příspěvku"].firstMatch.waitForExistence(timeout: 10))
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

    // MARK: Fotky, Momenty a videa

    /// Klepnutí ukáže médium přes celou obrazovku a karta u toho neudělá nic.
    @MainActor private func expectFullScreen(line: UInt = #line, _ tap: () -> Void) {
        tap()
        let close = app.buttons["Zavřít"].firstMatch
        XCTAssertTrue(close.waitForExistence(timeout: 5), app.debugDescription, line: line)
        Thread.sleep(forTimeInterval: 1)
        close.tap()
        XCTAssertTrue(close.waitForNonExistence(timeout: 5), line: line)
        XCTAssertEqual(log.label, "nic", line: line)
    }

    /// Posune seznam, až jde na prvek klepnout doprostřed.
    @MainActor private func reveal(_ element: XCUIElement) -> XCUIElement {
        for _ in 0..<6 where !(element.exists && element.isHittable) { app.swipeUp(velocity: .slow) }
        Thread.sleep(forTimeInterval: 1)
        return element
    }

    @MainActor private var photo: XCUIElement { app.images.matching(identifier: "Fotka").firstMatch }
    @MainActor private var moment: XCUIElement { app.buttons["Přehrát Moment 180"].firstMatch }

    @MainActor func testPhotoTapZooms() {
        openCards("media")
        expectFullScreen { photo.tap() }
        expect("like jan") { photo.doubleTap() }
        // Listování mezi fotkami kartu neotevře a druhá fotka se chová stejně.
        photo.swipeLeft()
        Thread.sleep(forTimeInterval: 1)
        XCTAssertEqual(log.label, "nic")
        let second = app.images.matching(identifier: "Fotka").allElementsBoundByIndex.last(where: \.isHittable)
        expectFullScreen { second?.tap() }
        // Zbytek karty pořád otevírá detail.
        expect("open jan") { app.staticTexts["Nové šipky"].firstMatch.tap() }
    }

    @MainActor func testMomentTapPlays() {
        openCards("media")
        let moment = reveal(moment)
        expectFullScreen { moment.tap() }
        expect("like eva") { moment.doubleTap() }
    }

    /// Médium, které klepnutím nic neukáže, patří kartě: otevře detail.
    @MainActor func testMediaWithNothingToShowOpensThePost() {
        openCards("media")
        let gone = reveal(app.descendants(matching: .any)["Přehrát Moment Vyhraný leg"].firstMatch)
        expect("open petr_d") { gone.tap() }
        expect("like petr_d") { gone.doubleTap() }
        app.swipeUp()
        app.swipeUp()
        let missing = app.descendants(matching: .any).matching(identifier: "Fotka").allElementsBoundByIndex.last(where: \.isHittable)
        expect("open anna180") { missing?.tap() }
        expect("like anna180") { missing?.doubleTap() }
    }

    @MainActor func testMediaWorksInDetail() {
        openCards("detail")
        expectFullScreen { photo.tap() }
        expect("like jan") { photo.doubleTap() }
        let moment = reveal(moment)
        expectFullScreen { moment.tap() }
    }

    @MainActor func testVideoButtonPlays() {
        openCards("broken")
        let play = app.buttons["Video nejde přehrát, zkusit znovu"].firstMatch
        XCTAssertTrue(play.waitForExistence(timeout: 5), app.debugDescription)
        play.tap()
        XCTAssertTrue(play.waitForNonExistence(timeout: 5), log.label)
        Thread.sleep(forTimeInterval: 1)
        XCTAssertEqual(log.label, "nic")
    }

    /// Hrající video ukáže po klepnutí ovládání přehrávače, dvojklik je pořád lajk.
    @MainActor func testPlayingVideoTap() {
        openCards("video")
        let video = app.otherElements["Video"].firstMatch
        XCTAssertTrue(video.waitForExistence(timeout: 5), app.debugDescription)
        // Uprostřed je tlačítko pauzy, proto klepnutí vedle něj.
        let spot = video.coordinate(withNormalizedOffset: .init(dx: 0.3, dy: 0.2))
        let pause = app.buttons["Pozastavit"].firstMatch
        XCTAssertFalse(pause.exists)
        spot.tap()
        XCTAssertTrue(pause.waitForExistence(timeout: 5), app.debugDescription)
        pause.tap()
        XCTAssertTrue(app.buttons["Přehrát"].firstMatch.waitForExistence(timeout: 5), app.debugDescription)
        Thread.sleep(forTimeInterval: 1)
        XCTAssertEqual(log.label, "nic")
        expect("like jan") { spot.doubleTap() }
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
        // Pod detailem zůstává feed se stejnou kartou, na tu klepnout nejde.
        app.buttons.matching(identifier: "Petr Dvořák").allElementsBoundByIndex.first(where: \.isHittable)?.tap()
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
