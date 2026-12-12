import Foundation
import Testing
@testable import Dartiqo

struct SocialChallengeCardTests {
    private static let start = Date(timeIntervalSince1970: 1_800_000_000)

    private static func challenge(
        _ discipline: SocialChallenge.Discipline = .average,
        format: SocialChallenge.Format = .leaderboard,
        goal: Double? = nil,
        value: Double? = nil,
        endedFlag: Bool = false
    ) -> SocialChallenge {
        SocialChallenge(
            discipline: discipline, format: format, goal: goal, description: nil,
            startsAt: SocialDate.iso(start), endsAt: SocialDate.iso(start.addingTimeInterval(86_400)),
            ended: endedFlag, participants: 3, completed: 0, joined: value != nil,
            me: value.map { SocialChallenge.Standing(value: $0, rank: 1, completedAt: nil) }, top: []
        )
    }

    @Test func phaseFromDates() {
        let challenge = Self.challenge()
        #expect(challenge.phase(now: Self.start.addingTimeInterval(-60)) == .upcoming)
        #expect(challenge.phase(now: Self.start) == .running)
        #expect(challenge.phase(now: Self.start.addingTimeInterval(86_399)) == .running)
        #expect(challenge.phase(now: Self.start.addingTimeInterval(86_400)) == .ended)
        // Server může skončení potvrdit dřív, než doběhne hodinový odpočet v appce.
        #expect(Self.challenge(endedFlag: true).phase(now: Self.start.addingTimeInterval(10)) == .ended)
    }

    @Test func formattedValues() {
        #expect(Self.challenge(.average).formatted(61.4) == "61,4")
        #expect(Self.challenge(.average).formatted(60) == "60,0")
        #expect(Self.challenge(.oneEighties).formatted(5) == "5")
        #expect(Self.challenge(.legDarts).formatted(12) == "12 šipek")
        #expect(Self.challenge(.wins).formatted(nil) == "–")
    }

    @Test func goalProgress() {
        // Součet: poměr k cíli, nejvýš 1.
        #expect(Self.challenge(.oneEighties, format: .goal, goal: 10, value: 4).progress == 0.4)
        #expect(Self.challenge(.wins, format: .goal, goal: 10, value: 25).progress == 1)
        #expect(Self.challenge(.wins, format: .goal, goal: 10).progress == 0)
        // legDarts: cíl je „nejvýš tolik šipek“, takže splněno = 1, jinak 0.
        #expect(Self.challenge(.legDarts, format: .goal, goal: 18, value: 15).progress == 1)
        #expect(Self.challenge(.legDarts, format: .goal, goal: 18, value: 18).progress == 1)
        #expect(Self.challenge(.legDarts, format: .goal, goal: 18, value: 21).progress == 0)
        #expect(Self.challenge(.legDarts, format: .goal, goal: 18).progress == 0)
        // Žebříček ukazatel nemá.
        #expect(Self.challenge(.average, format: .leaderboard, value: 50).progress == nil)
    }

    @Test func medalFollowsRankSafely() {
        #expect(SocialChallengeCopy.medal(1) == "🥇")
        #expect(SocialChallengeCopy.medal(3) == "🥉")
        #expect(SocialChallengeCopy.medal(4) == nil)
        #expect(SocialChallengeCopy.medal(0) == nil)
        #expect(SocialChallengeCopy.medal(-1) == nil)
        #expect(SocialChallengeCopy.medal(nil) == nil)
    }
}
