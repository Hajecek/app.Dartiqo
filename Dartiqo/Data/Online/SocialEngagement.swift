import Foundation

// MARK: - Daily Duel, Dart Streak, reakce a efekty zpráv (stejné tvary jako app/Social/Messages na serveru)

/// Výzva Daily Duelu (9 šipek, T20 z 30, …). Pravidla i skóre počítá server.
nonisolated struct SocialDuelChallenge: Codable, Equatable, Hashable {
    var key: String
    var title: String
    var description: String
    var unit: String
    var maxDarts: Int

    /// Výzvy, které jde poslat (stejné klíče jako DuelChallenges::LIST). Popis a počet šipek dodá server.
    static let keys: [(key: String, title: String, icon: String)] = [
        ("nine_darts", "9 šipek", "9.circle"),
        ("t20", "T20 z 30", "target"),
        ("bull", "Bull z 30", "smallcircle.filled.circle"),
        ("bobs27", "Bob's 27", "27.circle"),
        ("around_clock", "Kolem hodin", "clock"),
        ("doubles", "Doubly z 30", "2.circle"),
        ("x501", "Nejrychlejší 501", "stopwatch"),
    ]

    static func icon(_ key: String) -> String {
        keys.first { $0.key == key }?.icon ?? "target"
    }
}

/// Stav pokusu spočítaný serverem z náhozů.
struct SocialDuelState: Decodable, Equatable {
    var darts: Int
    var finished: Bool
    var value: Int
    var rank: Int
    var display: String
    /// Další cíl (Bob's 27 „D5“, kolem hodin „7“, 501 zbývá „121“), `nil` když cíl nemá smysl.
    var target: String?
}

/// Daily Duel z pohledu hráče. Skóre soupeře server skryje, dokud sám nedohraju.
struct SocialDuel: Decodable, Equatable, Identifiable {
    enum Status: String, Decodable {
        case open, completed, declined, cancelled, expired

        init(from decoder: Decoder) throws {
            self = Status(rawValue: try decoder.singleValueContainer().decode(String.self)) ?? .expired
        }
    }

    enum Action: String, Decodable {
        case play, `continue`, decline, cancel, rematch, share, unknown

        init(from decoder: Decoder) throws {
            self = Action(rawValue: try decoder.singleValueContainer().decode(String.self)) ?? .unknown
        }
    }

    enum Role: String, Decodable { case challenger, opponent, viewer }

    /// Jeden hráč duelu.
    struct Line: Decodable, Equatable {
        enum Progress: String, Decodable {
            case none, playing, finished

            init(from decoder: Decoder) throws {
                self = Progress(rawValue: try decoder.singleValueContainer().decode(String.self)) ?? .none
            }
        }

        var player: SocialAuthor
        var progress: Progress
        /// Dohrál, ale výsledek ještě nesmím vidět (sám jsem nedohrál).
        var hidden: Bool
        var value: Int?
        var display: String?
        var darts: Int?
    }

    var duelId: String
    var status: Status
    var role: Role
    var challenge: SocialDuelChallenge
    var me: Line
    var them: Line
    var expiresAt: String?
    /// `me` | `them` | `draw` | nil
    var winner: String?
    var walkover: Bool
    var actions: [Action]
    var updatedAt: String?

    var id: String { duelId }

    struct Box: Decodable { var duel: SocialDuel }
}

/// Duel s mým pokusem pro obrazovku hry.
struct SocialDuelPlay: Decodable, Equatable {
    struct Attempt: Decodable, Equatable {
        var visits: [[SocialDuelDart]]
        var state: SocialDuelState
        var finished: Bool
    }

    var duel: SocialDuel
    var attempt: Attempt?
    /// Aktuální podoba zprávy s kartou (po akci); `nil` u GET.
    var message: SocialMessage?
}

/// Šipka náhozu: `s` 0 (vedle) – 20 nebo 25 (bull), `m` 1–3.
struct SocialDuelDart: Codable, Equatable, Hashable {
    var s: Int
    var m: Int

    init(_ dart: Dart) {
        s = dart.multiplier == 0 ? 0 : dart.segment
        m = dart.segment == 0 ? 1 : max(1, dart.multiplier)
    }

    init(s: Int, m: Int) {
        self.s = s
        self.m = m
    }

    var label: String {
        switch (s, m) {
        case (0, _): "Vedle"
        case (25, 2): "Bull"
        case (25, _): "25"
        case (_, 3): "T\(s)"
        case (_, 2): "D\(s)"
        default: "\(s)"
        }
    }

    var json: [String: Int] { ["s": s, "m": m] }
}

/// Reakce na zprávu: emoji, nebo šipkařská (180, Bullseye, …).
struct SocialMessageReaction: Decodable, Equatable, Hashable {
    var key: String
    var count: Int
    var mine: Bool

    /// Šipkařské reakce (klíč, popisek, ikona). Stejný seznam jako MessageReactions::DART.
    static let dart: [(key: String, title: String, icon: String)] = [
        ("180", "180", "flame.fill"),
        ("bullseye", "Bullseye", "scope"),
        ("game_shot", "Game Shot", "checkmark.seal.fill"),
        ("nine_darter", "9 Darter", "crown.fill"),
        ("maximum", "Maximum", "bolt.fill"),
        ("nice_checkout", "Nice Checkout", "hand.thumbsup.fill"),
        ("champion", "Champion", "trophy.fill"),
        ("unlucky", "Unlucky", "cloud.rain.fill"),
    ]
    static let emoji = ["❤️", "😂", "👍", "🔥", "😮", "😢"]

    var isDart: Bool { Self.dart.contains { $0.key == key } }
    var title: String { Self.dart.first { $0.key == key }?.title ?? key }
    var icon: String? { Self.dart.first { $0.key == key }?.icon }
}

/// Efekt zprávy. `verified`: efekt spočítal server z ověřeného výsledku (skutečná 180, devítka, výhra),
/// jinak ho jen zvolil odesílatel.
struct SocialMessageEffect: Decodable, Equatable, Hashable {
    enum Key: String, Decodable, CaseIterable {
        case oneEighty = "180", bullseye, gameShot = "game_shot", nineDarter = "nine_darter", personalRecord = "personal_record"
    }

    var key: Key
    var verified: Bool

    /// Efekty, které jde zvolit při odeslání.
    static let selectable: [(key: Key, title: String, icon: String)] = [
        (.oneEighty, "180", "flame.fill"),
        (.bullseye, "Bullseye", "scope"),
        (.gameShot, "Game Shot", "checkmark.seal.fill"),
        (.nineDarter, "9 Darter", "crown.fill"),
        (.personalRecord, "Osobní rekord", "medal.fill"),
    ]
}

/// Společná série dvojice (Dart Streak).
struct SocialStreak: Decodable, Equatable {
    var current: Int
    var longest: Int
    var lastDay: String?
    /// Dnes už společně hráli.
    var today: Bool
    /// Série běží, ale dnes ještě nehráli (zítra by skončila).
    var atRisk: Bool
    /// Další milník (dní), `nil` po posledním.
    var next: Int?
}

/// Detail série v hubu: historie dní a milníky.
struct SocialStreakDetails: Decodable, Equatable {
    struct Day: Decodable, Equatable, Identifiable {
        var day: String
        var count: Int
        var id: String { day }
    }

    struct Milestone: Decodable, Equatable, Identifiable {
        var days: Int
        /// Aktuální série milník dosáhla.
        var reached: Bool
        /// Dosáhla ho někdy nejdelší série.
        var best: Bool
        var id: Int { days }
    }

    var current: Int
    var longest: Int
    var lastDay: String?
    var today: Bool
    var atRisk: Bool
    var next: Int?
    var history: [Day]
    var milestones: [Milestone]
}

/// Výsledek duelu sdílený do feedu (snímek z okamžiku sdílení, sestavený serverem).
nonisolated struct SocialDuelPost: Codable, Equatable {
    struct Line: Codable, Equatable {
        var player: SocialAuthor
        var display: String?
        var value: Int?
    }

    var duelId: String
    var challenge: SocialDuelChallenge
    var author: Line
    var opponent: Line
    /// `author` | `opponent` | `draw` | nil
    var winner: String?
    var walkover: Bool
    var date: String
}

extension SocialAPI {
    /// Duel s mým pokusem (zapsané náhozy, stav od serveru).
    func duel(_ id: String) async throws -> SocialDuelPlay {
        try await request(SocialDuelPlay.self, "api/v1/social/duels/\(id)", method: "GET")
    }

    /// Začít hrát / odmítnout / zrušit.
    func duel(_ id: String, action: SocialDuel.Action) async throws -> SocialDuelPlay {
        try await request(SocialDuelPlay.self, "api/v1/social/duels/\(id)/\(action.rawValue)", body: [:])
    }

    /// Zapíše nához `index` (0…). Opakované odeslání stejného náhozu nic nezmění.
    func duelVisit(_ id: String, index: Int, darts: [SocialDuelDart]) async throws -> SocialDuelPlay {
        try await request(SocialDuelPlay.self, "api/v1/social/duels/\(id)/visit",
                          body: ["index": index, "visit": darts.map(\.json)])
    }

    /// Odveta: nový duel se stejnou výzvou jako zpráva do konverzace.
    func duelRematch(_ id: String, clientId: String) async throws -> SendResult {
        try await request(SendResult.self, "api/v1/social/duels/\(id)/rematch", body: ["client_id": clientId])
    }

    /// Reakce na zprávu; `nil` ji odebere. Vrátí aktuální podobu zprávy.
    func react(message id: String, reaction: String?) async throws -> SocialMessage {
        try await request(MessageResult.self, "api/v1/social/messages/item/\(id)/reaction", body: ["reaction": reaction ?? ""]).message
    }

    /// Upozornění na milníky společné série v konverzaci.
    func setStreakNotifications(_ id: String, on: Bool) async throws {
        _ = try await request(OK.self, "api/v1/social/messages/\(id)/streak-notifications", body: ["on": on ? 1 : 0])
    }

    /// Sdílí dohraný duel do feedu. Obsah sestaví server; `uuid` dělá sdílení idempotentní.
    func shareDuel(_ id: String, uuid: String, body: String) async throws {
        _ = try await request(OK.self, "api/v1/social/posts/\(uuid)", body: ["kind": "duel", "duel": id, "body": body])
    }
}
