import Foundation
import Observation

/// Stav jednoho feedu Dartiqo Social: všichni, kamarádi, nebo příspěvky jednoho hráče.
@MainActor
@Observable
final class SocialFeedModel {
    enum Source: Equatable {
        case everyone
        case friends
        case author(String)
    }

    var source: Source
    private(set) var posts: [SocialPost] = []
    private(set) var loading = false
    private(set) var loadingMore = false
    private(set) var loaded = false
    /// Hráč má soukromý profil a nejste kamarádi.
    private(set) var isPrivate = false
    var error: String?
    private var nextCursor: Int?
    private var generation = 0

    init(source: Source) {
        self.source = source
    }

    var canLoadMore: Bool { nextCursor != nil && !loadingMore }

    /// `force` načte znovu i když už je zdroj nastavený (přepínač ho mění hned kvůli animaci).
    func switchSource(_ source: Source, force: Bool = false) async {
        guard force || source != self.source else { return }
        self.source = source
        posts = []
        loaded = false
        await reload()
    }

    func reload() async {
        guard let api = SocialAPI() else {
            error = "Přihlas se k účtu Dartiqo, ať vidíš příspěvky ostatních."
            loaded = true
            return
        }
        generation += 1
        let mine = generation
        loading = true
        defer { if mine == generation { loading = false } }
        do {
            let page = try await fetch(api, before: nil)
            guard mine == generation else { return }
            posts = page.posts
            nextCursor = page.nextCursor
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

    /// Právě vytvořený příspěvek nahoru, bez čekání na nové načtení.
    func insert(_ post: SocialPost) {
        posts.removeAll { $0.id == post.id }
        posts.insert(post, at: 0)
    }

    func toggleLike(_ post: SocialPost) async {
        guard let api = SocialAPI(), let index = posts.firstIndex(where: { $0.id == post.id }) else { return }
        let liked = !posts[index].liked
        // Okamžitě v UI, server pak pošle přesný počet.
        posts[index].liked = liked
        posts[index].likes = max(0, posts[index].likes + (liked ? 1 : -1))
        if !liked { removeMyReaction(index) }
        do {
            let result = try await api.setLike(post.id, liked: liked)
            update(post.id) { $0.likes = result.likes; $0.liked = result.liked; $0.myReaction = result.reacted }
        } catch {
            update(post.id) { $0.liked = !liked; $0.likes = max(0, $0.likes + (liked ? -1 : 1)) }
            self.error = error.localizedDescription
        }
    }

    /// Lajk se selfie. Fotka se hned ukáže v řadě reakcí, server pak vrátí přesný stav.
    func react(_ post: SocialPost, photo: Data, me: SocialAuthor) async {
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
            update(post.id) { $0.likes = result.likes; $0.liked = result.liked; $0.myReaction = result.reacted }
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

    func report(_ post: SocialPost, reason: SocialReportReason) async -> Bool {
        guard let api = SocialAPI() else { return false }
        do {
            try await api.report(post.id, reason: reason)
            return true
        } catch {
            self.error = error.localizedDescription
            return false
        }
    }

    /// Počet komentářů po návratu z vlákna.
    func setCommentCount(_ postID: String, _ count: Int) {
        update(postID) { $0.comments = count }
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
        }
    }
}

/// Stažené fotky, náhledy a videa příspěvků. Obrázky v paměti, videa v Caches.
@MainActor
final class SocialMediaCache {
    static let shared = SocialMediaCache()

    private var images: [String: Data] = [:]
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
