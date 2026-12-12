import Foundation
import Testing
@testable import Dartiqo

struct StoryLayerActionTests {
    private static let author = "author1"

    private static func layer(_ content: SocialStoryLayer.Content) -> SocialStoryLayer {
        SocialStoryLayer(id: "l1", x: 0.5, y: 0.5, scale: 1, rotation: 0, z: 1, variant: .light, content: content)
    }

    private static func action(_ content: SocialStoryLayer.Content) -> StoryLayerAction {
        StoryLayerAction.of(layer(content), authorPublicId: author)
    }

    private static let match = SocialMatchCard(
        id: "m1", title: "Páteční liga", mode: "501", playedAt: nil, scoreLabel: "3:1",
        players: [
            SocialMatchCard.Player(name: "Petr", score: 3, average: 78.4, winner: true),
            SocialMatchCard.Player(name: "Jana", score: 1, average: 65.2, winner: false),
        ],
        highestCheckout: 121, oneEighties: 2)

    private static func achievement(_ source: SocialAchievement.Source) -> SocialAchievement {
        SocialAchievement(source: source, key: "k", title: "Titul", detail: nil, value: "121", date: nil, careerId: nil)
    }

    @Test func mentionOpensUser() {
        #expect(Self.action(.mention(username: "petr", publicId: "u1")) == .open(.user("u1")))
    }

    @Test func hashtagOpensTag() {
        #expect(Self.action(.hashtag("darts")) == .open(.tag("darts")))
    }

    @Test func playWithMeOpensAuthor() {
        #expect(Self.action(.playWithMe) == .open(.user(Self.author)))
    }

    @Test func matchShowsCard() {
        #expect(Self.action(.match(Self.match)) == .showMatch(Self.match))
    }

    @Test func achievementShowsCard() {
        let career = Self.achievement(.career)
        #expect(Self.action(.achievement(career)) == .showAchievement(career))
    }

    @Test func recordShowsCard() {
        let record = Self.achievement(.record)
        #expect(Self.action(.record(record)) == .showAchievement(record))
    }

    @Test func othersDoNothing() {
        let text = SocialStoryText(text: "Ahoj", font: .classic, color: "#FFFFFF", background: .none,
                                   align: .center, size: 90, width: 800)
        #expect(Self.action(.text(text)) == StoryLayerAction.none)
        #expect(Self.action(.location(SocialLocation(name: "Praha", lat: nil, lng: nil))) == StoryLayerAction.none)
        #expect(Self.action(.time(Date(timeIntervalSince1970: 0))) == StoryLayerAction.none)
        #expect(Self.action(.emoji("🎯")) == StoryLayerAction.none)
        #expect(Self.action(.unsupported("poll")) == StoryLayerAction.none)
    }

    @MainActor @Test func matchStickerStatsSkipMissingValues() {
        #expect(Self.match.stickerStats == [
            StoryMatchStat(label: "Průměr", value: "78,4"),
            StoryMatchStat(label: "Zavření", value: "121"),
            StoryMatchStat(label: "180", value: "2×"),
        ])
        var bare = Self.match
        bare.players = bare.players.map { var p = $0; p.average = nil; return p }
        bare.highestCheckout = nil
        bare.oneEighties = 0
        #expect(bare.stickerStats.isEmpty)
    }
}
