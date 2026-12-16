import Foundation
import Testing
@testable import Dartiqo

/// Skupiny, Group League a Watch Together: JSON vzaté ze skutečné odpovědi dev serveru (fáze 3).
struct SocialGroupLeagueTests {
    private static let conversation = #"""
{"id": "f4b10d98-79ac-4ad4-ab36-55367f57ec9d", "type": "group", "other": {"publicId": "p-member", "username": "testik", "first": "test", "last": "test", "photo": "/uploads/avatars/x.jpg"}, "group": {"title": "Úterní šipky", "members": [{"player": {"publicId": "p-owner", "username": "eva", "first": "Eva", "last": "Nová", "photo": "/uploads/avatars/x.jpg"}, "role": "owner", "me": true}, {"player": {"publicId": "p-member", "username": "testik", "first": "test", "last": "test", "photo": "/uploads/avatars/x.jpg"}, "role": "member", "me": false}], "memberCount": 2, "role": "owner", "maxMembers": 32}, "state": "active", "box": "inbox", "outgoingRequest": false, "last": {"id": "df6e32fb-ca2a-4a34-b3ba-fd89366bfe1f", "cursor": 114, "clientId": "league-started:4bc27c7f-8930-40df-bb23-a7e164e34d96", "mine": false, "body": "ℹ️ Liga „Úterní liga“ začala: 2 hráčů, 1 kolo. První kolo do 23. 12..", "deleted": false, "kind": "system_event", "caption": null, "attachment": {"event": {"type": "league_started", "text": "Liga „Úterní liga“ začala: 2 hráčů, 1 kolo. První kolo do 23. 12..", "icon": "trophy.fill"}}, "system": true, "reactions": [], "effect": null, "createdAt": "2026-12-16T16:41:02Z", "edited": false, "replyTo": null, "hiddenForMe": false, "updatedAt": null, "author": null}, "unread": true, "muted": false, "streak": null, "streakNotifications": true, "otherLastReadCursor": 111, "updatedAt": "2026-12-16T16:41:02Z", "lastActiveAt": null, "activeNow": false}
"""#
    private static let groupText = #"""
{"id": "80ce45c9-e08c-4317-8b4f-cd7f281e15e9", "cursor": 110, "clientId": "seed-m1-1797439262", "mine": false, "body": "Ahoj všichni, dáme v úterý ligu?", "deleted": false, "kind": "text", "caption": null, "attachment": null, "system": false, "reactions": [], "effect": null, "createdAt": "2026-12-16T16:41:02Z", "edited": false, "replyTo": null, "hiddenForMe": false, "updatedAt": null, "author": {"publicId": "p-member", "username": "testik", "first": "test", "last": "test", "photo": "/uploads/avatars/x.jpg"}}
"""#
    private static let leagueCard = #"""
{"id": "3dc5e7ad-371f-4a3d-b4a5-f8bd92f7c7ed", "cursor": 113, "clientId": "league:4bc27c7f-8930-40df-bb23-a7e164e34d96", "mine": false, "body": "🏆 Liga: Úterní liga", "deleted": false, "kind": "league", "caption": null, "attachment": {"league": {"leagueId": "4bc27c7f-8930-40df-bb23-a7e164e34d96", "title": "Úterní liga", "season": 1, "status": "running", "rules": {"startingScore": 501, "outRule": "double", "legsToWin": 2, "setsToWin": 1, "format": "firstTo"}, "rulesTitle": "501 · First to 2 legy", "rounds": 1, "pointsWin": 2, "pointsLoss": 0, "roundDays": 7, "creator": {"publicId": "p-owner", "username": "eva", "first": "Eva", "last": "Nová", "photo": "/uploads/avatars/x.jpg"}, "players": [{"publicId": "p-owner", "username": "eva", "first": "Eva", "last": "Nová", "photo": "/uploads/avatars/x.jpg"}, {"publicId": "p-member", "username": "testik", "first": "test", "last": "test", "photo": "/uploads/avatars/x.jpg"}], "invitedCount": 0, "myStatus": "joined", "progress": {"played": 0, "total": 1}, "leader": null, "winner": null, "startedAt": "2026-12-16T16:41:02Z", "endsAt": "2026-12-23T16:41:02Z", "actions": ["cancel"], "updatedAt": "2026-12-16T16:41:02.599Z"}}, "system": true, "reactions": [], "effect": null, "createdAt": "2026-12-16T16:41:02Z", "edited": false, "replyTo": null, "hiddenForMe": false, "updatedAt": "2026-12-16T16:41:02.599Z", "author": null}
"""#
    private static let leagueDetail = #"""
{"league": {"leagueId": "4bc27c7f-8930-40df-bb23-a7e164e34d96", "title": "Úterní liga", "season": 1, "status": "running", "rules": {"startingScore": 501, "outRule": "double", "legsToWin": 2, "setsToWin": 1, "format": "firstTo"}, "rulesTitle": "501 · First to 2 legy", "rounds": 1, "pointsWin": 2, "pointsLoss": 0, "roundDays": 7, "creator": {"publicId": "p-owner", "username": "eva", "first": "Eva", "last": "Nová", "photo": "/uploads/avatars/x.jpg"}, "players": [{"publicId": "p-owner", "username": "eva", "first": "Eva", "last": "Nová", "photo": "/uploads/avatars/x.jpg"}, {"publicId": "p-member", "username": "testik", "first": "test", "last": "test", "photo": "/uploads/avatars/x.jpg"}], "invitedCount": 0, "myStatus": "joined", "progress": {"played": 0, "total": 1}, "leader": null, "winner": null, "startedAt": "2026-12-16T16:41:02Z", "endsAt": "2026-12-23T16:41:02Z", "actions": ["cancel"], "updatedAt": "2026-12-16T16:41:02.599Z", "table": [{"played": 0, "won": 0, "lost": 0, "legsFor": 0, "legsAgainst": 0, "points": 0, "form": [], "scores180": 0, "bestCheckout": null, "bestLegDarts": null, "legDiff": 0, "average": null, "position": 1, "player": {"publicId": "p-member", "username": "testik", "first": "test", "last": "test", "photo": "/uploads/avatars/x.jpg"}}, {"played": 0, "won": 0, "lost": 0, "legsFor": 0, "legsAgainst": 0, "points": 0, "form": [], "scores180": 0, "bestCheckout": null, "bestLegDarts": null, "legDiff": 0, "average": null, "position": 2, "player": {"publicId": "p-owner", "username": "eva", "first": "Eva", "last": "Nová", "photo": "/uploads/avatars/x.jpg"}}], "leaders": [], "schedule": [{"round": 1, "dueAt": "2026-12-23T16:41:02Z", "matches": [{"matchId": "cf1c3819-3670-4c02-823f-02e2233fedd3", "leagueId": "4bc27c7f-8930-40df-bb23-a7e164e34d96", "round": 1, "home": {"publicId": "p-member", "username": "testik", "first": "test", "last": "test", "photo": "/uploads/avatars/x.jpg"}, "away": {"publicId": "p-owner", "username": "eva", "first": "Eva", "last": "Nová", "photo": "/uploads/avatars/x.jpg"}, "status": "pending", "mine": true, "dueAt": "2026-12-23T16:41:02Z", "scheduledAt": null, "winner": null, "homeLine": null, "awayLine": null, "forfeit": false, "completedAt": null, "actions": ["play", "schedule"]}]}], "myMatches": [{"matchId": "cf1c3819-3670-4c02-823f-02e2233fedd3", "leagueId": "4bc27c7f-8930-40df-bb23-a7e164e34d96", "round": 1, "home": {"publicId": "p-member", "username": "testik", "first": "test", "last": "test", "photo": "/uploads/avatars/x.jpg"}, "away": {"publicId": "p-owner", "username": "eva", "first": "Eva", "last": "Nová", "photo": "/uploads/avatars/x.jpg"}, "status": "pending", "mine": true, "dueAt": "2026-12-23T16:41:02Z", "scheduledAt": null, "winner": null, "homeLine": null, "awayLine": null, "forfeit": false, "completedAt": null, "actions": ["play", "schedule"]}], "results": []}}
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

    @Test func leagueCardDecodes() throws {
        let m = try Self.decode(SocialMessage.self, Self.leagueCard)
        #expect(m.kind == .league)
        guard case .league(let league)? = m.attachment else { Issue.record("chybí liga"); return }
        #expect(league.status == .running)
        #expect(league.actions == [.cancel])
        #expect(league.players.count == 2)
        #expect(league.progress?.total == 1)
        #expect(league.table.isEmpty)
    }

    @Test func leagueDetailDecodesScheduleAndMyMatches() throws {
        let league = try Self.decode(SocialLeague.Box.self, Self.leagueDetail).league
        #expect(league.table.count == 2)
        #expect(league.table.map(\.position) == [1, 2])
        #expect(league.schedule.count == 1)
        let fixture = try #require(league.myMatches.first)
        #expect(fixture.status == .pending)
        #expect(fixture.actions == [.play, .schedule])
        #expect(fixture.score == nil)
        #expect(league.schedule[0].matches[0].id == fixture.id)
    }

    @Test func unknownLeagueValuesAreSafe() throws {
        let json = Self.leagueDetail
            .replacingOccurrences(of: #""status": "running""#, with: #""status": "paused""#)
            .replacingOccurrences(of: #""actions": ["play", "schedule"]"#, with: #""actions": ["play", "teleport"]"#)
        let league = try Self.decode(SocialLeague.Box.self, json).league
        #expect(league.status == .cancelled)
        #expect(league.myMatches.first?.actions == [.play])
    }

    @Test func leagueActionPaths() {
        #expect(SocialLeague.Action.newSeason.path == "new-season")
        #expect(SocialLeague.Action.join.path == "join")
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
