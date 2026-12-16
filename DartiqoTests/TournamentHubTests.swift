import Foundation
import Testing
@testable import Dartiqo

/// Tournament Hub: JSON ve tvaru odpovědí dev serveru (`/api/v1/tournaments`), karta turnaje ve zprávě a feedu, filtry.
struct TournamentHubTests {
    private static let detail = #"""
{"ok":true,"tournament":{"id":"85be1e13-af7a-4999-8395-9e94517f713a","title":"Regional ČŠO dvojic a jednotlivců","dartType":"STEEL","category":"regional_championship","categoryLabel":"Regional Championship","status":"published","startDate":"2027-01-02","endDate":null,"startTime":null,"timeTbd":true,"timezone":"Europe/Prague","countryCode":"CZ","region":null,"city":"Napajedla","venueName":null,"lat":49.164293,"lng":17.517585,"geoPrecision":"address","distanceKm":null,"entryFee":null,"currency":null,"availability":"unknown","isNew":true,"source":{"host":"czechdarts.org","url":"https://www.czechdarts.org/rubrika/regional-napajedla-pozvanka-6","type":"website"},"lastVerifiedAt":"2026-12-16T21:29:26Z","saved":false,"myStatus":null,"goingCount":1,"interestedCount":0,"description":"Regional ČŠO pro dvojice i jednotlivce.","gameFormat":"doubles+singles","rules":null,"registrationTime":"09:00","registrationDeadline":null,"district":null,"street":"Na Malině 1380","postalCode":"763 61","address":"Na Malině 1380, 763 61 Napajedla","maxPlayers":null,"prizeMoney":null,"registrationUrl":null,"websiteUrl":null,"contact":null,"organizer":null,"statusReason":null,"verification":"unverified","directionsUrl":"https://maps.apple.com/?daddr=49.164293%2C17.517585","posterUrl":null,"calendarUrl":"/api/v1/tournaments/85be1e13-af7a-4999-8395-9e94517f713a/calendar.ics","shareUrl":"/tournaments/85be1e13-af7a-4999-8395-9e94517f713a","sources":[{"host":"czechdarts.org","url":"https://www.czechdarts.org/rubrika/regional-napajedla-pozvanka-6","type":"website","lastSeenAt":"2026-12-16T21:29:26Z"}],"changes":[{"field":"status","old":"pending_review","new":"published","origin":"admin","at":"2026-12-16T21:46:08Z"}],"friends":[{"user":{"publicId":"p-friend","username":"eva","first":"Eva","last":"Test","photo":null},"status":"going"}],"updates":[],"canEdit":false,"claim":null,"commentCount":0}}
"""#

    private static let card = #"""
{"id":"t2","title":"Soft Cup","dartType":"SOFT","category":null,"categoryLabel":null,"status":"cancelled","startDate":"2027-02-06","endDate":"2027-02-07","startTime":"14:00","timeTbd":false,"timezone":"Europe/Bratislava","countryCode":"SK","region":"Žilinský kraj","city":"Žilina","venueName":"Pub 180","lat":null,"lng":null,"geoPrecision":"none","distanceKm":12.34,"entryFee":250,"currency":"CZK","availability":"open","isNew":false,"source":null,"lastVerifiedAt":null,"saved":true,"myStatus":"interested","goingCount":0,"interestedCount":3}
"""#

    private static let shareMessage = #"""
{"id":"m1","cursor":7,"clientId":"c1","mine":false,"body":"🎯 Regional · 2. 1. · Napajedla","deleted":false,"kind":"tournament","caption":null,"attachment":{"tournament":{"id":"85be1e13-af7a-4999-8395-9e94517f713a","title":"Regional ČŠO","dartType":"STEEL","startDate":"2027-01-02","endDate":null,"startTime":null,"city":"Napajedla","venueName":null,"countryCode":"CZ","status":"published"}},"system":false,"reactions":[],"effect":null,"createdAt":"2026-12-16T22:00:00Z","edited":false,"replyTo":null,"hiddenForMe":false,"updatedAt":null,"author":{"publicId":"p1","username":"eva","first":"Eva","last":"Test","photo":null}}
"""#

    private static func decode<T: Decodable>(_ type: T.Type, _ json: String) throws -> T {
        try JSONDecoder().decode(T.self, from: Data(json.utf8))
    }

    private struct DetailBox: Decodable { var tournament: Tournament }

    private static func item(_ id: String, _ start: String?, end: String? = nil) throws -> Tournament {
        var json = Self.card.replacingOccurrences(of: #""id":"t2""#, with: "\"id\":\"\(id)\"")
        json = json.replacingOccurrences(of: #""startDate":"2027-02-06""#, with: start.map { "\"startDate\":\"\($0)\"" } ?? #""startDate":null"#)
        json = json.replacingOccurrences(of: #""endDate":"2027-02-07""#, with: end.map { "\"endDate\":\"\($0)\"" } ?? #""endDate":null"#)
        return try Self.decode(Tournament.self, json)
    }

    /// Seznam v Hubu: skupiny podle času, dnes = středa 16. 12. 2026.
    @Test @MainActor func timelineGroups() throws {
        let now = try #require(HubFormat.day("2026-12-16")).addingTimeInterval(15 * 3600)
        let items = try [
            Self.item("running", "2026-12-15", end: "2026-12-17"),
            Self.item("today", "2026-12-16"),
            Self.item("thu", "2026-12-17"),
            Self.item("sat", "2026-12-19"),
            Self.item("tue", "2026-12-22"),
            Self.item("jan", "2027-01-09"),
            Self.item("tbd", nil),
        ]
        let groups = TournamentTimeline.groups(items, now: now)
        #expect(groups.map(\.title) == ["Dnes", "Tento týden", "Tento víkend", "Příští týden", "Leden 2027", "Termín bude upřesněn"])
        #expect(groups[0].items.map(\.id) == ["running", "today"])
        #expect(groups[4].items.map(\.id) == ["jan"])

        // Další stránka se zařadí do existující skupiny, nadpis se nezdvojí.
        let paged = try [Self.item("a", "2026-12-19"), Self.item("b", "2027-01-09"), Self.item("c", "2026-12-19")]
        let merged = TournamentTimeline.groups(paged, now: now)
        #expect(merged.map(\.title) == ["Tento víkend", "Leden 2027"])
        #expect(merged[0].items.map(\.id) == ["a", "c"])

        // Zbytek tohoto roku bez roku v nadpisu; sobota je „Dnes“, neděle „Tento víkend“.
        let saturday = try #require(HubFormat.day("2026-12-19")).addingTimeInterval(12 * 3600)
        let weekend = TournamentTimeline.groups(try [Self.item("sat", "2026-12-19"), Self.item("sun", "2026-12-20"), Self.item("wed", "2026-12-23")], now: saturday)
        #expect(weekend.map(\.title) == ["Dnes", "Tento víkend", "Příští týden"])
        let early = try #require(HubFormat.day("2026-11-02")).addingTimeInterval(12 * 3600)
        #expect(TournamentTimeline.groups(try [Self.item("dec", "2026-12-31")], now: early).map(\.title) == ["Prosinec"])
    }

    @Test func detailDecodesFromServerShape() throws {
        let t = try Self.decode(DetailBox.self, Self.detail).tournament
        #expect(t.dartType == .steel)
        #expect(t.startTime == nil)
        #expect(t.registrationTime == "09:00")
        #expect(t.coordinate == TournamentCoordinate(lat: 49.164293, lng: 17.517585))
        #expect(t.friends?.first?.status == .going)
        #expect(t.sources?.count == 1)
        #expect(t.changes?.first?.new == "published")
    }

    /// Chybějící čas se nikdy nedoplňuje, ani z času prezence.
    @Test func missingStartTimeIsToBeAnnounced() throws {
        let t = try Self.decode(DetailBox.self, Self.detail).tournament
        #expect(t.whenText.hasSuffix("Čas bude upřesněn"))
        #expect(!t.whenText.contains("09:00"))
        #expect(t.whenText.hasPrefix("Sobota 2. 1."))
    }

    @Test func cardWithoutLocationAndCancelled() throws {
        let t = try Self.decode(Tournament.self, Self.card)
        #expect(t.dartType == .soft)
        #expect(t.coordinate == nil)
        #expect(t.isCancelled)
        #expect(t.myStatus == .interested)
        #expect(t.feeText == "250 CZK")
        #expect(t.placeText == "Pub 180, Žilina")
        #expect(t.whenText.contains("–"))
        #expect(t.whenText.hasSuffix("14:00"))
        #expect(HubFormat.distance(t.distanceKm ?? 0) == "12 km")
    }

    @Test func unknownDartTypeFallsBack() throws {
        let json = Self.card.replacingOccurrences(of: #""dartType":"SOFT""#, with: #""dartType":"LASER""#)
        #expect(try Self.decode(Tournament.self, json).dartType == .unknown)
    }

    @Test func tournamentMessageCardDecodes() throws {
        let m = try Self.decode(SocialMessage.self, Self.shareMessage)
        #expect(m.kind == .tournament)
        guard case .tournament(let share)? = m.attachment else { Issue.record("chybí turnaj"); return }
        #expect(share.title == "Regional ČŠO")
        #expect(share.whenText.hasSuffix("Čas bude upřesněn"))
        #expect(share.statusText == nil)
        #expect(SocialOutgoingAttachment.tournament(share).kind == "tournament")
    }

    @Test func unavailableShareIsMarked() throws {
        let json = Self.shareMessage.replacingOccurrences(of: #""status":"published""#, with: #""status":"unavailable""#)
        let m = try Self.decode(SocialMessage.self, json)
        guard case .tournament(let share)? = m.attachment else { Issue.record("chybí turnaj"); return }
        #expect(share.isUnavailable)
        #expect(share.statusText == "Turnaj už není dostupný")
    }

    @Test func feedKindIsSupported() {
        #expect(SocialPostKind(rawValue: "tournament") == .tournament)
        #expect(SocialAPI.kindsHeader.contains("tournament"))
    }

    @Test func filterQuery() {
        var f = TournamentFilter()
        f.type = .steel
        f.when = .weekend
        f.radius = 25
        // Bez polohy se okruh neposílá.
        var q = f.query(offset: 30)
        #expect(q["type"] == "STEEL")
        #expect(q["when"] == "weekend")
        #expect(q["offset"] == "30")
        #expect(q["radius"] == nil)
        f.near = TournamentCoordinate(lat: 49.2, lng: 16.6)
        q = f.query(offset: 0)
        #expect(q["radius"] == "25")
        #expect(q["lat"] == "49.2")
        #expect(f.activeCount == 3)
        #expect(TournamentFilter.radii == [10, 25, 50, 100, 250, nil])
    }

    /// Formulář posílá prázdná pole jako null (nic se nedomýšlí) a vyžaduje název, datum a město.
    @Test func formPayload() {
        var form = TournamentForm()
        form.title = "Turnaj"
        form.city = "  "
        form.startDate = "2027-03-01"
        #expect(!form.isSubmittable)
        form.city = "Brno"
        #expect(form.isSubmittable)
        let p = form.payload
        #expect(p["title"] as? String == "Turnaj")
        #expect(p["startTime"] is NSNull)
        #expect(p["dartType"] as? String == "UNKNOWN")
        #expect(p.count == Mirror(reflecting: form).children.count)
        // Úprava: vymazané pole se pošle jako null.
        var edited = form
        edited.city = nil
        #expect(edited.payload["city"] is NSNull)
        #expect(form.payload["city"] as? String == "Brno")
    }

    @Test func deepLinkAcceptsOnlyUuid() async {
        await MainActor.run {
            let link = TournamentDeepLink.shared
            link.target = nil
            link.open("../admin")
            #expect(link.target == nil)
            link.open("85be1e13-af7a-4999-8395-9e94517f713a")
            #expect(link.target?.id == "85be1e13-af7a-4999-8395-9e94517f713a")
            link.target = nil
        }
    }

    @Test func pushRouteCarriesTournament() {
        let route = PushRegistrar.route(["type": "tournament.cancelled", "data": ["tournamentId": "85be1e13-af7a-4999-8395-9e94517f713a"]])
        #expect(route.type == "tournament.cancelled")
        #expect(route.tournamentId == "85be1e13-af7a-4999-8395-9e94517f713a")
        #expect(PushRoute(userInfo: route.userInfo).tournamentId == route.tournamentId)
    }
}
