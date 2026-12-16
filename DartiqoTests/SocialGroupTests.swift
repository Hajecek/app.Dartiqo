import Foundation
import Testing
@testable import Dartiqo

/// Skupiny a Watch Together: JSON vzaté ze skutečné odpovědi dev serveru (fáze 3).
struct SocialGroupTests {
    private static let conversation = #"""
{"id": "f4b10d98-79ac-4ad4-ab36-55367f57ec9d", "type": "group", "other": {"publicId": "p-member", "username": "testik", "first": "test", "last": "test", "photo": "/uploads/avatars/x.jpg"}, "group": {"title": "Úterní šipky", "members": [{"player": {"publicId": "p-owner", "username": "eva", "first": "Eva", "last": "Nová", "photo": "/uploads/avatars/x.jpg"}, "role": "owner", "me": true}, {"player": {"publicId": "p-member", "username": "testik", "first": "test", "last": "test", "photo": "/uploads/avatars/x.jpg"}, "role": "member", "me": false}], "memberCount": 2, "role": "owner", "maxMembers": 32}, "state": "active", "box": "inbox", "outgoingRequest": false, "last": {"id": "df6e32fb-ca2a-4a34-b3ba-fd89366bfe1f", "cursor": 114, "clientId": "league-started:4bc27c7f-8930-40df-bb23-a7e164e34d96", "mine": false, "body": "ℹ️ Liga „Úterní liga“ začala: 2 hráčů, 1 kolo. První kolo do 23. 12..", "deleted": false, "kind": "system_event", "caption": null, "attachment": {"event": {"type": "league_started", "text": "Liga „Úterní liga“ začala: 2 hráčů, 1 kolo. První kolo do 23. 12..", "icon": "trophy.fill"}}, "system": true, "reactions": [], "effect": null, "createdAt": "2026-12-16T16:41:02Z", "edited": false, "replyTo": null, "hiddenForMe": false, "updatedAt": null, "author": null}, "unread": true, "muted": false, "streak": null, "streakNotifications": true, "otherLastReadCursor": 111, "updatedAt": "2026-12-16T16:41:02Z", "lastActiveAt": null, "activeNow": false}
"""#
    private static let groupText = #"""
{"id": "80ce45c9-e08c-4317-8b4f-cd7f281e15e9", "cursor": 110, "clientId": "seed-m1-1797439262", "mine": false, "body": "Ahoj všichni, dáme v úterý ligu?", "deleted": false, "kind": "text", "caption": null, "attachment": null, "system": false, "reactions": [], "effect": null, "createdAt": "2026-12-16T16:41:02Z", "edited": false, "replyTo": null, "hiddenForMe": false, "updatedAt": null, "author": {"publicId": "p-member", "username": "testik", "first": "test", "last": "test", "photo": "/uploads/avatars/x.jpg"}}
"""#
    private static let watchCard = #"""
{"id": "w1", "cursor": 5, "clientId": "cw", "mine": false, "body": "", "deleted": false, "kind": "watch_match", "caption": null, "attachment": {"watch": {"watchId": "ws1", "source": "dartiqo", "sharedBy": {"publicId": "p1", "username": "eva", "first": "Eva", "last": "Test", "photo": null}, "title": "501 · First to 3 legy", "homeName": "Eva", "awayName": "Filip", "status": "live", "winner": null, "match": {"source": "dartiqo", "ref": "abc", "title": "501 · First to 3 legy", "tournament": "Dartiqo Online", "status": "live", "startsAt": "2026-12-16T10:00:00Z", "home": {"name": "Eva", "player": {"publicId": "p1", "username": "eva", "first": "Eva", "last": "Test", "photo": null}, "photo": null, "score": 121, "legs": 1, "sets": 0, "average": 54.3, "darts": 21}, "away": {"name": "Filip", "player": {"publicId": "p2", "username": "filip", "first": "Filip", "last": "Test", "photo": null}, "photo": null, "score": 301, "legs": 0, "sets": 0, "average": 48.1, "darts": 18}, "winner": null, "format": {"legsToWin": 3, "setsToWin": 1}, "stats": [{"label": "Průměr", "home": 54.3, "away": 48.1}], "detailUrl": null, "realtime": true, "updatedAt": "2026-12-16T10:05:00Z"}, "votes": {"home": 2, "away": 1, "total": 3}, "myVote": "away", "myVoteCorrect": null, "voters": [{"player": {"publicId": "p1", "username": "eva", "first": "Eva", "last": "Test", "photo": null}, "pick": "home"}], "canVote": true, "refreshSeconds": 5}}, "system": false, "reactions": [], "effect": null, "createdAt": "2026-12-16T10:00:00Z", "edited": false, "replyTo": null, "hiddenForMe": false, "updatedAt": null, "author": {"publicId": "p1", "username": "eva", "first": "Eva", "last": "Test", "photo": null}}
"""#

    private static func decode<T: Decodable>(_ type: T.Type, _ json: String) throws -> T {
        try JSONDecoder().decode(T.self, from: Data(json.utf8))
    }

    @Test func groupConversationDecodes() throws {
        let c = try Self.decode(SocialConversation.self, Self.conversation)
        #expect(c.isGroup)
        #expect(c.title == "Úterní šipky")
        let group = try #require(c.group)
        #expect(group.memberCount == 2)
        #expect(group.role == .owner)
        #expect(group.isAdmin)
        #expect(group.others.map(\.username) == ["testik"])
        #expect(group.members.first { $0.me }?.role == .owner)
    }

    @Test func groupMessageCarriesAuthor() throws {
        let m = try Self.decode(SocialMessage.self, Self.groupText)
        #expect(m.author?.username == "testik")
        #expect(m.mine == false)
    }

    @Test func pairConversationIsNotGroup() throws {
        var json = Self.conversation.replacingOccurrences(of: #""type": "group""#, with: #""type": "pair""#)
        json = json.replacingOccurrences(of: #""group": {"#, with: #""ignored": {"#)
        let c = try Self.decode(SocialConversation.self, json)
        #expect(!c.isGroup)
        #expect(c.title == c.other.displayName)
    }

    /// Staré ligové zprávy (liga byla odstraněná) se dekódují bez pádu jako neznámý typ bez přílohy.
    @Test func removedLeagueKindIsUnknown() throws {
        let json = #"{"id": "x", "cursor": 1, "clientId": "league:1", "mine": false, "body": "🏆 Liga", "deleted": false, "kind": "league", "attachment": {"league": {"leagueId": "1"}}, "system": true, "createdAt": "2026-12-16T16:41:02Z"}"#
        let m = try Self.decode(SocialMessage.self, json)
        #expect(m.kind == .unknown("league"))
        #expect(m.attachment == nil)
    }

    @Test func watchCardDecodesAndVotes() throws {
        let m = try Self.decode(SocialMessage.self, Self.watchCard)
        #expect(m.kind == .watchMatch)
        guard case .watch(let watch)? = m.attachment else { Issue.record("chybí zápas"); return }
        #expect(watch.match?.home.score == 121)
        #expect(watch.refreshSeconds == 5)
        // Změna tipu: hlas se přesune, celkový počet zůstane.
        let changed = SocialChatModel.voted(watch, pick: "home")
        #expect(changed.votes.home == 3)
        #expect(changed.votes.away == 0)
        #expect(changed.votes.total == 3)
        #expect(changed.myVote == "home")
        // Bez předchozího tipu přibude hlas.
        var fresh = watch
        fresh.myVote = nil
        let first = SocialChatModel.voted(fresh, pick: "away")
        #expect(first.votes.total == 4)
    }

    @Test func savedCheckoutsFeedTraining() {
        let before = SavedCheckouts.scores
        defer { SavedCheckouts.scores = before }
        SavedCheckouts.scores = []
        #expect(TrainingCatalog.find(SavedCheckouts.definitionID) == nil)
        SavedCheckouts.save(121)
        SavedCheckouts.save(80)
        SavedCheckouts.save(121)
        SavedCheckouts.save(200)
        #expect(SavedCheckouts.scores == [121, 80])
        let game = TrainingCatalog.find(SavedCheckouts.definitionID)
        guard case .checkoutFixed(let leaves, let visits, _, _)? = game?.kind else { Issue.record("chybí hra"); return }
        #expect(leaves == [121, 80])
        #expect(visits == 1)
        SavedCheckouts.remove(121)
        #expect(SavedCheckouts.scores == [80])
    }
}
