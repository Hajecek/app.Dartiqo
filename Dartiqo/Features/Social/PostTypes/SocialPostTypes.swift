import SwiftUI

/// Jeden druh příspěvku, jak ho ukazuje pruh druhů v composeru.
struct SocialPostTypeInfo: Identifiable {
    let kind: SocialPostKind
    let title: String
    let subtitle: String
    /// SF Symbol.
    let icon: String
    let tint: Color
    var id: String { kind.rawValue }
}

/// Akce karty „Hledám soupeře“ v jednom balíčku, ať `content(for:)` nemá desítku parametrů.
struct SocialOpponentHandlers {
    var onOffer: () async -> Bool = { true }
    var onWithdraw: () async -> Bool = { true }
    var onShowApplicants: () -> Void = {}
    var onPlay: () async -> Bool = { true }
    var onJoinLobby: (String) async -> Bool = { _ in true }
    var onProfile: (SocialAuthor) -> Void = { _ in }
}

/// Registr druhů příspěvků: co jde vytvořit a jak vypadá obsah karty.
enum SocialPostTypes {
    /// Typy, které jdou teď vytvořit, v pořadí na panelu.
    static let creatable: [SocialPostTypeInfo] = [
        SocialPostTypeInfo(kind: .post, title: "Příspěvek", subtitle: "Text, fotky a videa", icon: "square.and.pencil", tint: Theme.brand),
        SocialPostTypeInfo(kind: .poll, title: "Anketa", subtitle: "Zeptej se ostatních", icon: "chart.bar.xaxis", tint: Theme.sky),
        SocialPostTypeInfo(kind: .quiz, title: "Kvíz", subtitle: "Kdo ví správnou odpověď?", icon: "questionmark.bubble.fill", tint: Theme.quiz),
        SocialPostTypeInfo(kind: .thisOrThat, title: "This or That", subtitle: "Vyber si jedno ze dvou", icon: "rectangle.split.2x1.fill", tint: Theme.thisOrThat),
        SocialPostTypeInfo(kind: .challenge, title: "Výzva", subtitle: "Kdo dá víc?", icon: "flag.checkered", tint: Theme.challenge),
        SocialPostTypeInfo(kind: .findOpponent, title: "Hledám soupeře", subtitle: "Najdi si s kým hrát", icon: "person.2.fill", tint: Theme.opponent),
        SocialPostTypeInfo(kind: .match, title: "Zápas", subtitle: "Pochlub se výsledkem", icon: "target", tint: Theme.positive),
        SocialPostTypeInfo(kind: .achievement, title: "Úspěch", subtitle: "Pochlub se trofejí", icon: "trophy.fill", tint: Theme.achievement)
    ]

    static func info(_ kind: SocialPostKind) -> SocialPostTypeInfo? {
        creatable.first { $0.kind == kind }
    }

    /// Obsah karty ve feedu podle druhu (bez rámu s autorem a akcemi).
    @MainActor @ViewBuilder static func content(for post: SocialPost) -> some View {
        content(for: post, onDoubleTap: nil, onVote: { _ in }, pollChanging: .constant(false), pollVoters: .constant(false))
    }

    /// Obsah karty i s napojením na kartu: dvojklik na médium dá lajk, anketa hlasuje
    /// a z menu ⋯ přepíná změnu hlasu a seznam hlasujících.
    @MainActor @ViewBuilder static func content(
        for post: SocialPost,
        onDoubleTap: ((CGPoint) -> Void)?,
        onVote: @escaping ([Int]) async -> Void,
        pollChanging: Binding<Bool>,
        pollVoters: Binding<Bool>,
        onJoin: @escaping () async -> Bool = { true },
        onShowBoard: @escaping () -> Void = {},
        opponent: SocialOpponentHandlers = SocialOpponentHandlers()
    ) -> some View {
        switch post.kind {
        case .text:
            EmptyView()
        case .achievement:
            if let achievement = post.achievement {
                SocialAchievementCard(achievement: achievement)
            }
        case .duel:
            if let duel = post.duel {
                SocialDuelPostCard(duel: duel)
            }
        case .tournament:
            if let share = post.tournament {
                SocialChatTournamentCard(share: share, fullWidth: true)
            }
        case .fantasy:
            if let card = post.fantasy {
                FantasyShareCardView(card: card)
            }
        case .post:
            if let media = post.media, !media.isEmpty {
                SocialPostMediaCarousel(postID: post.id, media: media, onDoubleTap: onDoubleTap)
            }
        case .unknown:
            SocialUnknownCard()
        case .challenge:
            if let challenge = post.challenge {
                SocialChallengeCard(post: post, challenge: challenge, onJoin: onJoin, onShowBoard: onShowBoard)
            }
        case .findOpponent:
            if let search = post.opponent {
                SocialOpponentCard(
                    post: post, search: search, onOffer: opponent.onOffer, onWithdraw: opponent.onWithdraw,
                    onShowApplicants: opponent.onShowApplicants, onPlay: opponent.onPlay,
                    onJoinLobby: opponent.onJoinLobby, onProfile: opponent.onProfile
                )
            }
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
        case .quiz:
            if let poll = post.poll {
                SocialQuizCard(poll: poll, isMine: post.mine, onVote: onVote, postID: post.id, showVoters: pollVoters)
            }
        case .thisOrThat:
            if let poll = post.poll {
                SocialThisOrThatCard(postID: post.id, poll: poll, onVote: onVote, showVoters: pollVoters)
            }
        case .poll:
            if let poll = post.poll {
                SocialPollView(postID: post.id, poll: poll, onVote: onVote, changing: pollChanging, showVoters: pollVoters)
            }
        }
    }
}
