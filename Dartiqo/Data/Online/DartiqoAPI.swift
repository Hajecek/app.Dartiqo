import Foundation
import Security

/// Adresa webu Dartiqo. Uživatel ji může změnit v Nastavení → Dartiqo účet.
enum ServerConfig {
#if DEBUG
    /// Simulátor z toho udělá 127.0.0.1. Telefon tuhle adresu nepoužije, najde Mac přes Bonjour.
    static let defaultURL = "http://127.0.0.1/dartiqo"
#else
    static let defaultURL = "https://dartiqo.cz"
#endif

    /// Ořízne mezery a koncové lomítko. Bez http(s) a hostitele vrátí `nil`.
    static func normalized(_ raw: String) -> String? {
        var text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        while text.hasSuffix("/") { text.removeLast() }
        guard let url = URL(string: text), let scheme = url.scheme?.lowercased(),
              scheme == "http" || scheme == "https", url.host?.isEmpty == false else { return nil }
        return text
    }

    /// Místní XAMPP. Veřejný server, třeba dartiqo.cz, se sám nepřepisuje.
    static func isLocal(_ raw: String) -> Bool {
        guard let host = URL(string: raw)?.host?.lowercased() else { return false }
        if host == "localhost" || host.hasSuffix(".local") { return true }
        let parts = host.split(separator: ".").compactMap { Int($0) }
        guard parts.count == 4, parts.allSatisfy({ (0...255).contains($0) }) else { return false }
        if parts[0] == 10 || parts[0] == 127 { return true }
        if parts[0] == 192 && parts[1] == 168 { return true }
        if parts[0] == 172 && (16...31).contains(parts[1]) { return true }
        return false
    }

    /// localhost a 127.0.0.1 na telefonu nejsou Mac. Na simulátoru jo.
    static func isLoopback(_ raw: String) -> Bool {
        guard let host = host(of: raw) else { return false }
        return host == "localhost" || host == "127.0.0.1" || host == "::1"
    }

    /// Link-local IPv6 (`fe80::…%en0`) URLSession nedovolí a požadavek na ní vždy vyprší.
    static func isUnusable(_ raw: String) -> Bool {
        let host = host(of: raw) ?? raw.lowercased()
        if host.contains("fe80") || host.contains("%") { return true }
        if host.contains(":") { return true }
        return false
    }

    /// Adresa, na kterou se telefon na místní síti opravdu dovolá.
    static func isUsableLocal(_ raw: String) -> Bool {
        guard let clean = normalized(raw), isLocal(clean), !isLoopback(clean), !isUnusable(clean) else { return false }
        return true
    }

    private static func host(of raw: String) -> String? {
        URL(string: raw)?.host?.lowercased()
    }
}

struct AccountUser: Codable, Equatable {
    var id: Int
    /// Veřejné id účtu (Dartiqo Social, online zápasy). Starší uložený účet ho nemá.
    var publicId: String?
    var username: String
    var email: String
    var first: String
    var last: String
    /// Relativní cesta na serveru, např. /uploads/avatars/….jpg?v=3
    var photo: String?
    var profileRevision: Int
    /// Bilance dokončených zápasů z tabulky matches na serveru.
    var matchCompletion: MatchCompletionSnapshot?
    /// Zápasové XP spočítané na webu. Trénink v telefonu se k tomu přičítá zvlášť.
    var xp: AccountXP?

    var fullName: String { "\(first) \(last)".trimmingCharacters(in: .whitespaces) }

    enum CodingKeys: String, CodingKey {
        case id, username, email, first, last, photo, profileRevision, matchCompletion, xp
    }

    init(id: Int, username: String, email: String, first: String, last: String, photo: String? = nil, profileRevision: Int = 1, matchCompletion: MatchCompletionSnapshot? = nil, xp: AccountXP? = nil) {
        self.id = id
        self.username = username
        self.email = email
        self.first = first
        self.last = last
        self.photo = photo
        self.profileRevision = profileRevision
        self.matchCompletion = matchCompletion
        self.xp = xp
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(Int.self, forKey: .id)
        username = try c.decode(String.self, forKey: .username)
        email = try c.decode(String.self, forKey: .email)
        first = try c.decode(String.self, forKey: .first)
        last = try c.decode(String.self, forKey: .last)
        photo = try c.decodeIfPresent(String.self, forKey: .photo)
        profileRevision = try c.decodeIfPresent(Int.self, forKey: .profileRevision) ?? 1
        matchCompletion = try c.decodeIfPresent(MatchCompletionSnapshot.self, forKey: .matchCompletion)
        xp = try c.decodeIfPresent(AccountXP.self, forKey: .xp)
    }
}

/// Level a XP z webu. Křivka je stejná jako `PlayerLevel` v aplikaci.
struct AccountXP: Codable, Equatable {
    var total: Int
    var level: Int
    var intoLevel: Int
    var needed: Int
}

/// Hráč z hledání na serveru. E-mail se do aplikace neposílá.
struct DirectoryPerson: Codable, Identifiable, Equatable {
    var id: Int
    var username: String
    var first: String
    var last: String
    var photo: String?
    /// none, outgoing, incoming, accepted nebo declined. Starší odpověď klíč nemá.
    var relation: String?
    /// Veřejné id účtu. Online zápas ho používá jako id hráče.
    var publicId: String?

    var fullName: String { "\(first) \(last)".trimmingCharacters(in: .whitespaces) }
}

struct FriendRecord: Codable, Equatable {
    struct Career: Codable, Equatable {
        var played: Int
        var wins: Int
        var losses: Int
        var draws: Int
        var average: Double?

        var winRate: Int? {
            played == 0 ? nil : Int((Double(wins) / Double(played) * 100).rounded())
        }
    }

    struct Mutual: Codable, Equatable {
        var wins: Int
        var losses: Int
        var draws: Int

        var played: Int { wins + losses + draws }
    }

    struct Game: Codable, Equatable, Identifiable {
        var id: String
        var when: String
        var mode: String
        var title: String
        var score: String
        var result: String
        var label: String
        var mine: Bool
        var myAverage: Double?
        var theirAverage: Double?
    }

    var career: Career
    var mutual: Mutual
    var myAverage: Double?
    var theirAverage: Double?
    var standing: String
    var games: [Game]
}

struct FriendSummary: Codable, Equatable {
    var career: FriendRecord.Career
    var mutual: FriendRecord.Mutual
}

struct FriendLink: Codable, Identifiable, Equatable {
    var id: Int
    var status: String
    var user: DirectoryPerson
    /// Bilance a průměr. Starší odpověď klíč nemá a žádosti ho nenesou.
    var summary: FriendSummary?
}

struct FriendBook: Equatable {
    var friends: [FriendLink]
    var incoming: [FriendLink]
    var outgoing: [FriendLink]

    static let empty = FriendBook(friends: [], incoming: [], outgoing: [])
}

enum APIError: LocalizedError {
    case badServer
    case unauthorized(String)
    case server(String)
    case network(String)

    var errorDescription: String? {
        switch self {
        case .badServer: return "Zadej adresu serveru, třeba http://localhost/dartiqo."
        case .unauthorized(let message), .server(let message): return message
        case .network(let message): return "Server není dostupný. \(message)"
        }
    }
}

enum SocialProvider: String {
    case apple, google

    var title: String { self == .apple ? "Apple" : "Google" }
}

/// Vlastní relace pro API. Sdílená URLSession si po tisících požadavků na localhost
/// nechá mrtvé spojení a další požadavek na něm čeká, dokud nevyprší čas.
final class APIConnection: @unchecked Sendable {
    static let shared = APIConnection()

    private let lock = NSLock()
    private var session: URLSession
    /// Kolik požadavků má relaci právě půjčenou (i tu už vyměněnou).
    private var borrowed: [ObjectIdentifier: Int] = [:]

    /// Nahrávání velkých souborů (videa): delší limity než běžné požadavky.
    private let uploadSession: URLSession = {
        let config = URLSessionConfiguration.ephemeral
        config.waitsForConnectivity = false
        config.timeoutIntervalForRequest = 90
        config.timeoutIntervalForResource = 600
        config.httpShouldSetCookies = false
        config.urlCache = nil
        return URLSession(configuration: config)
    }()

    private init() {
        session = Self.make()
    }

    /// Nahraje tělo požadavku ze souboru. `progress` dostává podíl odeslaných bajtů (0…1).
    func upload(for request: URLRequest, fromFile file: URL, progress: (@Sendable (Double) -> Void)? = nil) async throws -> (Data, URLResponse) {
        let local = ServerConfig.isLocal(request.url?.absoluteString ?? "")
        let delegate = progress.map(UploadProgressDelegate.init)
        return try await uploadSession.upload(for: Self.prepared(request, local: local), fromFile: file, delegate: delegate)
    }

    func data(for request: URLRequest) async throws -> (Data, URLResponse) {
        let local = ServerConfig.isLocal(request.url?.absoluteString ?? "")
        let lease = borrow()
        do {
            defer { giveBack(lease) }
            return try await lease.data(for: Self.prepared(request, local: local))
        } catch let error as URLError where local && Self.resets(error) {
            replace(lease)
        }
        let fresh = borrow()
        defer { giveBack(fresh) }
        return try await fresh.data(for: Self.prepared(request, local: true))
    }

    /// Půjčí současnou relaci. Dokud ji někdo má půjčenou, nesmí se zneplatnit: vytvoření požadavku
    /// na zneplatněné relaci vyhodí výjimku Objective-C, kterou Swift nezachytí, a aplikace spadne.
    private func borrow() -> URLSession {
        lock.lock()
        defer { lock.unlock() }
        borrowed[ObjectIdentifier(session), default: 0] += 1
        return session
    }

    /// Vrátí půjčenou relaci; vyměněná se uklidí, až ji vrátí poslední požadavek.
    private func giveBack(_ lease: URLSession) {
        lock.lock()
        let key = ObjectIdentifier(lease)
        let left = (borrowed[key] ?? 1) - 1
        borrowed[key] = left > 0 ? left : nil
        let retired = left <= 0 && lease !== session
        lock.unlock()
        if retired { lease.finishTasksAndInvalidate() }
    }

    /// Vymění relaci, na které požadavek selhal. Když ji mezitím vyměnil jiný požadavek, nedělá nic.
    /// Volá se až po `giveBack`: jestli ji ještě někdo má, uklidí ji poslední `giveBack`.
    private func replace(_ failed: URLSession) {
        lock.lock()
        guard failed === session else { return lock.unlock() }
        session = Self.make()
        let idle = borrowed[ObjectIdentifier(failed)] == nil
        lock.unlock()
        if idle { failed.finishTasksAndInvalidate() }
    }

    private static func make() -> URLSession {
        let config = URLSessionConfiguration.ephemeral
        config.waitsForConnectivity = false
        config.timeoutIntervalForRequest = 12
        config.timeoutIntervalForResource = 20
        config.httpMaximumConnectionsPerHost = 8
        config.httpShouldSetCookies = false
        config.requestCachePolicy = .reloadIgnoringLocalCacheData
        config.urlCache = nil
        return URLSession(configuration: config)
    }

    private static func prepared(_ request: URLRequest, local: Bool) -> URLRequest {
        var copy = request
        if local { copy.setValue("close", forHTTPHeaderField: "Connection") }
        return copy
    }

    private static func resets(_ error: URLError) -> Bool {
        switch error.code {
        case .timedOut, .networkConnectionLost, .cannotConnectToHost, .cannotFindHost, .dnsLookupFailed:
            return true
        default:
            return false
        }
    }
}

/// Průběh nahrávání jednoho požadavku (delegát jen pro danou úlohu).
private final class UploadProgressDelegate: NSObject, URLSessionTaskDelegate, Sendable {
    let onProgress: @Sendable (Double) -> Void

    init(_ onProgress: @escaping @Sendable (Double) -> Void) {
        self.onProgress = onProgress
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, didSendBodyData bytesSent: Int64, totalBytesSent: Int64, totalBytesExpectedToSend: Int64) {
        guard totalBytesExpectedToSend > 0 else { return }
        onProgress(min(1, Double(totalBytesSent) / Double(totalBytesExpectedToSend)))
    }
}

struct DartiqoAPI {
    var baseURL: URL
    var token: String?

    struct Response: Decodable {
        var token: String?
        var user: AccountUser?
        var message: String?
        var ids: [String]?
        var matches: [OnlineHistoryRecord]?
        var moments: [RemoteMoment]?
        var people: [DirectoryPerson]?
        var friends: [FriendLink]?
        var incoming: [FriendLink]?
        var outgoing: [FriendLink]?
        var friendship: FriendLink?
        var relation: String?
        var record: FriendRecord?
        /// Safety Shield: změna jména nebo fotky čeká na kontrolu (`POST /me`).
        var moderation: SafetyProfileModeration?

        enum CodingKeys: String, CodingKey {
            case token, user, message, ids, matches, moments, people, friends, incoming, outgoing, friendship, relation, record, moderation
        }

        init() {}

        init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            token = try c.decodeIfPresent(String.self, forKey: .token)
            user = try c.decodeIfPresent(AccountUser.self, forKey: .user)
            message = try c.decodeIfPresent(String.self, forKey: .message)
            ids = try c.decodeIfPresent([String].self, forKey: .ids)
            matches = try c.decodeIfPresent([OnlineHistoryRecord].self, forKey: .matches)
            moments = try c.decodeIfPresent([RemoteMoment].self, forKey: .moments)
            people = try c.decodeIfPresent([DirectoryPerson].self, forKey: .people)
            friends = try c.decodeIfPresent([FriendLink].self, forKey: .friends)
            incoming = try c.decodeIfPresent([FriendLink].self, forKey: .incoming)
            outgoing = try c.decodeIfPresent([FriendLink].self, forKey: .outgoing)
            friendship = try c.decodeIfPresent(FriendLink.self, forKey: .friendship)
            relation = try c.decodeIfPresent(String.self, forKey: .relation)
            record = try c.decodeIfPresent(FriendRecord.self, forKey: .record)
            // Jiný tvar moderace (starší nebo novější server) nesmí shodit celou odpověď.
            moderation = try? c.decodeIfPresent(SafetyProfileModeration.self, forKey: .moderation)
        }
    }

    func login(identity: String, password: String, device: String) async throws -> (token: String, user: AccountUser) {
        let body = try JSONEncoder().encode(["identity": identity, "password": password, "device": device])
        let response = try await send("api/v1/auth/login", body: body)
        guard let token = response.token, let user = response.user else { throw APIError.server("Server vrátil neúplnou odpověď.") }
        return (token, user)
    }

    func login(with provider: SocialProvider, idToken: String, name: String, device: String) async throws -> (token: String, user: AccountUser) {
        let body = try JSONEncoder().encode(["idToken": idToken, "name": name, "device": device])
        let response = try await send("api/v1/auth/social/\(provider.rawValue)", body: body)
        guard let token = response.token, let user = response.user else { throw APIError.server("Server vrátil neúplnou odpověď.") }
        return (token, user)
    }

    func me() async throws -> AccountUser {
        guard let user = try await send("api/v1/me", method: "GET").user else { throw APIError.server("Server vrátil neúplnou odpověď.") }
        return user
    }

    enum ProfilePhotoUpdate {
        case unchanged
        case clear
        case dataURL(String)
    }

    /// Uloží profil na web. Fotku posílej jen když se opravdu mění.
    func updateProfile(
        first: String? = nil,
        last: String? = nil,
        username: String? = nil,
        email: String? = nil,
        photo: ProfilePhotoUpdate = .unchanged,
        privateProfile: Bool? = nil
    ) async throws -> AccountUser {
        try await updateProfileModerated(first: first, last: last, username: username, email: email, photo: photo, privateProfile: privateProfile).user
    }

    /// Jako `updateProfile`, navíc vrátí moderaci jména a fotky (platí až po schválení).
    /// Zamítnutá změna (422) vyhodí `SafetyProfileRejection`.
    func updateProfileModerated(
        first: String? = nil,
        last: String? = nil,
        username: String? = nil,
        email: String? = nil,
        photo: ProfilePhotoUpdate = .unchanged,
        privateProfile: Bool? = nil
    ) async throws -> (user: AccountUser, moderation: SafetyProfileModeration?) {
        var body: [String: Any] = [:]
        if let privateProfile { body["visibility"] = privateProfile ? "private" : "public" }
        if let first { body["first"] = first }
        if let last { body["last"] = last }
        if let username { body["username"] = username }
        if let email { body["email"] = email }
        switch photo {
        case .unchanged: break
        case .clear: body["photo"] = NSNull()
        case .dataURL(let value): body["photo"] = value
        }
        let data = try JSONSerialization.data(withJSONObject: body)
        let response = try await send("api/v1/me", body: data)
        guard let user = response.user else { throw APIError.server("Server vrátil neúplnou odpověď.") }
        return (user, response.moderation)
    }

    func logout() async {
        _ = try? await send("api/v1/auth/logout", body: Data("{}".utf8))
    }

    /// Uloží FCM token k aktuálnímu přihlášení. `environment` je development, nebo production.
    func registerPush(token: String, environment: String) async throws {
        let body = try JSONEncoder().encode(["token": token, "environment": environment])
        _ = try await send("api/v1/devices/push", body: body)
    }

    func matchIDs() async throws -> [String] {
        try await send("api/v1/matches", method: "GET").ids ?? []
    }

    func onlineHistory() async throws -> [OnlineHistoryRecord] {
        try await send("api/v1/matches/online", method: "GET").matches ?? []
    }

    func uploadMatch(id: UUID, body: Data) async throws {
        _ = try await send("api/v1/matches/\(id.uuidString.lowercased())", body: body)
    }

    func deleteMatch(id: UUID) async throws {
        _ = try await send("api/v1/matches/\(id.uuidString.lowercased())/delete", body: Data("{}".utf8))
    }

    func pushLiveMatch(id: UUID, body: Data) async throws {
        _ = try await send("api/v1/live-matches/\(id.uuidString.lowercased())", body: body)
    }

    func friendRecord(_ id: Int) async throws -> FriendRecord {
        guard let record = try await send("api/v1/friends/\(id)", method: "GET").record else {
            throw APIError.server("Server vrátil neúplnou odpověď.")
        }
        return record
    }

    func friendBook() async throws -> FriendBook {
        let response = try await send("api/v1/friends", method: "GET")
        return FriendBook(friends: response.friends ?? [], incoming: response.incoming ?? [], outgoing: response.outgoing ?? [])
    }

    /// Pošle žádost. Když už žádost přišla od něj, rovnou ji přijme.
    func requestFriend(userId: Int) async throws -> (link: FriendLink, relation: String) {
        let body = try JSONSerialization.data(withJSONObject: ["userId": userId])
        let response = try await send("api/v1/friends", body: body)
        guard let link = response.friendship else { throw APIError.server("Server vrátil neúplnou odpověď.") }
        return (link, response.relation ?? link.status)
    }

    func acceptFriend(_ id: Int) async throws -> FriendLink {
        guard let link = try await send("api/v1/friends/\(id)/accept", body: Data("{}".utf8)).friendship else {
            throw APIError.server("Server vrátil neúplnou odpověď.")
        }
        return link
    }

    func declineFriend(_ id: Int) async throws {
        _ = try await send("api/v1/friends/\(id)/decline", body: Data("{}".utf8))
    }

    func cancelFriend(_ id: Int) async throws {
        _ = try await send("api/v1/friends/\(id)/cancel", body: Data("{}".utf8))
    }

    func removeFriend(_ id: Int) async throws {
        _ = try await send("api/v1/friends/\(id)/delete", body: Data("{}".utf8))
    }

    /// Registrovaní hráči podle jména, username, nebo přesného e-mailu.
    func searchPeople(query: String) async throws -> [DirectoryPerson] {
        try await send("api/v1/people", method: "GET", query: [URLQueryItem(name: "q", value: query)]).people ?? []
    }

    func downloadImage(_ path: String?) async -> Data? {
        guard let path, !path.isEmpty else { return nil }
        let absolute: URL?
        if path.hasPrefix("http://") || path.hasPrefix("https://") {
            absolute = URL(string: path)
        } else {
            let root = baseURL.absoluteString.hasSuffix("/") ? baseURL.absoluteString : baseURL.absoluteString + "/"
            let relative = path.hasPrefix("/") ? String(path.dropFirst()) : path
            absolute = URL(string: relative, relativeTo: URL(string: root))?.absoluteURL
        }
        guard let absolute else { return nil }
        var request = URLRequest(url: absolute)
        request.timeoutInterval = 12
        do {
            let (data, response) = try await APIConnection.shared.data(for: request)
            guard (response as? HTTPURLResponse)?.statusCode == 200, !data.isEmpty else { return nil }
            return data
        } catch {
            return nil
        }
    }

    func send(_ path: String, method: String = "POST", body: Data? = nil, query: [URLQueryItem] = []) async throws -> Response {
        guard var components = URLComponents(url: baseURL.appending(path: path), resolvingAgainstBaseURL: false) else {
            throw APIError.badServer
        }
        if !query.isEmpty { components.queryItems = query }
        guard let url = components.url else { throw APIError.badServer }
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.timeoutInterval = 10
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        if let body {
            request.httpBody = body
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }
        if let token {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await APIConnection.shared.data(for: request)
        } catch {
            throw APIError.network(error.localizedDescription)
        }
        let decoded = (try? JSONDecoder().decode(Response.self, from: data)) ?? Response()
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        if status == 401 {
            throw APIError.unauthorized(decoded.message ?? "Přihlášení vypršelo.")
        }
        guard (200..<300).contains(status) else {
            let retryAfter = (response as? HTTPURLResponse)?.value(forHTTPHeaderField: "Retry-After")
            if let safety = SafetyFailure.parse(status: status, data: data, retryAfterHeader: retryAfter) {
                throw SocialHTTPError(status: status, message: decoded.message ?? safety.message, safety: safety)
            }
            // Zamítnuté jméno nebo fotka: 422 s `errors` a `moderation`.
            if status == 422, let moderation = decoded.moderation, moderation.name != nil || moderation.photo != nil {
                throw SafetyProfileRejection(moderation: moderation, serverMessage: decoded.message)
            }
            throw APIError.server(decoded.message ?? "Server odpověděl chybou \(status).")
        }
        return decoded
    }

    func currentOnline() async throws -> OnlineMatch? {
        try await online("api/v1/online-matches/current", method: "GET").match
    }

    func onlineInvites() async throws -> [OnlineInvite] {
        try await online("api/v1/online-invites", method: "GET").invites
    }

    func onlineMatch(_ id: String) async throws -> OnlineSnapshot {
        try await online("api/v1/online-matches/\(id)", method: "GET")
    }

    func createOnline(_ settings: OnlineLobbySettings) async throws -> OnlineMatch {
        let body = try JSONSerialization.data(withJSONObject: settings.body)
        return try await requireMatch(online("api/v1/online-matches", body: body))
    }

    func updateOnline(_ id: String, settings: OnlineLobbySettings) async throws -> OnlineSnapshot {
        let body = try JSONSerialization.data(withJSONObject: settings.body)
        return try await online("api/v1/online-matches/\(id)/settings", body: body)
    }

    func onlineLobbies(kind: String?) async throws -> OnlineSnapshot {
        try await online("api/v1/online-lobbies", method: "GET", query: kind.map { [URLQueryItem(name: "kind", value: $0)] } ?? [])
    }

    func joinPublicOnline(_ id: String) async throws -> OnlineMatch {
        try await requireMatch(online("api/v1/online-matches/\(id)/join", body: Data("{}".utf8)))
    }

    func joinOnline(code: String) async throws -> OnlineMatch {
        let body = try JSONSerialization.data(withJSONObject: ["code": code])
        guard let match = try await online("api/v1/online-matches/join", body: body).match else {
            throw APIError.server("Server vrátil neúplnou odpověď.")
        }
        return match
    }

    func setOnlineReady(_ id: String, ready: Bool) async throws -> OnlineMatch {
        let body = try JSONSerialization.data(withJSONObject: ["ready": ready])
        return try await requireMatch(online("api/v1/online-matches/\(id)/ready", body: body))
    }

    func startOnline(_ id: String) async throws -> OnlineMatch {
        try await requireMatch(online("api/v1/online-matches/\(id)/start", body: Data("{}".utf8)))
    }

    func inviteOnline(_ id: String, userId: Int) async throws -> OnlineSnapshot {
        let body = try JSONSerialization.data(withJSONObject: ["userId": userId])
        return try await online("api/v1/online-matches/\(id)/invites", body: body)
    }

    func acceptOnlineInvite(_ id: Int) async throws -> OnlineMatch {
        try await requireMatch(online("api/v1/online-invites/\(id)/accept", body: Data("{}".utf8)))
    }

    func declineOnlineInvite(_ id: Int) async throws {
        _ = try await online("api/v1/online-invites/\(id)/decline", body: Data("{}".utf8))
    }

    func abandonOnline(_ id: String) async throws {
        _ = try await online("api/v1/online-matches/\(id)/abandon", body: Data("{}".utf8))
    }

    func throwOnlineDart(_ id: String, seq: Int, dart: Dart) async throws -> OnlineMatch {
        let body = try JSONSerialization.data(withJSONObject: [
            "seq": seq,
            "dartId": UUID().uuidString.lowercased(),
            "dart": ["segment": dart.segment, "multiplier": dart.multiplier],
        ])
        return try await requireMatch(online("api/v1/online-matches/\(id)/darts", body: body))
    }

    private func requireMatch(_ snapshot: OnlineSnapshot) throws -> OnlineMatch {
        guard let match = snapshot.match else { throw APIError.server("Server vrátil neúplnou odpověď.") }
        return match
    }

    private func online(_ path: String, method: String = "POST", body: Data? = nil, query: [URLQueryItem] = []) async throws -> OnlineSnapshot {
        var url = baseURL.appending(path: path)
        if !query.isEmpty { url.append(queryItems: query) }
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.timeoutInterval = 12
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        if let body {
            request.httpBody = body
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }
        if let token {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await APIConnection.shared.data(for: request)
        } catch {
            throw APIError.network(error.localizedDescription)
        }
        let decoded = (try? JSONDecoder().decode(OnlineSnapshot.self, from: data)) ?? OnlineSnapshot()
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        if status == 401 {
            throw APIError.unauthorized(decoded.message ?? "Přihlášení vypršelo.")
        }
        guard (200..<300).contains(status) else {
            throw OnlineFailure(message: decoded.message ?? "Server odpověděl chybou \(status).", match: decoded.match)
        }
        return decoded
    }
}

/// Token patří do klíčenky, ne do UserDefaults ani exportu dat.
enum TokenStore {
    private static let service = "app.Dartiqo.api"
    private static let account = "token"

    static func read() -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne,
        ]
        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess, let data = item as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    static func save(_ token: String?) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
        SecItemDelete(query as CFDictionary)
        guard let token else { return }
        var item = query
        item[kSecValueData as String] = Data(token.utf8)
        item[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        SecItemAdd(item as CFDictionary, nil)
    }
}
