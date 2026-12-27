import SwiftUI

/// UI testy a ukázka: `-socialDemo` otevře hned po startu Social s ukázkovými daty, bez účtu a bez sítě (jen DEBUG).
/// `DARTIQO_SOCIAL_DEMO`: `feed` (výchozí), `tag` nebo `cards` (karty, které jen zapisují, co klepnutí spustilo).
enum SocialDemo {
    @MainActor static var screen: AnyView? {
        #if DEBUG
        guard ProcessInfo.processInfo.arguments.contains("-socialDemo") else { return nil }
        switch ProcessInfo.processInfo.environment["DARTIQO_SOCIAL_DEMO"] {
        case "tag": return AnyView(wrap(NavigationStack { SocialTagFeedView(tag: "liga", preview: SocialFeedPreviewData.filledModel()) }))
        case "cards": return AnyView(wrap(SocialDemoCards()))
        default:
            let columns = WideLayout.usesColumns
            let home = SocialHomeView(preview: SocialFeedPreviewData.filledModel(), columns: columns)
            return AnyView(wrap(Group { if columns { home } else { NavigationStack { home } } }))
        }
        #else
        return nil
        #endif
    }

    #if DEBUG
    private static func wrap(_ view: some View) -> some View {
        view.environment(SocialSwitch()).tint(Theme.brand).preferredColorScheme(.dark)
    }
    #endif
}

#if DEBUG
/// Karty bez feedu: každá akce se zapíše nahoru, ať test pozná, co klepnutí opravdu spustilo.
private struct SocialDemoCards: View {
    @State private var log: [String] = []

    private static let photo = SocialMedia(position: 0, type: .photo, width: 400, height: 300)
    private static let image = UIGraphicsImageRenderer(size: CGSize(width: 400, height: 300)).jpegData(withCompressionQuality: 0.8) {
        UIColor.systemTeal.setFill()
        $0.fill(CGRect(x: 0, y: 0, width: 400, height: 300))
    }

    private var posts: [SocialPost] {
        var poll = SocialFeedPreviewData.post(8, SocialMessagesPreviewData.petr, "Kdo vyhraje čtvrteční ligu?", ago: 60)
        poll.kind = .poll
        poll.poll = SocialPoll(
            options: [.init(id: 1, label: "Domácí", votes: 0), .init(id: 2, label: "Hosté", votes: 0)],
            voters: 0, myVotes: [], multiple: false, anonymous: false, changeable: true, closesAt: nil, closed: false
        )
        var rejected = SocialFeedPreviewData.post(7, SocialMessagesPreviewData.eva, "Tohle neprošlo kontrolou.", ago: 120, mine: true)
        rejected.moderation = SafetyModeration(state: .rejected)
        var photo = SocialFeedPreviewData.post(6, SocialMessagesPreviewData.jan, "Nové šipky", ago: 180)
        photo.kind = .post
        photo.media = [SocialDemoCards.photo]
        return [SocialFeedPreviewData.post(9, SocialMessagesPreviewData.anna, "Dnes padla první 180!", ago: 30), poll, rejected, photo]
    }

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 14) {
                ForEach(posts) { post in
                    let name = post.author.username
                    SocialPostCard(
                        post: post,
                        onLike: { _ in log.append("like \(name)") },
                        onUnlike: {}, onReact: { _ in }, onRepost: {}, onBookmark: {},
                        onVote: { log.append("vote \(name) \($0)") },
                        onComments: { log.append("comments \(name)") },
                        onReactions: {}, onDelete: {},
                        onAuthor: { log.append("author \(name)") },
                        onOpen: { log.append("open \(name)") }
                    )
                }
            }
            .padding(16)
            .frame(maxWidth: 700)
            .environment(\.socialLocalMedia, [0: Self.image])
        }
        .safeAreaInset(edge: .top) {
            Text(log.isEmpty ? "nic" : log.joined(separator: ", "))
                .font(.footnote.monospaced())
                .frame(maxWidth: .infinity)
                .padding(8)
                .background(.black)
                .accessibilityIdentifier("log")
                .onTapGesture { log = [] }
        }
        .background { SocialProfileBackground().ignoresSafeArea() }
    }
}
#endif
