import Foundation

// MARK: - Dartiqo Safety Shield: modely (stejné tvary jako SafetyService na serveru)
//
// Moderace běží celá na serveru. Appka jen ukazuje stav; skóre ani prahy nikdy nedostane.

/// Stav kontroly obsahu.
nonisolated enum SafetyState: String, Codable, Hashable, Sendable {
    case pending = "PENDING"
    case approved = "APPROVED"
    case rejected = "REJECTED"
    case underReview = "UNDER_REVIEW"
    case appealed = "APPEALED"
    case removed = "REMOVED"

    /// Neznámý stav z novějšího serveru se bere jako „v kontrole“: obsah dál není veřejný.
    init(from decoder: Decoder) throws {
        let raw = try decoder.singleValueContainer().decode(String.self)
        self = SafetyState(rawValue: raw.uppercased()) ?? .underReview
    }

    /// Kontrola doběhla (dál se neptá). Jen `PENDING` čeká na automatickou kontrolu.
    var isFinal: Bool { self != .pending }

    /// Obsah nesplnil zásady.
    var isRejected: Bool { self == .rejected || self == .removed }

    /// Obsah teď posuzuje moderátor (po nejistém výsledku nebo po žádosti o přezkum).
    var isInReview: Bool { self == .underReview || self == .appealed }
}

/// Proč obsah neprošel. Lidský text je v `SafetyText.reason`.
nonisolated enum SafetyReason: String, Codable, Hashable, Sendable, CaseIterable {
    case offensiveLanguage = "offensive_language"
    case harassment
    case hateSpeech = "hate_speech"
    case sexualContent = "sexual_content"
    case violence
    case selfHarm = "self_harm"
    case illicit
    case spam
    case scam
    case suspiciousLink = "suspicious_link"
    case manualCheck = "manual_check"
    case textInImage = "text_in_image"
    case inappropriateImage = "inappropriate_image"
    case communityGuidelines = "community_guidelines"

    /// Neznámý důvod se ukáže jako obecné porušení zásad.
    init(from decoder: Decoder) throws {
        let raw = try decoder.singleValueContainer().decode(String.self)
        self = SafetyReason(rawValue: raw) ?? .communityGuidelines
    }

    /// Z textu ze serveru (strike, omezení); neznámý = obecné porušení zásad.
    init(lenient raw: String?) {
        self = raw.flatMap(SafetyReason.init(rawValue:)) ?? .communityGuidelines
    }
}

/// Stav žádosti o přezkum.
nonisolated enum SafetyAppealStatus: String, Codable, Hashable, Sendable {
    case pending, upheld, overturned

    init(from decoder: Decoder) throws {
        let raw = try decoder.singleValueContainer().decode(String.self)
        self = SafetyAppealStatus(rawValue: raw.lowercased()) ?? .pending
    }
}

/// Moderace jednoho obsahu. Server ji posílá jen autorovi a jen když obsah není schválený.
nonisolated struct SafetyModeration: Codable, Equatable, Hashable, Sendable {
    var state: SafetyState
    var jobId: String?
    var reason: SafetyReason?
    var canAppeal: Bool
    var canEdit: Bool
    var appeal: SafetyAppealStatus?
    /// Obsah naznačuje, že autor může potřebovat pomoc: místo trestního tónu nabídnout podporu.
    var support: Bool

    init(state: SafetyState, jobId: String? = nil, reason: SafetyReason? = nil, canAppeal: Bool = false, canEdit: Bool = false, appeal: SafetyAppealStatus? = nil, support: Bool = false) {
        self.state = state
        self.jobId = jobId
        self.reason = reason
        self.canAppeal = canAppeal
        self.canEdit = canEdit
        self.appeal = appeal
        self.support = support
    }

    enum CodingKeys: String, CodingKey { case state, jobId, reason, canAppeal, canEdit, appeal, support }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        state = try c.decode(SafetyState.self, forKey: .state)
        jobId = try? c.decodeIfPresent(String.self, forKey: .jobId)
        reason = try? c.decodeIfPresent(SafetyReason.self, forKey: .reason)
        canAppeal = (try? c.decodeIfPresent(Bool.self, forKey: .canAppeal)) ?? false
        canEdit = (try? c.decodeIfPresent(Bool.self, forKey: .canEdit)) ?? false
        appeal = try? c.decodeIfPresent(SafetyAppealStatus.self, forKey: .appeal)
        support = (try? c.decodeIfPresent(Bool.self, forKey: .support)) ?? false
    }

    /// Štítek u vlastního obsahu; nil = schválený (žádný štítek).
    var chip: SafetyChipKind? {
        switch state {
        case .approved: nil
        case .pending: .pending
        case .underReview, .appealed: .review
        case .rejected, .removed: .rejected
        }
    }

    /// Obsah není veřejný (vidí ho jen autor).
    var isHidden: Bool { state != .approved }
}

/// Štítek stavu u vlastního obsahu.
nonisolated enum SafetyChipKind: Hashable, Sendable {
    case pending, review, rejected
}

/// Druh obsahu pro `GET /api/v1/safety/content/{type}/{id}`.
nonisolated enum SafetyContentType: String, Codable, Hashable, Sendable {
    case post, comment, story, bio
    case profileName = "profile_name"
    case avatar

    /// U profilu (bio, jméno, fotka) se id nepoužívá, posílá se `me`.
    var isProfile: Bool { self == .bio || self == .profileName || self == .avatar }
}

/// Konkrétní obsah, jehož moderaci appka sleduje.
nonisolated struct SafetyContentRef: Hashable, Sendable {
    var type: SafetyContentType
    var id: String

    init(_ type: SafetyContentType, _ id: String) {
        self.type = type
        self.id = type.isProfile ? "me" : id
    }

    static let bio = SafetyContentRef(.bio, "me")
    static let profileName = SafetyContentRef(.profileName, "me")
    static let avatar = SafetyContentRef(.avatar, "me")
}

/// Moderace jména a fotky z `POST /api/v1/me` (změny platí až po schválení).
nonisolated struct SafetyProfileModeration: Decodable, Equatable, Sendable {
    var name: SafetyModeration?
    var photo: SafetyModeration?

    enum CodingKeys: String, CodingKey { case name, photo }

    init(name: SafetyModeration? = nil, photo: SafetyModeration? = nil) {
        self.name = name
        self.photo = photo
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        name = try? c.decodeIfPresent(SafetyModeration.self, forKey: .name)
        photo = try? c.decodeIfPresent(SafetyModeration.self, forKey: .photo)
    }
}

// MARK: - Chyby při publikování

/// Omezení účtu z chyby 403 `restricted` nebo ze `GET /safety/me`.
nonisolated enum SafetyRestrictionKind: Hashable, Sendable {
    case publishBan, accountReview, suspension

    init(raw: String?) {
        let value = (raw ?? "").lowercased()
        if value.contains("review") {
            self = .accountReview
        } else if value.contains("suspen") {
            self = .suspension
        } else {
            self = .publishBan
        }
    }
}

/// Chyba publikování z Safety Shield: omezení účtu, příliš rychlé publikování, nebo neschválený obsah.
nonisolated enum SafetyFailure: Equatable, Sendable {
    /// 403 `restricted`.
    case restricted(kind: SafetyRestrictionKind, endsAt: Date?)
    /// 429 `rate_limited`, `retryAfter` v sekundách.
    case rateLimited(retryAfter: Int?)
    /// 422 `moderation` (obsah neprošel hned při odeslání).
    case moderation(SafetyModeration?)

    private struct Body: Decodable {
        struct Restriction: Decodable {
            var type: String?
            var endsAt: String?
        }
        var error: String?
        var restriction: Restriction?
        var retryAfter: Int?
        var moderation: SafetyModeration?

        enum CodingKeys: String, CodingKey { case error, restriction, retryAfter, moderation }

        init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            error = try? c.decodeIfPresent(String.self, forKey: .error)
            restriction = try? c.decodeIfPresent(Restriction.self, forKey: .restriction)
            if let seconds = try? c.decodeIfPresent(Int.self, forKey: .retryAfter) {
                retryAfter = seconds
            } else if let seconds = try? c.decodeIfPresent(Double.self, forKey: .retryAfter) {
                retryAfter = Int(seconds.rounded(.up))
            } else if let text = try? c.decodeIfPresent(String.self, forKey: .retryAfter) {
                retryAfter = Int(text)
            }
            moderation = try? c.decodeIfPresent(SafetyModeration.self, forKey: .moderation)
        }
    }

    /// Rozpozná chybu Safety Shield z odpovědi; jiné chyby vrátí nil.
    /// `retryAfterHeader` je hlavička `Retry-After` (sekundy), když tělo `retryAfter` nemá.
    static func parse(status: Int, data: Data, retryAfterHeader: String? = nil) -> SafetyFailure? {
        guard let body = try? JSONDecoder().decode(Body.self, from: data) else { return nil }
        switch (body.error ?? "").lowercased() {
        case "restricted":
            return .restricted(kind: SafetyRestrictionKind(raw: body.restriction?.type), endsAt: SafetyDate.parse(body.restriction?.endsAt))
        case "rate_limited":
            return .rateLimited(retryAfter: body.retryAfter ?? retryAfterHeader.flatMap { Int($0.trimmingCharacters(in: .whitespaces)) })
        case "moderation":
            return .moderation(body.moderation)
        default:
            return nil
        }
    }

    /// Srozumitelná lokalizovaná zpráva (místo textu serveru).
    var message: String {
        switch self {
        case .restricted(let kind, let endsAt):
            return SafetyText.restrictedMessage(kind, until: endsAt)
        case .rateLimited(let seconds):
            return SafetyText.rateLimitedMessage(retryAfter: seconds)
        case .moderation(let moderation):
            return SafetyText.rejectedInline(moderation?.reason)
        }
    }
}

/// Zamítnutá změna jména nebo fotky (422 z `POST /api/v1/me`).
nonisolated struct SafetyProfileRejection: LocalizedError, Equatable {
    var moderation: SafetyProfileModeration
    var serverMessage: String?

    var errorDescription: String? {
        SafetyText.rejectedInline((moderation.name ?? moderation.photo)?.reason)
    }
}

// MARK: - Stav účtu, nahlášení, blokování

/// Aktivní nebo proběhlé omezení účtu.
nonisolated struct SafetyRestriction: Decodable, Identifiable, Equatable, Sendable {
    var id: String
    var type: String
    var reason: String?
    var startsAt: String?
    var endsAt: String?
    var appeal: SafetyAppealStatus?
    var canAppeal: Bool

    var kind: SafetyRestrictionKind { SafetyRestrictionKind(raw: type) }
    var ends: Date? { SafetyDate.parse(endsAt) }
    /// Upozornění nebo varování: nic nezakazuje, jen informuje.
    var isNoticeOnly: Bool { ["notice", "warning"].contains(type.lowercased()) }

    enum CodingKeys: String, CodingKey { case id, type, reason, startsAt, endsAt, appeal, canAppeal }

    init(id: String, type: String, reason: String? = nil, startsAt: String? = nil, endsAt: String? = nil, appeal: SafetyAppealStatus? = nil, canAppeal: Bool = false) {
        self.id = id
        self.type = type
        self.reason = reason
        self.startsAt = startsAt
        self.endsAt = endsAt
        self.appeal = appeal
        self.canAppeal = canAppeal
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = SafetyLenient.string(c, .id) ?? UUID().uuidString
        type = (try? c.decodeIfPresent(String.self, forKey: .type)) ?? "publish_ban"
        reason = try? c.decodeIfPresent(String.self, forKey: .reason)
        startsAt = try? c.decodeIfPresent(String.self, forKey: .startsAt)
        endsAt = try? c.decodeIfPresent(String.self, forKey: .endsAt)
        appeal = try? c.decodeIfPresent(SafetyAppealStatus.self, forKey: .appeal)
        canAppeal = (try? c.decodeIfPresent(Bool.self, forKey: .canAppeal)) ?? false
    }
}

/// Strike v historii účtu.
nonisolated struct SafetyStrike: Decodable, Identifiable, Equatable, Sendable {
    var category: String
    var status: String
    var createdAt: String?
    var expiresAt: String?

    var id: String { "\(category)-\(createdAt ?? "")-\(status)" }
    var reason: SafetyReason { SafetyReason(lenient: category) }

    enum CodingKeys: String, CodingKey { case category, status, createdAt, expiresAt }

    init(category: String, status: String, createdAt: String? = nil, expiresAt: String? = nil) {
        self.category = category
        self.status = status
        self.createdAt = createdAt
        self.expiresAt = expiresAt
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        category = (try? c.decodeIfPresent(String.self, forKey: .category)) ?? SafetyReason.communityGuidelines.rawValue
        status = (try? c.decodeIfPresent(String.self, forKey: .status)) ?? "active"
        createdAt = try? c.decodeIfPresent(String.self, forKey: .createdAt)
        expiresAt = try? c.decodeIfPresent(String.self, forKey: .expiresAt)
    }
}

/// Moje žádost o přezkum.
nonisolated struct SafetyAppeal: Decodable, Identifiable, Equatable, Sendable {
    var appealId: String
    var status: SafetyAppealStatus
    var createdAt: String?
    /// K čemu se žádost vztahuje (`post`, `comment`, `restriction`…), když to server pošle.
    var targetType: String?

    var id: String { appealId }

    enum CodingKeys: String, CodingKey { case appealId, id, status, createdAt, targetType, contentType }

    init(appealId: String, status: SafetyAppealStatus, createdAt: String? = nil, targetType: String? = nil) {
        self.appealId = appealId
        self.status = status
        self.createdAt = createdAt
        self.targetType = targetType
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        appealId = SafetyLenient.string(c, .appealId) ?? SafetyLenient.string(c, .id) ?? UUID().uuidString
        status = (try? c.decodeIfPresent(SafetyAppealStatus.self, forKey: .status)) ?? .pending
        createdAt = try? c.decodeIfPresent(String.self, forKey: .createdAt)
        targetType = (try? c.decodeIfPresent(String.self, forKey: .targetType)) ?? (try? c.decodeIfPresent(String.self, forKey: .contentType))
    }
}

/// `GET /api/v1/safety/me`.
nonisolated struct SafetyStanding: Decodable, Equatable, Sendable {
    /// Sankce, kterou by přinesl další prohřešek (`hours` nil = bez konce nebo bez zákazu).
    struct NextSanction: Decodable, Equatable, Sendable {
        var type: String
        var hours: Int?
    }

    var activeStrikes: Int
    var restrictions: [SafetyRestriction]
    var strikes: [SafetyStrike]
    var appeals: [SafetyAppeal]
    var nextSanction: NextSanction?
    /// Jak dlouho by platil další prohřešek ve dnech (0 = trvale). Platnost roste s opakováním.
    var strikeExpiryDays: Int?

    /// „1 den“, „7 dní“, „trvale“ pro další prohřešek.
    var nextStrikeValidity: String? {
        guard let days = strikeExpiryDays else { return nil }
        switch days {
        case ...0: return "trvale"
        case 1: return "1 den"
        case 2...4: return "\(days) dny"
        default: return "\(days) dní"
        }
    }

    enum CodingKeys: String, CodingKey { case activeStrikes, restrictions, strikes, appeals, nextSanction, strikeExpiryDays }

    init(activeStrikes: Int = 0, restrictions: [SafetyRestriction] = [], strikes: [SafetyStrike] = [], appeals: [SafetyAppeal] = []) {
        self.activeStrikes = activeStrikes
        self.restrictions = restrictions
        self.strikes = strikes
        self.appeals = appeals
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        activeStrikes = (try? c.decodeIfPresent(Int.self, forKey: .activeStrikes)) ?? 0
        restrictions = (try? c.decodeIfPresent([SafetyRestriction].self, forKey: .restrictions)) ?? []
        strikes = (try? c.decodeIfPresent([SafetyStrike].self, forKey: .strikes)) ?? []
        appeals = (try? c.decodeIfPresent([SafetyAppeal].self, forKey: .appeals)) ?? []
        nextSanction = try? c.decodeIfPresent(NextSanction.self, forKey: .nextSanction)
        strikeExpiryDays = try? c.decodeIfPresent(Int.self, forKey: .strikeExpiryDays)
    }

    /// Omezení, která ještě platí (bez konce, nebo s koncem v budoucnosti).
    func activeRestrictions(now: Date = .now) -> [SafetyRestriction] {
        restrictions.filter { ($0.ends ?? .distantFuture) > now }
    }
}

/// Důvod nahlášení (stejných 9 jako na serveru).
nonisolated enum SafetyReportReason: String, CaseIterable, Identifiable, Hashable, Sendable {
    case spam
    case offensiveLanguage = "offensive_language"
    case harassment
    case hateSpeech = "hate_speech"
    case nudity
    case violence
    case impersonation
    case scam
    case other

    var id: Self { self }
}

/// Co se nahlašuje.
nonisolated enum SafetyReportTarget: Hashable, Sendable {
    case post(String)
    case comment(postID: String, commentID: String)
    case story(String)
    /// `publicId` hráče.
    case profile(String)
    /// `id` zprávy v přímé konverzaci.
    case message(String)
}

/// Stav mého nahlášení.
nonisolated enum SafetyReportStatus: String, Hashable, Sendable {
    case inReview = "in_review"
    case actionTaken = "action_taken"
    case noViolation = "no_violation"
}

/// Moje nahlášení (`GET /api/v1/safety/reports`).
nonisolated struct SafetyReport: Decodable, Identifiable, Equatable, Sendable {
    var reportId: String
    var targetType: String?
    var reason: String?
    var status: SafetyReportStatus
    var createdAt: String?

    var id: String { reportId }
    var reportReason: SafetyReportReason? { reason.flatMap(SafetyReportReason.init(rawValue:)) }

    enum CodingKeys: String, CodingKey { case reportId, id, targetType, reason, status, createdAt }

    init(reportId: String, targetType: String? = nil, reason: String? = nil, status: SafetyReportStatus = .inReview, createdAt: String? = nil) {
        self.reportId = reportId
        self.targetType = targetType
        self.reason = reason
        self.status = status
        self.createdAt = createdAt
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        reportId = SafetyLenient.string(c, .reportId) ?? SafetyLenient.string(c, .id) ?? UUID().uuidString
        targetType = try? c.decodeIfPresent(String.self, forKey: .targetType)
        reason = try? c.decodeIfPresent(String.self, forKey: .reason)
        let raw = (try? c.decodeIfPresent(String.self, forKey: .status)) ?? nil
        status = raw.flatMap { SafetyReportStatus(rawValue: $0.lowercased()) } ?? .inReview
        createdAt = try? c.decodeIfPresent(String.self, forKey: .createdAt)
    }
}

/// `GET /api/v1/safety/guidelines`.
nonisolated struct SafetyGuidelines: Decodable, Equatable, Sendable {
    struct URLs: Decodable, Equatable, Sendable {
        var guidelines: String?
        var terms: String?
        var privacy: String?
    }

    struct Automated: Decodable, Equatable, Sendable {
        var enabled: Bool
        /// Jméno externího poskytovatele kontroly; nil = jen vlastní kontrola Dartiqo.
        var externalProvider: String?

        enum CodingKeys: String, CodingKey { case enabled, externalProvider }

        init(enabled: Bool, externalProvider: String?) {
            self.enabled = enabled
            self.externalProvider = externalProvider
        }

        init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            enabled = (try? c.decodeIfPresent(Bool.self, forKey: .enabled)) ?? true
            let provider = (try? c.decodeIfPresent(String.self, forKey: .externalProvider)) ?? nil
            externalProvider = provider?.trimmingCharacters(in: .whitespaces).isEmpty == false ? provider : nil
        }
    }

    var contactEmail: String?
    var urls: URLs
    var automatedModeration: Automated?

    enum CodingKeys: String, CodingKey { case contactEmail, urls, automatedModeration }

    init(contactEmail: String?, urls: URLs, automatedModeration: Automated?) {
        self.contactEmail = contactEmail
        self.urls = urls
        self.automatedModeration = automatedModeration
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        contactEmail = try? c.decodeIfPresent(String.self, forKey: .contactEmail)
        urls = (try? c.decodeIfPresent(URLs.self, forKey: .urls)) ?? URLs()
        automatedModeration = try? c.decodeIfPresent(Automated.self, forKey: .automatedModeration)
    }

    var guidelinesURL: URL? { urls.guidelines.flatMap(Self.webURL) }
    var termsURL: URL? { urls.terms.flatMap(Self.webURL) }
    var privacyURL: URL? { urls.privacy.flatMap(Self.webURL) }

    /// Jen http(s): Safari view jiné schéma neotevře.
    static func webURL(_ raw: String) -> URL? {
        guard let url = URL(string: raw.trimmingCharacters(in: .whitespaces)), let scheme = url.scheme?.lowercased(), scheme == "https" || scheme == "http" else { return nil }
        return url
    }
}

// MARK: - Pomocné

/// Data ze serveru: ISO 8601 se zlomky i bez, nebo `YYYY-MM-DD HH:MM:SS` (UTC).
nonisolated enum SafetyDate {
    static func parse(_ raw: String?) -> Date? {
        guard let raw = raw?.trimmingCharacters(in: .whitespaces), !raw.isEmpty else { return nil }
        if let date = try? Date(raw, strategy: .iso8601) { return date }
        if let date = try? Date(raw, strategy: Date.ISO8601FormatStyle(includingFractionalSeconds: true)) { return date }
        let sql = DateFormatter()
        sql.locale = Locale(identifier: "en_US_POSIX")
        sql.timeZone = TimeZone(identifier: "UTC")
        sql.dateFormat = "yyyy-MM-dd HH:mm:ss"
        return sql.date(from: raw)
    }
}

/// Id může přijít jako text i jako číslo.
nonisolated enum SafetyLenient {
    static func string<K: CodingKey>(_ c: KeyedDecodingContainer<K>, _ key: K) -> String? {
        if let text = try? c.decodeIfPresent(String.self, forKey: key) { return text }
        if let number = try? c.decodeIfPresent(Int.self, forKey: key) { return String(number) }
        return nil
    }
}
