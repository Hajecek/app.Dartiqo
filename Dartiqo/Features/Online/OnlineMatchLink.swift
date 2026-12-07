import Foundation
import UIKit
import Combine

/// Napojí obrazovku zápasu na online zápas. Server drží šipky, telefon si z nich přehraje stejný `Match`
/// jako u lokální hry, takže tabule, ceremonie i statistiky vypadají stejně.
@MainActor
final class OnlineMatchLink: ObservableObject {
    /// Lokální hra. Nic neposílá a `MatchView` dál pracuje s rozehraným zápasem v `AppStore`.
    static let local = OnlineMatchLink()

    struct RemoteUpdate {
        var game: Match
        /// Kolo soupeře, které nový stav uzavřel. Bez něj přibyly jen šipky rozhozeného kola.
        var visit: Visit?
    }

    let isOnline: Bool
    /// Kariérní zápas: šipky drží kariérní server, soupeř je AI. Nic se neukládá do Moje hry ani do statistik Dartiqo.
    var isCareer: Bool { career != nil }
    /// Ranked zápas: odchod se počítá jako prohra a bere body.
    var isRanked: Bool { session?.match?.isRanked == true }
    /// Název nahoře v zápase (kariéra: kolo turnaje).
    private(set) var title: String?
    let yourSlot: Int
    /// Veřejné id online zápasu. Pro bilanci dokončených zápasů.
    var publicMatchID: String { matchID }
    @Published private(set) var game: Match?
    /// Zvedne se, když na serveru přibyly šipky soupeře. Obrazovka si je vyzvedne přes `takeRemote()`.
    @Published private(set) var remoteToken = 0
    /// Zvedne se, když se telefon musel srovnat se serverem a rozjeté kolo na obrazovce už neplatí.
    @Published private(set) var resetToken = 0
    @Published var notice: String?
    /// Kariéra: fotky soupeřů (náhledy z Wikimedia Commons), stažené po otevření zápasu.
    @Published private var careerPhotos: [UUID: Data] = [:]

    private let session: OnlineSession?
    private let matchID: String
    private let matchKey = UUID()
    private let startedAt = Date()
    private var config: GameConfig
    private var players: [Player] = []
    private var photoPaths: [UUID: String] = [:]
    private var serverDarts: [Dart] = []
    private var pendingRemote: Match?
    private var outbox: [Dart] = []
    private var sending = false
    private var subscription: AnyCancellable?

    /// Kariérní zdroj šipek.
    private struct CareerBackend {
        var careerID: String
        var matchID: Int
        var nextSeq: Int
    }
    private var career: CareerBackend?

    private init() {
        isOnline = false
        yourSlot = 0
        session = nil
        matchID = ""
        config = GameConfig()
    }

    init(session: OnlineSession, match: OnlineMatch, profileID: UUID?) {
        isOnline = true
        yourSlot = match.yourSlot ?? 0
        self.session = session
        matchID = match.id
        config = match.playRules.config
        players = match.players.sorted { $0.slot < $1.slot }.map { player in
            let id = player.you ? (profileID ?? Self.uuid(player.id)) : Self.uuid(player.id)
            return Player(id: id, name: player.name)
        }
        for (player, online) in zip(players, match.players.sorted { $0.slot < $1.slot }) {
            photoPaths[player.id] = online.photo
        }
        if let darts = match.state.thrownDarts {
            serverDarts = darts
            game = settled(replay(darts))
        }
        subscription = session.$match
            .compactMap { $0 }
            .filter { [matchID] in $0.id == matchID }
            .sink { [weak self] next in
                Task { @MainActor in self?.ingest(next) }
            }
    }

    /// Kariérní zápas ze stavu serveru (`/api/v1/careers/{id}/matches/{match}`).
    init(career careerID: String, match: CareerMatch, profileID: UUID?) {
        isOnline = true
        yourSlot = match.userSlot ?? 0
        session = nil
        matchID = ""
        title = Self.shortRound(match.round)
        config = GameConfig(mode: .x01, startingScore: 501, outRule: .double, legsToWin: match.legsToWin, setsToWin: max(1, match.setsToWin), format: .firstTo)
        players = match.players.enumerated().map { slot, player in
            Player(id: slot == (match.userSlot ?? 0) ? (profileID ?? UUID()) : UUID(), name: player.name)
        }
        career = CareerBackend(careerID: careerID, matchID: match.id, nextSeq: match.nextSeq)
        for (slot, player) in match.players.enumerated() where slot != yourSlot && players.indices.contains(slot) {
            guard let path = player.photo, let url = URL(string: path) else { continue }
            let id = players[slot].id
            Task { [weak self] in
                guard let (data, _) = try? await URLSession.shared.data(from: url), UIImage(data: data) != nil else { return }
                self?.careerPhotos[id] = data
            }
        }
        serverDarts = Self.darts(of: match)
        // Poslední kolo AI (třeba úvodní, když soupeř začínal) se po otevření přehraje šipku po šipce jako u bota
        let trailingAI = match.darts.sorted { $0.seq < $1.seq }.reversed().prefix { $0.ai }.count
        if trailingAI > 0, !match.finished, let full = replay(serverDarts) {
            game = settled(replay(Array(serverDarts.dropLast(trailingAI))))
            pendingRemote = full
            remoteToken &+= 1
        } else {
            game = settled(replay(serverDarts))
        }
    }

    var yourTurn: Bool {
        guard isOnline, let game else { return false }
        return !game.finished && game.legWinner == nil && game.active == yourSlot
    }

    func isRemote(_ player: Int) -> Bool {
        isOnline && player != yourSlot
    }

    func photo(for playerID: UUID) -> Data? {
        if let data = careerPhotos[playerID] { return data }
        return session?.photo(photoPaths[playerID])
    }

    // MARK: Zápis z obrazovky

    /// Obrazovka chce zapsat nový stav. Projde stejný stav s jinými volbami, jedna nová šipka hráče na tahu,
    /// nebo šipky, které už potvrdil server. Vrácení šipek online nejde.
    func propose(_ next: Match?) {
        guard isOnline, let next, let current = game else { return }
        let before = Self.darts(of: current)
        let after = Self.darts(of: next)
        if same(after, before) {
            config.options = next.config.options
            game = next
            return
        }
        if same(after, serverDarts), after.count > before.count {
            game = next
            return
        }
        // Kariéra: obrazovka přehrává šipky AI postupně, každá je další šipka, kterou už potvrdil server
        if isCareer, after.count > before.count, after.count <= serverDarts.count, same(after, Array(serverDarts.prefix(after.count))) {
            game = next
            return
        }
        if after.count == before.count + 1, same(Array(after.prefix(before.count)), before), yourTurn, let dart = after.last {
            game = next
            outbox.append(dart)
            if !sending { Task { await drain() } }
            return
        }
        resetToken &+= 1
    }

    /// Obrazovka se rozešla se serverem (přehrávání šipek AI nesedí). Platí stav ze serveru.
    func resync() {
        hardReset(to: serverDarts)
    }

    /// Šipky soupeře, které obrazovka ještě neukázala.
    func takeRemote() -> RemoteUpdate? {
        guard let next = pendingRemote, let current = game else { return nil }
        pendingRemote = nil
        let visit = next.visits.count > current.visits.count ? next.visits.last : nil
        return RemoteUpdate(game: next, visit: visit)
    }

    func abandon() async -> Bool {
        guard let session else { return true }
        return await session.abandon()
    }

    // MARK: Kariéra

    /// Vrátit jde jen vlastní šipku v rozehraném kole (server ji smaže a stav přepočítá).
    var canUndoCareerDart: Bool {
        guard isCareer, yourTurn, !sending, outbox.isEmpty, let game else { return false }
        return !game.currentDarts.isEmpty
    }

    func undoCareerDart() async {
        guard canUndoCareerDart, let backend = career, let api = CareerAPI() else { return }
        sending = true
        defer { sending = false }
        do {
            let match = try await api.undo(backend.careerID, match: backend.matchID)
            adoptCareer(match, reset: true)
        } catch {
            notice = error.localizedDescription
            await refreshCareer()
        }
    }

    /// Stav kariérního zápasu po odpovědi serveru. Šipky AI se ukážou jako kolo soupeře.
    private func adoptCareer(_ match: CareerMatch, reset: Bool = false) {
        career?.nextSeq = match.nextSeq
        title = Self.shortRound(match.round) ?? title
        let darts = Self.darts(of: match)
        serverDarts = darts
        if reset { hardReset(to: darts) } else { ingest(darts: darts) }
    }

    private func refreshCareer() async {
        guard let backend = career, let api = CareerAPI(), let match = try? await api.match(backend.careerID, match: backend.matchID) else { return }
        adoptCareer(match, reset: true)
    }

    /// „Kolo posledních 128“ → „Posledních 128“, ať se název vejde vedle tlačítek.
    private static func shortRound(_ round: String?) -> String? {
        round?.replacingOccurrences(of: "Kolo posledních", with: "Posledních")
    }

    private static func darts(of match: CareerMatch) -> [Dart] {
        match.darts.sorted { $0.seq < $1.seq }.map { Dart($0.segment, $0.multiplier) }
    }

    // MARK: Server

    private func ingest(_ match: OnlineMatch) {
        guard outbox.isEmpty, !sending, let darts = match.state.thrownDarts else { return }
        serverDarts = darts
        ingest(darts: darts)
    }

    private func ingest(darts: [Dart]) {
        guard outbox.isEmpty, !sending else { return }
        guard let current = game else {
            game = settled(replay(darts))
            return
        }
        let local = Self.darts(of: current)
        if same(darts, local) { return }
        if darts.count > local.count, same(Array(darts.prefix(local.count)), local),
           let next = extend(current, with: Array(darts.dropFirst(local.count))) {
            pendingRemote = next
            remoteToken &+= 1
            return
        }
        hardReset(to: darts)
    }

    private func drain() async {
        if career != nil { return await drainCareer() }
        sending = true
        while !outbox.isEmpty {
            guard let session, let api = DartiqoAccount.shared.api, let seq = session.match?.seq else {
                await failSend("Přihlas se k účtu Dartiqo.")
                return
            }
            let dart = outbox.removeFirst()
            do {
                session.adopt(try await api.throwOnlineDart(matchID, seq: seq, dart: dart))
            } catch let failure as OnlineFailure {
                if let match = failure.match { session.adopt(match) }
                await failSend(failure.message)
                return
            } catch {
                await failSend(error.localizedDescription)
                return
            }
        }
        sending = false
        if let match = session?.match, match.id == matchID { ingest(match) }
    }

    private func drainCareer() async {
        sending = true
        var last: CareerMatch?
        while !outbox.isEmpty, let backend = career {
            guard let api = CareerAPI() else {
                outbox.removeAll()
                notice = "Přihlas se k účtu Dartiqo."
                sending = false
                return
            }
            let dart = outbox.removeFirst()
            do {
                let match = try await api.dart(backend.careerID, match: backend.matchID, seq: backend.nextSeq, dartId: UUID(), segment: dart.segment, multiplier: dart.multiplier)
                career?.nextSeq = match.nextSeq
                last = match
            } catch {
                outbox.removeAll()
                notice = error.localizedDescription
                sending = false
                await refreshCareer()
                return
            }
        }
        sending = false
        if let last { adoptCareer(last) }
    }

    /// Server šipku nepřijal, nebo odpověď nedorazila. Platí stav ze serveru.
    private func failSend(_ message: String) async {
        outbox.removeAll()
        notice = message
        await session?.refresh(matchID)
        sending = false
        if let darts = session?.match?.state.thrownDarts {
            serverDarts = darts
            hardReset(to: darts)
        }
    }

    private func hardReset(to darts: [Dart]) {
        pendingRemote = nil
        game = settled(replay(darts))
        resetToken &+= 1
    }

    // MARK: Přehrání šipek

    private func replay(_ darts: [Dart]) -> Match? {
        var fresh = Match(config: config, players: players, firstPlayer: 0)
        fresh.id = matchKey
        fresh.createdAt = startedAt
        return extend(fresh, with: darts)
    }

    private func extend(_ start: Match, with darts: [Dart]) -> Match? {
        var game = start
        for dart in darts {
            if game.legWinner != nil, !game.finished { Self.advanceLeg(&game) }
            do { try game.recordDart(dart) } catch { return nil }
        }
        return game
    }

    /// Po otevření nebo srovnání se serverem už ceremonie dohraného legu neběží. Hra rovnou pokračuje dalším legem.
    private func settled(_ game: Match?) -> Match? {
        guard var game else { return nil }
        if game.legWinner != nil, !game.finished { Self.advanceLeg(&game) }
        return game
    }

    /// Server střídá začínajícího hráče po legu. Rozhodující leg online nikdo nevybírá.
    static func advanceLeg(_ game: inout Match) {
        game.nextLeg()
        if game.needsDecidingStarter { game.resolveDecidingStarter(to: game.active) }
    }

    /// Online porovnává šipky celé. Kariérní server souřadnice zásahu neukládá, takže tam rozhoduje jen segment a násobek.
    private func same(_ a: [Dart], _ b: [Dart]) -> Bool {
        guard isCareer else { return a == b }
        return a.count == b.count && zip(a, b).allSatisfy { $0.segment == $1.segment && $0.multiplier == $1.multiplier }
    }

    static func darts(of game: Match) -> [Dart] {
        game.visits.flatMap(\.darts) + game.currentDarts
    }

    private static func uuid(_ publicId: String) -> UUID {
        AppStore.stableID(forOnlineMatch: publicId)
    }
}

