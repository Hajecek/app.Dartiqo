import SwiftUI
import Observation

// MARK: Model

/// Hlavička profilu (počty, sledování, bio) a záložka Odpovědi jednoho hráče.
@MainActor
@Observable
final class SocialProfileModel {
    let publicId: String
    private(set) var profile: SocialProfile?
    private(set) var error: String?
    private(set) var followBusy = false

    private(set) var replies: [SocialReply] = []
    private(set) var repliesLoaded = false
    private(set) var repliesLoadingMore = false
    private var repliesCursor: Int?

    init(publicId: String) {
        self.publicId = publicId
    }

    var canLoadMoreReplies: Bool { repliesCursor != nil && !repliesLoadingMore }

    func load() async {
        guard let api = SocialAPI() else { return }
        do {
            let fresh = try await api.profile(of: publicId)
            // Rozdělané sledování má přednost před starší odpovědí.
            guard !followBusy else { return }
            if fresh != profile { profile = fresh }
            error = nil
        } catch {
            if profile == nil { self.error = error.localizedDescription }
        }
    }

    func toggleFollow() async {
        guard let api = SocialAPI(), var current = profile, !current.mine, !followBusy else { return }
        let on = !current.isFollowing
        let before = current
        current.isFollowing = on
        current.followers = max(0, current.followers + (on ? 1 : -1))
        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { profile = current }
        followBusy = true
        defer { followBusy = false }
        do {
            let result = try await api.setFollow(publicId, on: on)
            current.isFollowing = result.isFollowing
            current.followers = result.followers
            profile = current
        } catch {
            withAnimation(.snappy) { profile = before }
        }
    }

    func saveBio(_ bio: String) async -> Bool {
        guard let api = SocialAPI() else { return false }
        do {
            let saved = try await api.saveBio(bio)
            profile?.bio = saved
            return true
        } catch {
            return false
        }
    }

    func reloadReplies() async {
        guard let api = SocialAPI() else { return }
        do {
            let page = try await api.replies(of: publicId, before: nil)
            replies = page.replies
            repliesCursor = page.nextCursor
        } catch {
            self.error = error.localizedDescription
        }
        repliesLoaded = true
    }

    func loadMoreReplies() async {
        guard let api = SocialAPI(), let cursor = repliesCursor, !repliesLoadingMore else { return }
        repliesLoadingMore = true
        defer { repliesLoadingMore = false }
        guard let page = try? await api.replies(of: publicId, before: cursor) else { return }
        let known = Set(replies.map(\.id))
        replies += page.replies.filter { !known.contains($0.id) }
        repliesCursor = page.nextCursor
    }

    /// Po návratu z vlákna: počet komentářů u příspěvku v odpovědích.
    func setCommentCount(_ postID: String, _ count: Int) {
        for index in replies.indices where replies[index].post.id == postID {
            replies[index].post.comments = count
        }
    }
}

/// Záložky profilu. Uložené vidí jen majitel.
enum SocialProfileSection: String, CaseIterable, Identifiable {
    case posts, reposts, replies, saved

    var id: Self { self }

    var title: String {
        switch self {
        case .posts: "Příspěvky"
        case .reposts: "Reposty"
        case .replies: "Odpovědi"
        case .saved: "Uložené"
        }
    }

    var icon: String {
        switch self {
        case .posts: "square.grid.2x2.fill"
        case .reposts: "arrow.2.squarepath"
        case .replies: "bubble.left.fill"
        case .saved: "bookmark.fill"
        }
    }
}

// MARK: Hlavička

/// Hlavička profilu: fotka, jméno, bio, počty a sledování (nebo úprava vlastního profilu).
struct SocialProfileHeader: View {
    var model: SocialProfileModel
    /// Záloha, než se načte profil ze serveru (jméno a fotka z feedu nebo z účtu).
    var fallback: SocialAuthor?
    var onEditBio: () -> Void

    @State private var followPulse = 0

    private var profile: SocialProfile? { model.profile }
    private var author: SocialAuthor? { profile?.author ?? fallback }

    var body: some View {
        VStack(spacing: 16) {
            identity
            if let profile {
                bio(profile)
                stats(profile)
                actions(profile)
            } else if let error = model.error {
                Text(error)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.white.opacity(0.55))
            } else {
                ProgressView().tint(.white).frame(height: 120)
            }
        }
        .padding(.horizontal, 18)
        .padding(.top, 22)
        .padding(.bottom, 18)
        .frame(maxWidth: .infinity)
        .background(SocialCardBackground())
        .overlay(alignment: .top) {
            // Žlutá záře za fotkou, v duchu karet zápasu.
            Circle()
                .fill(Theme.brand.opacity(0.16))
                .frame(width: 220, height: 220)
                .blur(radius: 70)
                .offset(y: -90)
                .allowsHitTesting(false)
        }
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
    }

    private var identity: some View {
        VStack(spacing: 10) {
            ZStack {
                Circle()
                    .strokeBorder(
                        AngularGradient(colors: [Theme.brand, Theme.brand.opacity(0.35), Theme.brand], center: .center),
                        lineWidth: 3
                    )
                    .frame(width: 104, height: 104)
                if let author {
                    SocialAvatar(author: author, size: 92)
                } else {
                    Circle().fill(.white.opacity(0.08)).frame(width: 92, height: 92)
                }
            }
            .shadow(color: Theme.brand.opacity(0.25), radius: 18)

            VStack(spacing: 4) {
                Text(author?.displayName ?? " ")
                    .font(.system(size: 24, weight: .black).width(.expanded))
                    .kerning(-0.8)
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                HStack(spacing: 6) {
                    Text("@\(author?.username ?? "")")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.5))
                    if profile?.privateProfile == true {
                        Image(systemName: "lock.fill")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(.white.opacity(0.5))
                            .accessibilityLabel("Soukromý profil")
                    }
                }
                if let profile, profile.followsMe || profile.friend {
                    HStack(spacing: 6) {
                        if profile.friend { tag("Kamarád", icon: "person.2.fill") }
                        if profile.followsMe { tag("Sleduje tě", icon: "arrow.uturn.left") }
                    }
                    .padding(.top, 4)
                }
            }
        }
    }

    private func tag(_ title: String, icon: String) -> some View {
        Label(title, systemImage: icon)
            .font(.system(size: 11, weight: .bold))
            .foregroundStyle(Theme.brand)
            .padding(.horizontal, 9)
            .padding(.vertical, 4)
            .background(Theme.brand.opacity(0.12), in: Capsule())
    }

    @ViewBuilder
    private func bio(_ profile: SocialProfile) -> some View {
        if !profile.bio.isEmpty {
            Text(profile.bio)
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(.white.opacity(0.85))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        } else if profile.mine {
            Button(action: onEditBio) {
                Label("Přidej pár slov o sobě", systemImage: "plus")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.5))
            }
            .buttonStyle(.plain)
        }
    }

    /// Čtyři počty. Sledující a sledované otevřou seznam.
    private func stats(_ profile: SocialProfile) -> some View {
        HStack(spacing: 8) {
            stat(profile.posts, "Příspěvky")
            followLink(profile, followers: true) { stat(profile.followers, "Sledující", tappable: true) }
            followLink(profile, followers: false) { stat(profile.following, profile.mine ? "Sleduji" : "Sleduje", tappable: true) }
            stat(profile.likes, "Lajky")
        }
    }

    @ViewBuilder
    private func followLink(_ profile: SocialProfile, followers: Bool, @ViewBuilder label: () -> some View) -> some View {
        if profile.private {
            label()
        } else {
            NavigationLink {
                SocialFollowListView(publicId: model.publicId, name: profile.author.displayName, mine: profile.mine, followers: followers)
            } label: {
                label()
            }
            .buttonStyle(SocialTileStyle())
        }
    }

    private func stat(_ value: Int, _ title: String, tappable: Bool = false) -> some View {
        VStack(spacing: 3) {
            Text(Self.count(value))
                .font(.system(size: 20, weight: .black).monospacedDigit())
                .foregroundStyle(.white)
                .contentTransition(.numericText(value: Double(value)))
            Text(title)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.white.opacity(0.5))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 62)
        .background(.black.opacity(0.25), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(.white.opacity(tappable ? 0.10 : 0.05))
        }
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private func actions(_ profile: SocialProfile) -> some View {
        if profile.mine {
            HStack(spacing: 10) {
                Button(action: onEditBio) {
                    Label("Upravit profil", systemImage: "pencil")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(SocialProfileButtonStyle(filled: false))
                NavigationLink {
                    SocialPrivacySettingsView()
                } label: {
                    Label("Soukromí", systemImage: "lock.shield")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(SocialProfileButtonStyle(filled: false))
            }
        } else {
            Button {
                followPulse += 1
                Task { await model.toggleFollow() }
            } label: {
                Label(profile.isFollowing ? "Sleduješ" : (profile.followsMe ? "Sledovat zpět" : "Sledovat"),
                      systemImage: profile.isFollowing ? "checkmark" : "plus")
                    .contentTransition(.symbolEffect(.replace))
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(SocialProfileButtonStyle(filled: !profile.isFollowing))
            .sensoryFeedback(.impact(weight: .medium), trigger: followPulse)
        }
    }

    /// 1 234 → „1 234“, 12 300 → „12,3 tis.“
    static func count(_ value: Int) -> String {
        guard value >= 10_000 else { return value.formatted(.number.locale(Locale(identifier: "cs_CZ"))) }
        let thousands = Double(value) / 1000
        return thousands.formatted(.number.precision(.fractionLength(0...1)).locale(Locale(identifier: "cs_CZ"))) + " tis."
    }
}

/// Hlavní tlačítko profilu: žluté (Sledovat), nebo tmavé s obrysem.
struct SocialProfileButtonStyle: ButtonStyle {
    var filled: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 15, weight: .bold))
            .foregroundStyle(filled ? .black : .white)
            .frame(height: 44)
            .background {
                if filled {
                    Capsule().fill(Theme.brand)
                        .shadow(color: Theme.brand.opacity(0.35), radius: 10, y: 2)
                } else {
                    Capsule().fill(.white.opacity(0.08))
                        .overlay(Capsule().strokeBorder(.white.opacity(0.12)))
                }
            }
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: configuration.isPressed)
            .animation(.spring(response: 0.35, dampingFraction: 0.8), value: filled)
    }
}

// MARK: Záložky

/// Příspěvky / Reposty / Odpovědi / Uložené: žlutý jezdec přejede na vybranou záložku.
struct SocialProfileSectionPicker: View {
    var sections: [SocialProfileSection]
    @Binding var selection: SocialProfileSection
    @Namespace private var slider

    var body: some View {
        HStack(spacing: 0) {
            ForEach(sections) { section in
                let selected = section == selection
                Button {
                    guard !selected else { return }
                    withAnimation(.spring(response: 0.38, dampingFraction: 0.82)) { selection = section }
                } label: {
                    VStack(spacing: 3) {
                        Image(systemName: section.icon)
                            .font(.system(size: 13, weight: .bold))
                        Text(section.title)
                            .font(.system(size: 12, weight: .bold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)
                    }
                    .foregroundStyle(selected ? .black : .white.opacity(0.6))
                    .frame(maxWidth: .infinity)
                    .frame(height: 48)
                    .background {
                        if selected {
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .fill(Theme.brand)
                                .shadow(color: Theme.brand.opacity(0.35), radius: 10, y: 2)
                                .matchedGeometryEffect(id: "section", in: slider)
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
        .padding(4)
        .glassEffect(.regular, in: .rect(cornerRadius: 22))
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(.white.opacity(0.08)))
        .sensoryFeedback(.selection, trigger: selection)
    }
}

// MARK: Odpovědi

/// Komentář hráče: nahoře příspěvek, na který odpovídal, pod ním jeho odpověď.
struct SocialReplyCard: View {
    var reply: SocialReply
    var onOpen: () -> Void

    var body: some View {
        Button(action: onOpen) {
            VStack(alignment: .leading, spacing: 0) {
                quote
                HStack(alignment: .top, spacing: 10) {
                    // Spojnice od citace k odpovědi.
                    VStack(spacing: 0) {
                        Rectangle()
                            .fill(.white.opacity(0.12))
                            .frame(width: 2, height: 14)
                        SocialAvatar(author: reply.comment.author, size: 34)
                    }
                    .frame(width: 34)
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 6) {
                            Text(reply.comment.author.displayName)
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(.white)
                                .lineLimit(1)
                            TimelineView(.periodic(from: .now, by: SocialDate.tick)) { context in
                                Text(SocialDate.relative(reply.comment.date, now: context.date))
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundStyle(.white.opacity(0.4))
                            }
                            if reply.comment.hidden {
                                Image(systemName: "eye.slash.fill")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundStyle(.white.opacity(0.4))
                                    .accessibilityLabel("Skrytý")
                            }
                        }
                        Text(reply.comment.body)
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(.white.opacity(0.9))
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.top, 14)
                    Spacer(minLength: 0)
                }
                .padding(.leading, 14)
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(SocialCardBackground())
        }
        .buttonStyle(SocialTileStyle())
        .accessibilityHint("Otevře komentáře")
    }

    /// Zmenšený příspěvek, na který hráč odpověděl.
    private var quote: some View {
        HStack(alignment: .top, spacing: 10) {
            SocialAvatar(author: reply.post.author, size: 26)
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 5) {
                    Text(reply.post.author.displayName)
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(.white.opacity(0.85))
                        .lineLimit(1)
                    Text("@\(reply.post.author.username)")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.white.opacity(0.4))
                        .lineLimit(1)
                }
                Text(snippet)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.white.opacity(0.6))
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
            }
            Spacer(minLength: 0)
            Image(systemName: kindIcon)
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(Theme.brand)
        }
        .padding(10)
        .background(.black.opacity(0.25), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(.white.opacity(0.06)))
    }

    private var snippet: String {
        let body = reply.post.body.trimmingCharacters(in: .whitespacesAndNewlines)
        if !body.isEmpty { return body }
        switch reply.post.kind {
        case .match: return "Výsledek zápasu"
        case .photo: return "Fotka"
        case .moment: return "Moment"
        case .poll: return "Anketa"
        case .text: return "Příspěvek"
        }
    }

    private var kindIcon: String {
        switch reply.post.kind {
        case .match: "target"
        case .photo: "photo.fill"
        case .moment: "sparkles"
        case .poll: "chart.bar.fill"
        case .text: "text.bubble.fill"
        }
    }
}

// MARK: Sledující

/// Kdo hráče sleduje a koho sleduje on. Řádek otevře profil, tlačítko sleduje.
struct SocialFollowListView: View {
    let publicId: String
    let name: String
    var mine = false
    @State var followers: Bool
    @State private var users: [SocialFollowUser] = []
    @State private var loaded = false
    @State private var isPrivate = false
    @State private var busy: Set<String> = []
    @Namespace private var slider

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                picker
                if isPrivate {
                    empty(icon: "lock.fill", title: "Soukromý profil", text: "Seznam uvidíš, až budete kamarádi.")
                } else if !loaded {
                    ProgressView().tint(.white).padding(.top, 40)
                } else if users.isEmpty {
                    empty(icon: followers ? "person.2" : "person.badge.plus",
                          title: followers ? "Zatím nikdo" : (mine ? "Nikoho nesleduješ" : "Nikoho nesleduje"),
                          text: followers ? (mine ? "Až tě někdo začne sledovat, uvidíš ho tady." : "Hráče zatím nikdo nesleduje.")
                               : (mine ? "Klepni na hráče ve feedu a dej Sledovat." : "Až začne někoho sledovat, objeví se tady."))
                } else {
                    LazyVStack(spacing: 10) {
                        ForEach(users) { user in row(user) }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 40)
            .animation(.snappy, value: users.map(\.id))
        }
        .scrollIndicators(.hidden)
        .background { SocialBackground().ignoresSafeArea() }
        .navigationTitle(name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .task(id: followers) { await load() }
        .refreshable { await load() }
    }

    private var picker: some View {
        HStack(spacing: 0) {
            ForEach([true, false], id: \.self) { side in
                let selected = side == followers
                Button {
                    withAnimation(.spring(response: 0.38, dampingFraction: 0.82)) { followers = side }
                } label: {
                    Text(side ? "Sledující" : (mine ? "Sleduji" : "Sleduje"))
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(selected ? .black : .white.opacity(0.65))
                        .frame(maxWidth: .infinity)
                        .frame(height: 40)
                        .background {
                            if selected {
                                Capsule().fill(Theme.brand)
                                    .matchedGeometryEffect(id: "side", in: slider)
                            }
                        }
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .glassEffect(.regular, in: .capsule)
        .sensoryFeedback(.selection, trigger: followers)
    }

    private func row(_ user: SocialFollowUser) -> some View {
        HStack(spacing: 12) {
            NavigationLink {
                SocialHomeView(tab: .profile, profileID: user.author.publicId, profileAuthor: user.author)
            } label: {
                HStack(spacing: 12) {
                    SocialAvatar(author: user.author, size: 46)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(user.author.displayName)
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                        Text("@\(user.author.username)")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(.white.opacity(0.45))
                            .lineLimit(1)
                    }
                    Spacer(minLength: 0)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            if user.mine {
                Text("Ty")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(.white.opacity(0.45))
            } else {
                Button {
                    Task { await toggle(user) }
                } label: {
                    Text(user.following ? "Sleduješ" : "Sledovat")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(user.following ? .white : .black)
                        .padding(.horizontal, 14)
                        .frame(height: 32)
                        .background(user.following ? AnyShapeStyle(.white.opacity(0.1)) : AnyShapeStyle(Theme.brand), in: Capsule())
                }
                .buttonStyle(SocialTileStyle())
                .disabled(busy.contains(user.id))
            }
        }
        .padding(12)
        .background(SocialCardBackground())
    }

    private func empty(icon: String, title: String, text: String) -> some View {
        VStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 30, weight: .semibold))
                .foregroundStyle(Theme.brand)
            Text(title)
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(.white)
            Text(text)
                .font(.system(size: 14, weight: .medium))
                .multilineTextAlignment(.center)
                .foregroundStyle(.white.opacity(0.6))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 32)
        .padding(.horizontal, 20)
        .background(SocialCardBackground())
    }

    private func load() async {
        guard let api = SocialAPI(), let page = try? await api.followList(of: publicId, followers: followers) else {
            loaded = true
            return
        }
        users = page.users
        isPrivate = page.private
        loaded = true
    }

    private func toggle(_ user: SocialFollowUser) async {
        guard let api = SocialAPI(), let index = users.firstIndex(where: { $0.id == user.id }) else { return }
        let on = !user.following
        busy.insert(user.id)
        defer { busy.remove(user.id) }
        withAnimation(.snappy) { users[index].following = on }
        if (try? await api.setFollow(user.id, on: on)) == nil, let again = users.firstIndex(where: { $0.id == user.id }) {
            withAnimation(.snappy) { users[again].following = !on }
        }
    }
}

// MARK: Bio

/// Úprava krátkého popisu na profilu.
struct SocialBioEditor: View {
    var initial: String
    var onSave: (String) async -> Bool
    @Environment(\.dismiss) private var dismiss
    @State private var text = ""
    @State private var saving = false
    @State private var failed = false
    @FocusState private var focused: Bool

    private static let limit = 160

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 12) {
                Text("Pár slov o sobě: oblíbená hra, klub, nejlepší checkout…")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(.white.opacity(0.55))
                TextField("Bio", text: $text, axis: .vertical)
                    .lineLimit(3...6)
                    .font(.system(size: 17, weight: .medium))
                    .foregroundStyle(.white)
                    .focused($focused)
                    .padding(14)
                    .background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .onChange(of: text) { _, value in
                        if value.count > Self.limit { text = String(value.prefix(Self.limit)) }
                    }
                HStack {
                    if failed {
                        Text("Nepodařilo se uložit.")
                            .foregroundStyle(.red.opacity(0.8))
                    }
                    Spacer()
                    Text("\(text.count)/\(Self.limit)")
                        .monospacedDigit()
                        .foregroundStyle(text.count >= Self.limit ? Theme.brand : .white.opacity(0.4))
                }
                .font(.system(size: 12, weight: .semibold))
                Spacer()
            }
            .padding(20)
            .background(Color.black.opacity(0.2))
            .navigationTitle("Bio")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Zrušit") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Uložit") {
                        saving = true
                        Task {
                            let ok = await onSave(text)
                            saving = false
                            if ok { dismiss() } else { failed = true }
                        }
                    }
                    .disabled(saving)
                    .tint(Theme.brand)
                }
            }
        }
        .onAppear {
            text = initial
            focused = true
        }
        .presentationDetents([.medium])
        .presentationBackground(.ultraThinMaterial)
        .preferredColorScheme(.dark)
    }
}
