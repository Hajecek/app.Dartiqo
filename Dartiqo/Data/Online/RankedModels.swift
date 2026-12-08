import Foundation

/// Liga rankedu. Pořadí odpovídá `tier` ze serveru: 0 Bronz … 6 Legenda.
enum RankedLeague: Int, CaseIterable, Identifiable, Codable, Comparable {
    case bronze, silver, gold, platinum, diamond, master, legend

    var id: Int { rawValue }

    init(tier: Int) {
        self = RankedLeague(rawValue: min(max(tier, 0), RankedLeague.legend.rawValue)) ?? .bronze
    }

    static func < (lhs: RankedLeague, rhs: RankedLeague) -> Bool { lhs.rawValue < rhs.rawValue }

    var name: String {
        switch self {
        case .bronze: "Bronz"
        case .silver: "Stříbro"
        case .gold: "Zlato"
        case .platinum: "Platina"
        case .diamond: "Diamant"
        case .master: "Mistr"
        case .legend: "Legenda"
        }
    }

    /// Krátký popis ligy na kartě v seznamu lig.
    var tagline: String {
        switch self {
        case .bronze: "Tady začíná každý"
        case .silver: "První stálé zásahy"
        case .gold: "Jistota na doublech"
        case .platinum: "Pravidelné stovky"
        case .diamond: "Checkouty pod tlakem"
        case .master: "Špička žebříčku"
        case .legend: "Bez stropu, jen pořadí"
        }
    }

    /// Body na postup z úrovně: 100 + 40·s + 5·s², s je pořadí úrovně od Bronzu III.
    /// Bronz III 100, Bronz II 145, odstup roste o 10 s každou úrovní, Mistr I 2 225, Legenda bez stropu.
    /// Stejné jako RankedLeagues::promoteAt na serveru.
    func promoteAt(_ division: Int?) -> Int? {
        guard !isTop else { return nil }
        let step = RankedRank.step(self, division ?? RankedRank.divisions)
        return RankedRank.threshold(step)
    }

    /// Hranice úrovní III, II a I.
    var thresholds: [Int] {
        (1...RankedRank.divisions).reversed().compactMap { promoteAt($0) }
    }

    /// S kolika body se začíná po sestupu do úrovně: 70 % její hranice.
    func relegatedPoints(_ division: Int?) -> Int {
        (promoteAt(division) ?? RankedLeague.master.promoteAt(1) ?? 2225) * 70 / 100
    }

    var next: RankedLeague? { RankedLeague(rawValue: rawValue + 1) }
    var previous: RankedLeague? { RankedLeague(rawValue: rawValue - 1) }
    var isTop: Bool { self == .legend }
}

/// Stupeň v rankedu: liga a úroveň. Úrovně jdou III → II → I, Legenda žádnou nemá.
enum RankedRank {
    static let divisions = 3

    static func roman(_ division: Int) -> String {
        switch division {
        case 1: "I"
        case 2: "II"
        default: "III"
        }
    }

    static func title(_ league: RankedLeague, _ division: Int?) -> String {
        guard let division, !league.isTop else { return league.name }
        return "\(league.name) \(roman(division))"
    }

    /// Hranice úrovně podle jejího pořadí od Bronzu III. Stejné jako RankedLeagues::promoteAt na serveru.
    static func threshold(_ step: Int) -> Int { 100 + 40 * step + 5 * step * step }

    /// Pořadové číslo stupně, ať jde porovnat Zlato I se Platinou III.
    static func step(_ league: RankedLeague, _ division: Int?) -> Int {
        league.rawValue * divisions + (divisions - min(max(division ?? 1, 1), divisions))
    }
}

/// Pořadí hráče v sezóně.
struct RankedStanding: Codable, Equatable {
    var tier: Int
    /// 3, 2 nebo 1. U Legendy nil.
    var division: Int?
    var points: Int
    var promoteAt: Int?
    var peakTier: Int
    var peakDivision: Int?
    var played: Int
    var wins: Int
    var losses: Int
    var streak: Int
    var shield: Int
    var position: Int?
    var leaguePosition: Int?
    var leaguePlayers: Int?

    var league: RankedLeague { RankedLeague(tier: tier) }
    var peak: RankedLeague { RankedLeague(tier: peakTier) }
    var title: String { RankedRank.title(league, division) }
    var peakTitle: String { RankedRank.title(peak, peakDivision) }

    /// Další stupeň nahoru: úroveň v lize, nebo z úrovně I do další ligy na III.
    var next: (league: RankedLeague, division: Int?)? {
        guard !league.isTop else { return nil }
        if let division, division > 1 { return (league, division - 1) }
        guard let up = league.next else { return nil }
        return (up, up.isTop ? nil : RankedRank.divisions)
    }

    /// 0…1 k postupu. Legenda nemá strop, tak ukazuje plnou lištu.
    var progress: Double {
        guard let promoteAt, promoteAt > 0 else { return 1 }
        return min(max(Double(points) / Double(promoteAt), 0), 1)
    }

    var winRate: Double? { played > 0 ? Double(wins) / Double(played) : nil }

    static let empty = RankedStanding(tier: 0, division: 3, points: 0, promoteAt: 100, peakTier: 0, peakDivision: 3, played: 0, wins: 0, losses: 0, streak: 0, shield: 0)
}

struct RankedSeason: Codable, Equatable {
    var id: Int
    var name: String
}

struct RankedLeagueInfo: Codable, Equatable, Identifiable {
    var tier: Int
    var key: String
    var name: String
    var divisions: Int?
    var promoteAt: Int?
    var canRelegate: Bool
    var players: Int?

    var id: Int { tier }
    var league: RankedLeague { RankedLeague(tier: tier) }
}

struct RankedRules: Codable, Equatable {
    var promoteAt: Int
    var relegatedPoints: Int
    var shieldMatches: Int
    var divisions: Int?
    /// Bonusy za výkon. Starší server je neposílá.
    var bonuses: RankedBonusRules?
}

/// Kolik bodů dávají a berou 180 a procento zavírání.
struct RankedBonusRules: Codable, Equatable {
    var per180 = 2
    var max180 = 6
    var checkoutMinAttempts = 4
    var checkoutGood = 40
    var checkoutGoodPoints = 4
    var checkoutPoor = 20
    var checkoutPoorPoints = 3
    var lossMin = 2

    static let standard = RankedBonusRules()
}

/// Bonus nebo postih za výkon v jednom zápase.
struct RankedBonus: Codable, Equatable, Hashable {
    enum Kind: String, Codable {
        case oneEighty = "180"
        case checkout
    }

    var kind: Kind
    var points: Int
    /// Počet 180.
    var count: Int?
    /// Procento zavírání.
    var percent: Double?
}

/// Co se stalo s ligou po jednom zápase.
enum RankedEvent: String, Codable {
    case promoted, relegated, shielded
    /// Výhra se nezapočítala: soupeř odešel dřív, než skončil první leg.
    case void
}

struct RankedHistoryEntry: Codable, Equatable, Identifiable {
    var id: Int
    var matchId: String?
    var opponent: String?
    var won: Bool
    var delta: Int
    var tierBefore: Int
    var divisionBefore: Int?
    var pointsBefore: Int
    var tierAfter: Int
    var divisionAfter: Int?
    var pointsAfter: Int
    var event: RankedEvent?
    var playedAt: String
    /// Body za samotný výsledek. Starší záznamy je nemají.
    var base: Int? = nil
    /// Bonusy za 180 a zavírání. Starší záznamy je nemají.
    var bonuses: [RankedBonus]? = nil

    var change: RankedChange {
        RankedChange(
            delta: delta, event: event, won: won,
            tierBefore: tierBefore, divisionBefore: divisionBefore, pointsBefore: pointsBefore,
            tierAfter: tierAfter, divisionAfter: divisionAfter, pointsAfter: pointsAfter,
            base: base, bonuses: bonuses
        )
    }
}

/// Změna ligy a bodů po zápase. Posílá ji i online zápas jako `leagueChange`.
struct RankedChange: Codable, Equatable {
    var delta: Int
    var event: RankedEvent?
    var won: Bool
    var tierBefore: Int
    var divisionBefore: Int?
    var pointsBefore: Int
    var tierAfter: Int
    var divisionAfter: Int?
    var pointsAfter: Int
    /// Body za samotný výsledek, bez bonusů. Starší server je neposílá.
    var base: Int? = nil
    /// Bonusy a postihy za 180 a zavírání.
    var bonuses: [RankedBonus]? = nil

    var before: RankedLeague { RankedLeague(tier: tierBefore) }
    var after: RankedLeague { RankedLeague(tier: tierAfter) }
    var beforeTitle: String { RankedRank.title(before, divisionBefore) }
    var afterTitle: String { RankedRank.title(after, divisionAfter) }
    /// Postup nebo sestup změnil ligu, ne jen úroveň.
    var changedLeague: Bool { tierBefore != tierAfter }
}

struct RankedOverview: Decodable, Equatable {
    var season: RankedSeason
    var standing: RankedStanding
    var leagues: [RankedLeagueInfo]
    var rules: RankedRules
    var history: [RankedHistoryEntry]
}

struct RankedBoardPlayer: Codable, Equatable, Identifiable {
    var position: Int
    var id: String
    var name: String
    var username: String
    var photo: String?
    var division: Int?
    var points: Int
    var wins: Int
    var losses: Int
    var streak: Int
    var you: Bool
}

struct RankedLeaderboard: Decodable, Equatable {
    var tier: Int
    var leagueName: String
    var players: [RankedBoardPlayer]
}

/// Hráč v celkovém žebříčku: kromě bodů nese i ligu.
struct RankedOverallPlayer: Codable, Equatable, Identifiable {
    var position: Int
    var id: String
    var name: String
    var username: String
    var photo: String?
    var tier: Int
    var division: Int?
    var points: Int
    var wins: Int
    var losses: Int
    var streak: Int
    var you: Bool

    var league: RankedLeague { RankedLeague(tier: tier) }
    var title: String { RankedRank.title(league, division) }
}

/// Jedna stránka celkového žebříčku přes všechny ligy, od Legendy po Bronz.
struct RankedOverallPage: Decodable, Equatable {
    struct League: Decodable, Equatable, Identifiable {
        var tier: Int
        var name: String
        var players: Int
        /// Celková pozice prvního hráče ligy.
        var start: Int

        var id: Int { tier }
        var league: RankedLeague { RankedLeague(tier: tier) }
        /// Celkové pozice hráčů ligy.
        var positions: Range<Int> { start..<(start + players) }
    }

    var season: RankedSeason
    var total: Int
    var offset: Int
    var leagues: [League]
    /// Celková pozice přihlášeného hráče, když už v sezóně hrál.
    var you: Int?
    var players: [RankedOverallPlayer]
}

struct RankedQueueResult {
    var match: OnlineMatch
    /// Hráč založil vlastní lobby a čeká, než ho někdo najde.
    var searching: Bool
}

private struct RankedFailure: Decodable {
    var message: String?
    var match: OnlineMatch?
}

extension DartiqoAPI {
    func rankedOverview() async throws -> RankedOverview {
        try await rankedRequest("api/v1/ranked", method: "GET")
    }

    func rankedLeaderboard(tier: Int) async throws -> RankedLeaderboard {
        try await rankedRequest("api/v1/ranked/leaderboard", method: "GET", query: [URLQueryItem(name: "tier", value: String(tier))])
    }

    /// Celkový žebříček po stránkách, pozice od 1.
    func rankedOverall(offset: Int, limit: Int = 50) async throws -> RankedOverallPage {
        try await rankedRequest("api/v1/ranked/leaderboard/overall", method: "GET", query: [
            URLQueryItem(name: "offset", value: String(offset)),
            URLQueryItem(name: "limit", value: String(limit)),
        ])
    }

    /// Úvod ranked zápasu: vzájemné zápasy a forma obou hráčů.
    func rankedVersus(_ matchID: String) async throws -> RankedVersus {
        try await rankedRequest("api/v1/ranked/versus/\(matchID)", method: "GET")
    }

    func rankedQueue() async throws -> RankedQueueResult {
        struct Payload: Decodable {
            var match: OnlineMatch?
            var searching: Bool?
            var message: String?
        }
        let payload: Payload = try await rankedRequest("api/v1/ranked/queue", method: "POST", body: Data("{}".utf8))
        guard let match = payload.match else { throw APIError.server(payload.message ?? "Server vrátil neúplnou odpověď.") }
        return RankedQueueResult(match: match, searching: payload.searching ?? false)
    }

    private func rankedRequest<T: Decodable>(_ path: String, method: String, body: Data? = nil, query: [URLQueryItem] = []) async throws -> T {
        var url = baseURL.appending(path: path)
        if !query.isEmpty { url.append(queryItems: query) }
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.timeoutInterval = 12
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        if let body {
            request.httpBody = body
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }
        if let token {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await APIConnection.shared.data(for: request)
        } catch {
            throw APIError.network(error.localizedDescription)
        }
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        if status == 401 {
            let failure = try? JSONDecoder().decode(RankedFailure.self, from: data)
            throw APIError.unauthorized(failure?.message ?? "Přihlášení vypršelo.")
        }
        guard (200..<300).contains(status) else {
            let failure = try? JSONDecoder().decode(RankedFailure.self, from: data)
            throw OnlineFailure(message: failure?.message ?? "Server odpověděl chybou \(status).", match: failure?.match)
        }
        do {
            return try JSONDecoder().decode(T.self, from: data)
        } catch {
            throw APIError.server("Server poslal nečekanou odpověď.")
        }
    }
}

/// Úvod ranked zápasu: vzájemné zápasy obou hráčů a jejich forma.
struct RankedVersus: Decodable, Equatable {
    struct Mutual: Decodable, Equatable {
        var played: Int
        var wins: Int
        var losses: Int
        var draws: Int
    }

    struct Game: Decodable, Equatable {
        /// won, lost nebo draw z pohledu přihlášeného hráče.
        var result: String
        var ranked: Bool
        var myAverage: Double?
        var theirAverage: Double?
        var playedAt: String
    }

    struct Form: Decodable, Equatable {
        var average: Double?
        var played: Int
        var wins: Int
        var losses: Int
        var streak: Int
    }

    var mutual: Mutual
    var recent: [Game]
    var you: Form
    var opponent: Form
}

/// Body za zápas, stejný výpočet jako na serveru (RankedLeagues::winPoints a lossPoints).
enum RankedPoints {
    /// Výhra: 25, za každou ligu rozdílu ±5 (10–40). Od třetí výhry v řadě +5.
    static func win(mine: RankedLeague, opponent: RankedLeague, streak: Int) -> Int {
        let gap = opponent.rawValue - mine.rawValue
        var points = max(10, min(40, 25 + 5 * gap))
        if streak >= 2 { points += 5 }
        return points
    }

    /// Prohra: 20, za každou ligu rozdílu ∓4 (8–32). V Bronzu polovina.
    static func loss(mine: RankedLeague, opponent: RankedLeague) -> Int {
        let gap = opponent.rawValue - mine.rawValue
        var points = max(8, min(32, 20 - 4 * gap))
        if mine == .bronze { points = (points + 1) / 2 }
        return points
    }
}
