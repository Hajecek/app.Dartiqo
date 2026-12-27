import XCTest
@testable import Dartiqo

final class TrainingEngineTests: XCTestCase {
    func testCatalogHasEightyOnePlayableGames() {
        XCTAssertEqual(TrainingCatalog.all.count, 81)
        XCTAssertEqual(Set(TrainingCatalog.all.map(\.id)).count, 81)
        XCTAssertEqual(Set(TrainingCatalog.all.map(\.number)), Set(1...81))
        for definition in TrainingCatalog.all {
            XCTAssertFalse(definition.title.isEmpty, definition.id)
            XCTAssertFalse(definition.rules.isEmpty, definition.id)
            XCTAssertFalse(definition.summary.isEmpty, definition.id)
        }
    }

    func testPerfectPlaySucceedsAndMissesFail() {
        for definition in TrainingCatalog.all {
            let won = play(definition, perfectly: true)
            XCTAssertTrue(won.result?.success == true, "\(definition.id) perfect: \(won.result?.summary ?? "bez výsledku")")
            let lost = play(definition, perfectly: false)
            XCTAssertEqual(lost.status, .completed, definition.id)
            XCTAssertFalse(lost.result?.success == true, "\(definition.id) misses still won: \(lost.result?.summary ?? "")")
            // Samá minutí nesmí dát přesnost ani XP za ni.
            XCTAssertEqual(lost.result?.accuracy ?? 0, 0, "\(definition.id) přesnost ze samých minutí")
            XCTAssertNil(accuracyLine(lost, definition), "\(definition.id) XP za přesnost ze samých minutí")
        }
    }

    func testTrebleIsNotAnySixty() {
        let definition = TrainingCatalog.find("treble-20")!
        var session = start(definition)
        for _ in 0..<30 {
            TrainingEngine.record(.dart(Dart(20, 1)), into: &session, at: session.startedAt)
        }
        XCTAssertEqual(session.result?.success, false)
        XCTAssertEqual(session.result?.hits, 0)
    }

    func testBustRestoresCheckoutAndDoubleOutRejectsSingle() {
        let definition = TrainingCatalog.find("checkout-40")!
        // Dvě návštěvy: po přehozu se vrací 40 a hraje se dál.
        var config = TrainingConfig(level: .advanced)
        config.rounds = 2
        var retry = TrainingEngine.start(definition: definition, config: config, owner: UUID(), seed: 42, now: Date(timeIntervalSince1970: 1_700_000_000), names: ["Hráč"])
        TrainingEngine.record(.dart(Dart(20, 1)), into: &retry, at: retry.startedAt)
        TrainingEngine.record(.dart(Dart(20, 1)), into: &retry, at: retry.startedAt)
        let restored = TrainingEngine.project(retry, at: retry.startedAt)
        XCTAssertEqual(restored.scoreText, "40")
        XCTAssertEqual(restored.feedback, .bust)
        XCTAssertFalse(restored.finished)
        XCTAssertEqual(retry.status, .playing)

        // Katalogová hra má na 40 jedinou návštěvu. Přehoz ji ukončí a skóre je počet zavření.
        var session = start(definition)
        TrainingEngine.record(.dart(Dart(20, 1)), into: &session, at: session.startedAt)
        TrainingEngine.record(.dart(Dart(20, 1)), into: &session, at: session.startedAt)
        let projection = TrainingEngine.project(session, at: session.startedAt)
        XCTAssertTrue(projection.finished)
        XCTAssertEqual(projection.scoreText, "0/1")
        XCTAssertGreaterThan(projection.result?.busts ?? session.result?.busts ?? 0, 0)
        XCTAssertNotEqual(session.result?.success, true)
    }

    func testBogeysAreNotFinishable() {
        for score in [1, 159, 162, 163, 165, 166, 168, 169] {
            XCTAssertFalse(Checkout.canFinish(score), "\(score)")
        }
        XCTAssertTrue(Checkout.canFinish(170))
        XCTAssertTrue(Checkout.canFinish(40))
        let game = start(TrainingCatalog.find("checkout-1-100")!)
        XCTAssertFalse(game.assignment.leaves.contains(1))
        XCTAssertTrue(game.assignment.bogeys.contains(1))
    }

    func testDoubleInIgnoresSingles() {
        let outcome = ScoringRules.applyVisit(remaining: 81, opened: false, darts: [Dart(20, 1), Dart(20, 2)], rule: .double, doubleIn: true)
        XCTAssertEqual(outcome.remaining, 41)
        XCTAssertTrue(outcome.opened)
        XCTAssertFalse(outcome.bust)
    }

    func testUndoRestoresTargetAndResumeMatchesThrows() {
        let definition = TrainingCatalog.find("around-clock")!
        var session = start(definition)
        TrainingEngine.record(.dart(Dart(1)), into: &session, at: session.startedAt)
        XCTAssertEqual(TrainingEngine.project(session).target, "2")
        TrainingEngine.undo(&session)
        XCTAssertEqual(TrainingEngine.project(session).target, "1")
        XCTAssertEqual(session.status, .playing)
        let snapshot = session
        TrainingEngine.record(.dart(Dart(1)), into: &session, at: session.startedAt)
        let replay = TrainingSession(id: snapshot.id, owner: snapshot.owner, definitionID: snapshot.definitionID, config: snapshot.config, seed: snapshot.seed, kind: snapshot.kind, assignment: snapshot.assignment, actions: [.dart(Dart(1))], players: 1, names: ["Hráč"], startedAt: snapshot.startedAt)
        XCTAssertEqual(TrainingEngine.project(session).target, TrainingEngine.project(replay).target)
    }

    func testRestartClearsProgressWithoutResult() {
        var session = start(TrainingCatalog.find("jdc")!)
        TrainingEngine.record(.dart(Dart(20, 2)), into: &session, at: session.startedAt)
        TrainingEngine.restart(&session)
        XCTAssertTrue(session.actions.isEmpty)
        XCTAssertNil(session.result)
        XCTAssertEqual(session.status, .playing)
    }

    func testTimeLimitEndsRush() {
        var session = start(TrainingCatalog.find("rush")!)
        let later = session.startedAt.addingTimeInterval(120)
        TrainingEngine.sync(&session, at: later)
        XCTAssertEqual(session.status, .completed)
        XCTAssertEqual(session.result?.success, false)
    }

    func testXPAwardsOnceAndDropsAfterRepeats() {
        let definition = TrainingCatalog.find("checkout-40")!
        let result = TrainingResult(success: true, score: 40, higherIsBetter: true, darts: 1, hits: 1, accuracy: 1, bestStreak: 1, summary: "ok")
        let first = TrainingRewards.award(definition: definition, config: TrainingConfig(), result: result, completionsToday: 0, isRecord: true, isDaily: false, isWeekly: false)
        let farm = TrainingRewards.award(definition: definition, config: TrainingConfig(), result: result, completionsToday: 3, isRecord: true, isDaily: true, isWeekly: true)
        XCTAssertGreaterThan(first.total, 40)
        XCTAssertTrue(first.lines.contains { $0.id == "base" })
        XCTAssertTrue(first.lines.contains { $0.id == "success" })
        XCTAssertEqual(farm.total, 4)
        XCTAssertEqual(farm.lines.map(\.id), ["farm"])
        let empty = TrainingRewards.award(definition: definition, config: TrainingConfig(), result: TrainingResult(), completionsToday: 0, isRecord: false, isDaily: false, isWeekly: false)
        XCTAssertEqual(empty.total, 0)
        XCTAssertFalse(empty.hasAward)
    }

    func testX01RulesStayAlignedWithMatch() throws {
        let outcome = ScoringRules.applyVisit(remaining: 501, opened: true, darts: [Dart(20, 3), Dart(20, 3), Dart(20, 3)], rule: .double, doubleIn: false)
        var match = Match(config: GameConfig(), players: [Player(name: "A"), Player(name: "B")])
        try match.submit([Dart(20, 3), Dart(20, 3), Dart(20, 3)])
        XCTAssertEqual(outcome.remaining, match.states[0].remaining)
        XCTAssertFalse(outcome.bust)
        let bust = ScoringRules.applyVisit(remaining: 40, opened: true, darts: [Dart(20, 1), Dart(20, 1)], rule: .double, doubleIn: false)
        XCTAssertTrue(bust.bust)
        XCTAssertEqual(bust.remaining, 40)
    }

    func testCoachAsksForDiagnosisWithoutData() {
        let tip = TrainingCoach.recommend(matches: [], sessions: [], profileID: nil)
        XCTAssertEqual(tip.definitionID, "weak-spot")
        XCTAssertFalse(tip.reason.isEmpty)
    }

    func testDailyChallengesRotateByDayAndStayStable() {
        let profile = UUID(uuidString: "AAAAAAAA-BBBB-CCCC-DDDD-EEEEEEEEEEEE")!
        let calendar = Calendar(identifier: .gregorian)
        let day = calendar.date(from: DateComponents(year: 2026, month: 10, day: 12))!
        let next = calendar.date(byAdding: .day, value: 1, to: day)!
        let first = TrainingCoach.dailyGameIDs(on: day, profile: profile, calendar: calendar)
        let again = TrainingCoach.dailyGameIDs(on: day, profile: profile, calendar: calendar)
        let tomorrow = TrainingCoach.dailyGameIDs(on: next, profile: profile, calendar: calendar)
        XCTAssertEqual(first.count, 3)
        XCTAssertEqual(Set(first).count, 3)
        XCTAssertEqual(first, again)
        XCTAssertNotEqual(first, tomorrow)
        first.forEach { XCTAssertNotNil(TrainingCatalog.find($0)) }

        let tasks = TrainingDaily.tasks(in: [], profile: profile, now: day, calendar: calendar)
        XCTAssertEqual(tasks.map(\.gameID), first)
        XCTAssertTrue(tasks.allSatisfy { !$0.done })

        let won = TrainingSession(
            owner: profile,
            definitionID: first[0],
            config: TrainingConfig(),
            seed: 1,
            kind: .checkoutFixed(leaves: [40], visits: 1, need: 1, doubleIn: false),
            assignment: TrainingAssignment(),
            startedAt: day,
            finishedAt: day.addingTimeInterval(3_600),
            status: .completed,
            result: TrainingResult(success: true, darts: 3, summary: "ok")
        )
        let after = TrainingDaily.tasks(in: [won], profile: profile, now: day, calendar: calendar)
        XCTAssertEqual(after.first?.done, true)
        XCTAssertEqual(after.dropFirst().filter(\.done).count, 0)
    }

    func testPlanBuildsAndReacts() {
        var plan = TrainingPlans.make(goal: .checkouts, span: 7, daysPerWeek: 3, minutes: 10, level: .advanced, owner: UUID())
        XCTAssertEqual(plan.items.count, 3)
        let failed = (0..<3).map { _ in
            TrainingSession(owner: plan.owner, definitionID: "checkout-40", config: TrainingConfig(), seed: 1, kind: .checkoutFixed(leaves: [40], visits: 1, need: 1, doubleIn: false), assignment: TrainingAssignment(), status: .completed, result: TrainingResult(success: false, darts: 3, summary: "ne"))
        }
        let passed = failed.map { session -> TrainingSession in
            var copy = session
            copy.result?.success = true
            return copy
        }
        let pool = TrainingPlans.ids(for: .checkouts)
        // Plán začíná nejlehčí hrou. Lehčí už není, po neúspěších proto zůstává.
        XCTAssertEqual(plan.items[0].definitionID, pool[0])
        TrainingPlans.react(&plan, sessions: failed)
        XCTAssertEqual(plan.items[0].definitionID, pool[0])
        // Po úspěších jde o hru výš, po neúspěších zase zpátky.
        TrainingPlans.react(&plan, sessions: passed)
        XCTAssertEqual(plan.items[0].definitionID, pool[1])
        TrainingPlans.react(&plan, sessions: failed)
        XCTAssertEqual(plan.items[0].definitionID, pool[0])
        // Smíšené výsledky plán nemění.
        TrainingPlans.react(&plan, sessions: [failed[0], passed[0], failed[0]])
        XCTAssertEqual(plan.items[0].definitionID, pool[0])
    }

    func testCheckoutDescentMovesByResultAndStopsAtLock() {
        let definition = TrainingCatalog.find("checkout-descent")!
        var config = TrainingConfig()
        config.targetScore = 60
        config.floorScore = 40
        config.dartCount = 3
        var session = TrainingEngine.start(definition: definition, config: config, owner: UUID(), seed: 1)
        func throwing(_ darts: [Dart]) {
            for dart in darts { TrainingEngine.record(.dart(dart), into: &session, at: session.startedAt) }
        }
        throwing([.miss, .miss, .miss])
        XCTAssertEqual(TrainingEngine.project(session).target, "61")

        config.targetScore = 50
        config.floorScore = 48
        config.dartCount = 6
        session = TrainingEngine.start(definition: definition, config: config, owner: UUID(), seed: 1)
        throwing([Dart(25, 2)])
        XCTAssertEqual(TrainingEngine.project(session).target, "49")
        throwing(Array(repeating: .miss, count: 6))
        XCTAssertEqual(TrainingEngine.project(session).target, "50", "záchyt nepustí výš než 50")
        throwing([.miss, .miss, .miss, Dart(25, 2)])
        XCTAssertEqual(TrainingEngine.project(session).target, "49")
        throwing([Dart(9), Dart(20, 2)])
        XCTAssertEqual(TrainingEngine.project(session).target, "48")
        throwing([Dart(8), Dart(20, 2)])
        XCTAssertEqual(session.status, .completed)
        XCTAssertEqual(session.result?.success, true)
    }

    // MARK: - Přesnost

    func testCheckoutAccuracyIsTheShareOfClosedAttempts() throws {
        let definition = SavedCheckouts.definition(for: [40, 80])
        var session = start(definition)
        // 40 zavřená, na 80 tři platné šipky bez zavření.
        for dart in [Dart(20, 2), Dart(20), Dart(20), Dart(1)] {
            TrainingEngine.record(.dart(dart), into: &session, at: session.startedAt)
        }
        let result = try XCTUnwrap(session.result)
        XCTAssertEqual(result.checkoutHits, 1)
        XCTAssertEqual(result.checkoutAttempts, 2)
        XCTAssertEqual(result.accuracy, 0.5)
        XCTAssertEqual(accuracyLine(session, definition)?.amount, 10)
    }

    func testBossCountsAMissedCheckoutAsOneMiss() throws {
        let definition = try XCTUnwrap(TrainingCatalog.find("boss"))
        var session = start(definition)
        // První dva úkoly trefí napoprvé, všechno další mine. Checkout je třetí úkol.
        for step in 0..<60 where session.status == .playing {
            let ideal = try XCTUnwrap(TrainingEngine.project(session, at: session.startedAt).ideal)
            TrainingEngine.record(step < 2 ? ideal : .dart(.miss), into: &session, at: session.startedAt)
        }
        let result = try XCTUnwrap(session.result)
        let missedDarts = result.darts - 2 - result.checkoutAttempts * 3
        XCTAssertGreaterThan(result.checkoutAttempts, 0)
        XCTAssertEqual(result.accuracy, 2 / Double(2 + missedDarts + result.checkoutAttempts))
    }

    func testScoringGamesHaveNoAccuracy() throws {
        let ids = [
            "practice-301", "practice-501", "endurance-1001", "adaptive-501", "comeback",
            "challenge-180", "ton", "ton-40", "scoring-ladder", "consistency", "high-score", "average-builder", "ghost"
        ]
        for id in ids {
            let definition = try XCTUnwrap(TrainingCatalog.find(id), id)
            let won = play(definition, perfectly: true)
            let result = try XCTUnwrap(won.result, id)
            XCTAssertNil(result.accuracy, id)
            let lines = award(result, definition).lines.map(\.id)
            XCTAssertFalse(lines.contains("accuracy"), id)
            XCTAssertFalse(lines.contains("bonus"), id)
        }
    }

    func testGamesWithTargetsKeepAccuracy() throws {
        for id in ["treble-20", "around-clock", "bobs-27", "checkout-40", "boss"] {
            let definition = try XCTUnwrap(TrainingCatalog.find(id), id)
            let won = play(definition, perfectly: true)
            XCTAssertEqual(won.result?.accuracy, 1, id)
            XCTAssertEqual(accuracyLine(won, definition)?.amount, 20, id)
        }
    }

    @MainActor
    func testAveragesSkipGamesWithoutAccuracy() throws {
        let profile = Profile(name: "Já")
        var checkout = start(SavedCheckouts.definition(for: [40, 80]))
        for dart in [Dart(20, 2), .miss, .miss, .miss] {
            TrainingEngine.record(.dart(dart), into: &checkout, at: checkout.startedAt)
        }
        let scoring = play(try XCTUnwrap(TrainingCatalog.find("high-score")), perfectly: true)
        let sessions = [checkout, scoring].map { session -> TrainingSession in
            var copy = session
            copy.owner = profile.id
            return copy
        }
        var stored = StoredData()
        stored.profiles = [profile]
        stored.selectedProfile = profile.id
        stored.trainingSessions = sessions
        XCTAssertEqual(AppStore(preview: stored).trainingAccuracy, 0.5)
        XCTAssertEqual(TrainingCoach.context(matches: [], sessions: sessions, profileID: profile.id).recentAccuracy, 0.5)
    }

    private func award(_ result: TrainingResult, _ definition: TrainingDefinition) -> TrainingXPBreakdown {
        TrainingRewards.award(definition: definition, config: TrainingConfig(), result: result, completionsToday: 0, isRecord: false, isDaily: false, isWeekly: false)
    }

    private func accuracyLine(_ session: TrainingSession, _ definition: TrainingDefinition) -> TrainingXPLine? {
        session.result.flatMap { result in award(result, definition).lines.first { $0.id == "accuracy" } }
    }

    private func start(_ definition: TrainingDefinition) -> TrainingSession {
        TrainingEngine.start(definition: definition, config: TrainingConfig(level: .advanced), owner: UUID(), seed: 42, now: Date(timeIntervalSince1970: 1_700_000_000), names: ["Hráč"])
    }

    private func play(_ definition: TrainingDefinition, perfectly: Bool) -> TrainingSession {
        var session = start(definition)
        var steps = 0
        while session.status == .playing && steps < 900 {
            let projection = TrainingEngine.project(session, at: session.startedAt)
            if projection.finished { break }
            if perfectly {
                guard let action = projection.ideal else { break }
                TrainingEngine.record(action, into: &session, at: session.startedAt)
            } else {
                switch projection.phase {
                case .memorize: TrainingEngine.record(.ready, into: &session, at: session.startedAt)
                case .scoring: TrainingEngine.record(.dart(.miss), into: &session, at: session.startedAt)
                }
            }
            steps += 1
        }
        return session
    }
}
