import Foundation
import Observation

/// Řazení řady Stories (čistá funkce, aby šla testovat).
enum SocialStoryTray {
    /// Vyhodí prošlé Stories a autory bez Stories, seřadí: já (`me` nebo Stories s `mine`), neviděné, viděné;
    /// uvnitř skupiny `latestAt` sestupně. `allSeen` se přepočítá ze zbylých Stories.
    static func arrange(_ authors: [SocialStoryTrayAuthor], me: String?, now: Date) -> [SocialStoryTrayAuthor] {
        let alive = authors.compactMap { author -> SocialStoryTrayAuthor? in
            let stories = author.stories.filter { !$0.isExpired(now) }
            guard !stories.isEmpty else { return nil }
            var copy = author
            copy.stories = stories
            copy.allSeen = stories.allSatisfy(\.seen)
            return copy
        }
        func group(_ author: SocialStoryTrayAuthor) -> Int {
            // `mine` ze serveru platí i u uloženého účtu bez `publicId`.
            if author.stories.contains(where: \.mine) { return 0 }
            if let me, author.author.publicId == me { return 0 }
            return author.allSeen ? 2 : 1
        }
        return alive.enumerated().sorted { l, r in
            let gl = group(l.element), gr = group(r.element)
            if gl != gr { return gl < gr }
            let dl = SocialDate.parse(l.element.latestAt), dr = SocialDate.parse(r.element.latestAt)
            if dl != dr { return dl > dr }
            return l.offset < r.offset
        }.map(\.element)
    }
}

/// Stav řady Stories nad feedem: autoři z `GET /stories` a jejich lokální úpravy
/// (viděno, reakce, smazání).
@MainActor
@Observable
final class SocialStoriesModel {
    private(set) var authors: [SocialStoryTrayAuthor] = []
    private(set) var loaded = false
    /// Story, u kterých už šlo na server „zobrazeno“.
    private var viewSent: Set<String> = []

    init() {}

    /// Pro testy: hotová řada.
    init(authors: [SocialStoryTrayAuthor]) {
        self.authors = authors
        loaded = true
    }

    /// Chyba řadu nemění (zůstane naposledy načtený stav) a nic nehází.
    func reload() async {
        guard let api = SocialAPI() else {
            authors = []
            loaded = true
            return
        }
        do {
            let fetched = try await api.stories()
            authors = SocialStoryTray.arrange(fetched, me: DartiqoAccount.shared.user?.publicId, now: .now)
        } catch {
            // Řada se skryje nebo zůstane, jak byla; feed tím nesmí být dotčen.
        }
        loaded = true
    }

    /// Lokálně označí Story jako viděnou a jednou ji pošle na server. Pořadí autorů nemění.
    func markSeen(_ storyID: String) {
        update(storyID) { $0.seen = true }
        guard viewSent.insert(storyID).inserted, let api = SocialAPI() else { return }
        Task { try? await api.viewStory(storyID) }
    }

    /// Reakce se ukáže hned; při chybě se vrátí původní a výsledek je `false`.
    func react(_ storyID: String, emoji: String) async -> Bool {
        guard let current = story(storyID), let api = SocialAPI() else { return false }
        let previous = current.myReaction
        update(storyID) { $0.myReaction = emoji }
        do {
            try await api.reactStory(storyID, emoji: emoji)
            return true
        } catch {
            update(storyID) { $0.myReaction = previous }
            return false
        }
    }

    func delete(_ storyID: String) async -> Bool {
        guard let api = SocialAPI() else { return false }
        do {
            try await api.deleteStory(storyID)
            remove(storyID)
            return true
        } catch {
            return false
        }
    }

    /// Vyndá Story; autor bez Stories z řady zmizí.
    func remove(_ storyID: String) {
        authors = authors.compactMap { author in
            guard author.stories.contains(where: { $0.id == storyID }) else { return author }
            var copy = author
            copy.stories.removeAll { $0.id == storyID }
            guard !copy.stories.isEmpty else { return nil }
            copy.allSeen = copy.stories.allSatisfy(\.seen)
            return copy
        }
    }

    /// Autor s mými Stories.
    var myAuthor: SocialStoryTrayAuthor? {
        authors.first { $0.stories.contains(where: \.mine) }
    }

    /// Autoři bez prošlých Stories ve stejném pořadí (prošlá Story zmizí i bez sítě).
    func authors(now: Date) -> [SocialStoryTrayAuthor] {
        authors.compactMap { author in
            let stories = author.stories.filter { !$0.isExpired(now) }
            guard !stories.isEmpty else { return nil }
            var copy = author
            copy.stories = stories
            copy.allSeen = stories.allSatisfy(\.seen)
            return copy
        }
    }

    // MARK: - Pomocné

    private func story(_ id: String) -> SocialStory? {
        authors.lazy.flatMap(\.stories).first { $0.id == id }
    }

    private func update(_ storyID: String, _ change: (inout SocialStory) -> Void) {
        for a in authors.indices {
            guard let s = authors[a].stories.firstIndex(where: { $0.id == storyID }) else { continue }
            change(&authors[a].stories[s])
            authors[a].allSeen = authors[a].stories.allSatisfy(\.seen)
        }
    }
}
