import Foundation

/// Klient Tournament Hubu (`/api/v1/tournaments`): reálné šipkové turnaje, které najde DartRadar AI
/// nebo přidají hráči a organizátoři. Vše ověřuje server; aplikace jen zobrazuje a posílá akce hráče.
struct TournamentsAPI {
    var baseURL: URL
    var token: String

    @MainActor init?(account: DartiqoAccount? = nil) {
        let account = account ?? .shared
        guard let api = account.api, let token = api.token else { return nil }
        baseURL = api.baseURL
        self.token = token
        #if DEBUG
        if let override = ProcessInfo.processInfo.environment["DARTIQO_TOURNAMENTS_SERVER"], let url = URL(string: override) {
            baseURL = url
        }
        #endif
    }

    // MARK: Objevování

    func meta() async throws -> TournamentMeta {
        try await request(TournamentMeta.self, "api/v1/tournaments/meta", method: "GET")
    }

    func home(near: TournamentCoordinate?, type: TournamentDartType?) async throws -> TournamentHomeSections {
        var q: [String: String] = [:]
        if let near { q["lat"] = String(near.lat); q["lng"] = String(near.lng) }
        if let type { q["type"] = type.rawValue }
        return try await request(TournamentHomeSections.self, "api/v1/tournaments/home", method: "GET", query: q)
    }

    func search(_ filter: TournamentFilter, offset: Int = 0) async throws -> TournamentPage {
        try await request(TournamentPage.self, "api/v1/tournaments", method: "GET", query: filter.query(offset: offset))
    }

    func map(box: TournamentBox, filter: TournamentFilter) async throws -> TournamentMapPage {
        var q = filter.query(offset: 0)
        q["bbox"] = box.query
        return try await request(TournamentMapPage.self, "api/v1/tournaments/map", method: "GET", query: q)
    }

    func calendar(from: String, to: String, filter: TournamentFilter) async throws -> TournamentPage {
        var q = filter.query(offset: 0)
        q["from"] = from
        q["to"] = to
        q.removeValue(forKey: "when")
        return try await request(TournamentPage.self, "api/v1/tournaments/calendar", method: "GET", query: q)
    }

    func saved() async throws -> TournamentPage {
        try await request(TournamentPage.self, "api/v1/tournaments/saved", method: "GET")
    }

    func mine(past: Bool = false) async throws -> TournamentMine {
        try await request(TournamentMine.self, "api/v1/tournaments/mine", method: "GET", query: past ? ["past": "1"] : [:])
    }

    func detail(_ id: String, near: TournamentCoordinate?) async throws -> Tournament {
        var q: [String: String] = [:]
        if let near { q["lat"] = String(near.lat); q["lng"] = String(near.lng) }
        return try await request(DetailResponse.self, "api/v1/tournaments/\(id)", method: "GET", query: q).tournament
    }

    // MARK: Akce hráče

    func setSaved(_ id: String, _ on: Bool) async throws {
        _ = try await request(OK.self, "api/v1/tournaments/\(id)/save", body: ["on": on ? "1" : "0"])
    }

    func attend(_ id: String, status: TournamentAttendance?, visibility: String = "friends") async throws -> AttendResult {
        try await request(AttendResult.self, "api/v1/tournaments/\(id)/attend", body: ["status": status?.rawValue ?? "none", "visibility": visibility])
    }

    func report(_ id: String, reason: String, note: String) async throws -> String {
        try await request(MessageResult.self, "api/v1/tournaments/\(id)/report", body: ["reason": reason, "note": note]).message ?? "Díky."
    }

    func calendarFile(_ id: String) async throws -> URL {
        var request = URLRequest(url: baseURL.appending(path: "api/v1/tournaments/\(id)/calendar.ics"))
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        let (data, response) = try await APIConnection.shared.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw TournamentAPIError(message: "Kalendář se nepodařilo stáhnout.", status: 0) }
        let url = FileManager.default.temporaryDirectory.appending(path: "turnaj-\(id.prefix(8)).ics")
        try data.write(to: url, options: .atomic)
        return url
    }

    func posterData(_ id: String) async throws -> Data {
        var request = URLRequest(url: baseURL.appending(path: "api/v1/tournaments/\(id)/poster"))
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        let (data, response) = try await APIConnection.shared.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw TournamentAPIError(message: "Plakát není k dispozici.", status: 404) }
        return data
    }

    // MARK: Komentáře a chat

    func comments(_ id: String, channel: TournamentChannel, before: Int? = nil) async throws -> [TournamentComment] {
        var q = ["channel": channel.rawValue]
        if let before { q["before"] = String(before) }
        return try await request(CommentsResponse.self, "api/v1/tournaments/\(id)/comments", method: "GET", query: q).comments
    }

    func postComment(_ id: String, channel: TournamentChannel, body: String) async throws -> [TournamentComment] {
        try await request(CommentsResponse.self, "api/v1/tournaments/\(id)/comments", body: ["channel": channel.rawValue, "body": body]).comments
    }

    func deleteComment(_ commentId: String) async throws {
        _ = try await request(OK.self, "api/v1/tournaments/comments/\(commentId)/delete", body: [:])
    }

    /// Pozve kamarády (Tournament Message Card do jejich zpráv).
    func invite(_ id: String, friends: [String]) async throws -> Int {
        try await request(InviteResult.self, "api/v1/tournaments/\(id)/invite", body: ["friends": friends]).sent
    }

    // MARK: Radar, Finder, přidání turnaje

    func radar() async throws -> TournamentRadar {
        try await request(RadarResponse.self, "api/v1/tournaments/radar", method: "GET").radar
    }

    func saveRadar(_ radar: TournamentRadar) async throws -> TournamentRadar {
        try await request(RadarResponse.self, "api/v1/tournaments/radar", body: radar.payload).radar
    }

    func finder(_ question: String, near: TournamentCoordinate?, web: Bool) async throws -> TournamentFinderResult {
        var body: [String: Any] = ["q": question, "web": web ? "1" : "0"]
        if let near { body["lat"] = near.lat; body["lng"] = near.lng }
        return try await request(TournamentFinderResult.self, "api/v1/tournaments/finder", body: body, timeout: 120)
    }

    /// AI Poster Scan: fotka, screenshot nebo PDF → předvyplněný formulář.
    func scan(file data: Data, filename: String, mime: String) async throws -> TournamentScanResult {
        let boundary = "dartiqo-\(UUID().uuidString)"
        var body = Data()
        body.append(Data("--\(boundary)\r\nContent-Disposition: form-data; name=\"file\"; filename=\"\(filename)\"\r\nContent-Type: \(mime)\r\n\r\n".utf8))
        body.append(data)
        body.append(Data("\r\n--\(boundary)--\r\n".utf8))
        var request = URLRequest(url: baseURL.appending(path: "api/v1/tournaments/scan"))
        request.httpMethod = "POST"
        request.timeoutInterval = 120
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
        request.httpBody = body
        return try await perform(TournamentScanResult.self, request)
    }

    func importURL(_ url: String) async throws -> TournamentScanResult {
        try await request(TournamentScanResult.self, "api/v1/tournaments/import-url", body: ["url": url], timeout: 120)
    }

    func submit(_ form: TournamentForm, posterToken: String?) async throws -> TournamentSubmitResult {
        var body: [String: Any] = ["tournament": form.payload]
        if let posterToken { body["posterToken"] = posterToken }
        return try await request(TournamentSubmitResult.self, "api/v1/tournaments/submit", body: body)
    }

    // MARK: Organizátor

    func claim(_ id: String, organization: String, role: String, contact: String, evidence: String) async throws -> String {
        try await request(MessageResult.self, "api/v1/tournaments/\(id)/claim",
                          body: ["organization": organization, "role": role, "contact": contact, "evidence": evidence]).message ?? "Odesláno."
    }

    /// Úprava organizátorem; posílej jen změněná pole (camelCase).
    func edit(_ id: String, payload: [String: Any]) async throws -> [String] {
        try await request(EditResult.self, "api/v1/tournaments/\(id)/edit", body: payload).changed
    }

    func setStatus(_ id: String, status: String, reason: String) async throws {
        _ = try await request(OK.self, "api/v1/tournaments/\(id)/status", body: ["status": status, "reason": reason])
    }

    func postUpdate(_ id: String, body: String) async throws {
        _ = try await request(OK.self, "api/v1/tournaments/\(id)/updates", body: ["body": body])
    }

    // MARK: Přenos

    private struct DetailResponse: Decodable { var tournament: Tournament }
    private struct OK: Decodable { var ok: Bool? }
    private struct MessageResult: Decodable { var message: String? }
    private struct CommentsResponse: Decodable { var comments: [TournamentComment] }
    private struct InviteResult: Decodable { var sent: Int }
    private struct RadarResponse: Decodable { var radar: TournamentRadar }
    private struct EditResult: Decodable { var changed: [String] }
    private struct Failure: Decodable { var message: String? }

    struct AttendResult: Decodable {
        var myStatus: TournamentAttendance?
        var goingCount: Int
        var interestedCount: Int
        var notice: String?
    }

    private func request<T: Decodable>(_ type: T.Type, _ path: String, method: String = "POST", query: [String: String] = [:], body: [String: Any]? = nil, timeout: TimeInterval = 30) async throws -> T {
        var url = baseURL.appending(path: path)
        if !query.isEmpty {
            url.append(queryItems: query.sorted { $0.key < $1.key }.map { URLQueryItem(name: $0.key, value: $0.value) })
        }
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.timeoutInterval = timeout
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        if let body {
            request.httpBody = try JSONSerialization.data(withJSONObject: body)
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }
        return try await perform(type, request)
    }

    private func perform<T: Decodable>(_ type: T.Type, _ request: URLRequest) async throws -> T {
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await APIConnection.shared.data(for: request)
        } catch {
            throw APIError.network(error.localizedDescription)
        }
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard (200..<300).contains(status) else {
            let failure = try? JSONDecoder().decode(Failure.self, from: data)
            if status == 401 { throw APIError.unauthorized(failure?.message ?? "Přihlášení vypršelo.") }
            throw TournamentAPIError(message: failure?.message ?? "Server odpověděl chybou \(status).", status: status)
        }
        do {
            return try JSONDecoder().decode(T.self, from: data)
        } catch {
            throw TournamentAPIError(message: "Odpověď serveru se nepodařilo přečíst.", status: status)
        }
    }
}

struct TournamentAPIError: LocalizedError {
    var message: String
    var status: Int
    var errorDescription: String? { message }
}
