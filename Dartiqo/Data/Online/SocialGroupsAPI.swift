import Foundation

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

/// Stránka skupiny (`hub` u skupinové konverzace).
struct SocialGroupHub: Decodable, Equatable {
    var group: SocialGroupInfo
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

    /// Stránka skupiny (skupina a členové).
    func groupHub(_ id: String) async throws -> SocialGroupHub {
        try await request(SocialGroupHub.self, "api/v1/social/messages/\(id)/hub", method: "GET")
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
