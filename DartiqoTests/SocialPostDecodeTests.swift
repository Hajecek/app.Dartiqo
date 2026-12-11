import Foundation
import Testing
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
        #expect(SocialPostKind.supported.map(\.rawValue).joined(separator: ",") == "text,photo,moment,match,poll,post")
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

    @Test func mediaUpload() throws {
        let moment = UUID()
        let poster = Data([0xFF, 0xD8, 0x01])
        let upload = SocialAPI.mediaUpload([
            .photo(Data([0x01])),
            .moment(moment),
            .video(URL(fileURLWithPath: "/tmp/clip.mov"), durationMs: 12000, poster: poster),
            .video(URL(fileURLWithPath: "/tmp/clip2.mp4"), durationMs: 3000, poster: nil)
        ])
        #expect(upload.meta.count == 4)
        #expect(upload.meta[0]["type"] as? String == "photo")
        #expect(upload.meta[1]["type"] as? String == "moment")
        #expect(upload.meta[1]["momentId"] as? String == moment.uuidString.lowercased())
        #expect(upload.meta[2]["durationMs"] as? Int == 12000)
        #expect(upload.meta[2]["poster"] as? Bool == true)
        #expect(upload.meta[3]["poster"] == nil)
        #expect(upload.files.map(\.name) == ["media[]", "media[]", "media[]", "posters[]"])
        #expect(upload.files.map(\.mime) == ["image/jpeg", "video/quicktime", "video/mp4", "image/jpeg"])
    }

    @Test func multipartBody() throws {
        let video = FileManager.default.temporaryDirectory.appending(path: "social-test-\(UUID().uuidString).mov")
        try Data("VIDEOBYTES".utf8).write(to: video)
        defer { try? FileManager.default.removeItem(at: video) }
        let upload = SocialAPI.mediaUpload([.photo(Data("PHOTO".utf8)), .video(video, durationMs: 1000, poster: Data("POSTER".utf8))])
        let url = try SocialAPI.writeMultipart(boundary: "B", fields: [("kind", "post"), ("mediaMeta", "[]")], files: upload.files)
        defer { try? FileManager.default.removeItem(at: url) }
        let body = String(decoding: try Data(contentsOf: url), as: UTF8.self)
        #expect(body.hasPrefix("--B\r\nContent-Disposition: form-data; name=\"kind\"\r\n\r\npost\r\n"))
        #expect(body.hasSuffix("\r\n--B--\r\n"))
        let photo = try #require(body.range(of: "name=\"media[]\"; filename=\"photo-0.jpg\"\r\nContent-Type: image/jpeg\r\n\r\nPHOTO\r\n"))
        let clip = try #require(body.range(of: "name=\"media[]\"; filename=\"video-1.mov\"\r\nContent-Type: video/quicktime\r\n\r\nVIDEOBYTES\r\n"))
        let poster = try #require(body.range(of: "name=\"posters[]\"; filename=\"poster-1.jpg\"\r\nContent-Type: image/jpeg\r\n\r\nPOSTER\r\n"))
        #expect(photo.lowerBound < clip.lowerBound && clip.lowerBound < poster.lowerBound)
    }

    @Test func draftPhotoMapsToMedia() {
        var draft = SocialDraft(kind: .photo, body: "")
        draft.photo = Data([0x01])
        #expect(draft.allMedia.count == 1)
        draft.media = [.photo(Data([0x02]))]
        #expect(draft.allMedia.count == 1)
    }
}
