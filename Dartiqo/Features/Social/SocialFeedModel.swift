import Foundation
import Observation

/// Stav jednoho feedu Dartiqo Social: všichni, kamarádi, nebo příspěvky jednoho hráče.
@MainActor
@Observable
final class SocialFeedModel {
    enum Source: Hashable {
        case everyone
        case friends
        case author(String)
        /// Co hráč sdílel (záložka Reposty na profilu).
        case reposts(String)
        /// Moje uložené příspěvky.
        case bookmarks
        /// Příspěvky s hashtagem (bez `#`).
        case tag(String)
    }

    var source: Source
    private(set) var posts: [SocialPost] = []
    private(set) var loading = false
    private(set) var loadingMore = false
    private(set) var loaded = false
    /// Hráč má soukromý profil a nejste kamarádi.
    private(set) var isPrivate = false
    var error: String?
    /// Online obrazovka, kterou má Social otevřít přes celou obrazovku (z „Hledám soupeře“).
    var onlineStart: OnlineStart?
    /// Příspěvek, ze kterého se online obrazovka otevřela: po jejím zavření se obnoví.
    private(set) var onlinePostID: String?
    private var nextCursor: Int?
    private var generation = 0
    /// Naposledy načtené příspěvky každého zdroje: při přepnutí zpátky se ukážou hned.
    private var cache: [Source: (posts: [SocialPost], cursor: Int?)] = [:]
    /// Nové příspěvky z živé aktualizace, které se ukážou až po klepnutí na „Nové příspěvky“.
    private(set) var incoming: [SocialPost] = []
    /// Příspěvky, se kterými právě něco dělám (lajk, hlas…): živá aktualizace na ně nesahá.
    private var busy: [String: Int] = [:]
    /// Počítadlo změn u příspěvku; odpověď živé aktualizace z doby před změnou se zahodí.
    private var touched: [String: Int] = [:]

    init(source: Source) {
        self.source = source
    }

    var canLoadMore: Bool { nextCursor != nil && !loadingMore }

    /// `force` načte znovu i když už je zdroj nastavený (přepínač ho mění hned kvůli animaci).
    func switchSource(_ source: Source, force: Bool = false) async {
        guard force || source != self.source else { return }
        select(source)
        await reload()
    }

    /// Přepne zdroj hned (bez sítě): uložené příspěvky se ukážou ve stejném snímku
    /// jako animace přepnutí. Načtení nového stavu je na `reload()`.
    func select(_ source: Source) {
        self.source = source
        incoming = []
        if let hit = cache[source] {
            posts = hit.posts
            nextCursor = hit.cursor
            loaded = true
        } else {
            posts = []
            loaded = false
        }
    }

    func reload() async {
        guard let api = SocialAPI() else {
            error = "Přihlas se k účtu Dartiqo, ať vidíš příspěvky ostatních."
            loaded = true
            return
        }
        generation += 1
        let mine = generation
        let loadingSource = source
        loading = true
        defer { if mine == generation { loading = false } }
        do {
            let page = try await fetch(api, before: nil)
            guard mine == generation else { return }
            posts = page.posts
            incoming = []
            nextCursor = page.nextCursor
            cache[loadingSource] = (page.posts, page.nextCursor)
            isPrivate = page.private ?? false
            error = nil
        } catch {
            guard mine == generation else { return }
            self.error = error.localizedDescription
        }
        loaded = true
    }

    func loadMore() async {
        guard let api = SocialAPI(), let cursor = nextCursor, !loadingMore, !loading else { return }
        let mine = generation
        loadingMore = true
        defer { loadingMore = false }
        do {
            let page = try await fetch(api, before: cursor)
            guard mine == generation else { return }
            let known = Set(posts.map(\.id))
            posts += page.posts.filter { !known.contains($0.id) }
            nextCursor = page.nextCursor
        } catch {
            guard mine == generation else { return }
            self.error = error.localizedDescription
        }
    }

    /// Podrží jediný příspěvek mimo seznam: je otevřený vedle feedu, který ho může vyřadit
    /// (přepnutí na Přátele, obnova ze serveru). Akce v detailu pak běží nad ním.
    func hold(_ post: SocialPost) {
        posts = [post]
        loaded = true
    }

    /// Ověří podržený příspěvek na serveru. Smazaný nebo už neviditelný zmizí, výpadek sítě ho nechá.
    func verifyHeld() async {
        guard let id = posts.first?.id, let api = SocialAPI() else { return }
        do {
            let fresh = try await api.post(id)
            if busy[id] == nil { replace(fresh) }
        } catch let error as SocialHTTPError where error.status == 403 || error.status == 404 || error.status == 410 {
            posts.removeAll { $0.id == id }
        } catch {}
    }

    /// Právě vytvořený příspěvek nahoru, bez čekání na nové načtení.
    func insert(_ post: SocialPost) {
        posts.removeAll { $0.id == post.id }
        posts.insert(post, at: 0)
    }

    /// Klepnutí na srdíčko u lajknutého příspěvku lajk zruší.
    func toggleLike(_ post: SocialPost) async {
        if post.liked { await unlike(post) } else { await like(post, emoji: nil) }
    }

    /// Lajk s emoji z nabídky, nebo bez emoji (dvojklik na obsah: klasický lajk, dřívější emoji zůstane).
    func like(_ post: SocialPost, emoji: String?) async {
        begin(post.id)
        defer { end(post.id) }
        guard let api = SocialAPI(), let index = posts.firstIndex(where: { $0.id == post.id }) else { return }
        let backup = posts[index]
        if !posts[index].liked { posts[index].likes += 1 }
        posts[index].liked = true
        posts[index].myEmoji = emoji ?? posts[index].myEmoji ?? "❤️"
        do {
            let result = try await api.setLike(post.id, liked: true, emoji: emoji)
            update(post.id) {
                $0.likes = result.likes; $0.liked = result.liked; $0.myReaction = result.reacted
                $0.myEmoji = result.emoji; $0.emojis = result.emojis ?? $0.emojis
            }
        } catch {
            update(post.id) { $0 = backup }
            self.error = error.localizedDescription
        }
    }

    func unlike(_ post: SocialPost) async {
        begin(post.id)
        defer { end(post.id) }
        guard let api = SocialAPI(), let index = posts.firstIndex(where: { $0.id == post.id }) else { return }
        let backup = posts[index]
        posts[index].liked = false
        posts[index].likes = max(0, posts[index].likes - 1)
        posts[index].myEmoji = nil
        posts[index].myReaction = false
        removeMyReaction(index)
        do {
            let result = try await api.setLike(post.id, liked: false)
            update(post.id) { $0.likes = result.likes; $0.liked = result.liked; $0.myReaction = result.reacted; $0.emojis = result.emojis ?? $0.emojis }
        } catch {
            update(post.id) { $0 = backup }
            self.error = error.localizedDescription
        }
    }

    func toggleRepost(_ post: SocialPost) async {
        begin(post.id)
        defer { end(post.id) }
        guard let api = SocialAPI(), let index = posts.firstIndex(where: { $0.id == post.id }) else { return }
        let on = !(posts[index].reposted ?? false)
        let backup = posts[index]
        posts[index].reposted = on
        posts[index].reposts = max(0, (posts[index].reposts ?? 0) + (on ? 1 : -1))
        do {
            let result = try await api.setRepost(post.id, on: on)
            update(post.id) { $0.reposts = result.reposts; $0.reposted = result.reposted }
        } catch {
            update(post.id) { $0 = backup }
            self.error = error.localizedDescription
        }
    }

    /// Publikum a komentáře vlastního příspěvku: změna je vidět hned, server vrátí přesný stav.
    func setPrivacy(_ post: SocialPost, audience: SocialAudience, comments: SocialCommentPolicy) async {
        guard let api = SocialAPI(), let backup = posts.first(where: { $0.id == post.id }) else { return }
        update(post.id) { $0.audience = audience; $0.commentPolicy = comments }
        do {
            let fresh = try await api.setPrivacy(post.id, audience: audience, comments: comments)
            update(post.id) { $0 = fresh }
        } catch {
            update(post.id) { $0 = backup }
            self.error = error.localizedDescription
        }
    }

    /// Hlas v anketě: ukáže se hned, server pak vrátí přesné počty.
    func vote(_ post: SocialPost, options: [Int]) async {
        begin(post.id)
        defer { end(post.id) }
        guard let api = SocialAPI(), let index = posts.firstIndex(where: { $0.id == post.id }), posts[index].poll != nil else { return }
        let backup = posts[index]
        posts[index].poll?.apply(options)
        do {
            let poll = try await api.vote(post.id, options: options)
            update(post.id) { $0.poll = poll }
        } catch {
            update(post.id) { $0 = backup }
            self.error = error.localizedDescription
        }
    }

    /// Zapojení do výzvy: ukáže se hned, server pak vrátí přesný stav.
    @discardableResult
    func joinChallenge(_ post: SocialPost) async -> Bool {
        await changeChallenge(post, joining: true)
    }

    /// Odchod z výzvy před jejím koncem.
    func leaveChallenge(_ post: SocialPost) async {
        _ = await changeChallenge(post, joining: false)
    }

    private func changeChallenge(_ post: SocialPost, joining: Bool) async -> Bool {
        begin(post.id)
        defer { end(post.id) }
        guard let api = SocialAPI(), let index = posts.firstIndex(where: { $0.id == post.id }), posts[index].challenge != nil else { return false }
        let backup = posts[index]
        posts[index].challenge?.joined = joining
        posts[index].challenge?.participants = max(0, (backup.challenge?.participants ?? 0) + (joining ? 1 : -1))
        if joining {
            posts[index].challenge?.me = SocialChallenge.Standing(value: nil, rank: nil, completedAt: nil)
        } else {
            posts[index].challenge?.me = nil
        }
        do {
            let fresh = joining ? try await api.joinChallenge(post.id) : try await api.leaveChallenge(post.id)
            replace(fresh)
            return true
        } catch {
            update(post.id) { $0 = backup }
            self.error = error.localizedDescription
            return false
        }
    }

    // MARK: Hledám soupeře

    /// Nabídnu se jako soupeř: ukáže se hned, server pak vrátí přesný stav.
    func offerOpponent(_ post: SocialPost) async -> Bool {
        await changeOpponent(post, guardOpen: true, optimistic: {
            $0.myStatus = "offered"
            $0.offers += 1
        }, call: { try await $0.offerOpponent(post.id) })
    }

    /// Stáhnu svou nabídku.
    func withdrawOpponent(_ post: SocialPost) async -> Bool {
        await changeOpponent(post, guardOpen: true, optimistic: {
            $0.myStatus = "withdrawn"
            $0.offers = max(0, $0.offers - 1)
        }, call: { try await $0.withdrawOpponent(post.id) })
    }

    /// Autor uzavře nabídku.
    func closeOpponent(_ post: SocialPost) async -> Bool {
        await changeOpponent(post, guardOpen: false, optimistic: { $0.status = .closed }, call: { try await $0.closeOpponent(post.id) })
    }

    /// Autor přijme zájemce. Bez odhadu předem: server rozhodne, jestli se zájemce mezitím nestáhl.
    func acceptOpponent(_ post: SocialPost, applicant: SocialAuthor) async -> Bool {
        await changeOpponent(post, guardOpen: true, optimistic: { _ in }, call: { try await $0.acceptOpponent(post.id, publicId: applicant.publicId) })
    }

    private func changeOpponent(
        _ post: SocialPost, guardOpen: Bool, optimistic: (inout SocialOpponentSearch) -> Void,
        call: (SocialAPI) async throws -> SocialPost
    ) async -> Bool {
        begin(post.id)
        defer { end(post.id) }
        guard let api = SocialAPI(), let index = posts.firstIndex(where: { $0.id == post.id }), posts[index].opponent != nil else { return false }
        let backup = posts[index]
        if guardOpen, backup.opponent?.status != .open { return false }
        if var search = posts[index].opponent {
            optimistic(&search)
            posts[index].opponent = search
        }
        do {
            replace(try await call(api))
            return true
        } catch {
            update(post.id) { $0 = backup }
            self.error = error.localizedDescription
            return false
        }
    }

    /// Autor se vrátí do už založené hry, nebo (když ještě žádná není) založí soukromou online hru s pravidly nabídky,
    /// uloží kód k příspěvku a otevře místnost. Existující lobby se nikdy nezakládá znovu: server ho nedovolí
    /// a přepsaný kód by odřízl soupeře, který už je uvnitř. Nové lobby vzniká jen když to staré zaniklo.
    func startOpponentLobby(_ post: SocialPost) async -> Bool {
        begin(post.id)
        defer { end(post.id) }
        guard let api = SocialAPI(), let search = posts.first(where: { $0.id == post.id })?.opponent,
              search.status == .agreed, search.online, let online = DartiqoAccount.shared.api else { return false }
        let current: OnlineMatch?
        do {
            current = try await online.currentOnline()
        } catch {
            self.error = error.localizedDescription
            return false
        }
        if let current, current.isOpen {
            if let code = search.lobbyCode, current.code == code {
                open(online: .room(current.id), from: post.id)
                return true
            }
            error = "Už máš otevřené jiné lobby. Nejdřív ho opusť."
            return false
        }
        let session = OnlineSession()
        guard let roomID = await session.create(OnlineLobbySettings(config: search.config, isPublic: false)) else {
            error = session.notice ?? "Hru se nepodařilo založit."
            return false
        }
        do {
            guard let code = session.match?.code ?? session.current?.code else { throw OpponentLobbyError.noCode }
            replace(try await api.setOpponentLobby(post.id, code: code))
            open(online: .room(roomID), from: post.id)
            return true
        } catch {
            _ = await session.abandon()
            self.error = error.localizedDescription
            return false
        }
    }

    private func open(online start: OnlineStart, from postID: String) {
        onlinePostID = postID
        onlineStart = start
    }

    /// Po zavření online obrazovky: čerstvý stav příspěvku, ze kterého se otevřela (kód lobby, stav domluvy).
    func refreshAfterOnline() async {
        guard let id = onlinePostID else { return }
        onlinePostID = nil
        guard let api = SocialAPI() else { return }
        begin(id)
        defer { end(id) }
        if let fresh = try? await api.post(id) { replace(fresh) }
    }

    /// Soupeř se připojí do lobby autora kódem a otevře místnost.
    func joinOpponentLobby(_ post: SocialPost, code: String) async -> Bool {
        begin(post.id)
        defer { end(post.id) }
        let session = OnlineSession()
        guard let roomID = await session.join(code: code) else {
            error = session.notice ?? "Do hry se nepodařilo připojit."
            return false
        }
        open(online: .room(roomID), from: post.id)
        return true
    }

    private enum OpponentLobbyError: LocalizedError {
        case noCode
        var errorDescription: String? { "Server nevrátil kód hry." }
    }

    func toggleBookmark(_ post: SocialPost) async {
        begin(post.id)
        defer { end(post.id) }
        guard let api = SocialAPI(), let index = posts.firstIndex(where: { $0.id == post.id }) else { return }
        let on = !(posts[index].bookmarked ?? false)
        posts[index].bookmarked = on
        do {
            _ = try await api.setBookmark(post.id, on: on)
            // V Uložených zrušená záložka příspěvek schová.
            if !on, source == .bookmarks { posts.removeAll { $0.id == post.id } }
        } catch {
            update(post.id) { $0.bookmarked = !on }
            self.error = error.localizedDescription
        }
    }

    /// Lajk se selfie. Fotka se hned ukáže v řadě reakcí, server pak vrátí přesný stav.
    func react(_ post: SocialPost, photo: Data, me: SocialAuthor) async {
        begin(post.id)
        defer { end(post.id) }
        guard let api = SocialAPI(), let index = posts.firstIndex(where: { $0.id == post.id }) else { return }
        let backup = posts[index]
        if !posts[index].liked { posts[index].likes += 1 }
        posts[index].liked = true
        posts[index].myReaction = true
        let key = "local-\(UUID().uuidString)"
        SocialMediaCache.shared.store(photo, postID: post.id, reactionKey: key)
        removeMyReaction(index)
        posts[index].reactions = [SocialReaction(author: me, photoKey: key)] + (posts[index].reactions ?? [])
        do {
            let result = try await api.react(post.id, photo: photo)
            update(post.id) { $0.likes = result.likes; $0.liked = result.liked; $0.myReaction = result.reacted; $0.myEmoji = result.emoji; $0.emojis = result.emojis ?? $0.emojis }
        } catch {
            update(post.id) { $0 = backup }
            self.error = error.localizedDescription
        }
    }

    /// Uložený účet nemusí mít publicId, proto se porovnává i uživatelské jméno.
    private func removeMyReaction(_ index: Int) {
        guard let user = DartiqoAccount.shared.user else { return }
        posts[index].reactions?.removeAll { reaction in
            if let id = user.publicId, !id.isEmpty, reaction.author.publicId == id { return true }
            return reaction.author.username == user.username
        }
    }

    func delete(_ post: SocialPost) async {
        guard let api = SocialAPI() else { return }
        let backup = posts
        posts.removeAll { $0.id == post.id }
        do {
            try await api.delete(post.id)
        } catch {
            posts = backup
            self.error = error.localizedDescription
        }
    }

    /// Skryje cizí příspěvek jen pro mě. „Vrátit“ v potvrzení ho dá zpátky na stejné místo.
    func hide(_ post: SocialPost) async {
        guard let index = posts.firstIndex(where: { $0.id == post.id }) else { return }
        posts.remove(at: index)
        let hidden = await SafetyCenter.shared.hide(type: "post", id: post.id) { [weak self] in
            guard let self, !self.posts.contains(where: { $0.id == post.id }) else { return }
            self.posts.insert(post, at: min(index, self.posts.count))
        }
        if !hidden, !posts.contains(where: { $0.id == post.id }) {
            posts.insert(post, at: min(index, posts.count))
        }
    }

    /// Po zablokování zmizí z feedu všechny příspěvky hráče (i z mezipaměti zdrojů a čekajících nových).
    func removeAuthor(_ publicId: String) {
        posts.removeAll { $0.author.publicId == publicId }
        incoming.removeAll { $0.author.publicId == publicId }
        for (key, value) in cache {
            cache[key] = (value.posts.filter { $0.author.publicId != publicId }, value.cursor)
        }
    }

    // MARK: Živá aktualizace

    private func begin(_ id: String) {
        busy[id, default: 0] += 1
        touched[id, default: 0] += 1
    }

    private func end(_ id: String) {
        busy[id, default: 1] -= 1
        if busy[id] == 0 { busy[id] = nil }
        touched[id, default: 0] += 1
    }

    /// Jedno kolo živé aktualizace: čerstvé počty načtených příspěvků,
    /// zmizelé příspěvky pryč a nové nahoru do zásobníku (nebo rovnou, když je feed prázdný).
    func liveTick() async {
        guard loaded, !loading, let api = SocialAPI() else { return }
        if case .tag = source { return }
        let mine = generation
        let ids = Array(posts.prefix(SocialAPI.liveMax).map(\.id))
        let after = (posts + incoming).map(\.cursor).max()
        let stamps = touched
        guard let page = try? await api.live(source: source, after: after, ids: ids), mine == generation else { return }

        let fresh = Dictionary(page.posts.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        let requested = Set(ids)
        var next: [SocialPost] = []
        for post in posts {
            // Rozdělaná nebo mezitím změněná akce má přednost před starší odpovědí serveru.
            if busy[post.id] != nil || touched[post.id] != stamps[post.id] {
                next.append(post)
            } else if let updated = fresh[post.id] {
                next.append(updated)
            } else if !requested.contains(post.id) {
                next.append(post)
            }
            // Vyžádaný a nevrácený příspěvek už divák vidět nemá: zmizí.
        }
        if next != posts { posts = next }

        let known = Set(posts.map(\.id)).union(incoming.map(\.id))
        let newcomers = page.fresh.filter { !known.contains($0.id) }
        guard !newcomers.isEmpty else { return }
        if posts.isEmpty {
            posts = newcomers
        } else {
            incoming = (newcomers + incoming).sorted { $0.cursor > $1.cursor }
        }
    }

    /// Klepnutí na „Nové příspěvky“: zásobník nahoru do feedu.
    func showIncoming() {
        let known = Set(posts.map(\.id))
        posts = incoming.filter { !known.contains($0.id) } + posts
        incoming = []
    }

    /// Počet komentářů po návratu z vlákna.
    func setCommentCount(_ postID: String, _ count: Int) {
        update(postID) { $0.comments = count }
    }

    /// Upravený příspěvek ze serveru místo starého (když ho feed má).
    func replace(_ post: SocialPost) {
        update(post.id) { $0 = post }
    }

    func update(_ postID: String, _ change: (inout SocialPost) -> Void) {
        guard let index = posts.firstIndex(where: { $0.id == postID }) else { return }
        change(&posts[index])
    }

    private func fetch(_ api: SocialAPI, before: Int?) async throws -> SocialAPI.FeedPage {
        switch source {
        case .everyone: try await api.feed(friendsOnly: false, before: before)
        case .friends: try await api.feed(friendsOnly: true, before: before)
        case .author(let publicId): try await api.posts(of: publicId, before: before)
        case .reposts(let publicId): try await api.posts(of: publicId, before: before, reposts: true)
        case .bookmarks: try await api.bookmarks(before: before)
        case .tag(let tag): try await api.tagFeed(tag, before: before)
        }
    }
}

/// Obrázky v paměti s limitem: NSCache je při nedostatku paměti nebo nad limitem sám uvolní.
/// Cena položky je odhad dekódované velikosti (šířka × výška × 4 B), ne velikost JPEGu.
final class SocialImageMemory {
    /// Zhruba 150 MB dekódovaných obrázků.
    static let costLimit = 150 * 1024 * 1024

    private let cache = NSCache<NSString, NSData>()

    init(costLimit: Int = SocialImageMemory.costLimit) {
        cache.totalCostLimit = costLimit
        cache.countLimit = 400
    }

    static func cost(of data: Data) -> Int {
        guard let size = SocialAPI.imageSize(data) else { return data.count }
        return max(data.count, size.width * size.height * 4)
    }

    subscript(key: String) -> Data? {
        get { cache.object(forKey: key as NSString) as Data? }
        set {
            if let newValue {
                cache.setObject(newValue as NSData, forKey: key as NSString, cost: Self.cost(of: newValue))
            } else {
                cache.removeObject(forKey: key as NSString)
            }
        }
    }
}

/// Stažené fotky, náhledy a videa příspěvků. Obrázky v paměti (s limitem), videa v Caches.
@MainActor
final class SocialMediaCache {
    static let shared = SocialMediaCache()

    private let images = SocialImageMemory()
    private var running: [String: Task<Data?, Never>] = [:]

    func cachedImage(_ postID: String, _ file: String) -> Data? { images["\(postID)/\(file)"] }

    /// Selfie reakce. Klíč nese photoKey, takže nová fotka se stáhne znovu.
    func reaction(_ postID: String, _ reaction: SocialReaction) async -> Data? {
        let key = "\(postID)/reaction/\(reaction.photoKey)"
        if let data = images[key] { return data }
        if reaction.photoKey.hasPrefix("local-") { return nil }
        if let task = running[key] { return await task.value }
        let publicId = reaction.author.publicId
        let task = Task { try? await SocialAPI()?.media(postID, "reactions/\(publicId)/photo") }
        running[key] = task
        let data = await task.value
        running[key] = nil
        if let data { images[key] = data }
        return data
    }

    func cachedReaction(_ postID: String, _ reaction: SocialReaction) -> Data? {
        images["\(postID)/reaction/\(reaction.photoKey)"]
    }

    /// Právě vyfocená reakce, ať se ukáže hned bez stahování.
    func store(_ data: Data, postID: String, reactionKey: String) {
        images["\(postID)/reaction/\(reactionKey)"] = data
    }

    func image(_ postID: String, _ file: String) async -> Data? {
        let key = "\(postID)/\(file)"
        if let data = images[key] { return data }
        if let task = running[key] { return await task.value }
        let task = Task { try? await SocialAPI()?.media(postID, file) }
        running[key] = task
        let data = await task.value
        running[key] = nil
        if let data { images[key] = data }
        return data
    }

    // MARK: Média standardního příspěvku (podle cesty ze serveru)

    func cachedImage(path: String) -> Data? { images[path] }

    /// Právě odeslaná fotka ze zprávy pod adresou ze serveru (nestahuje se znovu).
    func store(_ data: Data, path: String) { images[path] = data }

    /// Fotka nebo náhled položky karuselu. Klíč je cesta, ta je pro každé médium jiná.
    func image(path: String) async -> Data? {
        if let data = images[path] { return data }
        if let task = running[path] { return await task.value }
        let task = Task { try? await SocialAPI()?.media(path: path) }
        running[path] = task
        let data = await task.value
        running[path] = nil
        if let data { images[path] = data }
        return data
    }

    // MARK: Média zpráv (v paměti i na disku, ať se po spuštění nestahují znovu)

    private static let messageFolder: URL = {
        let folder = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("SocialMessageMedia", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder
    }()

    /// Soubor na disku pro adresu média zprávy (adresa nese uuid zprávy, takže se nemění).
    static func messageFile(_ path: String, ext: String) -> URL {
        let name = path.unicodeScalars.map { CharacterSet.alphanumerics.contains($0) ? String($0) : "_" }.joined()
        return messageFolder.appendingPathComponent("\(name).\(ext)")
    }

    /// Fotka nebo náhled zprávy, pokud už je v paměti nebo na disku.
    func cachedMessageImage(path: String) -> Data? {
        if let data = images[path] { return data }
        guard let data = try? Data(contentsOf: Self.messageFile(path, ext: "img")) else { return nil }
        images[path] = data
        return data
    }

    /// Fotka nebo náhled zprávy: paměť, disk, nebo stažení. `nil`, když se stáhnout nepodařilo.
    func messageImage(path: String) async -> Data? {
        if let data = cachedMessageImage(path: path) { return data }
        let key = "message:" + path
        if let task = running[key] { return await task.value }
        let task = Task { try? await SocialAPI()?.media(path: path, timeout: 20) }
        running[key] = task
        let data = await task.value
        running[key] = nil
        if let data { storeMessage(data, path: path) }
        return data
    }

    /// Právě odeslaná fotka nebo náhled pod adresou ze serveru (nestahuje se znovu ani po spuštění).
    func storeMessage(_ data: Data, path: String) {
        images[path] = data
        try? data.write(to: Self.messageFile(path, ext: "img"), options: .atomic)
    }

    /// Právě odeslané video: přesune se z dočasné složky k sobě, ať se přehraje hned z disku
    /// a v dočasné složce po něm nezůstane kopie (po odeslání ho bublina už nepotřebuje).
    func storeMessageVideo(from url: URL, path: String) {
        let file = Self.messageFile(path, ext: "mp4")
        try? FileManager.default.removeItem(at: file)
        if (try? FileManager.default.moveItem(at: url, to: file)) == nil {
            try? FileManager.default.copyItem(at: url, to: file)
            try? FileManager.default.removeItem(at: url)
        }
    }

    /// Právě odeslaná hlasová zpráva: zkopíruje se k sobě (originál zůstane, kdyby se zrovna přehrával).
    func storeMessageAudio(from url: URL, path: String) {
        let file = Self.messageFile(path, ext: "m4a")
        guard !FileManager.default.fileExists(atPath: file.path) else { return }
        try? FileManager.default.copyItem(at: url, to: file)
    }

    /// Hlasová zpráva jako soubor: z disku, nebo stažená (je malá, stáhne se celá). `nil` při chybě.
    func messageAudio(path: String) async -> URL? {
        let file = Self.messageFile(path, ext: "m4a")
        if FileManager.default.fileExists(atPath: file.path) { return file }
        guard let data = try? await SocialAPI()?.media(path: path, timeout: 60) else { return nil }
        try? data.write(to: file, options: .atomic)
        return file
    }

    /// Video zprávy, pokud je na disku.
    func cachedMessageVideo(path: String) -> URL? {
        let file = Self.messageFile(path, ext: "mp4")
        return FileManager.default.fileExists(atPath: file.path) ? file : nil
    }

    /// Video Momentu z karuselu jako soubor (stejný přehrávač jako u příspěvku s Momentem).
    func video(path: String) async throws -> URL {
        let folder = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0].appendingPathComponent("SocialVideos", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let name = path.unicodeScalars.map { CharacterSet.alphanumerics.contains($0) ? String($0) : "_" }.joined()
        let file = folder.appendingPathComponent("\(name).mp4")
        if FileManager.default.fileExists(atPath: file.path) { return file }
        guard let api = SocialAPI() else { throw APIError.unauthorized("Přihlas se k účtu Dartiqo.") }
        let data = try await api.media(path: path, timeout: 120)
        try data.write(to: file, options: .atomic)
        return file
    }

    /// Video Momentu jako soubor, ať ho přehrávač může přehrávat dokola.
    func video(_ postID: String) async throws -> URL {
        let folder = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0].appendingPathComponent("SocialVideos", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let file = folder.appendingPathComponent("\(postID).mp4")
        if FileManager.default.fileExists(atPath: file.path) { return file }
        guard let api = SocialAPI() else { throw APIError.unauthorized("Přihlas se k účtu Dartiqo.") }
        let data = try await api.media(postID, "video")
        try data.write(to: file, options: .atomic)
        return file
    }
}
