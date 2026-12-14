import Foundation
import Observation
import UIKit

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

/// Nahraje koncept Story (`id` zůstává stejné při opakování) a hlásí průběh 0…1.
typealias StoryUploader = @MainActor (UUID, SocialStoryDraft, @escaping @Sendable (Double) -> Void) async throws -> SocialStory

/// Stav nahrávání vlastní Story.
enum StoryUpload: Equatable { case sending(Double), failed(String) }

/// Kdy nahrávání Story zkusit samo znovu (stejné UUID, server opakování pozná).
enum StoryUploadRetry {
    /// Pauzy před automatickými pokusy; po posledním se ukáže chyba.
    static let delays: [Duration] = [.seconds(1), .seconds(3), .seconds(8)]

    /// Výpadek sítě, vypršení času nebo přechodná chyba serveru. Odmítnutí (4xx) ne.
    static func isTransient(_ error: Error) -> Bool {
        switch error {
        case let error as SocialHTTPError: error.isTransient
        case APIError.network: true
        case is URLError: true
        default: false
        }
    }
}

/// Napojení modelu na účet a server; testy dosadí vlastní.
struct SocialStoriesBackend {
    /// Klíč přihlášeného účtu (jiný klíč = jiný účet), nil bez přihlášení.
    var account: @MainActor () -> String?
    /// Moje `publicId` pro řazení řady.
    var me: @MainActor () -> String?
    /// Řada ze serveru; nil = nepřihlášen.
    var fetch: @MainActor () async throws -> [SocialStoryTrayAuthor]?
    /// Odeslání zobrazení; nil = nepřihlášen.
    var viewer: @MainActor () -> ((String) async throws -> Void)?
    /// Nahrání nové Story; bez přihlášení vyhodí `APIError.unauthorized`.
    var uploader: StoryUploader = SocialStoriesBackend.liveUploader
    /// Pauzy před automatickým opakováním po přechodné chybě.
    var retryDelays: [Duration] = StoryUploadRetry.delays

    static let liveUploader: StoryUploader = { id, draft, progress in
        guard let api = SocialAPI() else { throw APIError.unauthorized("Přihlas se k účtu Dartiqo.") }
        // Nahrávání doběhne i po odchodu z appky (iOS dá pár desítek sekund navíc).
        let background = UIApplication.shared.beginBackgroundTask(withName: "story-upload")
        defer { if background != .invalid { UIApplication.shared.endBackgroundTask(background) } }
        // Odeslané bajty jsou 0…90 %, zbytek je zpracování na serveru a odpověď.
        return try await api.createStory(id: id, draft: draft) { progress($0 * 0.9) }
    }

    static var live: SocialStoriesBackend {
        SocialStoriesBackend(
            account: { DartiqoAccount.shared.user.map { String($0.id) } },
            me: { DartiqoAccount.shared.user?.publicId },
            fetch: {
                guard let api = SocialAPI() else { return nil }
                return try await api.stories()
            },
            viewer: {
                guard let api = SocialAPI() else { return nil }
                return { try await api.viewStory($0) }
            }
        )
    }
}

/// Stav řady Stories nad feedem: autoři z `GET /stories` a jejich lokální úpravy
/// (viděno, reakce, smazání, nově nahraná Story).
@MainActor
@Observable
final class SocialStoriesModel {
    private(set) var authors: [SocialStoryTrayAuthor] = []
    private(set) var loaded = false
    /// Story, u kterých už šlo na server „zobrazeno“ (nebo právě jde).
    private var viewSent: Set<String> = []
    /// Moje Stories vložené lokálně (`insertMine`), které server v řadě ještě nevrátil.
    /// Načtení je drží, dokud je server nevrátí, nebo nevyprší.
    private var pendingMine: Set<String> = []
    /// Stav nahrávání vlastní Story; nil = nic neběží.
    private(set) var upload: StoryUpload?
    /// Kolikátý automatický pokus po přechodné chybě právě běží (0 = první pokus).
    private(set) var uploadRetry = 0
    /// Koncept a UUID rozeslané Story; drží se i po chybě kvůli opakování.
    private var pendingUpload: (id: UUID, draft: SocialStoryDraft)?
    /// Číslo pokusu o nahrání (roste při startu, opakování i `reset`): zapisuje jen nejnovější.
    private var uploadAttempt = 0
    /// Číslo posledního načtení: zapisuje jen nejnovější.
    private var generation = 0
    @ObservationIgnored private let backend: SocialStoriesBackend

    init(backend: SocialStoriesBackend = .live) {
        self.backend = backend
    }

    /// Pro testy a náhledy: hotová řada.
    init(authors: [SocialStoryTrayAuthor], backend: SocialStoriesBackend = .live) {
        self.backend = backend
        self.authors = authors
        loaded = true
    }

    /// Pro testy: hotová řada a vlastní nahrávání.
    convenience init(authors: [SocialStoryTrayAuthor], uploader: @escaping StoryUploader) {
        var backend = SocialStoriesBackend.live
        backend.uploader = uploader
        self.init(authors: authors, backend: backend)
    }

    /// Jiný účet nebo odhlášení: pryč řada, ledger zobrazení i lokálně vložené Stories.
    /// Běžící načtení už nic nezapíše.
    func reset() {
        generation += 1
        authors = []
        viewSent = []
        pendingMine = []
        loaded = false
        // Běžící nahrávání starého účtu už nic nezapíše; koncept se zahodí i s dočasným videem.
        // Záměrně se neruší: požadavek nese token starého účtu, takže Story (pokud doběhne)
        // patří starému účtu, kde ji autor po návratu uvidí. Do stavu nového účtu se nic nedostane,
        // protože výsledek i průběh hlídá `uploadAttempt`.
        uploadAttempt += 1
        if let draft = pendingUpload?.draft { Self.discardFiles(of: draft) }
        pendingUpload = nil
        upload = nil
        uploadRetry = 0
    }

    /// Chyba řadu nemění (zůstane naposledy načtený stav) a nic nehází.
    /// Zapíše jen nejnovější načtení a jen pro účet, pro který se načítalo.
    func reload() async {
        generation += 1
        let current = generation
        let account = backend.account()
        do {
            guard let fetched = try await backend.fetch() else {
                guard current == generation else { return }
                authors = []
                pendingMine = []
                loaded = true
                return
            }
            guard current == generation, account == backend.account() else { return }
            apply(fetched, now: .now)
        } catch {
            // Řada se skryje nebo zůstane, jak byla; feed tím nesmí být dotčen.
            guard current == generation else { return }
        }
        loaded = true
    }

    /// Sloučí odpověď s lokálním stavem: viděné zůstanou viděné, moje lokálně vložené
    /// Stories, které odpověď ještě nemá, zůstanou.
    private func apply(_ fetched: [SocialStoryTrayAuthor], now: Date) {
        var merged = fetched
        let returned = Set(fetched.lazy.flatMap(\.stories).map(\.id))
        pendingMine.subtract(returned)
        let kept = pendingMine.compactMap { id in story(id) }.filter { !$0.isExpired(now) }
        pendingMine = Set(kept.map(\.id))
        for a in merged.indices {
            for s in merged[a].stories.indices where viewSent.contains(merged[a].stories[s].id) {
                merged[a].stories[s].seen = true
            }
        }
        for story in kept.sorted(by: { $0.created < $1.created }) {
            Self.append(story, to: &merged)
        }
        authors = SocialStoryTray.arrange(merged, me: backend.me(), now: now)
    }

    /// Moje právě nahraná Story: na konec mých Stories (autor vznikne, když chybí), já první.
    /// Do odpovědi serveru, která ji obsahuje, ji načtení nezahodí.
    /// Server vrací moje Stories jako viděné; nová je lokálně neviděná, aby se kroužek rozsvítil.
    func insertMine(_ story: SocialStory) {
        var story = story
        story.seen = false
        pendingMine.insert(story.id)
        var all = authors
        Self.append(story, to: &all)
        guard let index = all.firstIndex(where: { $0.stories.contains { $0.id == story.id } }) else { return }
        let mine = all.remove(at: index)
        authors = [mine] + all
    }

    /// Vytvoří UUID a spustí nahrávání. Při běžícím nebo čekajícím (neúspěšném) nahrávání nic.
    func share(_ draft: SocialStoryDraft) {
        guard upload == nil, pendingUpload == nil else { return }
        pendingUpload = (UUID(), draft)
        startUpload()
    }

    /// Jen po chybě: znovu se stejným UUID a konceptem.
    func retryUpload() {
        guard case .failed = upload, pendingUpload != nil else { return }
        startUpload()
    }

    /// Zahodí neúspěšný koncept (i dočasné video na disku).
    func dismissFailedUpload() {
        guard case .failed = upload else { return }
        if let draft = pendingUpload?.draft { Self.discardFiles(of: draft) }
        pendingUpload = nil
        upload = nil
        uploadRetry = 0
    }

    /// Nahraje koncept; po přechodné chybě (síť, 5xx) to sám zkusí znovu se stejným UUID.
    /// Průběh jen roste, ani nový automatický pokus kroužek nevrátí na začátek.
    private func startUpload() {
        guard let (id, draft) = pendingUpload else { return }
        uploadAttempt += 1
        let attempt = uploadAttempt
        upload = .sending(0)
        uploadRetry = 0
        let uploader = backend.uploader
        let delays = backend.retryDelays
        Task {
            var retry = 0
            while true {
                do {
                    let story = try await uploader(id, draft) { [weak self] value in
                        Task { @MainActor in
                            guard let self, attempt == self.uploadAttempt, case .sending(let shown) = self.upload else { return }
                            self.upload = .sending(max(shown, value))
                        }
                    }
                    // Po `reset` nebo novém pokusu výsledek patří jinému stavu.
                    guard attempt == uploadAttempt else { return }
                    insertMine(story)
                    // Safety Shield: Story čekající na kontrolu ukáže proužek a pak výsledek.
                    if story.moderation != nil { SafetyCenter.shared.track(SafetyContentRef(.story, story.id), story.moderation) }
                    Self.discardFiles(of: draft)
                    pendingUpload = nil
                    upload = nil
                    uploadRetry = 0
                    return
                } catch {
                    guard attempt == uploadAttempt else { return }
                    if retry < delays.count, StoryUploadRetry.isTransient(error) {
                        try? await Task.sleep(for: delays[retry])
                        guard attempt == uploadAttempt else { return }
                        retry += 1
                        uploadRetry = retry
                        continue
                    }
                    uploadRetry = 0
                    upload = .failed(error.localizedDescription)
                    // Omezení účtu, moc rychle nebo neschválená Story: vysvětlení v listu.
                    SafetyCenter.shared.handle(error)
                    return
                }
            }
        }
    }

    private static func discardFiles(of draft: SocialStoryDraft) {
        if case .video(let url, _, _) = draft.background { try? FileManager.default.removeItem(at: url) }
    }

    private static func append(_ story: SocialStory, to authors: inout [SocialStoryTrayAuthor]) {
        let index = authors.firstIndex { $0.stories.contains(where: \.mine) }
            ?? authors.firstIndex { $0.id == story.author.publicId }
        if let index {
            guard !authors[index].stories.contains(where: { $0.id == story.id }) else { return }
            authors[index].stories.append(story)
            authors[index].allSeen = authors[index].stories.allSatisfy(\.seen)
            if story.created > SocialDate.parse(authors[index].latestAt) {
                authors[index].latestAt = story.createdAt
            }
        } else {
            authors.append(SocialStoryTrayAuthor(author: story.author, stories: [story],
                                                 allSeen: story.seen, latestAt: story.createdAt))
        }
    }

    /// Lokálně označí Story jako viděnou a pošle ji na server; po úspěchu už podruhé ne,
    /// po chybě se pošle při dalším zobrazení.
    func markSeen(_ storyID: String) {
        guard story(storyID) != nil else { return }
        update(storyID) { $0.seen = true }
        guard !viewSent.contains(storyID), let send = backend.viewer() else { return }
        viewSent.insert(storyID)
        let current = generation
        Task {
            do {
                try await send(storyID)
            } catch {
                // Po přepnutí účtu (reset) se cizí ledger neopravuje.
                guard current == generation else { return }
                viewSent.remove(storyID)
            }
        }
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
        pendingMine.remove(storyID)
        authors = authors.compactMap { author in
            guard author.stories.contains(where: { $0.id == storyID }) else { return author }
            var copy = author
            copy.stories.removeAll { $0.id == storyID }
            guard !copy.stories.isEmpty else { return nil }
            copy.allSeen = copy.stories.allSatisfy(\.seen)
            return copy
        }
    }

    /// Zablokovaný hráč zmizí z řady i se všemi Stories.
    func removeAuthor(_ publicId: String) {
        authors.removeAll { $0.author.publicId == publicId }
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
