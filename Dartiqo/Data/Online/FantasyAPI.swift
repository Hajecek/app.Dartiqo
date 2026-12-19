import Foundation

/// Klient DARTIQO FANTASY (`/api/v1/fantasy`). Rozpočet, ceny, dostupnost, body i potvrzení přestupu
/// počítá výhradně server: aplikace jen posílá záměr (koho prodat a koupit, kapitána, role, kartu)
/// a zobrazuje, co server spočítal. Přihlášení je stejný Bearer token jako zbytek Dartiqo.
struct FantasyAPI {
    var baseURL: URL
    var token: String

    init?(account: DartiqoAccount = .shared) {
        guard let api = account.api, let token = api.token else { return nil }
        baseURL = api.baseURL
        self.token = token
    }

    // MARK: Klub

    func dashboard() async throws -> FantasyDashboard {
        try await request(FantasyDashboard.self, "dashboard", method: "GET")
    }

    func emblems() async throws -> [FantasyEmblem] {
        try await request(EmblemsResponse.self, "emblems", method: "GET").emblems
    }

    func createClub(name: String, emblem: String, primary: String?, key: String) async throws -> FantasyClub {
        var body: [String: Any] = ["name": name, "emblem": emblem]
        if let primary { body["primary_color"] = primary }
        return try await request(ClubResponse.self, "club", body: body, idempotencyKey: key).club
    }

    /// Vlastní logo klubu (JPEG). Ostatním se ukáže až po kontrole obsahu na serveru.
    func uploadLogo(_ jpeg: Data) async throws -> LogoResult {
        let boundary = "dartiqo-\(UUID().uuidString)"
        var body = Data()
        body.append(Data("--\(boundary)\r\nContent-Disposition: form-data; name=\"photo\"; filename=\"logo.jpg\"\r\nContent-Type: image/jpeg\r\n\r\n".utf8))
        body.append(jpeg)
        body.append(Data("\r\n--\(boundary)--\r\n".utf8))
        return try await request(LogoResult.self, "club/logo", rawBody: body, contentType: "multipart/form-data; boundary=\(boundary)")
    }

    func removeLogo() async throws {
        _ = try await request(Empty.self, "club/logo/remove", body: [:])
    }

    func club() async throws -> FantasyClub {
        try await request(ClubResponse.self, "club", method: "GET").club
    }

    func wallet() async throws -> FantasyWallet {
        try await request(FantasyWallet.self, "club/wallet", method: "GET")
    }

    func history() async throws -> [FantasyHistoryRow] {
        try await request(HistoryResponse.self, "club/history", method: "GET").history
    }

    // MARK: Kola

    func gameweeks() async throws -> [FantasyGameweek] {
        try await request(GameweeksResponse.self, "gameweeks", method: "GET").gameweeks
    }

    func gameweekPlayers(_ id: Int, category: String?, query: String?, sort: String, page: Int = 1) async throws -> FantasyMarketPage {
        var q = ["sort": sort, "page": String(page), "per_page": "60"]
        if let category { q["category"] = category }
        if let query, !query.isEmpty { q["q"] = query }
        return try await request(FantasyMarketPage.self, "gameweeks/\(id)/players", method: "GET", query: q)
    }

    func results(_ id: Int) async throws -> FantasyResults {
        try await request(FantasyResults.self, "gameweeks/\(id)/results", method: "GET")
    }

    func matches(_ id: Int) async throws -> FantasyRoundMatches {
        try await request(FantasyRoundMatches.self, "gameweeks/\(id)/matches", method: "GET")
    }

    // MARK: Tým

    func team() async throws -> FantasyTeam {
        try await request(TeamResponse.self, "team", method: "GET").team
    }

    func preview(_ change: FantasyTeamChange) async throws -> FantasyPreview {
        try await request(PreviewResponse.self, "team/preview", body: change.payload).preview
    }

    func confirm(_ change: FantasyTeamChange, key: String) async throws -> FantasyTeam {
        try await request(TeamResponse.self, "team/confirm", body: change.payload, idempotencyKey: key).team
    }

    func autopick() async throws -> FantasyAutopick {
        try await request(AutopickResponse.self, "team/autopick", body: [:]).suggestion
    }

    func transfers() async throws -> [FantasyTransferRecord] {
        try await request(TransfersResponse.self, "transfers/history", method: "GET").transfers
    }

    // MARK: Karty

    func chips() async throws -> FantasyChips {
        try await request(FantasyChips.self, "chips", method: "GET")
    }

    func activateChip(_ code: String, target: Int? = nil) async throws {
        var body: [String: Any] = ["chip": code]
        if let target { body["target_player_id"] = target }
        _ = try await request(Empty.self, "chips/activate", body: body)
    }

    func deactivateChip() async throws {
        _ = try await request(Empty.self, "chips/deactivate", body: [:])
    }

    // MARK: Žebříčky

    func leaderboard(scope: String, key: String = "", page: Int = 1) async throws -> FantasyLeaderboard {
        try await request(FantasyLeaderboard.self, "leaderboards", method: "GET", query: ["scope": scope, "key": key, "page": String(page), "per_page": "50"])
    }

    // MARK: Přenos

    private struct EmblemsResponse: Decodable { var emblems: [FantasyEmblem] }
    private struct ClubResponse: Decodable { var club: FantasyClub }
    struct LogoResult: Decodable { var logo: String?; var logoPending: Bool; var state: String }
    private struct HistoryResponse: Decodable { var history: [FantasyHistoryRow] }
    private struct GameweeksResponse: Decodable { var gameweeks: [FantasyGameweek] }
    private struct TeamResponse: Decodable { var team: FantasyTeam }
    private struct PreviewResponse: Decodable { var preview: FantasyPreview }
    private struct AutopickResponse: Decodable { var suggestion: FantasyAutopick }
    private struct TransfersResponse: Decodable { var transfers: [FantasyTransferRecord] }
    private struct Empty: Decodable {}
    private struct Failure: Decodable {
        struct Body: Decodable { var code: String?; var message: String? }
        var error: Body?
        var message: String?
    }

    func request<T: Decodable>(_ type: T.Type, _ path: String, method: String = "POST", query: [String: String] = [:], body: [String: Any]? = nil, idempotencyKey: String? = nil,
                               rawBody: Data? = nil, contentType: String? = nil) async throws -> T {
        var url = baseURL.appending(path: "api/v1/fantasy/" + path)
        if !query.isEmpty {
            url.append(queryItems: query.sorted { $0.key < $1.key }.map { URLQueryItem(name: $0.key, value: $0.value) })
        }
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.timeoutInterval = 30
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        if let idempotencyKey { request.setValue(idempotencyKey, forHTTPHeaderField: "Idempotency-Key") }
        if let body {
            request.httpBody = try JSONSerialization.data(withJSONObject: body)
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }
        if let rawBody, let contentType {
            request.httpBody = rawBody
            request.timeoutInterval = 60
            request.setValue(contentType, forHTTPHeaderField: "Content-Type")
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
            throw FantasyAPIError(message: failure?.error?.message ?? failure?.message ?? "Server odpověděl chybou \(status).",
                                  code: failure?.error?.code ?? "SERVER", status: status)
        }
        do {
            return try decoder.decode(T.self, from: data)
        } catch {
            #if DEBUG
            print("FantasyAPI decode \(path): \(error)")
            #endif
            throw FantasyAPIError(message: "Odpověď serveru se nepodařilo přečíst.", code: "DECODE", status: status)
        }
    }
}

struct FantasyAPIError: LocalizedError {
    var message: String
    var code: String
    var status: Int
    var errorDescription: String? { message }
}

// MARK: - Peníze a společné typy

/// Peníze ze serveru: celé libry a hotový text („£24.75M“). Aplikace je nepřepočítává.
struct FantasyMoney: Decodable, Hashable {
    var amount: Int
    var display: String
}

/// Český název kola podle kódu serveru; neznámý kód zůstane, jak je.
enum FantasyRound {
    static func name(_ code: String) -> String {
        switch code {
        case "PRELIM": "předkolo"
        case "PRELIM_1": "1. předkolo"
        case "PRELIM_2": "2. předkolo"
        case "PRELIM_3": "3. předkolo"
        case "GROUP": "skupina"
        case "ROUND_1": "1. kolo"
        case "ROUND_2": "2. kolo"
        case "ROUND_3": "3. kolo"
        case "ROUND_4": "4. kolo"
        case "LAST_128": "kolo 128 hráčů"
        case "LAST_64": "kolo 64 hráčů"
        case "LAST_32": "kolo 32 hráčů"
        case "LAST_16": "osmifinále"
        case "QUARTER_FINAL": "čtvrtfinále"
        case "SEMI_FINAL": "semifinále"
        case "FINAL": "finále"
        default: code
        }
    }
}

/// Fotka hráče s volnou licencí; `credit` je autor a licence.
struct FantasyPhoto: Decodable, Hashable {
    var url: String
    var credit: String
}

struct FantasyRotation: Decodable, Hashable {
    var used: Int
    var max: Int
    var remaining: Int
    var blocked: Bool
    var availableFromSequence: Int?
}

struct FantasyEvents: Decodable, Hashable {
    var entered: Int
    var total: Int
}

/// Kategorie hráče: pořadí, název a násobič bodů (podle pravidel sezóny).
enum FantasyCategory: String, CaseIterable, Identifiable, Decodable {
    case superstar = "SUPERSTAR", elite = "ELITE", challenger = "CHALLENGER", contender = "CONTENDER", underdog = "UNDERDOG"

    var id: String { rawValue }

    var name: String {
        switch self {
        case .superstar: "Superstar"
        case .elite: "Elite"
        case .challenger: "Challenger"
        case .contender: "Contender"
        case .underdog: "Underdog"
        }
    }

    var short: String {
        switch self {
        case .superstar: "SS"
        case .elite: "EL"
        case .challenger: "CH"
        case .contender: "CO"
        case .underdog: "UD"
        }
    }

    var multiplier: String {
        switch self {
        case .superstar: "×1.00"
        case .elite: "×1.15"
        case .challenger: "×1.30"
        case .contender: "×1.50"
        case .underdog: "×1.75"
        }
    }

    var rankRange: String {
        switch self {
        case .superstar: "OoM 1–8"
        case .elite: "OoM 9–16"
        case .challenger: "OoM 17–32"
        case .contender: "OoM 33–64"
        case .underdog: "OoM 65+"
        }
    }
}

// MARK: - Klub a sezóna

struct FantasyDashboard: Decodable {
    var onboarding: Bool
    var season: FantasySeason?
    var startingBudget: FantasyMoney?
    var emblems: [FantasyEmblem]?
    var club: FantasyClub?
    var nextGameweek: FantasyGameweek?
}

struct FantasySeason: Decodable, Hashable {
    var id: Int
    var code: String
    var name: String
    var status: String
    var startsOn: String?
    var endsOn: String?
    var startingBudget: FantasyMoney?
    /// TACTICAL_FIVE, nebo CLASSIC (kategorie).
    var gameMode: String? = nil
}

struct FantasyEmblem: Decodable, Hashable, Identifiable {
    var code: String
    var name: String
    var locked: Bool
    var unlock: String?
    var id: String { code }
}

struct FantasyClub: Decodable, Hashable {
    struct Emblem: Decodable, Hashable {
        var code: String
        var primaryColor: String
        var secondaryColor: String
    }
    struct Manager: Decodable, Hashable {
        var level: Int
        var name: String
        var xp: Int
        var currentFloor: Int
        var nextAt: Int?
    }
    struct Season: Decodable, Hashable {
        var id: Int
        var code: String
        var name: String
        var status: String
        var totalPoints: Double
        var gameweeksPlayed: Int
        var globalRank: Int?
        var finance: FantasyFinance
    }
    var id: Int
    var name: String
    var emblem: Emblem
    var country: String?
    var foundedAt: String
    /// Kdo vidí fantasy profil: EVERYONE, FRIENDS (přátelé a spoluhráči z ligy), NOBODY.
    var visibility: String?
    /// Vlastní logo klubu (schválené kontrolou obsahu); bez něj emblém.
    var logo: String?
    /// Nové logo čeká na kontrolu (vidí jen majitel).
    var logoPending: Bool?
    var manager: Manager
    var trophies: Int
    /// Vybraný titul a rámeček profilu (kosmetika odemčená úrovní manažera).
    var cosmetics: FantasyCosmetics.Selected?
    var season: Season?
}

struct FantasyFinance: Decodable, Hashable {
    var startingCapital: FantasyMoney?
    var rewardsTotal: FantasyMoney?
    var cash: FantasyMoney
    var squadPurchaseValue: FantasyMoney?
    var squadMarketValue: FantasyMoney
    var squadSellingValue: FantasyMoney
    var realizedProfit: FantasyMoney?
    var totalAvailableValue: FantasyMoney
}

struct FantasyWallet: Decodable {
    struct Row: Decodable, Identifiable, Hashable {
        var id: Int
        var kind: String
        var amount: FantasyMoney
        var balanceAfter: FantasyMoney
        var note: String?
        var at: String
    }
    var finance: FantasyFinance
    var transactions: [Row]
}

struct FantasyHistoryRow: Decodable, Identifiable, Hashable {
    var gameweekId: Int
    var sequence: Int
    var name: String
    var points: Double
    var rank: Int?
    var percentile: Double?
    var status: String
    var chip: String?
    var paidTransfers: Int
    var reward: FantasyMoney?
    var id: Int { gameweekId }
}

// MARK: - Kola

struct FantasyGameweek: Decodable, Hashable, Identifiable {
    struct Tournament: Decodable, Hashable, Identifiable {
        var id: Int
        var name: String
        var category: String
        var startDate: String?
        var endDate: String?
        var venue: String?
        var status: String
    }
    var id: Int
    var sequence: Int
    var name: String
    var status: String
    var competition: String
    var startsAt: String?
    var endsAt: String?
    var deadlineAt: String?
    var month: String?
    var scoringProfile: String
    var tournamentMultiplier: Double
    var dataVerification: String
    var tournaments: [Tournament]?
}

struct FantasyMarketPlayer: Decodable, Hashable, Identifiable {
    struct Entry: Decodable, Hashable {
        var tournamentId: Int
        var tournament: String
        var status: String
    }
    var playerId: Int
    var name: String
    var country: String?
    var category: String
    var price: FantasyMoney
    var entryStatus: String
    var events: FantasyEvents
    var tournaments: [Entry]? = nil
    var points: Double? = nil
    var selectedBy: Int? = nil
    var rotation: FantasyRotation? = nil
    var photo: FantasyPhoto? = nil
    var worldRank: Int? = nil
    var tactical: FantasyTactical? = nil
    var id: Int { playerId }
}

struct FantasyMarketPage: Decodable {
    var gameweek: FantasyGameweek
    var total: Int
    var page: Int
    var perPage: Int
    var players: [FantasyMarketPlayer]
}

struct FantasyBreakdown: Decodable, Hashable {
    var events: [String: Double]?
    var base: Double?
    var roleBonus: Double?
    var categoryMultiplier: Double?
    var captainFactor: Double?
    var chipExtra: Double?
    var tournamentMultiplier: Double?
    var total: Double?
    var benched: String?
    // Tactical Five: body pozice, z toho navíc díky specializaci, a jestli chyběly podrobné statistiky
    var position: String? = nil
    var positionPoints: Double? = nil
    var specialization: Double? = nil
    var fallback: Bool? = nil
}

extension FantasyBreakdown {
    private enum Keys: String, CodingKey {
        case events, base, roleBonus, categoryMultiplier, captainFactor, chipExtra, tournamentMultiplier, total, benched, position, positionPoints, specialization, fallback
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: Keys.self)
        // Prázdný rozpad posílá PHP jako [], ne {}
        events = try? c.decodeIfPresent([String: Double].self, forKey: .events)
        base = try c.decodeIfPresent(Double.self, forKey: .base)
        roleBonus = try c.decodeIfPresent(Double.self, forKey: .roleBonus)
        categoryMultiplier = try c.decodeIfPresent(Double.self, forKey: .categoryMultiplier)
        captainFactor = try c.decodeIfPresent(Double.self, forKey: .captainFactor)
        chipExtra = try c.decodeIfPresent(Double.self, forKey: .chipExtra)
        tournamentMultiplier = try c.decodeIfPresent(Double.self, forKey: .tournamentMultiplier)
        total = try c.decodeIfPresent(Double.self, forKey: .total)
        benched = try c.decodeIfPresent(String.self, forKey: .benched)
        position = try c.decodeIfPresent(String.self, forKey: .position)
        positionPoints = try c.decodeIfPresent(Double.self, forKey: .positionPoints)
        specialization = try c.decodeIfPresent(Double.self, forKey: .specialization)
        fallback = try c.decodeIfPresent(Bool.self, forKey: .fallback)
    }
}

struct FantasyResults: Decodable {
    struct TopPlayer: Decodable, Hashable, Identifiable {
        var playerId: Int
        var name: String
        var points: Double
        var matchesPlayed: Int
        var dataStatus: String
        var id: Int { playerId }
    }
    struct Reward: Decodable, Hashable {
        var band: String
        var amount: FantasyMoney
    }
    struct LineupPlayer: Decodable, Hashable, Identifiable {
        var playerId: Int
        var name: String
        var slot: String
        var category: String
        var role: String?
        var isCaptain: Bool
        var isViceCaptain: Bool
        var isTemporary: Bool
        var played: Bool?
        var points: Double?
        var breakdown: FantasyBreakdown?
        var photo: FantasyPhoto? = nil
        var position: String? = nil
        var matches: [Match]? = nil
        var id: Int { playerId }
    }
    /// Zápas hráče sestavy v turnaji kola; body platí pro jeho pozici.
    struct Match: Decodable, Hashable, Identifiable {
        var id: Int
        var tournament: String
        var round: String
        var opponent: String?
        var status: String
        var resultType: String?
        var won: Bool?
        var score: String?
        var verification: String
        var scheduledAt: String?
        var points: Double?
    }
    struct Lineup: Decodable, Hashable {
        var status: String
        var valid: Bool
        var invalidReason: String?
        var chip: String?
        var totalPoints: Double?
        var playersPoints: Double?
        var transferPenalty: Double
        var rank: Int?
        var participants: Int
        var percentile: Double?
        var pointsStatus: String?
        var effectiveCaptainPlayerId: Int?
        var reward: Reward?
        var players: [LineupPlayer]
        /// Kdy server naposledy přepočítal body pozic.
        var updatedAt: String? = nil
    }
    var gameweek: FantasyGameweek
    var topPlayers: [TopPlayer]
    var myLineup: Lineup?
}

// MARK: - Tým

struct FantasyTeam: Decodable, Hashable {
    struct Gameweek: Decodable, Hashable {
        var id: Int
        var sequence: Int
        var name: String
        var deadlineAt: String?
        var scoringProfile: String
    }
    struct Player: Decodable, Hashable, Identifiable {
        var playerId: Int
        var name: String
        var slot: String
        var category: String
        var role: String?
        var isCaptain: Bool
        var isViceCaptain: Bool
        var purchasePrice: FantasyMoney
        var marketPrice: FantasyMoney
        var sellingPrice: FantasyMoney
        var entryStatus: String?
        var events: FantasyEvents?
        var rotation: FantasyRotation?
        var mandatoryTransfer: String?
        var photo: FantasyPhoto? = nil
        var position: String? = nil
        var country: String? = nil
        var tactical: FantasyTactical? = nil
        var id: Int { playerId }
    }
    struct Transfers: Decodable, Hashable {
        var initialPhase: Bool
        var freeLeft: Int
        var freeTotal: Int
        var paid: Int
        var penaltyPerTransfer: Double
        var penaltyTotal: Double
    }
    struct Chip: Decodable, Hashable {
        var code: String
        var status: String?
        var targetPlayerId: Int?
    }
    var gameweek: Gameweek?
    var editable: Bool
    var players: [Player]
    // Bez otevřeného kola server pravidla neposílá
    var squadSize: Int?
    var slots: [String]?
    var complete: Bool
    var version: Int
    var finance: FantasyFinance
    var transfers: Transfers?
    var chip: Chip?
    var duplicate: Bool?
    var penalty: Double?
    var mode: String? = nil
    /// NONE, PROPOSED (pozice navrhl server po přechodu na Tactical Five), CONFIRMED.
    var positionsStatus: String? = nil

    var isTactical: Bool { mode == FantasyPosition.mode }

    func player(in slot: String) -> Player? { players.first { $0.slot == slot } }
}

/// Záměr změny sestavy. Ceny ani rozpočet v něm nejsou: ty doplní a ověří server.
struct FantasyTeamChange: Equatable {
    struct Swap: Equatable {
        var out: Int?
        var `in`: Int?
        var position: String?
    }
    var transfers: [Swap] = []
    /// Pozice hráčů ze sestavy, které se mění (Tactical Five). Změna pozice není přestup.
    var positions: [Int: String] = [:]
    var captain: Int?
    var viceCaptain: Int?
    var roles: [Int: String?] = [:]
    var expectedVersion: Int?

    var isEmpty: Bool { transfers.isEmpty && captain == nil && viceCaptain == nil && roles.isEmpty && positions.isEmpty }

    var payload: [String: Any] {
        var p: [String: Any] = [:]
        if !transfers.isEmpty {
            p["transfers"] = transfers.map { s -> [String: Any] in
                var d: [String: Any] = [:]
                if let o = s.out { d["out"] = o }
                if let i = s.in { d["in"] = i }
                if let p = s.position { d["position"] = p }
                return d
            }
        }
        if !positions.isEmpty { p["positions"] = Dictionary(uniqueKeysWithValues: positions.map { (String($0.key), $0.value) }) }
        if let captain { p["captain"] = captain }
        if let viceCaptain { p["vice_captain"] = viceCaptain }
        if !roles.isEmpty {
            var r: [String: Any] = [:]
            for (k, v) in roles { r[String(k)] = v ?? NSNull() }
            p["roles"] = r
        }
        if let expectedVersion { p["expected_version"] = expectedVersion }
        return p
    }
}

struct FantasyPreview: Decodable, Hashable {
    struct Transfer: Decodable, Hashable {
        var out: Int?
        var incoming: Int?
        var kind: String
        var mandatoryReason: String?
        var soldPrice: Int?
        var boughtPrice: Int?
        var slot: String?
        var penalty: Double

        enum CodingKeys: String, CodingKey {
            case out, incoming = "in", kind, mandatoryReason, soldPrice, boughtPrice, slot, penalty
        }
    }
    struct Counts: Decodable, Hashable {
        var initial: Int
        var mandatory: Int
        var free: Int
        var paid: Int
    }
    struct Problem: Decodable, Hashable {
        var code: String
        var message: String
    }
    struct Summary: Decodable, Hashable {
        var cashAfter: FantasyMoney
        var penaltyPoints: Double
        var freeLeftAfter: Int
        var valid: Bool
    }
    var transfers: [Transfer]
    var counts: Counts
    var penalty: Double
    var errors: [Problem]
    var preview: Summary
}

struct FantasyAutopick: Decodable, Hashable {
    struct Pick: Decodable, Hashable, Identifiable {
        var playerId: Int
        var name: String
        var category: String
        var price: FantasyMoney
        var recentPoints: Double?
        var photo: FantasyPhoto? = nil
        var position: String? = nil
        var expectedPoints: Double? = nil
        var country: String? = nil
        var tactical: FantasyTactical? = nil
        var slot: String { position ?? category }
        var id: Int { playerId }
    }
    var players: [Pick]
    var cost: FantasyMoney
    var budget: FantasyMoney
}

struct FantasyTransferRecord: Decodable, Hashable, Identifiable {
    struct Side: Decodable, Hashable {
        var playerId: Int
        var name: String
        var price: FantasyMoney
    }
    var id: Int
    var gameweekId: Int?
    var kind: String
    var mandatoryReason: String?
    var out: Side?
    var incoming: Side?
    var penaltyPoints: Double
    var at: String

    enum CodingKeys: String, CodingKey {
        case id, gameweekId, kind, mandatoryReason, out, incoming = "in", penaltyPoints, at
    }
}

// MARK: - Karty a žebříčky

struct FantasyChips: Decodable {
    struct Chip: Decodable, Hashable, Identifiable {
        var code: String
        var name: String
        var description: String
        var granted: Int
        var used: Int
        var left: Int
        var availableNow: Bool
        var activeNow: Bool
        var id: String { code }
    }
    var chips: [Chip]
}

struct FantasyLeaderboard: Decodable {
    struct Club: Decodable, Hashable {
        var id: Int
        var name: String
        var emblem: String
        var primaryColor: String
        var secondaryColor: String
        var country: String?
        var managerLevel: Int
        var logo: String?
    }
    struct Entry: Decodable, Hashable, Identifiable {
        var rank: Int
        var previousRank: Int?
        var movement: Int?
        var bestRank: Int?
        var points: Double
        var lastGameweekPoints: Double?
        var gameweeksPlayed: Int?
        var club: Club
        var id: Int { club.id }
    }
    var entries: [Entry]
    var total: Int
    var page: Int
    var perPage: Int
    var me: Entry?
}

// MARK: - Texty

enum FantasyText {
    /// Serverové časy jsou v UTC (`2099-03-12 11:30:00`).
    static func date(_ s: String?) -> Date? {
        guard let s else { return nil }
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone(identifier: "UTC")
        f.dateFormat = s.count > 10 ? "yyyy-MM-dd HH:mm:ss" : "yyyy-MM-dd"
        return f.date(from: s)
    }

    static func deadline(_ s: String?) -> String {
        guard let d = date(s) else { return "—" }
        return d.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated).hour().minute())
    }

    static func points(_ v: Double?) -> String {
        guard let v else { return "—" }
        // Na setiny, bez koncových nul (88 → „88“, 61,5 → „61,5“, 23,02 → „23,02“)
        let r = (v * 100).rounded() / 100
        if r == r.rounded() { return String(Int(r)) }
        var s = String(format: "%.2f", r)
        while s.hasSuffix("0") { s.removeLast() }
        return s.replacingOccurrences(of: ".", with: ",")
    }

    static func gameweekStatus(_ s: String) -> String {
        switch s {
        case "UPCOMING": "Připravuje se"
        case "OPEN": "Otevřené"
        case "LOCKED": "Uzamčené"
        case "IN_PROGRESS": "Probíhá"
        case "VERIFYING": "Ověřují se výsledky"
        case "COMPLETED": "Vyhodnocené"
        case "POSTPONED": "Odložené"
        case "CANCELLED": "Zrušené"
        case "SUSPENDED": "Pozastavené"
        default: s
        }
    }

    static func entry(_ s: String?) -> String {
        switch s {
        case "CONFIRMED": "Potvrzená účast"
        case "UNCONFIRMED": "Účast nepotvrzená"
        case "WITHDRAWN": "Odhlášen"
        case "NOT_QUALIFIED": "Nekvalifikoval se"
        case "NOT_PARTICIPATING": "Nehraje"
        case "ROTATION_LOCKED": "Blokovaný rotací"
        case "AVAILABLE": "K dispozici"
        default: "Bez kola"
        }
    }

    /// Krátká verze stavu pro řádky seznamu.
    static func entryShort(_ s: String?) -> String {
        switch s {
        case "CONFIRMED": "Hraje"
        case "UNCONFIRMED": "Nepotvrzeno"
        case "WITHDRAWN": "Odhlášen"
        case "NOT_QUALIFIED": "Nekvalifikován"
        case "NOT_PARTICIPATING": "Nehraje"
        case "ROTATION_LOCKED": "Rotace"
        case "AVAILABLE": "K dispozici"
        default: "Bez kola"
        }
    }

    static func role(_ s: String?) -> String? {
        switch s {
        case "MATCH_WINNER": "Match Winner"
        case "MAXIMUM_HUNTER": "Maximum Hunter"
        case "FINISHER": "Finisher"
        case "POWER_SCORER": "Power Scorer"
        case nil: nil
        default: s
        }
    }

    static func roleHelp(_ s: String) -> String {
        switch s {
        case "MATCH_WINNER": "+50 % bodů za výhry v zápasech"
        case "MAXIMUM_HUNTER": "+50 % bodů za 180"
        case "FINISHER": "+50 % bodů za checkouty"
        case "POWER_SCORER": "+50 % bodů za průměr"
        default: ""
        }
    }

    static func roles(profile: String) -> [String] {
        profile == "ADVANCED" ? ["MAXIMUM_HUNTER", "FINISHER", "POWER_SCORER"] : ["MATCH_WINNER"]
    }

    static func event(_ s: String) -> String {
        switch s {
        case "MATCH_WIN": "Výhra v zápase"
        case "MATCH_LOSS": "Prohra"
        case "LEG_WON": "Vyhrané legy"
        case "WALKOVER_WIN": "Postup bez hry"
        case "TOURNAMENT_WIN": "Vítěz turnaje"
        case "MAXIMUM_180": "180"
        case "CHECKOUT_100": "Checkout 100+"
        case "CHECKOUT_100_169": "Checkout 100–169"
        case "CHECKOUT_170": "Checkout 170"
        case "NINE_DARTER": "Nine-darter"
        default: s.hasPrefix("AVERAGE_") ? "Průměr \(s.dropFirst(8))+" : s
        }
    }

    static func transferKind(_ s: String) -> String {
        switch s {
        case "INITIAL": "Sestavení týmu"
        case "FREE": "Přestup zdarma"
        case "PAID": "Placený přestup"
        case "MANDATORY": "Povinná výměna"
        default: s
        }
    }

    static func walletKind(_ s: String) -> String {
        switch s {
        case "STARTING_CAPITAL": "Počáteční kapitál"
        case "PURCHASE": "Nákup hráče"
        case "SALE": "Prodej hráče"
        case "REWARD": "Odměna za kolo"
        case "REWARD_CORRECTION": "Oprava odměny"
        case "ADMIN_ADJUSTMENT": "Úprava správcem"
        default: s
        }
    }

    static func chipSymbol(_ code: String) -> String {
        switch code {
        case "TRIPLE_CAPTAIN": "3.circle.fill"
        case "MONEY_BOOST": "sterlingsign.circle.fill"
        case "FREE_PASS": "arrow.triangle.2.circlepath.circle.fill"
        case "MAXIMUM_STORM": "bolt.circle.fill"
        case "GIANT_KILLER": "figure.martial.arts"
        case "ALL_IN": "flame.circle.fill"
        case "POWER_SURGE": "bolt.circle.fill"
        case "BIG_FISH": "fish.circle.fill"
        case "PERFECT_AIM": "scope"
        case "WARRIOR_MODE": "shield.lefthalf.filled"
        case "WILDCARD": "arrow.triangle.2.circlepath.circle.fill"
        default: "seal.fill"
        }
    }

    static func emblemSymbol(_ code: String) -> String {
        switch code {
        case "bullseye": "target"
        case "crossed_darts": "arrow.up.right.and.arrow.down.left"
        case "crown", "golden_crown": "crown.fill"
        case "lightning": "bolt.fill"
        case "flame": "flame.fill"
        case "shield": "shield.fill"
        case "wolf": "pawprint.fill"
        case "eagle": "bird.fill"
        case "lion": "pawprint.circle.fill"
        case "star": "star.fill"
        case "treble_twenty": "20.circle.fill"
        case "nine_darter": "9.circle.fill"
        default: "seal.fill"
        }
    }
}
