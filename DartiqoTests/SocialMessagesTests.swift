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

// MARK: - Slučování zpráv v chatu

@MainActor struct SocialChatMergeTests {
    private func msg(_ id: String, _ cursor: Int, client: String = "", mine: Bool = false) -> SocialMessage {
        SocialMessage(id: id, cursor: cursor, clientId: client.isEmpty ? "x\(id)" : client, mine: mine,
                      body: "t\(id)", deleted: false, createdAt: "2026-12-14T10:00:00Z")
    }

    @Test func duplicateIdIsNotDoubled() {
        let current = [SocialChatModel.ChatItem(message: msg("a", 1), status: .sent)]
        let merged = SocialChatModel.merge(current, [msg("a", 1), msg("b", 2)])
        #expect(merged.map(\.message.id) == ["a", "b"])
    }

    @Test func sendingMessageIsReplacedByServerOne() {
        let pending = SocialChatModel.ChatItem(message: msg("local-c1", Int.max, client: "c1", mine: true), status: .sending)
        let merged = SocialChatModel.merge([pending], [msg("m9", 9, client: "c1", mine: true)])
        #expect(merged.count == 1)
        #expect(merged[0].message.id == "m9")
        #expect(merged[0].status == .sent)
    }

    @Test func olderBatchGoesToStart() {
        let current = [SocialChatModel.ChatItem(message: msg("c", 3), status: .sent)]
        let merged = SocialChatModel.merge(current, [msg("a", 1), msg("b", 2)])
        #expect(merged.map(\.message.id) == ["a", "b", "c"])
    }

    /// Prázdný chat se na konverzaci ptá jen každé třetí kolo pollingu, první kolo ne (ptal se `load()`).
    @Test func emptyChatDiscoveryIsThrottled() {
        let due = (0...9).filter { SocialChatModel.discoveryDue(round: $0) }
        #expect(due == [3, 6, 9])
    }

    @Test func failedMessageStaysAtEnd() {
        let failed = SocialChatModel.ChatItem(message: msg("local-c1", Int.max, client: "c1", mine: true), status: .failed)
        let merged = SocialChatModel.merge([failed], [msg("a", 1), msg("b", 2)])
        #expect(merged.map(\.message.id) == ["a", "b", "local-c1"])
        #expect(merged.last?.status == .failed)
    }
}

// MARK: - Slučování seznamu konverzací

struct SocialConversationMergeTests {
    private func conv(_ id: String, _ updated: String) -> SocialConversation {
        let json = """
        {"id":"\(id)","other":{"publicId":"p","username":"u","first":"A","last":"B","photo":null},"state":"active","box":"inbox",
        "outgoingRequest":false,"last":null,"unread":false,"muted":false,"otherLastReadCursor":null,"updatedAt":"\(updated)"}
        """
        return try! JSONDecoder().decode(SocialConversation.self, from: Data(json.utf8))
    }

    @Test func refreshKeepsLoadedOlderPage() {
        let current = [conv("a", "2026-12-14T10:00:00Z"), conv("b", "2026-12-14T09:00:00Z"), conv("c", "2026-12-13T10:00:00Z")]
        let page = [conv("a", "2026-12-14T10:00:00Z"), conv("b", "2026-12-14T09:00:00Z")]
        let merged = SocialMessagesModel.merge(current, page: page, hasMore: true)
        #expect(merged.map(\.id) == ["a", "b", "c"])
    }

    @Test func updatedRowMovesToTop() {
        let current = [conv("a", "2026-12-14T10:00:00Z"), conv("b", "2026-12-14T09:00:00Z"), conv("c", "2026-12-13T10:00:00Z")]
        let page = [conv("c", "2026-12-14T11:00:00Z"), conv("a", "2026-12-14T10:00:00Z")]
        let merged = SocialMessagesModel.merge(current, page: page, hasMore: true)
        #expect(merged.map(\.id) == ["c", "a", "b"])
    }

    @Test func rowRemovedFromServerDisappears() {
        let current = [conv("a", "2026-12-14T10:00:00Z"), conv("b", "2026-12-14T09:00:00Z"), conv("c", "2026-12-13T10:00:00Z")]
        let page = [conv("a", "2026-12-14T10:00:00Z"), conv("c", "2026-12-13T10:00:00Z")]
        let merged = SocialMessagesModel.merge(current, page: page, hasMore: true)
        #expect(merged.map(\.id) == ["a", "c"])
    }

    @Test func completePageReplacesEverything() {
        let current = [conv("a", "2026-12-14T10:00:00Z"), conv("z", "2026-12-01T10:00:00Z")]
        let merged = SocialMessagesModel.merge(current, page: [conv("a", "2026-12-14T10:00:00Z")], hasMore: false)
        #expect(merged.map(\.id) == ["a"])
    }

    /// Načtený řádek se stejným časem jako nejstarší řádek stránky (další stránka) zůstane.
    @Test func tieAtPageBoundaryKeepsLoadedRow() {
        let current = [conv("a", "2026-12-14T10:00:00Z"), conv("b", "2026-12-14T09:00:00Z"), conv("c", "2026-12-14T09:00:00Z")]
        let page = [conv("a", "2026-12-14T10:00:00Z"), conv("b", "2026-12-14T09:00:00Z")]
        let merged = SocialMessagesModel.merge(current, page: page, hasMore: true)
        #expect(merged.map(\.id) == ["a", "b", "c"])
    }
}

struct SocialChatPermissionTests {
    @Test func acceptedRequestUnlocksPendingSender() {
        #expect(SocialChatModel.unlocksOnActive(state: .active, reason: "pending"))
        #expect(SocialChatModel.unlocksOnActive(state: .active, reason: "declined"))
    }

    @Test func stillRequestStaysLocked() {
        #expect(!SocialChatModel.unlocksOnActive(state: .request, reason: "pending"))
    }

    @Test func otherReasonsStayLocked() {
        for reason in ["blocked", "private", "unavailable", "self", nil] as [String?] {
            #expect(!SocialChatModel.unlocksOnActive(state: .active, reason: reason))
        }
    }

    @Test func pendingAndDeclinedReasonText() {
        #expect(SocialChatModel.reasonText("pending") == "Počkej, až hráč žádost přijme.")
        #expect(SocialChatModel.reasonText("declined") == "Počkej, až hráč žádost přijme.")
        #expect(SocialChatModel.reasonText("unavailable") == "Tomuto hráči teď nelze psát.")
    }
}
