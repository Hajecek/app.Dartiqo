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

    func testShareableFollowsServerRanges() {
        let bounds: [(String, String, String?, String)] = [
            ("match-average", "0", nil, "180.1"),
            ("best-visit", "1", "0", "181"),
            ("highest-checkout", "2", "1", "181"),
            ("leg-darts", "1", "0", "201")
        ]
        for (key, min, below, above) in bounds {
            let max = key == "leg-darts" ? "200" : "180"
            XCTAssertTrue(PlayerRecord.isShareable(key: key, display: min), "\(key) min")
            XCTAssertTrue(PlayerRecord.isShareable(key: key, display: max), "\(key) max")
            if let below { XCTAssertFalse(PlayerRecord.isShareable(key: key, display: below), "\(key) below") }
            XCTAssertFalse(PlayerRecord.isShareable(key: key, display: above), "\(key) above")
        }
        XCTAssertEqual(Set(PlayerRecord.valueRanges.keys), ["match-average", "best-visit", "highest-checkout", "leg-darts"])
        XCTAssertTrue(PlayerRecord.isShareable(key: "match-average", display: "57.2"))
        XCTAssertTrue(PlayerRecord.isShareable(key: "match-average", display: "140.0"))
        for bad in ["1e2", " 5", "+180", "-1", "57.", "57.123", "1000", ""] {
            XCTAssertFalse(PlayerRecord.isShareable(key: "best-visit", display: bad), bad)
        }
        XCTAssertFalse(PlayerRecord.isShareable(key: "nope", display: "5"))
    }

    func testRecordDisplaysAreShareable() throws {
        let a = try match(visit: [Dart(20, 3), Dart(20, 3), Dart(20)], at: Date(timeIntervalSince1970: 1_700_000_000))
        let records = PlayerStats.make(matches: [a], playerID: player.id, mode: .x01, range: nil).records
        XCTAssertFalse(records.isEmpty)
        XCTAssertTrue(records.allSatisfy(\.isShareable), records.map(\.display).joined(separator: ","))
    }
}
