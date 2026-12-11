import XCTest
@testable import Dartiqo

final class PlayerRecordsTests: XCTestCase {
    private let player = Player(name: "A")

    private func match(visit: [Dart], at date: Date) throws -> Match {
        var game = Match(config: GameConfig(mode: .x01, startingScore: 501, outRule: .double, legsToWin: 1), players: [player])
        try game.submit(visit)
        game.completedAt = date
        return game
    }

    func testRecordsCarryDate() throws {
        let early = Date(timeIntervalSince1970: 1_700_000_000)
        let late = Date(timeIntervalSince1970: 1_700_100_000)
        let a = try match(visit: [Dart(20), Dart(20), Dart(20)], at: early)
        let b = try match(visit: [Dart(20, 3), Dart(20, 3), Dart(20)], at: late)
        let stats = PlayerStats.make(matches: [a, b], playerID: player.id, mode: .x01, range: nil)
        let best = stats.records.first { $0.key == "best-visit" }
        XCTAssertEqual(best?.value, 140)
        XCTAssertEqual(best?.display, "140")
        XCTAssertEqual(best?.title, "Nejlepší kolo")
        XCTAssertEqual(best?.date, late)
        let average = stats.records.first { $0.key == "match-average" }
        XCTAssertEqual(average?.date, late)
        XCTAssertEqual(average?.display, "140.0")
        XCTAssertNil(stats.records.first { $0.key == "highest-checkout" })
    }

    func testRecordTieKeepsEarlier() throws {
        let early = Date(timeIntervalSince1970: 1_700_000_000)
        let late = Date(timeIntervalSince1970: 1_700_100_000)
        let a = try match(visit: [Dart(20, 3), Dart(20, 3), Dart(20)], at: early)
        let b = try match(visit: [Dart(20, 3), Dart(20, 3), Dart(20)], at: late)
        let stats = PlayerStats.make(matches: [b, a], playerID: player.id, mode: .x01, range: nil)
        XCTAssertEqual(stats.records.first { $0.key == "best-visit" }?.date, early)
        XCTAssertEqual(stats.records.first { $0.key == "match-average" }?.date, early)
    }

    func testNoRecordsForEmpty() {
        let stats = PlayerStats.make(matches: [], playerID: player.id, mode: .x01, range: nil)
        XCTAssertTrue(stats.records.isEmpty)
    }

    func testLookupsByKey() {
        XCTAssertEqual(PlayerRecord.title(for: "leg-darts"), "Šipek na leg")
        XCTAssertEqual(PlayerRecord.icon(for: "highest-checkout"), "checkmark.seal.fill")
        XCTAssertNil(PlayerRecord.title(for: "nope"))
        XCTAssertNil(PlayerRecord.icon(for: "nope"))
    }
}
