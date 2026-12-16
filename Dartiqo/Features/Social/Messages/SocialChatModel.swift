import SwiftUI

/// Jeden chat: zprávy, odesílání s opakováním a polling každé 2 s.
@MainActor @Observable
final class SocialChatModel {
    struct ChatItem: Identifiable, Equatable {
        /// `waiting`: bez připojení; zpráva čeká a odešle se sama, až bude internet.
        enum Status: Equatable { case sending, sent, failed, waiting }
        var message: SocialMessage
        var status: Status
        /// Příloha odesílané zprávy: lokální náhled a opakování. U odeslané zprávy `nil`.
        var outgoing: SocialOutgoingAttachment? = nil
        /// Průběh nahrávání fotky nebo videa (0…1).
        var progress: Double? = nil
        /// `clientId` se při nahrazení lokální zprávy serverovou nemění, řádek v seznamu zůstane.
        var id: String { message.clientId }
    }

    let other: SocialAuthor
    private(set) var conversationId: String?
    private let api: SocialAPI?
    /// Skupinová konverzace (id je známé vždy); `group` se obnoví s každou stránkou.
    let isGroup: Bool
    private(set) var group: SocialGroupInfo?
    /// Ze skupiny jsem odešel nebo mě odebrali: zprávy už nejdou.
    private(set) var leftGroup = false

    private(set) var messages: [ChatItem] = []
    private(set) var canMessage = true
    private(set) var blockReason: String?
    /// Kód důvodu ze serveru (`pending`, `private`…); podle něj se zámek po přijetí žádosti uvolní.
    private var blockCode: String?
    /// Konverzace zmizela (404 z pollingu).
    private(set) var closedReason: String?
    private(set) var hasMore = false
    private(set) var loaded = false
    /// Proběhlo načtení ze serveru (ne jen zprávy z paměti).
    private(set) var fetched = false
    /// Chyba načtení (první load).
    var error: String?
    /// Odmítnutí serveru (422, třeba zakázaný výraz); UI ho ukáže pod polem.
    var sendError: String?
    /// Moje zprávy po tento kurzor druhá strana přečetla.
    private(set) var otherLastReadCursor: Int?
    /// Ztlumená konverzace (bez pushů).
    private(set) var muted = false
    /// Společná série dvojice (Dart Streak) do hlavičky; `nil` = žádná / starší server.
    private(set) var streak: SocialStreak?
    /// Příchozí žádost: nahoře lišta Přijmout / Smazat / Zablokovat.
    private(set) var incomingRequest = false
    /// Moje žádost čeká na přijetí.
    private(set) var outgoingRequest = false
    /// Kdy byl druhý naposledy aktivní (ISO), obnovuje se s každým pollingem.
    private(set) var lastActiveAt: String?
    /// Druhý má aplikaci otevřenou (`nil`: starší server).
    private(set) var activeNow: Bool?
    /// Cizí zprávy, které přišly do otevřeného chatu a ještě se neukázaly s animací.
    private(set) var arrivedIds: Set<String> = []
    /// Počítadlo příchodů (pro ťuknutí).
    private(set) var arrivals = 0

    /// Animace příchodu doběhla (nebo se nepouští): zpráva už je běžná.
    func arrivalShown(_ id: String) {
        arrivedIds.remove(id)
    }

    /// Druhý hráč má chat otevřený a případně píše (z každé odpovědi pollingu).
    private(set) var presence = SocialAPI.ChatPresence()
    /// Kdy jsem naposledy poslal „píšu“ (`nil` = nepíšu).
    private var typingSentAt: Date?
    /// Jak často při psaní obnovit „píšu“ (server ho drží 6 s).
    static let typingRefresh: TimeInterval = 3
    /// Zpráva, na kterou odpovídám (lišta nad polem).
    var replyingTo: SocialMessage?
    /// Moje zpráva, kterou upravuji (lišta „Úprava zprávy“ nad polem).
    var editing: SocialMessage?
    /// Značka „změněno od“ z poslední odpovědi; polling s ní dostane upravené a smazané starší zprávy.
    private var changedSince: String?

    /// Konverzace právě otevřená na obrazovce (nastavuje `SocialChatView`).
    /// Push na popředí pro tuto konverzaci se potlačí (Task 8).
    static var visibleConversationId: String?
    /// `publicId` hráče v otevřeném chatu (i nové konverzace, která ještě nemá `id`).
    static var visibleOtherPublicId: String?

    private var pollingTask: Task<Void, Never>?
    private var polling = false
    private var loadingOlder = false

    static let pollInterval: Duration = .seconds(2)
    /// Upravit jde jen tolik sekund od odeslání (stejně jako server, ten rozhoduje).
    static let editWindow: TimeInterval = 900
    static let closedText = "Konverzace už není dostupná."
    static let groupClosedText = "Už nejsi členem skupiny."

    init(other: SocialAuthor, conversationId: String?, api: SocialAPI?, group: SocialGroupInfo? = nil) {
        self.other = other
        self.conversationId = conversationId
        self.api = api
        self.isGroup = group != nil
        self.group = group
        let outboxKey = group != nil ? "group:\(conversationId ?? "")" : other.publicId
        defer {
            // Zprávy, které čekaly na připojení, když jsem chat zavřel, jsou zpátky na konci.
            if let waiting = Self.outbox[outboxKey], !waiting.isEmpty {
                messages += waiting.filter { item in !messages.contains { $0.id == item.id } }
            }
        }
        // Otevření ze seznamu: hlavička (aktivita, přečteno) a poslední zprávy hned, server je jen obnoví.
        guard let conversationId, api != nil else { return }
        if let conversation = SocialMessagesModel.shared.conversation(conversationId) {
            apply(conversation)
        }
        if let snapshot = Self.snapshots[conversationId] {
            messages = snapshot.messages.map { ChatItem(message: $0, status: .sent) }
            hasMore = snapshot.hasMore
            loaded = true
        }
    }

    // MARK: Zprávy v paměti

    /// Posledních 50 zpráv konverzace (z otevřeného chatu nebo stažené předem ze seznamu).
    struct Snapshot {
        var messages: [SocialMessage]
        var hasMore: Bool
    }

    /// Paměť zpráv podle id konverzace; jen po dobu běhu aplikace, při změně účtu se maže.
    static var snapshots: [String: Snapshot] = [:]
    /// Zprávy čekající na připojení podle `publicId` druhého hráče (přežijí zavření chatu).
    static var outbox: [String: [ChatItem]] = [:]

    /// Uloží stránku stažené předem (nejnovějších 50 zpráv).
    static func store(_ conversationId: String, page: SocialAPI.MessagesPage) {
        snapshots[conversationId] = Snapshot(messages: page.messages, hasMore: page.hasMore)
    }

    /// Paměť má poslední zprávu konverzace (podle kurzoru), stahovat znovu netřeba.
    static func isFresh(_ conversation: SocialConversation) -> Bool {
        guard let snapshot = snapshots[conversation.id] else { return false }
        guard let last = conversation.last else { return true }
        return snapshot.messages.contains { $0.id == last.id && $0.updatedAt == last.updatedAt }
    }

    /// Zapamatuje si, co chat ukazuje (odeslané zprávy, nejnovějších 50).
    private func saveSnapshot() {
        guard let conversationId else { return }
        let sent = messages.filter { $0.status == .sent }.map(\.message)
        guard !sent.isEmpty else { return }
        Self.snapshots[conversationId] = Snapshot(messages: Array(sent.suffix(50)), hasMore: hasMore || sent.count > 50)
    }

    // MARK: Slučování

    /// Sloučí příchozí zprávy do seznamu: podle `id`, jinak podle `clientId` (nahradí odesílanou).
    /// Odeslané se řadí podle `cursor`, odesílané a selhané zůstávají na konci v pořadí vzniku.
    /// `changed` (upravené a smazané starší zprávy) jen nahradí už načtené, nové řádky nepřidává.
    /// Načtenou zprávu nahradí jen stejná nebo novější verze (`updatedAt`): starší odpověď pollingu,
    /// která vyrazila před mou úpravou nebo smazáním, je nepřepíše.
    static func merge(_ current: [ChatItem], _ incoming: [SocialMessage], changed: [SocialMessage] = []) -> [ChatItem] {
        var items = current
        for message in changed {
            if let i = items.firstIndex(where: { $0.status == .sent && $0.message.id == message.id }),
               SocialMessage.isSameOrNewer(message, than: items[i].message) {
                items[i].message = message
            }
        }
        for message in incoming {
            if let i = items.firstIndex(where: { $0.status == .sent && $0.message.id == message.id }) {
                if SocialMessage.isSameOrNewer(message, than: items[i].message) {
                    items[i] = ChatItem(message: message, status: .sent)
                }
            } else if let i = items.firstIndex(where: { $0.status != .sent && $0.message.clientId == message.clientId }) {
                items[i] = ChatItem(message: message, status: .sent)
            } else if !items.contains(where: { $0.message.id == message.id }) {
                items.append(ChatItem(message: message, status: .sent))
            }
        }
        let sent = items.filter { $0.status == .sent }.sorted { $0.message.cursor < $1.message.cursor }
        return sent + items.filter { $0.status != .sent }
    }

    /// Smí moji zprávu ještě upravit? Do 15 min podle místních hodin; konečně rozhoduje server.
    static func canEdit(_ item: ChatItem, now: Date = .now) -> Bool {
        guard item.status == .sent, item.message.mine, !item.message.deleted, item.message.kind == .text,
              item.message.body != nil else { return false }
        return now.timeIntervalSince(SocialDate.parse(item.message.createdAt)) <= editWindow
    }

    /// Náhled zprávy pro citaci (jako server: nejvýš 140 znaků). Ve skupině je jméno autora ze zprávy.
    static func preview(of message: SocialMessage, otherName: String) -> SocialReplyPreview {
        SocialReplyPreview(id: message.id, mine: message.mine, authorName: message.mine ? nil : (message.author?.displayName ?? otherName),
                           body: message.deleted ? nil : message.body.map { String($0.prefix(140)) },
                           deleted: message.deleted, kind: message.kind.rawValue)
    }

    private var lastCursor: Int? { messages.last { $0.status == .sent }?.message.cursor }
    private var firstCursor: Int? { messages.first { $0.status == .sent }?.message.cursor }

    // MARK: Načítání

    /// První načtení: zjistí, zda lze psát, a stáhne posledních 50 zpráv (je-li konverzace).
    func load() async {
        guard let api else { return }
        do {
            let page: SocialAPI.MessagesPage?
            if isGroup, let id = conversationId {
                // Skupina: psát smí každý člen, oprávnění hlídá server při odeslání.
                page = try await api.messages(id)
            } else if let id = conversationId {
                // Známá konverzace: oprávnění a zprávy souběžně, ne po sobě.
                async let withResult = api.conversation(with: other.publicId)
                async let pageResult = api.messages(id)
                let (with, fetchedPage) = try await (withResult, pageResult)
                setPermission(with.canMessage, reason: with.reason)
                page = fetchedPage
            } else {
                let with = try await api.conversation(with: other.publicId)
                setPermission(with.canMessage, reason: with.reason)
                conversationId = with.conversation?.id
                page = try await conversationId.asyncMap { try await api.messages($0) }
            }
            if let page {
                apply(page.conversation)
                presence = page.presence
                // Zprávy z paměti nahradí stránka ze serveru (smazané, upravené); odesílané zůstanou.
                messages = Self.merge(messages.filter { $0.status != .sent }, page.messages)
                hasMore = page.hasMore
                changedSince = page.changedSince
                markRead()
                saveSnapshot()
            }
            error = nil
            loaded = true
            fetched = true
        } catch {
            // Zrušené načtení (přepnutí záložky hned po otevření) není chyba: `loaded` zůstane false
            // a `.task` to při dalším zobrazení zkusí znovu.
            if Self.isCancellation(error) { return }
            if let http = error as? SocialHTTPError, http.status == 404, conversationId != nil {
                closedReason = isGroup ? Self.groupClosedText : Self.closedText
                if isGroup { leftGroup = true }
            } else if !loaded {
                self.error = error.localizedDescription
            }
            loaded = true
        }
    }

    /// Zrušený úkol nebo požadavek (síťová vrstva ho hlásí jako `APIError.network("zrušeno")`).
    static func isCancellation(_ error: Error) -> Bool {
        Task.isCancelled || error is CancellationError || (error as? URLError)?.code == .cancelled
    }

    /// Jedno kolo pollingu: nové zprávy od posledního kurzoru. 404 = konverzace už není.
    func poll() async {
        guard let api, !polling else { return }
        guard let id = conversationId else {
            await discover(api)
            return
        }
        polling = true
        defer { polling = false }
        do {
            let page = try await api.messages(id, after: lastCursor, changedSince: changedSince)
            apply(page.conversation)
            presence = page.presence
            let before = messages.count
            let known = Set(messages.map(\.id))
            messages = Self.merge(messages, page.messages, changed: page.changed)
            // Nové cizí zprávy, které přišly, zatímco je chat otevřený: view je ukáže s animací.
            let fresh = page.messages.filter { !$0.mine && !known.contains($0.clientId) }.map(\.clientId)
            if !fresh.isEmpty {
                arrivedIds.formUnion(fresh)
                arrivals += 1
            }
            if let token = page.changedSince { changedSince = token }
            if page.messages.contains(where: { !$0.mine }) || messages.count > before { markRead() }
            // Server zase odpovídá: čekající zprávy můžou jít (i když systém síť ještě nehlásí).
            if messages.contains(where: { $0.status == .waiting }) { Task { await self.flushWaiting() } }
        } catch let http as SocialHTTPError where http.status == 404 {
            closedReason = isGroup ? Self.groupClosedText : Self.closedText
            if isGroup { leftGroup = true }
            stop()
        } catch {
            // Výpadek sítě: další kolo to zkusí znovu.
        }
    }

    /// Kolo pollingu chatu, který ještě nemá konverzaci (otevřený z profilu nebo z nové zprávy).
    private var discoveryRound = 0

    /// Bez konverzace se serveru ptá jen každé `discoveryEvery`-té kolo (kolo 3, 6, 9…, tedy po 6 s).
    /// První kolo ne: `load()` se právě ptal.
    static let discoveryEvery = 3
    static func discoveryDue(round: Int) -> Bool { round > 0 && round % discoveryEvery == 0 }

    /// Prázdný chat: zjistí, jestli druhý hráč mezitím nenapsal první. Když konverzace vznikla,
    /// převezme její id (view pak přes `onChange(conversationId)` označí chat jako viditelný
    /// a push se potlačí), načte zprávy a označí je jako přečtené.
    private func discover(_ api: SocialAPI) async {
        discoveryRound += 1
        guard Self.discoveryDue(round: discoveryRound) else { return }
        polling = true
        defer { polling = false }
        guard let with = try? await api.conversation(with: other.publicId) else { return }
        setPermission(with.canMessage, reason: with.reason)
        // Mezitím mohlo id nastavit odeslání první zprávy.
        guard conversationId == nil, let id = with.conversation?.id else { return }
        conversationId = id
        guard let page = try? await api.messages(id) else { return }
        apply(page.conversation)
        presence = page.presence
        messages = Self.merge(messages, page.messages)
        hasMore = page.hasMore
        changedSince = page.changedSince
        markRead()
    }

    // MARK: V chatu a píše

    /// Text v poli se změnil: neprázdný = píšu (obnoví se nejvýš jednou za `typingRefresh`),
    /// prázdný = přestal jsem psát (pošle se jen jednou).
    func typingChanged(_ text: String) {
        guard let api, let id = conversationId, canMessage else { return }
        let typing = !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        if typing {
            if let sent = typingSentAt, Date.now.timeIntervalSince(sent) < Self.typingRefresh { return }
            typingSentAt = .now
            Task { try? await api.chatPresence(id, typing: true) }
        } else if typingSentAt != nil {
            typingSentAt = nil
            Task { try? await api.chatPresence(id, typing: false) }
        }
    }

    /// Chat se zavřel nebo šel do pozadí: druhý hráč hned uvidí, že tu nejsem (nečeká na vypršení).
    func leave() {
        typingSentAt = nil
        presence = SocialAPI.ChatPresence()
        leaveRound += 1
        let round = leaveRound
        guard let api, let id = conversationId else { return }
        // Až po doběhnutí dotazu, který už je na cestě: ten by na serveru přítomnost hned zase zapsal.
        // Chat se mezitím znovu otevřel (polling běží) = neodcházím. Zavřený chat (model pryč) odchod pošle.
        Task { [weak self] in
            try? await Task.sleep(for: Self.leaveDelay)
            if let self, self.leaveRound != round || self.pollingTask != nil { return }
            try? await api.chatPresence(id, leave: true)
        }
    }

    /// Kolikátý odchod z chatu (starší čekající odchod se po novém otevření neodešle).
    private var leaveRound = 0
    static let leaveDelay: Duration = .milliseconds(800)


    /// Starší zprávy (scroll nahoru), po 50.
    func loadOlder() async {
        guard let api, let id = conversationId, hasMore, !loadingOlder, let cursor = firstCursor else { return }
        loadingOlder = true
        defer { loadingOlder = false }
        // Značka `changedSince` se tu nebere: stránka starších zpráv neříká nic o změnách novějších.
        guard let page = try? await api.messages(id, before: cursor) else { return }
        messages = Self.merge(messages, page.messages)
        hasMore = page.hasMore
    }

    /// Načítá starší stránky, dokud v seznamu není zpráva s kurzorem `cursor` (skok z hledání).
    /// Vrátí, jestli tam je.
    func reveal(cursor: Int) async -> Bool {
        for _ in 0..<60 {
            if messages.contains(where: { $0.message.cursor == cursor }) { return true }
            guard hasMore, let first = firstCursor, first > cursor else { return false }
            if loadingOlder {
                try? await Task.sleep(for: .milliseconds(150))
                continue
            }
            let before = messages.count
            await loadOlder()
            // Stránka se nenačetla (síť): dál nezkoušet.
            if messages.count == before, !loadingOlder { return false }
        }
        return messages.contains { $0.message.cursor == cursor }
    }

    private func apply(_ conversation: SocialConversation) {
        conversationId = conversation.id
        if conversation.isGroup { group = conversation.group }
        otherLastReadCursor = conversation.otherLastReadCursor
        lastActiveAt = conversation.lastActiveAt
        activeNow = conversation.activeNow
        muted = conversation.muted
        streak = conversation.streak
        incomingRequest = conversation.state == .request && !conversation.outgoingRequest
        outgoingRequest = conversation.state == .request && conversation.outgoingRequest
        // Moje žádost mezitím přijatá: zámek „počkej na přijetí“ už neplatí.
        if !canMessage, Self.unlocksOnActive(state: conversation.state, reason: blockCode) {
            setPermission(true, reason: nil)
        }
    }

    private func setPermission(_ can: Bool, reason: String?) {
        canMessage = can
        blockCode = can ? nil : reason
        blockReason = can ? nil : Self.reasonText(reason)
    }

    /// Zámek kvůli čekající nebo smazané žádosti se uvolní, jakmile je konverzace aktivní.
    /// Jiné důvody (blokace, soukromí, nedostupný hráč) ne.
    nonisolated static func unlocksOnActive(state: SocialConversation.State, reason: String?) -> Bool {
        state == .active && (reason == "pending" || reason == "declined")
    }

    // MARK: Akce konverzace

    /// Ztlumí nebo zruší ztlumení. Vrátí, jestli se to povedlo.
    @discardableResult
    func setMuted(_ on: Bool) async -> Bool {
        guard let api, let id = conversationId else { return false }
        let before = muted
        muted = on
        do {
            try await api.setMuted(id, on: on)
            return true
        } catch {
            muted = before
            self.error = error.localizedDescription
            return false
        }
    }

    /// Přijme příchozí žádost: konverzace se přesune do schránky.
    func accept() async {
        guard let api, let id = conversationId, incomingRequest else { return }
        do {
            try await api.accept(id)
            incomingRequest = false
            await SocialMessagesModel.shared.reload()
        } catch {
            self.error = error.localizedDescription
        }
    }

    /// Smaže příchozí žádost. Vrátí `true`, když chat má zmizet.
    func decline() async -> Bool {
        guard let api, let id = conversationId else { return false }
        do {
            try await api.decline(id)
            stop()
            SocialMessagesModel.shared.remove(id)
            return true
        } catch {
            self.error = error.localizedDescription
            return false
        }
    }

    /// Smaže konverzaci u mě (skryje ji). Vrátí `true`, když chat má zmizet.
    func hide() async -> Bool {
        guard let api, let id = conversationId else { return true }
        do {
            try await api.hideConversation(id)
            stop()
            SocialMessagesModel.shared.remove(id)
            return true
        } catch {
            self.error = error.localizedDescription
            return false
        }
    }

    private func markRead() {
        guard let api, let id = conversationId else { return }
        SocialMessagesModel.shared.markReadLocally(id)
        Task { try? await api.markRead(id) }
    }

    // MARK: Odesílání

    /// Odešle text (prázdný se ignoruje). Zpráva se hned ukáže se stavem `.sending`.
    func send(_ text: String, effect: SocialMessageEffect.Key? = nil) async {
        let body = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !body.isEmpty else { return }
        let clientId = UUID().uuidString.lowercased()
        let reply = replyingTo.map { Self.preview(of: $0, otherName: other.displayName) }
        replyingTo = nil
        var local = SocialMessage(id: "local-\(clientId)", cursor: Int.max, clientId: clientId, mine: true,
                                  body: body, deleted: false,
                                  createdAt: ISO8601DateFormatter().string(from: .now), replyTo: reply)
        // Efekt se přehraje hned u odesílatele; server ho uloží se zprávou.
        local.effect = effect.map { SocialMessageEffect(key: $0, verified: false) }
        sendError = nil
        // Offline, nebo už něco čeká: zařadí se do fronty (pořadí zůstane), odešle se po připojení.
        if queueing {
            messages.append(ChatItem(message: local, status: .waiting))
            saveOutbox()
            return
        }
        messages.append(ChatItem(message: local, status: .sending))
        await deliver(clientId: clientId, body: body, replyTo: reply?.id, effect: effect)
    }

    /// Nová zpráva má počkat ve frontě: není internet, nebo před ní už něco čeká.
    private var queueing: Bool {
        !SocialNetwork.shared.online || messages.contains { $0.status == .waiting }
    }

    /// Odešle zprávu s přílohou (fotka, video, pozvánka, úspěch, zápas) a nepovinným popiskem.
    func send(_ attachment: SocialOutgoingAttachment, caption: String = "") async {
        let text = caption.trimmingCharacters(in: .whitespacesAndNewlines)
        let clientId = UUID().uuidString.lowercased()
        let reply = replyingTo.map { Self.preview(of: $0, otherName: other.displayName) }
        replyingTo = nil
        var local = SocialMessage(id: "local-\(clientId)", cursor: Int.max, clientId: clientId, mine: true,
                                  body: text, deleted: false,
                                  createdAt: ISO8601DateFormatter().string(from: .now), replyTo: reply)
        local.kind = Self.kind(of: attachment)
        local.caption = text.isEmpty ? nil : text
        local.attachment = Self.localAttachment(attachment)
        sendError = nil
        if queueing {
            messages.append(ChatItem(message: local, status: .waiting, outgoing: attachment))
            saveOutbox()
            return
        }
        messages.append(ChatItem(message: local, status: .sending, outgoing: attachment))
        await deliver(clientId: clientId, body: text, replyTo: reply?.id, attachment: attachment)
    }

    /// Znovu pošle selhanou zprávu se stejným `clientId` (server je idempotentní).
    func retry(_ clientId: String) async {
        guard let i = messages.firstIndex(where: { $0.message.clientId == clientId && ($0.status == .failed || $0.status == .waiting) }) else { return }
        let item = messages[i]
        let body = item.outgoing == nil ? item.message.body : (item.message.caption ?? "")
        guard let body else { return }
        messages[i].status = .sending
        sendError = nil
        await deliver(clientId: clientId, body: body, replyTo: item.message.replyTo?.id, attachment: item.outgoing,
                      effect: item.outgoing == nil ? item.message.effect?.key : nil)
    }

    private static func kind(of attachment: SocialOutgoingAttachment) -> SocialMessageKind {
        SocialMessageKind(rawValue: attachment.kind)
    }

    /// Bublina odesílané zprávy: karty se vykreslí hned, fotka a video z lokálních dat (`outgoing`).
    private static func localAttachment(_ attachment: SocialOutgoingAttachment) -> SocialMessageAttachment? {
        switch attachment {
        case .photo, .video: nil
        // Nahrávka se dá přehrát hned z telefonu, ještě než ji server potvrdí.
        case .voice(let url, let durationMs, let waveform): .voice(SocialMessageVoice(durationMs: durationMs, waveform: waveform, url: url.absoluteString))
        case .invite(_, let rules): .invite(rules)
        case .achievement(let achievement): .achievement(achievement)
        case .match(let match): .match(match)
        // Karty, které počítá server (výzva, checkout, statistiky), do odpovědi ukazují lokální náhled z `outgoing`.
        case .battle, .checkout, .statistics, .duel, .watch: nil
        }
    }

    private func deliver(clientId: String, body: String, replyTo: String?, attachment: SocialOutgoingAttachment? = nil,
                         effect: SocialMessageEffect.Key? = nil) async {
        guard let api else { return fail(clientId, message: nil) }
        do {
            let result: SocialAPI.SendResult
            if let attachment {
                let progress: @Sendable (Double) -> Void = { [weak self] value in
                    Task { @MainActor in self?.setProgress(clientId, value) }
                }
                result = try await api.sendAttachment(target: sendTarget, clientId: clientId, caption: body, replyTo: replyTo,
                                                      attachment: attachment, progress: progress)
                Self.cacheSentMedia(attachment, message: result.message)
            } else {
                result = try await api.sendMessage(target: sendTarget, clientId: clientId, body: body, replyTo: replyTo, effect: effect)
            }
            apply(result.conversation)
            messages = Self.merge(messages, [result.message])
        } catch APIError.network {
            // Bez připojení: zpráva počká a odešle se sama, až bude internet.
            wait(clientId)
        } catch let http as SocialHTTPError where http.status == 404 {
            closedReason = Self.closedText
            fail(clientId, message: nil)
        } catch let http as SocialHTTPError where http.status == 422 || http.status == 413 {
            // 413: video přes limit serveru; text chyby posílá server.
            fail(clientId, message: http.message)
        } catch let http as SocialHTTPError where http.status == 403 || http.status == 429 {
            // Omezený účet nebo příliš rychlé psaní: stejné texty jako jinde v Safety Shield.
            fail(clientId, message: http.safety?.message
                 ?? (http.status == 429 ? SafetyText.rateLimitedMessage(retryAfter: nil) : SafetyText.restrictedBan))
        } catch {
            fail(clientId, message: nil)
        }
    }

    /// Skupina: zprávy jdou do konverzace; jinak hráči (konverzace vznikne sama).
    private var sendTarget: SocialSendTarget {
        if isGroup, let conversationId { return .group(conversationId) }
        return .player(other.publicId)
    }

    private var outboxKey: String { isGroup ? "group:\(conversationId ?? "")" : other.publicId }

    /// Odešel jsem ze skupiny: chat se zavře, konverzace zmizí ze seznamu.
    func leaveGroup() async -> Bool {
        guard let api, let id = conversationId, isGroup else { return false }
        do {
            try await api.leaveGroup(id)
            leftGroup = true
            stop()
            SocialMessagesModel.shared.remove(id)
            return true
        } catch {
            self.error = (error as? SocialHTTPError)?.message ?? error.localizedDescription
            return false
        }
    }

    /// Skupina se změnila (název, členové) mimo chat: hlavička se obnoví hned.
    func applyGroup(_ conversation: SocialConversation) {
        apply(conversation)
    }

    private func setProgress(_ clientId: String, _ value: Double) {
        if let i = messages.firstIndex(where: { $0.message.clientId == clientId && $0.status == .sending }) {
            messages[i].progress = value
        }
    }

    /// Právě odeslaná fotka (nebo náhled videa) se dá do mezipaměti pod adresou ze serveru,
    /// i na disk, takže bublina po potvrzení nebliká a nestahuje to, co telefon už má (ani po spuštění).
    private static func cacheSentMedia(_ attachment: SocialOutgoingAttachment, message: SocialMessage) {
        switch (attachment, message.attachment) {
        case (.photo(let data), .photo(let media)?):
            SocialMediaCache.shared.storeMessage(data, path: media.url)
        case (.video(let url, _, let poster), .video(let media)?):
            if let thumb = media.thumbUrl { SocialMediaCache.shared.storeMessage(poster, path: thumb) }
            SocialMediaCache.shared.storeMessageVideo(from: url, path: media.url)
        case (.voice(let url, _, _), .voice(let voice)?):
            SocialMediaCache.shared.storeMessageAudio(from: url, path: voice.url)
        default:
            break
        }
    }

    private func wait(_ clientId: String) {
        if let i = messages.firstIndex(where: { $0.message.clientId == clientId && $0.status != .sent }) {
            messages[i].status = .waiting
            messages[i].progress = nil
        }
        saveOutbox()
    }

    private var flushing = false

    /// Odešle zprávy, které čekaly na připojení, jednu po druhé v pořadí. Když síť zase vypadne,
    /// zbytek počká na další pokus.
    func flushWaiting() async {
        guard !flushing, api != nil else { return }
        flushing = true
        defer { flushing = false; saveOutbox() }
        while let item = messages.first(where: { $0.status == .waiting }) {
            await retry(item.id)
            if messages.contains(where: { $0.id == item.id && $0.status == .waiting }) { break }
        }
    }

    /// Čekající zprávy si pamatuje i po zavření chatu.
    private func saveOutbox() {
        let waiting = messages.filter { $0.status == .waiting }
        Self.outbox[outboxKey] = waiting.isEmpty ? nil : waiting
    }

    private func fail(_ clientId: String, message: String?) {
        if let i = messages.firstIndex(where: { $0.message.clientId == clientId && $0.status != .sent }) {
            messages[i].status = .failed
            messages[i].progress = nil
        }
        if let message { sendError = message }
    }

    /// Uloží úpravu zprávy, kterou upravuji (`editing`). Vrátí `true` při úspěchu; při chybě zůstane
    /// režim úpravy i text a chyba je v `sendError`.
    func saveEdit(_ text: String) async -> Bool {
        guard let target = editing else { return false }
        let body = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !body.isEmpty else { return false }
        if body == target.body {
            editing = nil
            return true
        }
        guard let api else { return false }
        sendError = nil
        do {
            let saved = try await api.editMessage(target.id, body: body)
            messages = Self.merge(messages, [], changed: [saved])
            if editing?.id == target.id { editing = nil }
            return true
        } catch let http as SocialHTTPError where http.status == 422 || http.status == 404 {
            sendError = http.message
        } catch let http as SocialHTTPError where http.status == 403 || http.status == 429 {
            sendError = http.safety?.message
                ?? (http.status == 429 ? SafetyText.rateLimitedMessage(retryAfter: nil) : SafetyText.restrictedBan)
        } catch {
            sendError = "Úpravu se nepodařilo uložit. Zkus to znovu."
        }
        return false
    }

    /// Zástupná bublina zprávy smazané jen pro mě: bez textu, citace a štítku. Verze je konečná,
    /// takže ji starší odpověď pollingu (ještě s textem) nepřepíše.
    static func hiddenPlaceholder(_ message: SocialMessage) -> SocialMessage {
        var m = message
        m.body = nil
        m.replyTo = nil
        m.edited = false
        m.deleted = true
        m.hiddenForMe = true
        m.updatedAt = SocialMessage.finalVersion
        return m
    }

    /// Smaže zprávu jen mně: bublina se hned změní na „Smazal jsi jen pro sebe“, při chybě se vrátí.
    func hideForMe(_ id: String) async {
        guard let api, let i = messages.firstIndex(where: { $0.message.id == id && $0.status == .sent }) else { return }
        let original = messages[i]
        let wasLast = messages.last { $0.status == .sent }?.message.id == id
        messages[i].message = Self.hiddenPlaceholder(original.message)
        if replyingTo?.id == id { replyingTo = nil }
        if editing?.id == id { editing = nil }
        do {
            try await api.hideMessage(id)
            // Náhled poslední zprávy v seznamu se změnil.
            if wasLast { Task { await SocialMessagesModel.shared.reload() } }
        } catch {
            // Pole se mohlo během čekání změnit, index se hledá znovu.
            if let j = messages.firstIndex(where: { $0.message.id == id }) { messages[j] = original }
            self.error = error.localizedDescription
        }
    }

    /// Smaže moji zprávu (`id` zprávy). Lokálně z ní zbyde „smazaná“ bublina.
    func delete(_ id: String) async {
        guard let api, messages.contains(where: { $0.message.id == id && $0.status == .sent }) else { return }
        do {
            try await api.deleteMessage(id)
            // Pole se mohlo během čekání změnit (polling, starší zprávy), index se hledá znovu.
            if let i = messages.firstIndex(where: { $0.message.id == id }) {
                messages[i].message.deleted = true
                messages[i].message.body = nil
                messages[i].message.replyTo = nil
                messages[i].message.attachment = nil
                messages[i].message.caption = nil
                messages[i].message.kind = .text
                messages[i].message.updatedAt = SocialMessage.finalVersion
            }
            // Citace smazané zprávy v načtených odpovědích.
            for i in messages.indices where messages[i].message.replyTo?.id == id {
                messages[i].message.replyTo?.body = nil
                messages[i].message.replyTo?.deleted = true
            }
            if editing?.id == id { editing = nil }
        } catch {
            self.error = error.localizedDescription
        }
    }

    // MARK: Pozvánky do online zápasu

    /// Založí soukromou online lobby a pozve do ní druhého hráče zprávou. Vrátí id lobby, do které se má
    /// odesílatel přesunout, nebo `nil` (chyba je v `sendError`). Když už lobby mám otevřenou, pozve do ní.
    func invite(_ settings: OnlineLobbySettings) async -> String? {
        guard let online = DartiqoAccount.shared.api else {
            sendError = "Online hra potřebuje přihlášení."
            return nil
        }
        let match: OnlineMatch
        var created = false
        do {
            if let current = try await online.currentOnline(), current.isOpen {
                match = current
            } else {
                match = try await online.createOnline(settings)
                created = true
            }
        } catch {
            sendError = error.localizedDescription
            return nil
        }
        let rules = SocialMessageInvite(inviteId: 0, matchId: match.id, status: .pending,
                                        startingScore: match.rules.startingScore, outRule: match.rules.outRule,
                                        legsToWin: match.rules.legsToWin, setsToWin: match.rules.setsToWin ?? 1,
                                        format: match.rules.format ?? "firstTo")
        await send(.invite(matchId: match.id, rules: rules))
        let failed = messages.last { if case .invite(let id, _)? = $0.outgoing { return id == match.id } else { return false } }?.status == .failed
        if failed {
            // Pozvánka neodešla (třeba nejsme přátelé): nově založená lobby by jen visela.
            if created { try? await online.abandonOnline(match.id) }
            messages.removeAll { item in
                if case .invite(let id, _)? = item.outgoing, item.status == .failed { return id == match.id }
                return false
            }
            if sendError == nil { sendError = "Pozvánku se nepodařilo poslat." }
            return nil
        }
        return match.id
    }

    /// Přijme pozvánku ze zprávy; vrátí id lobby, do které se má hráč přesunout.
    func acceptInvite(_ messageId: String) async -> String? {
        guard let api else { return nil }
        sendError = nil
        do {
            let result = try await api.acceptInvite(message: messageId)
            messages = Self.merge(messages, [], changed: [result.message])
            return result.match.id
        } catch let http as SocialHTTPError {
            sendError = http.message.isEmpty ? "Pozvánku se nepodařilo přijmout." : http.message
            // Lobby mezitím zaniklo: nový stav pozvánky přinese polling.
            await poll()
        } catch {
            sendError = error.localizedDescription
        }
        return nil
    }

    func declineInvite(_ messageId: String) async {
        guard let api else { return }
        sendError = nil
        do {
            let message = try await api.declineInvite(message: messageId)
            messages = Self.merge(messages, [], changed: [message])
        } catch {
            sendError = error.localizedDescription
        }
    }


    // MARK: Dart Battle

    /// Výzvy, na kterých právě běží akce (karta ukáže kolečko a zablokuje tlačítka).
    private(set) var battleBusy: Set<String> = []

    /// Pošle výzvu. Když ji server odmítne (třeba nejsme přátelé), lokální karta zmizí a chyba zůstane v `sendError`.
    func sendBattle(_ draft: SocialBattleDraft, message: String) async -> String? {
        sendError = nil
        await send(.battle(draft), caption: message)
        let failed = messages.last { if case .battle(let d)? = $0.outgoing { return d == draft } else { return false } }
        if let failed, failed.status == .failed {
            messages.removeAll { $0.id == failed.id }
            let error = sendError ?? "Výzvu se nepodařilo poslat."
            sendError = nil
            return error
        }
        return nil
    }

    /// Akce na výzvě. Přijetí, odmítnutí a zrušení se ukážou hned (optimisticky) a při chybě se vrátí.
    /// Vrátí id online lobby, do které se má hráč přesunout (start, připojení), jinak `nil`.
    func battle(_ battle: SocialBattle, _ action: SocialBattle.Action) async -> String? {
        if action == .rematch { await rematch(battle); return nil }
        if action == .open, let match = battle.matchId { return match }
        guard let api, !battleBusy.contains(battle.battleId) else { return nil }
        sendError = nil
        battleBusy.insert(battle.battleId)
        defer { battleBusy.remove(battle.battleId) }
        if let optimistic = Self.optimistic(battle, action) { updateBattle(optimistic) }
        do {
            let result = try await api.battle(battle.battleId, action: action)
            if let message = result.message {
                messages = Self.merge(messages, [], changed: [message])
            } else {
                updateBattle(result.battle)
            }
            return result.match?.id
        } catch {
            // Rollback: karta se vrátí do stavu před klepnutím, nový stav přinese polling.
            updateBattle(battle)
            sendError = (error as? SocialHTTPError).map { $0.message.isEmpty ? "Akce se nepovedla." : $0.message } ?? error.localizedDescription
            await poll()
            return nil
        }
    }

    /// Odveta: nová výzva se stejnými pravidly (server ji pošle jako novou zprávu).
    private func rematch(_ battle: SocialBattle) async {
        guard let api, !battleBusy.contains(battle.battleId) else { return }
        battleBusy.insert(battle.battleId)
        defer { battleBusy.remove(battle.battleId) }
        sendError = nil
        do {
            let result = try await api.rematch(battle.battleId, clientId: UUID().uuidString.lowercased())
            apply(result.conversation)
            messages = Self.merge(messages, [result.message])
        } catch {
            sendError = (error as? SocialHTTPError).map { $0.message.isEmpty ? "Odvetu se nepodařilo poslat." : $0.message } ?? error.localizedDescription
        }
    }

    /// Okamžitý stav po klepnutí (bez čekání na server).
    nonisolated static func optimistic(_ battle: SocialBattle, _ action: SocialBattle.Action) -> SocialBattle? {
        var next = battle
        switch action {
        case .accept:
            next.status = battle.scheduledAt == nil ? .accepted : .scheduled
            next.actions = battle.scheduledAt == nil ? [.start, .cancel] : [.cancel]
        case .decline:
            next.status = .declined
            next.actions = []
        case .cancel:
            next.status = .cancelled
            next.actions = []
        default:
            return nil
        }
        return next
    }

    /// Nahradí výzvu ve všech kartách, které ji ukazují (výzva i výsledek).
    private func updateBattle(_ battle: SocialBattle) {
        for i in messages.indices {
            switch messages[i].message.attachment {
            case .battle(let b)? where b.battleId == battle.battleId:
                messages[i].message.attachment = .battle(battle)
            case .battleResult(let b)? where b.battleId == battle.battleId:
                messages[i].message.attachment = .battleResult(battle)
            default:
                break
            }
        }
    }

    // MARK: Daily Duel

    /// Pošle Daily Duel (`challenge` nil = výzva dne). Když ho server odmítne, lokální karta zmizí a vrátí se chyba.
    func sendDuel(challenge: String?, message: String) async -> String? {
        sendError = nil
        let attachment = SocialOutgoingAttachment.duel(challenge: challenge)
        await send(attachment, caption: message)
        let failed = messages.last { $0.outgoing == attachment }
        if let failed, failed.status == .failed {
            messages.removeAll { $0.id == failed.id }
            let error = sendError ?? "Duel se nepodařilo poslat."
            sendError = nil
            return error
        }
        return nil
    }

    /// Odmítnutí, zrušení, odveta a sdílení duelu. Hraní otevírá obrazovka (`SocialDuelPlayView`).
    func duel(_ duel: SocialDuel, _ action: SocialDuel.Action) async {
        guard let api, !battleBusy.contains(duel.duelId) else { return }
        battleBusy.insert(duel.duelId)
        defer { battleBusy.remove(duel.duelId) }
        sendError = nil
        do {
            switch action {
            case .rematch:
                let result = try await api.duelRematch(duel.duelId, clientId: UUID().uuidString.lowercased())
                apply(result.conversation)
                messages = Self.merge(messages, [result.message])
            case .share:
                // Stejné uuid pro stejný duel: opakované klepnutí nevytvoří druhý příspěvek.
                try await api.shareDuel(duel.duelId, uuid: Self.shareId(duel.duelId), body: "")
                notice = "Výsledek duelu je ve feedu."
            case .decline, .cancel:
                var optimistic = duel
                optimistic.status = action == .decline ? .declined : .cancelled
                optimistic.actions = [.rematch]
                updateDuel(optimistic)
                let result = try await api.duel(duel.duelId, action: action)
                applyDuel(result)
            default:
                return
            }
        } catch {
            if action == .decline || action == .cancel { updateDuel(duel) }
            sendError = (error as? SocialHTTPError).map { $0.message.isEmpty ? "Akce se nepovedla." : $0.message } ?? error.localizedDescription
        }
    }

    /// Krátké potvrzení akce (sdílení do feedu).
    var notice: String?

    /// Stabilní uuid příspěvku pro sdílení duelu (v4 tvar z uuid duelu).
    nonisolated static func shareId(_ duelId: String) -> String {
        var hex = Array(duelId.replacingOccurrences(of: "-", with: "").lowercased())
        guard hex.count == 32 else { return UUID().uuidString.lowercased() }
        // Jiné uuid než duel: obrácené pořadí, verze 4 a varianta 8.
        hex.reverse()
        hex[12] = "4"
        hex[16] = "8"
        let s = String(hex)
        let parts = [s.prefix(8), s.dropFirst(8).prefix(4), s.dropFirst(12).prefix(4), s.dropFirst(16).prefix(4), s.dropFirst(20)]
        return parts.map(String.init).joined(separator: "-")
    }

    /// Nový stav duelu ze serveru (akce, hra): karta v chatu se obnoví hned.
    func applyDuel(_ play: SocialDuelPlay) {
        if let message = play.message {
            messages = Self.merge(messages, [], changed: [message])
        }
        updateDuel(play.duel)
    }

    /// Nahradí duel ve všech kartách, které ho ukazují (výzva i výsledek).
    private func updateDuel(_ duel: SocialDuel) {
        for i in messages.indices {
            switch messages[i].message.attachment {
            case .duel(let d)? where d.duelId == duel.duelId:
                messages[i].message.attachment = .duel(duel)
            case .duelResult(let d)? where d.duelId == duel.duelId:
                messages[i].message.attachment = .duelResult(duel)
            default:
                break
            }
        }
    }

    var duelAPI: SocialAPI? { api }

    // MARK: Group League a Watch Together

    /// Akce na kartě ligy (přihlásit, odmítnout, spustit…). Karta se obnoví z odpovědi.
    func league(_ league: SocialLeague, _ action: SocialLeague.Action) async {
        guard let api, !battleBusy.contains(league.leagueId) else { return }
        battleBusy.insert(league.leagueId)
        defer { battleBusy.remove(league.leagueId) }
        sendError = nil
        do {
            let key = action == .newSeason ? UUID().uuidString.lowercased() : nil
            updateLeague(try await api.leagueAction(league.leagueId, action, clientKey: key))
            await poll()
        } catch {
            sendError = (error as? SocialHTTPError).map { $0.message.isEmpty ? "Akce se nepovedla." : $0.message } ?? error.localizedDescription
        }
    }

    /// Ligový zápas: spustí online lobby (nebo do ní vstoupí). Vrátí id lobby.
    func leagueMatch(_ fixture: SocialLeagueFixture) async -> String? {
        guard let api, !battleBusy.contains(fixture.matchId) else { return nil }
        battleBusy.insert(fixture.matchId)
        defer { battleBusy.remove(fixture.matchId) }
        sendError = nil
        do {
            return try await api.leagueMatch(fixture.matchId, join: fixture.actions.contains(.join)).id
        } catch {
            sendError = (error as? SocialHTTPError).map { $0.message.isEmpty ? "Zápas se nepodařilo spustit." : $0.message } ?? error.localizedDescription
            return nil
        }
    }

    /// Nahradí ligu ve všech kartách, které ji ukazují.
    func updateLeague(_ league: SocialLeague) {
        for i in messages.indices {
            if case .league(let l)? = messages[i].message.attachment, l.leagueId == league.leagueId {
                messages[i].message.attachment = .league(league)
            }
        }
    }

    /// Tip na vítěze sdíleného zápasu. Ukáže se hned, při chybě se vrátí.
    func vote(_ watch: SocialWatch, pick: String) async {
        guard let api, watch.canVote, !battleBusy.contains(watch.watchId) else { return }
        battleBusy.insert(watch.watchId)
        defer { battleBusy.remove(watch.watchId) }
        sendError = nil
        updateWatch(Self.voted(watch, pick: pick))
        do {
            updateWatch(try await api.voteWatch(watch.watchId, pick: pick))
        } catch {
            updateWatch(watch)
            sendError = (error as? SocialHTTPError).map { $0.message.isEmpty ? "Tip se nepodařilo uložit." : $0.message } ?? error.localizedDescription
        }
    }

    /// Okamžitý stav tipů: můj starý tip pryč, nový přidaný.
    nonisolated static func voted(_ watch: SocialWatch, pick: String) -> SocialWatch {
        var next = watch
        if let old = watch.myVote {
            if old == "home" { next.votes.home = max(0, next.votes.home - 1) } else { next.votes.away = max(0, next.votes.away - 1) }
            next.votes.total = max(0, next.votes.total - 1)
        }
        if pick == "home" { next.votes.home += 1 } else { next.votes.away += 1 }
        next.votes.total += 1
        next.myVote = pick
        return next
    }

    /// Živé skóre sdíleného zápasu (karta ho obnovuje, dokud je vidět a zápas běží).
    func refreshWatch(_ id: String) async {
        guard let api, let fresh = try? await api.watch(id) else { return }
        updateWatch(fresh)
    }

    private func updateWatch(_ watch: SocialWatch) {
        for i in messages.indices {
            if case .watch(let w)? = messages[i].message.attachment, w.watchId == watch.watchId, w != watch {
                messages[i].message.attachment = .watch(watch)
            }
        }
    }

    // MARK: Reakce

    /// Nastaví moji reakci (stejná reakce znovu ji odebere). Ukáže se hned, při chybě se vrátí.
    func react(_ item: ChatItem, _ key: String) async {
        guard let api, item.status == .sent, let i = messages.firstIndex(where: { $0.id == item.id }) else { return }
        let before = messages[i].message
        let removing = before.reactions.contains { $0.key == key && $0.mine }
        messages[i].message.reactions = Self.reacted(before.reactions, key: removing ? nil : key)
        do {
            let fresh = try await api.react(message: before.id, reaction: removing ? nil : key)
            messages = Self.merge(messages, [], changed: [fresh])
        } catch {
            if let j = messages.firstIndex(where: { $0.id == item.id }) { messages[j].message.reactions = before.reactions }
            sendError = (error as? SocialHTTPError).map { $0.message.isEmpty ? "Reakce se nepovedla." : $0.message } ?? error.localizedDescription
        }
    }

    /// Okamžitý stav reakcí: moje stará reakce pryč, nová (pokud je) přidaná.
    nonisolated static func reacted(_ reactions: [SocialMessageReaction], key: String?) -> [SocialMessageReaction] {
        var list = reactions.compactMap { r -> SocialMessageReaction? in
            guard r.mine else { return r }
            return r.count > 1 ? SocialMessageReaction(key: r.key, count: r.count - 1, mine: false) : nil
        }
        if let key {
            if let i = list.firstIndex(where: { $0.key == key }) {
                list[i].count += 1
                list[i].mine = true
            } else {
                list.append(SocialMessageReaction(key: key, count: 1, mine: true))
            }
        }
        return list.sorted { $0.count > $1.count }
    }

    // MARK: Polling

    /// Spustí polling každé 2 s. View ho zastaví při odchodu a při `scenePhase != .active`.
    func start() {
        guard pollingTask == nil else { return }
        pollingTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: Self.pollInterval)
                guard !Task.isCancelled else { break }
                guard let self else { break }
                await self.poll()
            }
        }
    }

    func stop() {
        pollingTask?.cancel()
        pollingTask = nil
        saveSnapshot()
        saveOutbox()
    }

    nonisolated static func reasonText(_ reason: String?) -> String {
        switch reason {
        case "private": return "Tomuto hráči mohou psát jen přátelé."
        case "blocked": return "Tomuto hráči nelze psát."
        case "pending", "declined": return "Počkej, až hráč žádost přijme."
        default: return "Tomuto hráči teď nelze psát."
        }
    }
}

#if DEBUG
// Jen pro #Preview: naplní model ukázkovými daty (data jsou v kódu náhledu).
extension SocialChatModel {
    func preview(_ items: [ChatItem], otherLastReadCursor: Int? = nil, incomingRequest: Bool = false,
                 canMessage: Bool = true, blockReason: String? = nil, sendError: String? = nil) {
        messages = items
        self.otherLastReadCursor = otherLastReadCursor
        self.incomingRequest = incomingRequest
        self.canMessage = canMessage
        self.blockReason = blockReason
        self.sendError = sendError
        loaded = true
    }
}
#endif

private extension Optional {
    func asyncMap<T>(_ transform: (Wrapped) async throws -> T) async rethrows -> T? {
        guard let self else { return nil }
        return try await transform(self)
    }
}
