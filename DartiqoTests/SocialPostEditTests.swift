import Foundation
import Testing
@testable import Dartiqo

@MainActor struct SocialPostEditTests {
    private static func post(kind: SocialPostKind = .text, body: String = "Ahoj", editable: [String]? = ["body", "location", "audience", "comments"]) -> SocialPost {
        var post = SocialPost(
            id: "p", cursor: 1, kind: kind, body: body, createdAt: "2026-12-11T10:00:00Z",
            author: SocialAuthor(publicId: "a", username: "a", first: "", last: "", photo: nil),
            mine: true, hidden: false, likes: 0, comments: 0, liked: false
        )
        post.audience = .everyone
        post.commentPolicy = .everyone
        post.location = SocialLocation(name: "Brno", lat: nil, lng: nil)
        post.editable = editable
        return post
    }

    private static let brno = SocialLocation(name: "Brno", lat: nil, lng: nil)

    @Test func unchangedIsEmpty() {
        let edit = SocialPostEdit.changes(from: Self.post(), body: " Ahoj \n", location: Self.brno, audience: .everyone, comments: .everyone)
        #expect(edit.isEmpty)
    }

    @Test func onlyChangedFields() {
        let edit = SocialPostEdit.changes(from: Self.post(), body: "Ahoj #novy", location: Self.brno, audience: .friends, comments: .everyone)
        #expect(edit.body == "Ahoj #novy")
        #expect(edit.location == nil)
        #expect(edit.audience == .friends)
        #expect(edit.comments == nil)
    }

    @Test func removedLocationIsExplicitNull() {
        let edit = SocialPostEdit.changes(from: Self.post(), body: "Ahoj", location: nil, audience: .everyone, comments: .everyone)
        #expect(edit.location == .some(nil))
        let body = SocialAPI.editBody(body: edit.body, location: edit.location, audience: edit.audience, comments: edit.comments)
        #expect(body["location"] is NSNull)
        #expect(body.count == 1)
    }

    @Test func lockedFieldsNeverSent() {
        // Anketa s hlasy: text už nejde změnit.
        let poll = Self.post(kind: .poll, editable: ["location", "audience", "comments"])
        let edit = SocialPostEdit.changes(from: poll, body: "Jiná otázka", location: Self.brno, audience: .everyone, comments: .off)
        #expect(edit.body == nil)
        #expect(edit.comments == .off)

        let none = SocialPostEdit.changes(from: Self.post(editable: nil), body: "Jiný", location: nil, audience: .me, comments: .off)
        #expect(none.isEmpty)
    }

    @Test func emptyBodyOnlyWithOtherContent() {
        #expect(!SocialPostEdit.allowsEmptyBody(Self.post(kind: .text)))
        #expect(!SocialPostEdit.allowsEmptyBody(Self.post(kind: .poll)))
        #expect(!SocialPostEdit.allowsEmptyBody(Self.post(kind: .post)))
        var withMedia = Self.post(kind: .post)
        withMedia.media = [SocialMedia(position: 0, type: .photo)]
        #expect(SocialPostEdit.allowsEmptyBody(withMedia))
        #expect(SocialPostEdit.allowsEmptyBody(Self.post(kind: .match)))
    }
}
