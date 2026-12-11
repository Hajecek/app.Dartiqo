import SwiftUI

/// Jeden druh příspěvku, jak ho ukazuje panel „Co přidáš?“.
struct SocialPostTypeInfo: Identifiable {
    let kind: SocialPostKind
    let title: String
    let subtitle: String
    /// SF Symbol.
    let icon: String
    let tint: Color
    var id: String { kind.rawValue }
}

/// Registr druhů příspěvků: co jde vytvořit a jak vypadá obsah karty.
enum SocialPostTypes {
    /// Typy, které jdou teď vytvořit, v pořadí na panelu.
    static let creatable: [SocialPostTypeInfo] = [
        SocialPostTypeInfo(kind: .post, title: "Příspěvek", subtitle: "Text, fotky a videa", icon: "square.and.pencil", tint: Theme.brand),
        SocialPostTypeInfo(kind: .poll, title: "Anketa", subtitle: "Zeptej se ostatních", icon: "chart.bar.xaxis", tint: Theme.sky),
        SocialPostTypeInfo(kind: .match, title: "Zápas", subtitle: "Pochlub se výsledkem", icon: "target", tint: Theme.positive)
    ]

    static func info(_ kind: SocialPostKind) -> SocialPostTypeInfo? {
        creatable.first { $0.kind == kind }
    }

    /// Obsah karty ve feedu podle druhu (bez rámu s autorem a akcemi).
    /// Ve fázi 1 vrací dnešní obsah karet; Task 12 sem přidá kartu `post` a `unknown`.
    @MainActor @ViewBuilder static func content(for post: SocialPost) -> some View {
        content(for: post, onDoubleTap: nil, onVote: { _ in }, pollChanging: .constant(false), pollVoters: .constant(false))
    }

    /// Obsah karty i s napojením na kartu: dvojklik na médium dá lajk, anketa hlasuje
    /// a z menu ⋯ přepíná změnu hlasu a seznam hlasujících.
    @MainActor @ViewBuilder static func content(
        for post: SocialPost,
        onDoubleTap: (() -> Void)?,
        onVote: @escaping ([Int]) -> Void,
        pollChanging: Binding<Bool>,
        pollVoters: Binding<Bool>
    ) -> some View {
        switch post.kind {
        case .text, .post:
            EmptyView()
        case .unknown:
            // Karta „Aktualizuj Dartiqo“ přijde v Tasku 12.
            EmptyView()
        case .photo:
            SocialPhotoView(postID: post.id, size: post.photo, onDoubleTap: onDoubleTap)
        case .moment:
            if let moment = post.moment {
                SocialMomentView(postID: post.id, moment: moment, onDoubleTap: onDoubleTap)
            }
        case .match:
            if let match = post.match {
                SocialMatchCardView(match: match)
            }
        case .poll:
            if let poll = post.poll {
                SocialPollView(postID: post.id, poll: poll, onVote: onVote, changing: pollChanging, showVoters: pollVoters)
            }
        }
    }
}

extension SocialComposerView.Start {
    /// Čím composer začne pro druh vybraný na panelu (nil = prázdný composer).
    /// Příspěvek zatím otevře dnešní composer bez přílohy, vlastní formulář přijde v Tasku 9.
    init?(kind: SocialPostKind) {
        switch kind {
        case .photo: self = .photo
        case .moment: self = .moment
        case .match: self = .match
        case .poll: self = .poll
        case .text, .post, .unknown: return nil
        }
    }
}
