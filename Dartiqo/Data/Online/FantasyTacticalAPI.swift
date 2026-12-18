import Foundation

// MARK: - Tactical Five

/// Pět pozic sestavy. Na každou může kterýkoli hráč; každá boduje jinak (matici posílá server).
enum FantasyPosition: String, CaseIterable, Identifiable {
    case captain = "CAPTAIN", power = "POWER", finisher = "FINISHER", sniper = "SNIPER", warrior = "WARRIOR"

    static let mode = "TACTICAL_FIVE"

    var id: String { rawValue }

    var name: String {
        switch self {
        case .captain: "Captain"
        case .power: "Power"
        case .finisher: "Finisher"
        case .sniper: "Sniper"
        case .warrior: "Warrior"
        }
    }

    var short: String {
        switch self {
        case .captain: "C"
        case .power: "PWR"
        case .finisher: "FIN"
        case .sniper: "SNP"
        case .warrior: "WAR"
        }
    }

    /// Co pozice dělá, jednou větou.
    var effect: String {
        switch self {
        case .captain: "Všechny body dvakrát"
        case .power: "Navíc za 180"
        case .finisher: "Navíc za vysoké checkouty"
        case .sniper: "Navíc za průměr"
        case .warrior: "Navíc za výhry a legy"
        }
    }

    /// Koho sem dát.
    var advice: String {
        switch self {
        case .captain: "Tvůj nejspolehlivější hráč. Dvakrát se počítají i body za prohru."
        case .power: "Hráč, který hází hodně maxim a odehraje dlouhé zápasy."
        case .finisher: "Hráč, který zavírá ze sta a víc."
        case .sniper: "Hráč s průměrem přes 95. Nad 100 bonus prudce roste."
        case .warrior: "Hráč, který postoupí daleko. Počítá se každá výhra a každý leg."
        }
    }

    var skill: FantasySkill {
        switch self {
        case .captain: .leadership
        case .power: .power
        case .finisher: .finishing
        case .sniper: .accuracy
        case .warrior: .winning
        }
    }
}

enum FantasySkill: String, CaseIterable, Identifiable {
    case leadership, power, finishing, accuracy, winning
    var id: String { rawValue }
    var name: String { rawValue.capitalized }
}

/// Název a zkratka místa v sestavě: pozice v Tactical Five, kategorie v původním režimu.
enum FantasySlot {
    static func name(_ code: String) -> String {
        FantasyPosition(rawValue: code)?.name ?? FantasyCategory(rawValue: code)?.name ?? code
    }
}

/// Taktická karta hráče: dovednosti 0–99, vhodnost na pozice a očekávané body. Co server nemá z čeho spočítat, je `nil`.
struct FantasyTactical: Decodable, Hashable {
    struct Skills: Decodable, Hashable {
        var leadership: Int?
        var power: Int?
        var finishing: Int?
        var accuracy: Int?
        var winning: Int?

        subscript(_ s: FantasySkill) -> Int? {
            switch s {
            case .leadership: leadership
            case .power: power
            case .finishing: finishing
            case .accuracy: accuracy
            case .winning: winning
            }
        }
    }
    struct Position: Decodable, Hashable {
        var fit: Int?
        var expectedPoints: Double?
        /// Dost dat na to, aby se dalo podle odhadu rozhodovat.
        var reliable: Bool
        var valueScore: Int?
        var averagePoints: Double?
        var gameweeks: Int
    }
    var ovr: Int?
    var ovrChange: Int?
    var limitedData: Bool
    var sampleMatches: Int?
    var skills: Skills
    var maximumsPerLeg: Double?
    var bestPosition: String?
    var form: Double?
    var priceChange: FantasyMoney?
    var positions: [String: Position]
    var badges: [String]

    func expected(_ slot: String) -> Double? { positions[slot].flatMap { $0.reliable ? $0.expectedPoints : nil } }
}

struct FantasyTacticalMarketPage: Decodable {
    var total: Int
    var page: Int
    var perPage: Int
    var players: [FantasyMarketPlayer]
}

/// Filtry trhu; prázdné se neposílají. Filtruje server.
struct FantasyMarketFilter: Equatable {
    var minPrice: Int?
    var maxPrice: Int?
    var country: String?
    var maxRank: Int?
    var minOvr: Int?
    var minSkill: Int?
    var minFit: Int?
    var minExpected: Int?
    var minValue: Int?
    var minForm: Int?
    var trend: String?
    var badge: String?

    var params: [String: String] {
        var p: [String: String] = [:]
        p["min_price"] = minPrice.map(String.init)
        p["max_price"] = maxPrice.map(String.init)
        p["country"] = country
        p["max_rank"] = maxRank.map(String.init)
        p["min_ovr"] = minOvr.map(String.init)
        p["min_skill"] = minSkill.map(String.init)
        p["min_fit"] = minFit.map(String.init)
        p["min_expected"] = minExpected.map(String.init)
        p["min_value"] = minValue.map(String.init)
        p["min_form"] = minForm.map(String.init)
        p["trend"] = trend
        p["badge"] = badge
        return p
    }

    var count: Int { params.count }
}

/// Podrobnosti hráče: dovednosti, vhodnost, body na pozicích po kolech, zápasy a turnaje.
struct FantasyPlayerTactical: Decodable {
    struct Skills: Decodable {
        struct Point: Decodable, Hashable { var date: String; var ovr: Int? }
        var ovr: Int?
        var ovrChange: Int?
        var limitedData: Bool
        var sampleMatches: Int?
        var skills: FantasyTactical.Skills
        var history: [Point]
        var updatedAt: String?
    }
    struct Fit: Decodable {
        var bestPosition: String?
        var limitedData: Bool
        var positions: [String: FantasyTactical.Position]
    }
    struct Performance: Decodable {
        struct Round: Decodable, Hashable, Identifiable {
            var gameweekId: Int
            var sequence: Int
            var name: String
            var basePoints: Double
            var points: [String: Double]
            var id: Int { gameweekId }
        }
        var gameweeks: [Round]
    }
    struct Match: Decodable, Hashable {
        var tournament: String
        var round: String
        var opponent: String?
        var won: Bool
        var score: String?
        var date: String?
        var average: Double?
        var maximums: Int?
        var highCheckouts: Int?
    }
    struct Upcoming: Decodable, Hashable {
        var name: String
        var category: String
        var startDate: String?
        var entryStatus: String
    }
    var skills: Skills
    var fit: Fit
    var performance: Performance
    var matches: [Match]
    var upcoming: [Upcoming]
}

/// Návrh rozmístění současné pětice. Nic nemění, jen radí.
struct FantasyOptimizer: Decodable, Hashable {
    struct Change: Decodable, Hashable, Identifiable {
        var playerId: Int
        var name: String
        var from: String
        var to: String
        var difference: Double
        var reason: String
        var id: Int { playerId }
    }
    /// Z čeho návrh vychází: EXPECTED (očekávané body), FIT (vhodnost), PRICE (bez dat, nic nedoporučuje).
    var basis: String
    var available: Bool
    var recommended: [String: Int]
    var changes: [Change]
    var currentExpected: Double?
    var recommendedExpected: Double?
    var difference: Double?
}

struct FantasyAnalysis: Decodable, Hashable {
    struct Position: Decodable, Hashable, Identifiable {
        var position: String
        var playerId: Int
        var name: String
        var fit: Int?
        var expectedPoints: Double?
        var rating: String
        var bestPosition: String?
        var id: String { position }
    }
    struct Warning: Decodable, Hashable, Identifiable {
        var code: String
        var playerId: Int
        var message: String
        var id: Int { playerId }
    }
    struct Transfer: Decodable, Hashable, Identifiable {
        struct Out: Decodable, Hashable { var playerId: Int; var name: String; var expectedPoints: Double; var sellingPrice: FantasyMoney }
        struct In: Decodable, Hashable { var playerId: Int; var name: String; var expectedPoints: Double; var price: FantasyMoney; var country: String? = nil; var photo: FantasyPhoto? = nil; var tactical: FantasyTactical? = nil }
        var position: String
        var out: Out
        var incoming: In
        var gain: Double
        var penalty: Double
        var mandatory: Bool
        var cashAfter: FantasyMoney
        var id: String { position }

        enum CodingKeys: String, CodingKey {
            case position, out, incoming = "in", gain, penalty, mandatory, cashAfter
        }
    }
    var positions: [Position]
    var warnings: [Warning]
    var optimizer: FantasyOptimizer?
    var smartTransfers: [Transfer]
}

/// Bodovací matice pozic platná pro kolo.
struct FantasyPositionScoring: Decodable, Hashable {
    var version: Int
    var events: [String]
    var base: [String: Double]
    var positions: [String: [String: Double]]
    var majorMultiplier: Double?
}

/// Statistiky manažera podle pozic a umístění ve speciálních žebříčcích.
struct FantasyTacticalStats: Decodable, Hashable {
    struct Position: Decodable, Hashable, Identifiable {
        var code: String
        var points: Double
        var average: Double?
        var managerAverage: Double?
        var specialization: Double?
        var gameweeks: Int
        var id: String { code }
    }
    struct Player: Decodable, Hashable { var id: Int; var name: String }
    struct Pick: Decodable, Hashable { var player: Player; var position: String; var points: Double; var price: FantasyMoney? }
    struct Transfer: Decodable, Hashable { var player: Player; var sold: String?; var points: Double; var gameweeks: Int; var price: FantasyMoney? }
    struct Change: Decodable, Hashable { var player: Player; var from: String?; var to: String?; var sequence: Int?; var at: String? }
    struct Board: Decodable, Hashable, Identifiable { var code: String; var name: String; var rank: Int?; var points: Double?; var id: String { code } }
    var positions: [Position]
    var bestPosition: String?
    var bestPick: Pick?
    var bestTransfer: Transfer?
    var specializationPoints: Double?
    var realizedProfit: FantasyMoney?
    var positionChanges: [Change]
    var boards: [Board]
}

extension FantasyAPI {
    private struct AnalysisResponse: Decodable { var analysis: FantasyAnalysis }
    private struct ScoringResponse: Decodable { var scoring: FantasyPositionScoring }
    private struct StatsResponse: Decodable { var stats: FantasyTacticalStats }

    /// Trh pro pozici: řadí a filtruje server podle vhodnosti právě na ni.
    func market(position: String, query: String, sort: String, filter: FantasyMarketFilter, page: Int) async throws -> FantasyTacticalMarketPage {
        var q = filter.params
        q["position"] = position
        q["sort"] = sort
        q["page"] = String(page)
        q["per_page"] = "50"
        if !query.isEmpty { q["q"] = query }
        return try await request(FantasyTacticalMarketPage.self, "market", method: "GET", query: q)
    }

    func playerTactical(_ id: Int) async throws -> FantasyPlayerTactical {
        try await request(FantasyPlayerTactical.self, "players/\(id)/tactical", method: "GET")
    }

    func analysis() async throws -> FantasyAnalysis {
        try await request(AnalysisResponse.self, "team/analysis", method: "GET").analysis
    }

    func positionScoring(gameweek: Int?) async throws -> FantasyPositionScoring {
        try await request(ScoringResponse.self, "positions/scoring", method: "GET", query: gameweek.map { ["gameweek": String($0)] } ?? [:]).scoring
    }

    func tacticalStats() async throws -> FantasyTacticalStats {
        try await request(StatsResponse.self, "club/tactical-stats", method: "GET").stats
    }
}
