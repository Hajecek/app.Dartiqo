import SwiftUI
import Combine

struct RootView: View {
    @EnvironmentObject private var store: AppStore
    @ObservedObject private var account = DartiqoAccount.shared
    @Environment(\.scenePhase) private var scenePhase
    @State private var launching = true
    @State private var launchLeaving = false
    @State private var minimumElapsed = false

    var body: some View {
        ZStack {
            content
                .environment(\.launchCovering, launching)
                .overlay {
                    if hidesContentInBackground { PrivacyCover() }
                }
            if launching {
                LaunchView(leaving: launchLeaving) { launching = false }
                    .zIndex(1)
            }
        }
        // Dartiqo Safety Shield: proužek kontroly, potvrzení a list s výsledkem nad celou appkou.
        .safetyHost()
        .task {
            // Ikona se zaostří za 0,6 s a ještě chvíli ostře drží, než se rozpadne.
            try? await Task.sleep(for: .milliseconds(850))
            minimumElapsed = true
        }
        .onChange(of: minimumElapsed && contentReady, initial: true) { _, done in
            guard done, launching, !launchLeaving else { return }
            // Pod úvodem se teď poprvé kreslí obsah. Rozpad počká, až to proběhne,
            // jinak by se prach na začátku zasekl.
            Task {
                try? await Task.sleep(for: .milliseconds(350))
                launchLeaving = true
            }
        }
    }

    /// Po přihlášení se profil k účtu teprve váže, launch screen počká, než je hotovo.
    private var contentReady: Bool {
        guard !store.needsRecovery else { return true }
        if let user = account.user { return store.profile?.accountID == user.id }
        if account.isGuest { return guestBound }
        return true
    }

    private var guestBound: Bool { store.profile != nil && store.profile?.accountID == nil }

    /// Zámek po startu i po návratu, když už uběhla zvolená doba na pozadí.
    private var needsBiometricGate: Bool {
        InactivityLock.shouldPrompt(
            enabled: store.data.biometricLock,
            hasProfile: store.profile != nil,
            locked: store.locked,
            inactiveAt: store.inactiveAt,
            now: Date(),
            sceneIsActive: scenePhase == .active,
            grace: store.lockGrace
        )
    }

    /// V přepínači aplikací nemá být vidět skóre, dokud je zámek zapnutý.
    private var hidesContentInBackground: Bool {
        scenePhase == .background && store.data.biometricLock && store.profile != nil && !needsBiometricGate && !store.needsRecovery
    }

    @ViewBuilder private var content: some View {
        Group {
            if CalibrationDemo.isOn { NavigationStack { BoardCalibrationView() } }
            else if FantasyDemo.opensAtLaunch { FantasyHomeView() }
            else if let demo = SocialDemo.screen { demo }
            else if store.needsRecovery { StorageRecoveryView() }
            else if needsBiometricGate { LockView(promptsAutomatically: !launching) }
            else if let user = account.user {
                if store.profile?.accountID != user.id {
                    ProgressView()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .task { store.bindAccount(user) }
                }
                else { MainTabView() }
            }
            else if account.isGuest {
                if !guestBound {
                    ProgressView()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .task { store.bindGuest() }
                }
                else { MainTabView() }
            }
            else { DartiqoWelcomeView() }
        }
    }
}

struct MainTabView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.horizontalSizeClass) private var sizeClass
    @State private var resumeMatch = false
    @State private var showFantasy = false
    /// Social nebo Fantasy na okamžik po klepnutí, viz `bounce`.
    @State private var detour: AppSection?
    @State private var profileZoom = ProfileZoom()
    @State private var social = SocialSwitch()

    var body: some View {
        // Potažením se z čárek u data rozvine ciferník a odhalí sociální síť Dartiqo.
        SocialDialTransition {
            tabs
        } socialScreen: {
            SocialRootView()
                .environmentObject(store)
        }
        .environment(social)
        // Klepnutí na push ze Social: přepne se na sociální síť.
        .onChange(of: SocialNotificationsModel.shared.openRequest) { _, _ in social.set(open: true) }
        // Push o zprávě: také Social, chat otevře záložka Zprávy.
        .onChange(of: SocialMessagesModel.shared.openRequest) { _, _ in social.set(open: true) }
        .onAppear {
            if SocialNotificationsModel.shared.pendingOpen || SocialMessagesModel.shared.pendingOpen {
                social.set(open: true)
            }
        }
    }

    private var section: Binding<AppSection> {
        Binding(
            get: { detour ?? store.section },
            set: { item in
                switch item {
                // Social není záložka: přepne celou appku vlnou a lišta zůstane na původní záložce.
                case .social:
                    bounce(item)
                    social.set(open: true)
                case .fantasy:
                    bounce(item)
                    showFantasy = true
                default: store.section = item
                }
            }
        )
    }

    /// Lišta na iPhonu se po odmítnutém výběru vrátí sama. Postranní panel iPadu ne: zůstal by na
    /// položce, která nemá vlastní obsah, a po návratu ze Social by byla obrazovka černá. Výběr se
    /// proto na jedno překreslení přijme a hned vrátí, tím se panel srovná s otevřenou záložkou.
    private func bounce(_ item: AppSection) {
        if sizeClass == .regular { detour = item }
    }

    /// Moduly jsou jen v postranním panelu širokého okna. Když se okno zúží, zůstane v liště
    /// ten právě otevřený, ať zmenšení okna nezahodí rozdělanou práci.
    private func hidesModule(_ item: AppSection) -> Bool {
        sizeClass == .compact && store.section != item
    }

    private var tabs: some View {
        TabView(selection: section) {
            Tab("Domů", systemImage: "house.fill", value: AppSection.home) {
                NavigationStack { HomeView() }
                    .id(store.homeStackGeneration)
            }
            Tab("Moje hry", systemImage: "clock.arrow.circlepath", value: AppSection.history) {
                Group {
                    if WideLayout.usesColumns {
                        HistoryView(columns: true)
                    } else {
                        NavigationStack { HistoryView() }
                    }
                }
                .id(store.homeGeneration)
            }
            Tab("Trénink", systemImage: "scope", value: AppSection.training) {
                NavigationStack { TrainingCenterView() }
                    .id(store.homeGeneration)
            }
            // Social není záložka: klepnutí přepne vlnou do Social (stejné místo jako Dartiqo v Social).
            // Ikona je široké O jako na záložce Social uvnitř sociální sítě.
            Tab("Social", image: "SocialWideO", value: AppSection.social) {
                Color.black
            }
            TabSection("Hrát") {
                Tab("Ranked", systemImage: "shield.lefthalf.filled", value: AppSection.ranked) {
                    ModuleTab { RankedHomeView() }
                }
                .hidden(hidesModule(.ranked))
                Tab("Online", systemImage: "globe", value: AppSection.online) {
                    ModuleTab { OnlineHomeView() }
                }
                .hidden(hidesModule(.online))
                Tab("Kariéra", systemImage: "trophy.fill", value: AppSection.career) {
                    ModuleTab { NavigationStack { CareerHomeView() } }
                }
                .hidden(hidesModule(.career))
                Tab("Turnaje", systemImage: "flag.checkered", value: AppSection.tournaments) {
                    ModuleTab { NavigationStack { TournamentHubView() } }
                }
                .hidden(hidesModule(.tournaments))
                Tab("Fantasy", systemImage: "person.2.fill", value: AppSection.fantasy) {
                    Color.black
                }
                .hidden(hidesModule(.fantasy))
            }
            .defaultVisibility(.hidden, for: .tabBar)
        }
        // iPad: lišta nahoře, rozbalitelná do postranního panelu. Telefon a úzké okno: lišta dole.
        .tabViewStyle(.sidebarAdaptable)
        .onChange(of: detour) { _, item in
            if item != nil { detour = nil }
        }
        .fullScreenCover(isPresented: $showFantasy) { FantasyHomeView() }
        .tabViewBottomAccessory(isEnabled: store.activeMatch != nil && !store.localSetupCoversBar) {
            if let match = store.activeMatch {
                MatchTabAccessory(match: match) {
                    store.tapHaptic()
                    resumeMatch = true
                }
            }
        }
        .overlay { ProfileZoomHost() }
        .overlay(alignment: .top) {
            if let notice = store.exitNotice {
                MatchExitToast(notice: notice) {
                    store.exitNotice = nil
                    store.tapHaptic()
                    resumeMatch = true
                } onClose: {
                    if store.exitNotice?.id == notice.id { store.exitNotice = nil }
                }
                .id(notice.id)
            }
        }
        .environment(profileZoom)
        .fullScreenCover(isPresented: $resumeMatch) {
            NavigationStack { MatchView() }
                .environmentObject(store)
        }
        .onChange(of: store.homeGeneration) { _, _ in
            resumeMatch = false
            store.showProfile = false
            store.localSetupCoversBar = false
        }
        .onChange(of: store.activeMatch == nil) { _, gone in
            if gone { resumeMatch = false }
        }
        .onOpenURL { url in
            guard url == MatchActivityAttributes.openURL, store.activeMatch != nil else { return }
            resumeMatch = true
        }
    }
}

/// Modul otevřený jako záložka: nemá co zavírat, odchod z něj přepne na Domů. Moduly jsou vždy tmavé.
private struct ModuleTab<Content: View>: View {
    @EnvironmentObject private var store: AppStore
    @ViewBuilder var content: Content

    var body: some View {
        content
            .environment(\.closeModule, { store.section = .home })
            .environment(\.colorScheme, .dark)
            .id(store.homeGeneration)
    }
}

/// Plovoucí stav rozehraného zápasu nad tab barem. V nové hře i u Hrát lokálně je schovaný — návrat je v horní liště.
private struct MatchTabAccessory: View {
    @Environment(\.tabViewBottomAccessoryPlacement) private var placement
    var match: Match
    var onOpen: () -> Void

    var body: some View {
        Button(action: onOpen) {
            switch placement {
            case .inline:
                inline
            case .expanded, .none:
                expanded
            @unknown default:
                expanded
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibilityLabel)
    }

    private var expanded: some View {
        HStack(spacing: 12) {
            Image(systemName: match.finished ? "flag.checkered" : "play.circle.fill")
                .font(.title2)
                .foregroundStyle(Theme.brand)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 1) {
                Text(matchup)
                    .font(AppFont.body(15, weight: .semibold))
                    .lineLimit(1)
                Text(detail)
                    .font(AppFont.caption(12))
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
                    .lineLimit(1)
            }

            Spacer(minLength: 8)

            if !match.finished {
                Text(scoreText)
                    .font(AppFont.title(22, weight: .bold))
                    .monospacedDigit()
                    .foregroundStyle(Theme.brand)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }

            Image(systemName: "chevron.right")
                .font(.caption.weight(.bold))
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
        }
        .padding(.horizontal, 4)
        // Bez toho by prázdné místo mezi jmény a skóre nereagovalo, na iPadu většina proužku.
        // Přesah míří k okrajům proužku a výšku nemění.
        .contentShape(Rectangle().inset(by: -8))
    }

    private var inline: some View {
        HStack(spacing: 6) {
            Image(systemName: match.finished ? "flag.checkered" : "play.fill")
            Text(match.finished ? "Výsledek" : scoreText)
                .monospacedDigit()
        }
        .font(AppFont.caption(13, weight: .bold))
        .lineLimit(1)
        .foregroundStyle(Theme.brand)
    }

    private var matchup: String {
        switch match.players.count {
        case 1: return match.players[0].name
        case 2: return "\(match.players[0].name) vs \(match.players[1].name)"
        default: return match.players.map(\.name).joined(separator: " · ")
        }
    }

    private var detail: String {
        if match.finished {
            if let winner = match.winner, match.players.indices.contains(winner) {
                return "Vyhrál \(match.players[winner].name)"
            }
            return "Zápas skončil"
        }
        if match.players.count == 1 { return "Skóre \(liveScore)" }
        return "\(liveScore) · na tahu \(match.currentPlayer.name)"
    }

    private var scoreText: String {
        figure(match.currentState)
    }

    /// Skóre všech hráčů v pořadí sestavy. U dvou hráčů jako „321 : 180“.
    private var liveScore: String {
        let values = match.states.map(figure)
        if match.players.count <= 2 {
            return values.joined(separator: " : ")
        }
        return match.players.indices.map { "\(match.players[$0].name) \(values[$0])" }.joined(separator: " · ")
    }

    private func figure(_ state: PlayerState) -> String {
        switch match.config.mode {
        case .x01:
            return "\(state.remaining)"
        case .cricket, .countUp:
            return "\(state.points)"
        case .aroundClock:
            return state.clockTarget > 20 ? "Bull" : "\(state.clockTarget)"
        }
    }

    private var accessibilityLabel: String {
        if match.finished { return "\(matchup). \(detail). Zobrazit výsledek." }
        return "Rozehraný zápas. \(matchup). \(detail). Pokračovat ve hře."
    }
}

#if DEBUG
#Preview("Bez zápasu") {
    RootView().dartiqoPreview(PreviewSupport.store(activeMatch: false))
}

#Preview("Rozehraný zápas") {
    RootView().dartiqoPreview(PreviewSupport.store(activeMatch: true))
}
#endif

extension EnvironmentValues {
    /// Úvodní animace aplikace ještě překrývá obsah. Animace na obrazovce pod ní počkají.
    @Entry var launchCovering = false
}
