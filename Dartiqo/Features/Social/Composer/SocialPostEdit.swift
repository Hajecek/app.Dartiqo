import Foundation

/// Úprava vlastního příspěvku: co smí autor změnit a co se pošle na server.
/// Posílají se jen změněná pole, která server v `editable` povolil.
nonisolated struct SocialPostEdit: Equatable {
    /// Nový text, nil = beze změny.
    var body: String?
    /// Nové místo: vnější nil = beze změny, `.some(nil)` = místo odebrat.
    var location: SocialLocation??
    var audience: SocialAudience?
    var comments: SocialCommentPolicy?

    var isEmpty: Bool { body == nil && location == nil && audience == nil && comments == nil }

    /// Pole, která jdou upravit (`body`, `location`, `audience`, `comments`).
    enum Field: String, CaseIterable {
        case body, location, audience, comments
    }

    static func editable(_ post: SocialPost) -> Set<Field> {
        Set((post.editable ?? []).compactMap(Field.init(rawValue:)))
    }

    /// Změny proti původnímu příspěvku. Pole mimo `editable` se nepošlou nikdy, i když se liší.
    static func changes(
        from post: SocialPost,
        body: String,
        location: SocialLocation?,
        audience: SocialAudience,
        comments: SocialCommentPolicy
    ) -> SocialPostEdit {
        let allowed = editable(post)
        var edit = SocialPostEdit()
        let text = body.trimmingCharacters(in: .whitespacesAndNewlines)
        if allowed.contains(.body), text != post.body {
            edit.body = text
        }
        if allowed.contains(.location), location != post.location {
            edit.location = .some(location)
        }
        if allowed.contains(.audience), audience != (post.audience ?? .everyone) {
            edit.audience = audience
        }
        if allowed.contains(.comments), comments != (post.commentPolicy ?? .everyone) {
            edit.comments = comments
        }
        return edit
    }

    /// Smí zůstat text prázdný? Jen když příspěvek má jiný obsah (média, zápas, Moment…).
    static func allowsEmptyBody(_ post: SocialPost) -> Bool {
        switch post.kind {
        case .text, .poll, .quiz, .thisOrThat, .challenge: false
        case .post: !(post.media ?? []).isEmpty
        case .photo, .moment, .match, .achievement, .findOpponent, .duel, .tournament, .fantasy, .unknown: true
        }
    }
}

extension Notification.Name {
    /// Upravený příspěvek (`object` je nový `SocialPost`): feed, profil i tagy ho nahradí.
    static let socialPostEdited = Notification.Name("SocialPostEdited")
}
