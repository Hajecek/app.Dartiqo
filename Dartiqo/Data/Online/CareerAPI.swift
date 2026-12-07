import Foundation

/// Klient kariérního režimu (`/api/v1/careers`). Stav kariéry i výsledky počítá server,
/// aplikace jen posílá rozhodnutí a šipky. Přihlášení je stejný Bearer token jako zbytek Dartiqo.
struct CareerAPI {
    var baseURL: URL
    var token: String

    init?(account: DartiqoAccount = .shared) {
        guard let api = account.api, let token = api.token else { return nil }
        baseURL = api.baseURL
        self.token = token
        #if DEBUG
        // Vývoj: kariérní API může běžet na jiném lokálním serveru než zbytek webu (stejná DB, stejný token)
        if let override = ProcessInfo.processInfo.environment["DARTIQO_CAREER_SERVER"], let url = URL(string: override) {
            baseURL = url
        }
        #endif
    }

    // MARK: Kariéry

    func careers() async throws -> [CareerSummary] {
        try await request(ListResponse.self, "api/v1/careers", method: "GET").careers
    }

    func create(_ draft: CareerDraft) async throws -> CareerCreated {
        try await request(CareerCreated.self, "api/v1/careers", body: draft.payload, idempotencyKey: draft.key)
    }

    /// Co by se vzalo z odehraných zápasů v Dartiqo (jen vlastní data, nic neukládá).
    func abilityPreview() async throws -> AbilityPreview {
        try await request(AbilityPreview.self, "api/v1/careers/ability-preview", method: "GET")
    }

    struct AbilityPreview: Decodable {
        var matches: Int
        var average: Double?
        var checkoutPct: Double?
        var usable: Bool
        var needed: Int
    }

    func state(_ id: String) async throws -> CareerState {
        try await request(StateResponse.self, "api/v1/careers/\(id)", method: "GET").state
    }

    func advance(_ id: String, mode: String, until: String? = nil, version: Int?) async throws -> CareerState {
        var body: [String: Any] = ["mode": mode]
        if let until { body["until"] = until }
        if let version { body["expected_version"] = version }
        return try await request(StateResponse.self, "api/v1/careers/\(id)/advance", body: body, idempotencyKey: UUID().uuidString).state
    }

    func decide(_ id: String, event: Int, choice: String, version: Int?) async throws -> DecisionResponse {
        var body: [String: Any] = ["choice": choice]
        if let version { body["expected_version"] = version }
        return try await request(DecisionResponse.self, "api/v1/careers/\(id)/events/\(event)/decide", body: body, idempotencyKey: UUID().uuidString)
    }

    func delete(_ id: String) async throws {
        _ = try await request(Empty.self, "api/v1/careers/\(id)/delete", body: [:], idempotencyKey: UUID().uuidString)
    }

    // MARK: Zápas

    func match(_ id: String, match: Int) async throws -> CareerMatch {
        try await request(MatchResponse.self, "api/v1/careers/\(id)/matches/\(match)", method: "GET").match
    }

    /// Jedna šipka. `dartId` dělá požadavek idempotentním, `seq` hlídá pořadí.
    func dart(_ id: String, match: Int, seq: Int, dartId: UUID, segment: Int, multiplier: Int) async throws -> CareerMatch {
        let body: [String: Any] = ["seq": seq, "dartId": dartId.uuidString.lowercased(), "dart": ["segment": segment, "multiplier": multiplier]]
        return try await request(MatchResponse.self, "api/v1/careers/\(id)/matches/\(match)/darts", body: body).match
    }

    /// Předpověď zápasu z aktuálního skóre (Monte Carlo na serveru, nic neukládá).
    func forecast(_ id: String, match: Int) async throws -> CareerForecast {
        try await request(ForecastResponse.self, "api/v1/careers/\(id)/matches/\(match)/forecast", method: "GET").forecast
    }

    /// Server dohraje zápas za oba hráče (v interaktivním režimu se zastaví u tvého zavírání).
    func autoplay(_ id: String, match: Int, interactive: Bool, skip: Bool = false) async throws -> CareerAutoplay {
        let r = try await request(AutoplayResponse.self, "api/v1/careers/\(id)/matches/\(match)/autoplay", body: ["interactive": interactive, "skip": skip])
        return CareerAutoplay(match: r.match, finished: r.result?.finished ?? r.match.finished, awaitingCheckout: r.result?.awaitingCheckout ?? false)
    }

    func undo(_ id: String, match: Int) async throws -> CareerMatch {
        try await request(MatchResponse.self, "api/v1/careers/\(id)/matches/\(match)/undo", body: [:]).match
    }

    // MARK: Pohledy

    func rankings(_ id: String, system: String, page: Int = 1) async throws -> CareerRankingPage {
        try await request(CareerRankingPage.self, "api/v1/careers/\(id)/rankings", method: "GET", query: ["system": system, "page": String(page)])
    }

    func calendar(_ id: String) async throws -> [CareerCalendarItem] {
        try await request(CalendarResponse.self, "api/v1/careers/\(id)/calendar", method: "GET").calendar
    }

    func tournament(_ id: String, tournament: Int) async throws -> CareerTournamentDetail {
        try await request(CareerTournamentDetail.self, "api/v1/careers/\(id)/tournaments/\(tournament)", method: "GET")
    }

    func player(_ id: String, player: Int) async throws -> CareerPlayerDetail {
        try await request(CareerPlayerDetail.self, "api/v1/careers/\(id)/players/\(player)", method: "GET")
    }

    func players(_ id: String, search: String, filter: String, page: Int = 1) async throws -> CareerPlayersPage {
        try await request(CareerPlayersPage.self, "api/v1/careers/\(id)/players", method: "GET", query: ["search": search, "filter": filter, "page": String(page)])
    }

    func finance(_ id: String, page: Int = 1) async throws -> CareerFinance {
        try await request(CareerFinance.self, "api/v1/careers/\(id)/finance", method: "GET", query: ["page": String(page)])
    }

    func news(_ id: String) async throws -> [CareerNewsItem] {
        try await request(NewsResponse.self, "api/v1/careers/\(id)/news", method: "GET").news
    }

    /// Článek ke zprávě. Poprvé ho server teprve píše (AI), proto delší timeout.
    func newsArticle(_ id: String, news: Int) async throws -> CareerNewsArticle {
        try await request(ArticleResponse.self, "api/v1/careers/\(id)/news/\(news)/article", method: "GET", timeout: 150).article
    }

    func history(_ id: String) async throws -> CareerHistory {
        try await request(CareerHistory.self, "api/v1/careers/\(id)/history", method: "GET")
    }

    func achievements(_ id: String) async throws -> [CareerAchievement] {
        try await request(AchievementsResponse.self, "api/v1/careers/\(id)/achievements", method: "GET").achievements
    }

    // MARK: Akce mimo kalendář

    /// Trénink jednou za herní den. `focus`: scoring, finishing, consistency, mental, rest; `intensity`: light, normal, hard.
    func train(_ id: String, focus: String, intensity: String) async throws {
        _ = try await request(Empty.self, "api/v1/careers/\(id)/training", body: ["focus": focus, "intensity": intensity], idempotencyKey: UUID().uuidString)
    }

    func buyEquipment(_ id: String, item: String) async throws {
        _ = try await request(Empty.self, "api/v1/careers/\(id)/equipment", body: ["item": item], idempotencyKey: UUID().uuidString)
    }

    func sponsor(_ id: String, sponsor: Int, accept: Bool) async throws {
        _ = try await request(Empty.self, "api/v1/careers/\(id)/sponsors/\(sponsor)", body: ["choice": accept ? "accept" : "decline"], idempotencyKey: UUID().uuidString)
    }

    // MARK: Interní

    private struct CalendarResponse: Decodable { var calendar: [CareerCalendarItem] }
    private struct NewsResponse: Decodable { var news: [CareerNewsItem] }
    private struct ArticleResponse: Decodable { var article: CareerNewsArticle }
    private struct AchievementsResponse: Decodable { var achievements: [CareerAchievement] }

    private struct ListResponse: Decodable { var careers: [CareerSummary] }
    private struct StateResponse: Decodable { var state: CareerState }
    private struct MatchResponse: Decodable { var match: CareerMatch }
    private struct AutoplayResponse: Decodable {
        struct Result: Decodable { var finished: Bool?; var awaitingCheckout: Bool? }
        var match: CareerMatch
        var result: Result?
    }
    private struct ForecastResponse: Decodable { var forecast: CareerForecast }
    private struct Empty: Decodable {}
    private struct Failure: Decodable { var message: String?; var error: String? }

    private func request<T: Decodable>(_ type: T.Type, _ path: String, method: String = "POST", query: [String: String] = [:], body: [String: Any]? = nil, idempotencyKey: String? = nil, timeout: TimeInterval = 30) async throws -> T {
        var url = baseURL.appending(path: path)
        if !query.isEmpty {
            url.append(queryItems: query.sorted { $0.key < $1.key }.map { URLQueryItem(name: $0.key, value: $0.value) })
        }
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.timeoutInterval = timeout
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        if let idempotencyKey { request.setValue(idempotencyKey, forHTTPHeaderField: "Idempotency-Key") }
        if let body {
            request.httpBody = try JSONSerialization.data(withJSONObject: body)
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await APIConnection.shared.data(for: request)
        } catch {
            throw APIError.network(error.localizedDescription)
        }
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        guard (200..<300).contains(status) else {
            let failure = try? decoder.decode(Failure.self, from: data)
            if status == 401 { throw APIError.unauthorized(failure?.message ?? "Přihlášení vypršelo.") }
            throw CareerAPIError(message: failure?.message ?? "Server odpověděl chybou \(status).", code: failure?.error ?? "server", status: status)
        }
        do {
            return try decoder.decode(T.self, from: data)
        } catch {
            throw CareerAPIError(message: "Odpověď serveru se nepodařilo přečíst.", code: "decode", status: status)
        }
    }
}

struct CareerAPIError: LocalizedError {
    var message: String
    var code: String
    var status: Int
    var errorDescription: String? { message }
}

// MARK: - Modely

struct CareerSummary: Decodable, Identifiable, Hashable {
    struct Player: Decodable, Hashable {
        var firstName: String?
        var lastName: String?
        var nickname: String?
        var country: String?
        var tourCard: Bool?
    }
    var id: String
    var name: String
    var startLevel: String
    var currentSeason: Int
    var currentGameDate: String
    var gameStatus: String
    var stateVersion: Int
    var player: Player?
}

struct CareerCreated: Decodable {
    var id: String
    var created: Bool
    var state: CareerState
}

struct DecisionResponse: Decodable {
    struct Result: Decodable { var match: Int? }
    var result: Result?
    var state: CareerState?
}

struct CareerState: Decodable {
    struct Career: Decodable {
        var id: String
        var name: String
        var currentSeason: Int
        var currentGameDate: String
        var gameStatus: String
        var stateVersion: Int
        var startLevel: String
        var difficulty: String
        /// "pending" = úroveň je zatím odhad, doladí se podle prvních dohraných zápasů.
        var calibration: String?
    }
    struct Attributes: Decodable {
        var threeDartAverage: Double
        var first9Average: Double
        var checkoutPct: Double
        var form: Int
        var fatigue: Int
        var scoring: Int
        var finishing: Int
        var consistency: Int
        var pressure: Int
        var mental: Int
        var decidingLeg: Int
    }
    struct TourCard: Decodable { var holder: Bool; var validUntilSeason: Int? }
    struct Player: Decodable {
        var firstName: String
        var lastName: String
        var nickname: String?
        var country: String?
        var age: Int?
        var tourCard: TourCard
        var attributes: Attributes
    }
    struct Tournament: Decodable, Hashable {
        var id: Int
        var name: String
        var tier: String
        var startDate: String
        var endDate: String
        var city: String?
        var fieldSize: Int?
        var isSimulated: Bool
        var inDays: Int?
        var defending: CareerDefending?
        var defendingProtour: CareerDefending?

        var defenses: [CareerDefense] { CareerDefense.list(defending, defendingProtour) }
    }
    struct Opponent: Decodable, Hashable {
        var id: Int
        var name: String
        var country: String?
        var average: Double
        var checkoutPct: Double
        var oom: Int?
        var photo: String?
    }
    struct PendingMatch: Decodable, Hashable {
        var id: Int
        var status: String
        var round: String
        var legsToWin: Int
        var setsToWin: Int
        var opponent: Opponent?
    }
    struct Option: Decodable, Hashable {
        var choice: String
        var label: String
        var available: Bool
        var note: String?
    }
    struct Decision: Decodable {
        var eventId: Int
        var type: String
        var title: String
        var date: String
        var tournament: Tournament?
        var match: PendingMatch?
        var options: [Option]
    }
    struct Event: Decodable, Identifiable, Hashable {
        var id: Int
        var date: String
        var type: String
        var title: String
        var requiresDecision: Bool
        var inDays: Int
        var tournamentId: Int?
        /// `open` / `invitation` / `none` – smí hráč na turnaj té události.
        var access: String?
    }
    struct Finance: Decodable { var balance: Double; var careerEarnings: Double }
    struct Ranking: Decodable { var position: Int; var amount: Double; var previousPosition: Int? }
    struct Season: Decodable { var season: Int; var isSimulated: Bool; var tournaments: Int }

    var career: Career
    var player: Player?
    var season: Season?
    var pendingDecision: Decision?
    var upcomingEvents: [Event]
    var nextTournament: Tournament?
    var registrations: [Tournament]
    var finance: Finance?
    var rankings: [String: Ranking]?
    var activeMatchId: Int?
    var defenceOutlook: DefenceOutlook?

    /// Kolik hráč ještě letos obhajuje a nejbližší turnaje s obhajobou.
    struct DefenceOutlook: Decodable {
        var season: Int
        var total: Double
        var totalProtour: Double
        var count: Int
        var next: [Tournament]
    }

    enum CodingKeys: String, CodingKey {
        case career, player, season, pendingDecision, upcomingEvents, nextTournament, registrations, finance, rankings, activeMatchId, defenceOutlook
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        career = try c.decode(Career.self, forKey: .career)
        player = try c.decodeIfPresent(Player.self, forKey: .player)
        season = try c.decodeIfPresent(Season.self, forKey: .season)
        pendingDecision = try c.decodeIfPresent(Decision.self, forKey: .pendingDecision)
        upcomingEvents = try c.decodeIfPresent([Event].self, forKey: .upcomingEvents) ?? []
        nextTournament = try c.decodeIfPresent(Tournament.self, forKey: .nextTournament)
        registrations = try c.decodeIfPresent([Tournament].self, forKey: .registrations) ?? []
        finance = try c.decodeIfPresent(Finance.self, forKey: .finance)
        // Prázdný žebříček přijde z PHP jako [] místo {}
        rankings = try? c.decodeIfPresent([String: Ranking].self, forKey: .rankings)
        activeMatchId = try c.decodeIfPresent(Int.self, forKey: .activeMatchId)
        defenceOutlook = try? c.decodeIfPresent(DefenceOutlook.self, forKey: .defenceOutlook)
    }
}

struct CareerAutoplay {
    var match: CareerMatch
    var finished: Bool
    var awaitingCheckout: Bool
}

struct CareerMatch: Decodable {
    struct Player: Decodable, Hashable {
        var id: Int
        var name: String
        var remaining: Int
        var legs: Int
        var sets: Int
        var darts: Int
        var average: Double?
        var last: Int?
        var skillAverage: Double?
        var photo: String?
    }
    struct VisitDart: Decodable, Hashable {
        var segment: Int
        var multiplier: Int
        var score: Int
    }
    struct Thrown: Decodable, Hashable {
        var seq: Int
        var slot: Int
        var ai: Bool
        var leg: Int
        var segment: Int
        var multiplier: Int
        var score: Int
    }
    struct Side: Decodable, Hashable {
        var id: Int
        var photo: String?
        var name: String
        var legs: Int
        var sets: Int
        var average: Double?
        var s180: Int?
        var highCheckout: Int?
    }
    struct Result: Decodable, Hashable { var p1: Side; var p2: Side }
    /// Podrobné statistiky ze simulace návštěva po návštěvě (včetně šipek odehraných v aplikaci).
    struct SimStats: Decodable, Hashable {
        var average: Double?
        var first9: Double?
        var s180: Int
        var s140: Int
        var s100: Int
        var highCheckout: Int?
        var bestLeg: Int?
        var topVisit: Int
        var checkoutPct: Double?
        var checkoutHits: Int
        var checkoutAttempts: Int
        var darts: Int
        var legs: Int
    }
    struct SimLeg: Decodable, Hashable {
        var set: Int
        var leg: Int
        var winnerId: Int
        var starterId: Int
        var darts: Int
        var checkout: Int
        var left: Int
        var p1Average: Double?
        var p2Average: Double?
        /// false = leg odehraný v aplikaci před dosimulováním.
        var simulated: Bool
    }
    struct Simulation: Decodable, Hashable {
        var model: String
        var resumed: Bool
        var p1: SimStats?
        var p2: SimStats?
        var legs: [SimLeg]
    }

    var id: Int
    var status: String
    var tournament: String?
    var round: String?
    var legsToWin: Int
    var setsToWin: Int
    var activeSlot: Int
    var userSlot: Int?
    /// ID tvého hráče v kariéře (platí i po simulaci, kdy živý stav zápasu už není).
    var userPlayerId: Int?
    var nextSeq: Int
    var players: [Player]
    var visit: [VisitDart]
    var leg: Int
    var set: Int
    var winnerId: Int?
    var mode: String?
    var simulation: Simulation?
    var result: Result?
    var darts: [Thrown]
    var checkoutHint: [String]?
    /// „auto“ / „interactive“, když zápas běží jako živá simulace.
    var live: String?

    var isUserTurn: Bool { status == "in_progress" && userSlot == activeSlot }
    var finished: Bool { status == "completed" || status == "walkover" }
}

/// Předpověď zápasu z pohledu uživatele: šance na výhru a nejčastější výsledky z N simulací.
struct CareerForecast: Decodable {
    struct Outcome: Decodable, Hashable {
        var me: Int
        var them: Int
        var probability: Double
        var isWin: Bool { me > them }
    }
    var model: String
    var runs: Int
    var winProbability: Double
    var outcomes: [Outcome]
    var myAverage: Double
    var theirAverage: Double
    var mySkill: Double
    var theirSkill: Double
    var myCheckout: Double
    var theirCheckout: Double
    var sets: Bool
    var resumed: Bool
}

/// Průvodce založením kariéry.
struct CareerDraft {
    var key = UUID().uuidString
    var firstName = ""
    var lastName = ""
    var nickname = ""
    var country = "CZE"
    var age = 21
    var hand = "right"
    var startSeason = 2026
    var startLevel = "amateur"
    var abilityMode = "dartiqo_stats"
    var difficulty = "normal"
    var careerType = "realistic"
    var customAverage = 50.0
    var customFirst9 = 53.0
    var customCheckout = 16.0
    var name = ""

    var payload: [String: Any] {
        var body: [String: Any] = [
            "first_name": firstName.trimmingCharacters(in: .whitespaces),
            "last_name": lastName.trimmingCharacters(in: .whitespaces),
            "country": country,
            "age": age,
            "hand": hand,
            "avatar": "dart",
            "start_season": startSeason,
            "start_level": startLevel,
            "ability_mode": abilityMode,
            "difficulty": difficulty,
            "career_type": careerType,
            "idempotency_key": key,
        ]
        let nick = nickname.trimmingCharacters(in: .whitespaces)
        if !nick.isEmpty { body["nickname"] = nick }
        let title = name.trimmingCharacters(in: .whitespaces)
        if !title.isEmpty { body["name"] = title }
        if abilityMode == "custom" {
            body["custom"] = ["three_dart_average": customAverage, "first9_average": customFirst9, "checkout_pct": customCheckout]
        }
        return body
    }

    var isValid: Bool {
        !firstName.trimmingCharacters(in: .whitespaces).isEmpty && !lastName.trimmingCharacters(in: .whitespaces).isEmpty
    }
}

enum CareerText {
    static func level(_ key: String) -> String {
        ["amateur": "Amatér", "regional": "Regionální hráč", "qschool": "Účastník Q-School", "tour_card": "Profesionál s Tour Card"][key] ?? key
    }

    static func tier(_ key: String) -> String {
        ["regional": "Regionální", "amateur": "Amatérský", "qschool": "Q-School", "development": "Development Tour", "challenge": "Challenge Tour",
         "protour": "ProTour", "european": "European Tour", "major": "Major", "world_series": "World Series", "womens": "Women's Series", "other": "Ostatní"][key] ?? key
    }

    /// 2026-04-20 → „po 20. 4. 2026“
    static func date(_ value: String, year: Bool = true) -> String {
        let parser = DateFormatter()
        parser.calendar = Calendar(identifier: .gregorian)
        parser.locale = Locale(identifier: "en_US_POSIX")
        parser.timeZone = TimeZone(identifier: "UTC")
        parser.dateFormat = "yyyy-MM-dd"
        guard let date = parser.date(from: value) else { return value }
        let out = DateFormatter()
        out.locale = Locale(identifier: "cs_CZ")
        out.timeZone = TimeZone(identifier: "UTC")
        out.dateFormat = year ? "EEE d. M. yyyy" : "EEE d. M."
        return out.string(from: date)
    }

    static func money(_ value: Double) -> String {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.locale = Locale(identifier: "cs_CZ")
        f.maximumFractionDigits = 0
        return "£" + (f.string(from: NSNumber(value: value)) ?? "\(Int(value))")
    }
}
