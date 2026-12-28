import SwiftUI
import Combine

/// Zdroj dat Fantasy. Živý je `FantasyAPI`; v DEBUG buildu jde přes `DARTIQO_FANTASY_DEMO=1`
/// zapnout ukázková data (skuteční hráči a výsledky, smyšlené kluby a body), aby šly projít obrazovky bez otevřené sezóny.
protocol FantasyBackend {
    func dashboard() async throws -> FantasyDashboard
    func emblems() async throws -> [FantasyEmblem]
    func createClub(name: String, emblem: String, primary: String?, key: String) async throws -> FantasyClub
    func wallet() async throws -> FantasyWallet
    func history() async throws -> [FantasyHistoryRow]
    func gameweeks() async throws -> [FantasyGameweek]
    func gameweekPlayers(_ id: Int, category: String?, query: String?, sort: String, page: Int) async throws -> FantasyMarketPage
    func results(_ id: Int) async throws -> FantasyResults
    func matches(_ id: Int) async throws -> FantasyRoundMatches
    func team() async throws -> FantasyTeam
    func preview(_ change: FantasyTeamChange) async throws -> FantasyPreview
    func confirm(_ change: FantasyTeamChange, key: String) async throws -> FantasyTeam
    func autopick() async throws -> FantasyAutopick
    func transfers() async throws -> [FantasyTransferRecord]
    func chips() async throws -> FantasyChips
    func activateChip(_ code: String, target: Int?) async throws
    func deactivateChip() async throws
    func leaderboard(scope: String, key: String, page: Int) async throws -> FantasyLeaderboard
    // Komunita
    func leagues() async throws -> FantasyLeagues
    func publicLeagues(query: String) async throws -> [FantasyLeagueSummary]
    func league(_ id: Int) async throws -> FantasyLeagueDetail
    func createLeague(_ form: FantasyLeagueForm) async throws -> FantasyLeagueDetail
    func joinLeague(code: String?, leagueID: Int?) async throws -> FantasyLeagueDetail
    func inviteFriend(league: Int, publicId: String) async throws
    func respondInvite(_ id: Int, accept: Bool) async throws
    func leaveLeague(_ id: Int) async throws
    func removeMember(league: Int, club: Int) async throws
    func friends() async throws -> FantasyFriends
    func setPrivacy(_ visibility: String) async throws
    func notifications() async throws -> FantasyNotifications
    func markNotificationsRead() async throws
    func notificationPreferences() async throws -> [FantasyNotificationPreference]
    func setNotificationPreference(_ type: String, enabled: Bool) async throws -> [FantasyNotificationPreference]
    func sharePreview(_ ref: FantasyShareRef) async throws -> FantasyShareCard
    // Logo klubu
    func uploadLogo(_ jpeg: Data) async throws -> FantasyAPI.LogoResult
    func removeLogo() async throws
    // Fáze 9: Scout, mise, XP a trofeje, Hall of Fame, divize, Premier League Fantasy
    func scout(indicator: String?, category: String?, query: String, sort: String, page: Int) async throws -> FantasyScoutPage
    func scoutPlayer(_ id: Int) async throws -> FantasyScoutDetail
    // Tactical Five
    func market(position: String, query: String, sort: String, filter: FantasyMarketFilter, page: Int) async throws -> FantasyTacticalMarketPage
    func playerTactical(_ id: Int) async throws -> FantasyPlayerTactical
    func analysis() async throws -> FantasyAnalysis
    func positionScoring(gameweek: Int?) async throws -> FantasyPositionScoring
    func tacticalStats() async throws -> FantasyTacticalStats
    func missions() async throws -> FantasyMissions
    func progress() async throws -> FantasyProgress
    func setCosmetics(title: String??, frame: String??) async throws -> FantasyCosmetics.Selected
    func hallOfFame() async throws -> FantasyHallOfFame
    func divisions(id: Int?) async throws -> FantasyDivisions
    func premierLeague() async throws -> FantasyPremierLeague
    func enterPremierLeague(gameweek: Int, picks: [Int], captain: Int, key: String) async throws -> FantasyPremierLeague.Night
}

extension FantasyAPI: FantasyBackend {}

/// Stav Fantasy sdílený obrazovkami. Server je zdroj pravdy: každá změna sestavy jde přes náhled
/// (`/team/preview`, server spočítá ceny, hotovost a chyby) a potvrzení s klíčem idempotence.
@MainActor
final class FantasyStore: ObservableObject {
    enum Phase: Equatable {
        case loading
        case signedOut
        case notOpen(String)
        case failed(String)
        case onboarding
        case ready
    }

    @Published private(set) var phase: Phase = .loading
    @Published private(set) var dashboard: FantasyDashboard?
    @Published private(set) var team: FantasyTeam?
    @Published private(set) var chips: [FantasyChips.Chip] = []
    @Published private(set) var gameweeks: [FantasyGameweek] = []
    /// Seznam kol už dorazil (prázdný pak opravdu znamená, že žádná nejsou).
    @Published private(set) var gameweeksLoaded = false
    /// Výsledky kol a moje historie; poslední kolo se načítá předem, ať je záložka Kolo hned hotová.
    @Published private(set) var rounds: [Int: FantasyResults] = [:]
    @Published private(set) var roundHistory: [Int: FantasyHistoryRow] = [:]
    private var roundLoadedAt: [Int: Date] = [:]

    /// Rozpracovaná změna sestavy (ještě neuložená) a její serverový náhled.
    @Published private(set) var draft = FantasyTeamChange()
    @Published private(set) var preview: FantasyPreview?
    @Published private(set) var previewing = false
    @Published private(set) var saving = false
    @Published var error: String?
    @Published var toast: String?
    /// Nepřečtené fantasy notifikace (zvonek v hlavičce).
    @Published var unread = 0
    /// Záložky, které mají právě nahoře světlý banner (tmavý stavový řádek); `chromeCovered`, když ho překrývá list.
    @Published private(set) var lightChrome: Set<FantasyTab> = []
    @Published var chromeCovered = false
    /// Zvýší se po každém uložení (obrazovky si načtou svá data znovu).
    @Published private(set) var revision = 0

    let backend: FantasyBackend?
    let isDemo: Bool
    private var confirmKey = UUID().uuidString
    private var previewTask: Task<Void, Never>?

    /// Inkoust plochy v barvě klubu, která je právě pod lištou záložky (na světlé černá, na tmavé bílá).
    @Published private(set) var bannerInk: [FantasyTab: Color] = [:]

    func setBannerInk(_ ink: Color?, for tab: FantasyTab) {
        if bannerInk[tab] != ink { bannerInk[tab] = ink }
    }

    func barTint(_ tab: FantasyTab) -> Color { bannerInk[tab] ?? FantasyStyle.bar }

    /// Barvy lišty nad pruhem klubu v Týmu, než se záložka poprvé ukáže.
    func prepareTeamChrome() {
        let ink = FantasyStyle.ink(on: clubColor)
        setBannerInk(ink, for: .team)
        setLightChrome(ink == .black, for: .team)
    }

    func setLightChrome(_ on: Bool, for tab: FantasyTab) {
        guard lightChrome.contains(tab) != on else { return }
        if on { lightChrome.insert(tab) } else { lightChrome.remove(tab) }
    }

    init() {
        #if DEBUG
        if let demo = ProcessInfo.processInfo.environment["DARTIQO_FANTASY_DEMO"], demo == "1" || demo == "club" {
            backend = FantasyDemoBackend.shared
            isDemo = true
            return
        }
        #endif
        backend = FantasyAPI()
        isDemo = false
    }

    var club: FantasyClub? { dashboard?.club }
    var nextGameweek: FantasyGameweek? { dashboard?.nextGameweek }
    /// Barva klubu pro akcenty a pozadí.
    var clubColor: Color { club.map { FantasyStyle.color(hex: $0.emblem.primaryColor) } ?? Theme.brand }

    // MARK: Načtení

    func load() async {
        guard let backend else { phase = .signedOut; return }
        if dashboard == nil { phase = .loading }
        do {
            let d = try await backend.dashboard()
            dashboard = d
            if d.onboarding {
                phase = .onboarding
                return
            }
            phase = .ready
            await refreshTeam()
            async let g = try? backend.gameweeks()
            async let c = try? backend.chips()
            async let n = try? backend.notifications()
            // Server je posílá od nejstaršího; obrazovky berou první odpovídající jako poslední kolo
            gameweeks = (await g ?? []).sorted { $0.sequence > $1.sequence }
            chips = await c?.chips ?? []
            unread = await n?.unread ?? 0
            gameweeksLoaded = true
            async let history: Void = loadRoundHistory()
            if let id = latestRound?.id { _ = await loadRound(id, force: true) }
            await history
        } catch let e as FantasyAPIError where e.code == "FANTASY_NOT_OPEN" {
            phase = .notOpen(e.message)
        } catch APIError.unauthorized {
            phase = .signedOut
        } catch {
            phase = dashboard == nil ? .failed(error.localizedDescription) : phase
            if dashboard != nil { self.error = error.localizedDescription }
        }
    }

    /// Kolo, které se na záložce Kolo otevře první: poslední rozehrané nebo dohrané.
    var latestRound: FantasyGameweek? {
        gameweeks.first { ["IN_PROGRESS", "VERIFYING", "COMPLETED", "LOCKED"].contains($0.status) } ?? gameweeks.first
    }

    /// Načte výsledek kola; čerstvě načtené (do půl minuty) se znovu nestahuje. Vrací, jestli je co ukázat.
    func loadRound(_ id: Int, force: Bool = false) async -> Bool {
        if !force, rounds[id] != nil, let at = roundLoadedAt[id], Date.now.timeIntervalSince(at) < 30 { return true }
        guard let r = try? await backend?.results(id) else { return rounds[id] != nil }
        withAnimation(.smooth(duration: 0.45)) { rounds[id] = r }
        roundLoadedAt[id] = .now
        return true
    }

    func matches(_ id: Int) async throws -> FantasyRoundMatches {
        guard let backend else { throw CancellationError() }
        return try await backend.matches(id)
    }

    func loadRoundHistory() async {
        guard let rows = try? await backend?.history() else { return }
        withAnimation(.smooth(duration: 0.45)) { roundHistory = Dictionary(rows.map { ($0.gameweekId, $0) }, uniquingKeysWith: { a, _ in a }) }
    }

    func refreshTeam() async {
        guard let backend else { return }
        do {
            team = try await backend.team()
        } catch let e as FantasyAPIError where e.code == "NOT_FOUND" || e.code == "GAMEWEEK_NOT_OPEN" {
            team = nil
        } catch {
            self.error = error.localizedDescription
        }
    }

    func created(_ club: FantasyClub) async {
        toast = "Klub \(club.name) je založený"
        await load()
    }

    // MARK: Rozpracovaná sestava

    /// Kdo na místě bude po uložení: hráč ze sestavy, nebo nový z trhu.
    private enum Seat: Equatable {
        case owned(Int)
        case incoming(FantasyMarketPlayer)

        var playerId: Int {
            switch self {
            case .owned(let id): id
            case .incoming(let p): p.playerId
            }
        }
    }

    /// Rozpracované obsazení míst; `nil` = platí uložená sestava. Přestupy i změny pozic se z něj odvodí.
    @Published private var draftSeats: [String: Seat]?
    private var captainChoice: Int?
    private var viceChoice: Int?
    private var roleChoices: [Int: String?] = [:]

    var hasDraft: Bool { !draft.isEmpty }

    /// Změny se ukládají samy. Rozhodnutí čeká jen tam, kde by uložení stálo body, server změnu odmítl, nebo se nepovedlo.
    var needsDecision: Bool {
        guard hasDraft, !saving else { return false }
        if saveFailed { return true }
        guard !previewStale, let p = preview else { return false }
        return !p.preview.valid || p.penalty > 0
    }
    @Published private(set) var saveFailed = false

    /// Přesun hráčů mezi místy (nové místo → odkud přišel); rozestavení podle něj přehraje přelet.
    struct Move: Equatable {
        var id = UUID()
        var from: [String: String]
    }
    @Published private(set) var move: Move?

    /// Hraje se Tactical Five (pozice), nebo původní režim s kategoriemi?
    var isTactical: Bool { team.map(\.isTactical) ?? (dashboard?.season?.gameMode == FantasyPosition.mode) }
    var slots: [String] { team?.slots ?? (isTactical ? FantasyPosition.allCases.map(\.rawValue) : FantasyCategory.allCases.map(\.rawValue)) }

    /// Žádné kolo není otevřené, ale sezóna má hráče a ceny: trh jde prohlížet, ne nakupovat.
    var browsingMarket: Bool { team != nil && team?.gameweek == nil && isTactical && dashboard?.season != nil }

    private var savedSeats: [String: Seat] {
        Dictionary((team?.players ?? []).map { ($0.slot, .owned($0.playerId)) }, uniquingKeysWith: { a, _ in a })
    }
    private var seats: [String: Seat] { draftSeats ?? savedSeats }

    private func owned(_ id: Int) -> FantasyTeam.Player? { team?.players.first { $0.playerId == id } }

    /// Místo, na kterém hráč po uložení bude.
    func slot(of id: Int) -> String? { seats.first { $0.value.playerId == id }?.key }

    /// Výběr hráče z trhu na místo (současný hráč místa se prodá). V Tactical Five jde kdokoli kamkoli;
    /// hráč, který už v sestavě je, si jen vymění pozici. Bez `slot` platí kategorie hráče.
    func pick(_ player: FantasyMarketPlayer, slot wanted: String? = nil) {
        let slot = wanted ?? player.category
        if let from = self.slot(of: player.playerId) {
            if from != slot { swapPositions(from, slot) }
            return
        }
        var next = seats
        if let current = next[slot]?.playerId {
            if captainChoice == current || (captainChoice == nil && owned(current)?.isCaptain == true) { captainChoice = player.playerId }
            if viceChoice == current { viceChoice = nil }
            roleChoices[current] = nil
        }
        // Prodaný hráč, který se vrací, zůstane za původní nákupní cenu
        next[slot] = owned(player.playerId) == nil ? .incoming(player) : .owned(player.playerId)
        draftSeats = next
        rebuild()
    }

    /// Vrátí na místo hráče, kterého nový nákup nahradil.
    func revert(slot: String) {
        guard case .incoming(let p)? = seats[slot] else { return }
        if captainChoice == p.playerId { captainChoice = nil }
        if viceChoice == p.playerId { viceChoice = nil }
        roleChoices[p.playerId] = nil
        var next = seats
        let sold = soldPlayers
        next[slot] = (sold.first { $0.slot == slot } ?? sold.first).map { .owned($0.playerId) }
        draftSeats = next
        rebuild()
    }

    /// Výměna dvou pozic. Není to přestup a ceny zůstávají.
    func swapPositions(_ a: String, _ b: String) {
        guard isTactical, a != b else { return }
        var next = seats
        (next[a], next[b]) = (next[b], next[a])
        draftSeats = next
        move = Move(from: [a: b, b: a])
        rebuild()
    }

    /// Převezme rozmístění z optimizeru. Hráče, kteří v sestavě nejsou, vynechá.
    func applyPositions(_ map: [String: Int]) {
        let now = seats
        var next: [String: Seat] = [:]
        for (slot, id) in map { next[slot] = now.values.first { $0.playerId == id } }
        guard next.count == now.count else { return }
        draftSeats = next
        var from: [String: String] = [:]
        for (slot, seat) in next { if let was = now.first(where: { $0.value.playerId == seat.playerId })?.key, was != slot { from[slot] = was } }
        if !from.isEmpty { move = Move(from: from) }
        rebuild()
    }

    /// Potvrdí pozice, které po přechodu na Tactical Five navrhl server.
    func confirmProposedPositions() {
        guard isTactical, !hasDraft, let t = team else { return }
        draft = FantasyTeamChange(positions: Dictionary(uniqueKeysWithValues: t.players.map { ($0.playerId, $0.slot) }))
        schedulePreview()
    }

    private var soldPlayers: [FantasyTeam.Player] {
        let seated = Set(seats.values.map(\.playerId))
        return (team?.players ?? []).filter { !seated.contains($0.playerId) }
    }
    private var bought: [FantasyMarketPlayer] {
        seats.values.compactMap { if case .incoming(let p) = $0 { p } else { nil } }
    }

    /// Hráč, který bude po uložení ve slotu: id, jméno, kategorie, cena (cena ze snapshotu kola).
    struct SlotView: Identifiable, Equatable {
        var slot: String
        var playerId: Int?
        var name: String?
        var photo: FantasyPhoto?
        var price: FantasyMoney?
        var owned: FantasyTeam.Player?
        var incoming: Bool
        var country: String? = nil
        var tactical: FantasyTactical? = nil
        /// Hráč ze sestavy na jiné pozici, než má uloženou.
        var moved = false
        var id: String { slot }
    }

    var lineup: [SlotView] {
        let seats = seats
        return slots.map { slot in
            switch seats[slot] {
            case .incoming(let p):
                return SlotView(slot: slot, playerId: p.playerId, name: p.name, photo: p.photo, price: p.price, owned: nil, incoming: true, country: p.country, tactical: p.tactical)
            case .owned(let id):
                let o = owned(id)
                return SlotView(slot: slot, playerId: id, name: o?.name, photo: o?.photo, price: o?.marketPrice, owned: o, incoming: false,
                                country: o?.country, tactical: o?.tactical, moved: o?.slot != slot)
            case nil:
                return SlotView(slot: slot, playerId: nil, name: nil, photo: nil, price: nil, owned: nil, incoming: false)
            }
        }
    }

    // MARK: Očekávané body

    /// O kolik se očekávané body změní výměnou dvou pozic.
    func expectedGain(swapping a: String, _ b: String) -> Double? {
        let all = lineup
        guard let x = all.first(where: { $0.slot == a })?.tactical, let y = all.first(where: { $0.slot == b })?.tactical,
              let xa = x.expected(a), let xb = x.expected(b), let ya = y.expected(a), let yb = y.expected(b) else { return nil }
        return xb + ya - xa - yb
    }

    // MARK: Nabídka hráčů

    /// Nabídka řazení; první je výchozí.
    var sorts: [(String, String)] {
        isTactical ? FantasyTacticalText.sorts : [("price_desc", "Nejdražší"), ("price_asc", "Nejlevnější"), ("points", "Nejvíc bodů"), ("name", "Podle jména")]
    }

    /// Hráči pro místo v sestavě: v Tactical Five celý trh seřazený pro pozici, jinak hráči kategorie.
    func candidates(slot: String, query: String, sort: String, filter: FantasyMarketFilter = .init(), page: Int) async throws -> (players: [FantasyMarketPlayer], total: Int) {
        guard let backend else { return ([], 0) }
        if isTactical {
            let r = try await backend.market(position: slot, query: query, sort: sort, filter: filter, page: page)
            return (r.players, r.total)
        }
        guard let id = team?.gameweek?.id else { return ([], 0) }
        let r = try await backend.gameweekPlayers(id, category: slot, query: query, sort: sort, page: page)
        return (r.players, r.total)
    }

    // MARK: Rozpočet

    /// Náhled ze serveru neodpovídá poslední změně (ještě se počítá nebo selhal).
    @Published private var previewStale = false

    /// Hotovost po rozpracovaných změnách. Platí náhled serveru; než dorazí, orientačně stejný součet
    /// (hotovost + prodejní ceny − nákupní ceny), ať se čísla při výběru neopožďují.
    var budgetCash: FantasyMoney? {
        guard let cash = team?.finance.cash else { return nil }
        guard hasDraft else { return cash }
        if !previewStale, let p = preview { return p.preview.cashAfter }
        return .estimate(cash.amount + soldPlayers.reduce(0) { $0 + $1.sellingPrice.amount } - bought.reduce(0) { $0 + $1.price.amount })
    }

    /// Kolik může stát hráč na tomhle místě: hotovost plus to, co uvolní hráč, který tam je.
    func spendable(in slot: String) -> FantasyMoney? {
        guard let cash = budgetCash else { return nil }
        guard let s = lineup.first(where: { $0.slot == slot }), s.playerId != nil else { return cash }
        return .estimate(cash.amount + (s.owned?.sellingPrice.amount ?? s.price?.amount ?? 0))
    }

    private var lineupIDs: [Int] { lineup.compactMap(\.playerId) }

    /// Kapitán v režimu s kategoriemi; v Tactical Five je to prostě hráč na pozici Captain.
    var effectiveCaptain: Int? {
        if isTactical { return nil }
        if let c = captainChoice, lineupIDs.contains(c) { return c }
        let owned = team?.players.first { $0.isCaptain }?.playerId
        return owned.flatMap { lineupIDs.contains($0) ? $0 : nil }
    }

    var effectiveVice: Int? {
        if isTactical { return nil }
        if let v = viceChoice, lineupIDs.contains(v), v != effectiveCaptain { return v }
        let owned = team?.players.first { $0.isViceCaptain }?.playerId
        return owned.flatMap { lineupIDs.contains($0) && $0 != effectiveCaptain ? $0 : nil }
    }

    func effectiveRole(_ id: Int) -> String? {
        if let r = roleChoices[id] { return r }
        return team?.players.first { $0.playerId == id }?.role
    }

    func setCaptain(_ id: Int) {
        if effectiveVice == id { viceChoice = effectiveCaptain }
        captainChoice = id
        rebuild()
    }

    func setVice(_ id: Int) {
        guard effectiveCaptain != id else { return }
        viceChoice = id
        rebuild()
    }

    func setRole(_ role: String?, for id: Int) {
        if let role {
            for other in lineupIDs where other != id && effectiveRole(other) == role { roleChoices[other] = .some(nil) }
        }
        roleChoices[id] = .some(role)
        rebuild()
    }

    func discardDraft() {
        draftSeats = nil
        captainChoice = nil
        viceChoice = nil
        roleChoices = [:]
        draft = FantasyTeamChange()
        preview = nil
        saveFailed = false
        previewTask?.cancel()
        confirmKey = UUID().uuidString
    }

    /// Z výběru sestaví záměr pro server; posílá jen to, co se opravdu mění.
    private func rebuild() {
        var change = FantasyTeamChange()
        let seats = seats
        var sold = soldPlayers
        for slot in slots {
            switch seats[slot] {
            case .incoming(let p):
                let out = (sold.firstIndex { $0.slot == slot } ?? sold.indices.first).map { sold.remove(at: $0) }
                change.transfers.append(.init(out: out?.playerId, in: p.playerId, position: isTactical ? slot : nil))
            case .owned(let id):
                if isTactical, owned(id)?.slot != slot { change.positions[id] = slot }
            case nil: break
            }
        }
        if isTactical {
            // Kapitán je pozice, vicekapitán a role v Tactical Five nejsou
            // (během ukládání ne: návrat k původnímu rozmístění je pak taky změna)
            if change.isEmpty, !saving { draftSeats = nil }
            draft = change
            schedulePreview()
            return
        }
        let ownedCaptain = team?.players.first { $0.isCaptain }?.playerId
        let ownedVice = team?.players.first { $0.isViceCaptain }?.playerId
        if let c = effectiveCaptain, c != ownedCaptain || !change.transfers.isEmpty { change.captain = c }
        if let v = effectiveVice, v != ownedVice { change.viceCaptain = v }
        for (id, role) in roleChoices where lineupIDs.contains(id) && role != team?.players.first(where: { $0.playerId == id })?.role {
            change.roles[id] = role
        }
        draft = change
        schedulePreview()
    }

    private func schedulePreview() {
        confirmKey = UUID().uuidString
        previewTask?.cancel()
        previewStale = true
        saveFailed = false
        guard hasDraft else { preview = nil; return }
        // Během ukládání se čeká na výsledek; další změna se pošle hned po něm
        guard !saving else { return }
        // Store drží úloha sama: zavření Fantasy hned po změně ji nesmí zahodit
        previewTask = Task {
            try? await Task.sleep(for: .milliseconds(350))
            guard !Task.isCancelled else { return }
            await self.runPreview()
            guard !Task.isCancelled, !self.previewStale, let p = self.preview, p.preview.valid, p.penalty == 0 else { return }
            // Ve vlastní úloze: další změna ruší náhled, ne rozběhnuté uložení
            Task { await self.confirm() }
        }
    }

    /// Zopakuje uložení, které se nepovedlo.
    func retrySave() { schedulePreview() }

    private func runPreview() async {
        guard let backend else { return }
        previewing = true
        defer { previewing = false }
        do {
            let result = try await backend.preview(draft)
            guard !Task.isCancelled else { return }
            preview = result
            previewStale = false
        } catch {
            guard !Task.isCancelled else { return }
            saveFailed = true
            self.error = error.localizedDescription
        }
    }

    /// Uloží sestavu. Server znovu ověří uzávěrku, ceny, rozpočet, rotaci i verzi sestavy.
    @discardableResult
    func confirm() async -> Bool {
        guard let backend, hasDraft, !saving else { return false }
        saving = true
        let sent = draft
        let ok = await send(sent, to: backend)
        saving = false
        // Co se změnilo během ukládání, jde hned za ním
        if hasDraft, draft != sent || ok { schedulePreview() }
        return ok
    }

    private func send(_ sent: FantasyTeamChange, to backend: FantasyBackend) async -> Bool {
        var change = sent
        change.expectedVersion = team?.version
        do {
            let saved = try await backend.confirm(change, key: confirmKey)
            team = saved
            let penalty = saved.penalty ?? 0
            if draft == sent { discardDraft() } else { rebase() }
            toast = penalty > 0 ? "Uloženo · −\(FantasyText.points(penalty)) b." : "Uloženo"
            revision += 1
            if let d = try? await backend.dashboard() { dashboard = d }
            return true
        } catch let e as FantasyAPIError where e.code == "SQUAD_CHANGED" {
            error = "Sestava se mezitím změnila na jiném zařízení. Načetl jsem aktuální stav."
            discardDraft()
            await refreshTeam()
            return false
        } catch {
            saveFailed = true
            self.error = error.localizedDescription
            return false
        }
    }

    /// Sestava se uložila, ale mezitím přibyla další změna: zůstane nad nově uloženou sestavou.
    private func rebase() {
        // Hráč, kterého právě uložená změna prodala, se vrátit nedá jen přesunem
        if draftSeats?.values.contains(where: { if case .owned(let id) = $0 { owned(id) == nil } else { false } }) == true { discardDraft(); return }
        draftSeats = draftSeats?.mapValues { seat in owned(seat.playerId) == nil ? seat : .owned(seat.playerId) }
        rebuild()
    }

    /// Převezme návrh serveru; uloží se sám jako každá jiná změna.
    func applyAutopick(_ s: FantasyAutopick) {
        discardDraft()
        var next = seats
        for pick in s.players {
            next[pick.slot] = owned(pick.playerId) != nil ? .owned(pick.playerId)
                : .incoming(FantasyMarketPlayer(playerId: pick.playerId, name: pick.name, country: pick.country, category: pick.category, price: pick.price,
                                                entryStatus: "CONFIRMED", events: .init(entered: 0, total: 0), photo: pick.photo, tactical: pick.tactical))
        }
        draftSeats = next
        if !isTactical, effectiveCaptain == nil { captainChoice = s.players.first?.playerId }
        rebuild()
    }

    // MARK: Karty

    func activate(_ chip: String, target: Int? = nil) async {
        guard let backend else { return }
        do {
            try await backend.activateChip(chip, target: target)
            toast = "Karta je aktivní pro toto kolo"
            await reloadChips()
        } catch {
            self.error = error.localizedDescription
        }
    }

    func deactivate() async {
        guard let backend else { return }
        do {
            try await backend.deactivateChip()
            toast = "Karta zrušena"
            await reloadChips()
        } catch {
            self.error = error.localizedDescription
        }
    }

    private func reloadChips() async {
        guard let backend else { return }
        chips = (try? await backend.chips().chips) ?? chips
        await refreshTeam()
    }

    // MARK: Připravenost

    /// Problémy sestavy pro aktuální kolo (zobrazuje, co server už vrátil; nic nepřepočítává).
    var readiness: [String] {
        guard let t = team else { return [] }
        var out: [String] = []
        if !t.complete { out.append("Sestava není kompletní (\(t.players.count)/\(t.squadSize ?? 5)).") }
        if t.complete && !t.isTactical && t.players.first(where: { $0.isCaptain }) == nil { out.append("Chybí kapitán.") }
        for p in t.players {
            if let m = p.mandatoryTransfer { out.append("\(p.name): \(FantasyText.entry(m)) – výměna je zdarma.") }
            else if p.rotation?.blocked == true { out.append("\(p.name) má vyčerpanou rotaci a v kole nebude bodovat.") }
            else if p.entryStatus != nil && p.entryStatus != "CONFIRMED" { out.append("\(p.name): \(FantasyText.entry(p.entryStatus)).") }
        }
        return out
    }
}
