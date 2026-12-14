import Foundation

// MARK: - Modely Stories (stejné tvary jako SocialStoryService na serveru)

/// Pozadí Story: fotka, video, nebo barevný přechod.
struct SocialStoryBackground: Decodable, Equatable {
    enum Kind: String, Decodable { case photo, video, gradient }

    var kind: Kind
    var gradient: String?
    var width: Int?
    var height: Int?
    var durationMs: Int?
    var hasPoster: Bool
    var mediaUrl: String?
    var posterUrl: String?
}

/// Textová vrstva. Neznámé hodnoty stylu se při dekódování nahradí výchozími.
struct SocialStoryText: Equatable {
    enum Font: String { case classic, bold, mono, serif, rounded }
    enum Background: String { case none, solid, translucent }
    enum Align: String { case left, center, right }

    var text: String
    var font: Font
    /// `#RRGGBB`
    var color: String
    var background: Background
    var align: Align
    var size: Double
    var width: Double
}

/// Vrstva na plátně Story. Souřadnice `x`, `y` jsou 0–1 (střed vrstvy), `rotation` v radiánech.
struct SocialStoryLayer: Decodable, Identifiable, Equatable {
    enum Variant: String { case light, dark, translucent }

    enum Content: Equatable {
        case text(SocialStoryText)
        case mention(username: String, publicId: String)
        case hashtag(String)
        case location(SocialLocation)
        case time(Date)
        case emoji(String)
        case playWithMe
        case match(SocialMatchCard)
        /// Úspěch ze cvičení nebo kariéry.
        case achievement(SocialAchievement)
        /// Rekord (`source == .record`).
        case record(SocialAchievement)
        /// Neznámý typ nebo poškozená data.
        case unsupported(String)
    }

    var id: String
    var x: Double
    var y: Double
    var scale: Double
    var rotation: Double
    var z: Int
    var variant: Variant
    var content: Content

    /// Nálepky Dartiqo: karta zápasu, úspěch, rekord a „Zahraj si se mnou“ (počítají se do limitu 10).
    var isDartiqo: Bool {
        switch content {
        case .match, .achievement, .record, .playWithMe: true
        default: false
        }
    }

    /// Server ukládá variantu všem vrstvám kromě textu a emoji.
    var hasVariant: Bool {
        switch content {
        case .text, .emoji: false
        default: true
        }
    }
}

/// Pravidla pro #hashtag nálepky (stejná jako na serveru: PCRE `[\p{L}\p{N}_]{1,40}` s `/u`, tedy po bodech Unicode).
nonisolated enum SocialStoryHashtag {
    /// Bez úvodního `#`, oříznuté, v NFC a malými písmeny; nil, když neodpovídá `[\p{L}\p{N}_]{1,40}`.
    /// Značky (kombinující znaky) server nepřijme, proto tag, jehož malá písmena je obsahují
    /// (např. „İ“ → „i̇“), je neplatný (nil), ne opravovaný.
    static func normalized(_ raw: String) -> String? {
        var tag = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if tag.hasPrefix("#") { tag.removeFirst() }
        tag = tag.precomposedStringWithCanonicalMapping.lowercased().precomposedStringWithCanonicalMapping
        let scalars = tag.unicodeScalars
        guard (1...40).contains(scalars.count), scalars.allSatisfy(isAllowed) else { return nil }
        return tag
    }

    private static func isAllowed(_ scalar: Unicode.Scalar) -> Bool {
        if scalar == "_" { return true }
        switch scalar.properties.generalCategory {
        case .uppercaseLetter, .lowercaseLetter, .titlecaseLetter, .modifierLetter, .otherLetter,
             .decimalNumber, .letterNumber, .otherNumber: return true
        default: return false
        }
    }
}

struct SocialStory: Decodable, Identifiable, Equatable {
    var id: String
    var author: SocialAuthor
    var mine: Bool
    var createdAt: String
    var expiresAt: String
    var audience: SocialAudience
    var background: SocialStoryBackground
    var layers: [SocialStoryLayer]
    var seen: Bool
    var myReaction: String?
    /// Server ho posílá jen u vlastní Story.
    var viewCount: Int?
    /// Safety Shield: stav kontroly vlastní Story (nil = schválená).
    var moderation: SafetyModeration?

    var created: Date { SocialDate.parse(createdAt) }
    var expires: Date { SocialDate.parse(expiresAt) }

    func isExpired(_ now: Date = .now) -> Bool { expires <= now }

    /// Fotka a přechod 5 s, video jeho délka (nejvýš 15 s; bez délky 5 s).
    var durationSeconds: Double {
        guard background.kind == .video, let ms = background.durationMs else { return 5 }
        return Double(min(ms, 15_000)) / 1000
    }
}

/// Jeden autor v řadě Stories.
struct SocialStoryTrayAuthor: Decodable, Identifiable, Equatable {
    var author: SocialAuthor
    var stories: [SocialStory]
    var allSeen: Bool
    var latestAt: String

    var id: String { author.publicId }
}

struct SocialStoryViewer: Decodable, Identifiable, Equatable {
    var author: SocialAuthor
    var viewedAt: String
    var reaction: String?

    var id: String { author.publicId }
}

/// Poškozený nebo neznámý záznam autora se zahodí sám, ostatní autoři zůstanou.
struct SocialStoryTrayResponse: Decodable {
    var authors: [SocialStoryTrayAuthor]

    private enum CodingKeys: String, CodingKey { case authors }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        authors = try c.decode([Lossy<SocialStoryTrayAuthor>].self, forKey: .authors).compactMap(\.value)
    }
}
struct SocialStoryViewers: Decodable { var viewers: [SocialStoryViewer] }

// MARK: - Tolerantní dekódování

/// `style` a `data` vrstvy. `{}`, `[]`, chybějící klíč i jiný typ znamenají prázdný objekt;
/// každé pole se čte zvlášť, takže jedna špatná hodnota nezahodí ostatní.
fileprivate struct LayerFields: Decodable {
    enum Key: String, CodingKey {
        case text, username, publicId, tag, name, lat, lng, at, emoji
        case font, color, background, align, size, width, variant
    }

    private let container: KeyedDecodingContainer<Key>?
    /// Celý objekt jako karta zápasu nebo úspěch. Čte se hned v `init`: uložený `Decoder` by po
    /// návratu z `init` už ukazoval jinam.
    let matchCard: SocialMatchCard?
    let achievement: SocialAchievement?

    init(from decoder: Decoder) throws {
        container = try? decoder.container(keyedBy: Key.self)
        matchCard = try? SocialMatchCard(from: decoder)
        achievement = try? SocialAchievement(from: decoder)
    }

    private init() { container = nil; matchCard = nil; achievement = nil }
    static let empty = LayerFields()

    func string(_ key: Key) -> String? { (try? container?.decodeIfPresent(String.self, forKey: key)) ?? nil }
    func number(_ key: Key) -> Double? { (try? container?.decodeIfPresent(Double.self, forKey: key)) ?? nil }
}

/// Obalí prvek pole tak, aby jeho chyba neshodila celé pole.
fileprivate struct Lossy<T: Decodable>: Decodable {
    let value: T?
    init(from decoder: Decoder) throws { value = try? T(from: decoder) }
}

extension SocialStoryLayer {
    private enum CodingKeys: String, CodingKey { case id, type, x, y, scale, rotation, z, style, data }

    /// Vrstva bez `id` nebo `type` je poškozená a Story ji přeskočí (viz `SocialStory.init(from:)`).
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let type = try c.decode(String.self, forKey: .type)
        id = try c.decode(String.self, forKey: .id)
        x = (try? c.decodeIfPresent(Double.self, forKey: .x)) ?? 0.5
        y = (try? c.decodeIfPresent(Double.self, forKey: .y)) ?? 0.5
        scale = min(4, max(0.3, (try? c.decodeIfPresent(Double.self, forKey: .scale)) ?? 1))
        rotation = (try? c.decodeIfPresent(Double.self, forKey: .rotation)) ?? 0
        z = (try? c.decodeIfPresent(Int.self, forKey: .z)) ?? 0

        let style = (try? c.decode(LayerFields.self, forKey: .style)) ?? .empty
        let data = (try? c.decode(LayerFields.self, forKey: .data)) ?? .empty
        variant = style.string(.variant).flatMap(Variant.init(rawValue:)) ?? .light
        content = Self.content(type: type, style: style, data: data)
    }

    fileprivate static func content(type: String, style: LayerFields, data: LayerFields) -> Content {
        let broken = Content.unsupported(type)
        switch type {
        case "text":
            guard let text = data.string(.text) else { return broken }
            return .text(SocialStoryText(
                text: text,
                font: style.string(.font).flatMap(SocialStoryText.Font.init(rawValue:)) ?? .classic,
                color: style.string(.color) ?? "#FFFFFF",
                background: style.string(.background).flatMap(SocialStoryText.Background.init(rawValue:)) ?? .none,
                align: style.string(.align).flatMap(SocialStoryText.Align.init(rawValue:)) ?? .center,
                size: min(200, max(16, style.number(.size) ?? 64)),
                width: min(1000, max(200, style.number(.width) ?? 800))
            ))
        case "mention":
            guard let username = data.string(.username), let publicId = data.string(.publicId) else { return broken }
            return .mention(username: username, publicId: publicId)
        case "hashtag":
            guard let tag = data.string(.tag) else { return broken }
            return .hashtag(tag)
        case "location":
            guard let name = data.string(.name) else { return broken }
            return .location(SocialLocation(name: name, lat: data.number(.lat), lng: data.number(.lng)))
        case "time":
            guard let at = data.string(.at) else { return broken }
            return .time(SocialDate.parse(at))
        case "emoji":
            guard let emoji = data.string(.emoji) else { return broken }
            return .emoji(emoji)
        case "playWithMe":
            return .playWithMe
        case "match":
            guard let card = data.matchCard else { return broken }
            return .match(card)
        case "achievement":
            guard let achievement = data.achievement, achievement.source != .record else { return broken }
            return .achievement(achievement)
        case "record":
            guard let record = data.achievement, record.source == .record else { return broken }
            return .record(record)
        default:
            return broken
        }
    }
}

extension SocialStoryTrayAuthor {
    private enum CodingKeys: String, CodingKey { case author, stories, allSeen, latestAt }

    /// Stories se dekódují po jedné: Story s novým druhem pozadí, novým publikem nebo bez povinného
    /// pole se přeskočí, ostatní zůstanou. Autor bez jediné čitelné Story je chyba (z řady vypadne).
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        author = try c.decode(SocialAuthor.self, forKey: .author)
        stories = try c.decode([Lossy<SocialStory>].self, forKey: .stories).compactMap(\.value)
        latestAt = try c.decode(String.self, forKey: .latestAt)
        guard !stories.isEmpty else {
            throw DecodingError.dataCorruptedError(forKey: .stories, in: c, debugDescription: "Autor bez čitelné Story.")
        }
        // Řada `allSeen` stejně přepočítá ze zbylých Stories (`SocialStoryTray.arrange`).
        allSeen = (try? c.decodeIfPresent(Bool.self, forKey: .allSeen)) ?? stories.allSatisfy(\.seen)
    }
}

extension SocialStory {
    private enum CodingKeys: String, CodingKey {
        case id, author, mine, createdAt, expiresAt, audience, background, layers, seen, myReaction, viewCount, moderation
    }

    /// Vrstvy se dekódují po jedné: poškozená vrstva se přeskočí, Story zůstane.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        author = try c.decode(SocialAuthor.self, forKey: .author)
        mine = try c.decode(Bool.self, forKey: .mine)
        createdAt = try c.decode(String.self, forKey: .createdAt)
        expiresAt = try c.decode(String.self, forKey: .expiresAt)
        audience = try c.decode(SocialAudience.self, forKey: .audience)
        background = try c.decode(SocialStoryBackground.self, forKey: .background)
        layers = ((try? c.decodeIfPresent([Lossy<SocialStoryLayer>].self, forKey: .layers)) ?? nil)?.compactMap(\.value) ?? []
        seen = (try? c.decodeIfPresent(Bool.self, forKey: .seen)) ?? false
        myReaction = (try? c.decodeIfPresent(String.self, forKey: .myReaction)) ?? nil
        viewCount = (try? c.decodeIfPresent(Int.self, forKey: .viewCount)) ?? nil
        moderation = (try? c.decodeIfPresent(SafetyModeration.self, forKey: .moderation)) ?? nil
    }
}

// MARK: - API

extension SocialAPI {
    /// Řada Stories: já, kamarádi a lidé, které sleduji (pořadí řeší klient).
    func stories() async throws -> [SocialStoryTrayAuthor] {
        try await request(SocialStoryTrayResponse.self, "api/v1/social/stories", method: "GET").authors
    }

    func viewStory(_ id: String) async throws {
        _ = try await request(OK.self, "api/v1/social/stories/\(id)/view", body: [:])
    }

    func reactStory(_ id: String, emoji: String) async throws {
        _ = try await request(OK.self, "api/v1/social/stories/\(id)/react", body: ["emoji": emoji])
    }

    func storyViewers(_ id: String) async throws -> [SocialStoryViewer] {
        try await request(SocialStoryViewers.self, "api/v1/social/stories/\(id)/viewers", method: "GET").viewers
    }

    func deleteStory(_ id: String) async throws {
        _ = try await request(OK.self, "api/v1/social/stories/\(id)/delete", body: [:])
    }
}

// MARK: - Koncept a nahrání

/// Pozadí rozepsané Story.
nonisolated enum SocialStoryDraftBackground: Equatable, Sendable {
    case gradient(String)
    /// JPEG 1080×1920 (už oříznutý).
    case photo(Data)
    /// Video (≤ 15 000 ms) s náhledem.
    case video(URL, durationMs: Int, poster: Data)
}

/// Rozepsaná Story před nahráním.
nonisolated struct SocialStoryDraft: Equatable, Sendable {
    var background: SocialStoryDraftBackground
    var layers: [SocialStoryLayer]
    /// `.everyone` nebo `.friends` (`.me` se nepoužívá).
    var audience: SocialAudience
}

extension SocialStoryLayer {
    /// Tvar pro upload; nil pro `.unsupported` (do uploadu nejde).
    var uploadJSON: [String: Any]? {
        var style: [String: Any] = [:]
        let type: String
        let data: [String: Any]
        switch content {
        case .text(let t):
            type = "text"
            style = ["font": t.font.rawValue, "color": t.color, "background": t.background.rawValue,
                     "align": t.align.rawValue, "size": t.size, "width": t.width]
            data = ["text": t.text]
        case .mention(let username, let publicId):
            type = "mention"; data = ["username": username, "publicId": publicId]
        case .hashtag(let tag):
            type = "hashtag"; data = ["tag": tag]
        case .location(let place):
            type = "location"
            var d: [String: Any] = ["name": place.name]
            if let lat = place.lat { d["lat"] = lat }
            if let lng = place.lng { d["lng"] = lng }
            data = d
        case .time(let date):
            type = "time"; data = ["at": ISO8601DateFormatter().string(from: date)]
        case .emoji(let emoji):
            type = "emoji"; data = ["emoji": emoji]
        case .playWithMe:
            type = "playWithMe"; data = [:]
        case .match(let card):
            type = "match"; data = SocialAPI.jsonObject(card)
        case .achievement(let achievement):
            type = "achievement"; data = SocialAPI.jsonObject(achievement)
        case .record(let record):
            type = "record"; data = SocialAPI.jsonObject(record)
        case .unsupported:
            return nil
        }
        if hasVariant { style["variant"] = variant.rawValue }
        return ["id": id, "type": type, "v": 1, "x": x, "y": y, "scale": scale, "rotation": rotation,
                "z": z, "style": style, "data": data]
    }
}

private struct StoryResponse: Decodable { var story: SocialStory }

extension SocialAPI {
    /// Pole a soubory multipartu, testovatelné bez sítě. `z` se přečísluje na 0…n-1 podle pořadí `z`.
    nonisolated static func storyUpload(_ draft: SocialStoryDraft) throws -> (fields: [(String, String)], files: [MultipartFile]) {
        let layers = draft.layers.sorted { $0.z < $1.z }
            .compactMap { layer -> [String: Any]? in layer.uploadJSON }
            .enumerated().map { index, json -> [String: Any] in
                var json = json
                json["z"] = index
                return json
            }
        var fields: [(String, String)] = [
            ("audience", draft.audience.rawValue),
            ("layers", String(decoding: try JSONSerialization.data(withJSONObject: layers), as: UTF8.self)),
        ]
        var files: [MultipartFile] = []
        switch draft.background {
        case .gradient(let name):
            fields.append(("background", "gradient"))
            fields.append(("gradient", name))
        case .photo(let data):
            fields.append(("background", "photo"))
            files.append(MultipartFile(name: "media", filename: "story.jpg", mime: "image/jpeg", source: .data(data)))
        case .video(let url, let durationMs, let poster):
            fields.append(("background", "video"))
            fields.append(("durationMs", String(durationMs)))
            guard let size = imageSize(poster) else { throw APIError.server("Náhled videa se nepodařilo přečíst.") }
            fields.append(("width", String(size.width)))
            fields.append(("height", String(size.height)))
            let ext = url.pathExtension.lowercased()
            files.append(MultipartFile(name: "media", filename: "story.\(ext.isEmpty ? "mp4" : ext)",
                                       mime: ext == "mov" ? "video/quicktime" : "video/mp4", source: .file(url)))
            files.append(MultipartFile(name: "poster", filename: "poster.jpg", mime: "image/jpeg", source: .data(poster)))
        }
        return (fields, files)
    }

    /// Nahraje Story pod daným `id` (opakování se stejným `id` je bezpečné).
    func createStory(id: UUID, draft: SocialStoryDraft, progress: (@Sendable (Double) -> Void)? = nil) async throws -> SocialStory {
        let upload = try Self.storyUpload(draft)
        do {
            return try await multipart(StoryResponse.self, "api/v1/social/stories/\(id.uuidString.lowercased())",
                                       fields: upload.fields, files: upload.files, progress: progress).story
        } catch let error as SocialHTTPError where error.status == 404 || error.status == 405 {
            // Starší server Stories nezná (chybí routa); hláška má říct proč.
            throw SocialHTTPError(status: error.status, message: "Server zatím Stories nepodporuje. Aktualizuj server Dartiqo.")
        }
    }
}
