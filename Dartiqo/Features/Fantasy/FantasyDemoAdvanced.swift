#if DEBUG
import Foundation

/// Ukázka fáze 9 (`DARTIQO_FANTASY_DEMO`): Scout, mise, XP, trofeje, divize, Premier League Fantasy.
/// Všechno SMYŠLENÉ, jen aby šly projít obrazovky – indikátory, XP i body počítá ve skutečnosti server.
extension FantasyDemoBackend {
    private func demoMoney(_ v: Int) -> FantasyMoney {
        let m = Double(v) / 1_000_000
        return FantasyMoney(amount: v, display: (v < 0 ? "−" : "") + "£" + String(format: "%.2f", abs(m)).replacingOccurrences(of: #"\.?0+$"#, with: "", options: .regularExpression) + "M")
    }

    private var demoScout: [FantasyScoutPlayer] {
        let rows: [(Int, String, String, String, Int, Int?, Double?, Double, Double?, [String])] = [
            (101, "Viktor Kestrel", "NED", "SUPERSTAR", 29_500_000, 250_000, 38, 214, 62, ["MOST_SELECTED", "IN_FORM"]),
            (102, "Ronan Ashby", "ENG", "SUPERSTAR", 28_750_000, -250_000, -6, 171, 35, ["PRICE_DROP"]),
            (104, "Tomás Vey", "IRL", "ELITE", 20_500_000, 500_000, 31, 166, 18, ["RISING_STAR", "IN_FORM"]),
            (105, "Gideon Pratt", "WAL", "ELITE", 19_750_000, nil, 4, 120, 9, ["ROTATION_LOCKED"]),
            (108, "Pavel Zrník", "CZE", "CHALLENGER", 13_750_000, 250_000, 22, 141, 4, ["HIDDEN_GEM", "DIFFERENTIAL"]),
            (110, "Kai Morrow", "AUS", "CONTENDER", 8_500_000, nil, 12, 118, 7, ["BEST_VALUE"]),
            (113, "Jiří Šafr", "CZE", "UNDERDOG", 5_500_000, 250_000, 27, 96, 3, ["BEST_VALUE", "HIDDEN_GEM", "DIFFERENTIAL"]),
            (114, "Nils Arvo", "FIN", "UNDERDOG", 4_750_000, nil, nil, 40, 1, ["DOUBTFUL"]),
        ]
        return rows.enumerated().map { i, r in
            FantasyScoutPlayer(id: r.0, name: r.1, country: r.2, worldRank: 3 + i * 7, category: r.3, price: demoMoney(r.4), priceChange: r.5.map(demoMoney), form: r.6,
                               seasonPoints: r.7, lastGameweekPoints: r.7 / 6, pointsPerMillion: (r.7 / (Double(r.4) / 1_000_000) * 10).rounded() / 10, ownershipPct: r.8,
                               nextGameweekEntry: r.9.contains("DOUBTFUL") ? "UNCONFIRMED" : "CONFIRMED",
                               rotation: .init(used: r.9.contains("ROTATION_LOCKED") ? 3 : 1, max: 3, remaining: r.9.contains("ROTATION_LOCKED") ? 0 : 2,
                                               blocked: r.9.contains("ROTATION_LOCKED"), availableFromSequence: r.9.contains("ROTATION_LOCKED") ? 9 : nil),
                               indicators: r.9,
                               lastResults: [
                                   .init(matchId: r.0 * 10 + 1, tournament: "Ukázkový turnaj 6", round: "QF", date: "2027-03-08 20:00:00", opponent: "Owen Hale", won: i % 3 != 1, score: i % 3 != 1 ? "6–3" : "4–6"),
                                   .init(matchId: r.0 * 10 + 2, tournament: "Ukázkový turnaj 6", round: "R16", date: "2027-03-08 15:00:00", opponent: "Sam Quill", won: true, score: "6–2"),
                                   .init(matchId: r.0 * 10 + 3, tournament: "Ukázkový turnaj 5", round: "R32", date: "2027-03-01 13:00:00", opponent: "Hugo Brandt", won: i % 2 == 0, score: i % 2 == 0 ? "6–5" : "2–6"),
                               ])
        }
    }

    func scout(indicator: String?, category: String?, query: String, sort: String, page: Int) async throws -> FantasyScoutPage {
        try await Task.sleep(for: .milliseconds(200))
        let all = demoScout
        var items = all.filter { (indicator == nil || $0.indicators.contains(indicator!)) && (category == nil || $0.category == category) && (query.isEmpty || $0.name.localizedCaseInsensitiveContains(query)) }
        switch sort {
        case "value": items.sort { ($0.pointsPerMillion ?? 0) > ($1.pointsPerMillion ?? 0) }
        case "form": items.sort { ($0.form ?? -99) > ($1.form ?? -99) }
        case "ownership": items.sort { ($0.ownershipPct ?? 0) > ($1.ownershipPct ?? 0) }
        default: items.sort { $0.seasonPoints > $1.seasonPoints }
        }
        let counts = FantasyScoutIndicator.allCases.map { c in FantasyScoutPage.Indicator(code: c.rawValue, name: c.name, count: all.filter { $0.indicators.contains(c.rawValue) }.count) }
        return FantasyScoutPage(items: items, page: 1, perPage: 30, total: items.count, nextGameweek: .init(id: 7, sequence: 7, name: "Kolo 7 · Ukázka", status: "OPEN"), indicators: counts)
    }

    func scoutPlayer(_ id: Int) async throws -> FantasyScoutDetail {
        guard let p = demoScout.first(where: { $0.id == id }) else { throw FantasyAPIError(message: "Hráč není na trhu.", code: "NOT_FOUND", status: 404) }
        let history = (1...6).map { FantasyScoutDetail.PointsRow(gameweekId: $0, sequence: $0, name: "Kolo \($0)", points: (p.seasonPoints / 6 * (0.6 + Double(($0 * 37 + id) % 9) / 10)).rounded(), matches: 2 + $0 % 3) }
        let prices = (0..<4).map { i in FantasyScoutDetail.PricePoint(price: demoMoney(p.price.amount - (3 - i) * 250_000), change: demoMoney(i == 0 ? 0 : 250_000), kind: i == 0 ? "INITIAL" : "GAMEWEEK", at: "2027-0\(i + 1)-10 22:00:00") }
        return FantasyScoutDetail(id: p.id, name: p.name, country: p.country, worldRank: p.worldRank, category: p.category, price: p.price, priceChange: p.priceChange, form: p.form,
                                  seasonPoints: p.seasonPoints, pointsPerMillion: p.pointsPerMillion, ownershipPct: p.ownershipPct, nextGameweekEntry: p.nextGameweekEntry, rotation: p.rotation,
                                  indicators: p.indicators, lastResults: p.lastResults ?? [], pointsHistory: history, priceHistory: prices,
                                  stats: .init(matches: 18, winRate: 61.1, average: 97.4, maximums180: 41, checkouts100Plus: 12, highestCheckout: 164, checkoutPct: 39.8, matchesWithStats: 14),
                                  upcoming: [.init(tournamentId: 1, name: "Ukázkový turnaj 7", startDate: "2027-03-15", entry: p.nextGameweekEntry ?? "UNCONFIRMED")],
                                  recommendedRole: tactical ? nil : .init(code: "MAXIMUM_HUNTER", reason: "2,9× 180 na zápas."))
    }

    func missions() async throws -> FantasyMissions {
        FantasyMissions(gameweek: .init(id: 7, sequence: 7, name: "Kolo 7 · Ukázka", status: "OPEN"), missions: [
            .init(id: 1, code: "CAPTAIN_DOUBLE", name: "Kapitánská dvojka", description: "Tvůj kapitán vyhraje v kole aspoň 2 zápasy.", rewardPoints: 5, rewardXp: 75, status: "PENDING", pointsAwarded: 0, progress: .init(value: 1, target: 2, final: false)),
            .init(id: 2, code: "UNDERDOG_HERO", name: "Hrdina zdola", description: "Hráč z kategorie Underdog získá aspoň 10 bodů.", rewardPoints: 6, rewardXp: 100, status: "COMPLETED", pointsAwarded: 6, progress: .init(value: 14, target: 10, final: false)),
            .init(id: 3, code: "STEADY_HAND", name: "Klidná ruka", description: "Kolo bez placeného přestupu.", rewardPoints: 2, rewardXp: 50, status: "PENDING", pointsAwarded: 0, progress: nil),
        ])
    }

    private var demoCosmetics: [FantasyCosmetics.Item] {
        [("rookie", "Rookie", "title", 1), ("contender", "Contender", "title", 2), ("professional", "Professional", "title", 3), ("elite_manager", "Elite Manager", "title", 4),
         ("master", "Master", "title", 5), ("legend", "Legend", "title", 6), ("frame_bronze", "Bronzový rámeček", "frame", 2), ("frame_silver", "Stříbrný rámeček", "frame", 3),
         ("frame_gold", "Zlatý rámeček", "frame", 4), ("frame_diamond", "Diamantový rámeček", "frame", 5), ("frame_legend", "Legendární rámeček", "frame", 6)]
            .map { .init(code: $0.0, name: $0.1, kind: $0.2, level: $0.3, unlocked: $0.3 <= 3) }
    }

    func progress() async throws -> FantasyProgress {
        try await Task.sleep(for: .milliseconds(200))
        let types: [(String, String, String, Int, Int)] = [
            ("GAMEWEEK_CHAMPION", "Gameweek Champion", "Nejvíc bodů v kole.", 500, 1), ("MONTHLY_CHAMPION", "Monthly Champion", "Nejvíc bodů za kalendářní měsíc.", 1500, 0),
            ("SEASON_CHAMPION", "Season Champion", "Vítěz sezóny.", 10000, 0), ("FINANCIAL_MASTER", "Financial Master", "Nejvyšší zisk z prodejů v sezóně.", 1000, 0),
            ("MAXIMUM_KING", "Maximum King", "Nejvíc 180 v kole.", 300, 2), ("GIANT_KILLER", "Giant Killer", "Underdog porazil Superstar.", 300, 1),
            ("MASTER_TACTICIAN", "Master Tactician", "Všechny role přinesly bonus.", 400, 0), ("PERFECT_TEAM", "Perfect Team", "Všech 5 hráčů vyhrálo zápas.", 400, 0),
        ]
        let selected = FantasyCosmetics.Selected(title: demoTitle.map { c in .init(code: c, name: demoCosmetics.first { $0.code == c }?.name ?? c) },
                                                 frame: demoFrame.map { c in .init(code: c, name: demoCosmetics.first { $0.code == c }?.name ?? c) })
        return FantasyProgress(
            manager: .init(level: 3, name: "Professional", xp: 6_350, currentFloor: 5_000, nextAt: 15_000),
            levels: [.init(level: 1, name: "Rookie", xp: 0), .init(level: 2, name: "Contender", xp: 1_000), .init(level: 3, name: "Professional", xp: 5_000),
                     .init(level: 4, name: "Elite Manager", xp: 15_000), .init(level: 5, name: "Master", xp: 40_000), .init(level: 6, name: "Legend", xp: 100_000)],
            cosmetics: .init(selected: selected, available: demoCosmetics),
            cabinet: .init(total: 4, types: types.map { .init(code: $0.0, name: $0.1, description: $0.2, category: "TROPHY", xp: $0.3, count: $0.4, earned: $0.4 > 0, lastAwardedAt: $0.4 > 0 ? "2027-03-10 22:10:00" : nil) },
                           items: [.init(id: 4, code: "GAMEWEEK_CHAMPION", title: "Gameweek Champion – Kolo 6", season: "Ukázková sezóna", scope: "gw:6", awardedAt: "2027-03-10 22:10:00"),
                                   .init(id: 3, code: "MAXIMUM_KING", title: "Maximum King – Kolo 6", season: "Ukázková sezóna", scope: "gw:6", awardedAt: "2027-03-10 22:10:00"),
                                   .init(id: 2, code: "GIANT_KILLER", title: "Giant Killer – Kolo 4", season: "Ukázková sezóna", scope: "gw:4", awardedAt: "2027-02-24 22:10:00"),
                                   .init(id: 1, code: "MAXIMUM_KING", title: "Maximum King – Kolo 2", season: "Ukázková sezóna", scope: "gw:2", awardedAt: "2027-02-10 22:10:00")]),
            recentXp: [.init(amount: 500, reason: "TROPHY_GAMEWEEK_CHAMPION", at: "2027-03-10 22:10:00"), .init(amount: 300, reason: "GAMEWEEK_RESULT", at: "2027-03-10 22:10:00"),
                       .init(amount: 100, reason: "MISSION", at: "2027-03-10 22:10:00"), .init(amount: 50, reason: "GAMEWEEK_PLAYED", at: "2027-03-10 22:10:00")])
    }

    func setCosmetics(title: String??, frame: String??) async throws -> FantasyCosmetics.Selected {
        for (value, kind) in [(title, "title"), (frame, "frame")] {
            if case .some(.some(let code)) = value, demoCosmetics.first(where: { $0.code == code && $0.kind == kind })?.unlocked != true {
                throw FantasyAPIError(message: "Tohle ještě nemáš odemčené.", code: "COSMETIC_LOCKED", status: 422)
            }
        }
        if let title { demoTitle = title }
        if let frame { demoFrame = frame }
        return try await progress().cosmetics.selected
    }

    private func hofClub(_ i: Int) -> FantasyHallOfFame.Club {
        .init(clubId: 200 + i, name: ["Oche Lords", "Treble Trouble", "Checkout Kings"][i % 3], emblem: ["wolf", "flame", "star"][i % 3],
              primaryColor: ["#33D17A", "#4DA3FF", "#C17CFF"][i % 3], secondaryColor: "#0B0B0F", country: "CZE", managerLevel: 5 - i, logo: nil)
    }

    func hallOfFame() async throws -> FantasyHallOfFame {
        try await Task.sleep(for: .milliseconds(200))
        var hidden = hofClub(1)
        hidden.clubId = nil
        hidden.name = "Soukromý klub"
        return FantasyHallOfFame(
            seasons: [.init(season: "Ukázková sezóna 2026", champions: [hofClub(0)], financialMasters: [hidden])],
            records: [.init(code: "BEST_GAMEWEEK", name: "Nejlepší kolo", value: 186.5, detail: "Kolo 12 · Ukázková sezóna 2026", club: hofClub(2)),
                      .init(code: "MOST_TROPHIES", name: "Nejvíc trofejí", value: 14, detail: "trofejí celkem", club: hofClub(0)),
                      .init(code: "TOP_XP", name: "Nejzkušenější manažer", value: 42_800, detail: "XP", club: hofClub(0))])
    }

    func divisions(id: Int?) async throws -> FantasyDivisions {
        try await Task.sleep(for: .milliseconds(200))
        let names = ["Oche Lords", "Treble Trouble", "Checkout Kings", "Arrows of Brno", "Hospoda U Terče", "Bullseye Bandits", "Tungsten Town", "Madhouse 501",
                     "Double Trouble", "Shanghai Nights", "Bust City", "Doubles Club", "Leg Breakers", "Treble Twenty", "Bed & Breakfast", "Robin Hoods"]
        var rows: [FantasyDivisions.Table.Row] = names.enumerated().map { i, n in
            .init(position: 0, points: Double(560 - i * 17 - (i % 3) * 4), gameweeksPlayed: 6, zone: nil, movement: nil, isMe: false,
                  club: .init(id: 300 + i, name: n, emblem: ["wolf", "flame", "star", "crown", "bullseye"][i % 5], primaryColor: ["#33D17A", "#4DA3FF", "#C17CFF", "#FF9F1C", "#FF5A5F"][i % 5],
                              secondaryColor: "#0B0B0F", country: "CZE", managerLevel: 1 + i % 5, logo: nil))
        }
        rows.insert(.init(position: 0, points: 512, gameweeksPlayed: 6, zone: nil, movement: nil, isMe: true,
                          club: .init(id: 1, name: clubName, emblem: clubEmblem, primaryColor: clubColor, secondaryColor: "#0B0B0F", country: "CZE", managerLevel: 3, logo: clubLogo)), at: 2)
        rows.sort { $0.points > $1.points }
        for i in rows.indices {
            rows[i].position = i + 1
            rows[i].zone = i == 0 ? "PROMOTION" : (i >= rows.count - 3 ? "RELEGATION" : nil)
        }
        return FantasyDivisions(division: .init(id: 2, name: "Championship A", tier: 2, group: 1, size: 20, promotionPlaces: 1, relegationPlaces: 3, standings: rows),
                                divisions: [.init(id: 1, name: "Premier Division", tier: 1, members: 20), .init(id: 2, name: "Championship A", tier: 2, members: 17),
                                            .init(id: 3, name: "Championship B", tier: 2, members: 20), .init(id: 4, name: "Championship C", tier: 2, members: 11)])
    }

    private var demoNightPlayers: [FantasyPremierLeague.Player] {
        [(101, "Viktor Kestrel", "NED"), (102, "Ronan Ashby", "ENG"), (103, "Mats Dahlgren", "SWE"), (104, "Tomás Vey", "IRL"),
         (105, "Gideon Pratt", "WAL"), (106, "Lukas Ferr", "GER"), (107, "Owen Hale", "SCO"), (108, "Pavel Zrník", "CZE")]
            .enumerated().map { i, p in .init(id: p.0, name: p.1, country: p.2, category: i < 3 ? "SUPERSTAR" : (i < 6 ? "ELITE" : "CHALLENGER"), points: nil) }
    }

    func premierLeague() async throws -> FantasyPremierLeague {
        try await Task.sleep(for: .milliseconds(200))
        let me = FantasyHeadToHead.Club(id: 1, name: clubName, emblem: clubEmblem, primaryColor: clubColor, secondaryColor: "#0B0B0F", logo: clubLogo)
        let rivals = [("Oche Lords", "wolf", "#33D17A"), ("Treble Trouble", "flame", "#4DA3FF"), ("Checkout Kings", "star", "#C17CFF")]
            .enumerated().map { i, r in FantasyHeadToHead.Club(id: 200 + i, name: r.0, emblem: r.1, primaryColor: r.2, secondaryColor: "#0B0B0F", logo: nil) }
        var past = demoNightPlayers
        for i in past.indices { past[i].points = Double([31, 12, 24, 8, 17, 0, 22, 5][i]) }
        let open = FantasyPremierLeague.Night(id: 1004, name: "Premier League · Večer 4 · Ukázka", status: "OPEN", deadlineAt: "2099-03-19 18:30:00", startsAt: "2099-03-19 19:00:00",
                                              editable: true, players: demoNightPlayers,
                                              entry: demoNightEntry.map { .init(picks: $0.picks, captain: $0.captain, points: nil, rank: nil, status: "ACTIVE") }, entries: 312)
        let done = FantasyPremierLeague.Night(id: 1003, name: "Premier League · Večer 3 · Ukázka", status: "COMPLETED", deadlineAt: "2027-03-12 18:30:00", startsAt: "2027-03-12 19:00:00",
                                              editable: false, players: past, entry: .init(picks: [101, 103, 107], captain: 101, points: 108, rank: 14, status: "SCORED"), entries: 298)
        return FantasyPremierLeague(name: "Premier League Fantasy", rules: .init(picks: 3, captainFactor: 2), gameweeks: [open, done],
                                    standings: [.init(rank: 1, points: 342, nights: 3, wins: 1, isMe: false, club: rivals[0]), .init(rank: 2, points: 318, nights: 3, wins: 1, isMe: false, club: rivals[1]),
                                                .init(rank: 3, points: 301, nights: 3, wins: 0, isMe: true, club: me), .init(rank: 4, points: 277, nights: 2, wins: 1, isMe: false, club: rivals[2])])
    }

    func enterPremierLeague(gameweek: Int, picks: [Int], captain: Int, key: String) async throws -> FantasyPremierLeague.Night {
        guard Set(picks).count == 3 else { throw FantasyAPIError(message: "Vyber přesně 3 různé hráče.", code: "INVALID_PICKS", status: 422) }
        guard picks.contains(captain) else { throw FantasyAPIError(message: "Kapitán musí být jeden z vybraných hráčů.", code: "CAPTAIN_NOT_PICKED", status: 422) }
        try await Task.sleep(for: .milliseconds(250))
        demoNightEntry = (picks, captain)
        return try await premierLeague().gameweeks[0]
    }

    /// H2H ukázková liga (doplní se k ukázkovým ligám).
    func demoHeadToHead() -> FantasyHeadToHead {
        let me = FantasyHeadToHead.Club(id: 1, name: clubName, emblem: clubEmblem, primaryColor: clubColor, secondaryColor: "#0B0B0F", logo: clubLogo)
        let r = [("Oche Lords", "wolf", "#33D17A"), ("Treble Trouble", "flame", "#4DA3FF"), ("Checkout Kings", "star", "#C17CFF"), ("Arrows of Brno", "bullseye", "#FF9F1C"), ("Madhouse 501", "crown", "#FF5A5F")]
            .enumerated().map { i, x in FantasyHeadToHead.Club(id: 200 + i, name: x.0, emblem: x.1, primaryColor: x.2, secondaryColor: "#0B0B0F", logo: nil) }
        let table: [(FantasyHeadToHead.Club, Int, Int, Int, Double)] = [(r[0], 5, 0, 1, 498), (me, 4, 1, 1, 512), (r[1], 3, 1, 2, 455), (r[2], 2, 1, 3, 431), (r[3], 1, 1, 4, 402), (r[4], 1, 0, 5, 377)]
        let rows = table.enumerated().map { i, t in
            FantasyHeadToHead.Row(rank: i + 1, club: t.0, played: 6, won: t.1, drawn: t.2, lost: t.3, points: t.1 * 3 + t.2, scoreFor: t.4, scoreAgainst: t.4 - Double(t.1 - t.3) * 11, isMe: t.0.id == 1)
        }
        let current: [FantasyHeadToHead.Fixture] = [
            .init(id: 31, gameweekId: 6, sequence: 6, gameweekName: "Kolo 6", home: me, away: r[1], bye: false, homePoints: 77, awayPoints: 64, final: true, result: "HOME"),
            .init(id: 32, gameweekId: 6, sequence: 6, gameweekName: "Kolo 6", home: r[0], away: r[3], bye: false, homePoints: 81, awayPoints: 58, final: true, result: "HOME"),
            .init(id: 33, gameweekId: 6, sequence: 6, gameweekName: "Kolo 6", home: r[4], away: r[2], bye: false, homePoints: 49, awayPoints: 49, final: true, result: "DRAW"),
        ]
        let mine = [current[0], .init(id: 25, gameweekId: 5, sequence: 5, gameweekName: "Kolo 5", home: r[0], away: me, bye: false, homePoints: 81, awayPoints: 58, final: true, result: "HOME")]
        return .init(standings: rows, current: current, mine: mine)
    }
}
#endif
