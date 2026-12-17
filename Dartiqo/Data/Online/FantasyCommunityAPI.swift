import Foundation

/// Komunita DARTIQO FANTASY: ligy, přátelé, notifikace a sdílené karty.
/// Pořadí lig, viditelnost profilů i obsah sdílených karet určuje server; aplikace posílá jen záměr.
extension FantasyAPI {
    // MARK: Ligy

    func leagues() async throws -> FantasyLeagues {
        try await request(FantasyLeagues.self, "leagues", method: "GET")
    }

    func publicLeagues(query: String) async throws -> [FantasyLeagueSummary] {
        try await request(PublicLeagues.self, "leagues/public", method: "GET", query: ["q": query]).leagues
    }

    func league(_ id: Int) async throws -> FantasyLeagueDetail {
        try await request(LeagueResponse.self, "leagues/\(id)", method: "GET").league
    }

    func createLeague(_ form: FantasyLeagueForm) async throws -> FantasyLeagueDetail {
        try await request(LeagueResponse.self, "leagues", body: form.body).league
    }

    func joinLeague(code: String?, leagueID: Int?) async throws -> FantasyLeagueDetail {
        var body: [String: Any] = [:]
        if let code { body["code"] = code }
        if let leagueID { body["league_id"] = leagueID }
        return try await request(LeagueResponse.self, "leagues/join", body: body).league
    }

    func inviteFriend(league: Int, publicId: String) async throws {
        _ = try await request(FantasyOK.self, "leagues/\(league)/invite", body: ["user": publicId])
    }

    func respondInvite(_ id: Int, accept: Bool) async throws {
        _ = try await request(FantasyOK.self, "leagues/invites/\(id)/respond", body: ["accept": accept])
    }

    func leaveLeague(_ id: Int) async throws {
        _ = try await request(FantasyOK.self, "leagues/\(id)/leave")
    }

    func removeMember(league: Int, club: Int) async throws {
        _ = try await request(FantasyOK.self, "leagues/\(league)/members/\(club)/remove")
    }

    // MARK: Přátelé a soukromí

    func friends() async throws -> FantasyFriends {
        try await request(FantasyFriends.self, "friends", method: "GET")
    }

    func setPrivacy(_ visibility: String) async throws {
        _ = try await request(FantasyOK.self, "club/privacy", body: ["visibility": visibility])
    }

    // MARK: Notifikace

    func notifications() async throws -> FantasyNotifications {
        try await request(FantasyNotifications.self, "notifications", method: "GET")
    }

    func markNotificationsRead() async throws {
        _ = try await request(FantasyOK.self, "notifications/read")
    }

    func notificationPreferences() async throws -> [FantasyNotificationPreference] {
        try await request(Preferences.self, "notifications/preferences", method: "GET").preferences
    }

    func setNotificationPreference(_ type: String, enabled: Bool) async throws -> [FantasyNotificationPreference] {
        try await request(Preferences.self, "notifications/preferences", body: ["preferences": [type: enabled]]).preferences
    }

    // MARK: Sdílení

    /// Náhled karty, kterou server sestaví z dat klubu. Sdílí se až po potvrzení uživatelem.
    func sharePreview(_ ref: FantasyShareRef) async throws -> FantasyShareCard {
        try await request(ShareResponse.self, "share/preview", body: ref.body).card
    }

    private struct PublicLeagues: Decodable { var leagues: [FantasyLeagueSummary] }
    private struct LeagueResponse: Decodable { var league: FantasyLeagueDetail }
    private struct Preferences: Decodable { var preferences: [FantasyNotificationPreference] }
    private struct ShareResponse: Decodable { var card: FantasyShareCard }
}

struct FantasyOK: Decodable {}

// MARK: - Ligy

struct FantasyLeagueSummary: Decodable, Hashable, Identifiable {
    var id: Int
    var name: String
    var logo: String
    var visibility: String
    var type: String
    var members: Int
    var startGameweekSequence: Int
    var myRole: String?
    var myRank: Int?
    var myMovement: Int?
    var myPoints: Double?

    var isPublic: Bool { visibility == "PUBLIC" }
}

struct FantasyLeagueInvite: Decodable, Hashable, Identifiable {
    struct Inviter: Decodable, Hashable { var clubId: Int; var name: String }
    var id: Int
    var expiresAt: String?
    var league: FantasyLeagueSummary
    var inviter: Inviter
}

struct FantasyLeagues: Decodable {
    var leagues: [FantasyLeagueSummary]
    var invites: [FantasyLeagueInvite]
}

struct FantasyLeagueDetail: Decodable, Hashable, Identifiable {
    struct Standing: Decodable, Hashable, Identifiable {
        var rank: Int?
        var movement: Int?
        var points: Double
        var lastGameweekPoints: Double?
        var club: FantasyLeaderboard.Club
        var role: String
        var isMe: Bool
        var id: Int { club.id }
    }
    struct Round: Decodable, Hashable, Identifiable {
        struct Winner: Decodable, Hashable { var clubId: Int; var name: String; var points: Double }
        var gameweekId: Int
        var sequence: Int
        var name: String
        var final: Bool
        var winner: Winner
        var myPoints: Double?
        var entries: Int
        var id: Int { gameweekId }
    }
    var id: Int
    var name: String
    var logo: String
    var visibility: String
    var type: String
    var members: Int
    var startGameweekSequence: Int
    var description: String?
    var maxMembers: Int
    var myRole: String?
    var isMember: Bool
    var invited: Bool
    var inviteCode: String?
    var canManage: Bool
    var canRemove: Bool
    var standings: [Standing]
    var history: [Round]
    /// Head-to-Head liga: tabulka 3/1/0 a zápasy (u bodové ligy nil).
    var headToHead: FantasyHeadToHead?

    var isPublic: Bool { visibility == "PUBLIC" }
    var isHeadToHead: Bool { type == "HEAD_TO_HEAD" }
}

struct FantasyLeagueForm {
    var name = ""
    var description = ""
    var logo = "bullseye"
    var isPublic = false
    /// Head-to-Head: každé kolo proti jednomu soupeři z ligy (výhra 3, remíza 1).
    var headToHead = false

    var body: [String: Any] {
        ["name": name.trimmingCharacters(in: .whitespacesAndNewlines), "description": description.trimmingCharacters(in: .whitespacesAndNewlines),
         "logo": logo, "visibility": isPublic ? "PUBLIC" : "PRIVATE", "type": headToHead ? "HEAD_TO_HEAD" : "CLASSIC"]
    }

    var isValid: Bool { (3...40).contains(name.trimmingCharacters(in: .whitespacesAndNewlines).count) }
}

// MARK: - Přátelé

/// Uživatel Dartiqo z adresáře (stejný tvar jako ve zbytku aplikace).
struct FantasyUserRef: Decodable, Hashable {
    var publicId: String
    var username: String?
    var first: String?
    var last: String?
    var photo: String?

    var displayName: String {
        let full = [first, last].compactMap { $0 }.joined(separator: " ").trimmingCharacters(in: .whitespaces)
        return full.isEmpty ? (username ?? "Hráč") : full
    }
}

struct FantasyFriends: Decodable {
    struct Entry: Decodable, Hashable, Identifiable {
        var user: FantasyUserRef?
        var isMe: Bool
        var club: FantasyShareCard.Club
        var points: Double
        var globalRank: Int?
        var gameweeksPlayed: Int
        var lastGameweekPoints: Double?
        var rank: Int
        var id: Int { club.id }
    }
    struct WithoutClub: Decodable, Hashable, Identifiable {
        var user: FantasyUserRef
        var id: String { user.publicId }
    }
    var entries: [Entry]
    var withoutClub: [WithoutClub]
}

// MARK: - Notifikace

struct FantasyNotification: Decodable, Hashable, Identifiable {
    var id: Int
    var type: String
    var title: String
    var body: String
    var read: Bool
    var createdAt: String
}

struct FantasyNotifications: Decodable {
    var notifications: [FantasyNotification]
    var unread: Int
    var hasMore: Bool
}

struct FantasyNotificationPreference: Decodable, Hashable, Identifiable {
    var type: String
    var label: String
    var group: String
    var enabled: Bool
    var id: String { type }
}

// MARK: - Sdílené karty

/// Odkaz na sdílenou kartu: druh a id. Obsah doplní server z dat autora.
struct FantasyShareRef: Hashable, Identifiable {
    enum Kind: String { case lineup = "LINEUP", result = "GAMEWEEK_RESULT", league = "LEAGUE", trophy = "TROPHY" }
    var kind: Kind
    var gameweekID: Int?
    var leagueID: Int?
    var trophyID: Int?
    var includeCode = false

    var id: String { "\(kind.rawValue)-\(gameweekID ?? 0)-\(leagueID ?? 0)-\(trophyID ?? 0)" }

    var body: [String: Any] {
        var b: [String: Any] = ["kind": kind.rawValue, "include_code": includeCode]
        if let gameweekID { b["gameweek_id"] = gameweekID }
        if let leagueID { b["league_id"] = leagueID }
        if let trophyID { b["trophy_id"] = trophyID }
        return b
    }
}

/// Snímek fantasy karty (z `/share/preview` i z příspěvku Social druhu `fantasy`).
nonisolated struct FantasyShareCard: Codable, Equatable, Hashable, Sendable {
    struct Club: Codable, Equatable, Hashable, Sendable {
        var id: Int
        var name: String
        var emblem: String
        var primaryColor: String
        var secondaryColor: String?
        var managerLevel: Int?
        /// Vlastní logo klubu (schválené); bez něj emblém.
        var logo: String?
    }
    struct Gameweek: Codable, Equatable, Hashable, Sendable {
        var id: Int
        var sequence: Int
        var name: String
        var status: String
    }
    struct Player: Codable, Equatable, Hashable, Sendable {
        var name: String
        var country: String?
        var category: String
        var role: String?
        var captain: Bool
        var viceCaptain: Bool?
        var points: Double?
    }
    struct Best: Codable, Equatable, Hashable, Sendable {
        var name: String
        var category: String
        var points: Double?
        var captain: Bool?
    }
    struct League: Codable, Equatable, Hashable, Sendable {
        var id: Int
        var name: String
        var logo: String
        var visibility: String
        var members: Int
    }
    struct Top: Codable, Equatable, Hashable, Sendable {
        var rank: Int
        var points: Double
        var club: Club
    }
    struct Trophy: Codable, Equatable, Hashable, Sendable {
        var id: Int
        var code: String
        var title: String
        var awardedAt: String
    }
    struct Money: Codable, Equatable, Hashable, Sendable {
        var amount: Int
        var display: String
    }

    var kind: String
    var club: Club
    var gameweek: Gameweek?
    var locked: Bool?
    var players: [Player]?
    var totalPoints: Double?
    var final: Bool?
    var points: Double?
    var rank: Int?
    var participants: Int?
    var reward: Money?
    var bestPlayer: Best?
    var league: League?
    var myRank: Int?
    var top: [Top]?
    var inviteCode: String?
    var trophy: Trophy?

    var headline: String {
        switch kind {
        case "LINEUP": gameweek.map { "Sestava · \($0.name)" } ?? "Moje sestava"
        case "GAMEWEEK_RESULT": gameweek.map { "Výsledek · \($0.name)" } ?? "Výsledek kola"
        case "LEAGUE": league.map { "Liga · \($0.name)" } ?? "Fantasy liga"
        case "TROPHY": trophy?.title ?? "Trofej"
        default: "Fantasy"
        }
    }
}
