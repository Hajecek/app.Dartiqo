import XCTest
@testable import Dartiqo

final class LiveMatchStateTests: XCTestCase {
    @MainActor
    func testPendingDartsShowInScoreAndCheckout() throws {
        var match = Match(config: GameConfig(startingScore: 301), players: [Player(name: "Já"), Player(name: "Bot", botLevel: 4)])
        try match.submit([Dart(20, 3), Dart(20, 3), Dart(20, 3)])
        try match.submit([Dart(1), Dart(5), Dart(20)])
        try match.recordDart(Dart(20, 3))

        let state = LiveMatchState(match: match)
        XCTAssertEqual(state.status, "live")
        XCTAssertEqual(state.mode, "x01")
        XCTAssertEqual(state.active, 0)
        XCTAssertEqual(state.players[0].score, "61")
        XCTAssertEqual(state.players[1].score, "275")
        XCTAssertTrue(state.players[1].bot)
        XCTAssertEqual(state.currentDarts, ["T20"])
        XCTAssertFalse(state.players[0].checkout.isEmpty)
        XCTAssertEqual(state.players[1].checkout, "")
        XCTAssertEqual(state.visits.map(\.score), [180, 26])
        XCTAssertEqual(state.visits[0].darts, ["T20", "T20", "T20"])
        XCTAssertEqual(state.visits.map(\.leg), [1, 1])
        XCTAssertEqual(state.visits.map(\.set), [1, 1])
    }

    @MainActor
    func testEncodesFieldsTheServerExpects() throws {
        var match = Match(config: GameConfig(), players: [Player(name: "Já")])
        try match.submit([Dart(25, 2), Dart(25), Dart.miss])
        var state = LiveMatchState(match: match)
        state.seq = 7
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: encoder.encode(state)) as? [String: Any])

        XCTAssertEqual(json["seq"] as? Int, 7)
        XCTAssertNotNil(json["startedAt"] as? String)
        XCTAssertNil(json["winner"])
        let players = try XCTUnwrap(json["players"] as? [[String: Any]])
        XCTAssertEqual(players.first?["score"] as? String, "426")
        let visits = try XCTUnwrap(json["visits"] as? [[String: Any]])
        XCTAssertEqual(visits.first?["darts"] as? [String], ["BULL", "25", "MISS"])
        XCTAssertNil(json["legWinner"])
        XCTAssertEqual(json["bullOff"] as? Bool, false)
        XCTAssertEqual(json["paused"] as? Bool, false)
        XCTAssertEqual(json["played"] as? Int, 0)
        XCTAssertEqual(json["running"] as? Bool, false)
    }

    @MainActor
    func testPauseFreezesTheClockForTheWeb() throws {
        var match = Match(config: GameConfig(), players: [Player(name: "Já"), Player(name: "Ty")])
        match.playSeconds = 125

        let paused = LiveMatchState(match: match, paused: true, played: 125, running: true)
        XCTAssertTrue(paused.paused)
        XCTAssertEqual(paused.played, 125)
        XCTAssertFalse(paused.running)

        let live = LiveMatchState(match: match, paused: false, played: 40, running: true)
        XCTAssertFalse(live.paused)
        XCTAssertEqual(live.played, 40)
        XCTAssertTrue(live.running)
    }

    @MainActor
    func testClosedLegCarriesWinnerForTheWebCeremony() throws {
        var match = Match(config: GameConfig(startingScore: 2, legsToWin: 2), players: [Player(name: "Já"), Player(name: "Ty")])
        try match.submit([Dart(1, 2)])

        let state = LiveMatchState(match: match)
        XCTAssertEqual(state.status, "live")
        XCTAssertEqual(state.legWinner, 0)
        XCTAssertEqual(state.players[0].legs, 1)
        XCTAssertEqual(state.players[0].score, "0")
        XCTAssertEqual(state.legSlots, 2)
        XCTAssertFalse(state.bullOff)
        XCTAssertEqual(state.visits.last?.checkout, true)
    }

    // MARK: Dohrané kolo na webu

    @MainActor
    func testFinishedVisitStaysOnTheThrowerForTheWeb() throws {
        var match = Match(config: GameConfig(startingScore: 501), players: [Player(name: "Já"), Player(name: "Ty")])
        try match.recordDart(Dart(20, 3))
        try match.recordDart(Dart(19, 3))
        let before = match
        try match.recordDart(Dart(20))
        // Třetí šipka kolo uzavřela: v zápase je na řadě soupeř a rozhozené šipky nejsou žádné.
        XCTAssertEqual(LiveMatchState(match: match).active, 1)
        XCTAssertEqual(LiveMatchState(match: match).currentDarts, [])

        let held = try XCTUnwrap(LiveMatchState.held(previous: before, current: match))
        let state = LiveMatchState(match: held)
        XCTAssertEqual(state.active, 0)
        XCTAssertEqual(state.currentDarts, ["T20", "T19", "S20"])
        XCTAssertEqual(state.players[0].score, "364")
        XCTAssertEqual(state.players[1].score, "501")
        XCTAssertTrue(state.visits.isEmpty)
        XCTAssertEqual(state.status, "live")
        XCTAssertNil(state.legWinner)
    }

    @MainActor
    func testWholeVisitEnteredAtOnceIsHeldToo() throws {
        var match = Match(config: GameConfig(startingScore: 501), players: [Player(name: "Já"), Player(name: "Bot", botLevel: 4)])
        try match.submit([Dart(20, 3), Dart(20, 3), Dart(20, 3)])
        let before = match
        try match.recordDart(Dart(20))
        try match.recordDart(Dart(5))
        try match.recordDart(Dart(1))

        let state = LiveMatchState(match: try XCTUnwrap(LiveMatchState.held(previous: before, current: match)))
        XCTAssertEqual(state.active, 1)
        XCTAssertEqual(state.currentDarts, ["S20", "S5", "S1"])
        XCTAssertEqual(state.players[1].score, "475")
        XCTAssertEqual(state.visits.count, 1)
    }

    @MainActor
    func testBustOnTheFirstDartShowsThatDart() throws {
        var match = Match(config: GameConfig(startingScore: 301), players: [Player(name: "Já"), Player(name: "Ty")])
        try match.submit([Dart(20, 3), Dart(20, 3), Dart(20, 3)])
        try match.submit([Dart(1), Dart(1), Dart(1)])
        try match.submit([Dart(20, 3), Dart(19), Dart(2)])
        try match.submit([Dart(1), Dart(1), Dart(1)])
        XCTAssertEqual(match.currentState.remaining, 40)
        let before = match
        try match.recordDart(Dart(20, 3))
        XCTAssertEqual(match.visits.last?.bust, true)

        let state = LiveMatchState(match: try XCTUnwrap(LiveMatchState.held(previous: before, current: match)))
        XCTAssertEqual(state.active, 0)
        XCTAssertEqual(state.currentDarts, ["T20"])
        XCTAssertEqual(state.players[0].score, "40")
    }

    @MainActor
    func testNothingIsHeldWhenThereIsNoVisitToShow() throws {
        var match = Match(config: GameConfig(startingScore: 100, legsToWin: 2), players: [Player(name: "Já"), Player(name: "Ty")])
        let start = match
        // Rozhozené kolo.
        try match.recordDart(Dart(20))
        XCTAssertNil(LiveMatchState.held(previous: start, current: match))
        // Kolo zadané součtem nemá šipky, které by šlo ukázat.
        var total = start
        try total.submitTotal(26, checkoutDarts: 3)
        XCTAssertNil(LiveMatchState.held(previous: start, current: total))
        // O dvě kola dál: web jedno z nich už zmeškal, drží se jen právě dohrané.
        var two = start
        try two.submit([Dart(1), Dart(1), Dart(1)])
        try two.submit([Dart(1), Dart(1), Dart(1)])
        XCTAssertNil(LiveMatchState.held(previous: start, current: two))
        // Vyhraný leg ukáže ceremonie.
        var won = start
        try won.recordDart(Dart(20, 3))
        let open = won
        try won.recordDart(Dart(20, 2))
        XCTAssertNotNil(won.legWinner)
        XCTAssertNil(LiveMatchState.held(previous: open, current: won))
        // Jiný zápas.
        var other = Match(config: GameConfig(startingScore: 100), players: [Player(name: "Já"), Player(name: "Ty")])
        try other.submit([Dart(1), Dart(1), Dart(1)])
        XCTAssertNil(LiveMatchState.held(previous: start, current: other))
    }
}
