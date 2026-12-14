import Foundation
import UIKit
import Combine

/// Přihlášení k webovému účtu Dartiqo. Lokální hráčské profily zůstávají, jak jsou.
@MainActor final class DartiqoAccount: ObservableObject {
    static let shared = DartiqoAccount()

    private enum Keys {
        static let server = "dartiqo.server"
        static let discovered = "dartiqo.discoveredServer"
        static let user = "dartiqo.user"
        static let liveSharing = "dartiqo.liveSharing"
        static let guest = "dartiqo.guest"
    }

    @Published private(set) var user: AccountUser?
    /// Hraje se bez účtu na místním profilu. Nic se neodesílá na web.
    @Published private(set) var isGuest = false
    @Published private(set) var serverURL: String
    @Published var liveSharing: Bool {
        didSet { defaults.set(liveSharing, forKey: Keys.liveSharing) }
    }
    private var token: String?
    private let defaults = UserDefaults.standard
    private lazy var live = LiveMatchSync(account: self)
    private lazy var matches = MatchSync(account: self)
    private lazy var moments = MomentSync(account: self)
    /// Poslední revision, kterou jsme propsali do AppStore (brání smyčce push↔pull).
    private var appliedRevision = 0
    private var watchTask: Task<Void, Never>?
    private var pushTask: Task<Void, Never>?
    private var uploadedPushToken: String?
    /// Poslední známý čas zápasu. Mezi šipkami web dopočítává od tohoto snímku.
    private var liveClockMatch: UUID?
    /// Ruční pauza na tabuli. Odchod z aplikace je zvlášť, ať ho návrat do hry smaže i když tabule ještě posílá starý snímek.
    private var liveClockManualPause = false
    private var liveClockAway = false
    private var liveClockPlayed: TimeInterval = 0
    private var liveClockRunning = false
    private var liveClockNotedAt = Date()
    /// Živý stav pro web se skládá mimo klepnutí na číslo, ať se tabule při tom nezasekne.
    private var pendingBoard: (match: Match?, store: AppStore)?
    private var boardPump: Task<Void, Never>?

    private init() {
        let stored = defaults.string(forKey: Keys.server).flatMap(ServerConfig.normalized) ?? ServerConfig.defaultURL
        #if targetEnvironment(simulator)
        let resolved = ServerConfig.isLocal(stored) ? "http://127.0.0.1/dartiqo" : stored
        #else
        let resolved = stored
        #endif
        serverURL = resolved
        liveSharing = defaults.object(forKey: Keys.liveSharing) as? Bool ?? true
        token = TokenStore.read()
        if token != nil, let data = defaults.data(forKey: Keys.user) {
            user = try? JSONDecoder().decode(AccountUser.self, from: data)
            appliedRevision = user?.profileRevision ?? 0
        }
        isGuest = user == nil && defaults.bool(forKey: Keys.guest)
        if resolved != stored { defaults.set(resolved, forKey: Keys.server) }
    }

    var isSignedIn: Bool { token != nil && user != nil }

    func continueAsGuest() {
        isGuest = true
        defaults.set(true, forKey: Keys.guest)
    }

    /// Vrátí hosta na přihlašovací obrazovku. Místní profil i jeho hry zůstanou v telefonu.
    func leaveGuest() {
        isGuest = false
        defaults.removeObject(forKey: Keys.guest)
    }

    var api: DartiqoAPI? {
        guard let token, let base = URL(string: serverURL) else { return nil }
        return DartiqoAPI(baseURL: base, token: token)
    }

    func login(server: String, identity: String, password: String) async throws {
        let server = await adoptLocalServer(preferred: server)
        let device = UIDevice.current.name
        let (used, result) = try await retryingOnLocalNetwork(server: server) { base, address in
            (address, try await DartiqoAPI(baseURL: base, token: nil).login(identity: identity, password: password, device: device))
        }
        signIn(server: used, token: result.token, user: result.user)
    }

    func login(server: String, provider: SocialProvider, idToken: String, name: String) async throws {
        let server = await adoptLocalServer(preferred: server)
        let device = UIDevice.current.name
        let (used, result) = try await retryingOnLocalNetwork(server: server) { base, address in
            (address, try await DartiqoAPI(baseURL: base, token: nil).login(with: provider, idToken: idToken, name: name, device: device))
        }
        signIn(server: used, token: result.token, user: result.user)
    }

    private func signIn(server: String, token: String, user: AccountUser) {
        serverURL = server
        defaults.set(server, forKey: Keys.server)
        self.token = token
        TokenStore.save(token)
        persistUser(user)
        appliedRevision = 0
        leaveGuest()
    }

    func logout() async {
        watchTask?.cancel()
        watchTask = nil
        pushTask?.cancel()
        let api = api
        clear()
        await api?.logout()
    }

    /// Pošle FCM token na server. Stejný token se neposílá znovu, dokud se nezmění nebo se uživatel odhlásí.
    func uploadPushToken(_ token: String) async {
        guard isSignedIn, !token.isEmpty, token != uploadedPushToken, let api else { return }
        #if DEBUG
        let environment = "development"
        #else
        let environment = "production"
        #endif
        do {
            try await api.registerPush(token: token, environment: environment)
            uploadedPushToken = token
        } catch APIError.unauthorized {
            clear()
        } catch {}
    }

    /// Na místní síti vymění uloženou adresu za tu, která právě funguje. Veřejný server nechá být.
    func adoptLocalServer(preferred: String? = nil) async -> String {
        let raw = preferred ?? serverURL
        let current = ServerConfig.normalized(raw) ?? raw
        guard ServerConfig.isLocal(current) || ServerConfig.isUnusable(current) else { return current }
        #if targetEnvironment(simulator)
        return pin("http://127.0.0.1/dartiqo")
        #else
        // Adresa, která už odpovídá, platí. Hledá se jen když je stará, špatná nebo na telefonu k ničemu (127.0.0.1).
        if ServerConfig.isUsableLocal(current), await LocalServerDiscovery.responds(current) {
            return current
        }
        if let found = await discoverLocalServer(bonjourWait: ServerConfig.isUsableLocal(current) ? 2.5 : 5) {
            return pin(found)
        }
        return current
        #endif
    }

    #if !targetEnvironment(simulator)
    /// Bonjour, pak projití Wi-Fi, nakonec naposledy nalezená adresa, pokud pořád odpovídá.
    private func discoverLocalServer(bonjourWait: TimeInterval) async -> String? {
        if let found = await LocalServerDiscovery.find(timeout: bonjourWait), ServerConfig.isUsableLocal(found) {
            defaults.set(found, forKey: Keys.discovered)
            return found
        }
        if let found = await LocalServerDiscovery.scan(), ServerConfig.isUsableLocal(found) {
            defaults.set(found, forKey: Keys.discovered)
            return found
        }
        if let cached = defaults.string(forKey: Keys.discovered), ServerConfig.isUsableLocal(cached),
           await LocalServerDiscovery.responds(cached) {
            return cached
        }
        return nil
    }
    #endif

    /// Když přihlášení na místní adrese selže sítí, adresu najde znovu a zkusí to ještě jednou.
    private func retryingOnLocalNetwork<T>(server: String, _ attempt: (URL, String) async throws -> T) async throws -> T {
        guard let base = URL(string: server) else { throw APIError.badServer }
        do {
            return try await attempt(base, server)
        } catch APIError.network(let message) {
            #if targetEnvironment(simulator)
            throw APIError.network(message)
            #else
            guard ServerConfig.isLocal(server) || ServerConfig.isUnusable(server),
                  let found = await discoverLocalServer(bonjourWait: 4),
                  found != server, let retryBase = URL(string: found) else {
                throw APIError.network(message + Self.localHint(for: server))
            }
            return try await attempt(retryBase, found)
            #endif
        }
    }

    private static func localHint(for server: String) -> String {
        guard ServerConfig.isLocal(server) || ServerConfig.isUnusable(server) else { return "" }
        return "\nTelefon musí být ve stejné Wi-Fi jako Mac, v Nastavení musí mít Dartiqo povolenou místní síť a na Macu musí běžet XAMPP (Apache)."
    }

    private func pin(_ url: String) -> String {
        if url != serverURL {
            serverURL = url
            defaults.set(url, forKey: Keys.server)
        }
        return url
    }

    /// Ověří token a stáhne profil včetně fotky z webu.
    func refresh(into appStore: AppStore? = nil) async {
        _ = await adoptLocalServer()
        guard let api else { return }
        do {
            let remote = try await api.me()
            await applyRemote(remote, into: appStore)
        } catch APIError.unauthorized {
            clear()
        } catch {}
    }

    /// Průběžné stahování změn z webu, dokud je aplikace v popředí.
    func startWatching(store: AppStore) {
        watchTask?.cancel()
        watchTask = Task { [weak self] in
            while !Task.isCancelled {
                await self?.refresh(into: store)
                try? await Task.sleep(nanoseconds: 2_500_000_000)
            }
        }
    }

    func stopWatching() {
        watchTask?.cancel()
        watchTask = nil
    }

    /// Odešle jméno / fotku na web (debounce, ať rychlé klepnutí nebombarduje API).
    func pushLocalProfile(name: String?, photoJPEG: Data?, clearPhoto: Bool, store: AppStore) {
        pushTask?.cancel()
        pushTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 350_000_000)
            guard !Task.isCancelled else { return }
            await self?.sendProfile(name: name, photoJPEG: photoJPEG, clearPhoto: clearPhoto, appStore: store)
        }
    }

    private func sendProfile(name: String?, photoJPEG: Data?, clearPhoto: Bool, appStore: AppStore) async {
        guard let api else { return }
        var photo: DartiqoAPI.ProfilePhotoUpdate = .unchanged
        if clearPhoto {
            photo = .clear
        } else if let photoJPEG {
            photo = .dataURL("data:image/jpeg;base64,\(photoJPEG.base64EncodedString())")
        }
        do {
            let (remote, moderation) = try await api.updateProfileModerated(first: name, photo: photo)
            // Safety Shield: nové jméno a fotka platí na webu až po schválení. Do té doby je vidí jen hráč
            // (v telefonu zůstávají); zamítnutá změna se vrátí na to, co má účet na webu.
            let photoPending = moderation?.photo.map { $0.state != .approved } ?? false
            await applyRemote(remote, into: appStore, forcePhoto: photoPending ? nil : photoJPEG, cleared: clearPhoto && !photoPending)
            if name != nil {
                SafetyCenter.shared.track(.profileName, moderation?.name) { [weak self] result in
                    guard result?.state.isRejected == true else { return }
                    Task { await self?.revertProfile(into: appStore, photo: false) }
                }
            }
            if photoJPEG != nil || clearPhoto {
                SafetyCenter.shared.track(.avatar, moderation?.photo) { [weak self] result in
                    guard result?.state.isRejected == true else { return }
                    Task { await self?.revertProfile(into: appStore, photo: true) }
                }
            }
        } catch APIError.unauthorized {
            clear()
        } catch let rejection as SafetyProfileRejection {
            SafetyCenter.shared.handle(rejection)
            await revertProfile(into: appStore, photo: rejection.moderation.photo != nil)
        } catch {
            // Omezení účtu nebo moc rychlé změny vysvětlí list; lokální změna zůstane
            // a při příštím refreshi se případně srovná.
            SafetyCenter.shared.handle(error)
        }
    }

    /// Zamítnuté jméno nebo fotka: profil v telefonu se vrátí na to, co má účet na webu.
    private func revertProfile(into appStore: AppStore, photo: Bool) async {
        guard let api, let remote = try? await api.me() else { return }
        persistUser(remote)
        if photo {
            let downloaded = remote.photo == nil ? nil : await downloadPhoto(remote.photo)
            appStore.applyAccount(remote, photoJPEG: downloaded, replacePhoto: remote.photo == nil || downloaded != nil)
        } else {
            appStore.applyAccount(remote, photoJPEG: nil, replacePhoto: false)
        }
        appliedRevision = remote.profileRevision
    }

    /// Po opuštění online zápasu znovu načte % dokončených a zápasové XP z webu.
    func refreshMatchCompletion(into appStore: AppStore) async {
        guard let api else { return }
        do {
            let remote = try await api.me()
            persistUser(remote)
            if let completion = remote.matchCompletion {
                appStore.applyServerMatchCompletion(completion, accountID: remote.id)
            }
            if let xp = remote.xp {
                appStore.applyServerXP(xp.total, accountID: remote.id)
            }
        } catch APIError.unauthorized {
            clear()
        } catch {}
    }

    private func applyRemote(_ remote: AccountUser, into appStore: AppStore?, forcePhoto: Data? = nil, cleared: Bool = false) async {
        let revisionChanged = remote.profileRevision != appliedRevision
        persistUser(remote)
        guard let appStore else { return }
        if let completion = remote.matchCompletion {
            appStore.applyServerMatchCompletion(completion, accountID: remote.id)
        }
        if let xp = remote.xp {
            appStore.applyServerXP(xp.total, accountID: remote.id)
        }
        if !revisionChanged && forcePhoto == nil && !cleared { return }

        let jpeg: Data?
        let replacePhoto: Bool
        if cleared {
            jpeg = nil
            replacePhoto = true
        } else if let forcePhoto {
            jpeg = forcePhoto
            replacePhoto = true
        } else if revisionChanged {
            if remote.photo == nil {
                jpeg = nil
                replacePhoto = true
            } else if let downloaded = await downloadPhoto(remote.photo) {
                jpeg = downloaded
                replacePhoto = true
            } else {
                jpeg = nil
                replacePhoto = false
            }
        } else {
            jpeg = nil
            replacePhoto = false
        }
        appStore.applyAccount(remote, photoJPEG: jpeg, replacePhoto: replacePhoto)
        appliedRevision = remote.profileRevision
    }

    private func downloadPhoto(_ path: String?) async -> Data? {
        guard let path, !path.isEmpty else { return nil }
        let absolute: URL?
        if path.hasPrefix("http://") || path.hasPrefix("https://") {
            absolute = URL(string: path)
        } else {
            let root = serverURL.hasSuffix("/") ? serverURL : serverURL + "/"
            absolute = URL(string: path.hasPrefix("/") ? String(path.dropFirst()) : path, relativeTo: URL(string: root))?.absoluteURL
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

    /// Odešle na web dohrané a zrušené zápasy, které tam ještě nejsou, a provede čekající mazání.
    func syncMatches(_ store: AppStore) async {
        await matches.run(store)
        await moments.run(store)
    }

    /// Pošle na web nové a upravené Moments a smaže ty smazané.
    func syncMoments(_ store: AppStore) async {
        await moments.run(store)
    }

    func syncLive(_ match: Match?, store: AppStore) {
        pendingBoard = (match, store)
        guard boardPump == nil else { return }
        boardPump = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 100_000_000)
            guard !Task.isCancelled else {
                boardPump = nil
                return
            }
            let next = pendingBoard
            pendingBoard = nil
            if let next {
                pushLive(next.match, store: next.store)
            }
            boardPump = nil
            if let again = pendingBoard {
                syncLive(again.match, store: again.store)
            }
        }
    }

    private func pushLive(_ match: Match?, store: AppStore) {
        let photos = match.map { livePhotos($0, store: store) } ?? []
        let clock = liveClockSnapshot(match)
        MatchLiveActivity.shared.update(match, paused: clock.paused, played: clock.played, running: clock.running)
        live.update(match, photos: photos, ownerID: store.profile?.id, paused: clock.paused, played: clock.played, running: clock.running)
    }

    /// Zápas právě oznámil ruční pauzu a čas. Odchod z aplikace sem nepatří, ten drží `setLiveAway`.
    func noteLiveClock(paused: Bool, played: TimeInterval, running: Bool, match: Match?, store: AppStore) {
        liveClockMatch = match?.id
        liveClockManualPause = paused
        liveClockPlayed = max(0, played.isFinite ? played : 0)
        liveClockRunning = running && !paused && !liveClockAway
        liveClockNotedAt = Date()
        syncLive(match, store: store)
    }

    /// Aplikace odešla do pozadí, nebo se do ní hráč vrátil. Návrat zruší pauzu na webu hned, i mezi šipkami.
    func setLiveAway(_ away: Bool) {
        liveClockAway = away
        if away { liveClockRunning = false }
    }

    private func liveClockSnapshot(_ match: Match?) -> (paused: Bool, played: Int, running: Bool) {
        guard let match else { return (false, 0, false) }
        let banked = Int((match.playSeconds ?? 0).rounded())
        guard match.id == liveClockMatch else { return (false, max(0, banked), false) }
        var seconds = liveClockPlayed
        if liveClockRunning {
            seconds += Date().timeIntervalSince(liveClockNotedAt)
        }
        let played = Int(max(0, seconds).rounded())
        if match.finished { return (false, played, false) }
        let paused = liveClockManualPause || liveClockAway
        return (paused, played, liveClockRunning && !paused)
    }

    /// Stejné portréty jako na hřišti. Bot bere fotku úrovně až na webu, ghost bere portrét profilu.
    private func livePhotos(_ match: Match, store: AppStore) -> [Data?] {
        match.players.indices.map { index in
            let player = match.players[index]
            if player.botLevel != nil { return nil }
            if match.isGhost(index) { return store.profile?.photoJPEG }
            return store.photo(for: player.id)
        }
    }

    func handleUnauthorized() {
        clear()
    }

    private func persistUser(_ user: AccountUser) {
        self.user = user
        defaults.set(try? JSONEncoder().encode(user), forKey: Keys.user)
    }

    private func clear() {
        SafetyCenter.shared.reset()
        token = nil
        user = nil
        appliedRevision = 0
        uploadedPushToken = nil
        TokenStore.save(nil)
        defaults.removeObject(forKey: Keys.user)
    }
}
