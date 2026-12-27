import Foundation
import Testing
import UIKit
@testable import Dartiqo

@MainActor struct SocialPostDecodeTests {
    private static let author = #"{"publicId":"p1","username":"testik","first":"Test","last":"Ik","photo":null}"#

    private static func post(id: String, kind: String, extra: String = "") -> String {
        """
        {"id":"\(id)","cursor":10,"kind":"\(kind)","body":"Ahoj","createdAt":"2026-12-11T10:00:00Z","author":\(author),
        "mine":false,"hidden":false,"likes":0,"comments":0,"liked":false\(extra)}
        """
    }

    @Test func unknownKind() throws {
        let single = try JSONDecoder().decode(SocialPost.self, from: Data(Self.post(id: "a", kind: "bingo").utf8))
        #expect(single.kind == .unknown("bingo"))
        #expect(single.kind.rawValue == "bingo")
        #expect(single.kind.title == "Příspěvek")

        let page = """
        {"ok":true,"posts":[\(Self.post(id: "a", kind: "bingo")),\(Self.post(id: "b", kind: "text"))],"nextCursor":null}
        """
        let feed = try JSONDecoder().decode(SocialAPI.FeedPage.self, from: Data(page.utf8))
        #expect(feed.posts.count == 2)
        #expect(feed.posts[0].kind == .unknown("bingo"))
        #expect(feed.posts[1].kind == .text)
    }

    @Test func kindRoundTrip() throws {
        for kind in SocialPostKind.supported + [.unknown("bingo")] {
            let data = try JSONEncoder().encode([kind])
            #expect(try JSONDecoder().decode([SocialPostKind].self, from: data) == [kind])
        }
        #expect(SocialPostKind.supported.map(\.rawValue).joined(separator: ",") == "text,photo,moment,match,poll,post,achievement,this_or_that,quiz,challenge,find_opponent,duel,tournament,fantasy")
        #expect(SocialPostKind(rawValue: "quiz") == .quiz)
        #expect(SocialPostKind(rawValue: "this_or_that") == .thisOrThat)
    }

    /// Karta se dekóduje shovívavě, takže neshodu klíčů se serverem by jinak prozradila jen prázdná karta ve feedu.
    @Test func fantasyCards() throws {
        let club = ##"{"id":7,"name":"Klub","emblem":"bullseye","primaryColor":"#C6FF00","secondaryColor":"#0B0B0F","managerLevel":2,"logo":null}"##
        let gameweek = #"{"id":3,"sequence":1,"name":"1. kolo","status":"FINISHED"}"#
        func card(_ content: String) throws -> FantasyShareCard {
            let json = Self.post(id: "f", kind: "fantasy", extra: #","fantasy":{"v":1,"club":\#(club),\#(content)}"#)
            let post = try JSONDecoder().decode(SocialPost.self, from: Data(json.utf8))
            #expect(post.kind == .fantasy)
            return try #require(post.fantasy)
        }

        let lineup = try card(#""kind":"LINEUP","gameweek":null,"locked":false,"players":[{"name":"Hráč","country":null,"category":"ELITE","role":null,"captain":true,"viceCaptain":false,"points":null}],"totalPoints":null,"final":false"#)
        #expect(lineup.headline == "Moje sestava")
        #expect(lineup.players?.first?.captain == true)

        let result = try card(#""kind":"GAMEWEEK_RESULT","gameweek":\#(gameweek),"points":42.5,"final":true,"rank":2,"participants":9,"reward":{"amount":500,"display":"500"},"bestPlayer":{"name":"Hráč","category":"ELITE","points":20,"captain":true},"players":[]"#)
        #expect(result.headline == "Výsledek · 1. kolo")
        #expect(result.bestPlayer?.points == 20)

        let league = try card(##""kind":"LEAGUE","league":{"id":5,"name":"Hospoda","logo":"bullseye","visibility":"PUBLIC","type":"CLASSIC","members":4,"startGameweekSequence":1},"myRank":1,"top":[{"rank":1,"points":42.5,"club":{"id":7,"name":"Klub","emblem":"bullseye","primaryColor":"#C6FF00"}}],"inviteCode":null"##)
        #expect(league.headline == "Liga · Hospoda")
        #expect(league.top?.first?.club.id == 7)

        let trophy = try card(#""kind":"TROPHY","trophy":{"id":1,"code":"X","title":"Vítěz kola","awardedAt":"2026-12-20 10:00:00"}"#)
        #expect(trophy.headline == "Vítěz kola")
    }

    @Test func legacyPhoto() throws {
        let json = Self.post(id: "c", kind: "photo", extra: #","photo":{"width":800,"height":600}"#)
        let post = try JSONDecoder().decode(SocialPost.self, from: Data(json.utf8))
        #expect(post.kind == .photo)
        #expect(post.media == nil)
        #expect(post.location == nil)
        #expect(post.mentions == nil)
        #expect(post.editedAt == nil)
        #expect(post.editable == nil)
        #expect(post.photo == SocialPhotoSize(width: 800, height: 600))
    }

    @Test func postWithMedia() throws {
        let extra = """
        ,"media":[{"position":0,"type":"photo","width":1200,"height":900,"durationMs":null,"url":"/api/v1/social/posts/d/media/0","thumbUrl":"/api/v1/social/posts/d/media/0?thumb=1","moment":null},
        {"position":1,"type":"video","width":1080,"height":1920,"durationMs":12000,"url":"/api/v1/social/posts/d/media/1","thumbUrl":null,"moment":null}],
        "mentions":[{"handle":"testik","publicId":"p1"}],
        "location":{"name":"Praha","lat":50.08,"lng":14.42},
        "editedAt":"2026-12-11T11:00:00Z","editable":["body","location","audience","comments"]
        """
        let post = try JSONDecoder().decode(SocialPost.self, from: Data(Self.post(id: "d", kind: "post", extra: extra).utf8))
        #expect(post.kind == .post)
        let media = try #require(post.media)
        #expect(media.count == 2)
        #expect(media[0].type == .photo)
        #expect(media[0].id == 0)
        #expect(media[0].thumbUrl == "/api/v1/social/posts/d/media/0?thumb=1")
        #expect(media[1].type == .video)
        #expect(media[1].durationMs == 12000)
        #expect(media[1].thumbUrl == nil)
        #expect(post.location?.name == "Praha")
        #expect(post.location?.lat == 50.08)
        #expect(post.mentions?.first?.handle == "testik")
        #expect(post.editedAt == "2026-12-11T11:00:00Z")
        #expect(post.editable == ["body", "location", "audience", "comments"])
    }

    @Test func unknownMediaKindDoesNotBreakFeed() throws {
        let extra = """
        ,"media":[{"position":0,"type":"hologram","url":"/api/v1/social/posts/u/media/0"},
        {"position":1,"type":"photo","width":800,"height":600,"url":"/api/v1/social/posts/u/media/1"}]
        """
        let page = """
        {"ok":true,"posts":[\(Self.post(id: "u", kind: "post", extra: extra)),\(Self.post(id: "v", kind: "text"))],"nextCursor":null}
        """
        let feed = try JSONDecoder().decode(SocialAPI.FeedPage.self, from: Data(page.utf8))
        #expect(feed.posts.count == 2)
        let media = try #require(feed.posts[0].media)
        #expect(media[0].type == .unknown("hologram"))
        #expect(media[0].type.rawValue == "hologram")
        #expect(media[1].type == .photo)
        let roundTrip = try JSONDecoder().decode([SocialMedia.Kind].self, from: JSONEncoder().encode([SocialMedia.Kind.video, .unknown("x")]))
        #expect(roundTrip == [.video, .unknown("x")])
        #expect(SocialUnknownMediaTile.message == "Tohle potřebuje novější Dartiqo")
    }

    @Test func achievementPostDecodes() throws {
        let extra = #","achievement":{"source":"career","key":"first-title","title":"První titul","careerId":"0123456789abcdef01234567"}"#
        let post = try JSONDecoder().decode(SocialPost.self, from: Data(Self.post(id: "e", kind: "achievement", extra: extra).utf8))
        #expect(post.kind == .achievement)
        #expect(post.kind.title == "Úspěch")
        #expect(post.achievement?.source == .career)
        #expect(post.achievement?.key == "first-title")
        #expect(post.achievement?.careerId == "0123456789abcdef01234567")
        #expect(post.achievement?.detail == nil)
    }

    @Test func unreadableAchievementKeepsFeed() throws {
        let bad = Self.post(id: "f", kind: "achievement", extra: #","achievement":{"source":"x","key":"k","title":"T"}"#)
        let missing = Self.post(id: "g", kind: "achievement", extra: #","achievement":{"source":"career"}"#)
        let page = #"{"ok":true,"posts":[\#(bad),\#(missing),\#(Self.post(id: "h", kind: "text"))],"nextCursor":null}"#
        let feed = try JSONDecoder().decode(SocialAPI.FeedPage.self, from: Data(page.utf8))
        #expect(feed.posts.count == 3)
        #expect(feed.posts[0].achievement == nil)
        #expect(feed.posts[1].achievement == nil)
        let none = try JSONDecoder().decode(SocialPost.self, from: Data(Self.post(id: "i", kind: "achievement").utf8))
        #expect(none.achievement == nil)
    }

    @Test func achievementDraftBody() throws {
        let achievement = SocialAchievement(source: .record, key: "best-visit", title: "Nejlepší návštěva", detail: nil, value: "180", date: "2026-12-11", careerId: nil)
        let draft = SocialDraft(kind: .achievement, body: "Hurá", achievement: achievement)
        let fields = SocialAPI.createFields(draft)
        #expect(fields["kind"] as? String == "achievement")
        let object = try #require(fields["achievement"] as? [String: Any])
        #expect(object["key"] as? String == "best-visit")
        #expect(object["source"] as? String == "record")
        #expect(object["value"] as? String == "180")
        let json = try #require(Dictionary(uniqueKeysWithValues: SocialAPI.formFields(fields))["achievement"])
        #expect(json.contains("best-visit"))
        #expect(SocialAPI.createFields(SocialDraft(kind: .text, body: "x"))["achievement"] == nil)
    }

    // MARK: Hlasování (anketa, kvíz, This or That)

    private static func pollJSON(_ extra: String = "", closesAt: String = #""2030-01-01T00:00:00Z""#, options: String? = nil) -> String {
        let list = options ?? #"[{"id":1,"label":"Ano","votes":0},{"id":2,"label":"Ne","votes":0}]"#
        return #"{"options":"# + list + #","voters":3,"myVotes":[],"multiple":false,"anonymous":false,"changeable":false,"closesAt":"# + closesAt + #","closed":false"# + extra + "}"
    }

    private static func decodePoll(_ json: String) throws -> SocialPoll {
        try JSONDecoder().decode(SocialPoll.self, from: Data(json.utf8))
    }

    @Test func quizDecodesHidden() throws {
        let poll = try Self.decodePoll(Self.pollJSON(#","mode":"quiz","correctOptionId":null,"explanation":null,"resultsHidden":true"#, closesAt: "null"))
        #expect(poll.mode == .quiz)
        #expect(poll.resultsHidden)
        #expect(poll.correctOptionId == nil)
        #expect(poll.explanation == nil)
        #expect(poll.voters == 3)
    }

    @Test func quizDecodesRevealed() throws {
        let poll = try Self.decodePoll(Self.pollJSON(#","mode":"quiz","correctOptionId":2,"explanation":"Protože.","resultsHidden":false"#))
        #expect(poll.mode == .quiz)
        #expect(!poll.resultsHidden)
        #expect(poll.correctOptionId == 2)
        #expect(poll.explanation == "Protože.")
        let post = try JSONDecoder().decode(SocialPost.self, from: Data(Self.post(id: "q", kind: "quiz", extra: #","poll":"# + Self.pollJSON(#","mode":"quiz","correctOptionId":2"#)).utf8))
        #expect(post.kind == .quiz)
        #expect(post.poll?.correctOptionId == 2)
        #expect(post.poll?.resultsHidden == false)
    }

    @Test func openEndedPollDecodes() throws {
        let poll = try Self.decodePoll(Self.pollJSON(#","mode":"this_or_that""#, closesAt: "null"))
        #expect(poll.closesAt == nil)
        #expect(poll.closeDate == nil)
        #expect(poll.isOver(.now) == false)
        #expect(poll.isOver(.distantFuture) == false)
        var closed = poll
        closed.closed = true
        #expect(closed.isOver(.now))
        // Starší odpověď ankety bez nových klíčů.
        let legacy = try Self.decodePoll(Self.pollJSON(closesAt: #""2020-01-01T00:00:00Z""#))
        #expect(legacy.mode == .poll)
        #expect(!legacy.resultsHidden)
        #expect(legacy.correctOptionId == nil)
        #expect(legacy.options.allSatisfy { $0.photo == nil })
        #expect(legacy.isOver(.now))
    }

    @Test func thisOrThatPhotoDecodes() throws {
        let options = #"[{"id":1,"label":"Steel","votes":4,"photo":null},{"id":2,"label":"Tungsten","votes":6,"photo":{"url":"/api/v1/social/posts/x/media/0","width":1200,"height":900}}]"#
        let json = Self.post(id: "t", kind: "this_or_that", extra: #","poll":"# + Self.pollJSON(#","mode":"this_or_that""#, closesAt: "null", options: options))
        let post = try JSONDecoder().decode(SocialPost.self, from: Data(json.utf8))
        #expect(post.kind == .thisOrThat)
        let poll = try #require(post.poll)
        #expect(poll.mode == .thisOrThat)
        #expect(poll.options[0].photo == nil)
        #expect(poll.options[1].photo == SocialPollPhoto(url: "/api/v1/social/posts/x/media/0", width: 1200, height: 900))
    }

    @Test func unknownModeIsPoll() throws {
        #expect(try Self.decodePoll(Self.pollJSON(#","mode":"bingo""#)).mode == .poll)
    }

    @Test func quizFieldsMultipart() throws {
        var quiz = SocialQuizDraft()
        quiz.options = ["Ano", "", "Ne", "Možná"]
        quiz.correct = 2
        quiz.explanation = "Vysvětlení"
        quiz.hours = 24
        #expect(quiz.isValid)
        let draft = SocialDraft(kind: .quiz, body: "Otázka?", quiz: quiz)
        let fields = SocialAPI.createFields(draft)
        #expect(fields["kind"] as? String == "quiz")
        let object = try #require(fields["quiz"] as? [String: Any])
        #expect(object["options"] as? [String] == ["Ano", "Ne", "Možná"])
        // Index do poslaného (vyplněného) seznamu.
        #expect(object["correct"] as? Int == 1)
        #expect(object["explanation"] as? String == "Vysvětlení")
        #expect(object["hours"] as? Int == 24)

        // Multipart pošle kvíz i anketu jako JSON řetězce.
        let form = Dictionary(uniqueKeysWithValues: SocialAPI.formFields(fields))
        let quizJSON = try #require(form["quiz"])
        let decoded = try #require(try JSONSerialization.jsonObject(with: Data(quizJSON.utf8)) as? [String: Any])
        #expect(decoded["correct"] as? Int == 1)
        #expect(form["kind"] == "quiz")

        var poll = SocialPollDraft()
        poll.options = ["A", "B"]
        let pollForm = Dictionary(uniqueKeysWithValues: SocialAPI.formFields(SocialAPI.createFields(SocialDraft(kind: .poll, body: "?", poll: poll))))
        let pollJSON = try #require(pollForm["poll"])
        let pollObject = try #require(try JSONSerialization.jsonObject(with: Data(pollJSON.utf8)) as? [String: Any])
        #expect(pollObject["options"] as? [String] == ["A", "B"])
    }

    @Test func quizDraftValidity() {
        var quiz = SocialQuizDraft()
        quiz.options = ["Ano", "Ne"]
        #expect(!quiz.isValid) // bez správné
        quiz.correct = 1
        #expect(quiz.isValid)
        quiz.options = ["Ano", "ano"]
        #expect(!quiz.isValid)
        quiz.options = ["Ano", ""]
        #expect(!quiz.isValid)
        quiz.options = ["Ano", "Ne"]
        quiz.explanation = String(repeating: "x", count: SocialQuizDraft.explanationLimit + 1)
        #expect(!quiz.isValid)
    }

    @Test func thisOrThatMediaMeta() throws {
        var tot = SocialThisOrThatDraft()
        tot.labels = ["Steel", "Tungsten"]
        tot.photos = [nil, Data("PHOTO".utf8)]
        #expect(tot.isValid)
        let draft = SocialDraft(kind: .thisOrThat, body: "Co hraješ?", thisOrThat: tot)
        let fields = SocialAPI.createFields(draft)
        let object = try #require(fields["thisOrThat"] as? [String: Any])
        let options = try #require(object["options"] as? [[String: Any]])
        #expect(options.map { $0["label"] as? String } == ["Steel", "Tungsten"])
        #expect(object["hours"] == nil)

        let upload = SocialAPI.thisOrThatUpload(tot)
        #expect(upload.meta.count == 1)
        #expect(upload.meta.first?["type"] as? String == "photo")
        #expect(upload.meta.first?["option"] as? Int == 1)
        #expect(upload.files.count == 1)
        #expect(upload.files.first?.name == "media[]")

        var same = tot
        same.labels = ["Steel", "steel"]
        #expect(!same.isValid)
    }

    @Test func careerAchievementKeyOptional() throws {
        let with = #"{"type":"title","title":"Titul","detail":null,"date":"2026-12-11","tournamentId":1,"key":"first-title"}"#
        let without = #"{"type":"title","title":"Titul","detail":null,"date":"2026-12-11","tournamentId":1}"#
        #expect(try JSONDecoder().decode(CareerAchievement.self, from: Data(with.utf8)).key == "first-title")
        #expect(try JSONDecoder().decode(CareerAchievement.self, from: Data(without.utf8)).key == nil)
    }

    @Test func editBody() throws {
        let absent = SocialAPI.editBody(body: "Nový", location: nil, audience: nil, comments: nil)
        #expect(absent["body"] as? String == "Nový")
        #expect(absent.keys.contains("location") == false)

        let removed = SocialAPI.editBody(body: nil, location: .some(nil), audience: .friends, comments: .off)
        #expect(removed["location"] is NSNull)
        #expect(removed["audience"] as? String == "friends")
        #expect(removed["comments"] as? String == "off")
        #expect(removed.keys.contains("body") == false)

        let set = SocialAPI.editBody(body: nil, location: .some(SocialLocation(name: "Brno", lat: nil, lng: nil)), audience: nil, comments: nil)
        #expect((set["location"] as? [String: Any])?["name"] as? String == "Brno")
    }

    /// Skutečný JPEG daných rozměrů (pixely, scale 1).
    private static func jpeg(width: Int, height: Int) -> Data {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let image = UIGraphicsImageRenderer(size: CGSize(width: width, height: height), format: format).image { context in
            UIColor.red.setFill()
            context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        }
        return image.jpegData(compressionQuality: 0.8)!
    }

    @Test func imageSizeFromHeader() {
        let size = SocialAPI.imageSize(Self.jpeg(width: 64, height: 48))
        #expect(size?.width == 64)
        #expect(size?.height == 48)
        #expect(SocialAPI.imageSize(Data([0x01, 0x02])) == nil)
    }

    @Test func mediaUpload() throws {
        let moment = UUID()
        let photo = Self.jpeg(width: 40, height: 30)
        let poster = Self.jpeg(width: 18, height: 32)
        let upload = SocialAPI.mediaUpload([
            .photo(photo),
            .moment(moment),
            .video(URL(fileURLWithPath: "/tmp/clip.mov"), durationMs: 12000, poster: poster),
            .video(URL(fileURLWithPath: "/tmp/clip2.mp4"), durationMs: 3000, poster: poster)
        ])
        #expect(upload.meta.count == 4)
        #expect(upload.meta[0]["type"] as? String == "photo")
        #expect(upload.meta[0]["width"] as? Int == 40)
        #expect(upload.meta[0]["height"] as? Int == 30)
        #expect(upload.meta[1]["type"] as? String == "moment")
        #expect(upload.meta[1]["momentId"] as? String == moment.uuidString.lowercased())
        #expect(upload.meta[2]["durationMs"] as? Int == 12000)
        #expect(upload.meta[2]["poster"] as? Bool == true)
        #expect(upload.meta[2]["width"] as? Int == 18)
        #expect(upload.meta[2]["height"] as? Int == 32)
        #expect(upload.meta[3]["poster"] as? Bool == true)
        #expect(upload.files.map(\.name) == ["media[]", "media[]", "media[]", "posters[]", "posters[]"])
        #expect(upload.files.map(\.mime) == ["image/jpeg", "video/quicktime", "video/mp4", "image/jpeg", "image/jpeg"])
    }

    @Test func multipartBody() async throws {
        let video = FileManager.default.temporaryDirectory.appending(path: "social-test-\(UUID().uuidString).mov")
        try Data("VIDEOBYTES".utf8).write(to: video)
        defer { try? FileManager.default.removeItem(at: video) }
        let url = try await SocialAPI.prepareMultipart(
            boundary: "B", fields: [("kind", "post")], files: [],
            media: [.photo(Data("PHOTO".utf8)), .video(video, durationMs: 1000, poster: Data("POSTER".utf8))]
        )
        defer { try? FileManager.default.removeItem(at: url) }
        let body = String(decoding: try Data(contentsOf: url), as: UTF8.self)
        #expect(body.hasPrefix("--B\r\nContent-Disposition: form-data; name=\"kind\"\r\n\r\npost\r\n"))
        #expect(body.contains("name=\"mediaMeta\"\r\n\r\n[{\"type\":\"photo\"}"))
        #expect(body.hasSuffix("\r\n--B--\r\n"))
        let meta = try #require(body.range(of: "name=\"mediaMeta\""))
        let photo = try #require(body.range(of: "name=\"media[]\"; filename=\"photo-0.jpg\"\r\nContent-Type: image/jpeg\r\n\r\nPHOTO\r\n"))
        let clip = try #require(body.range(of: "name=\"media[]\"; filename=\"video-1.mov\"\r\nContent-Type: video/quicktime\r\n\r\nVIDEOBYTES\r\n"))
        let poster = try #require(body.range(of: "name=\"posters[]\"; filename=\"poster-1.jpg\"\r\nContent-Type: image/jpeg\r\n\r\nPOSTER\r\n"))
        #expect(meta.lowerBound < photo.lowerBound && photo.lowerBound < clip.lowerBound && clip.lowerBound < poster.lowerBound)
    }

    /// Neznámý druh z novějšího serveru: registr typů ho kreslí jako `SocialUnknownCard`
    /// (case `.unknown` v `SocialPostTypes.content(for:)`), appka ho serveru nehlásí.
    @Test func unknownKindShowsUpdateCard() throws {
        let post = try JSONDecoder().decode(SocialPost.self, from: Data(Self.post(id: "u", kind: "zzz").utf8))
        guard case .unknown(let raw) = post.kind else {
            Issue.record("Neznámý druh se má dekódovat jako .unknown")
            return
        }
        #expect(raw == "zzz")
        #expect(!SocialPostKind.supported.contains(post.kind))
        #expect(!SocialAPI.kindsHeader.split(separator: ",").contains("zzz"))
    }

    @Test func linkedBody() throws {
        let text = "Ahoj @testik a @nikdo, mrkni na #test a #Šipky_2!"
        let linked = SocialComposeText.linked(text, mentions: [SocialMention(handle: "testik", publicId: "p1")])
        let links = linked.runs.compactMap { run in run.link.map { (String(linked[run.range].characters), $0) } }
        #expect(links.map(\.0) == ["@testik", "#test", "#Šipky_2"])
        #expect(links.map(\.1).compactMap(SocialLink.init) == [.user("p1"), .tag("test"), .tag("Šipky_2")])
        #expect(SocialLink.user("p1").url?.absoluteString == "dartiqo-social://user/p1")
        #expect(SocialLink.tag("test").url?.absoluteString == "dartiqo-social://tag/test")
    }

    @Test func carouselAspectIsClamped() {
        func aspect(_ width: Int?, _ height: Int?) -> Double {
            Double(SocialPostMediaCarousel.aspect(of: SocialMedia(position: 0, type: .photo, width: width, height: height)))
        }
        #expect(abs(aspect(1080, 1920) - 0.8) < 0.0001)
        #expect(abs(aspect(3000, 1000) - 1.91) < 0.0001)
        #expect(abs(aspect(1200, 900) - 4.0 / 3.0) < 0.0001)
        #expect(aspect(nil, nil) == 1)
    }

    @Test func mediaURLFromServerPath() {
        let api = SocialAPI(baseURL: URL(string: "http://127.0.0.1:8099/dartiqo")!, token: "t")
        #expect(api.mediaURL("/api/v1/social/posts/d/media/0?thumb=1")?.absoluteString == "http://127.0.0.1:8099/dartiqo/api/v1/social/posts/d/media/0?thumb=1")
        #expect(api.mediaURL("/api/v1/social/posts/d/media/1")?.absoluteString == "http://127.0.0.1:8099/dartiqo/api/v1/social/posts/d/media/1")
    }

    // MARK: Výzva a hledání soupeře

    private static let board = """
    ,"challenge":{"discipline":"average","format":"leaderboard","goal":null,"description":"Kdo hodí nejvíc","startsAt":"2026-12-11T10:00:00Z","endsAt":"2026-12-18T10:00:00Z","ended":false,"participants":3,"completed":0,"joined":true,
    "me":{"value":61.5,"rank":2,"completedAt":null},
    "top":[{"rank":1,"author":\(author),"value":72.3},{"rank":2,"author":\(author),"value":61.5},{"rank":null,"author":\(author),"value":null}]}
    """

    @Test func challengeDecodes() throws {
        let post = try JSONDecoder().decode(SocialPost.self, from: Data(Self.post(id: "c1", kind: "challenge", extra: Self.board).utf8))
        #expect(post.kind == .challenge)
        #expect(post.kind.title == "Výzva")
        #expect(post.kind.rawValue == "challenge")
        let challenge = try #require(post.challenge)
        #expect(challenge.discipline == .average)
        #expect(challenge.format == .leaderboard)
        #expect(challenge.goal == nil)
        #expect(challenge.participants == 3 && challenge.joined && !challenge.ended)
        #expect(challenge.me == SocialChallenge.Standing(value: 61.5, rank: 2, completedAt: nil))
        #expect(challenge.top.count == 3)
        #expect(challenge.top[0].rank == 1 && challenge.top[0].value == 72.3)
        #expect(challenge.top[2].rank == nil && challenge.top[2].value == nil)
        #expect(challenge.endDate.timeIntervalSince(challenge.startDate) == 7 * 86_400)
        #expect(!SocialChallenge.Discipline.legDarts.higherIsBetter)
        #expect(SocialChallenge.Discipline.average.title == "Nejvyšší průměr")
    }

    @Test func challengeGoalDecodes() throws {
        let extra = """
        ,"challenge":{"discipline":"oneEighties","format":"goal","goal":25,"description":null,"startsAt":"2026-12-11T10:00:00Z","endsAt":"2026-12-12T10:00:00Z","ended":true,"participants":2,"completed":1,"joined":false,
        "me":null,"top":[{"rank":1,"author":\(Self.author),"value":30.0}]}
        """
        let post = try JSONDecoder().decode(SocialPost.self, from: Data(Self.post(id: "c2", kind: "challenge", extra: extra).utf8))
        let challenge = try #require(post.challenge)
        #expect(challenge.discipline == .oneEighties && challenge.format == .goal)
        #expect(challenge.goal == 25)
        #expect(challenge.description == nil && challenge.me == nil)
        #expect(challenge.ended && challenge.completed == 1)

        let json = #"{"ok":true,"entries":[{"rank":1,"author":\#(Self.author),"value":30,"completedAt":"2026-12-11T12:00:00Z"}],"me":{"rank":null,"value":null,"completedAt":null}}"#
        let board = try JSONDecoder().decode(SocialChallengeBoard.self, from: Data(json.utf8))
        #expect(board.entries.first?.completedAt == "2026-12-11T12:00:00Z")
        #expect(board.me?.rank == nil)
    }

    private static let opponentBase = #""mode":"x01","startingScore":501,"outRule":"double","legsToWin":3,"setsToWin":1,"format":"firstTo","online":true,"levelMin":40,"levelMax":null,"at":"2026-12-12T18:00:00Z""#

    @Test func opponentDecodesAuthorView() throws {
        let extra = """
        ,"opponent":{\(Self.opponentBase),"status":"open","offers":2,"myStatus":null,
        "applicants":[{"author":\(Self.author),"status":"offered"},{"author":\(Self.author),"status":"accepted"}],"opponent":null,"lobbyCode":null}
        """
        let post = try JSONDecoder().decode(SocialPost.self, from: Data(Self.post(id: "o1", kind: "find_opponent", extra: extra).utf8))
        #expect(post.kind == .findOpponent)
        #expect(post.kind.title == "Hledám soupeře")
        #expect(post.kind.rawValue == "find_opponent")
        let search = try #require(post.opponent)
        #expect(search.status == .open && search.offers == 2 && search.myStatus == nil)
        #expect(search.applicants.count == 2 && search.applicants[0].status == "offered")
        #expect(search.levelMin == 40 && search.levelMax == nil)
        #expect(search.online && search.opponent == nil && search.lobbyCode == nil)
        #expect(search.date == SocialDate.parse("2026-12-12T18:00:00Z"))
        #expect(search.config.summary == GameConfig(mode: .x01, startingScore: 501, outRule: .double, legsToWin: 3, setsToWin: 1, format: .firstTo).summary)
    }

    @Test func opponentDecodesAgreed() throws {
        let extra = """
        ,"opponent":{"mode":"cricket","startingScore":null,"outRule":null,"legsToWin":2,"setsToWin":1,"format":"bestOf","online":false,"levelMin":null,"levelMax":null,"at":"2026-12-12T18:00:00Z",
        "status":"agreed","offers":1,"myStatus":"accepted","applicants":[],"opponent":\(Self.author),"lobbyCode":"ABC123"}
        """
        let post = try JSONDecoder().decode(SocialPost.self, from: Data(Self.post(id: "o2", kind: "find_opponent", extra: extra).utf8))
        let search = try #require(post.opponent)
        #expect(search.status == .agreed && search.myStatus == "accepted")
        #expect(search.opponent?.publicId == "p1" && search.lobbyCode == "ABC123")
        #expect(search.mode == .cricket && search.startingScore == nil && search.outRule == nil)
        #expect(search.config.mode == .cricket)
    }

    @Test func badChallengeDoesNotBreakFeed() throws {
        let badDiscipline = Self.post(id: "b1", kind: "challenge", extra: #","challenge":{"discipline":"swim","format":"goal"}"#)
        let badOpponent = Self.post(id: "b2", kind: "find_opponent", extra: #","opponent":{"mode":"darts-of-doom"}"#)
        let none = Self.post(id: "b3", kind: "challenge", extra: #","challenge":null"#)
        let page = #"{"ok":true,"posts":[\#(badDiscipline),\#(badOpponent),\#(none),\#(Self.post(id: "b4", kind: "text"))],"nextCursor":null}"#
        let feed = try JSONDecoder().decode(SocialAPI.FeedPage.self, from: Data(page.utf8))
        #expect(feed.posts.count == 4)
        #expect(feed.posts[0].challenge == nil && feed.posts[1].opponent == nil && feed.posts[2].challenge == nil)
        #expect(feed.posts[0].kind == .challenge && feed.posts[1].kind == .findOpponent)
    }

    @Test func kindsAreSupported() {
        #expect(SocialPostKind.supported.contains(.challenge) && SocialPostKind.supported.contains(.findOpponent))
        #expect(SocialPostKind(rawValue: "find_opponent") == .findOpponent)
        #expect(SocialPostKind(rawValue: "challenge") == .challenge)
    }

    @Test func createFieldsChallenge() throws {
        var challenge = SocialChallengeDraft()
        challenge.discipline = .oneEighties
        challenge.goal = 25
        challenge.days = 14
        challenge.startsAt = Date(timeIntervalSince1970: 1_800_000_000)
        challenge.description = "  Kdo první  "
        let fields = SocialAPI.createFields(SocialDraft(kind: .challenge, body: "Sto osmdesátek", challenge: challenge))
        #expect(fields["kind"] as? String == "challenge")
        let object = try #require(fields["challenge"] as? [String: Any])
        #expect(object["discipline"] as? String == "oneEighties")
        #expect(object["format"] as? String == "goal")
        #expect(object["goal"] as? Double == 25)
        #expect(object["days"] as? Int == 14)
        #expect(object["description"] as? String == "Kdo první")
        let startsAt = try #require(object["startsAt"] as? String)
        #expect(startsAt.hasSuffix("Z") && !startsAt.contains("."))
        #expect(SocialDate.parse(startsAt) == challenge.startsAt)
        let json = try #require(Dictionary(uniqueKeysWithValues: SocialAPI.formFields(fields))["challenge"])
        #expect(json.contains("oneEighties"))

        // Žebříček cíl neposílá, začátek nil znamená teď.
        let plain = SocialAPI.createFields(SocialDraft(kind: .challenge, body: "Průměr", challenge: SocialChallengeDraft()))
        let plainObject = try #require(plain["challenge"] as? [String: Any])
        #expect(plainObject["goal"] == nil && plainObject["startsAt"] == nil && plainObject["description"] == nil)
        #expect(plainObject["format"] as? String == "leaderboard")
        #expect(SocialAPI.createFields(SocialDraft(kind: .text, body: "x"))["challenge"] == nil)
    }

    @Test func createFieldsOpponent() throws {
        var opponent = SocialOpponentDraft()
        opponent.levelMin = 30
        opponent.at = Date(timeIntervalSince1970: 1_800_000_000)
        opponent.online = true
        let fields = SocialAPI.createFields(SocialDraft(kind: .findOpponent, body: "", opponent: opponent))
        let object = try #require(fields["opponent"] as? [String: Any])
        #expect(object["mode"] as? String == "x01" && object["startingScore"] as? Int == 501 && object["outRule"] as? String == "double")
        #expect(object["legsToWin"] as? Int == 3 && object["setsToWin"] as? Int == 1 && object["format"] as? String == "firstTo")
        #expect(object["online"] as? Bool == true)
        #expect(object["levelMin"] as? Int == 30 && object["levelMax"] == nil)
        #expect((object["at"] as? String)?.hasSuffix("Z") == true)

        var cricket = SocialOpponentDraft()
        cricket.mode = .cricket
        let other = try #require(SocialAPI.createFields(SocialDraft(kind: .findOpponent, body: "", opponent: cricket))["opponent"] as? [String: Any])
        #expect(other["startingScore"] == nil && other["outRule"] == nil)
    }
}
