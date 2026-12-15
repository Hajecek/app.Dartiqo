import XCTest
@testable import Dartiqo

final class H2HPregameStatsTests: XCTestCase {
    private let me = UUID()
    private let friend = UUID()

    /// Zápas mě (index 0) proti soupeři (index 1). Každý hráč hodí jednu návštěvu tří šipek za daný součet.
    private func match(
        opponent: Player,
        winner: Int?,
        mine: Int? = nil,
        theirs: Int? = nil,
        mode: GameMode = .x01,
        completed: Date = Date()
    ) -> Match {
        var game = Match(
            config: GameConfig(mode: mode, startingScore: 501, outRule: .double, legsToWin: 1),
            players: [Player(id: me, name: "Já"), opponent]
        )
        game.finished = true
        game.completedAt = completed
        game.winner = winner
        if winner == 0 { game.states[0].legs = 1 }
        if winner == 1 { game.states[1].legs = 1 }
        if let mine { game.visits.append(visit(player: 0, total: mine)) }
        if let theirs { game.visits.append(visit(player: 1, total: theirs)) }
        return game
    }

    private func visit(player: Int, total: Int) -> Visit {
        Visit(
            player: player,
            leg: 1,
            darts: [Dart(1), Dart(1), Dart(1)],
            credited: total,
            bust: false,
            checkout: false,
            remaining: 501 - total
        )
    }

    private var pepa: Player { Player(id: friend, name: "Pepa") }
    private var friendKey: RivalKey { RivalKey(kind: .person(friend)) }

    private func series(_ matches: [Match], key: RivalKey) -> HeadToHead {
        HeadToHead.series(from: matches, me: me, key: key)!
    }

    // MARK: Odehraná série

    func testRivalryRowsCompareBothSides() {
        let games = [
            match(opponent: pepa, winner: 0, mine: 60, theirs: 30, completed: Date().addingTimeInterval(-60)),
            match(opponent: pepa, winner: 0, mine: 60, theirs: 30)
        ]
        let stats = H2HPregameStats.make(series: series(games, key: friendKey), me: me, allMatches: games)
        let average = stats.rows.first { $0.kind == .average }
        XCTAssertEqual(average?.mine ?? 0, 60, accuracy: 0.001)
        XCTAssertEqual(average?.theirs ?? 0, 30, accuracy: 0.001)
        XCTAssertEqual(average?.better, .mine)
        XCTAssertFalse(stats.isDebut)
    }

    func testRivalryChartUsesPerMatchAverages() {
        let now = Date()
        let games = [
            match(opponent: pepa, winner: 0, mine: 60, theirs: 30, completed: now.addingTimeInterval(-300)),
            match(opponent: pepa, winner: 1, mine: 45, theirs: 90, completed: now.addingTimeInterval(-200)),
            match(opponent: pepa, winner: 0, mine: 81, theirs: 39, completed: now.addingTimeInterval(-100))
        ]
        let stats = H2HPregameStats.make(series: series(games, key: friendKey), me: me, allMatches: games)
        XCTAssertEqual(stats.chart?.kind, .averages)
        XCTAssertEqual(stats.chart?.mine, [60, 45, 81])
        XCTAssertEqual(stats.chart?.theirs, [30, 90, 39])
        XCTAssertEqual(stats.chart?.outcomes, [.win, .loss, .win])
    }

    func testCricketOnlySeriesFallsBackToRecord() {
        let games = [
            match(opponent: pepa, winner: 0, mode: .cricket, completed: Date().addingTimeInterval(-60)),
            match(opponent: pepa, winner: 1, mode: .cricket)
        ]
        let stats = H2HPregameStats.make(series: series(games, key: friendKey), me: me, allMatches: games)
        XCTAssertEqual(stats.chart?.kind, .record)
        XCTAssertEqual(stats.chart?.mine, [1, 1])
        XCTAssertEqual(stats.chart?.theirs, [0, 1])
        XCTAssertFalse(stats.rows.contains { $0.kind == .average })
    }

    func testWinShareNilWithOnlyDraws() {
        let games = [
            match(opponent: pepa, winner: nil, completed: Date().addingTimeInterval(-60)),
            match(opponent: pepa, winner: nil)
        ]
        let stats = H2HPregameStats.make(series: series(games, key: friendKey), me: me, allMatches: games)
        XCTAssertNil(stats.winShare)
    }

    func testWinShareFromDecidedMatches() {
        let games = [
            match(opponent: pepa, winner: 0, completed: Date().addingTimeInterval(-120)),
            match(opponent: pepa, winner: 0, completed: Date().addingTimeInterval(-60)),
            match(opponent: pepa, winner: 1)
        ]
        let stats = H2HPregameStats.make(series: series(games, key: friendKey), me: me, allMatches: games)
        XCTAssertEqual(stats.winShare ?? 0, 2.0 / 3.0, accuracy: 0.001)
    }

    // MARK: První vzájemný zápas

    func testDebutAgainstBotUsesFormAndTargets() {
        let other = Player(name: "Někdo")
        let now = Date()
        let form = [
            match(opponent: other, winner: 0, mine: 45, completed: now.addingTimeInterval(-300)),
            match(opponent: other, winner: 0, mine: 54, completed: now.addingTimeInterval(-200)),
            match(opponent: other, winner: 1, mine: 60, completed: now.addingTimeInterval(-100))
        ]
        let empty = HeadToHead.empty(key: RivalKey(kind: .bot(7)), name: "Viktor", botLevel: 7)
        let stats = H2HPregameStats.make(series: empty, me: me, allMatches: form)
        let bot = BotLevel.get(7)

        XCTAssertTrue(stats.isDebut)
        XCTAssertEqual(stats.chart?.kind, .form)
        XCTAssertEqual(stats.chart?.mine, [45, 54, 60])
        XCTAssertEqual(stats.chart?.reference ?? 0, bot.matchAverage, accuracy: 0.001)
        let average = stats.rows.first { $0.kind == .average }
        XCTAssertEqual(average?.mine ?? 0, 53, accuracy: 0.001)
        XCTAssertEqual(average?.theirs ?? 0, bot.matchAverage, accuracy: 0.001)
        XCTAssertEqual(stats.gapToReference ?? 0, bot.matchAverage - 53, accuracy: 0.001)
        XCTAssertTrue(stats.rows.contains { $0.kind == .oneEightiesPerLeg })
    }

    func testDebutAgainstFriendHasNoOpponentNumbers() {
        let other = Player(name: "Někdo")
        let form = [
            match(opponent: other, winner: 0, mine: 45, completed: Date().addingTimeInterval(-60)),
            match(opponent: other, winner: 0, mine: 54)
        ]
        let empty = HeadToHead.empty(key: friendKey, name: "Pepa")
        let stats = H2HPregameStats.make(series: empty, me: me, allMatches: form)
        XCTAssertFalse(stats.rows.isEmpty)
        XCTAssertTrue(stats.rows.allSatisfy { $0.theirs == nil && $0.better == nil })
        XCTAssertNil(stats.chart?.reference)
        XCTAssertNil(stats.gapToReference)
    }

    func testDebutWithoutX01HasNothing() {
        let empty = HeadToHead.empty(key: RivalKey(kind: .bot(7)), name: "Viktor", botLevel: 7)
        let stats = H2HPregameStats.make(series: empty, me: me, allMatches: [])
        XCTAssertTrue(stats.rows.isEmpty)
        XCTAssertNil(stats.chart)
    }

    func testFormKeepsLastTenOldestFirst() {
        let other = Player(name: "Někdo")
        let now = Date()
        let games = (1...12).map { index in
            match(opponent: other, winner: 0, mine: index, completed: now.addingTimeInterval(Double(index) * 60))
        }
        let empty = HeadToHead.empty(key: RivalKey(kind: .bot(3)), name: "Bot", botLevel: 3)
        let stats = H2HPregameStats.make(series: empty, me: me, allMatches: games.shuffled())
        XCTAssertEqual(stats.chart?.mine, (3...12).map(Double.init))
    }

    func testFormSkipsNewerMatchesWithoutDarts() {
        let other = Player(name: "Někdo")
        let now = Date()
        let withDarts = [
            match(opponent: other, winner: 0, mine: 45, completed: now.addingTimeInterval(-3000)),
            match(opponent: other, winner: 0, mine: 54, completed: now.addingTimeInterval(-2000))
        ]
        let withoutDarts = (1...10).map { index in
            match(opponent: other, winner: 0, completed: now.addingTimeInterval(Double(index) * 60))
        }
        let empty = HeadToHead.empty(key: RivalKey(kind: .bot(5)), name: "Bot", botLevel: 5)
        let stats = H2HPregameStats.make(series: empty, me: me, allMatches: withDarts + withoutDarts)
        XCTAssertEqual(stats.chart?.mine, [45, 54])
        XCTAssertFalse(stats.rows.isEmpty)
    }

    func testOneEightiesPerLegCountsLegsAcrossSets() {
        // Set se uzavřel a engine vynuloval legy ve stavech, odehrané legy jsou jen ve visits.
        var game = match(opponent: Player(name: "Někdo"), winner: 0)
        game.states[0].legs = 0
        game.states[1].legs = 0
        for leg in 1...4 {
            var visit = visit(player: 0, total: leg == 1 ? 180 : 60)
            visit.leg = leg
            game.visits.append(visit)
        }
        let second = match(opponent: Player(name: "Někdo"), winner: 0, mine: 60, completed: Date().addingTimeInterval(-60))
        let empty = HeadToHead.empty(key: RivalKey(kind: .bot(5)), name: "Bot", botLevel: 5)
        let stats = H2HPregameStats.make(series: empty, me: me, allMatches: [second, game])
        let perLeg = stats.rows.first { $0.kind == .oneEightiesPerLeg }
        XCTAssertEqual(perLeg?.mine ?? 0, 1.0 / 5.0, accuracy: 0.0001)
    }

    func testX01SeriesWithoutDartsHasNoOneEightiesRow() {
        let games = [
            match(opponent: pepa, winner: 0, completed: Date().addingTimeInterval(-60)),
            match(opponent: pepa, winner: 1)
        ]
        let stats = H2HPregameStats.make(series: series(games, key: friendKey), me: me, allMatches: games)
        XCTAssertTrue(stats.rows.isEmpty)
        XCTAssertNotNil(stats.winShare)
    }

    func testLongRivalryChartShowsLastTwelve() {
        let now = Date()
        let games = (0..<30).map { index in
            match(opponent: pepa, winner: 0, mine: 30 + index, theirs: 30, completed: now.addingTimeInterval(Double(index) * 60))
        }
        let stats = H2HPregameStats.make(series: series(games, key: friendKey), me: me, allMatches: games)
        XCTAssertEqual(stats.chart?.mine.count, 12)
        XCTAssertEqual(stats.chart?.outcomes.count, 12)
        XCTAssertEqual(stats.chart?.mine.last ?? 0, 59, accuracy: 0.001)
    }

    func testLongCricketRivalryRecordShowsLastTwelve() {
        let now = Date()
        let games = (0..<20).map { index in
            match(opponent: pepa, winner: 0, mode: .cricket, completed: now.addingTimeInterval(Double(index) * 60))
        }
        let stats = H2HPregameStats.make(series: series(games, key: friendKey), me: me, allMatches: games)
        XCTAssertEqual(stats.chart?.kind, .record)
        XCTAssertEqual(stats.chart?.mine.count, 12)
        XCTAssertEqual(stats.chart?.outcomes.count, 12)
        XCTAssertEqual(stats.chart?.mine.last ?? 0, 20, accuracy: 0.001)
    }

    func testBotMatchAverageSubtractsCheckoutCost() {
        XCTAssertEqual(BotLevel.get(1).matchAverage, BotDifficulty.level(1).targetAverage - 6, accuracy: 0.001)
        XCTAssertEqual(BotLevel.get(20).matchAverage, BotDifficulty.level(20).targetAverage - 13, accuracy: 0.001)
    }
}

final class H2HCurveTests: XCTestCase {
    func testCurvePointsSpanRectAndInvertY() {
        let points = H2HCurve.points([0, 10], range: 0...10, in: CGRect(x: 0, y: 0, width: 100, height: 50))
        XCTAssertEqual(points, [CGPoint(x: 0, y: 50), CGPoint(x: 100, y: 0)])
    }

    func testSinglePointSitsInTheMiddle() {
        let points = H2HCurve.points([5], range: 0...10, in: CGRect(x: 0, y: 0, width: 100, height: 50))
        XCTAssertEqual(points, [CGPoint(x: 50, y: 25)])
    }
}
