import SwiftUI
import UserNotifications

/// Číslo na ikoně aplikace: nepřečtená upozornění + konverzace s nepřečtenými zprávami.
/// Žádosti o zprávu se nepočítají (cizí člověk nemůže nikomu zvednout odznak).
@MainActor
enum SocialBadge {
    static func update() {
        let count = SocialNotificationsModel.shared.unread + SocialMessagesModel.shared.unread
        UNUserNotificationCenter.current().setBadgeCount(count) { _ in }
    }
}

/// Seznam konverzací (schránka a žádosti) a počty pro odznaky.
@MainActor @Observable
final class SocialMessagesModel {
    static let shared = SocialMessagesModel()

    private(set) var inbox: [SocialConversation] = []
    private(set) var requests: [SocialConversation] = []
    /// Počet konverzací s nepřečtenými zprávami (odznak záložky a ikony).
    private(set) var unread = 0
    /// Počet čekajících žádostí (jen číslo u přepínače).
    private(set) var requestCount = 0
    private(set) var loaded = false
    var error: String?
    /// Cíl z pushe: `publicId` hráče nebo `conversationId`. Zprávy ho převezmou a vynulují.
    var openChat: String?
    /// Klepnutí na push: zvýší se, Dartiqo přepne na Social → Zprávy.
    private(set) var openRequest = 0
    /// Push se má otevřít, Social ho ještě nepřevzal (studený start, Social se teprve vytvoří).
    var pendingOpen = false

    private var inboxCursor: Int?
    private var requestsCursor: Int?
    private var loadingMore = false
    /// Zvyšuje se při úplném nahrazení seznamů; rozběhnuté `loadMore` se pak zahodí.
    private var epoch = 0

    func requestOpen(chat: String?) {
        openChat = chat
        pendingOpen = true
        openRequest += 1
    }

    /// Načte první stránku obou schránek. Bez `replace` (periodické obnovení) se stránka sloučí
    /// do načteného seznamu, takže starší stránky z `loadMore` zůstanou. S `replace` (první načtení,
    /// tah dolů) se seznamy nahradí celé a kurzory vrátí na začátek.
    func reload(replace: Bool = false) async {
        guard let api = SocialAPI() else { return }
        // Po `reset()` (jiný účet) se pozdní odpověď zahodí.
        let started = epoch
        do {
            async let inboxPage = api.conversations(box: .inbox)
            async let requestsPage = api.conversations(box: .requests)
            let (i, r) = try await (inboxPage, requestsPage)
            guard started == epoch else { return }
            if replace || !loaded {
                epoch += 1
                inbox = i.conversations
                inboxCursor = i.nextCursor
                requests = r.conversations
                requestsCursor = r.nextCursor
            } else {
                let mi = Self.merge(inbox, page: i.conversations, hasMore: i.nextCursor != nil)
                inbox = mi
                if mi.count == i.conversations.count { inboxCursor = i.nextCursor }
                let mr = Self.merge(requests, page: r.conversations, hasMore: r.nextCursor != nil)
                requests = mr
                if mr.count == r.conversations.count { requestsCursor = r.nextCursor }
            }
            setCounts(unread: i.unread, requests: i.requests)
            loaded = true
            error = nil
            Task { await prefetch(api) }
        } catch {
            guard started == epoch else { return }
            if !loaded { self.error = error.localizedDescription }
            loaded = true
        }
    }

    /// Sloučí čerstvou první stránku do načteného seznamu: řádky z `page` jdou nahoru v pořadí
    /// serveru (změněné se posunou, nové přibudou), starší načtené řádky zůstanou. Řádek, který
    /// server v rozsahu první stránky už nevrací, zmizí. `hasMore == false` znamená, že stránka
    /// je celý seznam, takže se nic dalšího nedrží.
    nonisolated static func merge(_ current: [SocialConversation], page: [SocialConversation], hasMore: Bool) -> [SocialConversation] {
        guard hasMore, let oldest = page.last else { return page }
        let ids = Set(page.map(\.id))
        // Datumy jsou ISO8601 v UTC, takže řetězcové porovnání odpovídá časovému. Shodný čas na hranici
        // stránky (`<=`) zůstane: řádky ze stránky jsou už vyřazené podle id, duplikát tedy nevznikne.
        let older = current.filter { !ids.contains($0.id) && $0.updatedAt <= oldest.updatedAt }
        return page + older
    }

    /// Další stránka dané schránky (stránkování po 30).
    func loadMore(box: SocialConversation.Box) async {
        guard !loadingMore, let api = SocialAPI() else { return }
        let cursor = box == .inbox ? inboxCursor : requestsCursor
        guard let cursor else { return }
        loadingMore = true
        defer { loadingMore = false }
        let started = epoch
        guard let page = try? await api.conversations(box: box, before: cursor), started == epoch else { return }
        switch box {
        case .inbox:
            inbox += page.conversations.filter { c in !inbox.contains { $0.id == c.id } }
            inboxCursor = page.nextCursor
        case .requests:
            requests += page.conversations.filter { c in !requests.contains { $0.id == c.id } }
            requestsCursor = page.nextCursor
        }
        setCounts(unread: page.unread, requests: page.requests)
    }

    /// Jen čísla pro odznaky; chyba nic nemění.
    func refreshCounts() async {
        guard let api = SocialAPI() else { return }
        let started = epoch
        guard let counts = try? await api.messageUnread(), started == epoch else { return }
        setCounts(unread: counts.unread, requests: counts.requests)
    }

    /// Konverzace zmizela (skrytá, odmítnutá, smazaná): vyndá ji ze seznamů.
    func remove(_ id: String) {
        let wasUnread = inbox.first { $0.id == id }?.unread == true
        let wasRequest = requests.contains { $0.id == id }
        inbox.removeAll { $0.id == id }
        requests.removeAll { $0.id == id }
        setCounts(unread: wasUnread ? max(0, unread - 1) : unread,
                  requests: wasRequest ? max(0, requestCount - 1) : requestCount)
    }

    /// Místní označení přečteno (chat se otevřel), než přijde nová stránka ze serveru.
    func markReadLocally(_ id: String) {
        guard let index = inbox.firstIndex(where: { $0.id == id }), inbox[index].unread else { return }
        inbox[index].unread = false
        setCounts(unread: max(0, unread - 1), requests: requestCount)
    }

    private func setCounts(unread: Int, requests: Int) {
        self.unread = unread
        requestCount = requests
        SocialBadge.update()
    }

    /// Konverzace ze seznamu (hlavička chatu se z ní vyplní hned při otevření).
    func conversation(_ id: String) -> SocialConversation? {
        inbox.first { $0.id == id } ?? requests.first { $0.id == id }
    }

    /// Kolik konverzací shora stáhnout předem, aby se po otevření zprávy ukázaly hned.
    static let prefetchCount = 6
    private var prefetching = false

    /// Stáhne poslední zprávy horních konverzací, které v paměti chybí nebo jsou zastaralé.
    /// Jako náhled (`peek`): nezapíše „v chatu“ a nic neoznačí jako přečtené.
    private func prefetch(_ api: SocialAPI) async {
        guard !prefetching else { return }
        prefetching = true
        defer { prefetching = false }
        let started = epoch
        for conversation in inbox.prefix(Self.prefetchCount) where conversation.state == .active {
            guard !SocialChatModel.isFresh(conversation) else { continue }
            guard let page = try? await api.messages(conversation.id, peek: true), started == epoch else { return }
            SocialChatModel.store(conversation.id, page: page)
        }
    }

    func reset() {
        SocialChatModel.snapshots = [:]
        inbox = []
        requests = []
        inboxCursor = nil
        requestsCursor = nil
        openChat = nil
        pendingOpen = false
        epoch += 1
        loaded = false
        error = nil
        setCounts(unread: 0, requests: 0)
    }
}

#if DEBUG
// Jen pro #Preview: naplní seznamy ukázkovými daty (data jsou v kódu náhledu).
extension SocialMessagesModel {
    func preview(inbox: [SocialConversation], requests: [SocialConversation] = []) {
        self.inbox = inbox
        self.requests = requests
        unread = inbox.filter(\.unread).count
        requestCount = requests.count
        loaded = true
    }
}
#endif
