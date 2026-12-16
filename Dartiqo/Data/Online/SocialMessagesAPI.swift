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
    /// Druh zprávy: `text`, nebo zpráva s přílohou (fotka, video, pozvánka, úspěch, zápas).
    var kind: SocialMessageKind = .text
    /// Popisek u přílohy (`body` u ní nese zástupný text pro starší aplikace).
    var caption: String? = nil
    var attachment: SocialMessageAttachment? = nil
    /// Zpráva od serveru (výsledek zápasu, událost), ne od druhého hráče.
    var system: Bool = false
    /// Reakce (emoji i šipkařské), nejčastější první. Starší server je neposílá.
    var reactions: [SocialMessageReaction] = []
    /// Efekt zprávy (180, bullseye…); `verified` = spočítal ho server z ověřeného výsledku.
    var effect: SocialMessageEffect? = nil
    /// Autor zprávy ve skupině (u zprávy 1:1 a systémové `nil`).
    var author: SocialAuthor? = nil

    /// Text bubliny: u přílohy jen popisek; u textu a u přílohy, kterou appka nezná, `body` (zástupný text).
    var displayText: String? { attachment == nil ? body : caption }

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
        case id, cursor, clientId, mine, body, deleted, createdAt, edited, replyTo, updatedAt, hiddenForMe, kind, caption, attachment, system
        case reactions, effect, author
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
        kind = try c.decodeIfPresent(SocialMessageKind.self, forKey: .kind) ?? .text
        caption = try c.decodeIfPresent(String.self, forKey: .caption)
        system = try c.decodeIfPresent(Bool.self, forKey: .system) ?? false
        reactions = (try? c.decodeIfPresent([SocialMessageReaction].self, forKey: .reactions)) ?? []
        effect = try? c.decodeIfPresent(SocialMessageEffect.self, forKey: .effect)
        author = try? c.decodeIfPresent(SocialAuthor.self, forKey: .author)
        // Neznámá nebo poškozená příloha nesmí shodit celou stránku zpráv: zůstane zástupný text v `body`.
        attachment = try? SocialMessageAttachment.decode(kind: kind, from: c.superDecoder(forKey: .attachment))
        if kind != .text, attachment == nil { kind = .unknown(kind.rawValue) }
    }
}

/// Druh zprávy. Neznámý (novější server) se zobrazí jako text z `body`.
nonisolated enum SocialMessageKind: Decodable, Hashable {
    case text, photo, video, voice, invite, achievement, match
    /// Smart Message Cards (viz `SocialSmartCards.swift`).
    case dartChallenge, matchResult, checkout, playerStatistics, systemEvent
    /// Daily Duel a jeho výsledek.
    case dailyDuel, duelResult
    /// Watch Together.
    case watchMatch
    /// Turnaj z Tournament Hubu (Tournament Message Card).
    case tournament
    case unknown(String)

    init(rawValue: String) {
        switch rawValue {
        case "text": self = .text
        case "photo": self = .photo
        case "video": self = .video
        case "voice": self = .voice
        case "invite": self = .invite
        case "achievement": self = .achievement
        case "match": self = .match
        case "dart_challenge": self = .dartChallenge
        case "match_result": self = .matchResult
        case "checkout": self = .checkout
        case "player_statistics": self = .playerStatistics
        case "system_event": self = .systemEvent
        case "daily_duel": self = .dailyDuel
        case "duel_result": self = .duelResult
        case "watch_match": self = .watchMatch
        case "tournament": self = .tournament
        default: self = .unknown(rawValue)
        }
    }

    init(from decoder: Decoder) throws {
        self.init(rawValue: try decoder.singleValueContainer().decode(String.self))
    }

    var rawValue: String {
        switch self {
        case .text: "text"
        case .photo: "photo"
        case .video: "video"
        case .voice: "voice"
        case .invite: "invite"
        case .achievement: "achievement"
        case .match: "match"
        case .dartChallenge: "dart_challenge"
        case .matchResult: "match_result"
        case .checkout: "checkout"
        case .playerStatistics: "player_statistics"
        case .systemEvent: "system_event"
        case .dailyDuel: "daily_duel"
        case .duelResult: "duel_result"
        case .watchMatch: "watch_match"
        case .tournament: "tournament"
        case .unknown(let value): value
        }
    }
}

/// Fotka nebo video ve zprávě. Adresy jsou chráněné přihlášením (`SocialAPI.media(path:)`).
struct SocialMessageMedia: Decodable, Equatable {
    var width: Int?
    var height: Int?
    var durationMs: Int?
    /// `/api/v1/social/messages/item/{id}/media`
    var url: String
    /// Náhled videa (`?thumb=1`), u fotky `nil`.
    var thumbUrl: String?

    /// Poměr stran pro rozložení bubliny ještě před stažením (výchozí 4:3).
    var aspect: CGFloat {
        guard let width, let height, width > 0, height > 0 else { return 4.0 / 3.0 }
        return CGFloat(width) / CGFloat(height)
    }
}

/// Hlasová zpráva: délka a průběh hlasitosti (0–100 na sloupec) pro vlnu v bublině.
/// `url` je adresa na serveru, u právě odesílané zprávy `file://` k nahrávce v telefonu.
struct SocialMessageVoice: Decodable, Equatable {
    var durationMs: Int
    var waveform: [Int] = []
    var url: String

    private enum CodingKeys: String, CodingKey { case durationMs, waveform, url }

    init(durationMs: Int, waveform: [Int], url: String) {
        self.durationMs = durationMs
        self.waveform = waveform
        self.url = url
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        durationMs = try c.decode(Int.self, forKey: .durationMs)
        waveform = (try? c.decodeIfPresent([Int].self, forKey: .waveform)) ?? []
        url = try c.decode(String.self, forKey: .url)
    }
}

/// Pozvánka do online zápasu. Stav je živý ze serveru.
struct SocialMessageInvite: Decodable, Equatable {
    enum Status: String, Decodable {
        case pending, accepted, declined, expired

        init(from decoder: Decoder) throws {
            self = Status(rawValue: try decoder.singleValueContainer().decode(String.self)) ?? .expired
        }
    }

    var inviteId: Int
    var matchId: String
    var status: Status
    var startingScore: Int
    var outRule: String
    var legsToWin: Int
    var setsToWin: Int
    var format: String

    /// „501 · Double out · First to 3 legy“
    var summary: String {
        "\(startingScore) · \((OutRule(rawValue: outRule) ?? .double).title) · \(length)"
    }

    /// „First to 3 legy“, „Best of 5 legů“, se sety „First to 2 sety · 3 legy v setu“.
    var length: String {
        func phrase(_ wins: Int, _ one: String, _ few: String, _ many: String) -> String {
            let count = format == "bestOf" ? wins * 2 - 1 : wins
            let word = count == 1 ? one : (2...4).contains(count) ? few : many
            return "\(format == "bestOf" ? "Best of" : "First to") \(count) \(word)"
        }
        let legs = phrase(legsToWin, "leg", "legy", "legů")
        guard setsToWin > 1 else { return legs }
        return "\(phrase(setsToWin, "set", "sety", "setů")) · \(legs) v setu"
    }
}

/// Příloha zprávy podle `kind`.
enum SocialMessageAttachment: Equatable {
    case photo(SocialMessageMedia)
    case video(SocialMessageMedia)
    case voice(SocialMessageVoice)
    case invite(SocialMessageInvite)
    case achievement(SocialAchievement)
    case match(SocialMatchCard)
    /// Výzva Dart Battle (`dart_challenge`) i výsledek (`match_result`) nesou živý stav výzvy.
    case battle(SocialBattle)
    case battleResult(SocialBattle)
    case checkout(SocialCheckout)
    case statistics(SocialStatsShare)
    case event(SocialChatEvent)
    /// Daily Duel (`daily_duel`) i jeho výsledek (`duel_result`) nesou živý stav duelu.
    case duel(SocialDuel)
    case duelResult(SocialDuel)
    case watch(SocialWatch)
    case tournament(SocialTournamentShare)

    private struct AchievementBox: Decodable { var achievement: SocialAchievement }
    private struct MatchBox: Decodable { var match: SocialMatchCard }

    static func decode(kind: SocialMessageKind, from decoder: Decoder) throws -> SocialMessageAttachment? {
        switch kind {
        case .photo: .photo(try SocialMessageMedia(from: decoder))
        case .video: .video(try SocialMessageMedia(from: decoder))
        case .voice: .voice(try SocialMessageVoice(from: decoder))
        case .invite: .invite(try SocialMessageInvite(from: decoder))
        case .achievement: .achievement(try AchievementBox(from: decoder).achievement)
        case .match: .match(try MatchBox(from: decoder).match)
        case .dartChallenge: .battle(try SocialBattle.Box(from: decoder).battle)
        case .matchResult: .battleResult(try SocialBattle.Box(from: decoder).battle)
        case .checkout: .checkout(try SocialCheckout.Box(from: decoder).checkout)
        case .playerStatistics: .statistics(try SocialStatsShare.Box(from: decoder).statistics)
        case .systemEvent: .event(try SocialChatEvent.Box(from: decoder).event)
        case .dailyDuel: .duel(try SocialDuel.Box(from: decoder).duel)
        case .duelResult: .duelResult(try SocialDuel.Box(from: decoder).duel)
        case .watchMatch: .watch(try SocialWatch.Box(from: decoder).watch)
        case .tournament: .tournament(try SocialTournamentShare.Box(from: decoder).tournament)
        case .text, .unknown: nil
        }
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
    /// Druh citované zprávy (u přílohy je `body` zástupný text, třeba „📷 Fotka“).
    var kind: String? = nil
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
    /// Aplikaci má teď otevřenou; jinak je `lastActiveAt` chvíle, kdy odešla do pozadí. `nil`: starší server.
    var activeNow: Bool? = nil
    /// Společná série (Dart Streak); `nil` u staršího serveru.
    var streak: SocialStreak? = nil
    /// Chci upozornění na milníky série (`nil` = starší server).
    var streakNotifications: Bool? = nil
    /// `pair` | `group` (`nil` = starší server, tedy dvojice).
    var type: String? = nil
    /// Skupina (jen u `type == group`); `other` je pak první další člen.
    var group: SocialGroupInfo? = nil

    var isGroup: Bool { type == "group" }
    /// Název v seznamu a v hlavičce: skupina, nebo jméno hráče.
    var title: String { group?.title ?? other.displayName }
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

    /// Druhý hráč má chat právě otevřený a případně píše (jen přijatá konverzace a když to mají zapnuté oba).
    struct ChatPresence: Decodable, Equatable {
        var inChat = false
        var typing = false
        /// Ve skupině: kdo právě píše.
        var typingNames: [String]? = nil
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
        /// Je druhý hráč v chatu a píše? Starší server ji neposílá (= nic).
        var presence = ChatPresence()

        private enum CodingKeys: String, CodingKey { case conversation, messages, hasMore, changed, changedSince, presence }

        init(conversation: SocialConversation, messages: [SocialMessage], hasMore: Bool,
             changed: [SocialMessage] = [], changedSince: String? = nil, presence: ChatPresence = ChatPresence()) {
            self.conversation = conversation
            self.messages = messages
            self.hasMore = hasMore
            self.changed = changed
            self.changedSince = changedSince
            self.presence = presence
        }

        init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            conversation = try c.decode(SocialConversation.self, forKey: .conversation)
            messages = try c.decode([SocialMessage].self, forKey: .messages)
            hasMore = try c.decode(Bool.self, forKey: .hasMore)
            changed = try c.decodeIfPresent([SocialMessage].self, forKey: .changed) ?? []
            changedSince = try c.decodeIfPresent(String.self, forKey: .changedSince)
            presence = (try? c.decodeIfPresent(ChatPresence.self, forKey: .presence)) ?? ChatPresence()
        }
    }

    struct EditResult: Decodable, Equatable {
        var message: SocialMessage
    }

    struct SendResult: Decodable, Equatable {
        var conversation: SocialConversation
        var message: SocialMessage
    }

    struct MessageResult: Decodable, Equatable {
        var message: SocialMessage
    }

    struct InviteAcceptResult: Decodable {
        var match: OnlineMatch
        var message: SocialMessage
    }

    /// Seznam konverzací ve schránce. `before` je `nextCursor` předchozí stránky (server ho čte jako `cursor`).
    func conversations(box: SocialConversation.Box = .inbox, before: Int? = nil) async throws -> ConversationsPage {
        // `groups=1`: appka umí skupiny (starší appky je v seznamu nedostanou).
        var query = [URLQueryItem(name: "box", value: box.rawValue), URLQueryItem(name: "groups", value: "1")]
        if let before { query.append(URLQueryItem(name: "cursor", value: String(before))) }
        return try await request(ConversationsPage.self, "api/v1/social/messages/conversations", method: "GET", query: query)
    }

    /// Počty nepřečtených (badge): konverzace a žádosti.
    func messageUnread() async throws -> MessageCounts {
        try await request(MessageCounts.self, "api/v1/social/messages/unread", method: "GET",
                          query: [URLQueryItem(name: "groups", value: "1")])
    }

    /// Existující konverzace s hráčem a zda mu mohu psát.
    func conversation(with publicId: String) async throws -> WithResult {
        try await request(WithResult.self, "api/v1/social/messages/with/\(publicId)", method: "GET")
    }

    /// Zprávy konverzace. Bez `after` posledních 50 (starší než `before`), s `after` vzestupně od kurzoru.
    /// S `changedSince` (značka z minulé odpovědi) vrátí i upravené a smazané starší zprávy v `changed`.
    /// `peek`: náhled předem (seznam konverzací), server mě nezapíše jako „v chatu“.
    func messages(_ id: String, after: Int? = nil, before: Int? = nil, changedSince: String? = nil, peek: Bool = false) async throws -> MessagesPage {
        var query: [URLQueryItem] = []
        if peek { query.append(URLQueryItem(name: "peek", value: "1")) }
        if let after { query.append(URLQueryItem(name: "after", value: String(after))) }
        if let before { query.append(URLQueryItem(name: "before", value: String(before))) }
        if let changedSince { query.append(URLQueryItem(name: "changed_since", value: changedSince)) }
        return try await request(MessagesPage.self, "api/v1/social/messages/\(id)", method: "GET", query: query)
    }

    /// Stránka zpráv od nejnovějších (fotky a videa konverzace, výsledky hledání).
    struct MessageList: Decodable, Equatable {
        var messages: [SocialMessage]
        var hasMore: Bool
        /// Jen u první stránky médií: kolik je v konverzaci fotek a videí celkem.
        var counts: MediaCounts?
    }

    struct MediaCounts: Decodable, Equatable {
        var photo: Int
        var video: Int
    }

    /// Fotky a videa, která si hráči v konverzaci poslali (profil chatu), od nejnovějších.
    /// `type` `photo` / `video` zúží na jeden druh, `nil` vrátí obojí.
    func conversationMedia(_ id: String, before: Int? = nil, type: String? = nil) async throws -> MessageList {
        var query: [URLQueryItem] = []
        if let before { query.append(URLQueryItem(name: "before", value: String(before))) }
        if let type { query.append(URLQueryItem(name: "type", value: type)) }
        return try await request(MessageList.self, "api/v1/social/messages/\(id)/media", method: "GET", query: query)
    }

    /// Hledání v textu a popiscích zpráv konverzace, od nejnovějších (kratší dotaz než 2 znaky nic nenajde).
    func searchMessages(_ id: String, query text: String, before: Int? = nil) async throws -> MessageList {
        var query = [URLQueryItem(name: "q", value: text)]
        if let before { query.append(URLQueryItem(name: "before", value: String(before))) }
        return try await request(MessageList.self, "api/v1/social/messages/\(id)/search", method: "GET", query: query)
    }

    /// Aplikace je v popředí (hlásí se při otevření a každou minutu), nebo odešla do pozadí.
    func reportActivity(foreground: Bool) async throws {
        _ = try await request(OK.self, "api/v1/social/activity", body: ["state": foreground ? "foreground" : "background"])
    }

    /// Jsem v chatu a píšu / přestal jsem psát (`typing`), nebo chat zavírám (`leave`).
    func chatPresence(_ id: String, typing: Bool = false, leave: Bool = false) async throws {
        _ = try await request(OK.self, "api/v1/social/messages/\(id)/presence",
                              body: ["typing": typing ? "1" : "0", "leave": leave ? "1" : "0"])
    }

    /// Odeslání zprávy. Opakování se stejným `clientId` je idempotentní. `replyTo` je id citované zprávy.
    func sendMessage(to publicId: String, clientId: String, body: String, replyTo: String? = nil,
                     effect: SocialMessageEffect.Key? = nil) async throws -> SendResult {
        try await sendMessage(target: .player(publicId), clientId: clientId, body: body, replyTo: replyTo, effect: effect)
    }

    func sendMessage(target: SocialSendTarget, clientId: String, body: String, replyTo: String? = nil,
                     effect: SocialMessageEffect.Key? = nil) async throws -> SendResult {
        var payload: [String: Any] = ["body": body, "client_id": clientId]
        if let replyTo { payload["reply_to"] = replyTo }
        if let effect { payload["effect"] = effect.rawValue }
        return try await request(SendResult.self, target.path, body: payload)
    }

    /// Odeslání zprávy s přílohou. Fotka a video jdou multipartem (`media`, `poster`), ostatní jako JSON.
    func sendAttachment(to publicId: String, clientId: String, caption: String, replyTo: String? = nil,
                        attachment: SocialOutgoingAttachment, progress: (@Sendable (Double) -> Void)? = nil) async throws -> SendResult {
        try await sendAttachment(target: .player(publicId), clientId: clientId, caption: caption, replyTo: replyTo,
                                 attachment: attachment, progress: progress)
    }

    func sendAttachment(target: SocialSendTarget, clientId: String, caption: String, replyTo: String? = nil,
                        attachment: SocialOutgoingAttachment, progress: (@Sendable (Double) -> Void)? = nil) async throws -> SendResult {
        var fields: [String: Any] = ["body": caption, "client_id": clientId, "kind": attachment.kind]
        if let replyTo { fields["reply_to"] = replyTo }
        let path = target.path
        switch attachment {
        case .photo(let data):
            if let size = Self.imageSize(data) { fields["width"] = String(size.width); fields["height"] = String(size.height) }
            let file = MultipartFile(name: "media", filename: "photo.jpg", mime: "image/jpeg", source: .data(data))
            return try await multipart(SendResult.self, path, fields: Self.formFields(fields), files: [file], progress: progress)
        case .video(let url, let durationMs, let poster):
            fields["duration_ms"] = String(durationMs)
            if let size = Self.imageSize(poster) { fields["width"] = String(size.width); fields["height"] = String(size.height) }
            let ext = url.pathExtension.lowercased()
            let files = [
                MultipartFile(name: "media", filename: "video.\(ext.isEmpty ? "mp4" : ext)", mime: ext == "mov" ? "video/quicktime" : "video/mp4", source: .file(url)),
                MultipartFile(name: "poster", filename: "poster.jpg", mime: "image/jpeg", source: .data(poster)),
            ]
            return try await multipart(SendResult.self, path, fields: Self.formFields(fields), files: files, progress: progress)
        case .voice(let url, let durationMs, let waveform):
            fields["duration_ms"] = String(durationMs)
            fields["waveform"] = waveform.map(String.init).joined(separator: ",")
            let file = MultipartFile(name: "media", filename: "voice.m4a", mime: "audio/mp4", source: .file(url))
            return try await multipart(SendResult.self, path, fields: Self.formFields(fields), files: [file], progress: progress)
        case .invite(let matchId, _):
            fields["match"] = matchId
        case .achievement(let achievement):
            fields["achievement"] = Self.jsonObject(achievement)
        case .match(let match):
            fields["match"] = Self.jsonObject(match)
        case .battle(let draft):
            fields["rules"] = draft.rules.json
            if let at = draft.scheduledAt { fields["scheduled_at"] = ISO8601DateFormatter().string(from: at) }
            if let rematch = draft.rematchOf { fields["rematch_of"] = rematch }
        case .checkout(let score):
            fields["score"] = score
        case .statistics(let period):
            fields["period"] = period.rawValue
        case .duel(let challenge, let rematchOf):
            if let challenge { fields["challenge"] = challenge }
            if let rematchOf { fields["rematch_of"] = rematchOf }
        case .watch(let match):
            fields["source"] = match.source
            fields["ref"] = match.ref
        case .tournament(let share):
            fields["tournament"] = share.id
        }
        return try await request(SendResult.self, path, body: fields)
    }

    /// Přijme pozvánku do online zápasu ze zprávy; vrátí lobby, do kterého hráč vstoupil.
    func acceptInvite(message id: String) async throws -> InviteAcceptResult {
        try await request(InviteAcceptResult.self, "api/v1/social/messages/item/\(id)/invite/accept", body: [:])
    }

    func declineInvite(message id: String) async throws -> SocialMessage {
        try await request(MessageResult.self, "api/v1/social/messages/item/\(id)/invite/decline", body: [:]).message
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

/// Příloha odesílané zprávy (drží ji lokální řádek kvůli náhledu a opakování).
enum SocialOutgoingAttachment: Equatable {
    /// JPEG.
    case photo(Data)
    /// Video v souboru (mp4/mov), `poster` je JPEG náhled.
    case video(URL, durationMs: Int, poster: Data)
    /// Hlasová zpráva v souboru (M4A) s průběhem hlasitosti 0–100.
    case voice(URL, durationMs: Int, waveform: [Int])
    /// Pozvánka do mé online lobby; `rules` je popis pro lokální bublinu.
    case invite(matchId: String, rules: SocialMessageInvite)
    case achievement(SocialAchievement)
    case match(SocialMatchCard)
    /// Výzva Dart Battle (pravidla, termín); stav drží server.
    case battle(SocialBattleDraft)
    /// Asistent zavření: cestu spočítá server.
    case checkout(Int)
    /// Sdílení vlastních statistik: čísla spočítá server za zvolené období.
    case statistics(SocialStatsPeriod)
    /// Daily Duel: klíč výzvy (`nil` = výzva dne), případně odveta.
    case duel(challenge: String?, rematchOf: String? = nil)
    /// Watch Together: sdílený zápas (stav a tipy drží server).
    case watch(SocialWatchMatch)
    /// Turnaj z Tournament Hubu; údaje doplní server podle id.
    case tournament(SocialTournamentShare)

    var kind: String {
        switch self {
        case .watch: "watch_match"
        case .tournament: "tournament"
        case .duel: "daily_duel"
        case .battle: "dart_challenge"
        case .checkout: "checkout"
        case .statistics: "player_statistics"
        case .photo: "photo"
        case .video: "video"
        case .voice: "voice"
        case .invite: "invite"
        case .achievement: "achievement"
        case .match: "match"
        }
    }
}
