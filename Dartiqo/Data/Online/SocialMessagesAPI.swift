import Foundation

// MARK: - Modely přímých zpráv (stejné tvary jako MessageService na serveru)

/// Jedna zpráva. `body` je `nil` u smazané zprávy (`deleted == true`).
struct SocialMessage: Decodable, Identifiable, Equatable {
    var id: String
    /// Rostoucí kurzor v rámci konverzace (pro `after` / `before`).
    var cursor: Int
    /// Klientské ID pro idempotentní odeslání.
    var clientId: String
    var mine: Bool
    var body: String?
    var deleted: Bool
    var createdAt: String
}

/// Konverzace s jedním hráčem.
struct SocialConversation: Decodable, Identifiable, Equatable {
    /// `active` je běžná konverzace, `request` žádost o konverzaci od cizího hráče.
    /// Neznámá hodnota se dekóduje jako `.active`.
    enum State: String, Decodable {
        case request, active

        init(from decoder: Decoder) throws {
            let raw = try decoder.singleValueContainer().decode(String.self)
            self = State(rawValue: raw) ?? .active
        }
    }

    /// Schránka, ve které konverzace leží. Neznámá hodnota se dekóduje jako `.inbox`.
    enum Box: String, Decodable {
        case inbox, requests

        init(from decoder: Decoder) throws {
            let raw = try decoder.singleValueContainer().decode(String.self)
            self = Box(rawValue: raw) ?? .inbox
        }
    }

    var id: String
    var other: SocialAuthor
    var state: State
    var box: Box
    /// Žádost jsem poslal já (čeká na přijetí druhou stranou).
    var outgoingRequest: Bool
    var last: SocialMessage?
    var unread: Bool
    var muted: Bool
    /// Kurzor poslední zprávy, kterou druhá strana přečetla (pro „Přečteno“).
    var otherLastReadCursor: Int?
    var updatedAt: String
    /// Kdy byl druhý hráč naposledy v aplikaci (ISO 8601 UTC). `nil`: žádost, vypnuté u kohokoli z nás,
    /// neznámé, nebo starší server.
    var lastActiveAt: String?
}

// MARK: - API

extension SocialAPI {
    struct ConversationsPage: Decodable, Equatable {
        var conversations: [SocialConversation]
        var nextCursor: Int?
        var unread: Int
        var requests: Int
    }

    struct MessageCounts: Decodable, Equatable {
        var unread: Int
        var requests: Int
    }

    /// Může jí psát? `reason` je kód důvodu, proč ne.
    struct WithResult: Decodable, Equatable {
        var conversation: SocialConversation?
        var canMessage: Bool
        var reason: String?
    }

    struct MessagesPage: Decodable, Equatable {
        var conversation: SocialConversation
        /// Vzestupně podle kurzoru.
        var messages: [SocialMessage]
        var hasMore: Bool
    }

    struct SendResult: Decodable, Equatable {
        var conversation: SocialConversation
        var message: SocialMessage
    }

    /// Seznam konverzací ve schránce. `before` je `nextCursor` předchozí stránky (server ho čte jako `cursor`).
    func conversations(box: SocialConversation.Box = .inbox, before: Int? = nil) async throws -> ConversationsPage {
        var query = [URLQueryItem(name: "box", value: box.rawValue)]
        if let before { query.append(URLQueryItem(name: "cursor", value: String(before))) }
        return try await request(ConversationsPage.self, "api/v1/social/messages/conversations", method: "GET", query: query)
    }

    /// Počty nepřečtených (badge): konverzace a žádosti.
    func messageUnread() async throws -> MessageCounts {
        try await request(MessageCounts.self, "api/v1/social/messages/unread", method: "GET")
    }

    /// Existující konverzace s hráčem a zda mu mohu psát.
    func conversation(with publicId: String) async throws -> WithResult {
        try await request(WithResult.self, "api/v1/social/messages/with/\(publicId)", method: "GET")
    }

    /// Zprávy konverzace. Bez `after` posledních 50 (starší než `before`), s `after` vzestupně od kurzoru.
    func messages(_ id: String, after: Int? = nil, before: Int? = nil) async throws -> MessagesPage {
        var query: [URLQueryItem] = []
        if let after { query.append(URLQueryItem(name: "after", value: String(after))) }
        if let before { query.append(URLQueryItem(name: "before", value: String(before))) }
        return try await request(MessagesPage.self, "api/v1/social/messages/\(id)", method: "GET", query: query)
    }

    /// Odeslání zprávy. Opakování se stejným `clientId` je idempotentní.
    func sendMessage(to publicId: String, clientId: String, body: String) async throws -> SendResult {
        try await request(SendResult.self, "api/v1/social/messages/to/\(publicId)", body: ["body": body, "client_id": clientId])
    }

    func markRead(_ id: String) async throws {
        _ = try await request(OK.self, "api/v1/social/messages/\(id)/read", body: [:])
    }

    func accept(_ id: String) async throws {
        _ = try await request(OK.self, "api/v1/social/messages/\(id)/accept", body: [:])
    }

    func decline(_ id: String) async throws {
        _ = try await request(OK.self, "api/v1/social/messages/\(id)/decline", body: [:])
    }

    /// Skryje konverzaci ze schránky (objeví se znovu s novou zprávou).
    func hideConversation(_ id: String) async throws {
        _ = try await request(OK.self, "api/v1/social/messages/\(id)/hide", body: [:])
    }

    func setMuted(_ id: String, on: Bool) async throws {
        _ = try await request(OK.self, "api/v1/social/messages/\(id)/mute", body: ["on": on ? 1 : 0])
    }

    /// Smaže moji zprávu (`id` zprávy, ne konverzace).
    func deleteMessage(_ id: String) async throws {
        _ = try await request(OK.self, "api/v1/social/messages/item/\(id)/delete", body: [:])
    }
}
