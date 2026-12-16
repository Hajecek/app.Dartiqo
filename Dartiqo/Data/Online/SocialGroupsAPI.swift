import Foundation

/// Funkce sociální části, které jsou zatím vypnuté.
enum SocialFeatures {
    /// Group League ve skupinách: zatím vypnutá (server ji vypíná přes SOCIAL_GROUP_LEAGUE). Až se vrátí,
    /// stačí přepnout na `true`: karty, League Hub i akce v kódu zůstaly.
    static let groupLeague = false

    /// Zpráva patří k lize (karta ligy, výsledek, událost ligy): s vypnutou ligou se v chatu neukáže.
    static func hidesLeague(_ message: SocialMessage) -> Bool {
        guard !groupLeague else { return false }
        switch message.attachment {
        case .league?, .leagueResult?: return true
        case .event(let event)?: return event.type.hasPrefix("league_")
        default: return false
        }
    }
}

// MARK: - Skupinové konverzace (stejné tvary jako GroupService na serveru)

/// Skupina: název, členové s rolí, moje role.
struct SocialGroupInfo: Decodable, Equatable, Hashable {
    struct Member: Decodable, Equatable, Hashable, Identifiable {
        enum Role: String, Decodable {
            case owner, admin, member

            init(from decoder: Decoder) throws {
                self = Role(rawValue: try decoder.singleValueContainer().decode(String.self)) ?? .member
            }

            var title: String {
                switch self {
                case .owner: "Zakladatel"
                case .admin: "Správce"
                case .member: "Člen"
                }
            }
        }

        var player: SocialAuthor
        var role: Role
        var me: Bool
        var id: String { player.publicId }
    }

    var title: String
    /// Fotka skupiny (adresa API, jen pro členy; mění se s každou novou fotkou). `nil` = bez fotky.
    var avatar: String? = nil
    var members: [Member]
    var memberCount: Int
    /// Moje role (`nil` = už nejsem člen).
    var role: Member.Role?
    var maxMembers: Int

    var isAdmin: Bool { role == .owner || role == .admin }
    var others: [SocialAuthor] { members.filter { !$0.me }.map(\.player) }
}

/// Kam zprávu poslat: hráči (konverzace 1:1 vznikne sama) nebo do skupiny.
enum SocialSendTarget: Equatable {
    case player(String)
    case group(String)

    var path: String {
        switch self {
        case .player(let publicId): "api/v1/social/messages/to/\(publicId)"
        case .group(let id): "api/v1/social/groups/\(id)/messages"
        }
    }
}

// MARK: - Group League

/// Hráč v tabulce ligy se statistikami z dohraných zápasů (počítá server).
struct SocialLeagueRow: Decodable, Equatable, Identifiable {
    var player: SocialAuthor?
    var position: Int
    var played: Int
    var won: Int
    var lost: Int
    var legsFor: Int
    var legsAgainst: Int
    var legDiff: Int
    var points: Int
    /// Posledních 5 zápasů (`W` / `L`), nejstarší první.
    var form: [String]
    var average: Double?
    var scores180: Int
    var bestCheckout: Int?
    var bestLegDarts: Int?
    /// Můj řádek (posílá jen detail ligy).
    var me: Bool? = nil
    var id: String { player?.publicId ?? "pos-\(position)" }
}

/// Nejlepší hráč ligy v jedné statistice.
struct SocialLeagueLeader: Decodable, Equatable, Identifiable {
    var key: String
    var title: String
    var player: SocialAuthor?
    var value: String
    var id: String { key }
}

/// Ligový zápas (rozpis i výsledek).
struct SocialLeagueFixture: Decodable, Equatable, Identifiable {
    enum Status: String, Decodable {
        case pending, inProgress = "in_progress", completed, void

        init(from decoder: Decoder) throws {
            self = Status(rawValue: try decoder.singleValueContainer().decode(String.self)) ?? .void
        }
    }

    enum Action: String, Decodable {
        case play, schedule, `continue`, join
    }

    var matchId: String
    var leagueId: String
    var round: Int
    var home: SocialAuthor?
    var away: SocialAuthor?
    var status: Status
    var mine: Bool
    var dueAt: String
    var scheduledAt: String?
    /// `home` | `away`
    var winner: String?
    var homeLine: SocialBattleLine?
    var awayLine: SocialBattleLine?
    var forfeit: Bool
    var completedAt: String?
    var actions: [Action]
    var id: String { matchId }

    private enum CodingKeys: String, CodingKey {
        case matchId, leagueId, round, home, away, status, mine, dueAt, scheduledAt, winner, homeLine, awayLine, forfeit, completedAt, actions
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        matchId = try c.decode(String.self, forKey: .matchId)
        leagueId = try c.decode(String.self, forKey: .leagueId)
        round = try c.decode(Int.self, forKey: .round)
        home = try c.decodeIfPresent(SocialAuthor.self, forKey: .home)
        away = try c.decodeIfPresent(SocialAuthor.self, forKey: .away)
        status = try c.decode(Status.self, forKey: .status)
        mine = try c.decode(Bool.self, forKey: .mine)
        dueAt = try c.decode(String.self, forKey: .dueAt)
        scheduledAt = try c.decodeIfPresent(String.self, forKey: .scheduledAt)
        winner = try c.decodeIfPresent(String.self, forKey: .winner)
        homeLine = try? c.decodeIfPresent(SocialBattleLine.self, forKey: .homeLine)
        awayLine = try? c.decodeIfPresent(SocialBattleLine.self, forKey: .awayLine)
        forfeit = try c.decodeIfPresent(Bool.self, forKey: .forfeit) ?? false
        completedAt = try c.decodeIfPresent(String.self, forKey: .completedAt)
        // Neznámá akce (novější server) se vynechá.
        let raw = (try? c.decodeIfPresent([String].self, forKey: .actions)) ?? []
        actions = raw.compactMap(Action.init(rawValue:))
    }

    /// Legy domácího a hosta („2:1“), u nedohraného `nil`.
    var score: String? {
        guard status == .completed, let homeLine, let awayLine else { return nil }
        return "\(homeLine.legs):\(awayLine.legs)"
    }
}

/// Kolo ligy s termínem.
struct SocialLeagueRound: Decodable, Equatable, Identifiable {
    var round: Int
    var dueAt: String
    var matches: [SocialLeagueFixture]
    var id: Int { round }
}

/// Liga skupiny. Karta v chatu nese jen souhrn; detail (`table`, `schedule`…) přichází z `league(_:)`.
struct SocialLeague: Decodable, Equatable, Identifiable {
    enum Status: String, Decodable {
        case setup, running, completed, cancelled

        init(from decoder: Decoder) throws {
            self = Status(rawValue: try decoder.singleValueContainer().decode(String.self)) ?? .cancelled
        }

        var title: String {
            switch self {
            case .setup: "Přihlášky"
            case .running: "Běží"
            case .completed: "Dohráno"
            case .cancelled: "Zrušeno"
            }
        }
    }

    enum Action: String, Decodable {
        case join, decline, start, cancel, newSeason

        var path: String { self == .newSeason ? "new-season" : rawValue }
    }

    struct Progress: Decodable, Equatable {
        var played: Int
        var total: Int
    }

    struct Leader: Decodable, Equatable {
        var player: SocialAuthor?
        var points: Int
    }

    var leagueId: String
    var title: String
    var season: Int
    var status: Status
    var rules: SocialBattleRules
    var rulesTitle: String
    var rounds: Int
    var pointsWin: Int
    var pointsLoss: Int
    var roundDays: Int
    var creator: SocialAuthor?
    var players: [SocialAuthor]
    var invitedCount: Int
    /// Pozvaní, kteří ještě neodpověděli (jen v přihláškách).
    var waiting: [SocialAuthor] = []
    var declinedCount = 0
    /// Kolik přihlášených hráčů je potřeba na start (server).
    var minPlayers = 2
    /// Ligu jsem založil já.
    var isCreator = false
    /// `invited` | `joined` | `declined` | nil (nejsem v lize)
    var myStatus: String?
    var progress: Progress?
    var leader: Leader?
    var winner: SocialAuthor?
    var startedAt: String?
    var endsAt: String?
    var actions: [Action]
    var updatedAt: String?
    // Jen detail ligy:
    var table: [SocialLeagueRow] = []
    var leaders: [SocialLeagueLeader] = []
    var schedule: [SocialLeagueRound] = []
    var myMatches: [SocialLeagueFixture] = []
    var results: [SocialLeagueFixture] = []
    var id: String { leagueId }

    private enum CodingKeys: String, CodingKey {
        case leagueId, title, season, status, rules, rulesTitle, rounds, pointsWin, pointsLoss, roundDays, creator, players, invitedCount
        case waiting, declinedCount, minPlayers, isCreator, myStatus, progress, leader, winner, startedAt, endsAt, actions, updatedAt, table, leaders, schedule, myMatches, results
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        leagueId = try c.decode(String.self, forKey: .leagueId)
        title = try c.decode(String.self, forKey: .title)
        season = try c.decode(Int.self, forKey: .season)
        status = try c.decode(Status.self, forKey: .status)
        rules = try c.decode(SocialBattleRules.self, forKey: .rules)
        rulesTitle = try c.decode(String.self, forKey: .rulesTitle)
        rounds = try c.decode(Int.self, forKey: .rounds)
        pointsWin = try c.decode(Int.self, forKey: .pointsWin)
        pointsLoss = try c.decode(Int.self, forKey: .pointsLoss)
        roundDays = try c.decode(Int.self, forKey: .roundDays)
        creator = try c.decodeIfPresent(SocialAuthor.self, forKey: .creator)
        players = try c.decodeIfPresent([SocialAuthor].self, forKey: .players) ?? []
        invitedCount = try c.decodeIfPresent(Int.self, forKey: .invitedCount) ?? 0
        waiting = (try? c.decodeIfPresent([SocialAuthor].self, forKey: .waiting)) ?? []
        declinedCount = try c.decodeIfPresent(Int.self, forKey: .declinedCount) ?? 0
        minPlayers = try c.decodeIfPresent(Int.self, forKey: .minPlayers) ?? 2
        isCreator = try c.decodeIfPresent(Bool.self, forKey: .isCreator) ?? false
        myStatus = try c.decodeIfPresent(String.self, forKey: .myStatus)
        progress = try c.decodeIfPresent(Progress.self, forKey: .progress)
        leader = try c.decodeIfPresent(Leader.self, forKey: .leader)
        winner = try c.decodeIfPresent(SocialAuthor.self, forKey: .winner)
        startedAt = try c.decodeIfPresent(String.self, forKey: .startedAt)
        endsAt = try c.decodeIfPresent(String.self, forKey: .endsAt)
        let raw = (try? c.decodeIfPresent([String].self, forKey: .actions)) ?? []
        actions = raw.compactMap(Action.init(rawValue:))
        updatedAt = try c.decodeIfPresent(String.self, forKey: .updatedAt)
        table = (try? c.decodeIfPresent([SocialLeagueRow].self, forKey: .table)) ?? []
        leaders = (try? c.decodeIfPresent([SocialLeagueLeader].self, forKey: .leaders)) ?? []
        schedule = (try? c.decodeIfPresent([SocialLeagueRound].self, forKey: .schedule)) ?? []
        myMatches = (try? c.decodeIfPresent([SocialLeagueFixture].self, forKey: .myMatches)) ?? []
        results = (try? c.decodeIfPresent([SocialLeagueFixture].self, forKey: .results)) ?? []
    }

    struct Box: Decodable { var league: SocialLeague }
}

/// Výsledek ligového zápasu (`match`) nebo vyhodnocení ligy (`final`) v chatu.
struct SocialLeagueResult: Decodable, Equatable {
    var final: Bool
    var leagueId: String
    var title: String
    var season: Int
    var match: SocialLeagueFixture?
    var table: [SocialLeagueRow]
    var leaders: [SocialLeagueLeader]
    var winner: SocialAuthor?

    struct Box: Decodable { var leagueResult: SocialLeagueResult }
}

/// Minulá sezóna v League Hubu.
struct SocialLeagueSeason: Decodable, Equatable, Identifiable {
    var leagueId: String
    var title: String
    var season: Int
    var status: SocialLeague.Status
    var winner: SocialAuthor?
    var completedAt: String?
    var id: String { leagueId }
}

/// League Hub skupiny (`hub` u skupinové konverzace).
struct SocialGroupHub: Decodable, Equatable {
    var group: SocialGroupInfo
    var league: SocialLeague?
    var seasons: [SocialLeagueSeason]
    var canCreateLeague: Bool
    /// Server má ligy zapnuté (starší server pole neposílá = zapnuto).
    var leaguesEnabled: Bool? = nil
}

/// Nastavení nové ligy.
struct SocialLeagueDraft: Equatable {
    var title = "Liga"
    var rules = SocialBattleRules(startingScore: 501, outRule: "double", legsToWin: 2, setsToWin: 1, format: "firstTo")
    /// 1 = každý s každým jednou, 2 = dvakrát (doma a venku).
    var rounds = 1
    var pointsWin = 2
    var pointsLoss = 0
    var roundDays = 7
}

// MARK: - Watch Together

/// Jedna strana sdíleného zápasu.
struct SocialWatchSide: Decodable, Equatable {
    var name: String
    var player: SocialAuthor?
    var photo: String?
    var score: Int?
    var legs: Int
    var sets: Int
    var average: Double?
    var darts: Int?

    var author: SocialAuthor {
        player ?? SocialAuthor(publicId: "", username: name, first: name, last: "", photo: photo)
    }
}

/// Zápas od poskytovatele (stejný tvar pro všechny zdroje).
struct SocialWatchMatch: Decodable, Equatable, Identifiable {
    struct Stat: Decodable, Equatable, Identifiable {
        var label: String
        var home: Double?
        var away: Double?
        var id: String { label }
    }

    struct Format: Decodable, Equatable {
        var legsToWin: Int
        var setsToWin: Int
    }

    var source: String
    var ref: String
    var title: String
    var tournament: String
    /// `scheduled` | `live` | `finished` | `unavailable`
    var status: String
    var startsAt: String?
    var home: SocialWatchSide
    var away: SocialWatchSide
    var winner: String?
    var format: Format?
    var stats: [Stat]
    var detailUrl: String?
    var realtime: Bool
    var updatedAt: String?
    var id: String { "\(source):\(ref)" }
}

/// Karta Watch Together: zápas, tipy, můj tip.
struct SocialWatch: Decodable, Equatable {
    struct Votes: Decodable, Equatable {
        var home: Int
        var away: Int
        var total: Int
    }

    struct Voter: Decodable, Equatable, Identifiable {
        var player: SocialAuthor
        var pick: String
        var id: String { player.publicId }
    }

    var watchId: String
    var source: String
    var sharedBy: SocialAuthor?
    var title: String
    var homeName: String
    var awayName: String
    var status: String
    var winner: String?
    var match: SocialWatchMatch?
    var votes: Votes
    var myVote: String?
    var myVoteCorrect: Bool?
    var voters: [Voter]
    var canVote: Bool
    var refreshSeconds: Int?

    struct Box: Decodable { var watch: SocialWatch }
}

/// Zdroj zápasů pro sdílení.
struct SocialWatchSource: Decodable, Equatable, Identifiable {
    var source: String
    var label: String
    var available: Bool
    var matches: [SocialWatchMatch]
    var message: String?
    var id: String { source }
}

/// Vysvětlení checkoutu (`rules` = deterministické rady, `ai` = volitelný model na serveru).
struct SocialCheckoutExplanation: Decodable, Equatable {
    var score: Int
    var route: [String]
    var source: String
    var text: String
    var tips: [String]
}

// MARK: - API

extension SocialAPI {
    private struct ConversationResult: Decodable { var conversation: SocialConversation }
    private struct LeagueResult: Decodable { var league: SocialLeague }
    private struct MatchResult: Decodable { var match: OnlineMatch }
    private struct WatchResult: Decodable { var watch: SocialWatch }
    private struct SourcesResult: Decodable { var sources: [SocialWatchSource] }
    private struct ExplainResult: Decodable { var explanation: SocialCheckoutExplanation }

    /// Založí skupinu s přáteli (idempotentně podle `clientKey`).
    func createGroup(title: String, members: [String], clientKey: String) async throws -> SocialConversation {
        try await request(ConversationResult.self, "api/v1/social/groups",
                          body: ["title": title, "members": members, "client_key": clientKey]).conversation
    }

    func addGroupMembers(_ id: String, members: [String]) async throws -> SocialConversation {
        try await request(ConversationResult.self, "api/v1/social/groups/\(id)/members", body: ["members": members]).conversation
    }

    func removeGroupMember(_ id: String, publicId: String) async throws -> SocialConversation {
        try await request(ConversationResult.self, "api/v1/social/groups/\(id)/members/\(publicId)/remove", body: [:]).conversation
    }

    func setGroupRole(_ id: String, publicId: String, admin: Bool) async throws -> SocialConversation {
        try await request(ConversationResult.self, "api/v1/social/groups/\(id)/members/\(publicId)/role",
                          body: ["role": admin ? "admin" : "member"]).conversation
    }

    func renameGroup(_ id: String, title: String) async throws -> SocialConversation {
        try await request(ConversationResult.self, "api/v1/social/groups/\(id)/rename", body: ["title": title]).conversation
    }

    /// Nová fotka skupiny (JPEG); server ji ořízne na čtverec.
    func setGroupAvatar(_ id: String, photo: Data) async throws -> SocialConversation {
        try await multipart(ConversationResult.self, "api/v1/social/groups/\(id)/avatar", fields: [],
                            files: [MultipartFile(name: "photo", filename: "group.jpg", mime: "image/jpeg", source: .data(photo))]).conversation
    }

    func removeGroupAvatar(_ id: String) async throws -> SocialConversation {
        try await request(ConversationResult.self, "api/v1/social/groups/\(id)/avatar/remove", body: [:]).conversation
    }

    func leaveGroup(_ id: String) async throws {
        _ = try await request(OK.self, "api/v1/social/groups/\(id)/leave", body: [:])
    }

    /// League Hub skupiny.
    func groupHub(_ id: String) async throws -> SocialGroupHub {
        try await request(SocialGroupHub.self, "api/v1/social/messages/\(id)/hub", method: "GET")
    }

    func createLeague(group id: String, draft: SocialLeagueDraft, clientKey: String) async throws -> SocialLeague {
        try await request(LeagueResult.self, "api/v1/social/groups/\(id)/leagues", body: [
            "title": draft.title, "rules": draft.rules.json, "rounds": draft.rounds,
            "pointsWin": draft.pointsWin, "pointsLoss": draft.pointsLoss, "roundDays": draft.roundDays,
            "client_key": clientKey,
        ]).league
    }

    func league(_ id: String) async throws -> SocialLeague {
        try await request(LeagueResult.self, "api/v1/social/leagues/\(id)", method: "GET").league
    }

    func leagueAction(_ id: String, _ action: SocialLeague.Action, clientKey: String? = nil) async throws -> SocialLeague {
        var body: [String: Any] = [:]
        if let clientKey { body["client_key"] = clientKey }
        return try await request(LeagueResult.self, "api/v1/social/leagues/\(id)/\(action.path)", body: body).league
    }

    /// Spustí ligový zápas (založí online lobby s pravidly ligy) nebo do něj vstoupí.
    func leagueMatch(_ id: String, join: Bool) async throws -> OnlineMatch {
        try await request(MatchResult.self, "api/v1/social/league-matches/\(id)/\(join ? "join" : "play")", body: [:]).match
    }

    /// Domluvený termín ligového zápasu (`nil` = zrušit).
    func scheduleLeagueMatch(_ id: String, at date: Date?) async throws {
        _ = try await request(OK.self, "api/v1/social/league-matches/\(id)/schedule",
                              body: ["at": date.map { ISO8601DateFormatter().string(from: $0) } ?? ""])
    }

    func watchSources() async throws -> [SocialWatchSource] {
        try await request(SourcesResult.self, "api/v1/social/watch/sources", method: "GET").sources
    }

    func watch(_ id: String) async throws -> SocialWatch {
        try await request(WatchResult.self, "api/v1/social/watch/\(id)", method: "GET").watch
    }

    func voteWatch(_ id: String, pick: String) async throws -> SocialWatch {
        try await request(WatchResult.self, "api/v1/social/watch/\(id)/vote", body: ["pick": pick]).watch
    }

    func explainCheckout(score: Int, route: Int) async throws -> SocialCheckoutExplanation {
        try await request(ExplainResult.self, "api/v1/social/checkout/explain",
                          body: ["score": String(score), "route": String(route)]).explanation
    }
}
