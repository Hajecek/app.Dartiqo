import Foundation
import Observation
import Testing
@testable import Dartiqo

struct StoryPlaybackTests {
    private static let now = Date(timeIntervalSince1970: 1_800_000_000)
    private static let iso = ISO8601DateFormatter()

    private static func author(_ id: String) -> SocialAuthor {
        SocialAuthor(publicId: id, username: id, first: id, last: "", photo: nil)
    }

    private static func story(_ id: String, by who: String, seen: Bool = false) -> SocialStory {
        SocialStory(
            id: id, author: author(who), mine: false,
            createdAt: iso.string(from: now.addingTimeInterval(-3600)),
            expiresAt: iso.string(from: now.addingTimeInterval(3600)),
            audience: .everyone,
            background: SocialStoryBackground(kind: .gradient, gradient: "dusk", width: nil, height: nil,
                                              durationMs: nil, hasPoster: false, mediaUrl: nil, posterUrl: nil),
            layers: [], seen: seen, myReaction: nil, viewCount: nil)
    }

    private static func tray(_ who: String, _ stories: [SocialStory]) -> SocialStoryTrayAuthor {
        SocialStoryTrayAuthor(author: author(who), stories: stories,
                              allSeen: stories.allSatisfy(\.seen), latestAt: iso.string(from: now))
    }

    /// A se 2, B s 1 (vše viděné) a C se 3 Stories (první viděná).
    private static let authors = [
        tray("A", [story("a0", by: "A"), story("a1", by: "A")]),
        tray("B", [story("b0", by: "B", seen: true)]),
        tray("C", [story("c0", by: "C", seen: true), story("c1", by: "C"), story("c2", by: "C")]),
    ]
    private static let counts = [2, 1, 3]

    private static func at(_ author: Int, _ story: Int) -> StoryPlayback {
        var playback = StoryPlayback(authors: authors, start: "A")
        playback.authorIndex = author
        playback.storyIndex = story
        return playback
    }

    @Test func startsAtFirstUnseen() {
        let c = StoryPlayback(authors: Self.authors, start: "C")
        #expect(c.authorIDs == ["A", "B", "C"])
        #expect(c.authorIndex == 2)
        #expect(c.storyIndex == 1)
        let b = StoryPlayback(authors: Self.authors, start: "B")
        #expect(b.authorIndex == 1)
        #expect(b.storyIndex == 0)
    }

    /// Autor, který mezitím z řady zmizel: nehraje se nikdo jiný, přehrávač se hned zavře.
    @Test func unknownStartAuthorCloses() {
        var p = StoryPlayback(authors: Self.authors, start: "Z")
        #expect(p.authorIDs.isEmpty)
        #expect(p.advance(by: 0.1, duration: 5, storyCounts: Self.counts) == .close)
        var q = StoryPlayback(authors: Self.authors, start: "Z")
        #expect(q.next(storyCounts: Self.counts) == .close)
        #expect(StoryPlayback(authors: [], start: "A").authorIDs.isEmpty)
    }

    /// Tik mění jen čas: pozice (a tím tělo přehrávače) se nepřekreslí, dokud se nepřejde dál.
    @MainActor @Test func tickChangesOnlyElapsed() {
        let state = StoryPlayerState(StoryPlayback(authors: Self.authors, start: "A"))
        state.mutate { $0.mediaReady = true }
        final class Flag: @unchecked Sendable { var fired = false }
        let position = Flag(), time = Flag()
        withObservationTracking { _ = state.playback } onChange: { position.fired = true }
        withObservationTracking { _ = state.elapsed } onChange: { time.fired = true }
        let step = state.mutate { $0.advance(by: 1, duration: 5, storyCounts: Self.counts) }
        #expect(step == .story)
        #expect(state.elapsed == 1)
        #expect(state.playback.elapsed == 0)
        #expect(time.fired)
        #expect(!position.fired)
        // Konec Story: posun na další a čas od nuly.
        state.mutate { _ = $0.advance(by: 4, duration: 5, storyCounts: Self.counts) }
        #expect(position.fired)
        #expect(state.playback.storyIndex == 1)
        #expect(state.elapsed == 0)
    }

    @Test func nextCrossesAuthorsAndCloses() {
        var p = Self.at(0, 0)
        var visited: [String] = []
        while p.next(storyCounts: Self.counts) == .story {
            visited.append("\(p.authorIDs[p.authorIndex])\(p.storyIndex)")
        }
        #expect(visited == ["A1", "B0", "C0", "C1", "C2"])
    }

    @Test func previousGoesBack() {
        var p = Self.at(1, 0)
        p.previous(storyCounts: Self.counts)
        #expect(p.authorIndex == 0)
        #expect(p.storyIndex == 1)

        var first = Self.at(0, 0)
        first.mediaReady = true
        first.elapsed = 3
        first.previous(storyCounts: Self.counts)
        #expect(first.authorIndex == 0)
        #expect(first.storyIndex == 0)
        #expect(first.elapsed == 0)
    }

    @Test func previousAtFirstStoryRestarts() {
        var p = Self.at(0, 0)
        p.previous(storyCounts: Self.counts)
        #expect(p.restarts == 1)
    }

    @Test func nextFromShrunkenAuthorGoesToNextAuthor() {
        var p = Self.at(2, 2)
        #expect(p.next(storyCounts: [2, 1, 1]) == .close)
        var a = Self.at(0, 1)
        #expect(a.next(storyCounts: [1, 1, 3]) == .story)
        #expect(a.authorIndex == 1)
        #expect(a.storyIndex == 0)
    }

    @Test func advanceRunsTimer() {
        var p = Self.at(0, 0)
        p.mediaReady = true
        #expect(p.advance(by: 4.9, duration: 5, storyCounts: Self.counts) == .story)
        #expect(p.storyIndex == 0)
        #expect(p.advance(by: 0.2, duration: 5, storyCounts: Self.counts) == .story)
        #expect(p.authorIndex == 0)
        #expect(p.storyIndex == 1)
        #expect(p.elapsed == 0)
        #expect(p.mediaReady == false)
    }

    @Test func waitsForMedia() {
        var p = Self.at(0, 0)
        #expect(p.advance(by: 10, duration: 5, storyCounts: Self.counts, now: Self.now) == .story)
        #expect(p.storyIndex == 0)
        #expect(p.elapsed == 0)

        p.mediaFailedAt = Self.now.addingTimeInterval(-4)
        _ = p.advance(by: 1.0 / 30, duration: 5, storyCounts: Self.counts, now: Self.now)
        #expect(p.storyIndex == 0)

        p.mediaFailedAt = Self.now.addingTimeInterval(-5)
        #expect(p.advance(by: 1.0 / 30, duration: 5, storyCounts: Self.counts, now: Self.now) == .story)
        #expect(p.storyIndex == 1)
        #expect(p.mediaFailedAt == nil)
    }

    @Test func removedStoryMovesOn() {
        var a = Self.at(0, 1)
        #expect(a.storyRemoved(storyCounts: [1, 1, 3]) == .story)
        #expect(a.authorIndex == 1)
        #expect(a.storyIndex == 0)

        var keep = Self.at(2, 1)
        keep.elapsed = 2
        #expect(keep.storyRemoved(storyCounts: [2, 1, 2]) == .story)
        #expect(keep.authorIndex == 2)
        #expect(keep.storyIndex == 1)
        #expect(keep.elapsed == 0)

        var last = Self.at(2, 2)
        #expect(last.storyRemoved(storyCounts: [2, 1, 2]) == .close)
    }

    @Test func skipsVanishedAuthor() {
        var p = Self.at(0, 1)
        #expect(p.next(storyCounts: [2, 0, 3]) == .story)
        #expect(p.authorIndex == 2)
        #expect(p.storyIndex == 0)

        var back = Self.at(2, 0)
        back.previous(storyCounts: [2, 0, 3])
        #expect(back.authorIndex == 0)
        #expect(back.storyIndex == 1)
    }
}
