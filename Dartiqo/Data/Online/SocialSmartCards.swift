import Foundation

// MARK: - Smart Message Cards (stejné tvary jako app/Social/Messages/Cards na serveru)

/// Pravidla online X01 výzvy (stejná validace jako online lobby na serveru).
struct SocialBattleRules: Codable, Equatable, Hashable {
    var startingScore: Int = 501
    var outRule: String = "double"
    var legsToWin: Int = 3
    var setsToWin: Int = 1
    var format: String = "firstTo"

    /// Slovník pro tělo požadavku.
    var json: [String: Any] {
        ["startingScore": startingScore, "outRule": outRule, "legsToWin": legsToWin, "setsToWin": setsToWin, "format": format]
    }

    /// „501 · First to 3 legy“ – stejný text jako u pozvánky.
    var summary: String {
        SocialMessageInvite(inviteId: 0, matchId: "", status: .pending, startingScore: startingScore, outRule: outRule,
                            legsToWin: legsToWin, setsToWin: setsToWin, format: format).summary
    }
}

/// Odesílaná výzva (před odpovědí serveru).
struct SocialBattleDraft: Equatable {
    var rules: SocialBattleRules
    var scheduledAt: Date? = nil
    var rematchOf: String? = nil
}

/// Řádek statistik hráče v jednom zápase (výsledek Dart Battle).
struct SocialBattleLine: Decodable, Equatable {
    var legs: Int
    var sets: Int?
    var average: Double?
    var first9Average: Double?
    var scores180: Int?
    var bestCheckout: Int?
    var checkoutPercent: Double?
    var bestLegDarts: Int?
}

/// Výzva Dart Battle. Stav je živý ze serveru; povolené akce posílá server pro konkrétního hráče.
struct SocialBattle: Decodable, Equatable, Identifiable {
    enum Status: String, Decodable {
        case pending, accepted, declined, cancelled, scheduled
        case inProgress = "in_progress"
        case completed, expired

        init(from decoder: Decoder) throws {
            self = Status(rawValue: try decoder.singleValueContainer().decode(String.self)) ?? .expired
        }
    }

    enum Action: String, Decodable {
        case accept, decline, cancel, start, join, open, rematch, unknown

        init(from decoder: Decoder) throws {
            self = Action(rawValue: try decoder.singleValueContainer().decode(String.self)) ?? .unknown
        }
    }

    enum Role: String, Decodable { case challenger, opponent, viewer }

    struct Result: Decodable, Equatable {
        /// `challenger` | `opponent`
        var winner: String?
        var forfeit: Bool
        var challenger: SocialBattleLine?
        var opponent: SocialBattleLine?
        var finishedAt: String?
    }

    var battleId: String
    var status: Status
    var role: Role
    var challenger: SocialAuthor
    var opponent: SocialAuthor
    var rules: SocialBattleRules
    var title: String
    var scheduledAt: String?
    var expiresAt: String?
    var matchId: String?
    var result: Result?
    var actions: [Action]
    var updatedAt: String?

    var id: String { battleId }

    /// Já a soupeř z mého pohledu.
    var me: SocialAuthor { role == .opponent ? opponent : challenger }
    var them: SocialAuthor { role == .opponent ? challenger : opponent }
    var iWon: Bool? {
        guard let winner = result?.winner else { return nil }
        return winner == (role == .opponent ? "opponent" : "challenger")
    }

    struct Box: Decodable { var battle: SocialBattle }
}

/// Doporučené zavření (`@dartiqo checkout 121`). Počítá server deterministicky.
struct SocialCheckout: Decodable, Equatable {
    struct Dart: Decodable, Equatable, Hashable {
        var label: String
        var score: Int
        var segment: Int
        var multiplier: Int
    }

    struct Route: Decodable, Equatable {
        var darts: [Dart]
        var steps: [String]
    }

    struct Setup: Decodable, Equatable {
        var dart: Dart?
        var leave: Int
    }

    var score: Int
    var routes: [Route]
    var setup: Setup?
    /// Deterministické rady ke každé cestě (stejné pořadí jako `routes`); starší server je neposílá.
    var tips: [[String]]? = nil
    /// Server umí nadstandardní AI vysvětlení (zapnuté a s klíčem).
    var aiExplain: Bool? = nil

    struct Box: Decodable { var checkout: SocialCheckout }
}

/// Období sdílených statistik.
enum SocialStatsPeriod: String, CaseIterable, Identifiable, Decodable {
    case week = "7d", month = "30d", all
    var id: String { rawValue }
    var title: String {
        switch self {
        case .week: "7 dní"
        case .month: "30 dní"
        case .all: "Celkově"
        }
    }
}

/// Souhrnné statistiky (karta statistik i Head to Head).
struct SocialStatsSummary: Decodable, Equatable {
    var matches: Int
    var wins: Int
    var losses: Int
    var winRate: Double?
    var average: Double?
    var first9Average: Double?
    var scores180: Int
    var bestCheckout: Int?
    var checkoutPercent: Double?
    var bestLegDarts: Int?
}

/// Karta sdílených statistik (`player_statistics`).
struct SocialStatsShare: Decodable, Equatable {
    var player: SocialAuthor
    var period: SocialStatsPeriod
    var stats: SocialStatsSummary
    var generatedAt: String?

    struct Box: Decodable { var statistics: SocialStatsShare }
}

/// Událost konverzace od serveru (`system_event`).
struct SocialChatEvent: Decodable, Equatable {
    var type: String
    var text: String
    var icon: String?
    /// Kdo událost způsobil (starší události ho nemají).
    var actor: SocialAuthor? = nil

    struct Box: Decodable { var event: SocialChatEvent }
}

/// Head to Head dvou hráčů z dohraných online zápasů (z mého pohledu).
struct SocialHeadToHead: Decodable, Equatable {
    struct Streak: Decodable, Equatable {
        /// `me` | `them` | nil
        var holder: String?
        var length: Int
    }

    struct Point: Decodable, Equatable, Identifiable {
        var at: String
        var me: Double?
        var them: Double?
        var id: String { at }
    }

    struct Side: Decodable, Equatable {
        var legs: Int
        var sets: Int?
        var average: Double?
        var scores180: Int
        var bestCheckout: Int?
    }

    struct Match: Decodable, Equatable, Identifiable {
        var matchId: String
        var finishedAt: String
        var title: String
        var ranked: Bool
        /// `me` | `them`
        var winner: String
        var forfeit: Bool
        var me: Side
        var them: Side
        var id: String { matchId }
    }

    var total: Int
    var me: SocialStatsSummary
    var them: SocialStatsSummary
    var streak: Streak
    var longestStreak: Streak
    var trend: [Point]
    var history: [Match]
    var nextOffset: Int?
}

/// Conversation Hub: šipkařské centrum konverzace.
struct SocialConversationHub: Decodable, Equatable {
    var me: SocialAuthor
    var other: SocialAuthor
    var friends: Bool
    var headToHead: SocialHeadToHead
    var activeBattles: [SocialBattle]
    var scheduledBattles: [SocialBattle]
    var recentBattles: [SocialBattle]
    /// Rozehrané a poslední dohrané Daily Duely.
    var activeDuels: [SocialDuel] = []
    var recentDuels: [SocialDuel] = []
    /// Společná série; `nil` u staršího serveru.
    var streak: SocialStreakDetails? = nil
    var streakNotifications: Bool = true
}

extension SocialAPI {
    struct BattleActionResult: Decodable {
        var battle: SocialBattle
        var message: SocialMessage?
        var match: OnlineMatch?
    }

    private struct HubResult: Decodable {
        var me: SocialAuthor
        var other: SocialAuthor
        var friends: Bool
        var headToHead: SocialHeadToHead
        var activeBattles: [SocialBattle]
        var scheduledBattles: [SocialBattle]
        var recentBattles: [SocialBattle]
        var activeDuels: [SocialDuel]?
        var recentDuels: [SocialDuel]?
        var streak: SocialStreakDetails?
        var streakNotifications: Bool?
    }

    private struct HeadToHeadResult: Decodable { var headToHead: SocialHeadToHead }

    /// Akce na výzvě: přijmout, odmítnout, zrušit, spustit zápas (založí lobby), vstoupit do lobby.
    func battle(_ id: String, action: SocialBattle.Action) async throws -> BattleActionResult {
        try await request(BattleActionResult.self, "api/v1/social/battles/\(id)/\(action.rawValue)", body: [:])
    }

    /// Odveta: nová výzva se stejnými pravidly jako zpráva do konverzace.
    func rematch(_ id: String, clientId: String) async throws -> SendResult {
        try await request(SendResult.self, "api/v1/social/battles/\(id)/rematch", body: ["client_id": clientId])
    }

    func conversationHub(_ id: String) async throws -> SocialConversationHub {
        let r = try await request(HubResult.self, "api/v1/social/messages/\(id)/hub", method: "GET")
        return SocialConversationHub(me: r.me, other: r.other, friends: r.friends, headToHead: r.headToHead,
                                     activeBattles: r.activeBattles, scheduledBattles: r.scheduledBattles, recentBattles: r.recentBattles,
                                     activeDuels: r.activeDuels ?? [], recentDuels: r.recentDuels ?? [], streak: r.streak,
                                     streakNotifications: r.streakNotifications ?? true)
    }

    /// Další stránka historie Head to Head.
    func headToHead(_ id: String, offset: Int) async throws -> SocialHeadToHead {
        try await request(HeadToHeadResult.self, "api/v1/social/messages/\(id)/h2h", method: "GET",
                          query: [URLQueryItem(name: "offset", value: String(offset))]).headToHead
    }
}
