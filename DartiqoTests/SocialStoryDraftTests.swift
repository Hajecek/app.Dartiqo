import Foundation
import Testing
import UIKit
@testable import Dartiqo

struct SocialStoryDraftTests {
    private static func textLayer(id: String = "l1", z: Int = 0) -> SocialStoryLayer {
        SocialStoryLayer(
            id: id, x: 0.4, y: 0.6, scale: 1.5, rotation: 0.25, z: z, variant: .light,
            content: .text(SocialStoryText(text: "Ahoj", font: .bold, color: "#FFAA00", background: .solid,
                                           align: .left, size: 72, width: 640)))
    }

    private static func layersJSON(_ fields: [String: String]) throws -> [[String: Any]] {
        let text = try #require(fields["layers"])
        return try #require(try JSONSerialization.jsonObject(with: Data(text.utf8)) as? [[String: Any]])
    }

    private static func fields(_ draft: SocialStoryDraft) throws -> [String: String] {
        Dictionary(uniqueKeysWithValues: try SocialAPI.storyUpload(draft).fields)
    }

    /// Platný JPEG, aby šly přečíst rozměry posteru.
    private static func jpeg(width: Int, height: Int) -> Data {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let image = UIGraphicsImageRenderer(size: CGSize(width: width, height: height), format: format).image { context in
            UIColor.red.setFill()
            context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        }
        return image.jpegData(compressionQuality: 0.8)!
    }

    @Test func textLayerUploadJSON() throws {
        let json = try #require(Self.textLayer().uploadJSON)
        #expect(Set(json.keys) == ["id", "type", "v", "x", "y", "scale", "rotation", "z", "style", "data"])
        #expect(json["id"] as? String == "l1")
        #expect(json["type"] as? String == "text")
        #expect(json["v"] as? Int == 1)
        #expect(json["x"] as? Double == 0.4)
        #expect(json["scale"] as? Double == 1.5)
        #expect(json["z"] as? Int == 0)
        let style = try #require(json["style"] as? [String: Any])
        #expect(Set(style.keys) == ["font", "color", "background", "align", "size", "width"])
        #expect(style["font"] as? String == "bold")
        #expect(style["color"] as? String == "#FFAA00")
        #expect(style["background"] as? String == "solid")
        #expect(style["align"] as? String == "left")
        #expect(style["size"] as? Double == 72)
        #expect(style["width"] as? Double == 640)
        let data = try #require(json["data"] as? [String: Any])
        #expect(Set(data.keys) == ["text"])
        #expect(data["text"] as? String == "Ahoj")
    }

    @Test func gradientFields() throws {
        let draft = SocialStoryDraft(background: .gradient("ocean"),
                                     layers: [Self.textLayer(id: "a", z: 7), Self.textLayer(id: "b", z: 40)],
                                     audience: .friends)
        let upload = try SocialAPI.storyUpload(draft)
        let fields = Dictionary(uniqueKeysWithValues: upload.fields)
        #expect(fields["background"] == "gradient")
        #expect(fields["gradient"] == "ocean")
        #expect(fields["audience"] == "friends")
        #expect(upload.files.isEmpty)
        let layers = try Self.layersJSON(fields)
        #expect(layers.map { $0["id"] as? String } == ["a", "b"])
        #expect(layers.map { $0["z"] as? Int } == [0, 1])
    }

    @Test func photoFields() throws {
        let draft = SocialStoryDraft(background: .photo(Self.jpeg(width: 108, height: 192)), layers: [], audience: .everyone)
        let upload = try SocialAPI.storyUpload(draft)
        let fields = Dictionary(uniqueKeysWithValues: upload.fields)
        #expect(fields["background"] == "photo")
        #expect(fields["gradient"] == nil)
        #expect(fields["durationMs"] == nil)
        #expect(fields["audience"] == "everyone")
        #expect(upload.files.count == 1)
        #expect(upload.files[0].name == "media")
        #expect(upload.files[0].mime == "image/jpeg")
    }

    @Test func videoFields() throws {
        let url = URL(fileURLWithPath: "/tmp/story.mp4")
        let draft = SocialStoryDraft(background: .video(url, durationMs: 12_000, poster: Self.jpeg(width: 108, height: 192)),
                                     layers: [], audience: .friends)
        let upload = try SocialAPI.storyUpload(draft)
        let fields = Dictionary(uniqueKeysWithValues: upload.fields)
        #expect(fields["background"] == "video")
        #expect(fields["durationMs"] == "12000")
        #expect(fields["width"] == "108")
        #expect(fields["height"] == "192")
        #expect(upload.files.map(\.name) == ["media", "poster"])
        let media = upload.files[0]
        #expect(media.mime == "video/mp4")
        if case .file(let source) = media.source { #expect(source == url) } else { Issue.record("Video má jít ze souboru.") }
        #expect(upload.files[1].mime == "image/jpeg")
    }

    @Test func unsupportedLayerSkipped() throws {
        var unsupported = Self.textLayer(id: "x")
        unsupported.content = .unsupported("match")
        #expect(unsupported.uploadJSON == nil)
        let draft = SocialStoryDraft(background: .gradient("ocean"), layers: [Self.textLayer(id: "a"), unsupported], audience: .friends)
        let fields = try Self.fields(draft)
        let layers = try Self.layersJSON(fields)
        #expect(layers.map { $0["id"] as? String } == ["a"])
    }

    @Test func unreadablePosterThrows() {
        let draft = SocialStoryDraft(background: .video(URL(fileURLWithPath: "/tmp/x.mp4"), durationMs: 5000, poster: Data([1, 2, 3])),
                                     layers: [], audience: .friends)
        #expect(throws: APIError.self) { try SocialAPI.storyUpload(draft) }
    }

    private static func layer(_ content: SocialStoryLayer.Content, id: String = "l") -> SocialStoryLayer {
        SocialStoryLayer(id: id, x: 0.5, y: 0.5, scale: 1, rotation: 0, z: 0, variant: .translucent, content: content)
    }

    private static let card = SocialMatchCard(
        id: nil, title: "Finále", mode: "501", playedAt: nil, scoreLabel: "3:1",
        players: [.init(name: "Anna", score: 3, average: 55.5, winner: true),
                  .init(name: "Petr", score: 1, average: 48, winner: false)],
        highestCheckout: 120, oneEighties: 2)

    private static func achievement(_ source: SocialAchievement.Source) -> SocialAchievement {
        SocialAchievement(source: source, key: "k", title: "Titul", detail: nil, value: "180", date: nil, careerId: nil)
    }

    @Test func dartiqoUploadShapes() throws {
        let match = try #require(Self.layer(.match(Self.card)).uploadJSON)
        #expect(match["type"] as? String == "match")
        let matchData = try #require(match["data"] as? [String: Any])
        #expect((matchData["players"] as? [Any])?.count == 2)
        #expect(matchData["title"] as? String == "Finále")
        #expect((match["style"] as? [String: Any])?["variant"] as? String == "translucent")

        let record = try #require(Self.layer(.record(Self.achievement(.record))).uploadJSON)
        #expect(record["type"] as? String == "record")
        #expect((record["data"] as? [String: Any])?["source"] as? String == "record")
        #expect((record["style"] as? [String: Any])?["variant"] as? String == "translucent")

        let achievement = try #require(Self.layer(.achievement(Self.achievement(.career))).uploadJSON)
        #expect(achievement["type"] as? String == "achievement")
        #expect((achievement["data"] as? [String: Any])?["source"] as? String == "career")
        #expect((achievement["style"] as? [String: Any])?["variant"] as? String == "translucent")
    }

    @Test func emojiHasNoVariant() throws {
        let json = try #require(Self.layer(.emoji("🎯")).uploadJSON)
        let style = try #require(json["style"] as? [String: Any])
        #expect(style["variant"] == nil)
        #expect(style.isEmpty)
    }

    @Test func isDartiqoFlags() {
        let dartiqo: [SocialStoryLayer.Content] = [.match(Self.card), .achievement(Self.achievement(.training)),
                                                    .record(Self.achievement(.record)), .playWithMe]
        for content in dartiqo { #expect(Self.layer(content).isDartiqo) }
        let others: [SocialStoryLayer.Content] = [.hashtag("a"), .emoji("🎯"), .mention(username: "u", publicId: "p"),
                                                   .time(.now), .location(SocialLocation(name: "x", lat: nil, lng: nil)),
                                                   .unsupported("zzz")]
        for content in others { #expect(!Self.layer(content).isDartiqo) }

        #expect(!Self.textLayer().hasVariant)
        #expect(!Self.layer(.emoji("🎯")).hasVariant)
        #expect(Self.layer(.hashtag("a")).hasVariant)
        #expect(Self.layer(.match(Self.card)).hasVariant)
        #expect(Self.layer(.playWithMe).hasVariant)
    }
}
