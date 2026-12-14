import SwiftUI

/// Odkazy v textu příspěvku: `dartiqo-social://user/{publicId}` a `dartiqo-social://tag/{tag}`.
nonisolated enum SocialLink: Equatable {
    case user(String)
    case tag(String)

    static let scheme = "dartiqo-social"

    var url: URL? {
        var components = URLComponents()
        components.scheme = Self.scheme
        switch self {
        case .user(let publicId):
            components.host = "user"
            components.path = "/" + publicId
        case .tag(let tag):
            components.host = "tag"
            components.path = "/" + tag
        }
        return components.url
    }

    init?(_ url: URL) {
        guard url.scheme == Self.scheme, let components = URLComponents(url: url, resolvingAgainstBaseURL: false) else { return nil }
        let value = String(components.path.dropFirst())
        guard !value.isEmpty, !value.contains("/") else { return nil }
        switch components.host {
        case "user": self = .user(value)
        case "tag": self = .tag(value)
        default: return nil
        }
    }

    /// Přezdívky ze zmínek: otevřený profil má hned jméno v liště, než se načte.
    /// Plní je karta při zobrazení (ne při kreslení textu).
    @MainActor private static var handles: [String: String] = [:]

    @MainActor static func remember(_ mentions: [SocialMention]) {
        for mention in mentions { handles[mention.publicId] = mention.handle }
    }

    @MainActor static func handle(of publicId: String) -> String? { handles[publicId] }
}

/// Klepnutí na `@hráče` nebo `#tag` v textu karty: otevře profil nebo feed s tagem
/// ve stejné navigaci. Profil nebo tag, na kterém už jsem, se znovu neotevírá.
struct SocialLinkRouting: ViewModifier {
    var currentProfile: String? = nil
    var currentTag: String? = nil
    @State private var profile: SocialAuthor?
    @State private var tag: String?

    func body(content: Content) -> some View {
        content
            .environment(\.openURL, OpenURLAction { url in
                guard let link = SocialLink(url) else { return .systemAction }
                switch link {
                case .user(let publicId):
                    guard publicId != currentProfile else { return .handled }
                    profile = SocialAuthor(publicId: publicId, username: SocialLink.handle(of: publicId) ?? "", first: "", last: "", photo: nil)
                case .tag(let value):
                    guard value.lowercased() != currentTag?.lowercased() else { return .handled }
                    tag = value
                }
                return .handled
            })
            .navigationDestination(item: $profile) { author in
                SocialHomeView(tab: .profile, profileID: author.publicId, profileAuthor: author)
            }
            .navigationDestination(item: $tag) { tag in
                SocialTagFeedView(tag: tag)
            }
    }
}

extension View {
    func socialLinkRouting(profile: String? = nil, tag: String? = nil) -> some View {
        modifier(SocialLinkRouting(currentProfile: profile, currentTag: tag))
    }
}

/// Příspěvky s hashtagem, nebo uložené příspěvky: stejné karty jako feed, další stránka po dojetí na konec.
struct SocialTagFeedView: View {
    /// Hashtag; nil = uložené příspěvky.
    var tag: String?
    @ObservedObject private var account = DartiqoAccount.shared
    @State private var feed: SocialFeedModel
    @State private var commentsFor: SocialPost?
    @State private var reactionsFor: SocialPost?
    @State private var profileFor: SocialAuthor?
    /// Id upravovaného vlastního příspěvku.
    @State private var editingID: String?

    init(tag: String) {
        self.tag = tag
        _feed = State(initialValue: SocialFeedModel(source: .tag(tag)))
    }

    /// Uložené příspěvky (záložky), otevřené z lišty feedu.
    init(saved: Void = ()) {
        self.tag = nil
        _feed = State(initialValue: SocialFeedModel(source: .bookmarks))
    }

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 14) {
                if !feed.loaded {
                    ProgressView().tint(.white).padding(.top, 60)
                } else if feed.posts.isEmpty {
                    if let error = feed.error {
                        failure(error)
                    } else {
                        empty
                    }
                }
                ForEach(feed.posts) { post in
                    card(post)
                        .onAppear {
                            if post.id == feed.posts.last?.id { Task { await feed.loadMore() } }
                        }
                }
                if feed.loadingMore {
                    ProgressView().tint(.white).padding()
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 40)
            .animation(.snappy, value: feed.posts.map(\.id))
        }
        .scrollIndicators(.hidden)
        .refreshable { await feed.reload() }
        .background { SocialBackground().ignoresSafeArea() }
        .navigationTitle(tag.map { "#\($0)" } ?? "Uložené")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .task {
            guard !feed.loaded else { return }
            await feed.reload()
        }
        .socialLinkRouting(tag: tag)
        .navigationDestination(item: $profileFor) { author in
            SocialHomeView(tab: .profile, profileID: author.publicId, profileAuthor: author)
        }
        .navigationDestination(item: $editingID) { id in
            if let post = feed.posts.first(where: { $0.id == id }) {
                SocialComposerView(kind: post.kind, editing: post) { _ in }
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .socialPostEdited)) { note in
            guard let post = note.object as? SocialPost else { return }
            feed.replace(post)
        }
        .sheet(item: $commentsFor) { post in
            SocialCommentsView(post: post) { count in feed.setCommentCount(post.id, count) }
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .fullScreenCover(item: $reactionsFor) { post in
            SocialReactionsView(post: post)
        }
        // Domluvená online hra: místnost se otevře přes celou obrazovku.
        .socialOnlineCover(feed)
        .alert("Social", isPresented: Binding(get: { feed.error != nil && feed.loaded && !feed.posts.isEmpty }, set: { if !$0 { feed.error = nil } })) {
            Button("OK") { feed.error = nil }
        } message: {
            Text(feed.error ?? "")
        }
    }

    private func card(_ post: SocialPost) -> some View {
        SocialPostCard(
            post: post,
            onLike: { emoji in Task { await feed.like(post, emoji: emoji) } },
            onUnlike: { Task { await feed.unlike(post) } },
            onReact: { photo in
                guard let me else { return }
                Task { await feed.react(post, photo: photo, me: me) }
            },
            onRepost: { Task { await feed.toggleRepost(post) } },
            onBookmark: { Task { await feed.toggleBookmark(post) } },
            onVote: { options in await feed.vote(post, options: options) },
            onJoin: { await feed.joinChallenge(post) },
            onLeave: { await feed.leaveChallenge(post) },
            onProfile: { profileFor = $0 },
            onOffer: { await feed.offerOpponent(post) },
            onWithdrawOffer: { await feed.withdrawOpponent(post) },
            onCloseOffer: { await feed.closeOpponent(post) },
            onAcceptApplicant: { await feed.acceptOpponent(post, applicant: $0) },
            onPlayOpponent: { await feed.startOpponentLobby(post) },
            onJoinOpponentLobby: { await feed.joinOpponentLobby(post, code: $0) },
            onComments: { commentsFor = post },
            onReactions: { reactionsFor = post },
            onDelete: { Task { await feed.delete(post) } },
            onHide: post.mine ? nil : { Task { await feed.hide(post) } },
            onBlock: post.mine ? nil : {
                let author = post.author
                Task { if await SafetyCenter.shared.setBlocked(author, true) { withAnimation(.snappy) { feed.removeAuthor(author.publicId) } } }
            },
            onPrivacy: { audience, comments in Task { await feed.setPrivacy(post, audience: audience, comments: comments) } },
            onEdit: { editingID = post.id },
            onAuthor: { profileFor = post.author }
        )
    }

    private var me: SocialAuthor? {
        account.user.map { SocialAuthor(publicId: $0.publicId ?? "", username: $0.username, first: $0.first, last: $0.last, photo: $0.photo) }
    }

    private var empty: some View {
        VStack(spacing: 10) {
            Image(systemName: tag == nil ? "bookmark" : "number")
                .font(.system(size: 30, weight: .semibold))
                .foregroundStyle(Theme.brand)
            Text(tag.map { "Zatím žádné příspěvky s #\($0)" } ?? "Nic uloženého")
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
            if tag == nil {
                Text("Klepni na záložku u příspěvku a najdeš ho tady.")
                    .font(.system(size: 14, weight: .medium))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.white.opacity(0.6))
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 60)
    }

    private func failure(_ message: String) -> some View {
        VStack(spacing: 10) {
            Image(systemName: "wifi.exclamationmark")
                .font(.system(size: 30, weight: .semibold))
                .foregroundStyle(Theme.brand)
            Text("Nepodařilo se načíst")
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(.white)
            Text(message)
                .font(.system(size: 14, weight: .medium))
                .multilineTextAlignment(.center)
                .foregroundStyle(.white.opacity(0.6))
            Button("Zkusit znovu") { Task { await feed.reload() } }
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(.black)
                .padding(.horizontal, 18)
                .frame(height: 40)
                .background(Theme.brand, in: Capsule())
                .buttonStyle(.plain)
                .padding(.top, 4)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 60)
    }
}
