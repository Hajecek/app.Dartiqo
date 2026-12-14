import Foundation

/// Dartiqo Safety Shield (`/api/v1/safety`). Stejný Bearer token jako Social.
/// Appka se ptá jen na stav; o obsahu rozhoduje server (appka nikdy nevolá žádnou AI službu).
extension SocialAPI {
    private struct ModerationResponse: Decodable { var moderation: SafetyModeration? }
    private struct AppealResponse: Decodable {
        struct Appeal: Decodable { var appealId: String?; var status: SafetyAppealStatus? }
        var appeal: Appeal?
    }
    private struct ReportsResponse: Decodable { var reports: [SafetyReport]? }
    private struct BlocksResponse: Decodable { var users: [SocialAuthor]? }

    /// Čerstvý stav kontroly obsahu. U profilu (bio, jméno, fotka) je id `me`.
    /// nil = obsah je schválený (server moderaci u schváleného neposílá).
    func safetyStatus(_ ref: SafetyContentRef) async throws -> SafetyModeration? {
        try await request(ModerationResponse.self, "api/v1/safety/content/\(ref.type.rawValue)/\(ref.id)", method: "GET").moderation
    }

    /// Žádost o přezkum rozhodnutí o obsahu (`jobId`).
    func appeal(jobId: String, statement: String) async throws -> SafetyAppealStatus {
        try await request(AppealResponse.self, "api/v1/safety/appeals", body: ["jobId": jobId, "statement": statement]).appeal?.status ?? .pending
    }

    /// Žádost o přezkum omezení účtu.
    func appeal(restrictionId: String, statement: String) async throws -> SafetyAppealStatus {
        try await request(AppealResponse.self, "api/v1/safety/appeals", body: ["restrictionId": restrictionId, "statement": statement]).appeal?.status ?? .pending
    }

    func safetyStanding() async throws -> SafetyStanding {
        try await request(SafetyStanding.self, "api/v1/safety/me", method: "GET")
    }

    func safetyGuidelines() async throws -> SafetyGuidelines {
        try await request(SafetyGuidelines.self, "api/v1/safety/guidelines", method: "GET")
    }

    /// Nahlášení. Příspěvky a komentáře jdou přes Social (`/posts/{id}/report`), Stories a profily přes Safety.
    func report(_ target: SafetyReportTarget, reason: SafetyReportReason, note: String?) async throws {
        let clean = note?.trimmingCharacters(in: .whitespacesAndNewlines)
        switch target {
        case .post(let id):
            try await report(id, reason: reason, note: clean)
        case .comment(let postID, let commentID):
            try await report(postID, commentID: commentID, reason: reason, note: clean)
        case .story(let id):
            _ = try await request(OK.self, "api/v1/safety/reports", body: Self.reportBody("story", id, reason, clean))
        case .profile(let publicId):
            _ = try await request(OK.self, "api/v1/safety/reports", body: Self.reportBody("profile", publicId, reason, clean))
        case .message(let id):
            _ = try await request(OK.self, "api/v1/safety/reports", body: Self.reportBody("message", id, reason, clean))
        }
    }

    static func reportBody(_ type: String, _ id: String, _ reason: SafetyReportReason, _ note: String?) -> [String: Any] {
        var body: [String: Any] = ["targetType": type, "targetId": id, "reason": reason.rawValue]
        if let note, !note.isEmpty { body["note"] = note }
        return body
    }

    func myReports() async throws -> [SafetyReport] {
        try await request(ReportsResponse.self, "api/v1/safety/reports", method: "GET").reports ?? []
    }

    func setBlocked(_ publicId: String, _ blocked: Bool) async throws {
        _ = try await request(OK.self, "api/v1/safety/users/\(publicId)/\(blocked ? "block" : "unblock")", body: [:])
    }

    func blockedUsers() async throws -> [SocialAuthor] {
        try await request(BlocksResponse.self, "api/v1/safety/blocks", method: "GET").users ?? []
    }

    /// Skryje (nebo vrátí) příspěvek, Story nebo komentář jen pro mě.
    func setHidden(type: String, id: String, _ hidden: Bool) async throws {
        _ = try await request(OK.self, "api/v1/safety/\(hidden ? "hide" : "unhide")", body: ["targetType": type, "targetId": id])
    }
}
