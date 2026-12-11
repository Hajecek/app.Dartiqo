import Foundation
import Testing
@testable import Dartiqo

struct SocialThisOrThatCardTests {
    private static func poll(_ a: Int, _ b: Int) -> SocialPoll {
        SocialPoll(
            options: [SocialPoll.Option(id: 1, label: "Steel", votes: a), SocialPoll.Option(id: 2, label: "Soft", votes: b)],
            voters: a + b, myVotes: [], multiple: false, anonymous: false, changeable: true,
            closesAt: nil, closed: false, mode: .thisOrThat
        )
    }

    @Test func noVotesIsHalfAndNoWinner() {
        let poll = Self.poll(0, 0)
        #expect(poll.thisOrThatSplit == 0.5)
        #expect(poll.thisOrThatWinner == nil)
    }

    @Test func tieHasNoWinner() {
        let poll = Self.poll(4, 4)
        #expect(poll.thisOrThatSplit == 0.5)
        #expect(poll.thisOrThatWinner == nil)
    }

    @Test func splitFollowsShare() {
        let poll = Self.poll(3, 1)
        #expect(poll.thisOrThatSplit == 0.75)
        #expect(poll.thisOrThatWinner == 1)
        #expect(Self.poll(2, 3).thisOrThatSplit == 0.4)
    }

    @Test func splitKeepsMinimumQuarter() {
        #expect(Self.poll(9, 1).thisOrThatSplit == 0.75)
        #expect(Self.poll(0, 5).thisOrThatSplit == 0.25)
        #expect(Self.poll(0, 5).thisOrThatWinner == 2)
    }

    @Test func changedVoteMovesWinner() {
        var poll = Self.poll(2, 1)
        poll.myVotes = [1]
        poll.apply([2])
        // 2 : 1 s mým hlasem vlevo → 1 : 2 po změně.
        #expect(poll.thisOrThatWinner == 2)
        #expect(abs(poll.thisOrThatSplit - 1.0 / 3) < 0.0001)
        #expect(poll.voters == 3)
    }
}
