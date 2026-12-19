#if DEBUG
import Foundation
import UIKit

/// Ukázková data pro vývoj (`DARTIQO_FANTASY_DEMO=1`). Hráči, fotky, pořadí, ceny a výsledky zápasů jsou SKUTEČNÉ (snímek serveru),
/// smyšlené jsou jen herní věci: kola, fantasy body, kluby a manažeři. Napodobuje odpovědi serveru jen tak, aby šly projít obrazovky;
/// skutečná pravidla (ceny, rotace, penalizace) počítá vždy jen server.
@MainActor
final class FantasyDemoBackend: FantasyBackend {
    static let shared = FantasyDemoBackend()

    /// Ukázka hraje Tactical Five; `DARTIQO_FANTASY_MODE=classic` zapne původní režim s kategoriemi.
    let tactical = ProcessInfo.processInfo.environment["DARTIQO_FANTASY_MODE"] != "classic"

    /// Skutečný hráč ze snímku serveru (`FantasyDemoPros`). Chybějící údaj zůstává prázdný, nic se nedomýšlí.
    struct Pro: Decodable {
        struct Match: Decodable { var tournament: String; var round: String; var opponent: String?; var won: Bool; var score: String?; var date: String?; var average: Double? }
        var id: Int
        var name: String
        var country: String?
        var category: FantasyCategory
        var price: Int
        var rank: Int?
        var photo: FantasyPhoto?
        var skills: FantasyTactical.Skills
        var fit: [String: Int]
        var best: String?
        var form: Double?
        var sample: Int?
        var badges: [String]
        var matches: [Match]

        var average: Double? {
            let a = matches.compactMap(\.average)
            return a.isEmpty ? nil : a.reduce(0, +) / Double(a.count)
        }
        var winRate: Double? { matches.isEmpty ? nil : Double(matches.filter(\.won).count) / Double(matches.count) }
        /// Herní body ukázky: odhad z posledních výsledků, v živé hře je počítá server.
        var points: Double { ((14 + (winRate ?? 0.3) * 18 + max(0, (average ?? 82) - 82) * 0.8) * 2).rounded() / 2 }
        /// Podíl ukázkových týmů s hráčem (smyšlený, podle žebříčku).
        var selected: Int { max(1, 62 - (rank ?? 200) * 2) }
    }

    /// Prvních 15 jsou tři nejlepší z každé kategorie (101–115), potom ostatní podle žebříčku.
    let pros: [Pro] = (try? JSONDecoder().decode([Pro].self, from: Data(FantasyDemoPros.json.utf8))) ?? []

    /// Stavy „odstoupil“ a „vyčerpaná rotace“ o skutečných hráčích netvrdíme; pro kontrolu vzhledu je zapne `DARTIQO_FANTASY_STATES=1`.
    private let showsStates = ProcessInfo.processInfo.environment["DARTIQO_FANTASY_STATES"] == "1"
    func withdrawn(_ id: Int?) -> Bool { showsStates && id == 112 }
    func rotationLocked(_ id: Int?) -> Bool { showsStates && id == 103 }

    /// Místo v sestavě (pozice nebo kategorie) → hráč a nákupní cena.
    var owned: [String: (id: Int, purchase: Int)] = [:]
    private var demoSlots: [String] { tactical ? FantasyPosition.allCases.map(\.rawValue) : FantasyCategory.allCases.map(\.rawValue) }
    private var captain: Int?
    private var vice: Int?
    private var roles: [Int: String] = [:]
    private var cash = 100_000_000
    private var version = 1
    /// Přestupy zdarma, které zbývají (testy je můžou vypnout, aby další přestup stál body).
    private var freeLeft = ProcessInfo.processInfo.environment["DARTIQO_FANTASY_FREE"].flatMap(Int.init) ?? 2
    private var activeChip: String?
    /// Komunita (ukázka): ligy, pozvánky, notifikace, soukromí.
    var privacy = "FRIENDS"
    var demoLeagues: [FantasyLeagueDetail] = []
    var demoInvites: [FantasyLeagueInvite] = []
    var demoNotifications: [FantasyNotification] = []
    var demoPreferences: [String: Bool] = [:]
    var nextDemoID = 500
    private var hasClub = ProcessInfo.processInfo.environment["DARTIQO_FANTASY_DEMO"] == "club"
    var clubName = "Double Top FC"
    var clubEmblem = "bullseye"
    var clubColor = "#FAFF00"
    /// Ukázkové logo (obrázek drží FantasyDemoLogo v paměti, server se nevolá).
    var clubLogo: String?
    /// Fáze 9 (ukázka): vybraná kosmetika a výběr na večer Premier League.
    var demoTitle: String? = "professional"
    var demoFrame: String? = "frame_silver"
    var demoNightEntry: (picks: [Int], captain: Int)?

    func money(_ v: Int) -> FantasyMoney {
        let m = Double(v) / 1_000_000
        return FantasyMoney(amount: v, display: "£" + (m == m.rounded() ? String(Int(m)) : String(format: "%.2f", m).replacingOccurrences(of: #"0$"#, with: "", options: .regularExpression)) + "M")
    }

    private var gameweek: FantasyGameweek {
        FantasyGameweek(id: 7, sequence: 7, name: "Kolo 7 · Ukázka", status: "OPEN", competition: "MAIN", startsAt: deadline(plus: 30 * 60), endsAt: deadline(plus: 3 * 86_400),
                        deadlineAt: deadline(plus: 0), month: nil, scoringProfile: "BASIC", tournamentMultiplier: 1, dataVerification: "PENDING",
                        tournaments: [.init(id: 1, name: "Ukázkový Players Championship", category: "PLAYERS_CHAMPIONSHIP", startDate: nil, endDate: nil, venue: "Smyšlená aréna", status: "SCHEDULED")])
    }

    private func deadline(plus seconds: TimeInterval) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone(identifier: "UTC")
        f.dateFormat = "yyyy-MM-dd HH:mm:ss"
        return f.string(from: Date().addingTimeInterval(2 * 86_400 + 5 * 3600 + seconds))
    }

    private var squadValue: Int { owned.values.reduce(0) { $0 + (price($1.id)) } }
    func price(_ id: Int) -> Int { pros.first { $0.id == id }?.price ?? 0 }
    func pro(_ id: Int) -> Pro? { pros.first { $0.id == id } }

    private var finance: FantasyFinance {
        FantasyFinance(startingCapital: money(100_000_000), rewardsTotal: money(1_500_000), cash: money(cash), squadPurchaseValue: money(squadValue), squadMarketValue: money(squadValue),
                       squadSellingValue: money(squadValue), realizedProfit: money(0), totalAvailableValue: money(cash + squadValue))
    }

    private var clubPayload: FantasyClub {
        FantasyClub(id: 1, name: clubName, emblem: .init(code: clubEmblem, primaryColor: clubColor, secondaryColor: "#0B0B0F"), country: "CZE", foundedAt: "2027-01-10 10:00:00", visibility: privacy, logo: clubLogo, logoPending: false,
                    manager: .init(level: 3, name: "Professional", xp: 6_350, currentFloor: 5_000, nextAt: 15_000), trophies: 4,
                    season: .init(id: 1, code: "DEMO", name: "Ukázková sezóna", status: "ACTIVE", totalPoints: 412, gameweeksPlayed: 6, globalRank: 128, finance: finance))
    }

    func dashboard() async throws -> FantasyDashboard {
        try await Task.sleep(for: .milliseconds(250))
        let season = FantasySeason(id: 1, code: "DEMO", name: "Ukázková sezóna", status: "ACTIVE", startsOn: nil, endsOn: nil, startingBudget: money(100_000_000), gameMode: tactical ? FantasyPosition.mode : "CLASSIC")
        if !hasClub { return FantasyDashboard(onboarding: true, season: season, startingBudget: money(100_000_000), emblems: try await emblems(), club: nil, nextGameweek: nil) }
        return FantasyDashboard(onboarding: false, season: season, startingBudget: nil, emblems: nil, club: clubPayload, nextGameweek: gameweek)
    }

    func emblems() async throws -> [FantasyEmblem] {
        ["bullseye", "crossed_darts", "crown", "lightning", "flame", "shield", "wolf", "eagle", "lion", "star", "treble_twenty", "nine_darter"].map {
            FantasyEmblem(code: $0, name: $0.replacingOccurrences(of: "_", with: " ").capitalized, locked: $0 == "treble_twenty" || $0 == "nine_darter", unlock: $0 == "treble_twenty" ? "level:3" : nil)
        }
    }

    func createClub(name: String, emblem: String, primary: String?, key: String) async throws -> FantasyClub {
        try await Task.sleep(for: .milliseconds(400))
        clubName = name
        clubEmblem = emblem
        clubColor = primary ?? clubColor
        hasClub = true
        return clubPayload
    }

    func wallet() async throws -> FantasyWallet {
        FantasyWallet(finance: finance, transactions: [
            .init(id: 5, kind: "SALE", amount: money(12_500_000), balanceAfter: money(cash), note: nil, at: "2027-02-22 09:30:00"),
            .init(id: 4, kind: "PURCHASE", amount: money(-12_500_000), balanceAfter: money(cash - 12_500_000), note: nil, at: "2027-02-21 18:00:00"),
            .init(id: 3, kind: "REWARD", amount: money(1_500_000), balanceAfter: money(cash), note: "Odměna za kolo: TOP1", at: "2027-02-20 22:10:00"),
            .init(id: 2, kind: "PURCHASE", amount: money(-28_000_000), balanceAfter: money(cash - 1_500_000), note: nil, at: "2027-01-10 10:05:00"),
            .init(id: 1, kind: "STARTING_CAPITAL", amount: money(100_000_000), balanceAfter: money(100_000_000), note: nil, at: "2027-01-10 10:00:00"),
        ])
    }

    func history() async throws -> [FantasyHistoryRow] {
        Self.rounds.map {
            FantasyHistoryRow(gameweekId: $0.0, sequence: $0.0, name: "Kolo \($0.0)", points: $0.1, rank: $0.2, percentile: Double($0.2) / 12, status: "FINAL", chip: $0.3, paidTransfers: 0, reward: $0.4 > 0 ? money($0.4) : nil)
        }
    }

    func gameweeks() async throws -> [FantasyGameweek] {
        var done = (1...6).map { i in
            FantasyGameweek(id: i, sequence: i, name: "Kolo \(i)", status: "COMPLETED", competition: "MAIN", startsAt: nil, endsAt: nil, deadlineAt: nil, month: nil,
                            scoringProfile: "BASIC", tournamentMultiplier: i == 4 ? 1.5 : 1, dataVerification: "VERIFIED", tournaments: [])
        }
        done.append(gameweek)
        return done.reversed()
    }

    func gameweekPlayers(_ id: Int, category: String?, query: String?, sort: String, page: Int) async throws -> FantasyMarketPage {
        try await Task.sleep(for: .milliseconds(150))
        var list = pros.filter { category == nil || $0.category.rawValue == category }
        if let q = query?.lowercased(), !q.isEmpty { list = list.filter { $0.name.lowercased().contains(q) } }
        switch sort {
        case "price_asc": list.sort { $0.price < $1.price }
        case "points": list.sort { $0.points > $1.points }
        case "name": list.sort { $0.name < $1.name }
        default: list.sort { $0.price > $1.price }
        }
        let players = list.map { p in
            FantasyMarketPlayer(playerId: p.id, name: p.name, country: p.country, category: p.category.rawValue, price: money(p.price),
                                entryStatus: withdrawn(p.id) ? "WITHDRAWN" : (rotationLocked(p.id) ? "ROTATION_LOCKED" : "CONFIRMED"), events: .init(entered: 1, total: 1),
                                tournaments: [.init(tournamentId: 1, tournament: "Ukázkový Players Championship", status: "CONFIRMED")], points: p.points, selectedBy: p.selected,
                                rotation: .init(used: rotationLocked(p.id) ? 3 : 1, max: 3, remaining: rotationLocked(p.id) ? 0 : 2, blocked: rotationLocked(p.id), availableFromSequence: rotationLocked(p.id) ? 9 : nil), photo: p.photo, worldRank: p.rank)
        }
        return FantasyMarketPage(gameweek: gameweek, total: players.count, page: 1, perPage: 60, players: players)
    }

    /// Odehraná ukázková kola: (kolo, body, pořadí, karta, odměna). Součet = body sezóny (412), výsledky kola z nich vycházejí.
    static let rounds: [(Int, Double, Int, String?, Int)] = [(6, 88.0, 54, "ALL_IN", 1_000_000), (5, 61.5, 210, nil, 500_000), (4, 74.0, 120, nil, 750_000),
                                                              (3, 42.0, 640, nil, 0), (2, 69.0, 180, "TRIPLE_CAPTAIN", 750_000), (1, 77.5, 96, nil, 1_000_000)]

    /// Ukázkový turnaj kola: posledních šestnáct z ukázkových hráčů, čísla smyšlená.
    func matches(_ id: Int) async throws -> FantasyRoundMatches {
        var left = Array(pros.sorted { $0.points > $1.points }.prefix(16)), rounds: [FantasyRoundMatches.Round] = []
        for code in ["LAST_16", "QUARTER_FINAL", "SEMI_FINAL", "FINAL"] where left.count > 1 {
            let half = left.count / 2
            rounds.append(.init(code: code, matches: (0 ..< half).map { i in
                let side = { (p: Int, won: Bool) in
                    FantasyRoundMatches.Side(playerId: p, score: won ? 6 : i % 5, average: (won ? 99.4 : 92.1) - Double(i), maximums180: won ? 3 : 1, checkouts100Plus: i % 2, highestCheckout: won ? 121 : 80, checkoutPct: won ? 46.2 : 33.3)
                }
                return .init(id: id * 1_000 + rounds.count * 100 + i, date: "2027-03-08", format: "LEGS", resultType: "PLAYED", winner: "A", verified: true, source: "Ukázka", a: side(left[i].id, true), b: side(left[left.count - 1 - i].id, false))
            }))
            left = Array(left.prefix(half))
        }
        return .init(players: pros.map { .init(id: $0.id, name: $0.name, country: $0.country, photo: $0.photo) }, tournaments: [.init(id: id, name: "Ukázkový turnaj", rounds: rounds)])
    }

    func results(_ id: Int) async throws -> FantasyResults {
        // Otevřené kolo ještě nemá uzamčenou sestavu ani body
        if id == gameweek.id { return FantasyResults(gameweek: gameweek, topPlayers: [], myLineup: nil) }
        if tactical { return tacticalResults(id) }
        let picked = Array(pros.filter { [101, 104, 107, 110, 113].contains($0.id) })
        let round = Self.rounds.first { $0.0 == id }
        // Body hráčů přepočtené tak, aby součet seděl s historií kola
        let raw = picked.reduce(0.0) { acc, p in
            acc + p.points * [1.0, 1.15, 1.3, 1.5, 1.75][FantasyCategory.allCases.firstIndex(of: p.category) ?? 0] * (p.id == 101 ? 2 : 1)
        }
        let factor = round.map { $0.1 / max(raw, 1) } ?? 1
        var lineup = picked.map { p -> FantasyResults.LineupPlayer in
            let cap = p.id == 101
            let base = (p.points * factor * 2).rounded() / 2
            let mult = [1.0, 1.15, 1.3, 1.5, 1.75][FantasyCategory.allCases.firstIndex(of: p.category) ?? 0]
            let total = (base * mult * (cap ? 2 : 1) * 100).rounded() / 100
            return .init(playerId: p.id, name: p.name, slot: p.category.rawValue, category: p.category.rawValue, role: p.id == 104 ? "MATCH_WINNER" : nil, isCaptain: cap, isViceCaptain: p.id == 104,
                         isTemporary: false, played: true, points: total,
                         breakdown: .init(events: ["MATCH_WIN": 20, "LEG_WON": base - 20 > 0 ? base - 20 : 4], base: base, roleBonus: p.id == 104 ? 10 : 0, categoryMultiplier: mult, captainFactor: cap ? 2 : 1,
                                          chipExtra: 0, tournamentMultiplier: 1, total: total, benched: nil), photo: p.photo)
        }
        // Ukázkové kolo 5: placený přestup (−4) a splněná mise (+6), ostatní kola tvoří jen body hráčů
        if let target = round.map({ $0.1 - (id == 5 ? 2 : 0) }), let i = lineup.firstIndex(where: { $0.isCaptain }) {
            // Zaokrouhlovací rozdíl dorovná kapitán, aby celkem sedělo přesně
            let others = lineup.enumerated().filter { $0.offset != i }.reduce(0.0) { $0 + ($1.element.points ?? 0) }
            lineup[i].points = target - others
            lineup[i].breakdown?.total = target - others
        }
        let sum = lineup.reduce(0) { $0 + ($1.points ?? 0) } + (id == 5 ? 2 : 0)
        return FantasyResults(gameweek: FantasyGameweek(id: id, sequence: id, name: "Kolo \(id)", status: "COMPLETED", competition: "MAIN", startsAt: nil, endsAt: nil, deadlineAt: nil, month: nil,
                                                        scoringProfile: "BASIC", tournamentMultiplier: id == 4 ? 1.5 : 1, dataVerification: "VERIFIED", tournaments: []),
                              // Základní body hráčů kola ve stejném měřítku jako sestava (bez násobitelů kategorie a kapitána)
                              topPlayers: pros.map { (p: $0, pts: ($0.points * factor * 2).rounded() / 2) }
                                  .sorted { $0.pts > $1.pts }.prefix(8)
                                  .map { .init(playerId: $0.p.id, name: $0.p.name, points: $0.pts, matchesPlayed: 3, dataStatus: "VERIFIED") },
                              myLineup: .init(status: "SCORED", valid: true, invalidReason: nil, chip: round?.3, totalPoints: sum, playersPoints: id == 5 ? sum - 2 : sum, transferPenalty: id == 5 ? 4 : 0, rank: round?.2 ?? 54, participants: 1_204,
                                              percentile: Double(round?.2 ?? 54) / 1_204 * 100, pointsStatus: "FINAL", effectiveCaptainPlayerId: 101, reward: round.flatMap { $0.4 > 0 ? .init(band: "TOP5", amount: money($0.4)) : nil }, players: lineup))
    }

    func team() async throws -> FantasyTeam {
        try await Task.sleep(for: .milliseconds(200))
        let slots = demoSlots
        let players = slots.compactMap { slot -> FantasyTeam.Player? in
            guard let o = owned[slot], let p = pro(o.id) else { return nil }
            let blocked = !tactical && rotationLocked(p.id)
            return FantasyTeam.Player(playerId: p.id, name: p.name, slot: slot, category: p.category.rawValue, role: roles[p.id], isCaptain: tactical ? slot == "CAPTAIN" : captain == p.id, isViceCaptain: vice == p.id,
                                      purchasePrice: money(o.purchase), marketPrice: money(p.price), sellingPrice: money(o.purchase + max(0, p.price - o.purchase) / 2 + min(0, p.price - o.purchase)),
                                      entryStatus: withdrawn(p.id) ? "WITHDRAWN" : "CONFIRMED", events: .init(entered: 1, total: 1),
                                      rotation: .init(used: blocked ? 3 : 1, max: 3, remaining: blocked ? 0 : 2, blocked: blocked, availableFromSequence: blocked ? 9 : nil),
                                      mandatoryTransfer: withdrawn(p.id) ? "WITHDRAWN" : nil, photo: p.photo,
                                      position: tactical ? slot : nil, country: p.country, tactical: tactical ? tacticalCard(p) : nil)
        }
        return FantasyTeam(gameweek: .init(id: 7, sequence: 7, name: "Kolo 7 · Ukázka", deadlineAt: gameweek.deadlineAt, scoringProfile: "BASIC"), editable: true, players: players,
                           squadSize: 5, slots: slots, complete: players.count == 5, version: version, finance: finance,
                           transfers: .init(initialPhase: players.count < 5, freeLeft: freeLeft, freeTotal: 2, paid: 0, penaltyPerTransfer: 4, penaltyTotal: 0),
                           chip: activeChip.map { .init(code: $0, status: "PENDING", targetPlayerId: nil) }, duplicate: nil, penalty: nil,
                           mode: tactical ? FantasyPosition.mode : "CLASSIC", positionsStatus: "CONFIRMED")
    }

    func preview(_ change: FantasyTeamChange) async throws -> FantasyPreview {
        try await Task.sleep(for: .milliseconds(200))
        var cashAfter = cash
        var errors: [FantasyPreview.Problem] = []
        var transfers: [FantasyPreview.Transfer] = []
        let initial = owned.count < 5
        var free = freeLeft
        for t in change.transfers {
            if let o = t.out { cashAfter += price(o) }
            if let i = t.in { cashAfter -= price(i) }
            if !tactical, rotationLocked(t.in) { errors.append(.init(code: "ROTATION_LOCKED", message: "\(pro(t.in ?? 0)?.name ?? "Hráč") má vyčerpanou rotaci (3/3), znovu od kola 9.")) }
            let mandatory = withdrawn(t.out)
            let kind = initial ? "INITIAL" : mandatory ? "MANDATORY" : (free > 0 ? "FREE" : "PAID")
            if kind == "FREE" { free -= 1 }
            transfers.append(.init(out: t.out, incoming: t.in, kind: kind, mandatoryReason: mandatory ? "WITHDRAWN" : nil, soldPrice: t.out.map(price), boughtPrice: t.in.map(price), slot: nil, penalty: kind == "PAID" ? 4 : 0))
        }
        if cashAfter < 0 { errors.append(.init(code: "INSUFFICIENT_FUNDS", message: "Na přestupy chybí \(money(-cashAfter).display).")) }
        let counted = (initial: transfers.filter { $0.kind == "INITIAL" }.count, mandatory: transfers.filter { $0.kind == "MANDATORY" }.count,
                       free: transfers.filter { $0.kind == "FREE" }.count, paid: transfers.filter { $0.kind == "PAID" }.count)
        let penalty = Double(counted.paid * 4)
        return FantasyPreview(transfers: transfers, counts: .init(initial: counted.initial, mandatory: counted.mandatory, free: counted.free, paid: counted.paid), penalty: penalty, errors: errors,
                              preview: .init(cashAfter: money(cashAfter), penaltyPoints: penalty, freeLeftAfter: free, valid: errors.isEmpty))
    }

    func confirm(_ change: FantasyTeamChange, key: String) async throws -> FantasyTeam {
        let p = try await preview(change)
        if let e = p.errors.first { throw FantasyAPIError(message: e.message, code: e.code, status: 422) }
        for t in change.transfers {
            if let o = t.out, let slot = owned.first(where: { $0.value.id == o })?.key { owned[slot] = nil; cash += price(o) }
            if let i = t.in, let pr = pro(i) { owned[t.position ?? pr.category.rawValue] = (i, pr.price); cash -= pr.price }
        }
        // Pozice zvlášť: nejdřív se hráči vyjmou, pak posadí na nová místa
        let moved = change.positions.compactMap { id, slot in owned.first { $0.value.id == id }.map { (slot, $0.key, $0.value) } }
        for m in moved where !change.transfers.contains(where: { $0.position == m.1 }) { owned[m.1] = nil }
        for m in moved { owned[m.0] = m.2 }
        freeLeft = p.preview.freeLeftAfter
        if let c = change.captain { captain = c }
        if let v = change.viceCaptain { vice = v }
        for (id, r) in change.roles { roles[id] = r ?? nil }
        version += 1
        var t = try await team()
        t.penalty = p.penalty
        return t
    }

    func autopick() async throws -> FantasyAutopick {
        if tactical { return tacticalAutopick() }
        let picks = FantasyCategory.allCases.compactMap { c in pros.filter { $0.category == c && !rotationLocked($0.id) && !withdrawn($0.id) }.max { $0.points < $1.points } }
        return FantasyAutopick(players: picks.map { .init(playerId: $0.id, name: $0.name, category: $0.category.rawValue, price: money($0.price), recentPoints: $0.points, photo: $0.photo) },
                               cost: money(picks.reduce(0) { $0 + $1.price }), budget: money(cash + squadValue))
    }

    func transfers() async throws -> [FantasyTransferRecord] { [] }

    func chips() async throws -> FantasyChips {
        let list: [(String, String, String, Int, Int, Bool)] = tactical ? [
            ("TRIPLE_CAPTAIN", "Triple Captain", "Captain získá trojnásobek základních bodů místo dvojnásobku.", 2, 1, true),
            ("POWER_SURGE", "Power Surge", "Hráč na pozici Power získá dvojnásobek bodů za 180.", 2, 0, true),
            ("BIG_FISH", "Big Fish", "Finisher získá dvojnásobek bodů za vysoké checkouty.", 2, 0, true),
            ("PERFECT_AIM", "Perfect Aim", "Sniper získá o 50 % víc bodů za průměr.", 2, 0, true),
            ("WARRIOR_MODE", "Warrior Mode", "Warrior získá o 50 % víc bodů za výhry a legy.", 2, 0, true),
            ("MONEY_BOOST", "Money Boost", "Dočasný rozpočet +£10M jen na toto kolo.", 2, 0, true),
            ("ALL_IN", "All In", "+25 % celkových kladných bodů týmu.", 1, 1, false),
        ] : [
            ("TRIPLE_CAPTAIN", "Triple Captain", "Kapitán získá 3× body místo 2×.", 2, 1, true),
            ("MONEY_BOOST", "Money Boost", "Dočasný rozpočet +£10M jen na toto kolo.", 2, 0, true),
            ("FREE_PASS", "Free Pass", "Obejde limit rotace jednoho hráče.", 3, 0, true),
            ("MAXIMUM_STORM", "Maximum Storm", "Dvojnásobné základní body za 180.", 2, 0, false),
            ("GIANT_KILLER", "Giant Killer", "Dvojnásobek základních bodů Underdoga.", 2, 0, true),
            ("ALL_IN", "All In", "+25 % celkových kladných bodů týmu.", 1, 1, false),
        ]
        return FantasyChips(chips: list.map { .init(code: $0.0, name: $0.1, description: $0.2, granted: $0.3, used: $0.4, left: $0.3 - $0.4, availableNow: $0.5 && $0.3 > $0.4 && activeChip == nil, activeNow: activeChip == $0.0) })
    }

    func uploadLogo(_ jpeg: Data) async throws -> FantasyAPI.LogoResult {
        try await Task.sleep(for: .milliseconds(600))
        let path = FantasyDemoLogo.store(jpeg)
        clubLogo = path
        return .init(logo: path, logoPending: false, state: "APPROVED")
    }

    func removeLogo() async throws { clubLogo = nil }

    func activateChip(_ code: String, target: Int?) async throws { activeChip = code }
    func deactivateChip() async throws { activeChip = nil }

    func leaderboard(scope: String, key: String, page: Int) async throws -> FantasyLeaderboard {
        try await Task.sleep(for: .milliseconds(200))
        // Moje místo a body sedí s bannerem (sezóna) a s posledním kolem
        let (mine, total, points): (Int, Int, Double) = switch scope {
        case "GAMEWEEK": (54, 1_204, 88)
        case "MONTH": (3, 1_204, 162)
        case "COUNTRY": (17, 143, 412)
        default: (128, 1_204, 412)
        }
        let first = ["Bullseye", "Treble", "Oche", "Checkout", "Madhouse", "Shanghai", "Leg", "Ton", "Double", "Arrow"]
        let second = ["Bandits", "Trouble", "Lords", "Kings", "Crew", "Hunters", "Eighty", "United", "Wolves"]
        func entry(_ rank: Int) -> FantasyLeaderboard.Entry {
            let me = rank == mine, i = rank - 1
            let p = rank <= mine ? points * (1 + 0.28 * Double(mine - rank) / Double(max(mine, 20))) : points * (1 - 0.9 * Double(rank - mine) / Double(total))
            let move = me ? 4 : [2, -1, 0, 3, -2, 1, 0, -3, 2, 0][i % 10]
            return .init(rank: rank, previousRank: rank + move, movement: move, bestRank: rank, points: (p * 4).rounded() / 4, lastGameweekPoints: me ? 88 : Double(90 - i % 60), gameweeksPlayed: 6,
                         club: .init(id: me ? 1 : 10_000 + rank, name: me ? clubName : "\(first[i % 10]) \(second[i / 10 % 9])", emblem: me ? clubEmblem : ["bullseye", "crown", "flame", "wolf", "star"][i % 5],
                                     primaryColor: me ? clubColor : ["#FF9F1C", "#FF5A5F", "#4DA3FF", "#33D17A", "#C17CFF"][i % 5], secondaryColor: "#0B0B0F", country: "CZE", managerLevel: 5 - i % 4, logo: me ? clubLogo : nil))
        }
        let from = (page - 1) * 50 + 1
        return FantasyLeaderboard(entries: from > total ? [] : (from...min(total, from + 49)).map(entry), total: total, page: page, perPage: 50, me: entry(mine))
    }
}

/// Ukázkové logo klubu v paměti (adresa `demo-logo:…`), aby šel výběr loga vyzkoušet bez serveru.
@MainActor
enum FantasyDemoLogo {
    private static var images: [String: UIImage] = [:]

    static func store(_ data: Data) -> String {
        let path = "demo-logo:" + UUID().uuidString
        images[path] = UIImage(data: data)
        return path
    }

    static func image(_ path: String) -> UIImage? { images[path] }
}
#endif
