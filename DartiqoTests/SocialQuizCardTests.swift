import Foundation
import Testing
@testable import Dartiqo

@MainActor struct SocialQuizCardTests {
    /// Kvíz se třemi odpověďmi (id 1, 2, 3), jak ho server pošle hráči, který ještě nehlasoval.
    private static func quiz(votes: [Int] = [0, 0, 0], voters: Int = 0, myVotes: [Int] = [], correct: Int? = nil, hidden: Bool = true) -> SocialPoll {
        SocialPoll(
            options: votes.enumerated().map { SocialPoll.Option(id: $0.offset + 1, label: "Odpověď \($0.offset + 1)", votes: $0.element) },
            voters: voters, myVotes: myVotes, multiple: false, anonymous: false, changeable: false,
            closesAt: nil, closed: false, mode: .quiz, correctOptionId: correct, resultsHidden: hidden
        )
    }

    @Test func quizPendingShowsNoVerdict() {
        var poll = Self.quiz(voters: 3)
        poll.apply([2])
        // Optimistický hlas: server ještě neřekl, jestli je odpověď správná.
        #expect(poll.resultsHidden)
        #expect(poll.quizPending)
        #expect(poll.quizState(isMine: false, pending: poll.quizPending) == .pending)
        #expect(poll.quizState(isMine: false, pending: true) == .pending)
    }

    @Test func quizRevealedWrong() {
        let poll = Self.quiz(votes: [1, 3, 0], voters: 4, myVotes: [1], correct: 2, hidden: false)
        #expect(!poll.quizPending)
        #expect(poll.quizState(isMine: false, pending: poll.quizPending) == .revealed(correct: 2, mine: 1))
    }

    @Test func quizAuthorView() {
        let poll = Self.quiz(votes: [1, 2, 0], voters: 3, correct: 2, hidden: false)
        #expect(poll.quizState(isMine: true, pending: false) == .authorView(correct: 2))
    }

    @Test func quizAnsweringWithoutVote() {
        let poll = Self.quiz(voters: 5)
        #expect(poll.quizState(isMine: false, pending: poll.quizPending) == .answering)
        #expect(poll.communityCorrectShare == nil)
    }

    @Test func closedQuizNonVoterSeesAnswer() {
        var poll = Self.quiz(votes: [1, 3, 0], voters: 4, correct: 2, hidden: false)
        poll.closed = true
        #expect(poll.quizState(isMine: false, pending: poll.quizPending) == .revealed(correct: 2, mine: nil))
    }

    @Test func authorWithoutCorrectAnswers() {
        let poll = Self.quiz(voters: 2)
        #expect(poll.quizState(isMine: true, pending: poll.quizPending) == .answering)
    }

    @Test func communityShare() {
        let poll = Self.quiz(votes: [1, 3, 0], voters: 4, myVotes: [2], correct: 2, hidden: false)
        #expect(poll.communityCorrectShare == 0.75)
    }
}
