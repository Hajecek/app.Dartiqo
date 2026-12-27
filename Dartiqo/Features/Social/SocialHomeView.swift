import SwiftUI

/// Záložky sociální sítě Dartiqo. Zatím jen kostra, obsah přijde postupně.
enum SocialTab: String, CaseIterable, Identifiable, Hashable {
    case feed, discover, compose, messages, profile
    /// Poslední položka lišty: není záložka, vrátí vlnou do Dartiqo.
    case dartiqo

    var id: Self { self }

    var title: String {
        switch self {
        case .feed: "Social"
        case .discover: "Hráči"
        case .compose: "Přidat"
        case .messages: "Zprávy"
        case .profile: "Profil"
        case .dartiqo: "Dartiqo"
        }
    }

    var icon: String {
        switch self {
        case .feed: "house.fill"
        case .discover: "person.2.fill"
        case .compose: "plus.circle.fill"
        case .messages: "bubble.left.and.bubble.right.fill"
        case .profile: "person.crop.circle.fill"
        case .dartiqo: "target"
        }
    }

    var subtitle: String {
        switch self {
        case .feed: "Tady uvidíš zápasy, rekordy a novinky svých kamarádů."
        case .discover: "Najdi hráče ze svého okolí a z celého světa."
        case .compose: "Nový příspěvek."
        case .messages: "Domluv si zápas nebo pošli gratulaci po výhře."
        case .profile: "Tvůj veřejný profil, jak ho uvidí ostatní."
        case .dartiqo: "Zpátky do Dartiqo."
        }
    }
}

/// Kořen sociální sítě Dartiqo: vlastní spodní menu, každá záložka má svůj navigační zásobník.
/// Prostřední položka + není záložka: otevře rovnou composer (druh se vybírá dole v něm).
struct SocialRootView: View {
    @State private var tab: SocialTab = .feed
    @State private var request: SocialComposeRequest?
    @Environment(\.scenePhase) private var scenePhase
    @Environment(SocialSwitch.self) private var social

    var body: some View {
        TabView(selection: Binding(
            get: { tab },
            set: { item in
                if item == .compose { compose() }
                else if item == .dartiqo { social.set(open: false) }
                else { tab = item }
            }
        )) {
            // Ikona Social: široké protáhlé O jako v nápisu nahoře.
            Tab(SocialTab.feed.title, image: "SocialWideO", value: SocialTab.feed) { stack(.feed) }
            Tab(SocialTab.discover.title, systemImage: SocialTab.discover.icon, value: SocialTab.discover) { stack(.discover) }
            // Přidat: žlutá kapsle s plusem, bez textu, ať se od ostatních odliší.
            Tab(value: SocialTab.compose) { Color.black } label: {
                Label {
                    Text("")
                } icon: {
                    Image("SocialAddButton").renderingMode(.original)
                }
                .accessibilityLabel(SocialTab.compose.title)
            }
            Tab(SocialTab.messages.title, systemImage: SocialTab.messages.icon, value: SocialTab.messages) { stack(.messages) }
                // Konverzace s nepřečtenými zprávami (žádosti se nepočítají).
                .badge(SocialMessagesModel.shared.unread)
            // Profil je na avataru nahoře ve feedu; na jeho místě v liště je cesta zpátky do Dartiqo.
            Tab(SocialTab.dartiqo.title, systemImage: SocialTab.dartiqo.icon, value: SocialTab.dartiqo) {
                Color.black
            }
        }
        .tint(Theme.brand)
        .preferredColorScheme(.dark)
        .sensoryFeedback(.impact(weight: .light), trigger: request) { _, new in new != nil }
        // Push ze Social: upozornění jsou ve feedu.
        .onChange(of: SocialNotificationsModel.shared.openRequest) { _, _ in tab = .feed }
        // Push o zprávě: záložka Zprávy otevře chat z `SocialMessagesModel.openChat`.
        .onChange(of: SocialMessagesModel.shared.openRequest) { _, _ in openMessagesFromPush() }
        // Studený start: Social vznikl až po klepnutí na push, onChange by nic nezachytil.
        .onAppear { openMessagesFromPush() }
        // Číslo na záložce Zprávy hned po otevření Social a po návratu do popředí.
        .task(id: scenePhase == .active) {
            guard scenePhase == .active else { return }
            await SocialMessagesModel.shared.refreshCounts()
        }
    }

    @ViewBuilder
    private func stack(_ item: SocialTab) -> some View {
        if WideLayout.usesColumns, item == .messages {
            SocialMessagesView(columns: true)
        } else if WideLayout.usesColumns, item == .feed {
            SocialHomeView(tab: item, columns: true, request: $request)
        } else if item == .messages {
            NavigationStack { SocialMessagesView() }
        } else {
            NavigationStack { SocialHomeView(tab: item, request: $request) }
        }
    }

    /// Přepne na Zprávy; konkrétní chat převezme `SocialMessagesView` z `openChat`.
    private func openMessagesFromPush() {
        let model = SocialMessagesModel.shared
        guard model.pendingOpen else { return }
        model.pendingOpen = false
        tab = .messages
    }

    /// Otevře composer ve feedu (přepne se na Social).
    private func compose() {
        tab = .feed
        request = SocialComposeRequest()
    }
}

/// Co je ve velkém okně otevřené vedle feedu. Na iPhonu se totéž otevírá přes feed.
enum SocialFeedDetail: Hashable, Identifiable {
    case post(String)
    case notifications
    case myProfile
    case profile(SocialAuthor)
    case tag(String)

    var id: Self { self }
}

/// Domovská obrazovka záložky: hlavička se stupnicí jako na Dartiqo a text uprostřed.
/// Potažením dolů se obnoví stejně jako na Dartiqo: kapka vyteče z Dynamic Islandu.
struct SocialHomeView: View {
    @EnvironmentObject private var store: AppStore
    @ObservedObject private var account = DartiqoAccount.shared
    var tab: SocialTab
    /// Kořen záložky Feed na iPadu: feed a detail vedle sebe, navigaci nese kontejner.
    var columns: Bool
    /// Jen pro náhledy: chová se jako přihlášený i bez účtu.
    var assumeSignedIn = false
    /// Žádost o nový příspěvek z + ve spodním menu (vyřizuje ji jen feed).
    @Binding var request: SocialComposeRequest?
    @State private var feed: SocialFeedModel
    /// Cizí profil otevřený z feedu nebo ze seznamu sledujících (nil = moje záložka Profil).
    var profileID: String?
    /// Jméno a fotka do doby, než se profil načte.
    var profileAuthor: SocialAuthor?
    @State private var profile: SocialProfileModel
    @State private var section: SocialProfileSection = .posts
    /// Přepnulo se na záložku vpravo (obsah přijede zprava).
    @State private var sectionForward = true
    /// Poslední příspěvky každé záložky: odjíždějící záložka ukazuje svoje, ne nové.
    @State private var sectionPosts: [SocialProfileSection: [SocialPost]] = [:]
    /// Kdy se naposledy přepnulo: dlaždice pak naskakují postupně.
    @State private var sectionSwitchedAt = Date.distantPast
    @State private var editingBio = false
    @State private var showingStanding = false
    @State private var notifications = SocialNotificationsModel.shared
    @State private var showNotifications = false
    /// Můj profil z avataru nahoře (v liště už Profil není).
    @State private var showMyProfile = false
    @State private var profileFor: SocialAuthor?
    /// Příspěvek otevřený v detailu (z feedu nebo z mřížky profilu).
    @State private var openedPost: String?
    /// Detail se otevřel ikonou komentářů: rovnou s klávesnicí.
    @State private var openWithKeyboard = false
    /// Ikona komentářů v kartě detailu přesune kurzor do pole.
    @State private var detailFocus = 0
    @State private var showPrivacy = false
    /// Otevřený composer i s tím, s čím začíná (jedna hodnota, ať se start neztratí).
    @State private var composing: Composing?
    @State private var commentsFor: SocialPost?
    @State private var reactionsFor: SocialPost?
    /// Při tahu dolů a obnově nápis nahoře zmizí, ať se netluče s kapkou z Dynamic Islandu.
    @State private var refreshingTitle = false
    /// Safety Shield: nahlášení a zablokování cizího profilu (z menu ⋯ na profilu).
    @State private var reportingProfile = false
    @State private var confirmBlockProfile: SocialAuthor?
    @State private var confirmUnblockProfile: SocialAuthor?
    /// Feed je odscrollovaný nahoře: nové příspěvky z živé aktualizace se vloží rovnou.
    @State private var atTop = true
    /// Řada Stories nad feedem (jen záložka Feed).
    @State private var stories = SocialStoriesModel()
    /// Otevřený builder nové Story.
    @State private var creatingStory = false
    /// Co je otevřené vedle feedu (jen `columns`).
    @State private var detail: SocialFeedDetail?
    /// Profil otevřený z karty v detailu: patří nad detail, ne místo něj.
    @State private var detailProfile: SocialAuthor?
    /// Otevřený příspěvek, který feed mezitím vyřadil ze seznamu (přepnutí na Přátele, obnova).
    @State private var held = SocialFeedModel(source: .everyone)
    @Environment(\.scenePhase) private var scenePhase
    @Namespace private var scopeSlider

    /// Jak často se feed na obrazovce ptá serveru na změny.
    private static let liveInterval: Duration = .seconds(5)

    init(tab: SocialTab, columns: Bool = false, request: Binding<SocialComposeRequest?> = .constant(nil), profileID: String? = nil, profileAuthor: SocialAuthor? = nil) {
        self.tab = tab
        self.columns = columns
        _request = request
        self.profileID = profileID
        self.profileAuthor = profileAuthor
        let target = profileID ?? Self.myProfileID(DartiqoAccount.shared.user?.publicId)
        _feed = State(initialValue: SocialFeedModel(source: tab == .profile ? .author(target) : .everyone))
        _profile = State(initialValue: SocialProfileModel(publicId: target))
    }

    private var isProfile: Bool { tab == .profile }
    /// Profil otevřený přes navigaci (má tlačítko zpět, bez loga a +).
    private var isPushed: Bool { profileID != nil }
    private var profileTarget: String { profile.publicId }

    /// Záložky profilu: Uložené jen na mém.
    private var sections: [SocialProfileSection] {
        let mine = profile.profile?.mine ?? !isPushed
        return mine ? SocialProfileSection.allCases : [.posts, .reposts, .replies]
    }

    private func source(for section: SocialProfileSection) -> SocialFeedModel.Source? {
        switch section {
        case .posts: .author(profileTarget)
        case .reposts: .reposts(profileTarget)
        case .saved: .bookmarks
        case .replies: nil
        }
    }

    /// Záložka se přepíná ve stejné animaci jako lišta: směr, uložené příspěvky
    /// i nová záložka se změní najednou, síť doběhne potom.
    private var sectionSelection: Binding<SocialProfileSection> {
        Binding {
            section
        } set: { new in
            guard new != section else { return }
            let all = SocialProfileSection.allCases
            sectionForward = (all.firstIndex(of: new) ?? 0) > (all.firstIndex(of: section) ?? 0)
            sectionSwitchedAt = .now
            if let current = source(for: section), feed.source == current, feed.loaded {
                sectionPosts[section] = feed.posts
            }
            section = new
            if let source = source(for: new) {
                feed.select(source)
                Task { await feed.reload() }
            } else {
                Task { await profile.reloadReplies() }
            }
        }
    }

    /// Příspěvky záložky: živé z feedu, nebo naposledy uložené, když feed ukazuje jinou.
    private func posts(in section: SocialProfileSection) -> [SocialPost]? {
        guard let source = source(for: section) else { return nil }
        if feed.source == source { return feed.loaded ? feed.posts : sectionPosts[section] }
        return sectionPosts[section]
    }

    private func openProfile(_ author: SocialAuthor, inDetail: Bool = false) {
        guard !(isProfile && author.publicId == profileTarget) else { return }
        if !columns {
            profileFor = author
        } else if inDetail {
            detailProfile = author
        } else {
            detail = .profile(author)
        }
    }

    struct Composing: Hashable, Identifiable {
        let id = UUID()
        var kind: SocialPostKind
        /// Upravovaný vlastní příspěvek (nil = nový).
        var editing: SocialPost?

        static func == (lhs: Self, rhs: Self) -> Bool { lhs.id == rhs.id }
        func hash(into hasher: inout Hasher) { hasher.combine(id) }
    }

    /// Převezme žádost z + ve spodním menu a otevře composer (jen ve feedu a přihlášený).
    private func takeRequest() {
        guard tab == .feed, let request else { return }
        self.request = nil
        guard signedIn, composing == nil else { return }
        composing = Composing(kind: .post)
    }

    /// Záložky, které ukazují příspěvky. Ostatní mají zatím jen úvodní text.
    private var showsPosts: Bool { tab == .feed || tab == .profile }
    /// Řada Stories: jen na feedu a přihlášený.
    private var showsStories: Bool { tab == .feed && signedIn }
    private var signedIn: Bool { assumeSignedIn || account.user != nil }

    var body: some View {
        if columns {
            // Okna feedu patří celé záložce. V úzkém okně seznam pod otevřeným příspěvkem není vidět
            // a nic by z něj otevřít nešlo.
            withSheets(withComposer(AnyView(sideBySide)))
        } else {
            screen
        }
    }

    private var sideBySide: some View {
        ListDetail(item: $detail, columns: true) {
            screen
        } detail: { item in
            detailScreen(item)
        } empty: {
            DetailPlaceholder(symbol: "text.bubble", title: signedIn ? "Vyber příspěvek ze seznamu" : "")
                .background { SocialProfileBackground().ignoresSafeArea() }
        }
        .onChange(of: detail) { _, _ in detailProfile = nil }
        .modifier(HoldsOpenedPost(post: openedInFeed, held: held) { detail == $0 })
        .socialOnlineCover(held)
        .alert("Social", isPresented: Binding(get: { held.error != nil }, set: { if !$0 { held.error = nil } })) {
            Button("OK") { held.error = nil }
        } message: {
            Text(held.error ?? "")
        }
    }

    /// Obrazovka se skládá po částech a každá se zabalí do `AnyView`: jeden řetěz modifikátorů drží
    /// v každém kroku kopii celého předchozího view a hlavní vlákno iPhonu má jen 1 MB zásobníku.
    private var screen: AnyView {
        let framed = withToolbar(AnyView(scroller))
        let live = withLiveUpdates(framed)
        let navigable = withNavigation(live)
        return columns ? navigable : withSheets(navigable)
    }

    private var scroller: some View {
        GeometryReader { geo in
          ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 0) {
                    Color.clear.frame(height: 0).id(Self.topID)
                    // Nápis Dartiqo Social je nahoře v liště, tady jsou rovnou filtry a příspěvky.
                    if showsPosts {
                        posts
                            .padding(.top, Self.headerTop)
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
            }
            .scrollIndicators(.hidden)
            .onScrollGeometryChange(for: Bool.self) { geo in
                geo.contentOffset.y + geo.contentInsets.top < 60
            } action: { _, top in
                atTop = top
                if top, !feed.incoming.isEmpty { withAnimation(.snappy) { feed.showIncoming() } }
            }
            .overlay(alignment: .top) {
                if showsPosts, !feed.incoming.isEmpty {
                    incomingPill {
                        withAnimation(.snappy) { feed.showIncoming() }
                        // Posun až po vložení, jinak ho rozložení nových karet zastaví v půlce.
                        Task { @MainActor in
                            try? await Task.sleep(for: .milliseconds(80))
                            withAnimation(.smooth(duration: 0.45)) { proxy.scrollTo(Self.topID, anchor: .top) }
                        }
                    }
                    .padding(.top, 6)
                    .transition(.move(edge: .top).combined(with: .opacity))
                }
            }
            .animation(.spring(response: 0.4, dampingFraction: 0.8), value: feed.incoming.isEmpty)
            .scrollEdgeEffectHidden(true, for: .top)
            .islandRefresh(active: $refreshingTitle, fill: false) {
                async let account: Void = DartiqoAccount.shared.refresh(into: store)
                // Hodnoty dopředu: async let je nesmí číst mimo hlavní vlákno.
                let onReplies = isProfile && section == .replies
                let reloadsPosts = showsPosts && !onReplies
                let reloadsHeader = isProfile
                let reloadsStories = showsStories
                let feed = feed, profile = profile, stories = stories
                async let posts: Void = reloadsPosts ? feed.reload() : ()
                async let header: Void = reloadsHeader ? profile.load() : ()
                async let answers: Void = onReplies ? profile.reloadReplies() : ()
                async let tray: Void = reloadsStories ? stories.reload() : ()
                _ = await (account, posts, header, answers, tray)
            }
            // Pozadí stojí pevně za obsahem: při obnově i při scrollu je pořád stejné.
            .background(alignment: .top) { backdrop }
          }
        }
    }

    private func withToolbar(_ content: AnyView) -> AnyView {
        AnyView(content
        // Lišta jen s logem a tlačítkem zpět na stejném místě jako na Dartiqo, bez pozadí a bez názvu.
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
        .toolbar {
          if isProfile {
            ToolbarItem(placement: .principal) {
                HStack(spacing: 5) {
                    Text("@\(profile.profile?.author.username ?? profileAuthor?.username ?? account.user?.username ?? "")")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(.white)
                    if profile.profile?.privateProfile == true {
                        Image(systemName: "lock.fill")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(.white.opacity(0.6))
                    }
                }
                .fixedSize()
                // Při obnově zmizí a vrátí se, stejně jako nápis na feedu.
                .modifier(SocialRefreshFade(active: refreshingTitle))
            }
            .sharedBackgroundVisibility(.hidden)
            // Vlastní profil: prohřešky vidí jen majitel, štít ve skleněné skupině vedle ⋯.
            if profile.profile?.mine ?? !isPushed, account.user != nil, let standing = SafetyCenter.shared.standing {
                ToolbarItem(placement: .topBarTrailing) {
                    SafetyStandingToolbarButton(standing: standing, block: SafetyCenter.shared.activePublishBlock) { showingStanding = true }
                }
            }
            if signedIn {
                ToolbarItem(placement: .topBarTrailing) {
                    profileMenu
                }
            }
          } else {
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
            ToolbarItem(placement: .principal) {
                header
            }
            .sharedBackgroundVisibility(.hidden)
            if showsPosts && signedIn {
                // Přidávání je v dolní liště; tady upozornění s počtem nových.
                ToolbarItem(placement: .topBarTrailing) {
                    SocialNotificationsBell(unread: notifications.unread) { openNotifications() }
                }
                // Avatar: můj profil (v liště už není).
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        if columns { detail = .myProfile } else { showMyProfile = true }
                    } label: {
                        if let me {
                            SocialAvatar(author: me, size: 40)
                        } else {
                            Image(systemName: "person.crop.circle.fill")
                                .font(.system(size: 30))
                                .foregroundStyle(.white)
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Můj profil")
                }
                .sharedBackgroundVisibility(.hidden)
            }
          }
        }
        .toolbarColorScheme(.dark, for: .navigationBar))
    }

    /// Načtení, živá aktualizace a změna účtu.
    private func withLiveUpdates(_ content: AnyView) -> AnyView {
        AnyView(content
        .task {
            if isProfile, profile.profile == nil { await profile.load() }
            // Řada Stories se načítá souběžně s feedem; její chyba feed neovlivní.
            let stories = stories, reloadsStories = showsStories
            async let tray: Void = reloadsStories ? stories.reload() : ()
            if showsPosts, !feed.loaded { await feed.reload() }
            await tray
        }
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active, showsStories else { return }
            Task { await stories.reload() }
        }
        // Živá aktualizace jen když je feed vidět a aplikace je v popředí.
        .task(id: showsPosts && scenePhase == .active) {
            guard showsPosts, scenePhase == .active else { return }
            let bell = showsPosts && !isProfile && account.user != nil
            if bell { await notifications.refreshBadge() }
            var ticks = 0
            while !Task.isCancelled {
                try? await Task.sleep(for: Self.liveInterval)
                guard !Task.isCancelled else { break }
                await feed.liveTick()
                if isProfile { await profile.load() }
                // Zvoneček stačí obnovit jednou za pár tiků.
                ticks += 1
                if bell, ticks % 4 == 0 { await notifications.refreshBadge() }
            }
        }
        .onChange(of: feed.incoming.map(\.id)) { _, ids in
            if atTop, !ids.isEmpty { withAnimation(.snappy) { feed.showIncoming() } }
        }
        .onChange(of: account.user?.publicId) { _, publicId in
            // Jiný účet nebo odhlášení: řada předchozího účtu (jeho Stories, ledger zobrazení)
            // nesmí zůstat ani při chybě nebo pozdní odpovědi dalšího načtení.
            stories.reset()
            notifications.reset()
            detail = nil
            guard showsPosts, !isPushed else { return }
            Task {
                if tab == .profile {
                    // Můj profil se přepne na nově přihlášeného hráče.
                    profile = SocialProfileModel(publicId: Self.myProfileID(publicId))
                    section = .posts
                    await feed.switchSource(.author(profile.publicId), force: true)
                    await profile.load()
                } else {
                    let stories = stories, reloadsStories = showsStories
                    async let tray: Void = reloadsStories ? stories.reload() : ()
                    await feed.reload()
                    await tray
                }
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .socialPostEdited)) { note in
            guard let post = note.object as? SocialPost else { return }
            feed.replace(post)
            held.replace(post)
            profile.replace(post)
            for (key, posts) in sectionPosts {
                sectionPosts[key] = posts.map { $0.id == post.id ? post : $0 }
            }
        })
    }

    /// Kam se odsud dá jít. Vedle feedu to otevírá `detail`, jinak navigace.
    private func withNavigation(_ content: AnyView) -> AnyView {
        let destinations = withDestinations(content)
        return AnyView((columns ? destinations : withComposer(destinations))
        .onChange(of: notifications.openRequest) { _, _ in openNotificationsFromPush() }
        .onAppear { openNotificationsFromPush() }
        // Klepnutí na @hráče nebo #tag v textu karty.
        .socialLinkRouting(profile: isProfile ? profileTarget : nil, onOpen: columns ? { detail = $0 } : nil))
    }

    /// Nový příspěvek z + ve spodním menu a úprava vlastního.
    private func withComposer(_ content: AnyView) -> AnyView {
        AnyView(content
        .onChange(of: request) { _, _ in takeRequest() }
        .onAppear { takeRequest() }
        .socialComposer(item: $composing) { item in
            SocialComposerView(kind: item.kind, editing: item.editing) { post in
                // Upravený příspěvek nahradí `.socialPostEdited` všude, nový jde nahoru.
                guard item.editing == nil else { return }
                withAnimation(.snappy) { feed.insert(post) }
            }
        })
    }

    private func withDestinations(_ content: AnyView) -> AnyView {
        guard !columns else { return content }
        return AnyView(content
        .navigationDestination(item: $openedPost) { id in postDetail(id) }
        .navigationDestination(isPresented: $showPrivacy) { SocialPrivacySettingsView() }
        .navigationDestination(isPresented: $showNotifications) { SocialNotificationsView() }
        .navigationDestination(isPresented: $showMyProfile) { SocialHomeView(tab: .profile, request: $request) }
        .navigationDestination(item: $profileFor) { author in
            SocialHomeView(tab: .profile, profileID: author.publicId, profileAuthor: author)
        })
    }

    /// Listy, potvrzení a obrazovky přes celé okno.
    private func withSheets(_ content: AnyView) -> AnyView {
        AnyView(content
        .steadySheet(isPresented: $editingBio) {
            SocialBioEditor(initial: profile.profile?.bio ?? "") { bio in await profile.saveBio(bio) }
        }
        .steadySheet(item: $commentsFor) { post in
            SocialCommentsView(post: post) { count in
                feed.setCommentCount(post.id, count)
                profile.setCommentCount(post.id, count)
            }
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .fullScreenCover(item: $reactionsFor) { post in
            SocialReactionsView(post: post)
        }
        .steadyCover(isPresented: $creatingStory) {
            StoryBuilderView(stories: stories)
        }
        // Domluvená online hra: místnost se otevře přes celou obrazovku.
        .socialOnlineCover(feed)
        .steadySheet(isPresented: $reportingProfile) {
            SafetyReportSheet(target: .profile(profileTarget))
        }
        .safetyBlockConfirm(author: $confirmBlockProfile) { author in block(author) }
        .safetyBlockConfirm(author: $confirmUnblockProfile, unblock: true) { author in
            Task { await SafetyCenter.shared.setBlocked(author, false) }
        }
        // „Upravit obsah“ v listu zamítnutí otevře stávající editor (příspěvek se tím znovu nevytváří).
        .safetyEditor(.post) { ref in Task { await editRejected(postID: ref.id) } }
        .safetyEditor(.bio) { _ in editingBio = true }
        .task(id: profileTarget) {
            if isProfile, isPushed { _ = await SafetyCenter.shared.loadBlocks() }
        }
        // Vlastní profil: stav účtu (prohřešky, omezení) pro kartu pod hlavičkou.
        // Stav účtu (prohřešky, omezení): karta na vlastním profilu a zákaz místo editoru.
        .task(id: isProfile && !isPushed) {
            if !isPushed { await SafetyCenter.shared.refreshStanding() }
        }
        .steadySheet(isPresented: $showingStanding, onDismiss: { Task { await SafetyCenter.shared.refreshStanding() } }) {
            NavigationStack { SafetyStandingView() }
                .presentationDragIndicator(.visible)
        }
        .alert("Social", isPresented: Binding(get: { feed.error != nil && feed.loaded && !feed.posts.isEmpty }, set: { if !$0 { feed.error = nil } })) {
            Button("OK") { feed.error = nil }
        } message: {
            Text(feed.error ?? "")
        })
    }

    // MARK: Detail vedle feedu

    @ViewBuilder
    private func detailScreen(_ item: SocialFeedDetail) -> some View {
        switch item {
        case .post(let id):
            postDetail(id)
                .navigationDestination(item: $detailProfile) { author in
                    SocialHomeView(tab: .profile, profileID: author.publicId, profileAuthor: author)
                }
        case .notifications: SocialNotificationsView()
        case .myProfile: SocialHomeView(tab: .profile, request: $request)
        case .profile(let author): SocialHomeView(tab: .profile, profileID: author.publicId, profileAuthor: author)
        case .tag(let tag): SocialTagFeedView(tag: tag)
        }
    }

    /// Příspěvek otevřený vedle feedu, dokud ho feed má v seznamu.
    private var openedInFeed: SocialPost? {
        guard case .post(let id) = detail else { return nil }
        return feed.posts.first { $0.id == id }
    }

    /// Kdo drží příspěvek ukázaný v detailu: feed, nebo `held`, když ho feed ze seznamu vyřadil.
    private func holder(of id: String) -> SocialFeedModel {
        columns && !feed.posts.contains { $0.id == id } ? held : feed
    }

    /// Smazaný nebo skrytý příspěvek nemá vedle feedu zůstat otevřený.
    private func closeDetail(of post: SocialPost) {
        if detail == .post(post.id) { detail = nil }
    }

    // MARK: Příspěvky

    @ViewBuilder
    private var posts: some View {
        if isProfile {
            profileContent
                .detailWidth()
        } else {
            feedContent
        }
    }

    private var feedContent: some View {
        VStack(spacing: 14) {
            if !signedIn {
                notice(icon: "person.crop.circle.badge.exclamationmark", title: "Přihlas se", text: "Příspěvky Dartiqo Social jsou svázané s účtem Dartiqo. Přihlásit se můžeš v profilu.")
            } else {
                if showsStories {
                    // Kroužky jdou až k okrajům obrazovky.
                    SocialStoryRow(model: stories, me: me) { creatingStory = true }
                        .padding(.horizontal, -16)
                }
                // Nadpis Feed s filtrem: klepnutím na nadpis nebo na přepínač vpravo.
                feedHeader
                if feed.isPrivate {
                    notice(icon: "lock.fill", title: "Soukromý profil", text: "Příspěvky uvidíš, až budete kamarádi.")
                } else if !feed.loaded {
                    ProgressView().tint(.white).padding(.top, 40)
                } else if feed.posts.isEmpty {
                    if let error = feed.error {
                        notice(icon: "wifi.exclamationmark", title: "Nepodařilo se načíst", text: error)
                    } else {
                        notice(icon: "sparkles", title: emptyTitle, text: emptyText)
                    }
                }
                LazyVStack(spacing: 14) {
                    ForEach(feed.posts) { post in
                        card(post)
                            .modifier(OpenedPostOutline(opened: detail == .post(post.id)))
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

    /// Tři tečky na profilu: úprava, sdílení a soukromí.
    private var profileMenu: some View {
        let username = profile.profile?.author.username ?? profileAuthor?.username ?? account.user?.username ?? ""
        let mine = profile.profile?.mine ?? !isPushed
        return Menu {
            if mine {
                Button("Upravit profil", systemImage: "pencil.line") { editingBio = true }
            }
            ShareLink(item: "Sleduj @\(username) na Dartiqo Social 🎯") {
                Label("Sdílet profil", systemImage: "square.and.arrow.up")
            }
            if mine {
                Divider()
                Button("Soukromí", systemImage: "lock.shield") { showPrivacy = true }
            } else if let author = profile.profile?.author ?? profileAuthor {
                Divider()
                Button(SafetyText.menuReport, systemImage: "flag") { reportingProfile = true }
                if SafetyCenter.shared.isBlocked(author.publicId) {
                    Button(SafetyText.unblock, systemImage: "hand.raised.slash") { confirmUnblockProfile = author }
                } else {
                    Button(SafetyText.blockMenu(author.username), systemImage: "hand.raised", role: .destructive) { confirmBlockProfile = author }
                }
            }
        } label: {
            Label("Další možnosti", systemImage: "ellipsis")
        }
        .tint(.white)
    }

    /// Profil má vlastní tmavé pozadí, feed žlutý přechod Social.
    @ViewBuilder
    private var backdrop: some View {
        if isProfile {
            SocialProfileBackground().ignoresSafeArea()
        } else {
            SocialBackground().ignoresSafeArea()
        }
    }

    /// Karta příspěvku se všemi akcemi. Ve feedu ji klepnutí otevře v detailu,
    /// v detailu ikona komentářů jen přesune kurzor do pole pod ní.
    private func card(_ post: SocialPost, inDetail: Bool = false) -> some View {
        let feed = inDetail ? holder(of: post.id) : feed
        return SocialPostCard(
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
            onProfile: { openProfile($0, inDetail: inDetail) },
            onOffer: { await feed.offerOpponent(post) },
            onWithdrawOffer: { await feed.withdrawOpponent(post) },
            onCloseOffer: { await feed.closeOpponent(post) },
            onAcceptApplicant: { await feed.acceptOpponent(post, applicant: $0) },
            onPlayOpponent: { await feed.startOpponentLobby(post) },
            onJoinOpponentLobby: { await feed.joinOpponentLobby(post, code: $0) },
            onComments: {
                if inDetail {
                    detailFocus += 1
                } else {
                    open(post, keyboard: true)
                }
            },
            onReactions: { reactionsFor = post },
            onDelete: {
                closeDetail(of: post)
                Task { await feed.delete(post) }
            },
            onHide: post.mine ? nil : {
                closeDetail(of: post)
                Task { await feed.hide(post) }
            },
            onBlock: post.mine ? nil : { block(post.author) },
            onPrivacy: { audience, comments in Task { await feed.setPrivacy(post, audience: audience, comments: comments) } },
            onEdit: { composing = Composing(kind: post.kind, editing: post) },
            onAuthor: { openProfile(post.author, inDetail: inDetail) },
            onOpen: inDetail ? nil : { open(post, keyboard: false) },
            menuInToolbar: inDetail
        )
    }

    /// Klepnutí na push: feed (ne profil, ne vnořená obrazovka) otevře upozornění.
    private func openNotificationsFromPush() {
        guard notifications.pendingOpen, showsPosts, !isProfile, !isPushed else { return }
        notifications.pendingOpen = false
        openNotifications()
    }

    private func openNotifications() {
        if columns { detail = .notifications } else { showNotifications = true }
    }

    private func open(_ post: SocialPost, keyboard: Bool) {
        openWithKeyboard = keyboard
        guard columns else {
            openedPost = post.id
            return
        }
        // Už otevřený příspěvek: ikona komentářů jen přesune kurzor do pole.
        if keyboard, detail == .post(post.id) { detailFocus += 1 }
        detail = .post(post.id)
    }

    /// Po zablokování zmizí hráčovy příspěvky i Stories.
    private func block(_ author: SocialAuthor) {
        Task {
            guard await SafetyCenter.shared.setBlocked(author, true) else { return }
            if case .post(let id) = detail, holder(of: id).posts.first(where: { $0.id == id })?.author.publicId == author.publicId {
                detail = nil
            }
            withAnimation(.snappy) {
                feed.removeAuthor(author.publicId)
                stories.removeAuthor(author.publicId)
            }
        }
    }

    /// Neschválený příspěvek otevře v editoru s jeho obsahem (z feedu, jinak čerstvý ze serveru).
    private func editRejected(postID: String) async {
        var post = feed.posts.first { $0.id == postID }
        if post == nil, let api = SocialAPI() { post = try? await api.post(postID) }
        guard let post, post.mine else { return }
        composing = Composing(kind: post.kind, editing: post)
    }

    // MARK: Profil

    /// Profil: hlavička, záložky s ikonami a příspěvky v mřížce přes celou šířku.
    @ViewBuilder
    private var profileContent: some View {
        if account.user == nil {
            notice(icon: "person.crop.circle.badge.exclamationmark", title: "Přihlas se", text: "Profil na Dartiqo Social je svázaný s účtem Dartiqo. Přihlásit se můžeš v profilu.")
                .padding(.horizontal, 16)
        } else {
            VStack(spacing: 0) {
                SocialProfileHeader(
                    model: profile,
                    fallback: profileAuthor ?? (isPushed ? nil : me),
                    onEditBio: { editingBio = true },
                    onCompose: { composing = Composing(kind: .post) }
                )
                .padding(.bottom, 18)
                if !(profile.profile?.mine ?? !isPushed), SafetyCenter.shared.isBlocked(profileTarget) {
                    Label(SafetyText.blockedNotice, systemImage: "hand.raised.fill")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.7))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(.white.opacity(0.07), in: Capsule())
                        .padding(.bottom, 14)
                }
                if profile.profile?.private == true {
                    notice(icon: "lock.fill", title: "Soukromý profil", text: "Příspěvky uvidíš, až budete kamarádi.")
                        .padding(.horizontal, 16)
                } else {
                    SocialProfileTabBar(sections: sections, selection: sectionSelection)
                        .padding(.bottom, 14)
                    // Nová záložka přijede ze strany, kam se přepnulo, stará odjede
                    // na druhou a rozostří se. Obě leží přes sebe, ne pod sebou.
                    ZStack(alignment: .top) {
                        profileSection(section)
                            .id(section)
                            .transition(.asymmetric(
                                insertion: .modifier(
                                    active: SocialSectionSlide(x: sectionForward ? 80 : -80, blur: 10, opacity: 0, scale: 0.97),
                                    identity: SocialSectionSlide()
                                ),
                                removal: .modifier(
                                    active: SocialSectionSlide(x: sectionForward ? -60 : 60, blur: 8, opacity: 0, scale: 0.97),
                                    identity: SocialSectionSlide()
                                )
                            ))
                    }
                    .frame(maxWidth: .infinity)
                    .animation(.spring(response: 0.48, dampingFraction: 0.86), value: section)
                }
            }
        }
    }

    @ViewBuilder
    private func profileSection(_ section: SocialProfileSection) -> some View {
        let live = source(for: section) == feed.source
        if section == .replies {
            replies
                .padding(.horizontal, 16)
        } else if let posts = posts(in: section) {
            if posts.isEmpty {
                Group {
                    if live, let error = feed.error {
                        notice(icon: "wifi.exclamationmark", title: "Nepodařilo se načíst", text: error)
                    } else {
                        profileEmpty
                    }
                }
                .padding(.horizontal, 16)
            } else {
                let animateIn = Date.now.timeIntervalSince(sectionSwitchedAt) < 0.8
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 3), spacing: 6) {
                    ForEach(Array(posts.enumerated()), id: \.element.id) { index, post in
                        Button { openedPost = post.id } label: {
                            SocialPostTile(post: post, showsAuthor: section != .posts)
                        }
                        .buttonStyle(SocialTileStyle())
                        .modifier(SocialTileAppear(index: index, animate: animateIn))
                        .onAppear {
                            if live, post.id == feed.posts.last?.id { Task { await feed.loadMore() } }
                        }
                    }
                }
                .padding(.horizontal, 12)
                .animation(.snappy, value: posts.map(\.id))
                if live, feed.loadingMore {
                    ProgressView().tint(.white).padding()
                }
            }
        } else {
            ProgressView().tint(.white).padding(.top, 40)
        }
    }

    /// Prázdná záložka profilu: velká ikona v kruhu jako na fotkách.
    private var profileEmpty: some View {
        VStack(spacing: 12) {
            Image(systemName: section.icon)
                .font(.system(size: 28, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 72, height: 72)
                .overlay(Circle().strokeBorder(.white.opacity(0.8), lineWidth: 2))
            Text(emptyTitle)
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(.white)
            Text(emptyText)
                .font(.system(size: 14, weight: .medium))
                .multilineTextAlignment(.center)
                .foregroundStyle(.white.opacity(0.55))
            if section == .posts, profile.profile?.mine == true {
                Button("Přidat první příspěvek") { composing = Composing(kind: .post) }
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Theme.brand)
                    .padding(.top, 2)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 36)
    }

    /// Detail příspěvku (z feedu i z mřížky profilu): karta, souhrn reakcí
    /// a pod ním komentáře s odpověďmi.
    @ViewBuilder
    private func postDetail(_ id: String) -> some View {
        Group {
            if let post = holder(of: id).posts.first(where: { $0.id == id }) {
                SocialCommentsView(
                    post: post,
                    onCount: { count in
                        feed.setCommentCount(post.id, count)
                        held.setCommentCount(post.id, count)
                        profile.setCommentCount(post.id, count)
                    },
                    header: AnyView(card(post, inDetail: true)),
                    autoFocus: openWithKeyboard,
                    focusRequest: detailFocus
                )
            } else {
                ContentUnavailableView("Příspěvek už tu není", systemImage: "square.slash")
            }
        }
        .background { SocialProfileBackground().ignoresSafeArea() }
        .socialLinkRouting()
        .navigationTitle("Příspěvek")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .toolbar {
            if let post = holder(of: id).posts.first(where: { $0.id == id }) {
                ToolbarItem(placement: .principal) { detailStats(post) }
            }
        }
    }

    /// Nahoře v liště detailu: kdy příspěvek vyšel a pod tím počty lajků, komentářů a sdílení.
    /// Klepnutí ukáže, kdo reagoval.
    private func detailStats(_ post: SocialPost) -> some View {
        Button { reactionsFor = post } label: {
            VStack(spacing: 2) {
                Text(post.date.formatted(.dateTime.day().month(.abbreviated).year().hour().minute()))
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(.white)
                HStack(spacing: 10) {
                    detailStat("heart.fill", post.likes, tint: post.liked ? Theme.brand : nil)
                    detailStat("bubble.right.fill", post.comments)
                    detailStat("arrow.2.squarepath", post.reposts ?? 0)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 3)
            .lineLimit(1)
            .fixedSize()
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(post.likes == 0)
        .animation(.snappy, value: post.likes)
        .animation(.snappy, value: post.comments)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(post.date.formatted(date: .long, time: .shortened))
        .accessibilityValue("\(post.likes) lajků, \(post.comments) komentářů, \(post.reposts ?? 0) sdílení")
        .accessibilityHint(post.likes > 0 ? "Ukáže, kdo reagoval" : "")
    }

    private func detailStat(_ icon: String, _ count: Int, tint: Color? = nil) -> some View {
        HStack(spacing: 3) {
            Image(systemName: icon)
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(tint ?? .white.opacity(0.5))
            Text("\(count)")
                .font(.system(size: 12, weight: .semibold).monospacedDigit())
                .foregroundStyle(.white.opacity(0.7))
                .contentTransition(.numericText())
        }
    }

    /// Záložka Odpovědi: komentáře hráče i s příspěvky.
    @ViewBuilder
    private var replies: some View {
        if !profile.repliesLoaded {
            ProgressView().tint(.white).padding(.top, 40)
        } else if profile.replies.isEmpty {
            notice(icon: "bubble.left.and.bubble.right", title: "Žádné odpovědi",
                   text: profile.profile?.mine ?? true ? "Tvoje komentáře u příspěvků se objeví tady." : "Hráč zatím nic nekomentoval.")
        } else {
            LazyVStack(spacing: 12) {
                ForEach(profile.replies) { reply in
                    SocialReplyCard(reply: reply) { commentsFor = reply.post }
                        .onAppear {
                            if reply.id == profile.replies.last?.id { Task { await profile.loadMoreReplies() } }
                        }
                }
                if profile.repliesLoadingMore {
                    ProgressView().tint(.white).padding()
                }
            }
        }
    }

    private static let topID = "social-top"

    /// „Nové příspěvky“ s avatary autorů. Klepnutí je vloží nahoru a odjede k nim.
    private func incomingPill(_ action: @escaping () -> Void) -> some View {
        let authors = Array(Dictionary(grouping: feed.incoming, by: \.author.username).values.compactMap(\.first).prefix(3))
        let count = feed.incoming.count
        return Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: "arrow.up")
                    .font(.system(size: 13, weight: .heavy))
                HStack(spacing: -8) {
                    ForEach(authors, id: \.id) { post in
                        SocialAvatar(author: post.author, size: 24)
                            .overlay(Circle().strokeBorder(Theme.brand, lineWidth: 2))
                    }
                }
                Text(count == 1 ? "1 nový příspěvek" : (2...4).contains(count) ? "\(count) nové příspěvky" : "\(count) nových příspěvků")
                    .font(.system(size: 14, weight: .bold))
            }
            .foregroundStyle(.black)
            .padding(.leading, 14)
            .padding(.trailing, 16)
            .frame(height: 40)
            .background(Theme.brand, in: Capsule())
            .shadow(color: .black.opacity(0.35), radius: 12, y: 4)
        }
        .buttonStyle(SocialTileStyle())
        .sensoryFeedback(.impact(weight: .light), trigger: count)
    }

    /// Já jako autor, pro okamžité zobrazení vlastní selfie reakce.
    private var me: SocialAuthor? {
        account.user.map { SocialAuthor(publicId: $0.publicId ?? "", username: $0.username, first: $0.first, last: $0.last, photo: $0.photo) }
    }

    /// Můj profil na serveru. Uložený účet nemusí publicId znát, pak se pošle „me“.
    static func myProfileID(_ publicId: String?) -> String {
        guard let publicId, !publicId.isEmpty else { return "me" }
        return publicId
    }

    private var emptyTitle: String {
        switch (tab, feed.source) {
        case (.profile, .bookmarks): "Nic uloženého"
        case (.profile, .reposts): "Žádné reposty"
        case (.profile, _): "Zatím nic"
        case (_, .friends): "Kamarádi mlčí"
        default: "Buď první"
        }
    }

    private var emptyText: String {
        switch (tab, feed.source) {
        case (.profile, .bookmarks): "Klepni na záložku u příspěvku a najdeš ho tady."
        case (.profile, .reposts): isPushed ? "Hráč zatím nic nesdílel." : "Příspěvky, které sdílíš dál, najdeš tady."
        case (.profile, _) where isPushed: "Hráč zatím nic nepřidal."
        case (.profile, _): "Tvoje příspěvky se objeví tady. Sdílej Moment, výsledek zápasu nebo fotku."
        case (_, .friends): "Tvoji kamarádi zatím nic nepřidali."
        default: "Zatím tu nic není. Přidej první příspěvek."
        }
    }

    /// Všichni hráči, nebo jen kamarádi: ovladač přes celou šířku, žlutý jezdec přejede na vybranou stranu.
    private var friendsOnly: Bool { feed.source == .friends }

    private func selectScope(_ source: SocialFeedModel.Source) {
        guard feed.source != source else { return }
        withAnimation(.spring(response: 0.42, dampingFraction: 0.78)) { feed.source = source }
        Task { await feed.switchSource(source, force: true) }
    }

    /// Velký nadpis Feed bez šipky. Klepnutím se otevře výběr, pod ním žlutě, co se ukazuje.
    /// Vpravo malý přepínač Všichni / Přátelé se žlutým kolečkem, které přejede.
    private var feedHeader: some View {
        HStack(alignment: .center, spacing: 12) {
            Menu {
                Picker("Zobrazit", selection: Binding(get: { feed.source }, set: { selectScope($0) })) {
                    Label("Všichni hráči", systemImage: "globe.europe.africa.fill").tag(SocialFeedModel.Source.everyone)
                    Label("Jen přátelé", systemImage: "person.2.fill").tag(SocialFeedModel.Source.friends)
                }
            } label: {
                VStack(alignment: .leading, spacing: 0) {
                    Text("Feed")
                        .font(.system(size: 34, weight: .black).width(.expanded))
                        .foregroundStyle(.white)
                    Text(friendsOnly ? "Jen přátelé" : "Všichni hráči")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(Theme.brand)
                        .contentTransition(.interpolate)
                        .id(friendsOnly)
                        .transition(.asymmetric(
                            insertion: .move(edge: .bottom).combined(with: .opacity),
                            removal: .move(edge: .top).combined(with: .opacity)
                        ))
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Feed, \(friendsOnly ? "jen přátelé" : "všichni hráči")")
            .accessibilityHint("Vybere, čí příspěvky se ukazují.")
            Spacer(minLength: 0)
            scopeToggle
        }
        .padding(.horizontal, 4)
        .padding(.bottom, 2)
        .clipped()
        .sensoryFeedback(.selection, trigger: feed.source)
    }

    /// Kompaktní přepínač: dvě kolečka s ikonou, vybrané je žluté.
    private var scopeToggle: some View {
        HStack(spacing: 2) {
            scopeButton("Všichni", icon: "globe.europe.africa.fill", .everyone)
            scopeButton("Přátelé", icon: "person.2.fill", .friends)
        }
        .padding(4)
        .glassEffect(.regular, in: .capsule)
        .overlay(Capsule().strokeBorder(.white.opacity(0.1)))
    }

    private func scopeButton(_ title: String, icon: String, _ source: SocialFeedModel.Source) -> some View {
        let selected = feed.source == source
        return Button {
            selectScope(source)
        } label: {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(selected ? .black : .white.opacity(0.7))
                .symbolEffect(.bounce, value: selected)
                .frame(width: 42, height: 42)
                .background {
                    if selected {
                        Circle()
                            .fill(Theme.brand)
                            .shadow(color: Theme.brand.opacity(0.45), radius: 10, y: 2)
                            .matchedGeometryEffect(id: "scope", in: scopeSlider)
                    }
                }
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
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

    /// Nápis Dartiqo Social uprostřed horní lišty.
    private var header: some View {
        VStack(spacing: 1) {
            Text("DARTIQO")
                .font(.system(size: 10, weight: .semibold))
                .kerning(1)
                .foregroundStyle(.white.opacity(0.6))
            // „o“ je ovál jako kapsle: rovný nahoře i dole, zaoblené jen konce.
            // Výška odpovídá malým písmenům, spodek sedí na účaří.
            HStack(alignment: .firstTextBaseline, spacing: 0) {
                Text("S")
                Capsule()
                    .strokeBorder(lineWidth: 3.0)
                    .frame(width: 27, height: 10.8)
                    .alignmentGuide(.firstTextBaseline) { $0.height - 0.2 }
                    .padding(.horizontal, 1.2)
                    .accessibilityHidden(true)
                Text("cial")
            }
            .font(.system(size: 18, weight: .bold).width(.expanded))
            .kerning(-0.6)
            .foregroundStyle(.white)
        }
        .fixedSize()
        .modifier(SocialRefreshFade(active: refreshingTitle))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Dartiqo Social")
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

    /// Odsazení obsahu pod lištou.
    private static let headerTop: CGFloat = 8
}

/// Otevřený příspěvek má vedle detailu ve feedu žlutý okraj.
private struct OpenedPostOutline: ViewModifier {
    var opened: Bool
    @Environment(\.besideList) private var besideList

    func body(content: Content) -> some View {
        content.overlay {
            if opened, besideList {
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .strokeBorder(Theme.brand, lineWidth: 2)
                    .allowsHitTesting(false)
            }
        }
    }
}

/// Drží kopii otevřeného příspěvku, ať detail přežije, když ho feed vyřadí ze seznamu.
/// Teprve potom se zeptá serveru, jestli příspěvek pořád existuje.
private struct HoldsOpenedPost: ViewModifier {
    var post: SocialPost?
    var held: SocialFeedModel
    var isOpen: (SocialFeedDetail) -> Bool

    func body(content: Content) -> some View {
        content.onChange(of: post, initial: true) { old, new in
            if let new {
                held.hold(new)
            } else if let old, isOpen(.post(old.id)) {
                Task { await held.verifyHeld() }
            }
        }
    }
}

/// Teplé světlo značky shora: žlutá pod stavovým řádkem přejde přes jantar a spálenou oranžovou do černé.
/// Oranžová končí kousek pod hlavičkou Social, níž už je čistá černá.
/// Barvy jdou přes odstín, ne přes průhlednost, takže přechod nezešedne do olivové.
struct SocialBackground: View {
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

/// Posun, rozostření a průhlednost obsahu záložky při přepnutí.
private struct SocialSectionSlide: ViewModifier {
    var x: CGFloat = 0
    var blur: CGFloat = 0
    var opacity: Double = 1
    var scale: CGFloat = 1

    func body(content: Content) -> some View {
        content
            .scaleEffect(scale, anchor: .top)
            .offset(x: x)
            .blur(radius: blur)
            .opacity(opacity)
    }
}

/// Dlaždice po přepnutí záložky naskakují jedna po druhé.
private struct SocialTileAppear: ViewModifier {
    var index: Int
    var animate: Bool
    @State private var shown = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        let hidden = animate && !shown && !reduceMotion
        content
            .opacity(hidden ? 0 : 1)
            .scaleEffect(hidden ? 0.86 : 1)
            .offset(y: hidden ? 16 : 0)
            .onAppear {
                guard animate, !shown else { return }
                withAnimation(.spring(response: 0.5, dampingFraction: 0.78).delay(0.06 + Double(min(index, 11)) * 0.035)) {
                    shown = true
                }
            }
    }
}

/// Nadpis v horní liště se při obnově potažením schová (zmenší a rozostří) a pak vrátí.
struct SocialRefreshFade: ViewModifier {
    var active: Bool

    func body(content: Content) -> some View {
        content
            .opacity(active ? 0 : 1)
            .scaleEffect(active ? 0.85 : 1)
            .blur(radius: active ? 6 : 0)
    }
}

#if DEBUG
extension SocialHomeView {
    /// Feed vedle detailu s ukázkovými příspěvky, bez sítě a bez účtu.
    init(preview feed: SocialFeedModel, columns: Bool = true, opened: SocialFeedDetail? = nil,
         request: Binding<SocialComposeRequest?> = .constant(nil)) {
        self.init(tab: .feed, columns: columns, request: request)
        assumeSignedIn = true
        _feed = State(initialValue: feed)
        _detail = State(initialValue: opened)
    }
}

enum SocialFeedPreviewData {
    static func post(_ id: Int, _ author: SocialAuthor, _ body: String, ago seconds: TimeInterval, mine: Bool = false,
                     likes: Int = 0, comments: Int = 0, liked: Bool = false) -> SocialPost {
        SocialPost(id: "post\(id)", cursor: id, kind: .text, body: body, createdAt: SocialMessagesPreviewData.ago(seconds),
                   author: author, mine: mine, hidden: false, likes: likes, comments: comments, liked: liked)
    }

    @MainActor static func filledModel() -> SocialFeedModel {
        let model = SocialFeedModel(source: .everyone)
        let posts = [
            post(5, SocialMessagesPreviewData.anna, "Dnes konečně padla 180! Trénink na dvacítkách se vyplácí 🎯", ago: 300, likes: 12, comments: 3, liked: true),
            post(4, SocialMessagesPreviewData.petr, "Kdo jde ve čtvrtek na #liga? Hledáme čtvrtého do týmu.", ago: 5400, likes: 4, comments: 6),
            post(3, SocialMessagesPreviewData.eva, "Checkout 121 přes T20, T11, D14. Pořád se mi klepou ruce.", ago: 9000, mine: true, likes: 21, comments: 1),
            post(2, SocialMessagesPreviewData.jan, "Nové šipky dorazily. 23 gramů a sedí v ruce líp než ty staré.", ago: 86_400, likes: 2)
        ]
        // Nejstarší první: každý další jde nahoru.
        model.hold(posts[posts.count - 1])
        for post in posts.dropLast().reversed() { model.insert(post) }
        return model
    }
}

#Preview("Feed vedle detailu", traits: .landscapeLeft) {
    SocialHomeView(preview: SocialFeedPreviewData.filledModel(), opened: .post("post5"))
        .environmentObject(AppStore())
        .environment(SocialSwitch())
        .preferredColorScheme(.dark)
}
#endif
