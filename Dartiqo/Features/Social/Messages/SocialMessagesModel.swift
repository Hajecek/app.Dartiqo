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

    private var inboxCursor: Int?
    private var requestsCursor: Int?
    private var loadingMore = false

    func requestOpen(chat: String?) {
        openChat = chat
        openRequest += 1
    }

    /// Obnoví první stránku obou schránek (žádosti se načtou jen pro počet, když je seznam prázdný).
    func reload() async {
        guard let api = SocialAPI() else { return }
        do {
            async let inboxPage = api.conversations(box: .inbox)
            async let requestsPage = api.conversations(box: .requests)
            let (i, r) = try await (inboxPage, requestsPage)
            inbox = i.conversations
            inboxCursor = i.nextCursor
            requests = r.conversations
            requestsCursor = r.nextCursor
            setCounts(unread: i.unread, requests: i.requests)
            loaded = true
            error = nil
        } catch {
            if !loaded { self.error = error.localizedDescription }
            loaded = true
        }
    }

    /// Další stránka dané schránky (stránkování po 30).
    func loadMore(box: SocialConversation.Box) async {
        guard !loadingMore, let api = SocialAPI() else { return }
        let cursor = box == .inbox ? inboxCursor : requestsCursor
        guard let cursor else { return }
        loadingMore = true
        defer { loadingMore = false }
        guard let page = try? await api.conversations(box: box, before: cursor) else { return }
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
        guard let api = SocialAPI(), let counts = try? await api.messageUnread() else { return }
        setCounts(unread: counts.unread, requests: counts.requests)
    }

    /// Konverzace zmizela (skrytá, odmítnutá, smazaná): vyndá ji ze seznamů.
    func remove(_ id: String) {
        inbox.removeAll { $0.id == id }
        requests.removeAll { $0.id == id }
        requestCount = requests.count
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

    func reset() {
        inbox = []
        requests = []
        inboxCursor = nil
        requestsCursor = nil
        openChat = nil
        loaded = false
        error = nil
        setCounts(unread: 0, requests: 0)
    }
}
