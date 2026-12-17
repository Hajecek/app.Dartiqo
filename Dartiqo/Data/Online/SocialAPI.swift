import Foundation
import ImageIO

// MARK: - Modely Dartiqo Social (stejné tvary jako SocialService na serveru)

struct SocialAuthor: Codable, Equatable, Hashable {
    var publicId: String
    var username: String
    var first: String
    var last: String
    var photo: String?

    var displayName: String {
        let full = "\(first) \(last)".trimmingCharacters(in: .whitespaces)
        return full.isEmpty ? username : full
    }
}

nonisolated enum SocialPostKind: Codable, Hashable, Identifiable {
    case text, photo, moment, match, poll, post, achievement, thisOrThat, quiz, challenge, findOpponent
    /// Výsledek Daily Duelu sdílený ze zpráv (obsah sestaví server).
    case duel
    /// Turnaj z Tournament Hubu (obsah doplní server).
    case tournament
    /// Karta z DARTIQO FANTASY (sestava, výsledek kola, liga, trofej; obsah sestaví server).
    case fantasy
    /// Druh, který tahle verze appky nezná (novější server).
    case unknown(String)

    /// Druhy, které appka umí zobrazit. Posílá se serveru v hlavičce `X-Social-Kinds`.
    static let supported: [SocialPostKind] = [.text, .photo, .moment, .match, .poll, .post, .achievement, .thisOrThat, .quiz, .challenge, .findOpponent, .duel, .tournament, .fantasy]

    init(rawValue: String) {
        self = Self.supported.first { $0.rawValue == rawValue } ?? .unknown(rawValue)
    }

    init(from decoder: Decoder) throws {
        self.init(rawValue: try decoder.singleValueContainer().decode(String.self))
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(rawValue)
    }

    var rawValue: String {
        switch self {
        case .text: "text"
        case .photo: "photo"
        case .moment: "moment"
        case .match: "match"
        case .poll: "poll"
        case .post: "post"
        case .achievement: "achievement"
        case .thisOrThat: "this_or_that"
        case .quiz: "quiz"
        case .challenge: "challenge"
        case .findOpponent: "find_opponent"
        case .duel: "duel"
        case .tournament: "tournament"
        case .fantasy: "fantasy"
        case .unknown(let value): value
        }
    }

    var id: Self { self }

    var title: String {
        switch self {
        case .text: "Text"
        case .photo: "Fotka"
        case .moment: "Moment"
        case .match: "Zápas"
        case .poll: "Anketa"
        case .achievement: "Úspěch"
        case .thisOrThat: "This or That"
        case .quiz: "Kvíz"
        case .challenge: "Výzva"
        case .findOpponent: "Hledám soupeře"
        case .duel: "Daily Duel"
        case .tournament: "Turnaj"
        case .fantasy: "Fantasy"
        case .post, .unknown: "Příspěvek"
        }
    }

    var symbol: String {
        switch self {
        case .text, .post, .unknown: "text.alignleft"
        case .photo: "photo.fill"
        case .moment: "video.fill"
        case .match: "target"
        case .achievement: "trophy.fill"
        case .poll: "chart.bar.xaxis"
        case .thisOrThat: "rectangle.split.2x1.fill"
        case .quiz: "questionmark.circle.fill"
        case .challenge: "flag.checkered"
        case .findOpponent: "person.2.fill"
        case .duel: "target"
        case .tournament: "flag.2.crossed.fill"
        case .fantasy: "shield.lefthalf.filled"
        }
    }
}

/// Úspěch sdílený v příspěvku druhu `achievement`.
nonisolated struct SocialAchievement: Codable, Equatable, Hashable {
    enum Source: String, Codable { case training, career, record }
    var source: Source
    var key: String
    var title: String
    var detail: String?
    var value: String?
    /// `YYYY-MM-DD`.
    var date: String?
    /// Veřejné id kariéry u kariérního úspěchu.
    var careerId: String?
}

/// Výzva v příspěvku druhu `challenge`. Název výzvy je text příspěvku. Výsledky počítá server ze zápasů.
struct SocialChallenge: Codable, Equatable {
    enum Discipline: String, Codable, CaseIterable, Identifiable {
        case average, oneEighties, checkout, legDarts, wins

        var id: Self { self }

        var title: String {
            switch self {
            case .average: "Nejvyšší průměr"
            case .oneEighties: "Počet 180"
            case .checkout: "Nejvyšší zavření"
            case .legDarts: "Nejméně šipek na leg"
            case .wins: "Vyhrané zápasy"
            }
        }

        /// Jednotka u hodnoty (prázdná, když ji hodnota nepotřebuje).
        var unit: String {
            switch self {
            case .average, .checkout: ""
            case .oneEighties: "×"
            case .legDarts: "šipek"
            case .wins: "výher"
            }
        }

        var symbol: String {
            switch self {
            case .average: "chart.line.uptrend.xyaxis"
            case .oneEighties: "flame.fill"
            case .checkout: "checkmark.seal.fill"
            case .legDarts: "bolt.fill"
            case .wins: "trophy.fill"
            }
        }

        /// U `legDarts` vyhrává nejnižší hodnota, jinak nejvyšší.
        var higherIsBetter: Bool { self != .legDarts }

        /// Formát, který se použije, když ho autor nezvolí.
        var defaultFormat: Format {
            switch self {
            case .average, .checkout, .legDarts: .leaderboard
            case .oneEighties, .wins: .goal
            }
        }

        /// Povolený rozsah cíle.
        var goalRange: ClosedRange<Double> {
            switch self {
            case .average: 20...120
            case .oneEighties: 1...500
            case .checkout: 2...170
            case .legDarts: 9...50
            case .wins: 1...200
            }
        }

        /// Průměr má cíl na jedno desetinné místo, ostatní na celé číslo.
        var goalDecimals: Int { self == .average ? 1 : 0 }
    }

    enum Format: String, Codable, CaseIterable, Identifiable {
        case leaderboard, goal

        var id: Self { self }
        var title: String { self == .leaderboard ? "Žebříček" : "Cíl" }
    }

    /// Řádek žebříčku. Hráči bez hodnoty nemají pořadí.
    struct Entry: Codable, Equatable, Identifiable {
        var rank: Int?
        var author: SocialAuthor
        var value: Double?
        var completedAt: String?

        var id: String { author.publicId }
    }

    /// Můj stav ve výzvě (bez autora, jsem to já).
    struct Standing: Codable, Equatable {
        var value: Double?
        var rank: Int?
        var completedAt: String?
    }

    var discipline: Discipline
    var format: Format
    var goal: Double?
    var description: String?
    var startsAt: String
    var endsAt: String
    var ended: Bool
    var participants: Int
    var completed: Int
    var joined: Bool
    var me: Standing?
    var top: [Entry]

    var startDate: Date { SocialDate.parse(startsAt) }
    var endDate: Date { SocialDate.parse(endsAt) }
}

/// Celý žebříček výzvy z `challenge/leaderboard`.
struct SocialChallengeBoard: Decodable, Equatable {
    var entries: [SocialChallenge.Entry]
    var me: SocialChallenge.Standing?
}

/// „Hledám soupeře“ v příspěvku druhu `find_opponent`. Stav domluvy mění jen server.
struct SocialOpponentSearch: Codable, Equatable {
    /// Neznámý stav z novějšího serveru se bere jako uzavřeno (žádné akce).
    enum Status: String, Codable {
        case open, agreed, closed

        init(from decoder: Decoder) throws {
            self = Status(rawValue: try decoder.singleValueContainer().decode(String.self)) ?? .closed
        }
    }

    /// Hráč, který se nabídl (vidí jen autor, a jen u otevřené nabídky).
    struct Applicant: Codable, Equatable, Identifiable {
        var author: SocialAuthor
        /// `offered` nebo `accepted`.
        var status: String

        var id: String { author.publicId }
    }

    var mode: GameMode
    var startingScore: Int?
    var outRule: OutRule?
    var legsToWin: Int
    var setsToWin: Int
    var format: MatchFormat
    var online: Bool
    var levelMin: Int?
    var levelMax: Int?
    /// Termín hry, UTC ISO.
    var at: String
    var status: Status
    /// Kolik hráčů se nabízí.
    var offers: Int
    /// Moje odpověď (`offered`, `withdrawn`, `accepted`, `declined`), nil = neodpověděl jsem.
    var myStatus: String?
    var applicants: [Applicant]
    /// Přijatý soupeř, vidí ho jen autor a on sám.
    var opponent: SocialAuthor?
    /// Kód lobby, vidí ho jen autor a přijatý soupeř (platí 15 minut).
    var lobbyCode: String?

    var date: Date { SocialDate.parse(at) }

    /// Pravidla zápasu pro `GameConfig.summary`.
    var config: GameConfig {
        GameConfig(
            mode: mode, startingScore: startingScore ?? 501, outRule: outRule ?? .double,
            legsToWin: legsToWin, setsToWin: setsToWin, format: format
        )
    }
}

/// Obálka, která nečitelnou hodnotu dekóduje jako nil místo chyby (a chybějící klíč také).
@propertyWrapper
struct LenientDecoded<Value: Codable & Equatable>: Codable, Equatable {
    var wrappedValue: Value?
    init(wrappedValue: Value?) { self.wrappedValue = wrappedValue }
    init(from decoder: Decoder) throws {
        wrappedValue = try? decoder.singleValueContainer().decode(Value.self)
    }
    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(wrappedValue)
    }
}

extension KeyedDecodingContainer {
    func decode<Value>(_ type: LenientDecoded<Value>.Type, forKey key: Key) throws -> LenientDecoded<Value> {
        (try? decodeIfPresent(type, forKey: key)) ?? LenientDecoded(wrappedValue: nil)
    }
}

/// Jedno médium v příspěvku druhu `post` (fotka, video nebo Moment).
struct SocialMedia: Codable, Equatable, Identifiable {
    nonisolated enum Kind: Codable, Hashable {
        case photo, video, moment
        /// Druh média, který tahle verze appky nezná (novější server); karusel ukáže zástupnou dlaždici.
        case unknown(String)

        init(rawValue: String) {
            switch rawValue {
            case "photo": self = .photo
            case "video": self = .video
            case "moment": self = .moment
            default: self = .unknown(rawValue)
            }
        }

        init(from decoder: Decoder) throws {
            self.init(rawValue: try decoder.singleValueContainer().decode(String.self))
        }

        func encode(to encoder: Encoder) throws {
            var container = encoder.singleValueContainer()
            try container.encode(rawValue)
        }

        var rawValue: String {
            switch self {
            case .photo: "photo"
            case .video: "video"
            case .moment: "moment"
            case .unknown(let value): value
            }
        }
    }

    var position: Int
    var type: Kind
    var width: Int?
    var height: Int?
    var durationMs: Int?
    /// Cesta na serveru (`/api/v1/social/posts/{id}/media/0`).
    var url: String?
    var thumbUrl: String?
    var moment: SocialMoment?

    var id: Int { position }
}

/// Místo u příspěvku.
struct SocialLocation: Codable, Equatable {
    var name: String
    var lat: Double?
    var lng: Double?

    var json: [String: Any] {
        var object: [String: Any] = ["name": name]
        if let lat { object["lat"] = lat }
        if let lng { object["lng"] = lng }
        return object
    }
}

/// Zmínka hráče v textu (`@handle`).
struct SocialMention: Codable, Equatable {
    var handle: String
    var publicId: String
}

/// Sdílený Moment: údaje z doby sdílení, video a náhled se stahují zvlášť.
struct SocialMoment: Codable, Equatable {
    var id: String
    var kind: MomentKind
    var matchTitle: String
    var playerName: String
    var leg: Int
    var set: Int?
    var visitInLeg: Int
    var credited: Int
    var remaining: Int
    var darts: [String]
    var score: String
    var duration: Double
    var hasVideo: Bool
    var hasThumbnail: Bool
}

/// Karta dohraného zápasu. Ukládá jen to, co karta ukazuje.
/// Statistiky hráčů a průběh po legech jsou volitelné: starší karty je nemají.
nonisolated struct SocialMatchCard: Codable, Equatable {
    struct Player: Codable, Equatable {
        var name: String
        var score: Int
        var average: Double?
        var winner: Bool
        /// Průměr prvních tří kol každého legu.
        var first9: Double? = nil
        /// Zavření: trefené a hozené šipky na double (jen double out).
        var checkoutHits: Int? = nil
        var checkoutDarts: Int? = nil
        /// Nejvyšší nához a nejvyšší zavření.
        var best: Int? = nil
        var highestCheckout: Int? = nil
        var oneEighties: Int? = nil
        /// Náhozy 140–179 a 100–139.
        var ton40: Int? = nil
        var ton: Int? = nil
        var darts: Int? = nil
        /// Nejméně šipek na vyhraný leg.
        var bestLeg: Int? = nil

        var checkoutRate: Double? {
            guard let checkoutHits, let checkoutDarts, checkoutDarts > 0 else { return nil }
            return Double(checkoutHits) / Double(checkoutDarts)
        }
    }

    /// Jeden leg: kdo ho vyhrál, na kolik šipek a průměry všech hráčů v něm.
    struct Leg: Codable, Equatable {
        var winner: Int?
        var darts: Int?
        var averages: [Double?]
    }

    var id: String?
    var title: String
    var mode: String
    var playedAt: String?
    var scoreLabel: String
    var players: [Player]
    var highestCheckout: Int?
    var oneEighties: Int
    /// „Double out“ apod.
    var detail: String? = nil
    /// Délka zápasu v sekundách.
    var duration: Int? = nil
    var legs: [Leg]? = nil
}

/// Fotka možnosti This or That.
struct SocialPollPhoto: Codable, Equatable, Hashable {
    var url: String
    var width: Int?
    var height: Int?
}

/// Hlasování v příspěvku (anketa, kvíz, This or That). Otázka je text příspěvku.
struct SocialPoll: Codable, Equatable {
    /// Jaké hlasování to je. Neznámá hodnota z novějšího serveru se bere jako anketa.
    enum Mode: String, Codable {
        case poll, thisOrThat = "this_or_that", quiz

        init(from decoder: Decoder) throws {
            self = Mode(rawValue: try decoder.singleValueContainer().decode(String.self)) ?? .poll
        }
    }

    struct Option: Codable, Equatable, Identifiable {
        var id: Int
        var label: String
        var votes: Int
        /// Fotka možnosti (jen This or That).
        var photo: SocialPollPhoto? = nil
    }

    var options: [Option]
    /// Kolik hráčů hlasovalo (u více odpovědí se liší od součtu hlasů).
    var voters: Int
    var myVotes: [Int]
    var multiple: Bool
    var anonymous: Bool
    var changeable: Bool
    /// Konec hlasování, nil = bez konce (kvíz a This or That).
    var closesAt: String?
    var closed: Bool
    var mode: Mode = .poll
    /// Správná odpověď kvízu. Server ji pošle jen autorovi, hráči, který hlasoval, a po konci.
    var correctOptionId: Int?
    var explanation: String?
    /// Kvíz, u kterého server zatím neukazuje výsledky (hlasy jsou 0, správná odpověď chybí).
    var resultsHidden = false

    var voted: Bool { !myVotes.isEmpty }
    var closeDate: Date? { closesAt.map(SocialDate.parse) }
    /// Skončilo hlasování? Bez konce jen když ho server uzavřel.
    func isOver(_ now: Date = .now) -> Bool { closed || closeDate.map { $0 <= now } ?? false }

    /// Podíl hlasujících, kteří odpověď vybrali (0…1).
    func share(_ option: Option) -> Double {
        voters > 0 ? Double(option.votes) / Double(voters) : 0
    }

    /// Lokální hlas, než odpoví server.
    mutating func apply(_ chosen: [Int]) {
        let before = Set(myVotes)
        let after = Set(chosen)
        for index in options.indices {
            let id = options[index].id
            if before.contains(id) && !after.contains(id) { options[index].votes = max(0, options[index].votes - 1) }
            if !before.contains(id) && after.contains(id) { options[index].votes += 1 }
        }
        voters = max(0, voters + (after.isEmpty ? 0 : 1) - (before.isEmpty ? 0 : 1))
        myVotes = chosen
    }
}

extension SocialPoll {
    private enum CodingKeys: String, CodingKey {
        case options, voters, myVotes, multiple, anonymous, changeable, closesAt, closed, mode, correctOptionId, explanation, resultsHidden
    }

    /// Starší odpověď (fáze 1) nemá `mode`, `correctOptionId`, `explanation` ani `resultsHidden`.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        options = try c.decode([Option].self, forKey: .options)
        voters = try c.decode(Int.self, forKey: .voters)
        myVotes = try c.decode([Int].self, forKey: .myVotes)
        multiple = try c.decode(Bool.self, forKey: .multiple)
        anonymous = try c.decode(Bool.self, forKey: .anonymous)
        changeable = try c.decode(Bool.self, forKey: .changeable)
        closesAt = try c.decodeIfPresent(String.self, forKey: .closesAt)
        closed = try c.decode(Bool.self, forKey: .closed)
        mode = try c.decodeIfPresent(Mode.self, forKey: .mode) ?? .poll
        correctOptionId = try c.decodeIfPresent(Int.self, forKey: .correctOptionId)
        explanation = try c.decodeIfPresent(String.self, forKey: .explanation)
        resultsHidden = try c.decodeIfPresent(Bool.self, forKey: .resultsHidden) ?? false
    }
}

/// Nová anketa z editoru.
struct SocialPollDraft: Equatable, Codable {
    /// Nabídka délky hlasování (hodiny) a jak se jmenuje.
    static let durations: [(hours: Int, title: String)] = [(1, "1 h"), (6, "6 h"), (24, "1 den"), (72, "3 dny"), (168, "7 dní")]
    static let maxOptions = 6
    static let optionLimit = 80

    var options = ["", ""]
    var hours = 24
    var multiple = false
    var anonymous = false
    var changeable = true

    var filled: [String] {
        options.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
    }

    /// Aspoň dvě různé, ne moc dlouhé odpovědi.
    var isValid: Bool {
        let list = filled
        return list.count >= 2 && Set(list.map { $0.lowercased() }).count == list.count && list.allSatisfy { $0.count <= Self.optionLimit }
    }
}

/// Nový kvíz z editoru. Délku nabízí `SocialPollDraft.durations`, nil = bez konce.
struct SocialQuizDraft: Equatable, Codable {
    static let maxOptions = 4
    static let explanationLimit = 280

    var options = ["", ""]
    /// Index správné odpovědi v `options`.
    var correct: Int?
    var explanation = ""
    var hours: Int? = nil

    private static func clean(_ text: String) -> String { text.trimmingCharacters(in: .whitespacesAndNewlines) }

    var filled: [String] { options.map(Self.clean).filter { !$0.isEmpty } }

    /// Index správné odpovědi ve vyplněných odpovědích (to se posílá serveru).
    var filledCorrect: Int? {
        guard let correct, options.indices.contains(correct), !Self.clean(options[correct]).isEmpty else { return nil }
        return options[..<correct].filter { !Self.clean($0).isEmpty }.count
    }

    /// 2–4 různé odpovědi do 80 znaků, označená správná a vysvětlení do 280 znaků.
    var isValid: Bool {
        let list = filled
        return (2...Self.maxOptions).contains(list.count)
            && Set(list.map { $0.lowercased() }).count == list.count
            && list.allSatisfy { $0.count <= SocialPollDraft.optionLimit }
            && filledCorrect != nil
            && Self.clean(explanation).count <= Self.explanationLimit
    }
}

/// Nový This or That z editoru: dvě možnosti, každá s volitelnou fotkou. Délka nil = bez konce.
struct SocialThisOrThatDraft: Equatable, Codable {
    var labels = ["", ""]
    /// JPEG fotky možností. Do JSONu konceptu nejdou, koncept je ukládá jako soubory.
    var photos: [Data?] = [nil, nil]
    var hours: Int? = nil

    private enum CodingKeys: String, CodingKey { case labels, hours }

    var trimmed: [String] { labels.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) } }

    /// Oba popisky 1–80 znaků a navzájem různé.
    var isValid: Bool {
        let list = trimmed
        return list.count == 2
            && list.allSatisfy { !$0.isEmpty && $0.count <= SocialPollDraft.optionLimit }
            && list[0].lowercased() != list[1].lowercased()
    }
}

/// Nová výzva z editoru. Název je text příspěvku.
struct SocialChallengeDraft: Equatable, Codable {
    static let days = [1, 3, 7, 14, 30]
    static let descriptionLimit = 500
    static let maxStartDays = 30

    var discipline: SocialChallenge.Discipline = .average
    /// nil = výchozí formát disciplíny.
    var format: SocialChallenge.Format?
    var goal: Double?
    /// nil = začne hned.
    var startsAt: Date?
    var days = 7
    var description = ""

    var effectiveFormat: SocialChallenge.Format { format ?? discipline.defaultFormat }

    /// Cíl zaokrouhlený stejně jako na serveru (průměr na desetiny, ostatní na celé číslo).
    var roundedGoal: Double? {
        guard let goal else { return nil }
        let scale = pow(10, Double(discipline.goalDecimals))
        return (goal * scale).rounded() / scale
    }

    var trimmedDescription: String { description.trimmingCharacters(in: .whitespacesAndNewlines) }

    func isValid(now: Date = .now) -> Bool {
        if effectiveFormat == .goal {
            guard let goal = roundedGoal, discipline.goalRange.contains(goal) else { return false }
        }
        if let startsAt, startsAt > now.addingTimeInterval(Double(Self.maxStartDays) * 86_400) { return false }
        return Self.days.contains(days) && trimmedDescription.count <= Self.descriptionLimit
    }

    var isValid: Bool { isValid() }
}

/// Nové „Hledám soupeře“ z editoru. Text je text příspěvku (volitelný).
struct SocialOpponentDraft: Equatable, Codable {
    static let startingScores = [301, 501, 701]
    static let levelRange = 0...180
    static let maxDays = 60
    /// Termín smí být o kolik minut v minulosti (stejná tolerance jako na serveru).
    static let pastToleranceMinutes = 5

    var mode: GameMode = .x01
    var startingScore = 501
    var outRule: OutRule = .double
    var legsToWin = 3
    var setsToWin = 1
    var format: MatchFormat = .firstTo
    var online = false
    var levelMin: Int?
    var levelMax: Int?
    var at: Date = Self.defaultAt()

    /// Dnes v 19:00, a pokud už je po 19:00, tak zítra v 19:00.
    static func defaultAt(now: Date = .now, calendar: Calendar = .current) -> Date {
        let today = calendar.date(bySettingHour: 19, minute: 0, second: 0, of: now) ?? now
        return today > now ? today : (calendar.date(byAdding: .day, value: 1, to: today) ?? today)
    }

    func isValid(now: Date = .now) -> Bool {
        if online && mode != .x01 { return false }
        if mode == .x01 && !Self.startingScores.contains(startingScore) { return false }
        guard (1...15).contains(legsToWin), (1...11).contains(setsToWin) else { return false }
        for level in [levelMin, levelMax] {
            if let level, !Self.levelRange.contains(level) { return false }
        }
        if let levelMin, let levelMax, levelMin > levelMax { return false }
        return at >= now.addingTimeInterval(-Double(Self.pastToleranceMinutes) * 60)
            && at <= now.addingTimeInterval(Double(Self.maxDays) * 86_400)
    }

    var isValid: Bool { isValid() }
}

/// Kdo hlasoval pro jednu odpověď.
struct SocialPollVoters: Decodable, Identifiable {
    var optionId: Int
    var voters: [SocialAuthor]
    var id: Int { optionId }
}

struct SocialPhotoSize: Codable, Equatable {
    var width: Int
    var height: Int

    var aspect: CGFloat { height > 0 ? CGFloat(width) / CGFloat(height) : 1 }
}

struct SocialPost: Codable, Identifiable, Equatable {
    var id: String
    var cursor: Int
    var kind: SocialPostKind
    var body: String
    var createdAt: String
    var author: SocialAuthor
    var mine: Bool
    var hidden: Bool
    var likes: Int
    var comments: Int
    var liked: Bool
    /// Můj lajk nese selfie. Starší odpověď klíč nemá.
    var myReaction: Bool?
    /// Posledních pár selfie reakcí.
    var reactions: [SocialReaction]?
    /// Moje emoji u lajku (❤️ je klasický lajk), nil bez lajku.
    var myEmoji: String?
    /// Nejčastější emoji u příspěvku.
    var emojis: [String]?
    var reposts: Int?
    var reposted: Bool?
    var bookmarked: Bool?
    var moment: SocialMoment?
    var match: SocialMatchCard?
    /// Nečitelný úspěch (neznámý zdroj, chybějící pole) se dekóduje jako nil, ať nespadne celý feed.
    @LenientDecoded var achievement: SocialAchievement?
    /// Nečitelná výzva nebo hledání soupeře se dekóduje jako nil.
    @LenientDecoded var challenge: SocialChallenge?
    @LenientDecoded var opponent: SocialOpponentSearch?
    /// Výsledek Daily Duelu (`duel`).
    @LenientDecoded var duel: SocialDuelPost?
    /// Sdílený turnaj (`tournament`).
    @LenientDecoded var tournament: SocialTournamentShare?
    /// Sdílená fantasy karta (`fantasy`).
    @LenientDecoded var fantasy: FantasyShareCard?
    var photo: SocialPhotoSize?
    var poll: SocialPoll?
    /// Pro koho příspěvek je. Starší server klíč neposílá (= všichni).
    var audience: SocialAudience?
    var commentPolicy: SocialCommentPolicy?
    var canComment: Bool?
    var canRepost: Bool?
    /// Média příspěvku druhu `post`. Starší server klíč neposílá.
    var media: [SocialMedia]?
    var location: SocialLocation?
    var mentions: [SocialMention]?
    /// Kdy autor příspěvek naposledy upravil (ISO), nil = neupravený.
    var editedAt: String?
    /// Co smí autor upravit (`body`, `location`, `audience`, `comments`). Jen u vlastních.
    var editable: [String]?
    /// Safety Shield: stav kontroly. Jen autorovi a jen když příspěvek není schválený.
    var moderation: SafetyModeration?

    var date: Date { SocialDate.parse(createdAt) }
}

/// Pro koho je příspěvek.
enum SocialAudience: String, Codable, CaseIterable, Identifiable, Hashable {
    case everyone, friends, me

    var id: Self { self }

    var title: String {
        switch self {
        case .everyone: "Všichni hráči"
        case .friends: "Kamarádi"
        case .me: "Jen já"
        }
    }

    var detail: String {
        switch self {
        case .everyone: "Uvidí ho každý v Dartiqo. Jde sdílet dál."
        case .friends: "Jen tví kamarádi. Dál sdílet nejde."
        case .me: "Soukromá poznámka, uvidíš ho jen ty."
        }
    }

    var icon: String {
        switch self {
        case .everyone: "globe.europe.africa.fill"
        case .friends: "person.2.fill"
        case .me: "lock.fill"
        }
    }
}

/// Kdo smí komentovat. Autor může vždy.
enum SocialCommentPolicy: String, Codable, CaseIterable, Identifiable, Hashable {
    case everyone, friends, off

    var id: Self { self }

    var title: String {
        switch self {
        case .everyone: "Všichni"
        case .friends: "Kamarádi"
        case .off: "Nikdo"
        }
    }

    var icon: String {
        switch self {
        case .everyone: "bubble.left.and.bubble.right.fill"
        case .friends: "person.2.fill"
        case .off: "bubble.left.and.exclamationmark.bubble.right.fill"
        }
    }

    /// Co uvidí ten, kdo komentovat nesmí.
    var blockedHint: String {
        switch self {
        case .everyone: ""
        case .friends: "Komentovat můžou jen kamarádi autora."
        case .off: "Autor komentáře vypnul."
        }
    }
}

/// Moje nastavení soukromí na Social.
struct SocialPrivacySettings: Codable, Equatable {
    var audience: SocialAudience
    var comments: SocialCommentPolicy
    /// Smí ostatní moje příspěvky sdílet dál.
    var reposts: Bool
    /// Soukromý profil (z hlavního účtu, mění se přes /me).
    var privateProfile: Bool?
    /// Ukazovat ve zprávách, kdy jsem naposledy aktivní. Starší server pole neposílá (= zapnuto).
    var activity: Bool?

    var showsActivity: Bool {
        get { activity ?? true }
        set { activity = newValue }
    }

    static let standard = SocialPrivacySettings(audience: .everyone, comments: .everyone, reposts: true, privateProfile: false, activity: true)
}

/// Selfie reakce v náhledu příspěvku. `photoKey` se mění s každou novou fotkou.
struct SocialReaction: Codable, Equatable, Hashable {
    var author: SocialAuthor
    var photoKey: String
}

/// Jeden lajk v seznamu „Kdo reagoval“.
struct SocialReactionEntry: Codable, Equatable, Identifiable {
    var author: SocialAuthor
    var hasPhoto: Bool
    var photoKey: String?
    var emoji: String?
    var mine: Bool
    var at: String

    var id: String { author.publicId }
}

/// Upozornění: kdo dal lajk, okomentoval, odpověděl, sdílel, začal sledovat nebo zmínil.
struct SocialNotification: Decodable, Identifiable, Equatable {
    enum Kind: String, Decodable {
        case like, comment, reply, repost, follow, mention
        case commentLike = "comment_like"
        case unknown

        init(from decoder: Decoder) throws {
            self = Kind(rawValue: try decoder.singleValueContainer().decode(String.self)) ?? .unknown
        }
    }

    var id: String
    var type: Kind
    var actor: SocialAuthor
    var postId: String?
    var postKind: String?
    var postPreview: String?
    var commentId: String?
    var commentPreview: String?
    var emoji: String?
    var hasPhoto: Bool
    var unread: Bool
    var at: String

    var date: Date { SocialDate.parse(at) }
}

/// Hlavička profilu: počty, bio a vztah diváka k hráči.
struct SocialProfile: Decodable, Equatable {
    var author: SocialAuthor
    var bio: String
    var mine: Bool
    /// Divák profil nevidí (soukromý a nejsou kamarádi).
    var `private`: Bool
    var privateProfile: Bool
    var friend: Bool
    var isFollowing: Bool
    var followsMe: Bool
    var posts: Int
    var likes: Int
    var followers: Int
    var following: Int
}

/// Řádek v seznamu sledujících / sledovaných.
struct SocialFollowUser: Decodable, Identifiable, Equatable {
    var author: SocialAuthor
    var mine: Bool
    var following: Bool
    var id: String { author.publicId }
}

/// Komentář hráče i s příspěvkem, ke kterému patří (záložka Odpovědi).
struct SocialReply: Decodable, Identifiable, Equatable {
    var cursor: Int
    var comment: SocialComment
    var post: SocialPost
    var id: String { comment.id }
}

struct SocialComment: Codable, Identifiable, Equatable {
    var id: String
    var body: String
    var createdAt: String
    var author: SocialAuthor
    var mine: Bool
    var canDelete: Bool
    var hidden: Bool
    /// Odpověď nese id hlavního komentáře vlákna. Starší server klíč neposílá.
    var parentId: String?
    var likes: Int?
    var liked: Bool?
    /// Safety Shield: stav kontroly. Jen autorovi a jen když komentář není schválený.
    var moderation: SafetyModeration?

    var date: Date { SocialDate.parse(createdAt) }
}

/// Důvod nahlášení příspěvku nebo komentáře: stejných 9 důvodů jako Safety Shield
/// (server přijímá i staré `abuse` a `inappropriate`, appka je už neposílá).
typealias SocialReportReason = SafetyReportReason

extension SafetyReportReason {
    var title: String { SafetyText.report(self) }
}

/// Co se posílá při vytvoření příspěvku.
struct SocialDraft {
    var kind: SocialPostKind
    var body: String
    var momentID: UUID?
    var match: SocialMatchCard?
    var achievement: SocialAchievement?
    var poll: SocialPollDraft?
    var quiz: SocialQuizDraft?
    var thisOrThat: SocialThisOrThatDraft?
    var challenge: SocialChallengeDraft?
    var opponent: SocialOpponentDraft?
    /// Odkaz na fantasy kartu (`kind`, id); obsah doplní server z dat autora.
    var fantasy: [String: Any]?
    var audience: SocialAudience = .everyone
    var comments: SocialCommentPolicy = .everyone
    /// JPEG fotky u druhu photo (jde jako pole `photo`). Když jsou `media`, nepoužije se.
    var photo: Data?
    /// Média v pořadí, jak je hráč seřadil.
    var media: [SocialDraftMedia] = []
    var location: SocialLocation?
}

/// Médium v rozepsaném příspěvku.
nonisolated enum SocialDraftMedia: Sendable, Equatable {
    /// JPEG.
    case photo(Data)
    /// Video v souboru, `poster` je JPEG náhled (z něj se berou i rozměry videa).
    case video(URL, durationMs: Int, poster: Data)
    case moment(UUID)
}

enum SocialDate {
    private static let iso = ISO8601DateFormatter()

    static func parse(_ value: String) -> Date { iso.date(from: value) ?? .now }

    /// UTC ISO s `Z` na konci a bez zlomků sekund (server zónu bez `Z` čte nespolehlivě).
    static func iso(_ date: Date) -> String { iso.string(from: date) }

    /// „teď“, „před 5 min“, „před 3 h“, „včera“, pak datum.
    /// Jak často se přepočítají časy na obrazovce („před 3 min“, „zbývá 2 h“).
    static let tick: TimeInterval = 15

    static func relative(_ date: Date, now: Date = .now) -> String {
        let seconds = max(0, now.timeIntervalSince(date))
        if seconds < 60 { return "teď" }
        if seconds < 3600 { return "před \(Int(seconds / 60)) min" }
        if seconds < 86_400 { return "před \(Int(seconds / 3600)) h" }
        let calendar = Calendar.current
        if calendar.isDateInYesterday(date) { return "včera" }
        if seconds < 7 * 86_400 { return "před \(Int(seconds / 86_400)) dny" }
        return date.formatted(.dateTime.day().month(.abbreviated).year(calendar.isDate(date, equalTo: now, toGranularity: .year) ? .omitted : .defaultDigits))
    }
}

// MARK: - Klient

/// Klient Dartiqo Social (`/api/v1/social`). Stejný Bearer token jako zbytek Dartiqo.
struct SocialAPI {
    var baseURL: URL
    var token: String

    init(baseURL: URL, token: String) {
        self.baseURL = baseURL
        self.token = token
    }

    @MainActor init?(account: DartiqoAccount? = nil) {
        guard let api = (account ?? .shared).api, let token = api.token else { return nil }
        baseURL = api.baseURL
        self.token = token
        #if DEBUG
        // Vývoj: Social může běžet na jiném lokálním serveru než zbytek webu (stejná DB, stejný token).
        if let override = ProcessInfo.processInfo.environment["DARTIQO_SOCIAL_SERVER"], let url = URL(string: override) {
            baseURL = url
        }
        #endif
    }

    struct FeedPage: Decodable {
        var posts: [SocialPost]
        var nextCursor: Int?
        var author: SocialAuthor?
        var `private`: Bool?
    }

    func feed(friendsOnly: Bool, before: Int?) async throws -> FeedPage {
        var query = [URLQueryItem(name: "scope", value: friendsOnly ? "friends" : "all")]
        if let before { query.append(URLQueryItem(name: "before", value: String(before))) }
        return try await request(FeedPage.self, "api/v1/social/feed", method: "GET", query: query)
    }

    /// Příspěvky hráče, nebo s `reposts` to, co sdílel.
    func posts(of publicId: String, before: Int?, reposts: Bool = false) async throws -> FeedPage {
        var query = before.map { [URLQueryItem(name: "before", value: String($0))] } ?? []
        if reposts { query.append(URLQueryItem(name: "tab", value: "reposts")) }
        return try await request(FeedPage.self, "api/v1/social/users/\(publicId)/posts", method: "GET", query: query)
    }

    // MARK: Profil a sledování

    private struct ProfileResponse: Decodable { var profile: SocialProfile }

    func profile(of publicId: String) async throws -> SocialProfile {
        try await request(ProfileResponse.self, "api/v1/social/users/\(publicId)/profile", method: "GET").profile
    }

    struct FollowResult: Decodable { var isFollowing: Bool; var followers: Int }

    func setFollow(_ publicId: String, on: Bool) async throws -> FollowResult {
        try await request(FollowResult.self, "api/v1/social/users/\(publicId)/\(on ? "follow" : "unfollow")", body: [:])
    }

    struct FollowPage: Decodable { var users: [SocialFollowUser]; var `private`: Bool }

    func followList(of publicId: String, followers: Bool) async throws -> FollowPage {
        try await request(FollowPage.self, "api/v1/social/users/\(publicId)/\(followers ? "followers" : "following")", method: "GET")
    }

    struct RepliesPage: Decodable { var replies: [SocialReply]; var nextCursor: Int?; var `private`: Bool }

    func replies(of publicId: String, before: Int?) async throws -> RepliesPage {
        let query = before.map { [URLQueryItem(name: "before", value: String($0))] } ?? []
        return try await request(RepliesPage.self, "api/v1/social/users/\(publicId)/replies", method: "GET", query: query)
    }

    struct BioResult: Decodable {
        var bio: String
        /// Safety Shield: nové bio čeká na kontrolu (nil = schválené).
        var moderation: SafetyModeration?
    }

    /// Uloží bio. Nové bio se ukáže ostatním až po schválení (`moderation`).
    func saveBio(_ bio: String) async throws -> BioResult {
        try await request(BioResult.self, "api/v1/social/profile", body: ["bio": bio])
    }

    /// Model jako JSON objekt (kódování karet zápasu a úspěchů pro příspěvky i Stories).
    nonisolated static func jsonObject<T: Encodable>(_ value: T) -> [String: Any] {
        (try? JSONEncoder().encode(value)).flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: Any] } ?? [:]
    }

    /// Pole těla pro vytvoření příspěvku (bez fotky, médií a místa).
    static func createFields(_ draft: SocialDraft) -> [String: Any] {
        var fields: [String: Any] = [
            "kind": draft.kind.rawValue, "body": draft.body,
            "audience": draft.audience.rawValue, "comments": draft.comments.rawValue
        ]
        if let momentID = draft.momentID { fields["momentId"] = momentID.uuidString.lowercased() }
        if let fantasy = draft.fantasy { fields["fantasy"] = fantasy }
        if let match = draft.match, case let object = jsonObject(match) {
            fields["match"] = object
        }
        if let achievement = draft.achievement, case let object = jsonObject(achievement) {
            fields["achievement"] = object
        }
        if let poll = draft.poll {
            fields["poll"] = [
                "options": poll.filled,
                "hours": poll.hours,
                "multiple": poll.multiple,
                "anonymous": poll.anonymous,
                "changeable": poll.changeable
            ] as [String: Any]
        }
        if let quiz = draft.quiz {
            var object: [String: Any] = ["options": quiz.filled]
            if let correct = quiz.filledCorrect { object["correct"] = correct }
            let explanation = quiz.explanation.trimmingCharacters(in: .whitespacesAndNewlines)
            if !explanation.isEmpty { object["explanation"] = explanation }
            if let hours = quiz.hours { object["hours"] = hours }
            fields["quiz"] = object
        }
        if let thisOrThat = draft.thisOrThat {
            var object: [String: Any] = ["options": thisOrThat.trimmed.map { ["label": $0] }]
            if let hours = thisOrThat.hours { object["hours"] = hours }
            fields["thisOrThat"] = object
        }
        if let challenge = draft.challenge {
            var object: [String: Any] = [
                "discipline": challenge.discipline.rawValue, "format": challenge.effectiveFormat.rawValue, "days": challenge.days
            ]
            if challenge.effectiveFormat == .goal, let goal = challenge.roundedGoal { object["goal"] = goal }
            if let startsAt = challenge.startsAt { object["startsAt"] = SocialDate.iso(startsAt) }
            if !challenge.trimmedDescription.isEmpty { object["description"] = challenge.trimmedDescription }
            fields["challenge"] = object
        }
        if let opponent = draft.opponent {
            var object: [String: Any] = [
                "mode": opponent.mode.rawValue, "legsToWin": opponent.legsToWin, "setsToWin": opponent.setsToWin,
                "format": opponent.format.rawValue, "online": opponent.online, "at": SocialDate.iso(opponent.at)
            ]
            if opponent.mode == .x01 {
                object["startingScore"] = opponent.startingScore
                object["outRule"] = opponent.outRule.rawValue
            }
            if let levelMin = opponent.levelMin { object["levelMin"] = levelMin }
            if let levelMax = opponent.levelMax { object["levelMax"] = levelMax }
            fields["opponent"] = object
        }
        return fields
    }

    /// Fotky This or That pro multipart: `mediaMeta` `{type: photo, option: i}` a soubory `media[]` ve stejném pořadí.
    nonisolated static func thisOrThatUpload(_ draft: SocialThisOrThatDraft) -> (meta: [[String: Any]], files: [MultipartFile]) {
        var meta: [[String: Any]] = []
        var files: [MultipartFile] = []
        for (index, photo) in draft.photos.enumerated() {
            guard let photo else { continue }
            meta.append(["type": "photo", "option": index])
            files.append(MultipartFile(name: "media[]", filename: "option-\(index).jpg", mime: "image/jpeg", source: .data(photo)))
        }
        return (meta, files)
    }

    /// Vytvoří příspěvek. Fotka a média jdou jako multipart, ostatní jako JSON.
    /// `progress` hlásí podíl odeslaného těla multipartu (0…1), volá se mimo hlavní vlákno.
    func create(id: UUID, draft: SocialDraft, progress: (@Sendable (Double) -> Void)? = nil) async throws -> SocialPost {
        var fields = Self.createFields(draft)
        let path = "api/v1/social/posts/\(id.uuidString.lowercased())"
        if let thisOrThat = draft.thisOrThat, thisOrThat.photos.contains(where: { $0 != nil }) {
            let upload = Self.thisOrThatUpload(thisOrThat)
            var form = Self.formFields(fields)
            form.append(("mediaMeta", try Self.jsonString(upload.meta)))
            if let location = draft.location { form.append(("location", try Self.jsonString(location.json))) }
            return try await multipart(PostResponse.self, path, fields: form, files: upload.files, progress: progress).post
        }
        if !draft.media.isEmpty {
            var form = Self.formFields(fields)
            if let location = draft.location { form.append(("location", try Self.jsonString(location.json))) }
            return try await multipart(PostResponse.self, path, fields: form, media: draft.media, progress: progress).post
        }
        if let photo = draft.photo {
            var form = Self.formFields(fields)
            if let location = draft.location { form.append(("location", try Self.jsonString(location.json))) }
            return try await multipart(PostResponse.self, path, fields: form, files: [MultipartFile(name: "photo", filename: "photo.jpg", mime: "image/jpeg", source: .data(photo))], progress: progress).post
        }
        if let location = draft.location { fields["location"] = location.json }
        return try await request(PostResponse.self, path, body: fields).post
    }

    /// Úprava vlastního příspěvku. Pole s nil se nemění; `location: .some(nil)` místo smaže.
    func edit(id: String, body: String?, location: SocialLocation??, audience: SocialAudience?, comments: SocialCommentPolicy?) async throws -> SocialPost {
        try await request(PostResponse.self, "api/v1/social/posts/\(id)/edit", body: Self.editBody(body: body, location: location, audience: audience, comments: comments)).post
    }

    /// Tělo požadavku na úpravu. Vnější nil = klíč chybí, `.some(nil)` = JSON null.
    static func editBody(body: String?, location: SocialLocation??, audience: SocialAudience?, comments: SocialCommentPolicy?) -> [String: Any] {
        var fields: [String: Any] = [:]
        if let body { fields["body"] = body }
        if let location { fields["location"] = location.map { $0.json as Any } ?? NSNull() }
        if let audience { fields["audience"] = audience.rawValue }
        if let comments { fields["comments"] = comments.rawValue }
        return fields
    }

    private struct UsersResponse: Decodable { var users: [SocialAuthor] }

    /// Hledání hráčů (pro zmínky `@`).
    func searchUsers(_ q: String) async throws -> [SocialAuthor] {
        try await request(UsersResponse.self, "api/v1/social/users/search", method: "GET", query: [URLQueryItem(name: "q", value: q)]).users
    }

    /// Příspěvky s hashtagem (bez `#`).
    func tagFeed(_ tag: String, before: Int?) async throws -> FeedPage {
        let clean = tag.replacingOccurrences(of: "/", with: "")
        let query = before.map { [URLQueryItem(name: "before", value: String($0))] } ?? []
        return try await request(FeedPage.self, "api/v1/social/tags/\(clean)/posts", method: "GET", query: query)
    }

    // MARK: Média k nahrání

    nonisolated struct MultipartFile: Sendable {
        enum Source: Sendable { case data(Data), file(URL) }
        var name: String
        var filename: String
        var mime: String
        var source: Source
    }

    /// `mediaMeta` a soubory pro multipart. Fotky a videa jdou do `media[]` ve stejném pořadí
    /// jako jejich položky v `mediaMeta` (Moment soubor nemá), náhledy videí do `posters[]`.
    nonisolated static func mediaUpload(_ media: [SocialDraftMedia]) -> (meta: [[String: Any]], files: [MultipartFile]) {
        var meta: [[String: Any]] = []
        var files: [MultipartFile] = []
        var posters: [MultipartFile] = []
        for (index, item) in media.enumerated() {
            switch item {
            case .photo(let data):
                var entry: [String: Any] = ["type": "photo"]
                if let size = imageSize(data) { entry["width"] = size.width; entry["height"] = size.height }
                meta.append(entry)
                files.append(MultipartFile(name: "media[]", filename: "photo-\(index).jpg", mime: "image/jpeg", source: .data(data)))
            case .video(let url, let durationMs, let poster):
                var entry: [String: Any] = ["type": "video", "durationMs": durationMs, "poster": true]
                // Rozměry videa bereme z náhledu (snímek z videa, stejné rozměry).
                if let size = imageSize(poster) { entry["width"] = size.width; entry["height"] = size.height }
                meta.append(entry)
                posters.append(MultipartFile(name: "posters[]", filename: "poster-\(index).jpg", mime: "image/jpeg", source: .data(poster)))
                let ext = url.pathExtension.lowercased()
                let mime = ext == "mov" ? "video/quicktime" : "video/mp4"
                files.append(MultipartFile(name: "media[]", filename: "video-\(index).\(ext.isEmpty ? "mp4" : ext)", mime: mime, source: .file(url)))
            case .moment(let id):
                meta.append(["type": "moment", "momentId": id.uuidString.lowercased()])
            }
        }
        return (meta, files + posters)
    }

    /// Rozměry obrázku v pixelech z hlavičky (bez dekódování), otočené podle EXIF orientace.
    nonisolated static func imageSize(_ data: Data) -> (width: Int, height: Int)? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let width = (properties[kCGImagePropertyPixelWidth] as? NSNumber)?.intValue,
              let height = (properties[kCGImagePropertyPixelHeight] as? NSNumber)?.intValue,
              width > 0, height > 0 else { return nil }
        // Orientace 5–8 znamená otočení o 90°.
        let orientation = (properties[kCGImagePropertyOrientation] as? NSNumber)?.intValue ?? 1
        return (5...8).contains(orientation) ? (height, width) : (width, height)
    }

    /// Pole pro multipart: řetězce tak, jak jsou, objekty a seznamy (`poll`, `quiz`, `thisOrThat`,
    /// `match`, `achievement`) jako JSON řetězce. Seřazené podle názvu.
    static func formFields(_ fields: [String: Any]) -> [(String, String)] {
        fields.compactMap { key, value -> (String, String)? in
            if let text = value as? String { return (key, text) }
            if JSONSerialization.isValidJSONObject(value), let json = try? jsonString(value) { return (key, json) }
            return nil
        }.sorted { $0.0 < $1.0 }
    }

    nonisolated private static func jsonString(_ object: Any) throws -> String {
        String(decoding: try JSONSerialization.data(withJSONObject: object), as: UTF8.self)
    }

    /// Změní publikum a komentáře u vlastního příspěvku.
    func setPrivacy(_ postID: String, audience: SocialAudience, comments: SocialCommentPolicy) async throws -> SocialPost {
        try await request(PostResponse.self, "api/v1/social/posts/\(postID)/privacy", body: ["audience": audience.rawValue, "comments": comments.rawValue]).post
    }

    private struct SettingsResponse: Decodable { var settings: SocialPrivacySettings }

    func privacySettings() async throws -> SocialPrivacySettings {
        try await request(SettingsResponse.self, "api/v1/social/settings", method: "GET").settings
    }

    func savePrivacySettings(_ settings: SocialPrivacySettings) async throws -> SocialPrivacySettings {
        try await request(SettingsResponse.self, "api/v1/social/settings", body: [
            "audience": settings.audience.rawValue, "comments": settings.comments.rawValue, "reposts": settings.reposts,
            "activity": settings.showsActivity
        ]).settings
    }

    func delete(_ postID: String) async throws {
        _ = try await request(OK.self, "api/v1/social/posts/\(postID)/delete", body: [:])
    }

    struct LikeResult: Decodable { var likes: Int; var liked: Bool; var reacted: Bool?; var emoji: String?; var emojis: [String]? }

    /// Emoji, která jde dát místo lajku. ❤️ je klasický lajk.
    static let emojis = ["❤️", "🎯", "🔥", "💪", "🏆", "😮"]

    /// Lajk, případně s emoji z nabídky. Bez emoji zůstane to dřívější (nový lajk je ❤️).
    func setLike(_ postID: String, liked: Bool, emoji: String? = nil) async throws -> LikeResult {
        try await request(LikeResult.self, "api/v1/social/posts/\(postID)/\(liked ? "like" : "unlike")", body: emoji.map { ["emoji": $0] } ?? [:])
    }

    struct RepostResult: Decodable { var reposts: Int; var reposted: Bool }
    struct BookmarkResult: Decodable { var bookmarked: Bool }

    func setRepost(_ postID: String, on: Bool) async throws -> RepostResult {
        try await request(RepostResult.self, "api/v1/social/posts/\(postID)/\(on ? "repost" : "unrepost")", body: [:])
    }

    func setBookmark(_ postID: String, on: Bool) async throws -> BookmarkResult {
        try await request(BookmarkResult.self, "api/v1/social/posts/\(postID)/\(on ? "bookmark" : "unbookmark")", body: [:])
    }

    private struct VoteResponse: Decodable { var poll: SocialPoll }
    private struct VotersResponse: Decodable { var options: [SocialPollVoters] }

    /// Hlas v anketě. Prázdný seznam hlas stáhne.
    func vote(_ postID: String, options: [Int]) async throws -> SocialPoll {
        try await request(VoteResponse.self, "api/v1/social/posts/\(postID)/vote", body: ["options": options]).poll
    }

    // MARK: Výzva a hledání soupeře

    /// Čerstvý stav jednoho příspěvku.
    func post(_ postID: String) async throws -> SocialPost {
        try await request(PostResponse.self, "api/v1/social/posts/\(postID)", method: "GET").post
    }

    func joinChallenge(_ postID: String) async throws -> SocialPost {
        try await request(PostResponse.self, "api/v1/social/posts/\(postID)/challenge/join", body: [:]).post
    }

    func leaveChallenge(_ postID: String) async throws -> SocialPost {
        try await request(PostResponse.self, "api/v1/social/posts/\(postID)/challenge/leave", body: [:]).post
    }

    func challengeLeaderboard(_ postID: String) async throws -> SocialChallengeBoard {
        try await request(SocialChallengeBoard.self, "api/v1/social/posts/\(postID)/challenge/leaderboard", method: "GET")
    }

    func offerOpponent(_ postID: String) async throws -> SocialPost {
        try await request(PostResponse.self, "api/v1/social/posts/\(postID)/opponent/offer", body: [:]).post
    }

    func withdrawOpponent(_ postID: String) async throws -> SocialPost {
        try await request(PostResponse.self, "api/v1/social/posts/\(postID)/opponent/withdraw", body: [:]).post
    }

    func acceptOpponent(_ postID: String, publicId: String) async throws -> SocialPost {
        try await request(PostResponse.self, "api/v1/social/posts/\(postID)/opponent/accept/\(publicId)", body: [:]).post
    }

    func closeOpponent(_ postID: String) async throws -> SocialPost {
        try await request(PostResponse.self, "api/v1/social/posts/\(postID)/opponent/close", body: [:]).post
    }

    /// Autor uloží kód online lobby k domluvenému zápasu.
    func setOpponentLobby(_ postID: String, code: String) async throws -> SocialPost {
        try await request(PostResponse.self, "api/v1/social/posts/\(postID)/opponent/lobby", body: ["code": code]).post
    }

    func pollVoters(_ postID: String) async throws -> [SocialPollVoters] {
        try await request(VotersResponse.self, "api/v1/social/posts/\(postID)/poll/voters", method: "GET").options
    }

    struct LivePage: Decodable {
        var posts: [SocialPost]
        var fresh: [SocialPost]
    }

    /// Kolik načtených příspěvků se obnoví jedním dotazem (stejně jako na serveru).
    static let liveMax = 50

    /// Živá aktualizace: čerstvý stav načtených příspěvků a nové od kurzoru `after`.
    @MainActor func live(source: SocialFeedModel.Source, after: Int?, ids: [String]) async throws -> LivePage {
        var query = [URLQueryItem(name: "ids", value: ids.joined(separator: ","))]
        switch source {
        case .everyone: query.append(URLQueryItem(name: "scope", value: "all"))
        case .friends: query.append(URLQueryItem(name: "scope", value: "friends"))
        case .bookmarks: query.append(URLQueryItem(name: "scope", value: "bookmarks"))
        case .author(let publicId):
            query.append(URLQueryItem(name: "scope", value: "author"))
            query.append(URLQueryItem(name: "author", value: publicId))
        case .reposts(let publicId):
            query.append(URLQueryItem(name: "scope", value: "reposts"))
            query.append(URLQueryItem(name: "author", value: publicId))
        case .tag:
            // Feed s tagem živou aktualizaci nemá.
            throw APIError.badServer
        }
        if let after { query.append(URLQueryItem(name: "after", value: String(after))) }
        return try await request(LivePage.self, "api/v1/social/live", method: "GET", query: query)
    }

    // MARK: Upozornění

    struct NotificationsPage: Decodable { var notifications: [SocialNotification]; var unread: Int }

    func notifications() async throws -> NotificationsPage {
        try await request(NotificationsPage.self, "api/v1/social/notifications", method: "GET")
    }

    /// Všechno do teď je přečtené.
    func markNotificationsSeen() async throws {
        struct Done: Decodable {}
        _ = try await request(Done.self, "api/v1/social/notifications/seen", body: [:])
    }

    func bookmarks(before: Int?) async throws -> FeedPage {
        let query = before.map { [URLQueryItem(name: "before", value: String($0))] } ?? []
        return try await request(FeedPage.self, "api/v1/social/bookmarks", method: "GET", query: query)
    }

    /// Lajk se selfie. Nová fotka nahradí předchozí.
    func react(_ postID: String, photo: Data) async throws -> LikeResult {
        try await multipart(LikeResult.self, "api/v1/social/posts/\(postID)/like", fields: [], files: [MultipartFile(name: "photo", filename: "reaction.jpg", mime: "image/jpeg", source: .data(photo))])
    }

    func reactions(_ postID: String) async throws -> [SocialReactionEntry] {
        try await request(ReactionsResponse.self, "api/v1/social/posts/\(postID)/reactions", method: "GET").reactions
    }

    func comments(_ postID: String) async throws -> [SocialComment] {
        try await request(CommentsResponse.self, "api/v1/social/posts/\(postID)/comments", method: "GET").comments
    }

    /// Nový komentář; s `parentID` odpověď pod komentářem.
    func comment(_ postID: String, id: UUID, body: String, parentID: String? = nil) async throws -> SocialComment {
        var payload: [String: Any] = ["id": id.uuidString.lowercased(), "body": body]
        if let parentID { payload["parentId"] = parentID }
        return try await request(CommentResponse.self, "api/v1/social/posts/\(postID)/comments", body: payload).comment
    }

    /// Autor upraví svůj komentář (zamítnutý nebo zveřejněný); nový text jde znovu ke kontrole.
    func editComment(_ commentID: String, body: String) async throws -> SocialComment {
        try await request(CommentResponse.self, "api/v1/social/comments/\(commentID)/edit", body: ["body": body]).comment
    }

    /// Lajk komentáře, vrátí nový počet.
    func likeComment(_ commentID: String, _ like: Bool) async throws -> Int {
        try await request(CommentLikeResponse.self, "api/v1/social/comments/\(commentID)/\(like ? "like" : "unlike")", body: [:]).likes
    }

    func deleteComment(_ commentID: String) async throws {
        _ = try await request(OK.self, "api/v1/social/comments/\(commentID)/delete", body: [:])
    }

    func report(_ postID: String, commentID: String? = nil, reason: SocialReportReason, note: String? = nil) async throws {
        var body: [String: Any] = ["reason": reason.rawValue]
        if let commentID { body["commentId"] = commentID }
        if let note = note?.trimmingCharacters(in: .whitespacesAndNewlines), !note.isEmpty { body["note"] = note }
        _ = try await request(OK.self, "api/v1/social/posts/\(postID)/report", body: body)
    }

    /// Fotka, video nebo náhled příspěvku (`photo`, `video`, `thumbnail`).
    func media(_ postID: String, _ file: String) async throws -> Data {
        var request = URLRequest(url: baseURL.appending(path: "api/v1/social/posts/\(postID)/\(file)"))
        request.timeoutInterval = file == "video" ? 120 : 30
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue(Self.kindsHeader, forHTTPHeaderField: "X-Social-Kinds")
        return try await perform(request)
    }

    /// Plná adresa média ze serverové cesty (`/api/v1/social/posts/{id}/media/0?thumb=1`).
    func mediaURL(_ path: String) -> URL? {
        guard let parts = URLComponents(string: path) else { return nil }
        let clean = parts.path.hasPrefix("/") ? String(parts.path.dropFirst()) : parts.path
        guard !clean.isEmpty, var components = URLComponents(url: baseURL.appending(path: clean), resolvingAgainstBaseURL: false) else { return nil }
        components.queryItems = parts.queryItems
        return components.url
    }

    /// Hlavičky pro stažení média (i pro `AVURLAsset`, který si video bere po částech).
    var mediaHeaders: [String: String] {
        ["Authorization": "Bearer \(token)", "X-Social-Kinds": Self.kindsHeader]
    }

    /// Fotka nebo náhled média standardního příspěvku podle cesty ze serveru.
    func media(path: String, timeout: TimeInterval = 30) async throws -> Data {
        guard let url = mediaURL(path) else { throw APIError.badServer }
        var request = URLRequest(url: url)
        request.timeoutInterval = timeout
        for (field, value) in mediaHeaders { request.setValue(value, forHTTPHeaderField: field) }
        return try await perform(request)
    }

    // MARK: Odpovědi

    struct OK: Decodable {}
    private struct PostResponse: Decodable { var post: SocialPost }
    private struct ReactionsResponse: Decodable { var reactions: [SocialReactionEntry] }
    private struct CommentsResponse: Decodable { var comments: [SocialComment] }
    private struct CommentResponse: Decodable { var comment: SocialComment }
    private struct CommentLikeResponse: Decodable { var likes: Int }
    private struct Failure: Decodable { var message: String? }

    // MARK: Přenos

    func request<T: Decodable>(_ type: T.Type, _ path: String, method: String = "POST", body: [String: Any]? = nil, query: [URLQueryItem] = []) async throws -> T {
        guard var components = URLComponents(url: baseURL.appending(path: path), resolvingAgainstBaseURL: false) else { throw APIError.badServer }
        if !query.isEmpty { components.queryItems = query }
        guard let url = components.url else { throw APIError.badServer }
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.timeoutInterval = 15
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue(Self.kindsHeader, forHTTPHeaderField: "X-Social-Kinds")
        if let body {
            request.httpBody = try JSONSerialization.data(withJSONObject: body)
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }
        return try decode(type, from: try await perform(request))
    }

    /// Druhy příspěvků, které appka umí. Bez hlavičky server `post` převede na text/fotku.
    static let kindsHeader = SocialPostKind.supported.map(\.rawValue).joined(separator: ",")

    /// Multipart s víc soubory. Tělo se skládá do dočasného souboru (videa se nečtou celá do paměti)
    /// a posílá přes `upload(fromFile:)`.
    func multipart<T: Decodable>(_ type: T.Type, _ path: String, fields: [(String, String)], files: [MultipartFile] = [], media: [SocialDraftMedia] = [], progress: (@Sendable (Double) -> Void)? = nil) async throws -> T {
        let boundary = "dartiqo-\(UUID().uuidString)"
        let bodyFile = try await Self.prepareMultipart(boundary: boundary, fields: fields, files: files, media: media)
        defer { try? FileManager.default.removeItem(at: bodyFile) }

        var request = URLRequest(url: baseURL.appending(path: path))
        request.httpMethod = "POST"
        request.timeoutInterval = 90
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue(Self.kindsHeader, forHTTPHeaderField: "X-Social-Kinds")
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
        return try decode(type, from: try await perform(request, file: bodyFile, progress: progress))
    }

    /// Připraví tělo multipartu mimo hlavní vlákno: z `media` doplní pole `mediaMeta`
    /// a soubory `media[]` / `posters[]` za `files`, pak vše zapíše do dočasného souboru.
    @concurrent nonisolated static func prepareMultipart(boundary: String, fields: [(String, String)], files: [MultipartFile], media: [SocialDraftMedia]) async throws -> URL {
        var fields = fields
        var files = files
        if !media.isEmpty {
            let upload = mediaUpload(media)
            fields.append(("mediaMeta", try jsonString(upload.meta)))
            files += upload.files
        }
        return try writeMultipart(boundary: boundary, fields: fields, files: files)
    }

    /// Zapíše tělo multipartu do dočasného souboru: nejdřív pole, pak soubory v daném pořadí.
    nonisolated static func writeMultipart(boundary: String, fields: [(String, String)], files: [MultipartFile]) throws -> URL {
        let url = FileManager.default.temporaryDirectory.appending(path: "social-upload-\(UUID().uuidString).multipart")
        guard FileManager.default.createFile(atPath: url.path, contents: nil) else { throw APIError.server("Nepodařilo se připravit nahrávání.") }
        do {
            let output = try FileHandle(forWritingTo: url)
            defer { try? output.close() }
            for (name, value) in fields {
                try output.write(contentsOf: Data("--\(boundary)\r\nContent-Disposition: form-data; name=\"\(name)\"\r\n\r\n\(value)\r\n".utf8))
            }
            for file in files {
                try output.write(contentsOf: Data("--\(boundary)\r\nContent-Disposition: form-data; name=\"\(file.name)\"; filename=\"\(file.filename)\"\r\nContent-Type: \(file.mime)\r\n\r\n".utf8))
                switch file.source {
                case .data(let data):
                    try output.write(contentsOf: data)
                case .file(let source):
                    let input = try FileHandle(forReadingFrom: source)
                    defer { try? input.close() }
                    while let chunk = try input.read(upToCount: 1 << 20), !chunk.isEmpty {
                        try output.write(contentsOf: chunk)
                    }
                }
                try output.write(contentsOf: Data("\r\n".utf8))
            }
            try output.write(contentsOf: Data("--\(boundary)--\r\n".utf8))
        } catch {
            try? FileManager.default.removeItem(at: url)
            throw error
        }
        return url
    }

    private func decode<T: Decodable>(_ type: T.Type, from data: Data) throws -> T {
        do {
            return try JSONDecoder().decode(type, from: data)
        } catch {
            throw APIError.server("Server vrátil neúplnou odpověď.")
        }
    }

    private func perform(_ request: URLRequest, file: URL? = nil, progress: (@Sendable (Double) -> Void)? = nil) async throws -> Data {
        let data: Data
        let response: URLResponse
        do {
            if let file {
                (data, response) = try await APIConnection.shared.upload(for: request, fromFile: file, progress: progress)
            } else {
                (data, response) = try await APIConnection.shared.data(for: request)
            }
        } catch {
            throw APIError.network(error.localizedDescription)
        }
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        let message = (try? JSONDecoder().decode(Failure.self, from: data))?.message
        if status == 401 {
            await MainActor.run { DartiqoAccount.shared.handleUnauthorized() }
            throw APIError.unauthorized(message ?? "Přihlášení vypršelo.")
        }
        guard (200..<300).contains(status) else {
            let retryAfter = (response as? HTTPURLResponse)?.value(forHTTPHeaderField: "Retry-After")
            let safety = SafetyFailure.parse(status: status, data: data, retryAfterHeader: retryAfter)
            throw SocialHTTPError(status: status, message: message ?? "Server odpověděl chybou \(status).", safety: safety)
        }
        return data
    }
}

/// Neúspěšná odpověď Social API i se stavovým kódem (kvůli rozhodnutí, zda zkusit znovu).
struct SocialHTTPError: LocalizedError, Equatable {
    var status: Int
    var message: String
    /// Safety Shield: omezení účtu, příliš rychlé publikování nebo neschválený obsah.
    var safety: SafetyFailure? = nil

    var errorDescription: String? { safety?.message ?? message }

    /// Přechodná chyba serveru, kterou má smysl zopakovat. Odmítnutí Safety Shield (i 429) ne.
    var isTransient: Bool { safety == nil && (status == 0 || status == 408 || status == 429 || (500..<600).contains(status)) }
}

// MARK: - Zápas a Moment do příspěvku

extension SocialMatchCard {
    /// Nejvíc legů, které karta nese (delší zápasy se zkrátí na začátek).
    static let maxLegs = 60

    /// Karta z dohraného zápasu v telefonu.
    init(match: Match) {
        let config = match.config
        let playsSets = config.setsToWin > 1
        let scores = match.states.map { playsSets ? $0.sets : $0.legs }
        let mode = config.mode == .x01 ? "\(config.startingScore)" : config.mode.shortTitle
        let x01 = config.mode == .x01
        let iso = ISO8601DateFormatter()
        let legNumbers = Array(Set(match.visits.map(\.leg))).sorted()
        let round2 = { (value: Double) in (value * 100).rounded() / 100 }
        self.init(
            id: match.id.uuidString.lowercased(),
            title: match.players.map(\.name).joined(separator: " vs "),
            mode: mode,
            playedAt: iso.string(from: match.completedAt ?? match.createdAt),
            scoreLabel: (playsSets ? "Sety " : "Legy ") + scores.map(String.init).joined(separator: " : "),
            players: match.players.indices.map { index in
                let average = x01 ? match.average(for: index) : 0
                var player = Player(
                    name: match.players[index].name,
                    score: scores[index],
                    average: x01 && average > 0 ? round2(average) : nil,
                    winner: match.finished && match.winner == index
                )
                if x01 { Self.fill(&player, index: index, match: match, legs: legNumbers) }
                return player
            },
            highestCheckout: x01 ? match.visits.filter(\.checkout).map(\.credited).max() : nil,
            oneEighties: x01 ? match.visits.filter { !$0.bust && $0.credited == 180 }.count : 0,
            detail: x01 ? config.outRule.title : nil,
            duration: match.playedDuration > 0 ? Int(match.playedDuration) : nil,
            legs: x01 ? legNumbers.prefix(Self.maxLegs).map { leg in
                let winner = match.visits.first { $0.leg == leg && $0.checkout }?.player
                return Leg(
                    winner: winner,
                    darts: winner.map { match.thrownDarts(for: $0, leg: leg) },
                    averages: match.players.indices.map { index in
                        let value = match.average(for: index, leg: leg)
                        return value > 0 ? round2(value) : nil
                    }
                )
            } : nil
        )
    }

    /// Statistiky jednoho hráče v x01.
    private static func fill(_ player: inout Player, index: Int, match: Match, legs: [Int]) {
        let visits = match.visits.filter { $0.player == index }
        let complete = visits.filter { !$0.bust && ($0.darts.count >= 3 || $0.enteredAsTotal == true) }
        // Prvních 9: první tři kola každého legu dohromady.
        var openingPoints = 0, openingDarts = 0
        for leg in legs {
            for visit in visits.filter({ $0.leg == leg }).prefix(3) {
                openingPoints += visit.credited
                openingDarts += max(visit.darts.count, visit.enteredAsTotal == true ? 3 : 0)
            }
        }
        if openingDarts > 0 { player.first9 = (Double(openingPoints) * 3 / Double(openingDarts) * 100).rounded() / 100 }
        player.best = visits.filter { !$0.bust }.map(\.credited).max()
        player.highestCheckout = visits.filter(\.checkout).map(\.credited).max()
        player.oneEighties = complete.filter { $0.credited == 180 }.count
        player.ton40 = complete.filter { (140..<180).contains($0.credited) }.count
        player.ton = complete.filter { (100..<140).contains($0.credited) }.count
        player.darts = match.thrownDarts(for: index)
        player.bestLeg = legs
            .filter { leg in visits.contains { $0.leg == leg && $0.checkout } }
            .map { match.thrownDarts(for: index, leg: $0) }
            .filter { $0 > 0 }
            .min()
        // Zavření: šipky hozené na zavíratelný double (jen double out a jen šipka po šipce).
        guard match.config.outRule(for: index) == .double else { return }
        var attempts = 0, hits = 0
        for visit in visits where visit.enteredAsTotal != true && !visit.darts.isEmpty {
            var left = visit.bust ? visit.remaining : visit.remaining + visit.credited
            for dart in visit.darts {
                if left == 50 || (left <= 40 && left > 0 && left.isMultiple(of: 2)) { attempts += 1 }
                left -= dart.score
                if left <= 1 { break }
            }
            if visit.checkout { hits += 1 }
        }
        if attempts > 0 {
            player.checkoutHits = min(hits, attempts)
            player.checkoutDarts = attempts
        }
    }
}
