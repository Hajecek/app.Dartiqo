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
}
