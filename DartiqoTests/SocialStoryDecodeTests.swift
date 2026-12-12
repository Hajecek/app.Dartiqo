import Foundation
import Testing
@testable import Dartiqo

@MainActor struct SocialStoryDecodeTests {
    private static let author = #"{"publicId":"p1","username":"testik","first":"Test","last":"Ik","photo":null}"#

    private static func story(
        id: String = "s1", mine: Bool = false, audience: String = "everyone",
        background: String = #"{"kind":"gradient","gradient":"dusk","hasPoster":false,"mediaUrl":null,"posterUrl":null}"#,
        layers: String = "[]", expiresAt: String = "2026-12-12T10:00:00Z", extra: String = ""
    ) -> String {
        """
        {"id":"\(id)","author":\(author),"mine":\(mine),"createdAt":"2026-12-11T10:00:00Z","expiresAt":"\(expiresAt)",
        "audience":"\(audience)","background":\(background),"layers":\(layers),"seen":false\(extra)}
        """
    }

    private static func layer(type: String, style: String = "{}", data: String = "{}") -> String {
        #"{"id":"l-\#(type)","type":"\#(type)","v":1,"x":0.5,"y":0.5,"scale":1,"rotation":0,"z":1,"style":\#(style),"data":\#(data)}"#
    }

    private static func decode(_ json: String) throws -> SocialStory {
        try JSONDecoder().decode(SocialStory.self, from: Data(json.utf8))
    }

    @Test func trayDecodes() throws {
        let text = Self.layer(type: "text",
                              style: ##"{"font":"bold","color":"#FFCC00","background":"translucent","align":"left","size":64,"width":800}"##,
                              data: #"{"text":"Ahoj"}"#)
        let mention = Self.layer(type: "mention", style: #"{"variant":"dark"}"#, data: #"{"username":"pepa","publicId":"p2"}"#)
        let json = """
        {"ok":true,"authors":[
        {"author":\(Self.author),"stories":[\(Self.story(layers: "[\(text),\(mention)]"))],"allSeen":false,"latestAt":"2026-12-11T10:00:00Z"},
        {"author":{"publicId":"p2","username":"pepa","first":"","last":"","photo":null},"stories":[\(Self.story(id: "s2"))],"allSeen":true,"latestAt":"2026-12-11T09:00:00Z"}
        ]}
        """
        let authors = try JSONDecoder().decode(SocialStoryTrayResponse.self, from: Data(json.utf8)).authors
        #expect(authors.count == 2)
        #expect(authors[0].id == "p1")
        #expect(authors[1].allSeen)
        let story = authors[0].stories[0]
        #expect(story.background.kind == .gradient)
        #expect(story.background.gradient == "dusk")
        #expect(story.layers[0].content == .text(SocialStoryText(text: "Ahoj", font: .bold, color: "#FFCC00", background: .translucent, align: .left, size: 64, width: 800)))
        #expect(story.layers[1].content == .mention(username: "pepa", publicId: "p2"))
        #expect(story.layers[1].variant == .dark)
    }

    /// Jedna Story s novým druhem pozadí, novým publikem nebo bez `hasPoster` nesmí shodit celou řadu.
    @Test func badStoryKeepsRestOfTray() throws {
        let newKind = Self.story(id: "bad1", background: #"{"kind":"hologram","hasPoster":false}"#)
        let newAudience = Self.story(id: "bad2", audience: "galaxy")
        let noPoster = Self.story(id: "bad3", background: #"{"kind":"video","mediaUrl":"/v.mp4"}"#)
        let json = """
        {"ok":true,"authors":[
        {"author":\(Self.author),"stories":[\(newKind),\(Self.story(id: "ok1")),\(newAudience)],"allSeen":false,"latestAt":"2026-12-11T10:00:00Z"},
        {"author":{"publicId":"p2","username":"pepa","first":"","last":"","photo":null},"stories":[\(noPoster)],"allSeen":false,"latestAt":"2026-12-11T09:00:00Z"},
        {"author":{"publicId":"p3","username":"jana","first":"","last":"","photo":null},"stories":[\(Self.story(id: "ok3"))],"allSeen":false,"latestAt":"2026-12-11T08:00:00Z"}
        ]}
        """
        let authors = try JSONDecoder().decode(SocialStoryTrayResponse.self, from: Data(json.utf8)).authors
        // Autor p2 bez jediné čitelné Story z řady vypadne.
        #expect(authors.map(\.id) == ["p1", "p3"])
        #expect(authors[0].stories.map(\.id) == ["ok1"])
        #expect(authors[1].stories.map(\.id) == ["ok3"])
    }

    /// Poškozený záznam autora (chybí `author` nebo `latestAt`) zahodí jen jeho.
    @Test func badAuthorKeepsOtherAuthors() throws {
        let json = """
        {"ok":true,"authors":[
        {"stories":[\(Self.story(id: "x1"))],"allSeen":false,"latestAt":"2026-12-11T10:00:00Z"},
        {"author":\(Self.author),"stories":[\(Self.story(id: "ok1"))],"allSeen":false,"latestAt":"2026-12-11T10:00:00Z"},
        {"author":{"publicId":"p2","username":"pepa","first":"","last":"","photo":null},"stories":"nope","allSeen":false},
        42
        ]}
        """
        let authors = try JSONDecoder().decode(SocialStoryTrayResponse.self, from: Data(json.utf8)).authors
        #expect(authors.map(\.id) == ["p1"])
        #expect(authors[0].stories.map(\.id) == ["ok1"])
    }

    @Test func unknownLayerIsSkipped() throws {
        let layers = [
            Self.layer(type: "bingo", style: "[]", data: #"{"a":1}"#),
            Self.layer(type: "match", style: "[]", data: "[]"),
            Self.layer(type: "emoji", style: "[]", data: #"{"emoji":"🎯"}"#),
        ].joined(separator: ",")
        let story = try Self.decode(Self.story(layers: "[\(layers)]"))
        #expect(story.layers.count == 3)
        #expect(story.layers[0].content == .unsupported("bingo"))
        #expect(story.layers[1].content == .unsupported("match"))
        #expect(story.layers[2].content == .emoji("🎯"))
    }

    @Test func brokenLayerKeepsStory() throws {
        let layers = [
            Self.layer(type: "text", style: #"{"font":"bold"}"#, data: "{}"),
            Self.layer(type: "hashtag", data: #"{"tag":"darts"}"#),
        ].joined(separator: ",")
        let story = try Self.decode(Self.story(layers: "[\(layers)]"))
        #expect(story.layers.map(\.content) == [.unsupported("text"), .hashtag("darts")])
    }

    @Test func layerWithoutObjectsOrWithGarbage() throws {
        // chybějící style/data, jiný typ než objekt, vrstva bez typu
        let layers = [
            #"{"id":"a","type":"playWithMe","x":0.2,"y":0.3,"scale":9,"rotation":0.5,"z":2}"#,
            #"{"id":"b","type":"location","style":"x","data":{"name":"Klub","lat":50.1,"lng":14.4}}"#,
            #"{"id":"c","type":"time","data":{"at":"2026-12-11T18:30:00Z"},"style":{"variant":"neon"}}"#,
            #"{"nonsense":true}"#,
        ].joined(separator: ",")
        let story = try Self.decode(Self.story(layers: "[\(layers)]"))
        #expect(story.layers.count == 3)
        #expect(story.layers[0].content == .playWithMe)
        #expect(story.layers[0].scale == 4)
        #expect(story.layers[1].content == .location(SocialLocation(name: "Klub", lat: 50.1, lng: 14.4)))
        #expect(story.layers[2].content == .time(SocialDate.parse("2026-12-11T18:30:00Z")))
        #expect(story.layers[2].variant == .light)
    }

    @Test func unknownTextStylesFallBack() throws {
        let layer = Self.layer(type: "text", style: ##"{"font":"comic","color":"#FFFFFF","background":"x","align":"y","size":40,"width":500}"##, data: #"{"text":"Hej"}"#)
        let story = try Self.decode(Self.story(layers: "[\(layer)]"))
        #expect(story.layers[0].content == .text(SocialStoryText(text: "Hej", font: .classic, color: "#FFFFFF", background: .none, align: .center, size: 40, width: 500)))
    }

    @Test func durationAndExpiry() throws {
        func video(_ ms: String) -> String {
            #"{"kind":"video","width":1080,"height":1920,"hasPoster":true,"mediaUrl":"m","posterUrl":"p"\#(ms)}"#
        }
        let nine = try Self.decode(Self.story(background: video(#","durationMs":9000"#)))
        let forty = try Self.decode(Self.story(background: video(#","durationMs":40000"#)))
        let none = try Self.decode(Self.story(background: video("")))
        let photo = try Self.decode(Self.story(background: #"{"kind":"photo","width":1080,"height":1920,"hasPoster":false,"mediaUrl":"m"}"#))
        #expect(nine.durationSeconds == 9)
        #expect(forty.durationSeconds == 15)
        #expect(none.durationSeconds == 5)
        #expect(photo.durationSeconds == 5)

        let expires = SocialDate.parse(photo.expiresAt)
        #expect(photo.isExpired(expires))
        #expect(!photo.isExpired(expires.addingTimeInterval(-1)))
        #expect(photo.expires == expires)
    }

    @Test func mineHasViewCount() throws {
        let mine = try Self.decode(Self.story(mine: true, audience: "friends", extra: #","viewCount":3,"myReaction":"🔥""#))
        #expect(mine.mine)
        #expect(mine.viewCount == 3)
        #expect(mine.audience == .friends)
        #expect(mine.myReaction == "🔥")
        let other = try Self.decode(Self.story())
        #expect(other.viewCount == nil)
        #expect(other.myReaction == nil)
    }

    @Test func viewersDecode() throws {
        let json = #"{"ok":true,"viewers":[{"author":\#(Self.author),"viewedAt":"2026-12-11T11:00:00Z","reaction":"👍"}]}"#
        let viewers = try JSONDecoder().decode(SocialStoryViewers.self, from: Data(json.utf8)).viewers
        #expect(viewers.count == 1)
        #expect(viewers[0].id == "p1")
        #expect(viewers[0].reaction == "👍")
    }

    @Test func decodesDartiqoStickers() throws {
        let match = Self.layer(type: "match", style: #"{"variant":"dark"}"#, data: """
        {"title":"Finále","mode":"501","scoreLabel":"3:1","oneEighties":2,"highestCheckout":120,
        "players":[{"name":"Anna","score":3,"average":55.5,"winner":true},{"name":"Petr","score":1,"average":48.0,"winner":false}]}
        """)
        let achievement = Self.layer(type: "achievement", data: #"{"source":"training","key":"k1","title":"Perfektní kolo","value":"180"}"#)
        let record = Self.layer(type: "record", data: #"{"source":"record","key":"r1","title":"Nový rekord","detail":"Nejvyšší zavření","value":"170"}"#)
        let story = try Self.decode(Self.story(layers: "[\(match),\(achievement),\(record)]"))
        #expect(story.layers.count == 3)
        guard case .match(let card) = story.layers[0].content else { Issue.record("match"); return }
        #expect(card.title == "Finále")
        #expect(card.players.count == 2)
        #expect(card.players[0].name == "Anna")
        #expect(card.players[0].winner)
        #expect(card.highestCheckout == 120)
        #expect(story.layers[0].variant == .dark)
        guard case .achievement(let a) = story.layers[1].content else { Issue.record("achievement"); return }
        #expect(a.source == .training)
        #expect(a.title == "Perfektní kolo")
        #expect(a.value == "180")
        guard case .record(let r) = story.layers[2].content else { Issue.record("record"); return }
        #expect(r.source == .record)
        #expect(r.detail == "Nejvyšší zavření")
    }

    @Test func badDartiqoDataIsUnsupported() throws {
        let match = Self.layer(type: "match", data: #"{"players":5}"#)
        let achievement = Self.layer(type: "achievement", data: #"{"source":"nope"}"#)
        let record = Self.layer(type: "record", data: "[]")
        let hashtag = Self.layer(type: "hashtag", data: #"{"tag":"darts"}"#)
        let story = try Self.decode(Self.story(layers: "[\(match),\(achievement),\(record),\(hashtag)]"))
        #expect(story.layers.count == 4)
        #expect(story.layers[0].content == .unsupported("match"))
        #expect(story.layers[1].content == .unsupported("achievement"))
        #expect(story.layers[2].content == .unsupported("record"))
        #expect(story.layers[3].content == .hashtag("darts"))
    }

    @Test func mismatchedSourcesAreUnsupported() throws {
        let achievementAsRecord = Self.layer(type: "achievement", data: #"{"source":"record","key":"k","title":"T"}"#)
        let recordAsTraining = Self.layer(type: "record", data: #"{"source":"training","key":"k","title":"T"}"#)
        let career = Self.layer(type: "achievement", data: #"{"source":"career","key":"k","title":"T"}"#)
        let story = try Self.decode(Self.story(layers: "[\(achievementAsRecord),\(recordAsTraining),\(career)]"))
        #expect(story.layers[0].content == .unsupported("achievement"))
        #expect(story.layers[1].content == .unsupported("record"))
        guard case .achievement = story.layers[2].content else { Issue.record("career"); return }
    }

    @Test func badPlayersWithValidSiblingsIsUnsupported() throws {
        let match = Self.layer(type: "match", data: #"{"title":"Finále","mode":"501","scoreLabel":"3:1","oneEighties":2,"players":5}"#)
        let story = try Self.decode(Self.story(layers: "[\(match)]"))
        #expect(story.layers[0].content == .unsupported("match"))
    }
}
