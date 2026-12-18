import Foundation

/// Pokročilé funkce DARTIQO FANTASY (fáze 9): Scout, mise kola, Manager XP a kosmetika, vitrína trofejí,
/// Hall of Fame, divize, Head-to-Head a samostatná Premier League Fantasy. Indikátory, XP, trofeje i body
/// počítá výhradně server; XP a trofeje jsou jen kosmetické (nikdy nezvyšují rozpočet).
extension FantasyAPI {
    func scout(indicator: String?, category: String?, query: String, sort: String, page: Int = 1) async throws -> FantasyScoutPage {
        var q = ["sort": sort, "page": String(page), "per_page": "30"]
        if let indicator { q["indicator"] = indicator }
        if let category { q["category"] = category }
        if !query.isEmpty { q["q"] = query }
        return try await request(FantasyScoutPage.self, "scout", method: "GET", query: q)
    }

    func scoutPlayer(_ id: Int) async throws -> FantasyScoutDetail {
        try await request(ScoutDetailResponse.self, "scout/players/\(id)", method: "GET").player
    }

    func missions() async throws -> FantasyMissions {
        try await request(FantasyMissions.self, "missions", method: "GET")
    }

    func progress() async throws -> FantasyProgress {
        try await request(FantasyProgress.self, "progress", method: "GET")
    }

    func setCosmetics(title: String??, frame: String??) async throws -> FantasyCosmetics.Selected {
        var body: [String: Any] = [:]
        if let title { body["title"] = title ?? NSNull() }
        if let frame { body["frame"] = frame ?? NSNull() }
        return try await request(CosmeticsResponse.self, "club/cosmetics", body: body).selected
    }

    func hallOfFame() async throws -> FantasyHallOfFame {
        try await request(FantasyHallOfFame.self, "hall-of-fame", method: "GET")
    }

    func divisions(id: Int?) async throws -> FantasyDivisions {
        try await request(FantasyDivisions.self, "divisions", method: "GET", query: id.map { ["id": String($0)] } ?? [:])
    }

    func premierLeague() async throws -> FantasyPremierLeague {
        try await request(FantasyPremierLeague.self, "special/premier-league", method: "GET")
    }

    func enterPremierLeague(gameweek: Int, picks: [Int], captain: Int, key: String) async throws -> FantasyPremierLeague.Night {
        try await request(NightResponse.self, "special/premier-league/\(gameweek)/entry", body: ["picks": picks, "captain": captain], idempotencyKey: key).gameweek
    }

    private struct ScoutDetailResponse: Decodable { var player: FantasyScoutDetail }
    private struct CosmeticsResponse: Decodable { var selected: FantasyCosmetics.Selected }
    private struct NightResponse: Decodable { var gameweek: FantasyPremierLeague.Night }
}

// MARK: - Scout

/// Ukazatele Scoutu (počítá server z ověřených dat a uzamčených sestav).
enum FantasyScoutIndicator: String, CaseIterable, Identifiable {
    case risingStar = "RISING_STAR", bestValue = "BEST_VALUE", hiddenGem = "HIDDEN_GEM", inForm = "IN_FORM", priceDrop = "PRICE_DROP"
    case mostSelected = "MOST_SELECTED", differential = "DIFFERENTIAL", rotationLocked = "ROTATION_LOCKED", doubtful = "DOUBTFUL"

    var id: String { rawValue }
    var name: String {
        switch self {
        case .risingStar: "Rising Star"
        case .bestValue: "Best Value"
        case .hiddenGem: "Hidden Gem"
        case .inForm: "In Form"
        case .priceDrop: "Price Drop"
        case .mostSelected: "Most Selected"
        case .differential: "Differential"
        case .rotationLocked: "Rotation Locked"
        case .doubtful: "Doubtful"
        }
    }
    var symbol: String {
        switch self {
        case .risingStar: "arrow.up.forward.circle.fill"
        case .bestValue: "sterlingsign.circle.fill"
        case .hiddenGem: "diamond.fill"
        case .inForm: "flame.fill"
        case .priceDrop: "arrow.down.right.circle.fill"
        case .mostSelected: "person.3.fill"
        case .differential: "sparkles"
        case .rotationLocked: "lock.fill"
        case .doubtful: "questionmark.circle.fill"
        }
    }
    /// Varovné ukazatele (rotace, nejistá účast) jsou oranžové, ostatní v barvě klubu.
    var isWarning: Bool { self == .rotationLocked || self == .doubtful || self == .priceDrop }
}

struct FantasyScoutPlayer: Decodable, Hashable, Identifiable {
    struct Rotation: Decodable, Hashable { var used: Int; var max: Int; var remaining: Int; var blocked: Bool; var availableFromSequence: Int? }
    struct Result: Decodable, Hashable, Identifiable {
        var matchId: Int
        var tournament: String
        var round: String?
        var date: String?
        var opponent: String?
        var won: Bool
        var score: String
        var id: Int { matchId }
    }
    var id: Int
    var name: String
    var country: String?
    var worldRank: Int?
    var category: String
    var price: FantasyMoney
    var priceChange: FantasyMoney?
    var form: Double?
    var seasonPoints: Double
    var lastGameweekPoints: Double?
    var pointsPerMillion: Double?
    var ownershipPct: Double?
    var nextGameweekEntry: String?
    var rotation: Rotation?
    var indicators: [String]
    var lastResults: [Result]?

    var indicatorList: [FantasyScoutIndicator] { indicators.compactMap(FantasyScoutIndicator.init(rawValue:)) }
}

struct FantasyScoutPage: Decodable {
    struct Indicator: Decodable, Hashable { var code: String; var name: String; var count: Int }
    struct NextGameweek: Decodable, Hashable { var id: Int; var sequence: Int; var name: String; var status: String }
    var items: [FantasyScoutPlayer]
    var page: Int
    var perPage: Int
    var total: Int
    var nextGameweek: NextGameweek?
    var indicators: [Indicator]
}

struct FantasyScoutDetail: Decodable, Hashable, Identifiable {
    struct Stats: Decodable, Hashable {
        var matches: Int
        var winRate: Double?
        var average: Double?
        var maximums180: Int?
        var checkouts100Plus: Int?
        var highestCheckout: Int?
        var checkoutPct: Double?
        var matchesWithStats: Int

        enum CodingKeys: String, CodingKey {
            case matches, winRate, average, highestCheckout, checkoutPct, matchesWithStats
            case maximums180 = "maximums180"
            case checkouts100Plus = "checkouts100Plus"
        }
    }
    struct PointsRow: Decodable, Hashable, Identifiable { var gameweekId: Int; var sequence: Int; var name: String; var points: Double; var matches: Int; var id: Int { gameweekId } }
    struct Upcoming: Decodable, Hashable, Identifiable { var tournamentId: Int; var name: String; var startDate: String?; var entry: String; var id: Int { tournamentId } }
    struct Role: Decodable, Hashable { var code: String; var reason: String }
    struct PricePoint: Decodable, Hashable { var price: FantasyMoney; var change: FantasyMoney; var kind: String; var at: String }

    var id: Int
    var name: String
    var country: String?
    var worldRank: Int?
    var category: String
    var price: FantasyMoney
    var priceChange: FantasyMoney?
    var form: Double?
    var seasonPoints: Double
    var pointsPerMillion: Double?
    var ownershipPct: Double?
    var nextGameweekEntry: String?
    var rotation: FantasyScoutPlayer.Rotation?
    var indicators: [String]
    var lastResults: [FantasyScoutPlayer.Result]
    var pointsHistory: [PointsRow]
    var priceHistory: [PricePoint]
    var stats: Stats
    var upcoming: [Upcoming]
    /// V Tactical Five role nejsou, místo nich je vhodnost na pozice.
    var recommendedRole: Role?

    var indicatorList: [FantasyScoutIndicator] { indicators.compactMap(FantasyScoutIndicator.init(rawValue:)) }
}

// MARK: - Mise

struct FantasyMissions: Decodable {
    struct Mission: Decodable, Hashable, Identifiable {
        struct Progress: Decodable, Hashable { var value: Double?; var target: Double?; var final: Bool? }
        var id: Int
        var code: String
        var name: String
        var description: String
        var rewardPoints: Double
        var rewardXp: Int
        var status: String
        var pointsAwarded: Double
        var progress: Progress?
    }
    var gameweek: FantasyLeaderboard.Gameweek?
    var missions: [Mission]
}

extension FantasyLeaderboard {
    struct Gameweek: Decodable, Hashable { var id: Int; var sequence: Int; var name: String; var status: String }
}

// MARK: - XP, kosmetika, trofeje

struct FantasyCosmetics: Decodable, Hashable {
    struct Item: Decodable, Hashable, Identifiable { var code: String; var name: String; var kind: String; var level: Int; var unlocked: Bool; var id: String { code } }
    struct Pick: Decodable, Hashable { var code: String; var name: String }
    struct Selected: Decodable, Hashable { var title: Pick?; var frame: Pick? }
    var selected: Selected
    var available: [Item]
}

struct FantasyCabinet: Decodable, Hashable {
    struct TrophyType: Decodable, Hashable, Identifiable {
        var code: String
        var name: String
        var description: String
        var category: String
        var xp: Int
        var count: Int
        var earned: Bool
        var lastAwardedAt: String?
        var id: String { code }
    }
    struct Item: Decodable, Hashable, Identifiable { var id: Int; var code: String; var title: String; var season: String; var scope: String; var awardedAt: String }
    var total: Int
    var types: [TrophyType]
    var items: [Item]
}

struct FantasyProgress: Decodable {
    struct Level: Decodable, Hashable { var level: Int; var name: String; var xp: Int }
    struct XpRow: Decodable, Hashable { var amount: Int; var reason: String; var at: String }
    var manager: FantasyClub.Manager
    var levels: [Level]
    var cosmetics: FantasyCosmetics
    var cabinet: FantasyCabinet
    var recentXp: [XpRow]
}

struct FantasyHallOfFame: Decodable {
    struct Club: Decodable, Hashable {
        var clubId: Int?
        var name: String
        var emblem: String
        var primaryColor: String
        var secondaryColor: String
        var country: String?
        var managerLevel: Int
        var logo: String?
    }
    struct Season: Decodable, Hashable { var season: String; var champions: [Club]?; var financialMasters: [Club]? }
    struct Record: Decodable, Hashable, Identifiable { var code: String; var name: String; var value: Double; var detail: String; var club: Club; var id: String { code } }
    var seasons: [Season]
    var records: [Record]
}

// MARK: - Divize

struct FantasyDivisions: Decodable {
    struct Table: Decodable, Hashable {
        struct Row: Decodable, Hashable, Identifiable {
            var position: Int
            var points: Double
            var gameweeksPlayed: Int
            var zone: String?
            var movement: String?
            var isMe: Bool
            var club: FantasyLeaderboard.Club
            var id: Int { club.id }
        }
        var id: Int
        var name: String
        var tier: Int
        var group: Int
        var size: Int
        var promotionPlaces: Int
        var relegationPlaces: Int
        var standings: [Row]
    }
    struct Group: Decodable, Hashable, Identifiable { var id: Int; var name: String; var tier: Int; var members: Int }
    var division: Table?
    var divisions: [Group]
}

// MARK: - Head-to-Head (v detailu ligy)

struct FantasyHeadToHead: Decodable, Hashable {
    struct Club: Decodable, Hashable {
        var id: Int
        var name: String
        var emblem: String
        var primaryColor: String
        var secondaryColor: String
        var logo: String?
    }
    struct Row: Decodable, Hashable, Identifiable {
        var rank: Int
        var club: Club?
        var played: Int
        var won: Int
        var drawn: Int
        var lost: Int
        var points: Int
        var scoreFor: Double
        var scoreAgainst: Double
        var isMe: Bool
        var id: Int { club?.id ?? -rank }
    }
    struct Fixture: Decodable, Hashable, Identifiable {
        var id: Int
        var gameweekId: Int
        var sequence: Int
        var gameweekName: String
        var home: Club?
        var away: Club?
        var bye: Bool
        var homePoints: Double?
        var awayPoints: Double?
        var final: Bool
        var result: String?
    }
    var standings: [Row]
    var current: [Fixture]
    var mine: [Fixture]
}

// MARK: - Premier League Fantasy

struct FantasyPremierLeague: Decodable {
    struct Rules: Decodable, Hashable { var picks: Int; var captainFactor: Double }
    struct Player: Decodable, Hashable, Identifiable { var id: Int; var name: String; var country: String?; var category: String; var points: Double? }
    struct Entry: Decodable, Hashable { var picks: [Int]; var captain: Int; var points: Double?; var rank: Int?; var status: String }
    struct Night: Decodable, Hashable, Identifiable {
        var id: Int
        var name: String
        var status: String
        var deadlineAt: String?
        var startsAt: String?
        var editable: Bool
        var players: [Player]
        var entry: Entry?
        var entries: Int
    }
    struct Standing: Decodable, Hashable, Identifiable {
        var rank: Int
        var points: Double
        var nights: Int
        var wins: Int
        var isMe: Bool
        var club: FantasyHeadToHead.Club
        var id: Int { club.id }
    }
    var name: String
    var rules: Rules
    var gameweeks: [Night]
    var standings: [Standing]
}
