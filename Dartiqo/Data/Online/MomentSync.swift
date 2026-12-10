import Foundation

/// Moment, jak ho vrací server (tabulka moments). Video a náhled se stahují zvlášť.
struct RemoteMoment: Decodable {
    var id: String
    var createdAt: String
    var kind: MomentKind
    var comment: String
    var matchID: String
    var matchTitle: String
    var matchStartedAt: String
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

    var uuid: UUID? { UUID(uuidString: id) }

    /// Moment do galerie, s videem a náhledem pod danými jmény souborů.
    func local(videoFile: String, thumbnailFile: String?) -> Moment? {
        let iso = ISO8601DateFormatter()
        guard let uuid, let matchUUID = UUID(uuidString: matchID),
              let created = iso.date(from: createdAt), let started = iso.date(from: matchStartedAt) else { return nil }
        return Moment(
            id: uuid, createdAt: created, kind: kind, comment: comment, matchID: matchUUID,
            matchTitle: matchTitle, matchStartedAt: started, playerName: playerName, leg: leg, set: set,
            visitInLeg: visitInLeg, credited: credited, remaining: remaining, darts: darts, score: score,
            duration: duration, videoFile: videoFile, thumbnailFile: thumbnailFile
        )
    }
}

extension DartiqoAPI {
    func moments() async throws -> [RemoteMoment] {
        try await send("api/v1/moments", method: "GET").moments ?? []
    }

    func saveMoment(id: UUID, body: Data) async throws {
        _ = try await send("api/v1/moments/\(id.uuidString.lowercased())", body: body)
    }

    func deleteMoment(id: UUID) async throws {
        _ = try await send("api/v1/moments/\(id.uuidString.lowercased())/delete", body: Data("{}".utf8))
    }

    /// Pošle video a náhled jako multipart/form-data.
    func uploadMomentMedia(id: UUID, video: URL, thumbnail: URL?) async throws {
        let boundary = "dartiqo-\(UUID().uuidString)"
        var body = Data()
        func part(_ name: String, file: URL, type: String) throws {
            body.append(Data("--\(boundary)\r\nContent-Disposition: form-data; name=\"\(name)\"; filename=\"\(file.lastPathComponent)\"\r\nContent-Type: \(type)\r\n\r\n".utf8))
            body.append(try Data(contentsOf: file))
            body.append(Data("\r\n".utf8))
        }
        try part("video", file: video, type: "video/mp4")
        if let thumbnail, FileManager.default.fileExists(atPath: thumbnail.path) {
            try part("thumbnail", file: thumbnail, type: "image/jpeg")
        }
        body.append(Data("--\(boundary)--\r\n".utf8))

        var request = URLRequest(url: baseURL.appending(path: "api/v1/moments/\(id.uuidString.lowercased())/media"))
        request.httpMethod = "POST"
        request.timeoutInterval = 120
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
        if let token { request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization") }
        request.httpBody = body
        try await check(request)
    }

    /// Stáhne video nebo náhled Momentu do souboru `destination`.
    func downloadMomentFile(id: UUID, file: String, to destination: URL) async throws {
        var request = URLRequest(url: baseURL.appending(path: "api/v1/moments/\(id.uuidString.lowercased())/\(file)"))
        request.timeoutInterval = 120
        if let token { request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization") }
        let data = try await check(request)
        try data.write(to: destination, options: .atomic)
    }

    @discardableResult
    private func check(_ request: URLRequest) async throws -> Data {
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await APIConnection.shared.data(for: request)
        } catch {
            throw APIError.network(error.localizedDescription)
        }
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        let message = (try? JSONDecoder().decode(Response.self, from: data))?.message
        if status == 401 { throw APIError.unauthorized(message ?? "Přihlášení vypršelo.") }
        guard (200..<300).contains(status) else { throw APIError.server(message ?? "Server odpověděl chybou \(status).") }
        return data
    }
}

/// Ukládá Moments na web: údaje do tabulky moments, video a náhled zvlášť.
/// Po přeinstalaci stáhne zpátky ty, které telefon nemá.
@MainActor final class MomentSync {
    private unowned let account: DartiqoAccount
    private var running = false
    private var again = false
    private let encoder: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }()

    init(account: DartiqoAccount) {
        self.account = account
    }

    func run(_ store: AppStore) async {
        guard !running else { again = true; return }
        running = true
        defer { running = false }
        repeat {
            again = false
            await pass(store)
        } while again
    }

    private func pass(_ store: AppStore) async {
        // Stejná pojistka jako u zápasů: Moments jdou jen na účet, ke kterému patří hrající profil.
        guard let api = account.api, let profile = store.profile, let accountID = account.user?.id, profile.accountID == accountID else { return }
        let moments = MomentStore.shared
        do {
            for id in moments.pendingDeletes {
                try await api.deleteMoment(id: id)
                moments.deleteSynced(id)
            }
            var remote = Dictionary(try await api.moments().compactMap { r in r.uuid.map { ($0, r) } }, uniquingKeysWith: { a, _ in a })

            for moment in moments.moments {
                do {
                    let known = remote[moment.id]
                    if known == nil || moments.needsDetails(moment.id) {
                        try await api.saveMoment(id: moment.id, body: try encoder.encode(moment))
                        moments.detailsSynced(moment.id, comment: moment.comment)
                    }
                    if known?.hasVideo != true {
                        try await api.uploadMomentMedia(id: moment.id, video: moments.videoURL(moment), thumbnail: moments.thumbnailURL(moment))
                    }
                    remote[moment.id] = nil
                } catch APIError.server, is EncodingError {
                    // Moment, který server odmítl, by frontu blokoval napořád. Zkusí se při další synchronizaci.
                    remote[moment.id] = nil
                }
            }

            // Co je na webu a v telefonu ne: po přeinstalaci nebo z jiného telefonu.
            for item in remote.values where item.hasVideo {
                guard let id = item.uuid, !moments.pendingDeletes.contains(id) else { continue }
                let video = "\(id.uuidString).mp4"
                let thumb = item.hasThumbnail ? "\(id.uuidString).jpg" : nil
                do {
                    try await api.downloadMomentFile(id: id, file: "video", to: MomentStore.folder.appendingPathComponent(video))
                    if let thumb {
                        try? await api.downloadMomentFile(id: id, file: "thumbnail", to: MomentStore.folder.appendingPathComponent(thumb))
                    }
                    if let moment = item.local(videoFile: video, thumbnailFile: thumb) {
                        moments.restore(moment)
                    }
                } catch APIError.server {
                    continue
                }
            }
        } catch APIError.unauthorized {
            account.handleUnauthorized()
        } catch {
            // Bez sítě se zkusí znovu při dalším otevření aplikace nebo po dalším Momentu.
        }
    }
}
