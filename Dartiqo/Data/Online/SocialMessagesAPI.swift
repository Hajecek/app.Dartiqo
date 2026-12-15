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
    /// Autor zprávu upravil (štítek „upraveno“). Starší server pole neposílá.
    var edited: Bool = false
    /// Citovaná zpráva, na kterou tahle odpovídá.
    var replyTo: SocialReplyPreview? = nil
    /// Verze zprávy: čas poslední změny na serveru (`2026-12-15T08:00:00.123Z`, pevný formát, porovnává se
    /// jako text), `nil` u nikdy neměněné zprávy a u staršího serveru.
    var updatedAt: String? = nil
    /// Zprávu jsem si smazal jen pro sebe: zástupná bublina „Smazal jsi jen pro sebe“, server neposílá text
    /// (kvůli starším aplikacím je zároveň `deleted`).
    var hiddenForMe: Bool = false

    /// Verze lokálně smazané zprávy: smazání autorem je konečné, žádná starší odpověď ho nepřepíše.
    static let finalVersion = "9999-12-31T23:59:59.999Z"

    /// Smí `incoming` nahradit `current`? Novější nebo stejná verze ano; bez verze jen neverzovanou.
    static func isSameOrNewer(_ incoming: SocialMessage, than current: SocialMessage) -> Bool {
        guard let mine = current.updatedAt else { return true }
        guard let theirs = incoming.updatedAt else { return false }
        return theirs >= mine
    }
}

extension SocialMessage {
    private enum CodingKeys: String, CodingKey {
        case id, cursor, clientId, mine, body, deleted, createdAt, edited, replyTo, updatedAt, hiddenForMe
    }

    /// Nová pole (`edited`, `replyTo`, `updatedAt`, `hiddenForMe`) jsou nepovinná, starší server je neposílá.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        cursor = try c.decode(Int.self, forKey: .cursor)
        clientId = try c.decode(String.self, forKey: .clientId)
        mine = try c.decode(Bool.self, forKey: .mine)
        body = try c.decodeIfPresent(String.self, forKey: .body)
        deleted = try c.decode(Bool.self, forKey: .deleted)
        createdAt = try c.decode(String.self, forKey: .createdAt)
        edited = try c.decodeIfPresent(Bool.self, forKey: .edited) ?? false
        replyTo = try c.decodeIfPresent(SocialReplyPreview.self, forKey: .replyTo)
        updatedAt = try c.decodeIfPresent(String.self, forKey: .updatedAt)
        hiddenForMe = try c.decodeIfPresent(Bool.self, forKey: .hiddenForMe) ?? false
    }
}

/// Náhled citované zprávy v odpovědi. `body` je nejvýš 140 znaků, `nil` u smazané zprávy.
struct SocialReplyPreview: Decodable, Equatable {
    var id: String
    var mine: Bool
    /// Jméno autora citované zprávy (když není moje).
    var authorName: String?
    var body: String?
    var deleted: Bool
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
        /// Starší zprávy upravené nebo smazané od `changedSince` z dotazu (jen nahradit existující).
        var changed: [SocialMessage] = []
        /// Značka pro další dotaz `changedSince`; `nil` u staršího serveru.
        var changedSince: String?

        private enum CodingKeys: String, CodingKey { case conversation, messages, hasMore, changed, changedSince }

        init(conversation: SocialConversation, messages: [SocialMessage], hasMore: Bool,
             changed: [SocialMessage] = [], changedSince: String? = nil) {
            self.conversation = conversation
            self.messages = messages
            self.hasMore = hasMore
            self.changed = changed
            self.changedSince = changedSince
        }

        init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            conversation = try c.decode(SocialConversation.self, forKey: .conversation)
            messages = try c.decode([SocialMessage].self, forKey: .messages)
            hasMore = try c.decode(Bool.self, forKey: .hasMore)
            changed = try c.decodeIfPresent([SocialMessage].self, forKey: .changed) ?? []
            changedSince = try c.decodeIfPresent(String.self, forKey: .changedSince)
        }
    }

    struct EditResult: Decodable, Equatable {
        var message: SocialMessage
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
    /// S `changedSince` (značka z minulé odpovědi) vrátí i upravené a smazané starší zprávy v `changed`.
    func messages(_ id: String, after: Int? = nil, before: Int? = nil, changedSince: String? = nil) async throws -> MessagesPage {
        var query: [URLQueryItem] = []
        if let after { query.append(URLQueryItem(name: "after", value: String(after))) }
        if let before { query.append(URLQueryItem(name: "before", value: String(before))) }
        if let changedSince { query.append(URLQueryItem(name: "changed_since", value: changedSince)) }
        return try await request(MessagesPage.self, "api/v1/social/messages/\(id)", method: "GET", query: query)
    }

    /// Odeslání zprávy. Opakování se stejným `clientId` je idempotentní. `replyTo` je id citované zprávy.
    func sendMessage(to publicId: String, clientId: String, body: String, replyTo: String? = nil) async throws -> SendResult {
        var payload: [String: Any] = ["body": body, "client_id": clientId]
        if let replyTo { payload["reply_to"] = replyTo }
        return try await request(SendResult.self, "api/v1/social/messages/to/\(publicId)", body: payload)
    }

    /// Upraví moji zprávu (do 15 min od odeslání, rozhoduje server).
    func editMessage(_ id: String, body: String) async throws -> SocialMessage {
        try await request(EditResult.self, "api/v1/social/messages/item/\(id)/edit", body: ["body": body]).message
    }

    /// Smaže zprávu jen mně (i cizí); druhý ji vidí dál.
    func hideMessage(_ id: String) async throws {
        _ = try await request(OK.self, "api/v1/social/messages/item/\(id)/hide", body: [:])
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

    /// Smaže moji zprávu pro oba (`id` zprávy, ne konverzace).
    func deleteMessage(_ id: String) async throws {
        _ = try await request(OK.self, "api/v1/social/messages/item/\(id)/delete", body: [:])
    }
}
