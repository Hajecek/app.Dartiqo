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
        let single = try JSONDecoder().decode(SocialPost.self, from: Data(Self.post(id: "a", kind: "quiz").utf8))
        #expect(single.kind == .unknown("quiz"))
        #expect(single.kind.rawValue == "quiz")
        #expect(single.kind.title == "Příspěvek")

        let page = """
        {"ok":true,"posts":[\(Self.post(id: "a", kind: "quiz")),\(Self.post(id: "b", kind: "text"))],"nextCursor":null}
        """
        let feed = try JSONDecoder().decode(SocialAPI.FeedPage.self, from: Data(page.utf8))
        #expect(feed.posts.count == 2)
        #expect(feed.posts[0].kind == .unknown("quiz"))
        #expect(feed.posts[1].kind == .text)
    }

    @Test func kindRoundTrip() throws {
        for kind in SocialPostKind.supported + [.unknown("quiz")] {
            let data = try JSONEncoder().encode([kind])
            #expect(try JSONDecoder().decode([SocialPostKind].self, from: data) == [kind])
        }
        #expect(SocialPostKind.supported.map(\.rawValue).joined(separator: ",") == "text,photo,moment,match,poll,post,achievement")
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
        let json = try #require(SocialAPI.achievementJSON(draft))
        #expect(json.contains("best-visit"))
        #expect(SocialAPI.createFields(SocialDraft(kind: .text, body: "x"))["achievement"] == nil)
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
}
