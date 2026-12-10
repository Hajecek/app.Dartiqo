import SwiftUI

/// Záložky sociální sítě Dartiqo. Zatím jen kostra, obsah přijde postupně.
enum SocialTab: String, CaseIterable, Identifiable, Hashable {
    case feed, discover, messages, profile

    var id: Self { self }

    var title: String {
        switch self {
        case .feed: "Novinky"
        case .discover: "Hráči"
        case .messages: "Zprávy"
        case .profile: "Profil"
        }
    }

    var icon: String {
        switch self {
        case .feed: "house.fill"
        case .discover: "person.2.fill"
        case .messages: "bubble.left.and.bubble.right.fill"
        case .profile: "person.crop.circle.fill"
        }
    }

    var subtitle: String {
        switch self {
        case .feed: "Tady uvidíš zápasy, rekordy a novinky svých kamarádů."
        case .discover: "Najdi hráče ze svého okolí a z celého světa."
        case .messages: "Domluv si zápas nebo pošli gratulaci po výhře."
        case .profile: "Tvůj veřejný profil, jak ho uvidí ostatní."
        }
    }
}

/// Kořen sociální sítě Dartiqo: vlastní spodní menu, každá záložka má svůj navigační zásobník.
struct SocialRootView: View {
    @State private var tab: SocialTab = .feed

    var body: some View {
        TabView(selection: $tab) {
            ForEach(SocialTab.allCases) { item in
                Tab(item.title, systemImage: item.icon, value: item) {
                    NavigationStack { SocialHomeView(tab: item) }
                }
            }
        }
        .tint(Theme.brand)
        .preferredColorScheme(.dark)
    }
}

/// Domovská obrazovka záložky: hlavička se stupnicí jako na Dartiqo a text uprostřed.
/// Potažením dolů se obnoví stejně jako na Dartiqo: kapka vyteče z Dynamic Islandu.
struct SocialHomeView: View {
    @EnvironmentObject private var store: AppStore
    @ObservedObject private var account = DartiqoAccount.shared
    var tab: SocialTab
    @State private var feed: SocialFeedModel
    @State private var composing = false
    @State private var commentsFor: SocialPost?
    @State private var reactionsFor: SocialPost?
    @State private var reportThanks = false
    @Namespace private var scopeSlider

    init(tab: SocialTab) {
        self.tab = tab
        let publicId = DartiqoAccount.shared.user?.publicId ?? ""
        _feed = State(initialValue: SocialFeedModel(source: tab == .profile ? .author(publicId) : .everyone))
    }

    /// Záložky, které ukazují příspěvky. Ostatní mají zatím jen úvodní text.
    private var showsPosts: Bool { tab == .feed || tab == .profile }

    var body: some View {
        GeometryReader { geo in
            let top = geo.safeAreaInsets.top
            ScrollView {
                VStack(spacing: 0) {
                    header
                        // Hlavička sedí na stejném místě jako datum na Dartiqo.
                        .padding(.top, Self.headerTop)
                    if showsPosts {
                        posts
                            .padding(.top, 22)
                            .padding(.bottom, 40)
                        Spacer(minLength: 0)
                    } else {
                        Spacer(minLength: 40)
                        placeholder
                        Spacer(minLength: 40)
                    }
                }
                // Obsah vyplní celou obrazovku, text tak zůstane uprostřed.
                .frame(maxWidth: .infinity, minHeight: geo.size.height - Self.headerTop)
                // Barva značky jede se scrollem a sahá až pod lištu a stavový řádek.
                // Nad displej přesahuje žlutou stejně jako na Dartiqo, ať při potažení dolů
                // navazuje na žlutou za obsahem a mezi nimi nevykoukne černá.
                .background(alignment: .top) {
                    let overhang = max(HomeHeroBackground.overhang, top)
                    VStack(spacing: 0) {
                        Theme.brand.frame(height: overhang - top)
                        SocialBackground()
                            .frame(height: geo.size.height + top)
                    }
                    .offset(y: -overhang)
                }
            }
            .scrollIndicators(.hidden)
            .scrollEdgeEffectHidden(true, for: .top)
            .islandRefresh {
                async let account: Void = DartiqoAccount.shared.refresh(into: store)
                async let posts: Void = showsPosts ? feed.reload() : ()
                _ = await (account, posts)
            }
            .background(Color.black.ignoresSafeArea())
        }
        // Lišta jen s logem a tlačítkem zpět na stejném místě jako na Dartiqo, bez pozadí a bez názvu.
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                // Logo Dartiqo jako na domovské obrazovce: D se zapíchnutou šipkou.
                Image("LogoD")
                    .resizable()
                    .scaledToFit()
                    .overlay {
                        Image("LogoDart")
                            .resizable()
                            .scaledToFit()
                            .blendMode(.destinationOut)
                    }
                    .compositingGroup()
                    .foregroundStyle(.white)
                    .frame(width: 32, height: 32)
                    .shadow(color: .black.opacity(0.15), radius: 4, y: 2)
                    .accessibilityHidden(true)
            }
            .sharedBackgroundVisibility(.hidden)
            ToolbarItem(placement: .topBarLeading) {
                SocialSwitchButton(side: .social)
            }
            .sharedBackgroundVisibility(.hidden)
            if showsPosts && account.user != nil {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Nový příspěvek", systemImage: "plus") { composing = true }
                        .tint(Theme.brand)
                }
            }
        }
        .toolbarColorScheme(.dark, for: .navigationBar)
        .task {
            guard showsPosts, !feed.loaded else { return }
            await feed.reload()
        }
        .onChange(of: account.user?.publicId) { _, publicId in
            guard showsPosts else { return }
            Task {
                if tab == .profile { await feed.switchSource(.author(publicId ?? "")) }
                await feed.reload()
            }
        }
        .navigationDestination(isPresented: $composing) {
            SocialComposerView { post in
                withAnimation(.snappy) { feed.insert(post) }
            }
        }
        .sheet(item: $commentsFor) { post in
            SocialCommentsView(post: post) { count in feed.setCommentCount(post.id, count) }
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .sheet(item: $reactionsFor) { post in
            SocialReactionsView(post: post)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .alert("Děkujeme, nahlášení jsme přijali.", isPresented: $reportThanks) {}
        .alert("Social", isPresented: Binding(get: { feed.error != nil && feed.loaded && !feed.posts.isEmpty }, set: { if !$0 { feed.error = nil } })) {
            Button("OK") { feed.error = nil }
        } message: {
            Text(feed.error ?? "")
        }
    }

    // MARK: Příspěvky

    @ViewBuilder
    private var posts: some View {
        VStack(spacing: 14) {
            if account.user == nil {
                notice(icon: "person.crop.circle.badge.exclamationmark", title: "Přihlas se", text: "Příspěvky Dartiqo Social jsou svázané s účtem Dartiqo. Přihlásit se můžeš v profilu.")
            } else {
                // Filtr sedí hned pod hlavičkou, příspěvek se přidává až pod ním.
                if tab == .feed { scopePicker }
                composePrompt
                if feed.isPrivate {
                    notice(icon: "lock.fill", title: "Soukromý profil", text: "Příspěvky uvidíš, až budete kamarádi.")
                } else if !feed.loaded {
                    ProgressView().tint(.white).padding(.top, 40)
                } else if feed.posts.isEmpty {
                    if let error = feed.error {
                        notice(icon: "wifi.exclamationmark", title: "Nepodařilo se načíst", text: error)
                    } else {
                        notice(icon: tab == .profile ? "square.and.pencil" : "sparkles", title: emptyTitle, text: emptyText)
                    }
                }
                LazyVStack(spacing: 14) {
                    ForEach(feed.posts) { post in
                        SocialPostCard(
                            post: post,
                            onLike: { Task { await feed.toggleLike(post) } },
                            onReact: { photo in
                                guard let me else { return }
                                Task { await feed.react(post, photo: photo, me: me) }
                            },
                            onComments: { commentsFor = post },
                            onReactions: { reactionsFor = post },
                            onDelete: { Task { await feed.delete(post) } },
                            onReport: { reason in Task { if await feed.report(post, reason: reason) { reportThanks = true } } }
                        )
                        .transition(.asymmetric(insertion: .move(edge: .top).combined(with: .opacity), removal: .opacity))
                        .onAppear {
                            if post.id == feed.posts.last?.id { Task { await feed.loadMore() } }
                        }
                    }
                    if feed.loadingMore {
                        ProgressView().tint(.white).padding()
                    }
                }
            }
        }
        .padding(.horizontal, 16)
        .animation(.snappy, value: feed.posts.map(\.id))
    }

    /// Já jako autor, pro okamžité zobrazení vlastní selfie reakce.
    private var me: SocialAuthor? {
        account.user.map { SocialAuthor(publicId: $0.publicId ?? "", username: $0.username, first: $0.first, last: $0.last, photo: $0.photo) }
    }

    private var emptyTitle: String {
        switch (tab, feed.source) {
        case (.profile, _): "Zatím nic"
        case (_, .friends): "Kamarádi mlčí"
        default: "Buď první"
        }
    }

    private var emptyText: String {
        switch (tab, feed.source) {
        case (.profile, _): "Tvoje příspěvky se objeví tady. Sdílej Moment, výsledek zápasu nebo fotku."
        case (_, .friends): "Tvoji kamarádi zatím nic nepřidali."
        default: "Zatím tu nic není. Přidej první příspěvek."
        }
    }

    /// Řádek „Co je nového?“ s tvou fotkou, otevře nový příspěvek.
    private var composePrompt: some View {
        Button { composing = true } label: {
            HStack(spacing: 12) {
                if let user = account.user {
                    SocialAvatar(author: SocialAuthor(publicId: user.publicId ?? "", username: user.username, first: user.first, last: user.last, photo: user.photo), size: 38)
                }
                Text("Co je nového u terče?")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(.white.opacity(0.5))
                Spacer()
                HStack(spacing: 14) {
                    Image(systemName: "photo")
                    Image(systemName: "video")
                    Image(systemName: "target")
                }
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Theme.brand)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(SocialCardBackground())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Nový příspěvek")
    }

    /// Všichni hráči, nebo jen kamarádi: ovladač přes celou šířku, žlutý jezdec přejede na vybranou stranu.
    private var scopePicker: some View {
        HStack(spacing: 0) {
            scopeButton("Všichni", icon: "globe.europe.africa.fill", .everyone)
            scopeButton("Přátelé", icon: "person.2.fill", .friends)
        }
        .padding(4)
        .glassEffect(.regular, in: .capsule)
        .overlay(Capsule().strokeBorder(.white.opacity(0.08)))
        .sensoryFeedback(.selection, trigger: feed.source)
    }

    private func scopeButton(_ title: String, icon: String, _ source: SocialFeedModel.Source) -> some View {
        let selected = feed.source == source
        return Button {
            guard !selected else { return }
            withAnimation(.spring(response: 0.38, dampingFraction: 0.82)) {
                feed.source = source
            }
            Task { await feed.switchSource(source, force: true) }
        } label: {
            HStack(spacing: 7) {
                Image(systemName: icon)
                    .font(.system(size: 13, weight: .bold))
                Text(title)
                    .font(.system(size: 15, weight: .bold))
            }
            .foregroundStyle(selected ? .black : .white.opacity(0.65))
            .frame(maxWidth: .infinity)
            .frame(height: 40)
            .background {
                if selected {
                    Capsule()
                        .fill(Theme.brand)
                        .shadow(color: Theme.brand.opacity(0.35), radius: 10, y: 2)
                        .matchedGeometryEffect(id: "scope", in: scopeSlider)
                }
            }
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func notice(icon: String, title: String, text: String) -> some View {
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

    private var header: some View {
        ZStack {
            HomeTicks()
                .frame(height: 60)
                // Čárky ke krajům plynule zmizí, ať je neusekne okraj displeje.
                .mask(
                    LinearGradient(
                        stops: [
                            .init(color: .clear, location: 0),
                            .init(color: .black, location: 0.3),
                            .init(color: .black, location: 0.7),
                            .init(color: .clear, location: 1)
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
            VStack(spacing: 3) {
                Text("DARTIQO")
                    .font(.system(size: 12, weight: .semibold))
                    .kerning(1)
                    .foregroundStyle(.white.opacity(0.55))
                Text("Social")
                    .font(.system(size: 18, weight: .bold).width(.expanded))
                    .kerning(-0.6)
                    .foregroundStyle(.white)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    private var placeholder: some View {
        VStack(spacing: 14) {
            Image(systemName: tab.icon)
                .font(.system(size: 44, weight: .semibold))
                .foregroundStyle(Theme.brand)
                .accessibilityHidden(true)
            Text(tab.title)
                .font(.system(size: 34, weight: .black).width(.expanded))
                .kerning(-1.2)
                .foregroundStyle(ProfileChrome.gradient)
            Text(tab.subtitle)
                .font(.system(size: 16, weight: .medium))
                .multilineTextAlignment(.center)
                .foregroundStyle(.white.opacity(0.6))
                .padding(.horizontal, 40)
            Text("Brzy")
                .font(.system(size: 12, weight: .bold))
                .kerning(1.2)
                .textCase(.uppercase)
                .foregroundStyle(.black)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Theme.brand, in: Capsule())
                .padding(.top, 6)
        }
    }

    /// Odsazení hlavičky pod lištou, stejné jako datum na Dartiqo.
    private static let headerTop: CGFloat = 2
}

/// Teplé světlo značky shora: žlutá pod stavovým řádkem přejde přes jantar a spálenou oranžovou do černé.
/// Oranžová končí kousek pod hlavičkou Social, níž už je čistá černá.
/// Barvy jdou přes odstín, ne přes průhlednost, takže přechod nezešedne do olivové.
private struct SocialBackground: View {
    var body: some View {
        ZStack(alignment: .top) {
            Color.black
            LinearGradient(
                stops: [
                    .init(color: Theme.brand, location: 0),
                    .init(color: Color(red: 1, green: 0.78, blue: 0.0), location: 0.05),
                    .init(color: Color(red: 0.82, green: 0.45, blue: 0.0), location: 0.12),
                    .init(color: Color(red: 0.38, green: 0.17, blue: 0.0), location: 0.19),
                    .init(color: Color(red: 0.11, green: 0.045, blue: 0.0), location: 0.25),
                    .init(color: .black, location: 0.31)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            // Měkká záře za názvem, ať hlavička svítí jako ciferník.
            Circle()
                .fill(Color(red: 1, green: 0.62, blue: 0.0).opacity(0.3))
                .frame(width: 260, height: 220)
                .blur(radius: 60)
                .offset(y: 30)
        }
        .accessibilityHidden(true)
    }
}

#if DEBUG
#Preview {
    SocialRootView()
        .environment(SocialSwitch())
        .environmentObject(AppStore())
}
#endif
