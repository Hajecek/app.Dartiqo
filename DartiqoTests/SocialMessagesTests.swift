import Foundation
import Testing
@testable import Dartiqo

@MainActor struct SocialMessagesTests {
    private static let author = #"{"publicId":"p1","username":"testik","first":"Test","last":"Ik","photo":null}"#

    private static func conversation(state: String = "active", box: String = "inbox", last: String) -> String {
        """
        {"id":"c1","other":\(author),"state":"\(state)","box":"\(box)","outgoingRequest":false,"last":\(last),
        "unread":true,"muted":false,"otherLastReadCursor":null,"updatedAt":"2026-12-14T10:00:00Z"}
        """
    }

    @Test func pageWithDeletedLastMessage() throws {
        let last = #"{"id":"m1","cursor":7,"clientId":"x","mine":true,"body":null,"deleted":true,"createdAt":"2026-12-14T10:00:00Z"}"#
        let json = #"{"ok":true,"conversations":[\#(Self.conversation(last: last))],"nextCursor":null,"unread":1,"requests":0}"#
        let page = try JSONDecoder().decode(SocialAPI.ConversationsPage.self, from: Data(json.utf8))
        #expect(page.conversations.count == 1)
        #expect(page.conversations[0].last?.body == nil)
        #expect(page.conversations[0].last?.deleted == true)
        #expect(page.conversations[0].last?.cursor == 7)
        #expect(page.nextCursor == nil)
        #expect(page.unread == 1)
    }

    @Test func unknownStateAndBoxFallBack() throws {
        let json = Self.conversation(state: "archived", box: "spam", last: "null")
        let c = try JSONDecoder().decode(SocialConversation.self, from: Data(json.utf8))
        #expect(c.state == .active)
        #expect(c.box == .inbox)
        #expect(c.last == nil)
        let req = try JSONDecoder().decode(SocialConversation.self, from: Data(Self.conversation(state: "request", box: "requests", last: "null").utf8))
        #expect(req.state == .request)
        #expect(req.box == .requests)
    }

    @Test func messageReportBody() {
        let body = SocialAPI.reportBody("message", "m1", .spam, nil)
        #expect(body["targetType"] as? String == "message")
        #expect(body["targetId"] as? String == "m1")
    }
}
