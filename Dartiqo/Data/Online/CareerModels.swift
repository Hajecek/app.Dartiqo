import Foundation

// Modely čtecích pohledů kariéry (`/api/v1/careers/{id}/…`). Klíče přichází ve snake_case.

/// PHP posílá prázdný slovník jako `[]`; tohle přečte obojí.
struct LenientDictionary<Value: Decodable>: Decodable {
    var values: [String: Value]

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let dict = try? container.decode([String: Value].self) {
            values = dict
        } else {
            values = [:]
        }
    }

    init(_ values: [String: Value] = [:]) { self.values = values }
}

struct CareerPlayerRef: Decodable, Hashable, Identifiable {
    var id: Int
    var name: String
    var country: String?
    var isUser: Bool?
    var origin: String?
    var tourCard: Bool?
    /// Náhled fotky z Wikimedia Commons (jen skuteční hráči PDC).
    var photo: String?

    var isMe: Bool { isUser == true }
}

// MARK: Žebříčky

struct CareerRankingPage: Decodable {
    struct System: Decodable, Hashable, Identifiable {
        var code: String
        var name: String
        var id: String { code }
    }
    struct Rule: Decodable {
        var windowType: String?
        var windowYears: Int?
        var notes: String?
        var verification: String?
    }
    struct Standing: Decodable {
        var position: Int
        var amount: Double
        var previousPosition: Int?
    }
    struct Row: Decodable, Identifiable {
        var position: Int
        var previousPosition: Int?
        var amount: Double
        var player: CareerPlayerRef
        var average: Double?
        var titles: Int?
        var id: Int { player.id }

        /// Kladné číslo = posun nahoru.
        var movement: Int? { previousPosition.map { $0 - position } }
    }

    var system: String
    var name: String
    var rule: Rule?
    var systems: [System]
    var page: Int
    var pages: Int
    var total: Int
    var asOf: String?
    var user: Standing?
    var rows: [Row]
}

// MARK: Obhajoba prize money

/// Prize money ze stejného turnaje dřív (světový žebříček před dvěma lety, ProTour před rokem), kterou hráč obhajuje:
/// po skončení turnaje se odečte ze žebříčku a zároveň přibude nová, jako v oficiálním žebříčku PDC.
struct CareerDefending: Decodable, Hashable {
    /// Kde hráč je teď a kde bude po turnaji, když nic nezíská (jen v detailu před skončením turnaje).
    struct Projection: Decodable, Hashable {
        var positionNow: Int?
        var amountNow: Double
        var positionAfter: Int?
        var amountAfter: Double
    }
    var amount: Double
    var result: String?
    var season: Int
    var tournamentId: Int
    /// Kolik hráč u turnaje do žebříčku získal (jen v detailu po skončení turnaje).
    var earned: Double?
    var projection: Projection?

    /// Čistý pohyb v žebříčku po turnaji: získané minus obhajované.
    var net: Double? { earned.map { $0 - amount } }
}

/// Obhajoba v jednom žebříčku: světový žebříček PDC (104 týdnů, ročník před dvěma lety) nebo ProTour (52 týdnů, před rokem).
struct CareerDefense: Hashable, Identifiable {
    enum Ranking: String {
        case oom = "Světový žebříček", protour = "ProTour žebříček"
        /// Krátký název do řádků v seznamech.
        var short: String { self == .oom ? "Světový" : "ProTour" }
        /// Kód žebříčku na serveru (barva a ikona jako na obrazovce žebříčků).
        var code: String { self == .oom ? "pdc_order_of_merit" : "protour_order_of_merit" }
    }
    let ranking: Ranking
    let value: CareerDefending
    var id: String { ranking.rawValue }

    static func list(_ oom: CareerDefending?, _ protour: CareerDefending?) -> [CareerDefense] {
        [oom.map { CareerDefense(ranking: .oom, value: $0) }, protour.map { CareerDefense(ranking: .protour, value: $0) }].compactMap { $0 }
    }
}

// MARK: Kalendář

struct CareerCalendarItem: Decodable, Identifiable, Hashable {
    var id: Int
    var name: String
    var tier: String
    var startDate: String
    var endDate: String
    var city: String?
    var venue: String?
    var isRanking: Bool
    var entryRequirement: String?
    var isSimulated: Bool
    var inDays: Int?
    var defending: CareerDefending?
    var defendingProtour: CareerDefending?
    var category: String?
    var entry: String?
    var registration: String?
    var registrationEventId: Int?
    var dateSimulated: Bool?
    var status: String
    /// Naplánovaný major: `qualified` / `not_qualified` (kdyby začínal dnes).
    var qualification: String?

    var isMine: Bool { entry == "registered" }
    var defenses: [CareerDefense] { CareerDefense.list(defending, defendingProtour) }
    var month: String { String(startDate.prefix(7)) }
}

// MARK: Turnaj

struct CareerTournamentDetail: Decodable {
    struct Tournament: Decodable {
        var id: Int
        var name: String
        var tier: String
        var category: String?
        var season: Int
        var startDate: String
        var endDate: String
        var dateSimulated: Bool?
        var city: String?
        var venue: String?
        var fieldSize: Int?
        var entrants: Int?
        var isRanking: Bool
        var entryRequirement: String?
        var status: String
        var isSimulated: Bool
        var prizeFund: Double?
        var prizeMoney: LenientDictionary<Double?>?
        var prizeSimulated: Bool
        var rankingSystems: [String]?
        var winner: CareerPlayerRef?
        var userEntry: String?
        var defending: CareerDefending?
        var defendingProtour: CareerDefending?

        var defenses: [CareerDefense] { CareerDefense.list(defending, defendingProtour) }
    }
    struct Reference: Decodable {
        var dateStatus: String?
        var prizeMoneyStatus: String?
        var verificationStatus: String?
        var sourceName: String?
        var sourceUrl: String?
    }
    struct Match: Decodable, Identifiable, Hashable {
        var id: Int
        var status: String
        var mode: String?
        var isUser: Bool
        var p1: CareerPlayerRef?
        var p2: CareerPlayerRef?
        var score: [Int]
        var sets: Bool
        var averages: [Double?]
        var winnerId: Int?

        var isPlayed: Bool { status == "completed" || status == "walkover" }
    }
    struct Round: Decodable, Identifiable, Hashable {
        var id: Int
        var no: Int
        var stage: String?
        var stageNo: Int?
        var name: String
        var resultKey: String
        var date: String
        var legsToWin: Int
        var setsToWin: Int
        var status: String
        var matches: [Match]
    }
    struct StandingRow: Decodable, Identifiable, Hashable {
        var playerId: Int
        var points: Int
        var played: Int
        var won: Int
        var legsFor: Int
        var legsAgainst: Int
        var position: Int
        var player: CareerPlayerRef?
        var nightsWon: Int?
        var advances: Bool
        /// Premier League od 2027: vyřazen po 15. večeru (9. a 10. místo).
        var eliminated: Bool?
        var id: Int { playerId }
    }
    struct Table: Decodable, Hashable {
        var label: String
        var rows: [StandingRow]
    }
    struct Standings: Decodable {
        var type: String
        var advance: Int
        var tables: [Table]
    }

    struct Qualification: Decodable {
        struct Path: Decodable, Hashable {
            var label: String
            var system: String?
            var position: Int?
            var amount: Double?
            var lastPosition: Int?
        }
        var rule: String
        var fieldSize: Int
        var notes: String?
        var verification: String?
        var sources: [String]
        var qualified: Bool
        var via: String?
        var paths: [Path]
        var asOf: String?
    }

    var tournament: Tournament
    var reference: Reference?
    var rounds: [Round]
    var structure: String?
    var standings: Standings?
    var qualification: Qualification?
}

// MARK: Hráč

struct CareerPlayerDetail: Decodable {
    struct Player: Decodable {
        var id: Int
        var name: String
        var country: String?
        var isUser: Bool?
        var origin: String?
        var tourCard: Bool?
        var nickname: String?
        var age: Int?
        var hand: String?
        var tourCardRoute: String?
        var status: String?
        var photo: String?
    }
    /// Autor a licence fotky z Wikimedia Commons.
    struct PhotoCredit: Decodable {
        var url: String
        var pageUrl: String?
        var author: String?
        var license: String?
        var licenseUrl: String?
    }
    struct Attributes: Decodable {
        var threeDartAverage: Double
        var first9Average: Double?
        var checkoutPct: Double
        var perLeg180: Double?
        var scoring: Int?
        var finishing: Int?
        var consistency: Int?
        var pressure: Int?
        var mental: Int?
        var decidingLeg: Int?
        var form: Int?
        var fatigue: Int?
        var source: String?
        var sourceNote: String?
        /// Skutečné hodnoty PDC, když je kariéra přepočtená obtížností.
        var real: Real?
        struct Real: Decodable {
            var threeDartAverage: Double
            var first9Average: Double?
            var checkoutPct: Double
        }
    }
    struct CareerStats: Decodable {
        var titles: Int
        var matches: Int
        var won: Int
        var earnings: Double
    }
    struct Ranking: Decodable { var position: Int; var amount: Double }
    struct HeadToHead: Decodable {
        var played: Int
        var won: Int
        var lost: Int
    }
    struct Recent: Decodable, Identifiable {
        var id: Int
        var date: String
        var tournament: String
        var round: String
        var opponent: String?
        var opponentId: Int?
        var won: Bool
        var score: String
        var average: Double?
        var mode: String?
    }

    var player: Player
    var attributes: Attributes?
    var career: CareerStats?
    var rankings: LenientDictionary<Ranking>?
    var headToHead: HeadToHead?
    var recent: [Recent]
    var photo: PhotoCredit?
}

struct CareerPlayersPage: Decodable {
    struct Row: Decodable, Identifiable {
        var id: Int
        var name: String
        var country: String?
        var isUser: Bool?
        var tourCard: Bool?
        var oom: Int?
        var average: Double?
        var checkoutPct: Double?
        var form: Int?
        var titles: Int?
        var age: Int?
        var photo: String?
    }
    var page: Int
    var pages: Int
    var total: Int
    var rows: [Row]
}

// MARK: Finance

struct CareerFinance: Decodable {
    struct PrizeMoney: Decodable { var ranking: Double; var nonRanking: Double }
    struct Sponsor: Decodable, Identifiable {
        var id: Int
        var name: String
        var tier: String?
        var monthlyAmount: Double
        var winBonus: Double
        var status: String
        var offeredOn: String?
        var startDate: String?
        var endDate: String?
    }
    struct Equipment: Decodable, Identifiable {
        var name: String
        var cost: Double
        var key: String
        var owned: Bool
        var id: String { key }
    }
    struct Transaction: Decodable, Identifiable, Hashable {
        var date: String
        var type: String
        var amount: Double
        var description: String
        var simulated: Bool
        var ranking: Bool
        var id: String { date + type + description + String(amount) }
    }

    var balance: Double
    var careerEarnings: Double
    var prizeMoney: PrizeMoney?
    var byType: LenientDictionary<Double>?
    var sponsors: [Sponsor]
    var equipment: [Equipment]
    var page: Int
    var pages: Int
    var transactions: [Transaction]
}

// MARK: Zprávy, výsledky, trofeje

struct CareerNewsItem: Decodable, Identifiable, Hashable {
    var id: Int
    var date: String
    var type: String
    var importance: Int?
    var aboutUser: Bool
    var title: String
    var body: String?
    /// Titulek a motiv hotového článku (píše ho AI na serveru). Nil = článek ještě nevznikl.
    var article: ArticleSummary?

    struct ArticleSummary: Decodable, Hashable {
        var kicker: String
        var headline: String
        var lede: String
        var scene: String
        var subject: String?
    }
}

/// Celý článek ke zprávě, napsaný AI z faktů ze hry.
struct CareerNewsArticle: Decodable, Hashable {
    struct Quote: Decodable, Hashable { var text: String; var by: String }
    var newsId: Int
    var kicker: String
    var headline: String
    var lede: String
    var paragraphs: [String]
    var quote: Quote?
    var caption: String?
    var scene: String
    var subject: String?

    var summary: CareerNewsItem.ArticleSummary {
        .init(kicker: kicker, headline: headline, lede: lede, scene: scene, subject: subject)
    }
}

struct CareerHistory: Decodable {
    struct Result: Decodable, Identifiable, Hashable {
        var tournamentId: Int
        var name: String
        var tier: String
        var date: String
        var resultKey: String?
        var result: String?
        var prize: Double
        var ranking: Bool
        var average: Double?
        var prizeSimulated: Bool?
        var id: Int { tournamentId }
    }
    struct Rival: Decodable, Identifiable {
        var player: CareerPlayerRef
        var played: Int
        var won: Int
        var id: Int { player.id }
    }
    var results: [Result]
    var rivals: [Rival]
}

struct CareerAchievement: Decodable, Identifiable, Hashable {
    var type: String
    var title: String
    var detail: String?
    var date: String
    var tournamentId: Int?
    /// Klíč úspěchu v kariéře (pro sdílení). Starší server ho neposílá.
    var key: String?
    var id: String { type + title + date }
}
