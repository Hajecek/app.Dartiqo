import Foundation
import Testing
@testable import Dartiqo

@MainActor struct SocialStoriesModelTests {
    private static let now = Date(timeIntervalSince1970: 1_800_000_000)
    private static let iso = ISO8601DateFormatter()

    private static func at(_ hours: Double) -> String {
        iso.string(from: now.addingTimeInterval(hours * 3600))
    }

    private static func author(_ id: String) -> SocialAuthor {
        SocialAuthor(publicId: id, username: id, first: id, last: "", photo: nil)
    }

    private static func story(id: String, by who: String, seen: Bool = false, mine: Bool = false, expiresInHours: Double = 10) -> SocialStory {
        SocialStory(
            id: id, author: author(who), mine: mine, createdAt: at(-1), expiresAt: at(expiresInHours),
            audience: .everyone,
            background: SocialStoryBackground(kind: .gradient, gradient: "dusk", width: nil, height: nil,
                                              durationMs: nil, hasPoster: false, mediaUrl: nil, posterUrl: nil),
            layers: [], seen: seen, myReaction: nil, viewCount: nil)
    }

    private static func tray(_ who: String, latest: Double, stories: [SocialStory], allSeen: Bool? = nil) -> SocialStoryTrayAuthor {
        SocialStoryTrayAuthor(author: author(who), stories: stories,
                              allSeen: allSeen ?? stories.allSatisfy(\.seen), latestAt: at(latest))
    }

    @Test func arrangeOrdersMeUnseenSeen() {
        let b = Self.tray("B", latest: 10, stories: [Self.story(id: "b1", by: "B", seen: true)])
        let c = Self.tray("C", latest: 9, stories: [Self.story(id: "c1", by: "C")])
        let d = Self.tray("D", latest: 11, stories: [Self.story(id: "d1", by: "D")])
        let a = Self.tray("A", latest: 8, stories: [Self.story(id: "a1", by: "A", seen: true, mine: true)])
        let result = SocialStoryTray.arrange([b, c, d, a], me: "A", now: Self.now)
        #expect(result.map(\.id) == ["A", "D", "C", "B"])
    }

    /// Uložený účet bez `publicId` (starší přihlášení): moje Stories poznám podle `mine`.
    @Test func arrangePutsMineFirstWithoutPublicId() {
        let b = Self.tray("B", latest: 10, stories: [Self.story(id: "b1", by: "B")])
        let a = Self.tray("A", latest: 12, stories: [Self.story(id: "a1", by: "A", seen: true, mine: true)])
        let c = Self.tray("C", latest: 9, stories: [Self.story(id: "c1", by: "C", seen: true)])
        let result = SocialStoryTray.arrange([b, c, a], me: nil, now: Self.now)
        #expect(result.map(\.id) == ["A", "B", "C"])
    }

    @Test func arrangeDropsExpired() {
        let first = Self.tray("B", latest: 5, stories: [
            Self.story(id: "b1", by: "B", seen: true, expiresInHours: -1),
            Self.story(id: "b2", by: "B", seen: false),
        ], allSeen: false)
        let second = Self.tray("C", latest: 4, stories: [Self.story(id: "c1", by: "C", expiresInHours: -2)])
        let result = SocialStoryTray.arrange([first, second], me: nil, now: Self.now)
        #expect(result.map(\.id) == ["B"])
        #expect(result[0].stories.map(\.id) == ["b2"])
        #expect(result[0].allSeen == false)

        // allSeen se přepočítá ze zbylé Story (zbyla jen viděná).
        let third = Self.tray("D", latest: 3, stories: [
            Self.story(id: "d1", by: "D", seen: false, expiresInHours: -1),
            Self.story(id: "d2", by: "D", seen: true),
        ], allSeen: false)
        #expect(SocialStoryTray.arrange([third], me: nil, now: Self.now)[0].allSeen == true)
    }

    @Test func markSeenKeepsOrder() {
        let b = Self.tray("B", latest: 10, stories: [Self.story(id: "b1", by: "B")])
        let c = Self.tray("C", latest: 9, stories: [Self.story(id: "c1", by: "C")])
        let model = SocialStoriesModel(authors: [b, c])
        let before = model.authors.map(\.id)
        model.markSeen("b1")
        #expect(model.authors[0].stories[0].seen)
        #expect(model.authors[0].allSeen)
        #expect(model.authors.map(\.id) == before)
    }

    @Test func removeLastStoryDropsAuthor() {
        let b = Self.tray("B", latest: 10, stories: [Self.story(id: "b1", by: "B")])
        let c = Self.tray("C", latest: 9, stories: [Self.story(id: "c1", by: "C"), Self.story(id: "c2", by: "C")])
        let model = SocialStoriesModel(authors: [b, c])
        model.remove("b1")
        #expect(model.authors.map(\.id) == ["C"])
        model.remove("c1")
        #expect(model.authors.map(\.id) == ["C"])
        #expect(model.authors[0].stories.map(\.id) == ["c2"])
    }

    // MARK: - Načítání (pořadí odpovědí, účet, sloučení)

    /// Načtení, která čekají, dokud je test nepustí (v libovolném pořadí).
    @MainActor final class Server {
        var account: String? = "A"
        private(set) var waiting: [CheckedContinuation<[SocialStoryTrayAuthor], Error>] = []
        var viewed: [String] = []
        var failViews = false

        func backend() -> SocialStoriesBackend {
            SocialStoriesBackend(
                account: { [unowned self] in account },
                me: { [unowned self] in account },
                fetch: { [unowned self] in
                    guard account != nil else { return nil }
                    return try await withCheckedThrowingContinuation { continuation in
                        waiting.append(continuation)
                        let ready = watchers.filter { $0.count <= waiting.count }
                        watchers.removeAll { $0.count <= waiting.count }
                        ready.forEach { $0.continuation.resume() }
                    }
                },
                viewer: { [unowned self] in
                    guard account != nil else { return nil }
                    return { [unowned self] id in
                        viewed.append(id)
                        if failViews { throw URLError(.notConnectedToInternet) }
                    }
                }
            )
        }

        private var watchers: [(count: Int, continuation: CheckedContinuation<Void, Never>)] = []

        /// Počká, než na odpověď čeká `count` načtení.
        func pending(_ count: Int) async {
            guard waiting.count < count else { return }
            await withCheckedContinuation { watchers.append((count, $0)) }
        }

        func answer(_ index: Int, _ authors: [SocialStoryTrayAuthor]) {
            waiting[index].resume(returning: authors)
        }

        func fail(_ index: Int) {
            waiting[index].resume(throwing: URLError(.timedOut))
        }
    }

    private static func load(_ model: SocialStoriesModel, _ server: Server, _ authors: [SocialStoryTrayAuthor]) async {
        let index = server.waiting.count
        let task = Task { await model.reload() }
        await server.pending(index + 1)
        server.answer(index, authors)
        await task.value
    }

    @Test func staleReloadIsDiscarded() async {
        let server = Server()
        let model = SocialStoriesModel(backend: server.backend())
        let old = Task { await model.reload() }
        await server.pending(1)
        let new = Task { await model.reload() }
        await server.pending(2)
        // Novější načtení doběhne první, starší až po něm.
        server.answer(1, [Self.tray("C", latest: 9, stories: [Self.story(id: "c1", by: "C")])])
        await new.value
        server.answer(0, [Self.tray("B", latest: 10, stories: [Self.story(id: "b1", by: "B")])])
        await old.value
        #expect(model.authors.map(\.id) == ["C"])
        #expect(model.loaded)
    }

    @Test func replyForOtherAccountIsDiscarded() async {
        let server = Server()
        let model = SocialStoriesModel(backend: server.backend())
        let task = Task { await model.reload() }
        await server.pending(1)
        server.account = "B"
        model.reset()
        server.answer(0, [Self.tray("A", latest: 10, stories: [Self.story(id: "a1", by: "A", mine: true)])])
        await task.value
        #expect(model.authors.isEmpty)
    }

    @Test func resetClearsTrayAndLedger() async {
        let server = Server()
        let model = SocialStoriesModel(backend: server.backend())
        await Self.load(model, server, [Self.tray("B", latest: 10, stories: [Self.story(id: "b1", by: "B")])])
        model.markSeen("b1")
        await Self.settle()
        #expect(server.viewed == ["b1"])
        model.reset()
        #expect(model.authors.isEmpty)
        #expect(!model.loaded)
        // Po přepnutí účtu se zobrazení pošle znovu (ledger je prázdný).
        await Self.load(model, server, [Self.tray("B", latest: 10, stories: [Self.story(id: "b1", by: "B")])])
        model.markSeen("b1")
        await Self.settle()
        #expect(server.viewed == ["b1", "b1"])
    }

    @Test func seenSurvivesReload() async {
        let server = Server()
        let model = SocialStoriesModel(backend: server.backend())
        await Self.load(model, server, [Self.tray("B", latest: 10, stories: [Self.story(id: "b1", by: "B"), Self.story(id: "b2", by: "B")])])
        model.markSeen("b1")
        // Server zobrazení ještě nezapočítal: odpověď nese seen = false.
        await Self.load(model, server, [Self.tray("B", latest: 10, stories: [Self.story(id: "b1", by: "B"), Self.story(id: "b2", by: "B")])])
        #expect(model.authors[0].stories.map(\.seen) == [true, false])
        #expect(!model.authors[0].allSeen)
    }

    @Test func insertedMineSurvivesReloadWithoutIt() async {
        let server = Server()
        let model = SocialStoriesModel(backend: server.backend())
        await Self.load(model, server, [Self.tray("B", latest: 10, stories: [Self.story(id: "b1", by: "B")])])
        model.insertMine(Self.story(id: "a1", by: "A", seen: true, mine: true))
        #expect(model.authors.map(\.id) == ["A", "B"])
        // Odpověď vznikla dřív, než server novou Story uložil.
        await Self.load(model, server, [Self.tray("B", latest: 10, stories: [Self.story(id: "b1", by: "B")])])
        #expect(model.authors.map(\.id) == ["A", "B"])
        #expect(model.myAuthor?.stories.map(\.id) == ["a1"])
        // Jakmile ji server vrátí, platí jeho verze a dál se nedrží.
        var fromServer = Self.story(id: "a1", by: "A", seen: true, mine: true)
        fromServer.viewCount = 3
        await Self.load(model, server, [Self.tray("A", latest: 11, stories: [fromServer]), Self.tray("B", latest: 10, stories: [Self.story(id: "b1", by: "B")])])
        #expect(model.myAuthor?.stories.first?.viewCount == 3)
        model.remove("a1")
        await Self.load(model, server, [Self.tray("B", latest: 10, stories: [Self.story(id: "b1", by: "B")])])
        #expect(model.authors.map(\.id) == ["B"])
    }

    @Test func markSeenLedger() async {
        let server = Server()
        let model = SocialStoriesModel(backend: server.backend())
        await Self.load(model, server, [Self.tray("B", latest: 10, stories: [Self.story(id: "b1", by: "B")])])
        // Neznámé id nic neposílá.
        model.markSeen("nope")
        await Self.settle()
        #expect(server.viewed.isEmpty)
        // Chyba sítě: id z ledgeru zmizí a další zobrazení se pošle znovu.
        server.failViews = true
        model.markSeen("b1")
        await Self.settle()
        server.failViews = false
        model.markSeen("b1")
        await Self.settle()
        model.markSeen("b1")
        await Self.settle()
        #expect(server.viewed == ["b1", "b1"])
        // Bez přihlášení se nic neposílá ani nezapisuje.
        let loggedOut = Server()
        let other = SocialStoriesModel(backend: loggedOut.backend())
        await Self.load(other, loggedOut, [Self.tray("B", latest: 10, stories: [Self.story(id: "b1", by: "B")])])
        loggedOut.account = nil
        other.markSeen("b1")
        loggedOut.account = "A"
        other.markSeen("b1")
        await Self.settle()
        #expect(loggedOut.viewed == ["b1"])
    }

    /// Vlastní kroužek v řadě podle nahrávání: průběh (omezený na 0…1), chyba, nebo chování z fáze 2.
    @Test func ownRingFollowsUpload() {
        #expect(SocialStoryRow.OwnRing(upload: .sending(0.4), hasStories: true) == .sending(0.4))
        #expect(SocialStoryRow.OwnRing(upload: .sending(1.7), hasStories: false) == .sending(1))
        #expect(SocialStoryRow.OwnRing(upload: .sending(-0.2), hasStories: false) == .sending(0))
        #expect(SocialStoryRow.OwnRing(upload: .failed("Chyba"), hasStories: true) == .failed("Chyba"))
        #expect(SocialStoryRow.OwnRing(upload: nil, hasStories: true) == .stories)
        #expect(SocialStoryRow.OwnRing(upload: nil, hasStories: false) == .empty)
    }

    /// Nechá doběhnout úlohy spuštěné na hlavním vlákně.
    private static func settle() async {
        for _ in 0..<20 { await Task.yield() }
    }
}
