import XCTest
@testable import Dartiqo

/// Nastavení ve velkém okně: skupiny vlevo, obsah vpravo.
final class SettingsColumnsTests: XCTestCase {
    func testSafetyNeedsAnAccount() {
        XCTAssertFalse(SettingsSection.list(signedIn: false).contains(.safety))
        XCTAssertEqual(SettingsSection.list(signedIn: true), SettingsSection.allCases)
    }

    func testAnotherSectionClosesTheOpenPage() {
        var place = SettingsPlace()
        XCTAssertEqual(place.section, .general)
        place.open(.calibration)
        XCTAssertEqual(place.page, .calibration)
        XCTAssertEqual(place.section, .general, "Zpět vede na skupinu, ze které se položka otevřela")
        place.select(.data)
        XCTAssertNil(place.page)
        XCTAssertEqual(place.section, .data)
    }

    func testSigningOutLeavesTheMissingSection() {
        var place = SettingsPlace()
        place.select(.safety)
        place.open(.reports)
        place.keep(in: SettingsSection.list(signedIn: false))
        XCTAssertEqual(place, SettingsPlace())
        place.select(.data)
        place.open(.rules)
        place.keep(in: SettingsSection.list(signedIn: false))
        XCTAssertEqual(place.page, .rules, "Ostatní zůstane otevřené")
    }
}
