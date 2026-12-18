#if DEBUG
import Foundation

/// Ukázka Tactical Five (`DARTIQO_FANTASY_DEMO`). Dovednosti, odhady i body jsou SMYŠLENÉ a spočítané jednoduše,
/// jen aby šly projít obrazovky; skutečné počítá vždy server.
extension FantasyDemoBackend {
    /// Smyšlená karta hráče: úroveň podle ceny, jedna silná a jedna slabá dovednost.
    func tacticalCard(_ p: Pro) -> FantasyTactical {
        guard p.name != "Teo Marin" else {
            return FantasyTactical(ovr: nil, ovrChange: nil, limitedData: true, sampleMatches: 1, skills: .init(), maximumsPerLeg: nil, bestPosition: nil, form: nil, priceChange: money(0),
                                   positions: Dictionary(uniqueKeysWithValues: FantasyPosition.allCases.map { ($0.rawValue, .init(fit: nil, expectedPoints: nil, reliable: false, valueScore: nil, averagePoints: nil, gameweeks: 0)) }), badges: [])
        }
        let level = 52 + Int(Double(p.price) / 1_000_000 * 1.25)
        func skill(_ i: Int) -> Int { min(99, max(20, level + ((p.id + i) % 5 == 0 ? 11 : (p.id + i) % 5 == 2 ? -12 : (p.id * 7 + i * 3) % 5 - 2))) }
        let s = FantasyTactical.Skills(leadership: skill(4), power: skill(0), finishing: skill(1), accuracy: skill(2), winning: skill(3))
        let base = 14 + p.points * 0.7
        var positions: [String: FantasyTactical.Position] = [:]
        for pos in FantasyPosition.allCases {
            let k = Double(s[pos.skill] ?? 0)
            let expected = pos == .captain ? base * 2 : base + (k - 40) * [0.25, 0.42, 0.3, 0.33, 0.5][FantasyPosition.allCases.firstIndex(of: pos) ?? 0]
            positions[pos.rawValue] = .init(fit: s[pos.skill].map { min(99, $0 + 2) }, expectedPoints: (expected * 10).rounded() / 10, reliable: true, valueScore: min(99, max(5, 110 - p.price / 400_000)),
                                            averagePoints: ((expected - 3) * 10).rounded() / 10, gameweeks: 6)
        }
        let best = FantasyPosition.allCases.max { (s[$0.skill] ?? 0) < (s[$1.skill] ?? 0) }
        let badge: [FantasyPosition: String] = [.captain: "BEST_CAPTAIN", .power: "POWER_BEAST", .finisher: "CLINICAL_FINISHER", .sniper: "ELITE_SNIPER", .warrior: "PROVEN_WARRIOR"]
        return FantasyTactical(ovr: level, ovrChange: p.id % 3 - 1, limitedData: false, sampleMatches: 24, skills: s, maximumsPerLeg: 0.28, bestPosition: best?.rawValue, form: 72,
                               priceChange: money(250_000), positions: positions,
                               badges: [level > 80 ? best.flatMap { badge[$0] } : nil, p.price < 6_000_000 ? "BEST_VALUE" : nil].compactMap { $0 })
    }

    func market(position: String, query: String, sort: String, filter: FantasyMarketFilter, page: Int) async throws -> FantasyTacticalMarketPage {
        try await Task.sleep(for: .milliseconds(150))
        var list = pros.map { ($0, tacticalCard($0)) }.filter { p, t in
            let here = t.positions[position]
            return (query.isEmpty || p.name.localizedCaseInsensitiveContains(query)) && (filter.maxPrice.map { p.price <= $0 } ?? true) && (filter.minPrice.map { p.price >= $0 } ?? true)
                && (filter.country.map { p.country == $0 } ?? true) && (filter.minFit.map { (here?.fit ?? 0) >= $0 } ?? true) && (filter.minOvr.map { (t.ovr ?? 0) >= $0 } ?? true)
                && (filter.minExpected.map { (here?.expectedPoints ?? 0) >= Double($0) } ?? true) && (filter.badge.map { t.badges.contains($0) } ?? true)
        }
        func key(_ x: (Pro, FantasyTactical)) -> Double {
            switch sort {
            case "expected": x.1.positions[position]?.expectedPoints ?? -1
            case "points": x.1.positions[position]?.averagePoints ?? -1
            case "price": Double(x.0.price)
            case "price_asc": -Double(x.0.price)
            case "ovr": Double(x.1.ovr ?? -1)
            case "value": Double(x.1.positions[position]?.valueScore ?? -1)
            default: Double(x.1.positions[position]?.fit ?? -1)
            }
        }
        if sort == "name" { list.sort { $0.0.name < $1.0.name } } else { list.sort { key($0) > key($1) } }
        return FantasyTacticalMarketPage(total: list.count, page: 1, perPage: 50, players: list.map { p, t in
            FantasyMarketPlayer(playerId: p.id, name: p.name, country: p.country, category: p.category.rawValue, price: money(p.price), entryStatus: p.name == "Sam Quill" ? "WITHDRAWN" : "CONFIRMED",
                                events: .init(entered: 1, total: 1), worldRank: (p.id - 100) * 4, tactical: t)
        })
    }

    func playerTactical(_ id: Int) async throws -> FantasyPlayerTactical {
        try await Task.sleep(for: .milliseconds(250))
        guard let p = pro(id) else { throw FantasyAPIError(message: "Hráč není na trhu.", code: "NOT_FOUND", status: 404) }
        let t = tacticalCard(p)
        let rounds = t.ovr == nil ? [] : (1...6).reversed().map { r -> FantasyPlayerTactical.Performance.Round in
            let k = 0.7 + Double((r * 31 + id) % 7) / 10
            return .init(gameweekId: r, sequence: r, name: "Kolo \(r)", basePoints: p.points * k, points: t.positions.mapValues { (($0.expectedPoints ?? 0) * k).rounded() })
        }
        let opponents = ["Owen Hale", "Sam Quill", "Hugo Brandt", "Tomás Vey"].filter { $0 != p.name }
        return FantasyPlayerTactical(
            skills: .init(ovr: t.ovr, ovrChange: t.ovrChange, limitedData: t.limitedData, sampleMatches: t.sampleMatches, skills: t.skills, history: [], updatedAt: nil),
            fit: .init(bestPosition: t.bestPosition, limitedData: t.limitedData, positions: t.positions), performance: .init(gameweeks: rounds),
            matches: opponents.prefix(3).enumerated().map { i, o in
                .init(tournament: "Ukázkový turnaj 6", round: "R16", opponent: o, won: (id + i) % 3 != 1, score: (id + i) % 3 != 1 ? "6:3" : "4:6", date: "2027-03-08",
                      average: i == 2 ? nil : 96.4 + Double(i * 3), maximums: i == 2 ? nil : 3 + i, highCheckouts: i == 2 ? nil : i)
            },
            upcoming: [.init(name: "Ukázkový turnaj 7", category: "PLAYERS_CHAMPIONSHIP", startDate: "2027-03-15", entryStatus: "CONFIRMED")])
    }

    /// Nejlepší z 120 rozmístění podle smyšlených odhadů.
    private func bestPlacement(_ ids: [Int], _ slots: [String]) -> [String: Int] {
        let cards = Dictionary(uniqueKeysWithValues: ids.compactMap { id in pro(id).map { (id, tacticalCard($0)) } })
        var best: (Double, [String: Int]) = (-.infinity, [:])
        func place(_ i: Int, _ left: [Int], _ sum: Double, _ map: [String: Int]) {
            guard i < slots.count, !left.isEmpty else { if sum > best.0 { best = (sum, map) }; return }
            for id in left {
                var m = map
                m[slots[i]] = id
                place(i + 1, left.filter { $0 != id }, sum + (cards[id]?.positions[slots[i]]?.expectedPoints ?? 0), m)
            }
        }
        place(0, ids, 0, [:])
        return best.1
    }

    func analysis() async throws -> FantasyAnalysis {
        try await Task.sleep(for: .milliseconds(250))
        let slots = FantasyPosition.allCases.map(\.rawValue).filter { owned[$0] != nil }
        let current = owned.mapValues(\.id)
        let best = bestPlacement(slots.compactMap { current[$0] }, slots)
        func expected(_ id: Int, _ slot: String) -> Double { pro(id).map(tacticalCard)?.positions[slot]?.expectedPoints ?? 0 }
        let now = current.reduce(0) { $0 + expected($1.value, $1.key) }, then = best.reduce(0) { $0 + expected($1.value, $1.key) }
        let changes = slots.compactMap { to -> FantasyOptimizer.Change? in
            guard let id = best[to], let from = current.first(where: { $0.value == id })?.key, from != to, let p = pro(id) else { return nil }
            let skill = FantasyPosition(rawValue: to)?.skill ?? .leadership
            return .init(playerId: id, name: p.name, from: from, to: to, difference: expected(id, to) - expected(id, from), reason: "\(skill.name) \(tacticalCard(p).skills[skill] ?? 0)")
        }
        let weakest = slots.filter { pro(current[$0] ?? 0)?.name != "Teo Marin" }.min { expected(current[$0]!, $0) < expected(current[$1]!, $1) }
        var smart: [FantasyAnalysis.Transfer] = []
        if let slot = weakest, let out = pro(current[slot]!) {
            let budget = try await team().finance.cash.amount + out.price
            let candidates = pros.filter { p in !current.values.contains(p.id) && p.price <= budget && p.name != "Sam Quill" }
            if let p = candidates.max(by: { expected($0.id, slot) < expected($1.id, slot) }), expected(p.id, slot) - expected(out.id, slot) >= 2 {
                smart = [.init(position: slot, out: .init(playerId: out.id, name: out.name, expectedPoints: expected(out.id, slot), sellingPrice: money(out.price)),
                               incoming: .init(playerId: p.id, name: p.name, expectedPoints: expected(p.id, slot), price: money(p.price), country: p.country, tactical: tacticalCard(p)),
                               gain: ((expected(p.id, slot) - expected(out.id, slot)) * 10).rounded() / 10, penalty: 0, mandatory: false, cashAfter: money(budget - p.price))]
            }
        }
        return FantasyAnalysis(
            positions: slots.compactMap { slot in
                guard let id = current[slot], let p = pro(id) else { return nil }
                let t = tacticalCard(p), fit = t.positions[slot]?.fit
                return .init(position: slot, playerId: id, name: p.name, fit: fit, expectedPoints: t.positions[slot]?.expectedPoints,
                             rating: fit.map { $0 >= 75 ? "STRONG" : $0 >= 45 ? "SOLID" : "WEAK" } ?? "UNKNOWN", bestPosition: t.bestPosition)
            },
            warnings: current.values.compactMap(pro).filter { $0.name == "Sam Quill" }.map { .init(code: "UNAVAILABLE", playerId: $0.id, message: "\($0.name) v tomto kole nehraje. Náhrada je zdarma.") },
            optimizer: .init(basis: "EXPECTED", available: true, recommended: best, changes: changes, currentExpected: now, recommendedExpected: then, difference: ((then - now) * 10).rounded() / 10),
            smartTransfers: smart)
    }

    func tacticalAutopick() -> FantasyAutopick {
        let ids = [101, 107, 108, 110, 113]
        let map = bestPlacement(ids, FantasyPosition.allCases.map(\.rawValue))
        let picks = FantasyPosition.allCases.compactMap { p in map[p.rawValue].flatMap(pro).map { (p.rawValue, $0) } }
        return FantasyAutopick(players: picks.map { slot, p in
            .init(playerId: p.id, name: p.name, category: p.category.rawValue, price: money(p.price), recentPoints: nil, position: slot, expectedPoints: tacticalCard(p).positions[slot]?.expectedPoints, country: p.country, tactical: tacticalCard(p))
        }, cost: money(picks.reduce(0) { $0 + $1.1.price }), budget: money(100_000_000))
    }

    func positionScoring(gameweek: Int?) async throws -> FantasyPositionScoring {
        let base: [String: Double] = ["MATCH_WIN": 10, "MATCH_LOSS": -3, "LEG_WON": 1, "MAXIMUM_180": 2, "CHECKOUT_100_169": 3, "CHECKOUT_170": 8, "AVERAGE_95": 0, "AVERAGE_100": 5, "AVERAGE_105": 8, "AVERAGE_110": 12, "NINE_DARTER": 25, "TOURNAMENT_WIN": 30]
        let special: [String: [String: Double]] = ["POWER": ["MAXIMUM_180": 5], "FINISHER": ["CHECKOUT_100_169": 7, "CHECKOUT_170": 16],
                                                   "SNIPER": ["AVERAGE_95": 4, "AVERAGE_100": 10, "AVERAGE_105": 20, "AVERAGE_110": 30], "WARRIOR": ["MATCH_WIN": 18, "LEG_WON": 2]]
        var positions = special.mapValues { base.merging($0) { $1 } }
        positions["CAPTAIN"] = base.mapValues { $0 * 2 }
        return FantasyPositionScoring(version: 1, events: ["MATCH_WIN", "MATCH_LOSS", "LEG_WON", "MAXIMUM_180", "CHECKOUT_100_169", "CHECKOUT_170", "AVERAGE_95", "AVERAGE_100", "AVERAGE_105", "AVERAGE_110", "NINE_DARTER", "TOURNAMENT_WIN"],
                                      base: base, positions: positions, majorMultiplier: 1.5)
    }

    func tacticalStats() async throws -> FantasyTacticalStats {
        try await Task.sleep(for: .milliseconds(200))
        let rows: [(String, Double, Double, Double)] = [("CAPTAIN", 138, 22.9, 24.1), ("POWER", 81, 13.5, 12.2), ("FINISHER", 58, 9.7, 10.4), ("SNIPER", 63, 10.5, 8.6), ("WARRIOR", 72, 12, 11.8)]
        return FantasyTacticalStats(
            positions: rows.map { .init(code: $0.0, points: $0.1, average: $0.2, managerAverage: $0.3, specialization: $0.0 == "CAPTAIN" ? 69 : $0.1 * 0.3, gameweeks: 6) },
            bestPosition: "SNIPER", bestPick: .init(player: .init(id: 107, name: "Owen Hale"), position: "SNIPER", points: 41, price: money(14_500_000)),
            bestTransfer: .init(player: .init(id: 110, name: "Kai Morrow"), sold: "Hugo Brandt", points: 64, gameweeks: 4, price: money(8_500_000)),
            specializationPoints: 82, realizedProfit: money(1_250_000),
            positionChanges: [.init(player: .init(id: 108, name: "Pavel Zrník"), from: "POWER", to: "FINISHER", sequence: 6, at: nil), .init(player: .init(id: 110, name: "Kai Morrow"), from: "FINISHER", to: "POWER", sequence: 6, at: nil)],
            boards: [.init(code: "SNIPER", name: "Sniper Elite", rank: 41, points: 63), .init(code: "MASTERMIND", name: "Tactical Mastermind", rank: 87, points: 82), .init(code: "POWER", name: "Power King", rank: 102, points: 81),
                     .init(code: "WARRIOR", name: "Warrior Champion", rank: 130, points: 72), .init(code: "CAPTAIN", name: "Best Captain Manager", rank: 144, points: 138), .init(code: "FINISHER", name: "Finishing Master", rank: 201, points: 58)])
    }

    /// Odehrané ukázkové kolo na pozicích; součet sedí s historií kola.
    func tacticalResults(_ id: Int) -> FantasyResults {
        let round = Self.rounds.first { $0.0 == id }
        let total = (round?.1 ?? 60) - (id == 5 ? 2 : 0)
        let picked: [(FantasyPosition, Int, Double, Double, [String: Double])] = [
            (.captain, 101, 0.36, 0.5, ["MATCH_WIN": 20, "LEG_WON": 11]), (.power, 110, 0.18, 0.4, ["MATCH_WIN": 10, "MAXIMUM_180": 15]), (.finisher, 108, 0.14, 0.25, ["MATCH_LOSS": -3, "CHECKOUT_100_169": 14]),
            (.sniper, 107, 0.17, 0.35, ["MATCH_WIN": 10, "AVERAGE_100": 10]), (.warrior, 113, 0.15, 0.45, ["MATCH_WIN": 18, "LEG_WON": 12]),
        ]
        var left = total
        let players = picked.enumerated().compactMap { i, x -> FantasyResults.LineupPlayer? in
            guard let p = pro(x.1) else { return nil }
            let points = i == picked.count - 1 ? left : (total * x.2 * 2).rounded() / 2
            left -= points
            let special = (points * x.3 * 2).rounded() / 2
            let sum = x.4.values.reduce(0, +)
            let events = x.4.mapValues { ($0 / sum * points * 100).rounded() / 100 }
            let won = (id + i) % 4 != 1
            return .init(playerId: p.id, name: p.name, slot: x.0.rawValue, category: p.category.rawValue, role: nil, isCaptain: x.0 == .captain, isViceCaptain: false, isTemporary: false, played: true, points: points,
                         breakdown: .init(events: events, base: points - special, chipExtra: 0, tournamentMultiplier: 1, total: points, position: x.0.rawValue, positionPoints: points, specialization: special, fallback: i == 4 && id == 3),
                         position: x.0.rawValue,
                         matches: [.init(id: id * 100 + i, tournament: "Ukázkový turnaj \(id)", round: "R16", opponent: "Hugo Brandt", status: "FINISHED", resultType: "PLAYED", won: won, score: won ? "6:3" : "4:6", verification: "VERIFIED", scheduledAt: nil, points: points)])
        }
        return FantasyResults(gameweek: FantasyGameweek(id: id, sequence: id, name: "Kolo \(id)", status: "COMPLETED", competition: "MAIN", startsAt: nil, endsAt: nil, deadlineAt: nil, month: nil,
                                                        scoringProfile: "BASIC", tournamentMultiplier: id == 4 ? 1.5 : 1, dataVerification: "VERIFIED", tournaments: []),
                              topPlayers: pros.sorted { $0.points > $1.points }.prefix(8).map { .init(playerId: $0.id, name: $0.name, points: ($0.points * total / 180).rounded(), matchesPlayed: 3, dataStatus: "VERIFIED") },
                              myLineup: .init(status: "SCORED", valid: true, invalidReason: nil, chip: round?.3, totalPoints: round?.1, playersPoints: total, transferPenalty: id == 5 ? 4 : 0, rank: round?.2 ?? 54, participants: 1_204,
                                              percentile: Double(round?.2 ?? 54) / 1_204 * 100, pointsStatus: "FINAL", effectiveCaptainPlayerId: 101, reward: round.flatMap { $0.4 > 0 ? .init(band: "TOP5", amount: money($0.4)) : nil },
                                              players: players, updatedAt: "2027-03-08 21:40:00"))
    }
}
#endif
