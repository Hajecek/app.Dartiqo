import Foundation
import Testing
@testable import Dartiqo

/// Odpovědi skutečného serveru (smyšlení hráči z testovací DB) včetně klubu bez sestavy, kde PHP místo prázdné mapy pošle `[]`.
struct FantasyTacticalDecodeTests {
    private struct Wrapped: Decodable {
        var team: FantasyTeam?
        var analysis: FantasyAnalysis?
        var stats: FantasyTacticalStats?
        var scoring: FantasyPositionScoring?
        var suggestion: FantasyAutopick?
        var preview: FantasyPreview?
        var optimizer: FantasyOptimizer?
    }

    private func data(_ key: String) throws -> Data {
        let url = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "Fixtures/fantasy-tactical.json")
        let all = try #require(JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any])
        return try JSONSerialization.data(withJSONObject: #require(all[key]))
    }

    private func decode<T: Decodable>(_ type: T.Type, _ key: String) throws -> T {
        let d = JSONDecoder()
        d.keyDecodingStrategy = .convertFromSnakeCase
        return try d.decode(type, from: data(key))
    }

    @Test func teamHasEveryPositionOnce() throws {
        let team = try #require(decode(Wrapped.self, "team").team)
        #expect(Set(team.players.map(\.slot)) == Set(FantasyPosition.allCases.map(\.rawValue)))
        #expect(Set(team.players.map(\.playerId)).count == 5)
        #expect(team.players.allSatisfy { $0.tactical?.positions.count == 5 })
        #expect(try #require(decode(Wrapped.self, "emptyTeam").team).players.isEmpty)
    }

    @Test func analysisAndOptimizer() throws {
        let a = try #require(decode(Wrapped.self, "analysis").analysis)
        #expect(a.positions.count == 5)
        #expect(a.optimizer?.recommended.count == 5)
        #expect(a.smartTransfers.allSatisfy { $0.gain > 0 })
        #expect(try #require(decode(Wrapped.self, "emptyAnalysis").analysis).positions.isEmpty)
        #expect(try #require(decode(Wrapped.self, "optimize").optimizer).available)
    }

    @Test func statsMarketAndPlayer() throws {
        #expect(try #require(decode(Wrapped.self, "stats").stats).boards.count == 6)
        #expect(try #require(decode(Wrapped.self, "emptyStats").stats).bestPick == nil)
        #expect(try decode(FantasyTacticalMarketPage.self, "market").players.count == 3)
        let p = try decode(FantasyPlayerTactical.self, "player")
        #expect(p.fit.positions["POWER"]?.fit != nil)
        #expect(p.performance.gameweeks.first?.points["POWER"] == 55)
    }

    /// Příklad ze zadání: Captain má přesně dvojnásobek základu, žádný jiný násobič.
    @Test func scoringMatrix() throws {
        let s = try #require(decode(Wrapped.self, "scoring").scoring)
        for (event, points) in s.base { #expect(s.positions["CAPTAIN"]?[event] == points * 2) }
        #expect(s.positions["POWER"]?["MAXIMUM_180"] == 5)
    }

    @Test func roundAutopickPreviewAndLeaderboard() throws {
        let lineup = try #require(decode(FantasyResults.self, "gameweek").myLineup)
        #expect(lineup.players.first { $0.position == "CAPTAIN" }?.points == 80)
        _ = try decode(FantasyResults.self, "emptyGameweek")
        _ = try decode(FantasyDashboard.self, "dashboard")
        #expect(try #require(decode(Wrapped.self, "autopick").suggestion).players.count == 5)
        let preview = try #require(decode(Wrapped.self, "preview").preview)
        #expect(preview.penalty == 0 && preview.transfers.isEmpty)
        #expect(try decode(FantasyLeaderboard.self, "leaderboard").entries.first?.points == 49)
    }

    @Test func matchesFromFirstRound() throws {
        let m = try decode(FantasyRoundMatches.self, "matches")
        let rounds = try #require(m.tournaments.first).rounds
        #expect(rounds.first?.code == "PRELIM_1" && rounds.last?.code == "FINAL")
        #expect(FantasyRound.name("PRELIM_1") == "1. předkolo")
        let names = Set(m.players.map(\.id))
        for match in rounds.flatMap(\.matches) {
            #expect(names.isSuperset(of: [match.a.playerId, match.b.playerId]))
            #expect((match.sides[0].score ?? 0) >= (match.sides[1].score ?? 0), "vítěz je první")
        }
        #expect(rounds.last?.matches.first?.a.average != nil)
        #expect(rounds.last?.matches.first?.a.checkouts100Plus != nil)
    }
}
