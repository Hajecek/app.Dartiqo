import XCTest
@testable import Dartiqo

final class BotEngineTests: XCTestCase {
    func testEveryBedResolvesToItself() {
        for segment in 1...20 {
            for multiplier in 1...3 {
                let point = DartboardGeometry.aim(segment: segment, multiplier: multiplier)
                let hit = DartboardGeometry.hit(x: point.x, y: point.y)
                XCTAssertEqual(hit, Dart(segment, multiplier), "\(Dart(segment, multiplier).label) se trefilo jako \(hit.label)")
            }
        }
        XCTAssertEqual(DartboardGeometry.hit(x: 0, y: 0), Dart(25, 2))
        let outer = DartboardGeometry.aim(segment: 25, multiplier: 1)
        XCTAssertEqual(DartboardGeometry.hit(x: outer.x, y: outer.y), Dart(25))
        XCTAssertEqual(DartboardGeometry.hit(x: 0, y: 1.2).segment, 0)
        XCTAssertEqual(DartboardGeometry.segmentOrder.count, 20)
        XCTAssertEqual(DartboardGeometry.segmentOrder.first, 20)
        let neighbors = DartboardGeometry.neighbors(of: 20)
        XCTAssertEqual(neighbors?.clockwise, 1)
        XCTAssertEqual(neighbors?.counterClockwise, 5)
    }

    func testScoresMatchSegmentTimesMultiplier() {
        for segment in 1...20 {
            for multiplier in 1...3 {
                let dart = Dart(segment, multiplier)
                XCTAssertEqual(dart.score, segment * multiplier)
                XCTAssertTrue(dart.isValid)
            }
        }
        XCTAssertEqual(Dart(25, 2).score, 50)
        XCTAssertEqual(Dart.miss.score, 0)
    }

    func testScore126OpensOnNineteenBecauseSingleEighteenCannotFinish() {
        let strong = BotProfile.reference(level: 16)
        let aim = BotCheckoutEngine.planned(
            remaining: 126,
            dartsLeft: 3,
            rule: .double,
            opened: true,
            profile: strong
        )
        XCTAssertEqual(aim, Dart(19, 3))
        XCTAssertNil(Checkout.route(for: 108, darts: 2))
        XCTAssertEqual(Checkout.route(for: 107, darts: 2), [Dart(19, 3), Dart(25, 2)])
        let afterSingleNineteen = BotCheckoutEngine.planned(
            remaining: 107,
            dartsLeft: 2,
            rule: .double,
            opened: true,
            profile: strong
        )
        XCTAssertEqual(afterSingleNineteen, Dart(19, 3))
    }

    func testCheckoutAimChangesAfterEachDart() {
        var game = x01()
        game.players[0].botLevel = 14
        game.states[0].remaining = 80
        let onEighty = Bot.target(in: game, dartsLeft: 3)
        XCTAssertLessThan(onEighty.score, 80)
        XCTAssertGreaterThanOrEqual(onEighty.score, 32)
        XCTAssertFalse(ScoringRules.isBust(remaining: 80, dart: onEighty, rule: .double))
        game.states[0].remaining = 60
        let onSixty = Bot.target(in: game, dartsLeft: 2)
        XCTAssertNotEqual(onSixty, onEighty)
        XCTAssertLessThan(onSixty.score, 60)
        game.states[0].remaining = 32
        XCTAssertEqual(Bot.target(in: game, dartsLeft: 1), Dart(16, 2))
        game.states[0].remaining = 16
        XCTAssertEqual(Bot.target(in: game, dartsLeft: 1), Dart(8, 2))
    }

    func testLiveVisitAimsNextTrebleAfterCover() throws {
        var game = x01()
        game.players[0].botLevel = 16
        game.states[0].remaining = 501
        // pending šipka v návštěvě — liveProjection ji „spotřebuje“, thrown musí jít zvlášť
        try game.recordDart(Dart(20, 3))
        XCTAssertEqual(game.currentDarts.count, 1)
        XCTAssertTrue(game.liveProjection.currentDarts.isEmpty)
        let planned = BotTargetSelector.deterministicAim(
            in: game.liveProjection,
            dartsLeft: 2,
            thrown: game.currentDarts
        )
        XCTAssertEqual(planned, Dart(20, 3))
        var stayed = 0
        for seed in 1...40 {
            var rng = BotRNG(seed: UInt64(seed))
            let shot = BotGameController.simulateDart(in: game, using: &rng)
            if shot.aim == Dart(20, 3) { stayed += 1 }
        }
        XCTAssertGreaterThan(stayed, 25, "Po T20 má bot zůstat na T20, zůstal jen \(stayed)/40")
    }

    func testScoringSetupFollowsHandbook() {
        let strong = BotProfile.reference(level: 14)
        func aim(_ score: Int, darts: Int = 3) -> Dart? {
            ScoringSetup.aim(remaining: score, dartsLeft: darts, rule: .double, profile: strong)
        }
        // 273: T19, T19, S19 → 140
        XCTAssertEqual(aim(273), Dart(19, 3))
        XCTAssertEqual(aim(216, darts: 2), Dart(19, 3))
        XCTAssertEqual(aim(159, darts: 1), Dart(19))
        // 305 a 308 začínají na 18; po S18 se přechází na T20
        XCTAssertEqual(aim(305), Dart(18, 3))
        XCTAssertEqual(aim(287, darts: 2), Dart(20, 3))
        XCTAssertEqual(aim(308), Dart(18, 3))
        XCTAssertEqual(aim(309), Dart(19, 3))
        XCTAssertEqual(aim(303), Dart(19, 3))
        XCTAssertEqual(aim(302), Dart(18, 3))
        XCTAssertEqual(aim(300), Dart(20, 3))
        XCTAssertEqual(aim(310), Dart(20, 3))
        XCTAssertEqual(aim(250), Dart(20, 3))
        // 265 začíná na 19. Po T19 se dál míří na T19, single není plán.
        XCTAssertEqual(aim(265), Dart(19, 3))
        XCTAssertEqual(aim(246, darts: 2), Dart(19, 3))
        XCTAssertEqual(aim(208, darts: 2), Dart(19, 3))
        XCTAssertEqual(aim(189, darts: 1), Dart(19))
        XCTAssertEqual(aim(262), Dart(19, 3))
        XCTAssertEqual(aim(259), Dart(19, 3))
        // Poslední šipka se dopočítá na nejlepší nechání: 227 − T19 = 170.
        XCTAssertEqual(aim(227, darts: 1), Dart(19, 3))
        XCTAssertEqual(aim(230, darts: 1), Dart(20, 3))
        XCTAssertEqual(aim(221, darts: 1), Dart(17, 3))
        XCTAssertEqual(aim(187, darts: 1), Dart(17))
        // 158 − T20 = 98, dvoušipkové zavření na 20 a 19.
        XCTAssertEqual(aim(158, darts: 1), Dart(20, 3))
        XCTAssertEqual(Checkout.route(for: 98, darts: 2), [Dart(20, 3), Dart(19, 2)])
        // Vysoké skóre: 501 jen skóruje (nil → rotace), 489/488 nezačínají na 20.
        XCTAssertNil(aim(501))
        XCTAssertEqual(aim(489), Dart(19, 3))
        XCTAssertEqual(aim(488), Dart(18, 3))
        XCTAssertEqual(
            BotCheckoutEngine.scoringAim(remaining: 273, rule: .double, profile: strong),
            Dart(19, 3)
        )
        XCTAssertEqual(
            BotCheckoutEngine.scoringAim(remaining: 501, rule: .double, profile: strong),
            Dart(20, 3)
        )
        let weak = BotProfile.reference(level: 2)
        XCTAssertNil(ScoringSetup.aim(remaining: 273, dartsLeft: 3, rule: .double, profile: weak))
        XCTAssertEqual(aim(275), Dart(20, 3))
        XCTAssertEqual(aim(255, darts: 2), Dart(25, 2))
    }

    func testShapedCheckouts() {
        let strong = BotProfile.reference(level: 16)
        func planned(_ score: Int, darts: Int = 3, thrown: [Dart] = []) -> Dart {
            BotCheckoutEngine.planned(
                remaining: score,
                dartsLeft: darts,
                rule: .double,
                opened: true,
                profile: strong,
                thrown: thrown
            )
        }
        XCTAssertEqual(Checkout.route(for: 119)?.first, Dart(19, 3))
        XCTAssertEqual(planned(119), Dart(19, 3))
        XCTAssertEqual(Checkout.route(for: 135)?.first, Dart(25, 2))
        XCTAssertEqual(planned(135), Dart(25, 2))
        XCTAssertEqual(Checkout.route(for: 110, darts: 2), [Dart(20, 3), Dart(25, 2)])
        XCTAssertEqual(Checkout.route(for: 96, darts: 2)?.first, Dart(20, 3))
        XCTAssertEqual(Checkout.route(for: 101, darts: 2), [Dart(17, 3), Dart(25, 2)])
        XCTAssertEqual(planned(121), Dart(25, 2))
        var bulls = 0
        var twenties = 0
        for seed in 1...80 {
            var rng = BotRNG(seed: UInt64(seed))
            let shot = BotCheckoutEngine.aim(
                remaining: 121,
                dartsLeft: 3,
                rule: .double,
                opened: true,
                profile: strong,
                using: &rng
            )
            if shot == Dart(25, 2) { bulls += 1 }
            if shot == Dart(20, 3) { twenties += 1 }
        }
        XCTAssertGreaterThan(bulls, 20, "Střed vyšel jen \(bulls)/80")
        XCTAssertGreaterThan(twenties, 20, "Dvacítka vyšla jen \(twenties)/80")
        XCTAssertEqual(planned(116, darts: 1), Dart(20, 3))
        XCTAssertEqual(planned(116, darts: 1, thrown: packedTreble(segment: 20)), Dart(19, 3))
        XCTAssertEqual(planned(179, darts: 1), Dart(20, 3))
        XCTAssertEqual(planned(210, darts: 1), Dart(20, 3))
        // Malý treble jen kvůli 170 se nehází: 173 → T1 jsou tři body, 220 → bull je těžší než T20.
        XCTAssertEqual(planned(173, darts: 1), Dart(20, 3))
        XCTAssertEqual(planned(220, darts: 1), Dart(20, 3))
        // Single na velkém čísle kvůli 170 zůstává.
        XCTAssertEqual(planned(188, darts: 1), Dart(18))
        // 36 je D18. Po S18 zbývá 18 a poslední šipka jde na D9, ne na S16.
        XCTAssertEqual(planned(36), Dart(18, 2))
        XCTAssertEqual(planned(36, darts: 1), Dart(18, 2))
        XCTAssertEqual(planned(18, darts: 2), Dart(9, 2))
        XCTAssertEqual(planned(18, darts: 1), Dart(9, 2))
        var afterMiss = BotRNG(seed: 7)
        XCTAssertEqual(
            BotCheckoutEngine.aim(
                remaining: 18,
                dartsLeft: 1,
                rule: .double,
                opened: true,
                profile: strong,
                using: &afterMiss
            ),
            Dart(9, 2)
        )
        var awkward = 0
        var plain = 0
        for seed in 1...80 {
            var above = BotRNG(seed: UInt64(seed))
            var onFinish = BotRNG(seed: UInt64(seed))
            let chase = BotCheckoutEngine.aim(
                remaining: 179,
                dartsLeft: 1,
                rule: .double,
                opened: true,
                profile: strong,
                opponentAboveCheckout: true,
                using: &above
            )
            let score = BotCheckoutEngine.aim(
                remaining: 179,
                dartsLeft: 1,
                rule: .double,
                opened: true,
                profile: strong,
                opponentAboveCheckout: false,
                using: &onFinish
            )
            if chase == Dart(9) { awkward += 1 }
            if score == Dart(9) { plain += 1 }
            XCTAssertEqual(score.multiplier, 3)
            XCTAssertTrue((18...20).contains(score.segment))
        }
        XCTAssertEqual(plain, 0)
        XCTAssertGreaterThan(awkward, 4, "Single na 170 vyšel jen \(awkward)/80")
        XCTAssertLessThan(awkward, 50, "Single na 170 vyšel \(awkward)/80, má být jen občas")
    }

    /// Poslední šipka v ruce a zavřít nejde: bot si nechá double. Vnější bull nevyhrává jen proto, že je to 25.
    func testLastDartLeavesADouble() {
        let strong = BotProfile.reference(level: 16)
        func last(_ score: Int) -> Dart {
            BotCheckoutEngine.planned(remaining: score, dartsLeft: 1, rule: .double, opened: true, profile: strong)
        }
        // 60 je S20 a zbyde 40. Vnější bull by nechal 35.
        XCTAssertEqual(last(60), Dart(20))
        XCTAssertEqual(last(56), Dart(16))
        XCTAssertEqual(last(100), Dart(20, 3))
        XCTAssertEqual(last(88), Dart(16, 3))
        XCTAssertEqual(last(86), Dart(18, 3))
        XCTAssertEqual(last(72), Dart(16, 3))
        XCTAssertEqual(last(64), Dart(16, 3))
        // Když double nechat nejde, skóruje se na velkém treblu.
        XCTAssertEqual(last(163), Dart(20, 3))
        XCTAssertEqual(last(103), Dart(20, 3))
        // Pod 41 single, po kterém zbyde D8. S20 z 25 by nechalo pětku.
        XCTAssertEqual(last(25), Dart(9))
        XCTAssertEqual(last(23), Dart(7))
        // Od 41 do 60 vždycky single na double.
        for score in 41...60 where score != 50 {
            let dart = last(score)
            let leave = score - dart.score
            XCTAssertEqual(dart.multiplier, 1, "\(score): \(dart.label)")
            XCTAssertTrue(leave % 2 == 0 && (2...40).contains(leave), "\(score): \(dart.label) nechá \(leave)")
        }
        for score in 2...170 {
            XCTAssertNotEqual(last(score), Dart(25), "\(score) míří na vnější bull")
        }
    }

    /// Bogey s poslední šipkou: skóruje se na T20. Single na 154 nebo 150 nechá stejně těžké zavření,
    /// jen o čtyřicet bodů dál, a T20 může nechat 109.
    func testLastDartOnBogeyScores() {
        let strong = BotProfile.reference(level: 16)
        func last(_ score: Int) -> Dart {
            BotCheckoutEngine.planned(remaining: score, dartsLeft: 1, rule: .double, opened: true, profile: strong)
        }
        for score in [169, 168, 166, 165, 163, 162] {
            XCTAssertEqual(last(score), Dart(20, 3), "\(score) hází \(last(score).label)")
        }
        // Výjimka z příručky: 273 → T19 T19 S19. Ze 159 single 19 a zbyde 140.
        XCTAssertEqual(last(159), Dart(19))
    }

    /// Dvě šipky na zavření: single a double. Treble pod desítkou je nouzovka, ne první volba.
    func testFinishOpensOnSingleNotSmallTreble() {
        let strong = BotProfile.reference(level: 16)
        func open(_ score: Int, darts: Int = 2) -> Dart {
            BotCheckoutEngine.planned(remaining: score, dartsLeft: darts, rule: .double, opened: true, profile: strong)
        }
        XCTAssertEqual(open(58), Dart(18))
        XCTAssertEqual(open(56), Dart(16))
        XCTAssertEqual(open(58, darts: 3), Dart(18))
        // 61, 64 a 67 jdou přes běžný treble na D8, ne přes T7, T8 a T9 na D20.
        XCTAssertEqual(open(61), Dart(15, 3))
        XCTAssertEqual(open(64), Dart(16, 3))
        XCTAssertEqual(open(67), Dart(17, 3))
        XCTAssertEqual(open(61, darts: 3), Dart(15, 3))
        for score in 2...170 {
            for darts in [2, 3] {
                let dart = open(score, darts: darts)
                XCTAssertFalse(dart.multiplier == 3 && dart.segment < 10, "\(score) se \(darts) šipkami začíná na \(dart.label)")
            }
        }
    }

    /// Honba za 170 je single ze 171–190. Ze 170 a níž by jen vyměnila zavření za horší.
    func testChaseSingleOnlyLeavesExactly170() {
        let strong = BotProfile.reference(level: 16)
        for score in [170, 167, 164, 161] {
            for seed in 1...80 {
                var rng = BotRNG(seed: UInt64(seed))
                let shot = BotCheckoutEngine.aim(
                    remaining: score,
                    dartsLeft: 1,
                    rule: .double,
                    opened: true,
                    profile: strong,
                    opponentAboveCheckout: true,
                    using: &rng
                )
                XCTAssertEqual(shot, Dart(20, 3), "\(score), seed \(seed): \(shot.label)")
            }
        }
    }

    func testScoringAimMovesDownTreblesAfterCover() {
        let strong = BotProfile.reference(level: 16)
        let ladder = BotCheckoutEngine.scoringLadder(for: strong)
        XCTAssertEqual(ladder.prefix(3).map { $0 }, [20, 19, 18])
        XCTAssertEqual(BotCheckoutEngine.scoringBedIndex(thrown: [], ladder: ladder, profile: strong), 0)
        // Jedna T20 ve středu treble pořád nechá místo — bot zůstává.
        XCTAssertTrue(BotCheckoutEngine.trebleHasRoom(segment: 20, occupied: [Dart(20, 3)], profile: strong))
        XCTAssertEqual(
            BotCheckoutEngine.scoringBedIndex(thrown: [Dart(20, 3)], ladder: ladder, profile: strong),
            0
        )
        // Podhoz do 19 bez treble přeskakuje na 18. Trefená T19 se na 19 nechá.
        XCTAssertEqual(
            BotCheckoutEngine.scoringBedIndex(thrown: [Dart(19)], ladder: ladder, profile: strong),
            2
        )
        XCTAssertEqual(
            BotCheckoutEngine.scoringBedIndex(thrown: [Dart(20, 3), Dart(19)], ladder: ladder, profile: strong),
            2
        )
        XCTAssertEqual(
            BotCheckoutEngine.scoringBedIndex(thrown: [Dart(20, 3), Dart(19, 3)], ladder: ladder, profile: strong),
            1
        )
        // Zakrytá dvacítka a minutý treble (S20 po T20) schází na 19.
        XCTAssertEqual(
            BotCheckoutEngine.scoringBedIndex(thrown: [Dart(20, 3), Dart(20)], ladder: ladder, profile: strong),
            1
        )
        // Vedlejší segment (1 nebo 5) sám o sobě z T20 nesestěhuje.
        XCTAssertEqual(
            BotCheckoutEngine.scoringBedIndex(thrown: [Dart(1)], ladder: ladder, profile: strong),
            0
        )
        XCTAssertEqual(
            BotCheckoutEngine.scoringAim(remaining: 501, rule: .double, profile: strong, thrown: [Dart(1)]),
            Dart(20, 3)
        )
        let afterCover = BotCheckoutEngine.scoringAim(
            remaining: 441,
            rule: .double,
            profile: strong,
            thrown: [Dart(20, 3)]
        )
        XCTAssertEqual(afterCover, Dart(20, 3))
        XCTAssertFalse(BotCheckoutEngine.trebleHasRoom(segment: 20, occupied: packedTreble(segment: 20), profile: strong))
        let weak = BotProfile.reference(level: 2)
        let weakLadder = BotCheckoutEngine.scoringLadder(for: weak)
        // Slabý bot po zásahu / sousedovi často zůstane na stejné terci (deterministicky pod prahem).
        XCTAssertEqual(
            BotCheckoutEngine.scoringBedIndex(thrown: [Dart(20, 3)], ladder: weakLadder, profile: weak),
            0
        )
        XCTAssertEqual(
            BotCheckoutEngine.scoringBedIndex(thrown: [Dart(1)], ladder: weakLadder, profile: weak),
            0
        )
    }

    func testOutRulesAndBustStayLegal() throws {
        for rule in OutRule.allCases {
            var game = x01(rule: rule)
            game.players[0].botLevel = 12
            game.players[1].botLevel = 12
            var rng = BotRNG(seed: rule == .double ? 91 : rule == .straight ? 92 : 93)
            for _ in 0..<40 {
                if game.finished { break }
                let darts = Bot.visit(in: game, using: &rng)
                XCTAssertFalse(darts.isEmpty)
                XCTAssertLessThanOrEqual(darts.count, 3)
                XCTAssertTrue(darts.allSatisfy(\.isValid))
                XCTAssertTrue(darts.allSatisfy { (0...60).contains($0.score) || $0.score == 50 || $0.score == 25 })
                try game.submit(darts)
                if let visit = game.visits.last, visit.checkout {
                    XCTAssertTrue(rule.allows(visit.darts.last ?? .miss))
                    XCTAssertEqual(game.states[visit.player].remaining, 0)
                }
                if game.legWinner != nil && !game.finished {
                    game.nextLeg()
                    game.autoResolveDecidingStarterIfNeeded()
                }
            }
        }

        var stuck = x01()
        stuck.states[0].remaining = 2
        XCTAssertEqual(Bot.target(in: stuck, dartsLeft: 3).multiplier, 2)
        try stuck.submit([Dart(20, 3)])
        XCTAssertTrue(stuck.visits.last?.bust == true)
        XCTAssertEqual(stuck.states[0].remaining, 2)
        XCTAssertNil(stuck.legWinner)

        var one = x01()
        one.states[0].remaining = 1
        XCTAssertEqual(Bot.target(in: one, dartsLeft: 1), Dart(1, 2))
        try one.submit([Dart(1)])
        XCTAssertTrue(one.visits.last?.bust == true)
        XCTAssertNil(one.legWinner)
    }

    func testStraightAndMasterCanFinish() throws {
        var straight = x01(rule: .straight)
        straight.states[0].remaining = 20
        let straightAim = Bot.target(in: straight, dartsLeft: 1)
        XCTAssertEqual(straightAim.score, 20)
        try straight.submit([straightAim])
        XCTAssertEqual(straight.legWinner, 0)

        var master = x01(rule: .master)
        master.states[0].remaining = 60
        XCTAssertEqual(Bot.target(in: master, dartsLeft: 1), Dart(20, 3))
        try master.submit([Dart(20, 3)])
        XCTAssertEqual(master.legWinner, 0)
    }

    func testVisitNeverExceedsThreeAndIsDeterministic() {
        var game = x01()
        game.players[0].botLevel = 8
        var first = BotRNG(seed: 42)
        var second = BotRNG(seed: 42)
        let a = Bot.visit(in: game, using: &first)
        let b = Bot.visit(in: game, using: &second)
        XCTAssertEqual(a, b)
        XCTAssertLessThanOrEqual(a.count, 3)
        XCTAssertFalse(a.isEmpty)
    }

    func testStatisticsUseRealVisitsOnce() throws {
        var game = Match(
            config: GameConfig(mode: .x01, startingScore: 501, outRule: .double, legsToWin: 1),
            players: [Player(name: "A")]
        )
        try game.submit([Dart(20, 3), Dart(20, 3), Dart(20, 3)])
        try game.submit([Dart(20, 3), Dart(20, 3), Dart(20, 3)])
        try game.submit([Dart(20, 3), Dart(19, 3), Dart(12, 2)])
        let stats = BotStatistics.make(from: game, player: 0)
        XCTAssertEqual(stats.darts, 9)
        XCTAssertEqual(stats.count180, 2)
        XCTAssertEqual(stats.busts, 0)
        XCTAssertEqual(stats.legsWon, 1)
        XCTAssertEqual(stats.bestLegDarts, 9)
        XCTAssertEqual(stats.threeDartAverage, game.average(for: 0), accuracy: 0.001)
        XCTAssertEqual(stats.checkoutAttempts, 1)
        XCTAssertEqual(stats.highestCheckout, 141)
        let again = BotStatistics.make(from: game, player: 0)
        XCTAssertEqual(again.darts, stats.darts)
        XCTAssertEqual(again.checkoutAttempts, stats.checkoutAttempts)
    }

    func testHigherLevelsScoreMoreOnTreble20() {
        var averages: [Double] = []
        for level in [1, 5, 10, 15, 20] {
            var rng = BotRNG(seed: UInt64(level) &* 17)
            var sum = 0
            for _ in 0..<2_000 {
                let dart = Bot.throwDart(at: Dart(20, 3), level: level, using: &rng)
                XCTAssertTrue(dart.isValid)
                XCTAssertLessThanOrEqual(dart.score, 60)
                sum += dart.score
            }
            averages.append(Double(sum) / 2_000)
        }
        for index in averages.indices.dropFirst() {
            XCTAssertLessThan(averages[index - 1], averages[index], "Úroveň \(index) nemá vyšší zásah než předchozí: \(averages)")
        }
    }

    func testDoubleHitRisesWithLevel() {
        let low = BotCalibrationEngine.doubleHitRate(level: 1, attempts: 2_500, seed: 11)
        let mid = BotCalibrationEngine.doubleHitRate(level: 10, attempts: 2_500, seed: 11)
        let high = BotCalibrationEngine.doubleHitRate(level: 20, attempts: 2_500, seed: 11)
        XCTAssertLessThan(low, mid)
        XCTAssertLessThan(mid, high)
        XCTAssertLessThan(low, 0.08)
        XCTAssertGreaterThan(high, 0.35)
    }

    func testTrebleTwentyAverageSitsOnAdvertisedLevel() {
        for level in [5, 9, 12, 16, 20] {
            let profile = BotProfile.reference(level: level)
            var rng = BotRNG(seed: 11)
            var sum = 0
            let n = 6_000
            var form = BotVisitForm.neutral
            for index in 0..<n {
                if index % 3 == 0 {
                    form = BotFormEngine.sample(consistency: profile.consistency, using: &rng)
                }
                sum += DartThrowSimulator.throw(at: Dart(20, 3), profile: profile, form: form, using: &rng).score
            }
            let mean3 = Double(sum) / Double(n) * 3
            XCTAssertEqual(mean3, profile.targetAverage, accuracy: 8, "Level \(level) T20 \(mean3) mimo \(profile.targetAverage)")
        }
    }

    func testReferenceLevelsApproachTargets() {
        for level in 1...BotDifficulty.count {
            let isolated = BotCalibrationEngine.doubleHitRate(level: level, attempts: 2_500, seed: 7)
            let targetDouble = BotDifficulty.level(level).targetDoubleHit
            XCTAssertEqual(isolated, targetDouble, accuracy: 0.025, "Level \(level) double \(isolated) mimo \(targetDouble)")
        }
        // Tabulkový průměr je skórování: na něm sedí T20 a první devítka. Celý leg vychází níž
        // o cenu zavírání, viz `assertClosingCost`.
        for level in [1, 5, 10, 15, 20] {
            let report = BotCalibrationEngine.simulate(level: level, legs: 60, seed: 21)
            XCTAssertEqual(report.first9Average, report.targetAverage, accuracy: 12, "Level \(level) první devítka \(report.first9Average)")
            assertClosingCost(report, within: 5...21)
            XCTAssertGreaterThan(report.dartsPerLeg, 8)
            XCTAssertLessThan(report.dartsPerLeg, 160)
        }
    }

    /// Průměr nesmí vzniknout tak, že bot skóruje o třídu výš a pak dlouho zavírá.
    func testMidLevelScoresLikeItsAverage() {
        for level in [9, 14] {
            let report = BotCalibrationEngine.simulate(level: level, legs: 150, seed: 33)
            XCTAssertEqual(report.first9Average, report.targetAverage, accuracy: 10, "Level \(level) první devítka \(report.first9Average)")
            XCTAssertEqual(report.doubleHitRate, report.targetDoubleHit, accuracy: 0.06, "Level \(level) double \(report.doubleHitRate)")
            assertClosingCost(report, within: 6...19)
        }
    }

    /// Kalibrace čísluje legy v posledních bajtech ID zápasu. Každý leg musí dostat vlastní formu,
    /// jinak celá dávka hraje jednu a tu samou a průměr se s počtem legů neustálí.
    func testCalibrationLegsGetTheirOwnForm() {
        let seeds = Set((0..<200).map { index in
            BotFormEngine.visitSeed(
                matchID: BotCalibrationEngine.stableID(33 ^ 0xA5A5, UInt64(index) &+ 99),
                leg: 1,
                player: 0,
                completedVisits: 0
            )
        })
        XCTAssertEqual(seeds.count, 200)
        // 400 legů: mezi dvojicemi seedů se průměr liší nejvýš asi o 3 body, u 150 legů to bylo až 4,9.
        let one = BotCalibrationEngine.simulate(level: 12, legs: 400, seed: 3).threeDartAverage
        let other = BotCalibrationEngine.simulate(level: 12, legs: 400, seed: 4).threeDartAverage
        XCTAssertEqual(one, other, accuracy: 5, "Průměr 400 legů se mezi seedy liší: \(one) a \(other)")
    }

    func testCustomBotWithSharpDoublesScoresLess() {
        let usual = BotProfile.custom(average: 57.5, checkout: 0.20)
        let sharp = BotProfile.custom(average: 57.5, checkout: 0.50)
        let blunt = BotProfile.custom(average: 57.5, checkout: 0.08)
        XCTAssertGreaterThan(sharp.tripleSigma, usual.tripleSigma)
        XCTAssertLessThan(blunt.tripleSigma, usual.tripleSigma)
        XCTAssertLessThan(sharp.doubleSigma, usual.doubleSigma)
    }

    func testStylesAreNotIdentical() {
        let scoring = BotProfile.reference(level: 12, style: .scoringSpecialist)
        let finish = BotProfile.reference(level: 12, style: .checkoutSpecialist)
        let wild = BotProfile.reference(level: 12, style: .unpredictable)
        let calm = BotProfile.reference(level: 12, style: .consistent)
        XCTAssertLessThan(scoring.tripleSigma, finish.tripleSigma)
        XCTAssertLessThan(finish.doubleSigma, scoring.doubleSigma)
        XCTAssertLessThan(wild.consistency, calm.consistency)
        let left = BotProfile.make(level: 12, identity: 3)
        let right = BotProfile.make(level: 12, identity: 9)
        XCTAssertNotEqual(left.tripleSigma, right.tripleSigma)
    }

    func testCustomBotKeepsRequestedAverageAndCheckout() {
        let level = BotDifficulty.level(10)
        let matched = BotProfile.custom(average: level.targetAverage, checkout: level.targetDoubleHit)
        XCTAssertEqual(matched.tripleSigma, level.tripleSigma, accuracy: 0.0001)
        XCTAssertEqual(matched.doubleSigma, level.doubleSigma, accuracy: 0.0001)
        XCTAssertEqual(BotDifficulty.nearestLevel(forAverage: 17.5), 1)
        XCTAssertEqual(BotDifficulty.nearestLevel(forAverage: 112.5), 20)

        let soft = BotProfile.custom(average: 40, checkout: 0.10)
        let hard = BotProfile.custom(average: 90, checkout: 0.40)
        XCTAssertEqual(soft.targetAverage, 40, accuracy: 0.01)
        XCTAssertEqual(soft.targetDoubleHit, 0.10, accuracy: 0.001)
        XCTAssertLessThan(hard.tripleSigma, soft.tripleSigma)
        XCTAssertLessThan(hard.doubleSigma, soft.doubleSigma)

        let plain = BotProfile.custom(average: 70, checkout: 0.25, style: .balanced)
        let finisher = BotProfile.custom(average: 70, checkout: 0.25, style: .checkoutSpecialist)
        let calm = BotProfile.custom(average: 70, checkout: 0.25, style: .consistent)
        let wild = BotProfile.custom(average: 70, checkout: 0.25, style: .unpredictable)
        XCTAssertEqual(finisher.tripleSigma, plain.tripleSigma, accuracy: 0.0001)
        XCTAssertEqual(finisher.doubleSigma, plain.doubleSigma, accuracy: 0.0001)
        XCTAssertGreaterThan(finisher.checkoutIntelligence, plain.checkoutIntelligence)
        XCTAssertNotEqual(finisher.preferredDoubles, plain.preferredDoubles)
        XCTAssertGreaterThan(calm.consistency, wild.consistency)

        let player = Player(name: "Karel", botLevel: 8, botStyle: .tactical, botAverage: 55, botCheckout: 0.2)
        let fromPlayer = BotProfile.from(player: player)
        XCTAssertEqual(fromPlayer.targetAverage, 55, accuracy: 0.01)
        XCTAssertEqual(fromPlayer.targetDoubleHit, 0.2, accuracy: 0.001)
        XCTAssertEqual(fromPlayer.style, .tactical)
        XCTAssertEqual(fromPlayer.name, "Karel")

        let mortal = BotProfile.custom(average: 80, checkout: 0.52)
        let closer = BotProfile.custom(average: 80, checkout: 1, consistency: 0.95, pressure: 0.1, intelligence: 0.2)
        XCTAssertLessThan(closer.doubleSigma, mortal.doubleSigma)
        XCTAssertLessThan(closer.doubleSigma, 0.006)
        XCTAssertEqual(closer.consistency, 0.95, accuracy: 0.001)
        XCTAssertEqual(closer.pressureResistance, 0.1, accuracy: 0.001)
        XCTAssertEqual(closer.checkoutIntelligence, 0.2, accuracy: 0.001)
    }

    func testAdaptiveMapsAveragesAndDoesNotScriptAWin() {
        XCTAssertEqual(AdaptiveBotEngine.level(forThreeDartAverage: 17.5), 1)
        XCTAssertEqual(AdaptiveBotEngine.level(forThreeDartAverage: 62.5), 10)
        XCTAssertEqual(AdaptiveBotEngine.level(forThreeDartAverage: 112.5), 20)
        XCTAssertEqual(AdaptiveBotEngine.level(forThreeDartAverage: 200), 20)
        XCTAssertEqual(AdaptiveBotEngine.challenge(base: 10, recentWinRate: 0.8, unstable: false), 11)
        XCTAssertEqual(AdaptiveBotEngine.challenge(base: 10, recentWinRate: 0.2, unstable: false), 9)
        XCTAssertEqual(AdaptiveBotEngine.challenge(base: 10, recentWinRate: 0.9, unstable: true), 10)
        XCTAssertEqual(AdaptiveBotEngine.recommendedLevel(matches: [], playerID: UUID()), AdaptiveBotEngine.fallbackLevel)
    }

    func testBotFinishes501WithoutIllegalCheckout() throws {
        var game = x01()
        game.players[0].botLevel = 15
        game.players[1].botLevel = 6
        var rng = BotRNG(seed: 404)
        for _ in 0..<2_000 {
            if game.finished { break }
            let before = game.visits.count
            let darts = Bot.visit(in: game, using: &rng)
            XCTAssertLessThanOrEqual(darts.count, 3)
            try game.submit(darts)
            XCTAssertEqual(game.visits.count, before + 1)
            if game.legWinner != nil && !game.finished {
                game.nextLeg()
                game.autoResolveDecidingStarterIfNeeded()
            }
        }
        XCTAssertTrue(game.finished)
        for visit in game.visits where visit.checkout {
            let rule = game.config.outRule(for: visit.player)
            XCTAssertTrue(rule.allows(visit.darts.last ?? .miss))
            XCTAssertLessThanOrEqual(visit.darts.count, 3)
        }
    }

    /// Cena zavírání je rozdíl mezi první devítkou a průměrem celého legu.
    /// Tabulka úrovní je fit na skórování, takže celý leg vychází pod ní: i profík se 40 % na double
    /// má první devítku asi o deset bodů nad průměrem zápasu. Pod dolní mezí by bot zavíral zadarmo,
    /// nad horní skóruje o třídy výš, než kolik pak uhraje.
    private func assertClosingCost(
        _ report: BotCalibrationReport,
        within band: ClosedRange<Double>,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        let cost = report.first9Average - report.threeDartAverage
        XCTAssertTrue(
            band.contains(cost),
            "Level \(report.level): první devítka \(report.first9Average), celý leg \(report.threeDartAverage), cena zavírání \(cost) mimo \(band)",
            file: file,
            line: line
        )
    }

    private func packedTreble(segment: Int) -> [Dart] {
        guard let index = BoardGeometry.sectors.firstIndex(of: segment) else { return [Dart(segment, 3)] }
        let center = -Double.pi / 2 + Double(index) * .pi / 10
        let radius = (BoardGeometry.tripleInner + BoardGeometry.tripleOuter) / 2
        return stride(from: -0.14, through: 0.14, by: 0.028).map { offset in
            let angle = center + offset
            return Dart(segment, 3, x: cos(angle) * radius, y: sin(angle) * radius)
        }
    }

    private func x01(rule: OutRule = .double, legs: Int = 2) -> Match {
        Match(config: GameConfig(mode: .x01, outRule: rule, legsToWin: legs), players: [Player(name: "A"), Player(name: "B")])
    }
}
