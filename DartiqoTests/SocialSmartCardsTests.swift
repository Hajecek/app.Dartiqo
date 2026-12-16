import Foundation
import Testing
@testable import Dartiqo

/// Smart Message Cards v chatu: dekódování odpovědí serveru, záložní text, optimistické stavy výzvy.
struct SocialSmartCardsTests {
    private static let author = #"{"publicId":"p1","username":"eva","first":"Eva","last":"Test","photo":null}"#
    private static let author2 = #"{"publicId":"p2","username":"filip","first":"Filip","last":"Test","photo":null}"#

    private static func battle(status: String, actions: String, result: String = "null", scheduled: String = "null") -> String {
        """
        {"battle":{"battleId":"b1","status":"\(status)","role":"opponent","challenger":\(author),"opponent":\(author2),
        "rules":{"startingScore":501,"outRule":"double","legsToWin":3,"setsToWin":1,"format":"firstTo"},
        "title":"501 · First to 3 legy","scheduledAt":\(scheduled),"expiresAt":"2026-12-17T10:00:00Z","matchId":null,
        "hostRole":null,"result":\(result),"actions":\(actions),"updatedAt":"2026-12-16T10:00:00.000Z"}}
        """
    }

    private static func message(kind: String, body: String, attachment: String, system: Bool = false) -> String {
        """
        {"id":"m1","cursor":10,"clientId":"c1","mine":false,"body":"\(body)","deleted":false,"createdAt":"2026-12-16T10:00:00Z",
        "kind":"\(kind)","caption":null,"attachment":\(attachment),"system":\(system)}
        """
    }

    private static func decode(_ json: String) throws -> SocialMessage {
        try JSONDecoder().decode(SocialMessage.self, from: Data(json.utf8))
    }

    @Test func battleCardDecodes() throws {
        let m = try Self.decode(Self.message(kind: "dart_challenge", body: "⚔️ Dart Battle", attachment: Self.battle(status: "pending", actions: #"["accept","decline"]"#)))
        #expect(m.kind == .dartChallenge)
        guard case .battle(let b)? = m.attachment else { Issue.record("chybí výzva"); return }
        #expect(b.status == .pending)
        #expect(b.actions == [.accept, .decline])
        #expect(b.me.publicId == "p2")
        #expect(b.them.publicId == "p1")
        #expect(b.rules.summary == "501 · Double out · First to 3 legy")
        #expect(m.displayText == nil)
    }

    @Test func unknownStatusAndActionAreSafe() throws {
        let m = try Self.decode(Self.message(kind: "dart_challenge", body: "x", attachment: Self.battle(status: "paused", actions: #"["teleport","cancel"]"#)))
        guard case .battle(let b)? = m.attachment else { Issue.record("chybí výzva"); return }
        #expect(b.status == .expired)
        #expect(b.actions == [.unknown, .cancel])
    }

    @Test func resultCardDecodesWinnerFromMyView() throws {
        let result = #"{"winner":"opponent","forfeit":false,"challenger":{"legs":1,"sets":null,"average":55.2,"first9Average":60,"scores180":0,"bestCheckout":40,"checkoutPercent":25,"bestLegDarts":null},"opponent":{"legs":3,"sets":null,"average":71.4,"first9Average":80.1,"scores180":2,"bestCheckout":121,"checkoutPercent":50,"bestLegDarts":15},"finishedAt":"2026-12-16T11:00:00Z"}"#
        let m = try Self.decode(Self.message(kind: "match_result", body: "🏁 Výsledek", attachment: Self.battle(status: "completed", actions: #"["rematch"]"#, result: result), system: true))
        #expect(m.system)
        guard case .battleResult(let b)? = m.attachment else { Issue.record("chybí výsledek"); return }
        #expect(b.iWon == true)
        #expect(b.result?.opponent?.scores180 == 2)
    }

    @Test func checkoutAndStatsDecode() throws {
        let co = #"{"checkout":{"score":121,"routes":[{"darts":[{"label":"T20","score":60,"segment":20,"multiplier":3},{"label":"T11","score":33,"segment":11,"multiplier":3},{"label":"D14","score":28,"segment":14,"multiplier":2}],"steps":["a","b","c"]}],"setup":null}}"#
        let c = try Self.decode(Self.message(kind: "checkout", body: "🎯 Checkout 121", attachment: co))
        guard case .checkout(let checkout)? = c.attachment else { Issue.record("chybí checkout"); return }
        #expect(checkout.routes.first?.darts.map(\.score).reduce(0, +) == 121)
        let st = #"{"statistics":{"player":\#(Self.author),"period":"30d","stats":{"matches":4,"wins":3,"losses":1,"winRate":75,"average":61.5,"first9Average":70,"scores180":2,"bestCheckout":100,"checkoutPercent":33.3,"bestLegDarts":18},"generatedAt":"2026-12-16T10:00:00Z"}}"#
        let s = try Self.decode(Self.message(kind: "player_statistics", body: "📊", attachment: st))
        guard case .statistics(let share)? = s.attachment else { Issue.record("chybí statistiky"); return }
        #expect(share.period == .month)
        #expect(share.stats.winRate == 75)
    }

    @Test func brokenCardFallsBackToServerText() throws {
        let m = try Self.decode(Self.message(kind: "dart_challenge", body: "⚔️ Dart Battle: 501", attachment: #"{"battle":{"nope":1}}"#))
        #expect(m.attachment == nil)
        #expect(m.displayText == "⚔️ Dart Battle: 501")
        let future = try Self.decode(Self.message(kind: "daily_duel", body: "🎯 Daily Duel", attachment: #"{"x":1}"#))
        #expect(future.displayText == "🎯 Daily Duel")
    }

    @Test func outgoingKindsMatchServer() {
        #expect(SocialOutgoingAttachment.battle(SocialBattleDraft(rules: SocialBattleRules())).kind == "dart_challenge")
        #expect(SocialOutgoingAttachment.checkout(121).kind == "checkout")
        #expect(SocialOutgoingAttachment.statistics(.week).kind == "player_statistics")
        #expect(SocialMessageKind(rawValue: "match_result") == .matchResult)
        #expect(SocialMessageKind.systemEvent.rawValue == "system_event")
    }

    @Test func optimisticBattleStates() throws {
        let m = try Self.decode(Self.message(kind: "dart_challenge", body: "x", attachment: Self.battle(status: "pending", actions: #"["accept","decline"]"#)))
        guard case .battle(let b)? = m.attachment else { Issue.record("chybí výzva"); return }
        #expect(SocialChatModel.optimistic(b, .accept)?.status == .accepted)
        #expect(SocialChatModel.optimistic(b, .accept)?.actions == [.start, .cancel])
        #expect(SocialChatModel.optimistic(b, .decline)?.actions == [])
        #expect(SocialChatModel.optimistic(b, .start) == nil)
        var scheduled = b
        scheduled.scheduledAt = "2026-12-20T18:00:00Z"
        #expect(SocialChatModel.optimistic(scheduled, .accept)?.status == .scheduled)
    }
}
