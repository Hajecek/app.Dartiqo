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

    @Test func replyAndEditedDecode() throws {
        let json = #"""
        {"id":"m2","cursor":8,"clientId":"x2","mine":false,"body":"Dobře","deleted":false,"createdAt":"2026-12-14T10:00:00Z",
         "edited":true,"replyTo":{"id":"m1","mine":true,"authorName":null,"body":"Jak se máš?","deleted":false}}
        """#
        let m = try JSONDecoder().decode(SocialMessage.self, from: Data(json.utf8))
        #expect(m.edited)
        #expect(m.replyTo?.id == "m1")
        #expect(m.replyTo?.mine == true)
        #expect(m.replyTo?.authorName == nil)
        #expect(m.replyTo?.body == "Jak se máš?")
        let deletedQuote = #"{"id":"m3","cursor":9,"clientId":"x3","mine":true,"body":"A","deleted":false,"createdAt":"2026-12-14T10:00:00Z","edited":false,"replyTo":{"id":"m1","mine":false,"authorName":"Anna","body":null,"deleted":true}}"#
        let d = try JSONDecoder().decode(SocialMessage.self, from: Data(deletedQuote.utf8))
        #expect(d.replyTo?.deleted == true)
        #expect(d.replyTo?.body == nil)
        #expect(d.replyTo?.authorName == "Anna")
    }

    /// Starší server: bez `edited`, `replyTo`, `changed` a `changedSince`.
    @Test func oldServerFieldsMissing() throws {
        let last = #"{"id":"m1","cursor":7,"clientId":"x","mine":true,"body":"Ahoj","deleted":false,"createdAt":"2026-12-14T10:00:00Z"}"#
        let json = #"{"ok":true,"conversation":\#(Self.conversation(last: last)),"messages":[\#(last)],"hasMore":false}"#
        let page = try JSONDecoder().decode(SocialAPI.MessagesPage.self, from: Data(json.utf8))
        #expect(page.messages[0].edited == false)
        #expect(page.messages[0].replyTo == nil)
        #expect(page.changed.isEmpty)
        #expect(page.changedSince == nil)
    }

    @Test func changedAndTokenDecode() throws {
        let last = #"{"id":"m1","cursor":7,"clientId":"x","mine":true,"body":null,"deleted":true,"createdAt":"2026-12-14T10:00:00Z","edited":false,"replyTo":null}"#
        let json = #"{"ok":true,"conversation":\#(Self.conversation(last: last)),"messages":[],"hasMore":false,"changed":[\#(last)],"changedSince":"t1765706400000"}"#
        let page = try JSONDecoder().decode(SocialAPI.MessagesPage.self, from: Data(json.utf8))
        #expect(page.changed.map(\.id) == ["m1"])
        #expect(page.changed[0].deleted)
        #expect(page.changedSince == "t1765706400000")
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

    /// Upravená a smazaná starší zpráva z `changed` nahradí načtenou, nenačtenou nepřidá.
    @Test func changedMessagesReplaceExisting() {
        let current = [SocialChatModel.ChatItem(message: msg("a", 1), status: .sent),
                       SocialChatModel.ChatItem(message: msg("b", 2), status: .sent)]
        var edited = msg("a", 1)
        edited.body = "opraveno"
        edited.edited = true
        var deleted = msg("b", 2)
        deleted.body = nil
        deleted.deleted = true
        let merged = SocialChatModel.merge(current, [msg("c", 3)], changed: [edited, deleted, msg("old", 0)])
        #expect(merged.map(\.message.id) == ["a", "b", "c"])
        #expect(merged[0].message.body == "opraveno")
        #expect(merged[0].message.edited)
        #expect(merged[1].message.deleted)
        #expect(merged[1].message.body == nil)
    }

    /// Opakovaný `changed` (překryv značky) nic nezdvojí a nic nerozbije.
    @Test func changedTwiceIsIdempotent() {
        var edited = msg("a", 1)
        edited.edited = true
        let once = SocialChatModel.merge([SocialChatModel.ChatItem(message: msg("a", 1), status: .sent)], [], changed: [edited])
        let twice = SocialChatModel.merge(once, [], changed: [edited])
        #expect(once == twice)
        #expect(twice.count == 1)
    }

    @Test func changedDoesNotTouchSendingMessage() {
        let pending = SocialChatModel.ChatItem(message: msg("local-c1", Int.max, client: "c1", mine: true), status: .sending)
        let merged = SocialChatModel.merge([pending], [], changed: [msg("local-c1", 5, client: "c1", mine: true)])
        #expect(merged == [pending])
    }

    /// Starší odpověď pollingu (nižší nebo žádná verze) nepřepíše novější lokální úpravu ani smazání.
    @Test func olderVersionDoesNotOverwriteNewer() {
        var local = msg("a", 1)
        local.body = "nové"
        local.edited = true
        local.updatedAt = "2026-12-15T08:00:05.000Z"
        var stale = msg("a", 1)
        stale.updatedAt = "2026-12-15T08:00:01.000Z"
        let unversioned = msg("a", 1)
        let current = [SocialChatModel.ChatItem(message: local, status: .sent)]
        #expect(SocialChatModel.merge(current, [], changed: [stale])[0].message.body == "nové")
        #expect(SocialChatModel.merge(current, [stale])[0].message.body == "nové")
        #expect(SocialChatModel.merge(current, [unversioned])[0].message.body == "nové")
        var newer = msg("a", 1)
        newer.body = "ještě novější"
        newer.updatedAt = "2026-12-15T08:00:09.000Z"
        #expect(SocialChatModel.merge(current, [], changed: [newer])[0].message.body == "ještě novější")
        var same = local
        same.body = "stejná verze"
        #expect(SocialChatModel.merge(current, [same])[0].message.body == "stejná verze")
    }

    @Test func versionNilSafety() {
        var versioned = msg("a", 1)
        versioned.updatedAt = "2026-12-15T08:00:00.000Z"
        #expect(SocialMessage.isSameOrNewer(versioned, than: msg("a", 1)))
        #expect(SocialMessage.isSameOrNewer(msg("a", 1), than: msg("a", 1)))
        #expect(!SocialMessage.isSameOrNewer(msg("a", 1), than: versioned))
        var deleted = msg("a", 1)
        deleted.updatedAt = SocialMessage.finalVersion
        #expect(!SocialMessage.isSameOrNewer(versioned, than: deleted))
    }

    @Test func updatedAtDecodes() throws {
        let json = #"{"id":"m1","cursor":7,"clientId":"x","mine":true,"body":"A","deleted":false,"createdAt":"2026-12-14T10:00:00Z","updatedAt":"2026-12-15T08:00:00.123Z"}"#
        #expect(try JSONDecoder().decode(SocialMessage.self, from: Data(json.utf8)).updatedAt == "2026-12-15T08:00:00.123Z")
    }

    @Test func hiddenForMeDecodes() throws {
        let json = #"{"id":"m1","cursor":7,"clientId":"x","mine":false,"body":null,"deleted":true,"createdAt":"2026-12-14T10:00:00Z","edited":false,"replyTo":null,"hiddenForMe":true,"updatedAt":"2026-12-15T08:00:00.123Z"}"#
        let m = try JSONDecoder().decode(SocialMessage.self, from: Data(json.utf8))
        #expect(m.hiddenForMe)
        #expect(m.body == nil)
        let old = #"{"id":"m1","cursor":7,"clientId":"x","mine":false,"body":"A","deleted":false,"createdAt":"2026-12-14T10:00:00Z"}"#
        #expect(try JSONDecoder().decode(SocialMessage.self, from: Data(old.utf8)).hiddenForMe == false)
    }

    /// Smazání jen pro mě: bublina zůstane jako zástupná, bez textu; pozdní odpověď s textem ji nevrátí.
    @Test func hiddenPlaceholderStaysAgainstStalePoll() {
        var original = msg("a", 1)
        original.edited = true
        original.replyTo = SocialReplyPreview(id: "z", mine: true, authorName: nil, body: "q", deleted: false)
        let placeholder = SocialChatModel.hiddenPlaceholder(original)
        #expect(placeholder.hiddenForMe)
        #expect(placeholder.body == nil)
        #expect(placeholder.replyTo == nil)
        #expect(!placeholder.edited)
        let current = [SocialChatModel.ChatItem(message: placeholder, status: .sent),
                       SocialChatModel.ChatItem(message: msg("b", 2), status: .sent)]
        let merged = SocialChatModel.merge(current, [original], changed: [original])
        #expect(merged.map(\.message.id) == ["a", "b"])
        #expect(merged[0].message.hiddenForMe)
        #expect(merged[0].message.body == nil)
        #expect(!SocialChatModel.canEdit(merged[0]))
    }

    /// Smazání z jiného zařízení přijde v `changed` a nahradí normální bublinu zástupnou.
    @Test func hiddenFromOtherDeviceReplaces() {
        var hidden = SocialChatModel.hiddenPlaceholder(msg("a", 1))
        hidden.updatedAt = "2026-12-15T08:00:00.123Z"
        let merged = SocialChatModel.merge([SocialChatModel.ChatItem(message: msg("a", 1), status: .sent)], [], changed: [hidden])
        #expect(merged[0].message.hiddenForMe)
        #expect(merged.count == 1)
    }

    @Test func canEditWithinFifteenMinutes() {
        let now = SocialDate.parse("2026-12-14T10:15:00Z")
        func item(_ created: String, mine: Bool = true, deleted: Bool = false, status: SocialChatModel.ChatItem.Status = .sent) -> SocialChatModel.ChatItem {
            var m = SocialMessage(id: "a", cursor: 1, clientId: "c", mine: mine, body: deleted ? nil : "t", deleted: deleted, createdAt: created)
            m.deleted = deleted
            return SocialChatModel.ChatItem(message: m, status: status)
        }
        #expect(SocialChatModel.canEdit(item("2026-12-14T10:00:00Z"), now: now))
        #expect(SocialChatModel.canEdit(item("2026-12-14T10:14:59Z"), now: now))
        #expect(!SocialChatModel.canEdit(item("2026-12-14T09:59:59Z"), now: now))
        #expect(!SocialChatModel.canEdit(item("2026-12-14T10:10:00Z", mine: false), now: now))
        #expect(!SocialChatModel.canEdit(item("2026-12-14T10:10:00Z", deleted: true), now: now))
        #expect(!SocialChatModel.canEdit(item("2026-12-14T10:10:00Z", status: .sending), now: now))
    }

    @Test func replyPreviewIsTrimmed() {
        var long = msg("a", 1)
        long.body = String(repeating: "x", count: 300)
        let p = SocialChatModel.preview(of: long, otherName: "Anna")
        #expect(p.body?.count == 140)
        #expect(p.authorName == "Anna")
        #expect(!p.mine)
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

    // MARK: Přílohy

    private static func message(kind: String, body: String, caption: String = "null", attachment: String) -> String {
        """
        {"id":"a1","cursor":20,"clientId":"ca","mine":false,"body":"\(body)","deleted":false,"createdAt":"2026-12-16T10:00:00Z",
        "kind":"\(kind)","caption":\(caption),"attachment":\(attachment)}
        """
    }

    @Test func photoAttachmentDecodes() throws {
        let json = Self.message(kind: "photo", body: "📷 Fotka", attachment: #"{"type":"photo","width":800,"height":600,"durationMs":null,"url":"/api/v1/social/messages/item/a1/media","thumbUrl":null}"#)
        let m = try JSONDecoder().decode(SocialMessage.self, from: Data(json.utf8))
        #expect(m.kind == .photo)
        guard case .photo(let media)? = m.attachment else { Issue.record("chybí fotka"); return }
        #expect(media.url.hasSuffix("/media"))
        #expect(abs(media.aspect - 4.0 / 3.0) < 0.001)
        // Bublina bez popisku nemá text (zástupný „📷 Fotka“ je jen pro starší aplikace).
        #expect(m.displayText == nil)
    }

    @Test func inviteAttachmentDecodesWithSummary() throws {
        let json = Self.message(kind: "invite", body: "🎯 Pozvánka", caption: #""Dáme?""#, attachment: #"{"inviteId":5,"matchId":"abc","status":"pending","kind":"classic","startingScore":501,"outRule":"double","legsToWin":3,"setsToWin":1,"format":"firstTo"}"#)
        let m = try JSONDecoder().decode(SocialMessage.self, from: Data(json.utf8))
        guard case .invite(let invite)? = m.attachment else { Issue.record("chybí pozvánka"); return }
        #expect(invite.status == .pending)
        #expect(invite.length == "First to 3 legy")
        #expect(invite.summary == "501 · Double out · First to 3 legy")
        #expect(m.displayText == "Dáme?")
    }

    @Test func inviteUnknownStatusIsExpired() throws {
        let json = Self.message(kind: "invite", body: "x", attachment: #"{"inviteId":5,"matchId":"abc","status":"weird","startingScore":301,"outRule":"master","legsToWin":2,"setsToWin":2,"format":"bestOf"}"#)
        let m = try JSONDecoder().decode(SocialMessage.self, from: Data(json.utf8))
        guard case .invite(let invite)? = m.attachment else { Issue.record("chybí pozvánka"); return }
        #expect(invite.status == .expired)
        #expect(invite.length == "Best of 3 sety · Best of 3 legy v setu")
    }

    @Test func achievementAndMatchDecode() throws {
        let ach = Self.message(kind: "achievement", body: "🏆 První 180", attachment: #"{"achievement":{"source":"training","key":"first-180","title":"První 180","detail":null,"value":null,"date":"2026-12-01"}}"#)
        let a = try JSONDecoder().decode(SocialMessage.self, from: Data(ach.utf8))
        if case .achievement(let value)? = a.attachment { #expect(value.title == "První 180") } else { Issue.record("chybí úspěch") }
        let match = Self.message(kind: "match", body: "🎯 501", attachment: #"{"match":{"title":"501","mode":"x01","scoreLabel":"3 : 1","players":[{"name":"A","score":3,"average":60.5,"winner":true},{"name":"B","score":1,"average":50,"winner":false}],"oneEighties":0}}"#)
        let m = try JSONDecoder().decode(SocialMessage.self, from: Data(match.utf8))
        if case .match(let card)? = m.attachment { #expect(card.players.count == 2) } else { Issue.record("chybí zápas") }
    }

    @Test func brokenOrUnknownAttachmentFallsBackToText() throws {
        let broken = Self.message(kind: "photo", body: "📷 Fotka", attachment: #"{"nonsense":true}"#)
        let b = try JSONDecoder().decode(SocialMessage.self, from: Data(broken.utf8))
        #expect(b.attachment == nil)
        #expect(b.displayText == "📷 Fotka")
        let future = Self.message(kind: "sticker", body: "🙂 Nálepka", attachment: #"{"id":1}"#)
        let f = try JSONDecoder().decode(SocialMessage.self, from: Data(future.utf8))
        #expect(f.displayText == "🙂 Nálepka")
    }

    @MainActor @Test func attachmentMessageCannotBeEdited() {
        var m = SocialMessage(id: "a", cursor: 1, clientId: "xa", mine: true, body: "📷 Fotka", deleted: false,
                              createdAt: SocialDate.iso(.now))
        m.kind = .photo
        #expect(!SocialChatModel.canEdit(SocialChatModel.ChatItem(message: m, status: .sent)))
    }
}
