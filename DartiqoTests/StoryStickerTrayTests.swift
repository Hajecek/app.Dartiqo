import Foundation
import Testing
@testable import Dartiqo

@MainActor
struct StoryStickerTrayTests {
    @Test func emojiAreSingleGraphemes() {
        let emoji = StoryStickerTray.storyEmoji
        #expect(emoji.count == 24)
        for item in emoji { #expect(item.count == 1, "\(item)") }
        #expect(Set(emoji).count == emoji.count)
    }

    @Test func kindFlags() {
        let dartiqo = StoryStickerKind.allCases.filter(\.isDartiqo)
        #expect(Set(dartiqo) == [.match, .achievement, .playWithMe])
        #expect(StoryStickerKind.allCases.count == 8)
        for kind in StoryStickerKind.allCases {
            #expect(!kind.title.isEmpty)
            #expect(!kind.icon.isEmpty)
        }
    }

    @Test func finishedMatchesFilter() {
        func match(finished: Bool, winner: Int?, legs: Int) -> Match {
            var match = Match(config: GameConfig(), players: [Player(name: "A"), Player(name: "B")])
            match.finished = finished
            match.winner = winner
            match.states[0].legs = legs
            return match
        }
        let played = match(finished: true, winner: 0, legs: 1)
        let unfinished = match(finished: false, winner: nil, legs: 1)
        let empty = match(finished: true, winner: 0, legs: 0)
        let result = SocialMatchForm.finishedMatches([unfinished, played, empty])
        #expect(result.map(\.id) == [played.id])

        let many = (0..<35).map { _ in match(finished: true, winner: 1, legs: 2) }
        let capped = SocialMatchForm.finishedMatches(many)
        #expect(capped.count == 30)
        #expect(capped.map(\.id) == many.prefix(30).map(\.id))
    }
}
