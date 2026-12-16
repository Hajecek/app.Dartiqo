import SwiftUI

@main struct DartiqoApp: App {
    @UIApplicationDelegateAdaptor(PushRegistrar.self) private var pushRegistrar
    @StateObject private var store = AppStore()
    @ObservedObject private var account = DartiqoAccount.shared
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            RootView()
                .tournamentDeepLinks()
                .environmentObject(store)
                .scrollIndicators(.hidden)
                .tint(Theme.action)
                .preferredColorScheme(store.data.appearance == "system" ? nil : store.data.appearance == "dark" ? .dark : .light)
                .task {
                    await account.refresh(into: store)
                    account.startWatching(store: store)
                    if account.isSignedIn {
                        // Odznak Zpráv správně hned, i když záložka Zprávy ještě nebyla otevřená.
                        Task { await SocialMessagesModel.shared.refreshCounts() }
                        if scenePhase == .active { SocialActivityReporter.shared.foreground() }
                        await pushRegistrar.registerForPushes()
                    }
                }
                .onChange(of: account.user?.id) { _, _ in
                    // Jiný účet nebo odhlášení: zprávy i číslo na ikoně patřily předchozímu.
                    SocialMessagesModel.shared.reset()
                    SocialNotificationsModel.shared.reset()
                    TournamentHubModel.shared.reset()
                    // Aktivita patří přihlášenému účtu: po změně hlásit znovu od začátku.
                    SocialActivityReporter.shared.stop()
                    guard account.isSignedIn else { return }
                    if scenePhase == .active { SocialActivityReporter.shared.foreground() }
                    Task { await SocialNotificationsModel.shared.refreshBadge() }
                    Task { await SocialMessagesModel.shared.refreshCounts() }
                    Task {
                        await pushRegistrar.registerForPushes()
                        if let token = pushRegistrar.currentToken() {
                            await account.uploadPushToken(token)
                        }
                    }
                }
                .onReceive(NotificationCenter.default.publisher(for: .dartiqoPushToken)) { note in
                    guard let token = note.object as? String else { return }
                    Task { await account.uploadPushToken(token) }
                }
                .onReceive(NotificationCenter.default.publisher(for: .dartiqoPushReceived)) { note in
                    handlePush(PushRoute(userInfo: note.userInfo), open: false)
                }
                .onReceive(NotificationCenter.default.publisher(for: .dartiqoPushOpened)) { note in
                    handlePush(PushRoute(userInfo: note.userInfo), open: true)
                }
                .onAppear {
                    MomentStore.shared.onChange = { Task { await account.syncMoments(store) } }
                    if let route = PushRegistrar.pendingRoute {
                        PushRegistrar.pendingRoute = nil
                        handlePush(route, open: true)
                    }
                }
                // $data hlásí novou hodnotu ještě před zápisem, proto se zápas čte z ní, ne ze store
                .onReceive(store.$data) { data in
                    account.syncLive(data.selectedProfile.flatMap { data.activeMatches[$0.uuidString] }, store: store)
                }
                .onChange(of: account.user) { _, _ in account.syncLive(store.activeMatch, store: store) }
                // Nee .task(id:): zrušení by přerušilo rozběhnuté odesílání
                .onChange(of: "\(account.user?.id ?? 0)|\(store.matchSyncKey)", initial: true) { _, _ in
                    Task { await account.syncMatches(store) }
                }
                .onChange(of: account.liveSharing) { _, _ in account.syncLive(store.activeMatch, store: store) }
                .onChange(of: scenePhase) { _, phase in
                    // Odchod z aplikace web pauzne hned. Návrat pauzu zruší, i když tabule ještě drží starý snímek.
                    account.setLiveAway(phase != .active)
                    if phase == .active || store.activeMatch != nil {
                        account.syncLive(store.activeMatch, store: store)
                    }
                    if phase == .active {
                        if let route = PushRegistrar.pendingRoute {
                            handlePush(route, open: true)
                        }
                        account.startWatching(store: store)
                        store.noteReturned()
                        // Číslo na ikoně podle skutečně nepřečtených upozornění.
                        if account.isSignedIn {
                            SocialActivityReporter.shared.foreground()
                            Task { await SocialNotificationsModel.shared.refreshBadge() }
                            Task { await SocialMessagesModel.shared.refreshCounts() }
                        }
                        Task {
                            await account.refresh(into: store)
                            await account.syncMatches(store)
                        }
                    }
                    if phase == .background {
                        SocialActivityReporter.shared.background()
                        account.stopWatching()
                        store.noteLeftForeground()
                        store.flushSave()
                    }
                }
                .alert("Ukládání", isPresented: Binding(get: { store.storageError != nil }, set: { if !$0 { store.storageError = nil } })) {
                    Button("Rozumím") { store.storageError = nil }
                } message: { Text(store.storageError ?? "") }
        }
    }

    private func handlePush(_ route: PushRoute, open: Bool) {
        if open { PushRegistrar.pendingRoute = nil }
        let type = route.type
        // Zpráva nebo žádost o zprávu: klepnutí otevře Social → Zprávy → daný chat.
        // Musí být před obecným `social.`, jinak by se otevřel seznam upozornění.
        if route.isMessage {
            if open {
                store.section = .home
                SocialMessagesModel.shared.requestOpen(chat: route.conversationId)
            }
            Task { await SocialMessagesModel.shared.refreshCounts() }
            return
        }
        // Tournament Hub: nový turnaj z Radaru, změna, zrušení, připomenutí. Klepnutí otevře detail.
        if let type, type.hasPrefix("tournament.") {
            if open, let id = route.tournamentId {
                TournamentDeepLink.shared.open(id)
            }
            return
        }
        // Social: lajk, komentář, sledování… Klepnutí otevře upozornění v Social.
        if let type, type.hasPrefix("social.") {
            if open {
                store.section = .home
                SocialNotificationsModel.shared.requestOpen()
            }
            Task { await SocialNotificationsModel.shared.refreshBadge() }
            return
        }
        guard type == "friend.request" || type == "friend.accepted" else { return }
        if open {
            store.section = .home
            store.showProfile = true
            store.openFriends = true
        }
        Task { await store.refreshAccountFriends() }
    }
}
