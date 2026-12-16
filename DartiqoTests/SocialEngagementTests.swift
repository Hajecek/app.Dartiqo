import Foundation
import Testing
@testable import Dartiqo

/// Daily Duel, Dart Streak, reakce a efekty zpráv: dekódování odpovědí serveru a lokální logika.
struct SocialEngagementTests {
    private static let author = #"{"publicId":"p1","username":"eva","first":"Eva","last":"Test","photo":null}"#
    private static let author2 = #"{"publicId":"p2","username":"filip","first":"Filip","last":"Test","photo":null}"#

    private static func duel(status: String = "open", actions: String = #"["play","decline"]"#, them: String? = nil, winner: String = "null") -> String {
        let themLine = them ?? #"{"player":\#(author2),"progress":"finished","hidden":true,"value":null,"display":null,"darts":null}"#
        return """
        {"duel":{"duelId":"d1","status":"\(status)","role":"opponent",
        "challenge":{"key":"t20","title":"T20 z 30","description":"Co nejvíc T20.","unit":"T20","maxDarts":30},
        "me":{"player":\(author),"progress":"none","hidden":false,"value":null,"display":null,"darts":null},
        "them":\(themLine),"expiresAt":"2026-12-17T10:00:00Z","winner":\(winner),"walkover":false,
        "actions":\(actions),"updatedAt":"2026-12-16T10:00:00.000Z"}}
        """
    }

    private static func message(kind: String, body: String, attachment: String, extra: String = "") -> String {
        """
        {"id":"m1","cursor":10,"clientId":"c1","mine":false,"body":"\(body)","deleted":false,"createdAt":"2026-12-16T10:00:00Z",
        "kind":"\(kind)","caption":null,"attachment":\(attachment),"system":false\(extra)}
        """
    }

    private static func decode(_ json: String) throws -> SocialMessage {
        try JSONDecoder().decode(SocialMessage.self, from: Data(json.utf8))
    }

    @Test func duelCardDecodesWithHiddenOpponent() throws {
        let m = try Self.decode(Self.message(kind: "daily_duel", body: "🎯 Daily Duel: T20 z 30", attachment: Self.duel()))
        #expect(m.kind == .dailyDuel)
        guard case .duel(let d)? = m.attachment else { Issue.record("chybí duel"); return }
        #expect(d.challenge.maxDarts == 30)
        #expect(d.actions == [.play, .decline])
        #expect(d.them.hidden)
        #expect(d.them.value == nil)
        #expect(d.me.progress == .none)
    }

    @Test func duelResultAndUnknownValuesAreSafe() throws {
        let m = try Self.decode(Self.message(kind: "duel_result", body: "🏆", attachment: Self.duel(status: "paused", actions: #"["fly","rematch"]"#, winner: #""me""#)))
        guard case .duelResult(let d)? = m.attachment else { Issue.record("chybí výsledek"); return }
        #expect(d.status == .expired)
        #expect(d.actions == [.unknown, .rematch])
        #expect(d.winner == "me")
    }

    @Test func brokenDuelFallsBackToText() throws {
        let m = try Self.decode(Self.message(kind: "daily_duel", body: "🎯 Daily Duel: T20 z 30", attachment: #"{"duel":{"oops":1}}"#))
        #expect(m.attachment == nil)
        #expect(m.displayText == "🎯 Daily Duel: T20 z 30")
    }

    @Test func reactionsAndEffectDecode() throws {
        let extra = #","reactions":[{"key":"180","count":2,"mine":true},{"key":"❤️","count":1,"mine":false}],"effect":{"key":"nine_darter","verified":true}"#
        let m = try Self.decode(Self.message(kind: "text", body: "Hoď!", attachment: "null", extra: extra))
        #expect(m.reactions.count == 2)
        #expect(m.reactions[0].isDart)
        #expect(m.reactions[0].title == "180")
        #expect(!m.reactions[1].isDart)
        #expect(m.effect == SocialMessageEffect(key: .nineDarter, verified: true))
    }

    @Test func olderServerAndUnknownEffectAreSafe() throws {
        let m = try Self.decode(Self.message(kind: "text", body: "x", attachment: "null", extra: #","effect":{"key":"fireworks","verified":false}"#))
        #expect(m.reactions.isEmpty)
        #expect(m.effect == nil)
    }

    @Test func optimisticReactionReplacesMine() {
        let start = [SocialMessageReaction(key: "180", count: 2, mine: true), SocialMessageReaction(key: "❤️", count: 1, mine: false)]
        let switched = SocialChatModel.reacted(start, key: "❤️")
        #expect(switched == [SocialMessageReaction(key: "❤️", count: 2, mine: true), SocialMessageReaction(key: "180", count: 1, mine: false)])
        let removed = SocialChatModel.reacted([SocialMessageReaction(key: "bullseye", count: 1, mine: true)], key: nil)
        #expect(removed.isEmpty)
    }

    @Test func shareIdIsStableUUID() {
        let a = SocialChatModel.shareId("3f2c9a1e-7b4d-4c8e-9a1b-2c3d4e5f6a7b")
        #expect(a == SocialChatModel.shareId("3f2c9a1e-7b4d-4c8e-9a1b-2c3d4e5f6a7b"))
        #expect(UUID(uuidString: a) != nil)
        #expect(a != "3f2c9a1e-7b4d-4c8e-9a1b-2c3d4e5f6a7b")
        #expect(Array(a)[14] == "4")
    }

    @Test func dartsMapToServerShape() {
        #expect(SocialDuelDart(Dart(20, 3)) == SocialDuelDart(s: 20, m: 3))
        #expect(SocialDuelDart(.miss).s == 0)
        #expect(SocialDuelDart(.miss).m == 1)
        #expect(SocialDuelDart(Dart(25, 2)).label == "Bull")
        #expect(SocialDuelDart(Dart(16, 2)).label == "D16")
        #expect(SocialOutgoingAttachment.duel(challenge: nil).kind == "daily_duel")
    }

    @Test func conversationStreakDecodesAndOlderServerIsNil() throws {
        let base = #""id":"c1","other":\#(Self.author),"state":"active","box":"inbox","outgoingRequest":false,"last":null,"unread":false,"muted":false,"otherLastReadCursor":null,"updatedAt":"2026-12-16T10:00:00Z","lastActiveAt":null"#
        let withStreak = try JSONDecoder().decode(SocialConversation.self, from: Data(("{" + base + #","streak":{"current":5,"longest":9,"lastDay":"2026-12-16","today":true,"atRisk":false,"next":7},"streakNotifications":false}"#).utf8))
        #expect(withStreak.streak?.current == 5)
        #expect(withStreak.streak?.next == 7)
        #expect(withStreak.streakNotifications == false)
        let old = try JSONDecoder().decode(SocialConversation.self, from: Data(("{" + base + "}").utf8))
        #expect(old.streak == nil)
    }

    @Test func duelFeedPostDecodes() throws {
        let json = #"{"duelId":"d1","challenge":{"key":"x501","title":"Nejrychlejší 501","description":"","unit":"šipek","maxDarts":60},"author":{"player":\#(Self.author),"display":"18 šipek","value":18},"opponent":{"player":\#(Self.author2),"display":null,"value":null},"winner":"author","walkover":true,"date":"2026-12-16"}"#
        let post = try JSONDecoder().decode(SocialDuelPost.self, from: Data(json.utf8))
        #expect(post.winner == "author")
        #expect(post.opponent.display == nil)
        #expect(SocialPostKind(rawValue: "duel") == .duel)
        #expect(SocialPostKind.supported.contains(.duel))
    }
}
