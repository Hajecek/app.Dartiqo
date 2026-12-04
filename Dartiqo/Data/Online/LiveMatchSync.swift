import Foundation
import UIKit

/// Co web potřebuje k živému zobrazení. Skóre počítá telefon, web ho jen kreslí.
struct LiveMatchState: Encodable, Equatable {
    struct PlayerLine: Encodable, Equatable {
        var name: String
        var bot: Bool
        var score: String
        var legs: Int
        var sets: Int
        var average: Double
        var darts: Int
        var last: Int?
        var checkout: String
        var setup: String
        var setupLeave: String
        var out: String
        var marks: [String: Int]
        /// Úroveň bota. Web podle ní vezme stejný portrét jako aplikace.
        var level: Int?
        /// Malý JPEG jako data URL. Bot ho nemá, web použije `level`.
        var photo: String?
    }

    struct VisitLine: Encodable, Equatable {
        var player: Int
        var leg: Int
        var set: Int
        var darts: [String]
        var score: Int
        var bust: Bool
        var checkout: Bool
    }

    var seq = 0
    var status: String
    var mode: String
    var title: String
    var startedAt: Date
    var leg: Int
    var set: Int
    var legsToWin: Int
    var setsToWin: Int
    var active: Int
    var winner: Int?
    /// Kdo bere právě dohraný leg. Než začne další, web podle toho ukáže ceremonii.
    var legWinner: Int?
    var bullOff: Bool
    /// Kolik teček má ceremonie nakreslit. Best of je celé pole, ne jen počet k výhře.
    var legSlots: Int
    var setSlots: Int
    /// Tříšipkový průměr majitele telefonu v právě dohraném legu.
    var legAverage: Double?
    /// Pauza na telefonu. Web podle toho zastaví čas a ukáže obrazovku pauzy.
    var paused: Bool
    /// Skutečně odehrané sekundy. Pauza ani appka na pozadí se nepočítají.
    var played: Int
    /// Čas právě běží, web ho dopočítává mezi aktualizacemi.
    var running: Bool
    var numbers: [Int]
    var players: [PlayerLine]
    var currentDarts: [String]
    var visits: [VisitLine]

    init(match: Match, photos: [String?] = [], ownerID: UUID? = nil, paused: Bool = false, played: Int = 0, running: Bool = false) {
        let live = match.liveProjection
        let config = match.config
        let pending = match.currentDarts.count
        status = match.finished ? "finished" : "live"
        mode = config.mode.rawValue
        title = config.summary
        startedAt = match.createdAt
        leg = live.leg
        set = config.playsSets ? live.states.reduce(0) { $0 + $1.sets } + 1 : 1
        legsToWin = config.legsToWin
        setsToWin = config.setsToWin
        active = live.active
        winner = match.winner
        legWinner = match.legWinner
        bullOff = match.legWinner != nil && match.bullOffLegs?[match.leg] == match.legWinner
        legSlots = config.shownLegs
        setSlots = config.playsSets ? config.shownSets : 0
        legAverage = nil
        self.paused = paused && !match.finished
        self.played = max(0, played)
        self.running = running && !paused && !match.finished
        if let ownerID, match.legWinner != nil, config.mode == .x01,
           let index = match.players.firstIndex(where: { $0.id == ownerID }),
           match.thrownDarts(for: index, leg: match.leg) > 0 {
            legAverage = (match.average(for: index, leg: match.leg) * 10).rounded() / 10
        }
        numbers = config.mode == .cricket ? config.settings.activeCricketNumbers : []
        players = match.players.indices.map { index in
            let state = live.states[index]
            var checkout = ""
            var setup = ""
            var setupLeave = ""
            let left = 3 - pending
            if config.mode == .x01, index == live.active, !match.finished, left > 0 {
                let rule = config.outRule(for: index)
                if let route = Checkout.route(for: state.remaining, rule: rule, darts: left) {
                    checkout = route.map(\.label).joined(separator: " ")
                } else if let hint = Checkout.setup(for: state.remaining, rule: rule, darts: left) {
                    setup = hint.darts.map(\.label).joined(separator: " ")
                    setupLeave = hint.leaveLabel
                }
            }
            let photo = photos.indices.contains(index) ? photos[index] : nil
            return PlayerLine(
                name: match.players[index].name,
                bot: match.players[index].botLevel != nil || match.isGhost(index),
                score: Self.figure(state, mode: config.mode),
                legs: state.legs,
                sets: state.sets,
                average: (match.average(for: index) * 100).rounded() / 100,
                darts: match.thrownDarts(for: index),
                last: match.lastTurnScore(for: index),
                checkout: checkout,
                setup: setup,
                setupLeave: setupLeave,
                out: config.mode == .x01 ? config.outRule(for: index).rawValue : "",
                marks: config.mode == .cricket ? Dictionary(uniqueKeysWithValues: state.marks.map { (String($0.key), $0.value) }) : [:],
                level: match.players[index].botLevel,
                photo: photo?.isEmpty == false ? photo : nil
            )
        }
        currentDarts = match.currentDarts.map(\.label)
        let setByLeg = Self.setByLeg(in: match)
        // Web kreslí všechny legy, proto jde celá historie. Strop drží požadavek v limitu serveru.
        visits = match.visits.suffix(1500).map {
            VisitLine(
                player: $0.player,
                leg: $0.leg,
                set: setByLeg[$0.leg] ?? 1,
                darts: $0.darts.map(\.label),
                score: $0.credited,
                bust: $0.bust,
                checkout: $0.checkout
            )
        }
    }

    /// Zápas, jak ho má web vidět těsně po dohraném kole: házející je ještě na řadě a všechny šipky kola má
    /// rozhozené. Poslední šipka kolo v zápase rovnou uzavře, takže bez toho by ji web vůbec neukázal a hned
    /// přepnul na soupeře. Telefon dohrané kolo taky chvíli drží, než ukáže dalšího hráče.
    /// Nil, když mezi `previous` a `current` neleží právě jedno dohrané kolo, které má co ukázat.
    static func held(previous: Match, current: Match) -> Match? {
        guard previous.id == current.id, current.visits.count == previous.visits.count + 1,
              let visit = current.visits.last, visit.player == previous.active, visit.leg == previous.leg,
              previous.visits.last?.id == current.visits.dropLast().last?.id,
              !visit.darts.isEmpty, visit.enteredAsTotal != true,
              // Vyhraný leg a konec zápasu mají na webu vlastní ceremonii, ta poslední hod ukáže sama.
              !previous.finished, previous.legWinner == nil, !current.finished, current.legWinner == nil,
              current.currentDarts.isEmpty else { return nil }
        var held = previous
        held.pendingDarts = visit.darts
        return held
    }

    /// Číslo setu u každého legu. Stejná logika jako historie hodů v aplikaci.
    private static func setByLeg(in match: Match) -> [Int: Int] {
        guard match.config.playsSets else {
            return Dictionary(uniqueKeysWithValues: Set(match.visits.map(\.leg) + [match.leg]).map { ($0, 1) })
        }
        let target = match.config.legsToWin
        var set = 1
        var setLegs = Array(repeating: 0, count: match.players.count)
        var map: [Int: Int] = [:]
        var numbers = Set(match.visits.map(\.leg))
        numbers.insert(match.leg)
        numbers.formUnion(match.bullOffLegs?.keys.map { $0 } ?? [])
        for leg in numbers.sorted() {
            map[leg] = set
            let winner = match.bullOffLegs?[leg]
                ?? match.visits.last(where: { $0.leg == leg && $0.checkout })?.player
                ?? (leg == match.leg && match.finished ? match.winner : nil)
            guard let winner else { continue }
            setLegs[winner] += 1
            if setLegs[winner] >= target {
                set += 1
                setLegs = Array(repeating: 0, count: match.players.count)
            }
        }
        return map
    }

    private static func figure(_ state: PlayerState, mode: GameMode) -> String {
        switch mode {
        case .x01: return "\(state.remaining)"
        case .cricket, .countUp: return "\(state.points)"
        case .aroundClock: return state.clockTarget > 20 ? "Bull" : "\(state.clockTarget)"
        }
    }
}

/// Posílá stav rozehraného zápasu na web. Vždy jen jeden požadavek, novější stav přepíše čekající.
@MainActor final class LiveMatchSync {
    private struct Job {
        var id: UUID
        var state: LiveMatchState
        var attempts = 0
    }

    private unowned let account: DartiqoAccount
    private var sentID: UUID?
    private var sentState: LiveMatchState?
    /// Zápas z minulého volání. Podle něj se pozná, že právě skončilo kolo.
    private var lastMatch: Match?
    /// Dohrané kolo, které web ještě ukazuje: zápas těsně před jeho koncem a kolik kol má zápas po něm.
    private var holding: (match: Match, visits: Int)?
    private var release: Task<Void, Never>?
    /// Poslední podklady pro stav. Až držení skončí, pošle se podle nich skutečný stav.
    private var latest: (match: Match, photos: [String?], ownerID: UUID?, paused: Bool, played: Int, running: Bool)?

    /// Jak dlouho web ukazuje dohrané kolo, než přepne na dalšího hráče. Další hod ho ukončí dřív.
    static let visitHold = 2.0
    private var lastSeq: [UUID: Int] = [:]
    private var queue: [Job] = []
    private var sending = false
    private var thumbs: [String: String] = [:]
    private let encoder: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }()

    init(account: DartiqoAccount) {
        self.account = account
    }

    func update(_ match: Match?, photos: [Data?] = [], ownerID: UUID? = nil, paused: Bool = false, played: Int = 0, running: Bool = false) {
        guard account.isSignedIn else {
            sentID = nil
            sentState = nil
            queue.removeAll()
            forget()
            return
        }
        // Vypnutý přenos se pro web chová jako ukončený zápas
        let match = account.liveSharing ? match : nil
        // Zápas zmizel, nebo ho nahradil jiný, aniž by doběhl: web ho přestane ukazovat
        if let sentID, let sentState, sentState.status == "live", sentID != match?.id {
            var abandoned = sentState
            abandoned.status = "abandoned"
            enqueue(Job(id: sentID, state: abandoned))
        }
        guard let match else {
            sentID = nil
            sentState = nil
            forget()
            return
        }
        let urls = match.players.indices.map { index -> String? in
            let data = photos.indices.contains(index) ? photos[index] : nil
            return thumb(match.players[index].id, data)
        }
        let before = lastMatch
        lastMatch = match
        latest = (match, urls, ownerID, paused, played, running)
        if let before, let held = LiveMatchState.held(previous: before, current: match) {
            // Kolo právě skončilo: web ho chvíli uvidí celé, teprve pak dalšího hráče.
            holding = (held, match.visits.count)
            release?.cancel()
            release = Task { [weak self] in
                try? await Task.sleep(for: .seconds(Self.visitHold))
                guard !Task.isCancelled else { return }
                self?.endHold()
            }
        } else if let held = holding, held.match.id != match.id || match.visits.count != held.visits
                    || !match.currentDarts.isEmpty || match.finished || match.legWinner != nil {
            // Hra šla dál (další hod, vrácení, konec legu): web už na nic nečeká.
            holding = nil
            release?.cancel()
            release = nil
        }
        let shown = holding?.match ?? match
        let state = LiveMatchState(match: shown, photos: urls, ownerID: ownerID, paused: paused, played: played, running: running)
        guard match.id != sentID || state != sentState else { return }
        sentID = match.id
        sentState = state
        enqueue(Job(id: match.id, state: state))
    }

    /// Držení dohraného kola skončilo: web dostane skutečný stav s dalším hráčem na řadě.
    private func endHold() {
        release = nil
        guard holding != nil else { return }
        holding = nil
        guard account.isSignedIn, account.liveSharing, let latest, latest.match.id == sentID else { return }
        let state = LiveMatchState(
            match: latest.match, photos: latest.photos, ownerID: latest.ownerID,
            paused: latest.paused, played: latest.played, running: latest.running
        )
        guard state != sentState else { return }
        sentState = state
        enqueue(Job(id: latest.match.id, state: state))
    }

    private func forget() {
        lastMatch = nil
        latest = nil
        holding = nil
        release?.cancel()
        release = nil
    }

    private func enqueue(_ job: Job) {
        queue.removeAll { $0.id == job.id }
        queue.append(job)
        guard !sending else { return }
        Task { await drain() }
    }

    private func drain() async {
        sending = true
        defer { sending = false }
        while !queue.isEmpty {
            var job = queue.removeFirst()
            guard let api = account.api else { queue.removeAll(); return }
            // Desetiny sekundy od začátku zápasu rostou i po restartu aplikace, server tak nezahodí nový stav
            let elapsed = Int(Date().timeIntervalSince(job.state.startedAt) * 10)
            job.state.seq = max((lastSeq[job.id] ?? 0) + 1, elapsed, 1)
            lastSeq[job.id] = job.state.seq
            do {
                try await api.pushLiveMatch(id: job.id, body: try encoder.encode(job.state))
            } catch APIError.unauthorized {
                account.handleUnauthorized()
                queue.removeAll()
                return
            } catch {
                // Výpadek sítě: u živého zápasu zkoušet dál, novější stav starý požadavek nahradí
                job.attempts += 1
                let live = job.state.status == "live"
                if (live || job.attempts < 4), !queue.contains(where: { $0.id == job.id }) {
                    let delay = min(live ? 8.0 : 3.0, pow(1.5, Double(min(job.attempts, 8))))
                    try? await Task.sleep(for: .seconds(delay))
                    if !queue.contains(where: { $0.id == job.id }) { queue.append(job) }
                }
            }
        }
    }

    /// Portrét pro web. Malý JPEG, ať se stav vejde i s historií hodů.
    private func thumb(_ id: UUID, _ data: Data?) -> String? {
        guard let data, !data.isEmpty else { return nil }
        let stamp = "\(id.uuidString)|\(data.count)|\(data.prefix(24).hashValue)"
        if let hit = thumbs[stamp] { return hit }
        guard let image = UIImage(data: data) else { return nil }
        let small = image.preparingThumbnail(of: CGSize(width: 96, height: 96)) ?? image
        guard let jpeg = small.jpegData(compressionQuality: 0.72), jpeg.count <= 14_000 else { return nil }
        let url = "data:image/jpeg;base64,\(jpeg.base64EncodedString())"
        if thumbs.count > 24 { thumbs.removeAll() }
        thumbs[stamp] = url
        return url
    }
}
