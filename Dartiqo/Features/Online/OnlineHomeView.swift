import SwiftUI
import Combine

/// Kam má online obrazovka skočit hned po otevření zvenku (třeba ze Social). Bez vstupu se otevře seznam jako dřív.
enum OnlineStart: Hashable, Identifiable {
    /// Rovnou do už existující místnosti.
    case room(String)
    /// Připojit se kódem lobby a pak do místnosti.
    case join(String)

    var id: String {
        switch self {
        case .room(let id): "room-\(id)"
        case .join(let code): "join-\(code)"
        }
    }
}

enum OnlineRoute: Hashable {
    case create
    case join
    case room(String)
    case edit(String)
}

/// Stav online lobby a zápasu. Skóre drží server, telefon ho jen zobrazuje a posílá šipku.
@MainActor
final class OnlineSession: ObservableObject {
    @Published var current: OnlineMatch?
    @Published var match: OnlineMatch?
    @Published var invites: [OnlineInvite] = []
    @Published var lobbyInvites: [OnlineLobbyInvite] = []
    @Published var lobbies: [OnlineLobby] = []
    /// Bilance jen z online zápasů. Lokální hry se do ní nepočítají.
    @Published var completion: MatchCompletionSnapshot?
    @Published var friends: [FriendLink] = []
    @Published var notice: String?
    /// Krátké potvrzení, které na chvíli vyjede nahoře a zase zmizí. Číslo ho spustí znovu i se stejným textem.
    @Published private(set) var toast: OnlineToast?
    @Published var busy = false
    @Published var loaded = false
    /// Stažené profilové fotky podle cesty na serveru. Cesta nese revizi, takže nová fotka má nový klíč.
    @Published private(set) var photos: [String: Data] = [:]
    /// Kdy naposledy přišla odpověď ze serveru k otevřenému zápasu. Server podle dotazů ví, že je hráč u zápasu.
    @Published private(set) var lastContact = Date()
    /// Do kdy se musí vrátit soupeř, který ztratil spojení. Nil, když je soupeř připojený.
    @Published private(set) var opponentDeadline: Date?

    private var api: DartiqoAPI? { DartiqoAccount.shared.api }
    private var loadingPhotos: Set<String> = []

    func photo(_ path: String?) -> Data? {
        guard let data = path.flatMap({ photos[$0] }), !data.isEmpty else { return nil }
        return data
    }

    private func loadPhotos(_ paths: [String?]) {
        guard let api else { return }
        let missing = Set(paths.compactMap { $0 }).subtracting(photos.keys).subtracting(loadingPhotos)
        for path in missing {
            loadingPhotos.insert(path)
            Task {
                let data = await api.downloadImage(path)
                loadingPhotos.remove(path)
                // Prázdná data si pamatují nedostupnou fotku, ať ji polling nestahuje pořád dokola.
                photos[path] = data ?? Data()
            }
        }
    }
    /// Zneplatní rozjeté načtení seznamu, když mezitím vznikne nebo skončí zápas.
    private var hallToken = 0

    func loadHall() async {
        guard let api, !busy else { return }
        let token = hallToken
        do {
            async let current = api.currentOnline()
            async let invites = api.onlineInvites()
            // Ranked má vlastní obrazovku a hledání soupeře, v online seznamu se neukazuje.
            async let hall = api.onlineLobbies(kind: "classic")
            let match = try await current
            let incoming = try await invites
            let listed = try await hall
            guard token == hallToken else { return }
            self.current = match
            self.invites = incoming
            lobbies = listed.lobbies
            if let completion = listed.completion { self.completion = completion }
            loadPhotos(listed.lobbies.map(\.host.photo) + (match?.players.map(\.photo) ?? []))
            loaded = true
        } catch {
            guard token == hallToken else { return }
            notice = error.localizedDescription
            loaded = true
        }
    }

    func clearToast(_ shown: OnlineToast) {
        if toast == shown { toast = nil }
    }

    func returnToHall() {
        hallToken += 1
        current = nil
        match = nil
        notice = nil
    }

    func open(_ id: String) async {
        guard let api else { return }
        do {
            let snapshot = try await api.onlineMatch(id)
            if let next = snapshot.match { apply(next) }
            lobbyInvites = snapshot.lobbyInvites
            if match?.status == "lobby", friends.isEmpty {
                friends = (try? await api.friendBook())?.friends ?? []
                loadPhotos(friends.map(\.user.photo))
            }
        } catch {
            notice = error.localizedDescription
        }
    }

    func pull(_ id: String) async {
        guard !busy else { return }
        await fetch(id)
    }

    func create(_ settings: OnlineLobbySettings) async -> String? {
        if let current, current.isOpen {
            notice = "Už máš otevřené lobby. Nejdřív ho opusť."
            return nil
        }
        return await perform {
            let created = try await $0.createOnline(settings)
            apply(created)
            current = created
            return created.id
        }
    }

    func update(_ settings: OnlineLobbySettings) async -> Bool {
        guard let id = match?.id else { return false }
        let saved = await perform { api in
            let snapshot = try await api.updateOnline(id, settings: settings)
            if let next = snapshot.match {
                apply(next)
                current = next
            }
            lobbyInvites = snapshot.lobbyInvites
            return id
        }
        return saved != nil
    }

    func joinPublic(_ lobby: OnlineLobby) async -> String? {
        await perform {
            let joined = try await $0.joinPublicOnline(lobby.id)
            apply(joined)
            current = joined
            return joined.id
        }
    }

    func join(code: String) async -> String? {
        let normalized = code.uppercased().filter { !$0.isWhitespace }
        return await perform {
            let joined = try await $0.joinOnline(code: normalized)
            apply(joined)
            current = joined
            return joined.id
        }
    }

    func accept(_ inviteID: Int) async -> String? {
        await perform {
            let joined = try await $0.acceptOnlineInvite(inviteID)
            apply(joined)
            invites.removeAll { $0.id == inviteID }
            current = joined
            return joined.id
        }
    }

    func decline(_ inviteID: Int) async {
        guard let api else { return }
        do {
            try await api.declineOnlineInvite(inviteID)
            invites.removeAll { $0.id == inviteID }
        } catch {
            notice = error.localizedDescription
        }
    }

    func setReady(_ ready: Bool) async {
        guard let id = match?.id else { return }
        _ = await perform { api in
            apply(try await api.setOnlineReady(id, ready: ready))
            return id
        }
    }

    func start() async {
        guard let id = match?.id else { return }
        _ = await perform { api in
            apply(try await api.startOnline(id))
            return id
        }
    }

    func invite(_ userId: Int) async {
        guard let api, let id = match?.id, !busy else { return }
        busy = true
        defer { busy = false }
        do {
            _ = try await api.inviteOnline(id, userId: userId)
            notice = nil
            toast = OnlineToast(text: "Pozvánka je odeslaná.", serial: (toast?.serial ?? 0) + 1)
            await fetch(id)
        } catch let failure as OnlineFailure {
            if let next = failure.match { apply(next) }
            notice = failure.message
        } catch {
            notice = error.localizedDescription
        }
    }

    func abandon() async -> Bool {
        guard let api, let match else { return true }
        hallToken += 1
        busy = true
        defer { busy = false }
        do {
            try await api.abandonOnline(match.id)
            if current?.id == match.id { current = nil }
            self.match = nil
            return true
        } catch {
            notice = error.localizedDescription
            return false
        }
    }

    /// Konečný stav zápasu, třeba po vlastním vzdání, kdy už ho session nesleduje.
    func finalMatch(_ id: String) async -> OnlineMatch? {
        guard let api else { return nil }
        return try? await api.onlineMatch(id).match
    }

    private func fetch(_ id: String) async {
        guard let api, let snapshot = try? await api.onlineMatch(id), let next = snapshot.match else { return }
        apply(next)
        if current?.id == next.id { current = next }
        if next.status == "lobby" { lobbyInvites = snapshot.lobbyInvites }
    }

    private func perform(_ work: (DartiqoAPI) async throws -> String) async -> String? {
        guard let api else {
            notice = "Přihlas se k účtu Dartiqo."
            return nil
        }
        hallToken += 1
        busy = true
        defer { busy = false }
        do {
            let id = try await work(api)
            notice = nil
            return id
        } catch let failure as OnlineFailure {
            if let next = failure.match { apply(next) }
            notice = failure.message
            return failure.match?.member == true ? failure.match?.id : nil
        } catch {
            notice = error.localizedDescription
            return nil
        }
    }

    /// Odpověď na šipku z online zápasu. Starší stav než ten, co už telefon má, se zahodí.
    func adopt(_ next: OnlineMatch) {
        apply(next)
        if current?.id == next.id { current = next }
    }

    func refresh(_ id: String) async {
        await fetch(id)
    }

    private func apply(_ next: OnlineMatch) {
        lastContact = Date()
        if let match, match.id == next.id, next.seq < match.seq { return }
        match = next
        if let away = next.disconnectedOpponent {
            let left = TimeInterval(away.graceLeft ?? next.grace)
            // Termín se drží od prvního výpadku, ať odpočet neskáče s každou odpovědí o pár desetin.
            let deadline = Date().addingTimeInterval(left)
            if let current = opponentDeadline, abs(current.timeIntervalSince(deadline)) < 3 {} else { opponentDeadline = deadline }
        } else if opponentDeadline != nil {
            opponentDeadline = nil
        }
        loadPhotos(next.players.map(\.photo))
    }
}

struct OnlineHomeView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.closeModule) private var closeModule
    @EnvironmentObject private var store: AppStore
    @ObservedObject private var account = DartiqoAccount.shared
    @StateObject private var session = OnlineSession()
    @State private var path: [OnlineRoute] = []
    @State private var setupNotice: String?
    @State private var pendingJoin: OnlineLobby?
    /// Rozehraný zápas se otevře sám jen jednou, ať jde z něj odejít zpátky do seznamu.
    @State private var autoOpened: String?
    @State private var showCompletion = false
    @State private var page = PageShape.last
    private let start: OnlineStart?

    /// Přihlášený hráč ve velkém okně: založení a kód jsou v kartách vlevo, ne ve spodní liště.
    private var wide: Bool { page == .wide && account.user != nil }

    init(start: OnlineStart? = nil) {
        self.start = start
        if case .room(let id) = start { _path = State(initialValue: [.room(id)]) }
    }

    /// Přes obrazovku se online zavře, v záložce iPadu přepne na Domů.
    private func close() {
        if let closeModule { closeModule() } else { dismiss() }
    }

    private var mine: OnlineMatch? {
        guard let current = session.current, current.isOpen else { return nil }
        return current
    }

    var body: some View {
        NavigationStack(path: $path) {
            Group {
                if account.user == nil {
                    signedOut
                } else {
                    hall
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.black.ignoresSafeArea())
            .navigationTitle("")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(.hidden, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                // Bez spodní lišty není čím online zavřít.
                if wide, closeModule == nil {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("Zavřít", systemImage: "xmark") { close() }
                    }
                }
                if account.user != nil {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button { showCompletion = true } label: {
                            OnlineCompletionBadge(completion: session.completion)
                        }
                    }
                }
            }
            .sheet(isPresented: $showCompletion) {
                OnlineCompletionSheet(completion: session.completion)
                    .environmentObject(store)
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if !wide { hallMenu }
            }
            .tracksPage($page)
            .navigationDestination(for: OnlineRoute.self) { route in
                destination(route)
                    .toolbar(closeModule == nil ? .automatic : .hidden, for: .tabBar)
            }
        }
        .preferredColorScheme(.dark)
        .task(id: path.isEmpty) { await watchHall() }
        .task {
            // Vstup zvenku: připojení kódem. Místnost (`.room`) je už v `path`.
            guard case .join(let code) = start, account.user != nil else { return }
            // Chybu ukáže seznam sám (`session.notice`).
            if let id = await session.join(code: code) { path = [.room(id)] }
        }
        .confirmationDialog(
            "Tvoje lobby se zruší",
            isPresented: Binding(get: { pendingJoin != nil }, set: { if !$0 { pendingJoin = nil } }),
            titleVisibility: .visible,
            presenting: pendingJoin
        ) { lobby in
            Button("Připojit se k \(lobby.host.name)") { join(lobby) }
            Button("Zůstat", role: .cancel) {}
        } message: { _ in
            Text("Můžeš být jen v jednom lobby. Když se připojíš jinam, to svoje opustíš.")
        }
    }

    @ViewBuilder
    private func destination(_ route: OnlineRoute) -> some View {
        switch route {
        case .create:
            SetupView(
                mode: .x01,
                onHome: { close() },
                online: OnlineSetupMode(finish: finishSetup),
                onlineNotice: $setupNotice
            )
        case .join:
            OnlineJoinView(session: session, onHome: { close() }) { id in path = [.room(id)] }
        case .room(let id):
            OnlineRoomView(
                session: session,
                matchID: id,
                onLeave: leaveRoom,
                onCancel: leaveToHome,
                onEdit: { path.append(.edit(id)) }
            )
        case .edit(let id):
            if let match = session.match, match.id == id {
                SetupView(
                    mode: .x01,
                    preset: preset(for: match),
                    onHome: { close() },
                    online: OnlineSetupMode(
                        editing: true,
                        isPublic: match.isPublic,
                        finish: saveSettings
                    ),
                    onlineNotice: $setupNotice
                )
            }
        }
    }

    private func watchHall() async {
        guard account.user != nil, path.isEmpty else { return }
        while !Task.isCancelled {
            await session.loadHall()
            if let live = mine, live.isLive, autoOpened != live.id, path.isEmpty {
                autoOpened = live.id
                path = [.room(live.id)]
                return
            }
            try? await Task.sleep(for: .seconds(3))
            if !path.isEmpty { return }
        }
    }

    private func preset(for match: OnlineMatch) -> SetupDraft {
        var draft = SetupDraft(mode: .x01)
        draft.config = match.playRules.config
        return draft
    }

    private func finishSetup(_ draft: SetupDraft, settings: OnlineLobbySettings) async {
        setupNotice = nil
        guard let id = await session.create(settings) else {
            setupNotice = session.notice
            return
        }
        if let friendID = draft.seats.compactMap(\.friendID).first,
           let friend = store.friends.first(where: { $0.id == friendID }) {
            if let accountID = friend.accountID {
                await session.invite(accountID)
            } else {
                session.notice = "\(friend.name) nemá účet Dartiqo, pozvánka neodešla. V lobby pozvi kamaráda, který účet má."
            }
        }
        path = [.room(id)]
    }

    private func saveSettings(_ draft: SetupDraft, settings: OnlineLobbySettings) async {
        setupNotice = nil
        if await session.update(settings) {
            if case .edit = path.last { path.removeLast() }
        } else {
            setupNotice = session.notice
        }
    }

    private func leaveRoom() {
        session.returnToHall()
        path = []
    }

    /// Zrušené lobby i vzdání zápasu zavře celý online kryt a ukáže Domů.
    private func leaveToHome() {
        session.returnToHall()
        close()
    }

    private func tryJoin(_ lobby: OnlineLobby) {
        if let mine, mine.status == "lobby" {
            pendingJoin = lobby
        } else {
            join(lobby)
        }
    }

    private func join(_ lobby: OnlineLobby) {
        Task {
            if let id = await session.joinPublic(lobby) {
                path = [.room(id)]
            } else {
                await session.loadHall()
            }
        }
    }

    // MARK: Obrazovky

    private var signedOut: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                OnlineHeader(
                    eyebrow: "Online",
                    title: "Hrát online",
                    subtitle: "Online zápas je na účtu. Přihlas se, ať můžeš založit lobby, připojit se k ostatním nebo přijmout pozvánku od kamaráda."
                )
                HStack(spacing: 14) {
                    OnlineTileIcon(symbol: "person.crop.circle.badge.plus")
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Účet Dartiqo")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(.white)
                        Text("Statistiky, kamarádi a online lobby na všech zařízeních.")
                            .font(.system(size: 13))
                            .foregroundStyle(.white.opacity(0.5))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 0)
                }
                .padding(16)
                .modifier(LobbyPanel())
            }
            .padding(.horizontal, 20)
            .padding(.top, 20)
            .padding(.bottom, 20)
            .frame(maxWidth: 760, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
    }

    private var hall: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 30) {
                OnlineHeader(
                    eyebrow: "Online",
                    title: "Hrát online",
                    subtitle: "Připoj se do otevřeného lobby, vstup kódem, nebo založ vlastní zápas."
                )
                if let notice = session.notice, !notice.isEmpty {
                    OnlineNotice(text: notice)
                }
                MainAside(wide: wide, gap: 28, spacing: 30, narrow: 720, asideFirst: true) {
                    if wide {
                        startCards
                            .aside()
                    }
                    if let mine {
                        VStack(alignment: .leading, spacing: 12) {
                            OnlineSectionHeader(title: mine.isLive ? "Rozehráno" : "Tvoje lobby")
                            myLobbyCard(mine)
                        }
                        .aside()
                    }
                    if !session.invites.isEmpty {
                        invitesSection
                            .aside()
                    }
                    lobbyList
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 20)
            .padding(.bottom, 20)
            .frame(maxWidth: wide ? MainAside.widest : 760, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .scrollIndicators(.hidden)
        .refreshable { await session.loadHall() }
    }

    /// Založení zápasu a vstup kódem jako velké karty vlevo. V užším okně je nese spodní lišta.
    private var startCards: some View {
        // Každý hráč může mít jen jedno lobby. Dokud nějaké má, nové nezaloží.
        let blocked = mine != nil
        return VStack(spacing: 14) {
            NavigationLink(value: OnlineRoute.create) {
                startCard(
                    symbol: "plus",
                    title: "Vytvořit zápas",
                    detail: blocked ? "Nejdřív opusť lobby, ve kterém jsi." : "Nastav hru a počkej na soupeře.",
                    accent: !blocked
                )
            }
            .buttonStyle(OnlinePressScale())
            .disabled(blocked)
            .opacity(blocked ? 0.5 : 1)
            NavigationLink(value: OnlineRoute.join) {
                startCard(symbol: "number", title: "Mám kód", detail: "Vstup do lobby od kamaráda.", accent: false)
            }
            .buttonStyle(OnlinePressScale())
        }
    }

    private func startCard(symbol: String, title: String, detail: String, accent: Bool) -> some View {
        let shape = RoundedRectangle(cornerRadius: 24, style: .continuous)
        return HStack(spacing: 14) {
            Image(systemName: symbol)
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(accent ? Theme.brand : .black)
                .frame(width: 48, height: 48)
                .background(accent ? Color.black : Theme.brand, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 20, weight: .heavy).width(.expanded))
                    .kerning(-0.4)
                    .foregroundStyle(accent ? .black : .white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text(detail)
                    .font(.system(size: 14))
                    .foregroundStyle(accent ? .black.opacity(0.65) : .white.opacity(0.5))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .multilineTextAlignment(.leading)
            Spacer(minLength: 0)
        }
        .padding(18)
        .frame(maxWidth: .infinity, minHeight: accent ? 104 : 88, alignment: .leading)
        .background(accent ? Theme.brand : Color(white: 0.085), in: shape)
        .overlay(shape.strokeBorder(Color.white.opacity(accent ? 0 : 0.06), lineWidth: 1))
        .contentShape(shape)
        .accessibilityElement(children: .combine)
    }

    /// Spodní lišta jako v průvodci zápasem: Domů, vstup kódem a založení zápasu.
    private var hallMenu: some View {
        GlassEffectContainer(spacing: 10) {
            HStack(spacing: 10) {
                if closeModule == nil {
                    Button { close() } label: {
                        Image(systemName: "house.fill")
                            .font(.title3.weight(.semibold))
                            .foregroundStyle(.primary)
                            .frame(width: 56, height: 56)
                            .contentShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .glassEffect(.regular.interactive(), in: Circle())
                    .accessibilityLabel("Domů")
                }

                if account.user == nil {
                    Button {
                        close()
                        account.leaveGuest()
                    } label: {
                        HStack(spacing: 8) {
                            Text("Přihlásit se").font(.headline)
                            Image(systemName: "arrow.right").font(.subheadline.weight(.bold))
                        }
                        .foregroundStyle(Color.black)
                        .frame(maxWidth: .infinity, minHeight: 56)
                        .contentShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .glassEffect(.regular.tint(Theme.brand).interactive(), in: Capsule())
                } else {
                    NavigationLink(value: OnlineRoute.join) {
                        HStack(spacing: 8) {
                            Image(systemName: "number")
                                .font(.subheadline.weight(.bold))
                            Text("Kód")
                                .font(.headline)
                        }
                        .foregroundStyle(.primary)
                        .frame(maxWidth: .infinity, minHeight: 56)
                        .contentShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .glassEffect(.regular.interactive(), in: Capsule())
                    .accessibilityLabel("Připojit kódem")
                    .accessibilityHint("Vstup do lobby kódem")

                    // Každý hráč může mít jen jedno lobby. Dokud nějaké má, nové nezaloží.
                    let blocked = mine != nil
                    NavigationLink(value: OnlineRoute.create) {
                        HStack(spacing: 8) {
                            Text("Vytvořit")
                                .font(.headline)
                            Image(systemName: "plus")
                                .font(.subheadline.weight(.bold))
                        }
                        .foregroundStyle(blocked ? Color.white.opacity(0.35) : Color.black)
                        .frame(maxWidth: .infinity, minHeight: 56)
                        .contentShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .disabled(blocked)
                    .glassEffect(blocked ? .regular : .regular.tint(Theme.brand).interactive(), in: Capsule())
                    .accessibilityLabel("Vytvořit zápas")
                    .accessibilityHint(blocked ? "Už máš otevřené lobby. Nejdřív ho opusť." : "")
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
        .padding(.bottom, 6)
        .frame(maxWidth: 760)
        .frame(maxWidth: .infinity)
    }

    /// Vlastní lobby nebo rozehraný zápas jako karta hry z průvodce.
    private func myLobbyCard(_ match: OnlineMatch) -> some View {
        let shape = RoundedRectangle(cornerRadius: 26, style: .continuous)
        let colors = match.playRules.gameMode.tileColors
        let symbol = match.isLive ? "target" : match.playRules.gameMode.symbol
        let title = match.isLive ? "Rozehraný zápas" : (match.isHost ? "Tvoje lobby" : "Jsi v lobby")
        return Button { path = [.room(match.id)] } label: {
            VStack(alignment: .leading, spacing: 18) {
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: symbol)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 42, height: 42)
                        .background(
                            LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing),
                            in: RoundedRectangle(cornerRadius: 13, style: .continuous)
                        )
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 8) {
                            Text(title)
                                .font(.system(size: 20, weight: .heavy).width(.expanded))
                                .kerning(-0.4)
                                .foregroundStyle(.white)
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)
                            if match.isLive {
                                OnlinePill(text: "LIVE")
                            }
                        }
                        Text(lobbyLine(match))
                            .font(.system(size: 13))
                            .foregroundStyle(.white.opacity(0.5))
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)
                    }
                    Spacer(minLength: 4)
                    Image(systemName: "arrowtriangle.right.fill")
                        .font(.system(size: 10))
                        .foregroundStyle(.white.opacity(0.55))
                        .padding(.top, 6)
                        .accessibilityHidden(true)
                }
                HStack(spacing: 0) {
                    hallSeat(match, slot: 0)
                    Text("VS")
                        .font(.system(size: 16, weight: .black).width(.expanded))
                        .foregroundStyle(Theme.brand)
                        .frame(width: 44)
                        .accessibilityHidden(true)
                    hallSeat(match, slot: 1)
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                ZStack(alignment: .bottomTrailing) {
                    Color(white: 0.085)
                    RadialGradient(colors: [(colors.first ?? Theme.brand).opacity(0.22), .clear], center: .topLeading, startRadius: 0, endRadius: 240)
                    Image(systemName: symbol)
                        .font(.system(size: 130, weight: .bold))
                        .foregroundStyle((colors.first ?? .white).opacity(0.08))
                        .offset(x: 30, y: 30)
                        .accessibilityHidden(true)
                }
            }
            .clipShape(shape)
            .overlay(shape.strokeBorder(Theme.brand, lineWidth: 1.5))
            .contentShape(shape)
        }
        .buttonStyle(OnlinePressScale())
        .accessibilityElement(children: .combine)
    }

    private func hallSeat(_ match: OnlineMatch, slot: Int) -> some View {
        let player = match.players.first { $0.slot == slot }
        return VStack(spacing: 6) {
            if let player {
                Avatar(name: player.name, size: 52, photo: hallPhoto(player))
                    .padding(3)
                    .overlay(Circle().strokeBorder(player.ready ? Theme.positive : Color.white.opacity(0.16), lineWidth: 2))
                Text(player.you ? "Ty" : player.name)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            } else {
                Image(systemName: "person.badge.plus")
                    .font(.title3)
                    .foregroundStyle(Theme.brand)
                    .frame(width: 58, height: 58)
                    .background(Theme.brand.opacity(0.08), in: Circle())
                    .overlay(
                        Circle().strokeBorder(Theme.brand.opacity(0.7), style: StrokeStyle(lineWidth: 1.5, dash: [4, 3]))
                    )
                Text("Volné")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.5))
            }
        }
        .frame(maxWidth: .infinity)
    }

    private func hallPhoto(_ player: OnlinePlayer) -> Data? {
        if player.you, let mine = store.profile?.photoJPEG { return mine }
        return session.photo(player.photo)
    }

    private func lobbyLine(_ match: OnlineMatch) -> String {
        var parts: [String] = []
        if let code = match.code, !match.isLive { parts.append("Kód \(code)") }
        parts.append(match.playRules.summary)
        if !match.isLive { parts.append("\(match.players.count)/2") }
        return parts.joined(separator: " · ")
    }

    private var invitesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            OnlineSectionHeader(title: "Pozvánky", value: "\(session.invites.count)")
            ForEach(session.invites) { invite in
                VStack(alignment: .leading, spacing: 16) {
                    HStack(spacing: 14) {
                        Text(String(invite.from.prefix(1)).uppercased())
                            .font(.system(size: 18, weight: .heavy))
                            .foregroundStyle(.black)
                            .frame(width: 44, height: 44)
                            .background(Theme.brand, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 4) {
                            Text("\(invite.from) tě zve")
                                .font(.system(size: 17, weight: .semibold))
                                .foregroundStyle(.white)
                                .lineLimit(1)
                            Text("@\(invite.username) · \(invite.summary)")
                                .font(.system(size: 13))
                                .foregroundStyle(.white.opacity(0.5))
                                .lineLimit(2)
                        }
                        Spacer(minLength: 0)
                    }
                    HStack(spacing: 10) {
                        Button { Task { await session.decline(invite.id) } } label: {
                            Text("Odmítnout")
                                .font(.headline)
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity, minHeight: 50)
                                .background(Color.white.opacity(0.08), in: Capsule())
                        }
                        .buttonStyle(OnlinePressScale())
                        Button {
                            Task {
                                if let id = await session.accept(invite.id) { path = [.room(id)] }
                            }
                        } label: {
                            Text("Přijmout")
                                .font(.headline)
                                .foregroundStyle(.black)
                                .frame(maxWidth: .infinity, minHeight: 50)
                                .background(Theme.brand, in: Capsule())
                        }
                        .buttonStyle(OnlinePressScale())
                    }
                    .disabled(session.busy)
                }
                .padding(16)
                .modifier(LobbyPanel(highlight: true))
            }
        }
    }

    private var lobbyList: some View {
        let open = session.lobbies.filter(\.open).count
        return VStack(alignment: .leading, spacing: 12) {
            OnlineSectionHeader(
                title: "Otevřená lobby",
                value: session.loaded && open > 0 ? "\(open) volných" : nil
            )
            if !session.loaded {
                ProgressView()
                    .tint(Theme.brand)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 40)
                    .modifier(LobbyPanel())
            } else if session.lobbies.isEmpty {
                VStack(spacing: 10) {
                    OnlineTileIcon(symbol: "dot.radiowaves.left.and.right", filled: false, size: 56)
                    Text("Teď nikdo nečeká")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(.white)
                    Text("Založ vlastní veřejný zápas a ostatní se k tobě připojí.")
                        .font(.system(size: 13))
                        .foregroundStyle(.white.opacity(0.5))
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 28)
                .padding(.horizontal, 16)
                .modifier(LobbyPanel())
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(session.lobbies.enumerated()), id: \.element.id) { index, lobby in
                        if index > 0 { OnlineRowDivider(leading: 82) }
                        lobbyRow(lobby)
                    }
                }
                .modifier(LobbyPanel())
            }
        }
    }

    private func lobbyRow(_ lobby: OnlineLobby) -> some View {
        let colors = lobby.playRules.gameMode.tileColors
        return HStack(spacing: 14) {
            Avatar(name: lobby.host.name, size: 52, photo: session.photo(lobby.host.photo))
                .padding(3)
                .overlay(
                    Circle().strokeBorder(
                        LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing),
                        lineWidth: 2
                    )
                )
            VStack(alignment: .leading, spacing: 5) {
                Text(lobby.host.name)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                Text(lobby.playRules.summary)
                    .font(.system(size: 13))
                    .foregroundStyle(.white.opacity(0.5))
                    .lineLimit(2)
                HStack(spacing: 6) {
                    OnlinePill(text: lobby.playRules.gameMode.shortTitle.uppercased(), accent: false)
                    OnlinePill(text: "\(lobby.seated)/2", accent: lobby.open)
                }
            }
            Spacer(minLength: 8)
            if lobby.open {
                OnlineCapsuleButton(title: "Připojit") { tryJoin(lobby) }
                    .disabled(session.busy)
                    .opacity(session.busy ? 0.45 : 1)
            } else {
                Text("Plné")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.35))
            }
        }
        .padding(14)
        .accessibilityElement(children: .combine)
    }
}

private struct OnlineJoinView: View {
    @ObservedObject var session: OnlineSession
    var onHome: () -> Void
    var onOpen: (String) -> Void
    @State private var code = ""
    @FocusState private var focus: Bool
    /// Chyba z posledního pokusu. Zmizí, jakmile hráč kód upraví.
    @State private var failure: String?
    /// Každý neúspěšný pokus políčky zatřese.
    @State private var shakes = 0
    @State private var caretOn = true

    /// Stejná abeceda jako generátor kódů na serveru, bez zaměnitelných 0, O, 1 a I.
    private static let alphabet = Set("ABCDEFGHJKLMNPQRSTUVWXYZ23456789")
    private static let length = 6

    private var complete: Bool { code.count == Self.length }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 32) {
                OnlineHeader(
                    eyebrow: "Připojit kódem",
                    title: "Zadej kód",
                    subtitle: "Šest znaků, které ti poslal hostitel lobby."
                )

                VStack(spacing: 18) {
                    codeField
                        .modifier(Shake(amount: CGFloat(shakes)))
                        .animation(.linear(duration: 0.4), value: shakes)
                    progress
                }
                .padding(.horizontal, 2)

                if let failure {
                    OnlineNotice(text: failure)
                        .transition(.opacity.combined(with: .move(edge: .top)))
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 20)
            .frame(maxWidth: 560, alignment: .leading)
            .frame(maxWidth: .infinity)
            .animation(.smooth(duration: 0.3), value: failure)
        }
        .scrollDismissesKeyboard(.interactively)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black.ignoresSafeArea())
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .safeAreaInset(edge: .bottom, spacing: 0) { joinBar.readableWidth(560) }
        .onAppear { focus = true }
        .onChange(of: code) { _, next in
            let cleaned = Self.clean(next)
            if cleaned != next { code = cleaned }
            failure = nil
        }
        .task {
            // Blikající kurzor v aktivním políčku jako u systémového pole.
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(530))
                caretOn.toggle()
            }
        }
        .sensoryFeedback(.error, trigger: shakes)
    }

    /// Šest políček ve dvou trojicích nad skrytým polem. Klepnutí kamkoli otevře klávesnici.
    private var codeField: some View {
        let characters = Array(code)
        return ZStack {
            TextField("", text: $code)
                .focused($focus)
                .textInputAutocapitalization(.characters)
                .autocorrectionDisabled()
                .keyboardType(.asciiCapable)
                .textContentType(.oneTimeCode)
                .submitLabel(.join)
                .onSubmit(join)
                .foregroundStyle(.clear)
                .tint(.clear)
                .frame(height: 1)
                .opacity(0.02)
                .accessibilityLabel("Kód lobby")
                .accessibilityValue(code.map(String.init).joined(separator: " "))

            HStack(spacing: 8) {
                ForEach(0..<3, id: \.self) { index in tile(index, characters: characters) }
                Capsule()
                    .fill(Color.white.opacity(0.25))
                    .frame(width: 10, height: 3)
                    .padding(.horizontal, 2)
                ForEach(3..<Self.length, id: \.self) { index in tile(index, characters: characters) }
            }
            .animation(.snappy(duration: 0.2), value: code)
            .contentShape(Rectangle())
            .onTapGesture { focus = true }
            .accessibilityHidden(true)
        }
    }

    private func tile(_ index: Int, characters: [Character]) -> some View {
        let filled = index < characters.count
        let active = focus && !complete && index == characters.count
        let shape = RoundedRectangle(cornerRadius: 18, style: .continuous)
        return ZStack {
            if filled {
                Text(String(characters[index]))
                    .font(.system(size: 34, weight: .black).width(.expanded))
                    .foregroundStyle(failure != nil ? Color.red : Theme.brand)
                    .transition(.scale(scale: 0.6).combined(with: .opacity))
            } else if active {
                Capsule()
                    .fill(Theme.brand)
                    .frame(width: 3, height: 32)
                    .opacity(caretOn ? 1 : 0)
                    .animation(.easeInOut(duration: 0.15), value: caretOn)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: 78)
        .background(tileFill(filled: filled), in: shape)
        .overlay(shape.strokeBorder(tileStroke(active: active, filled: filled), lineWidth: active || complete ? 2 : 1))
        .scaleEffect(active ? 1.04 : 1)
    }

    private func tileFill(filled: Bool) -> Color {
        if failure != nil { return Color.red.opacity(0.10) }
        if complete { return Theme.brand.opacity(0.10) }
        return filled ? Color(white: 0.11) : Color(white: 0.085)
    }

    private func tileStroke(active: Bool, filled: Bool) -> Color {
        if failure != nil { return Color.red.opacity(0.8) }
        if complete || active { return Theme.brand }
        return filled ? Color.white.opacity(0.18) : Color.white.opacity(0.06)
    }

    /// Šest teček pod kódem: kolik znaků zbývá.
    private var progress: some View {
        HStack(spacing: 6) {
            ForEach(0..<Self.length, id: \.self) { index in
                Capsule()
                    .fill(index < code.count ? Theme.brand : Color.white.opacity(0.12))
                    .frame(width: index < code.count ? 18 : 8, height: 6)
            }
        }
        .animation(.smooth(duration: 0.25), value: code.count)
        .accessibilityHidden(true)
    }

    /// Stejná lišta jako v průvodci: Domů a hlavní akce.
    private var joinBar: some View {
        GlassEffectContainer(spacing: 10) {
            HStack(spacing: 10) {
                Button(action: onHome) {
                    Image(systemName: "house.fill")
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(.primary)
                        .frame(width: 56, height: 56)
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .glassEffect(.regular.interactive(), in: Circle())
                .accessibilityLabel("Domů")

                // Prázdný kód se vkládá ze schránky, rozepsaný se stejným tlačítkem smaže.
                ZStack {
                    if code.isEmpty {
                        CodePasteControl { text in code = Self.clean(text) }
                            .frame(width: 56, height: 56)
                            .accessibilityLabel("Vložit kód ze schránky")
                        .transition(.scale.combined(with: .opacity))
                    } else {
                        Button {
                            code = ""
                            focus = true
                        } label: {
                            Image(systemName: "delete.left")
                                .font(.title3.weight(.semibold))
                                .foregroundStyle(.primary)
                                .frame(width: 56, height: 56)
                                .contentShape(Circle())
                        }
                        .buttonStyle(.plain)
                        .glassEffect(.regular.interactive(), in: Circle())
                        .accessibilityLabel("Smazat kód")
                        .transition(.scale.combined(with: .opacity))
                    }
                }
                .frame(width: 56, height: 56)
                .animation(.smooth(duration: 0.25), value: code.isEmpty)

                Button(action: join) {
                    HStack(spacing: 8) {
                        Text(session.busy ? "Vstupuju…" : "Vstoupit")
                            .font(.headline)
                        if session.busy {
                            ProgressView().tint(.black)
                        } else {
                            Image(systemName: "arrow.right")
                                .font(.subheadline.weight(.bold))
                        }
                    }
                    .foregroundStyle(complete ? Color.black : Color.secondary)
                    .frame(maxWidth: .infinity, minHeight: 56)
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .glassEffect(complete ? .regular.tint(Theme.brand).interactive() : .regular, in: Capsule())
                .disabled(session.busy || !complete)
                .animation(.smooth(duration: 0.25), value: complete)
                .accessibilityHint(complete ? "Vstoupí do lobby" : "Nejdřív zadej celý kód")
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
        .padding(.bottom, 6)
    }

    private func join() {
        guard complete, !session.busy else { return }
        Task {
            if let id = await session.join(code: code) {
                onOpen(id)
            } else {
                failure = session.notice ?? "Kód nesedí. Zkontroluj ho a zkus to znovu."
                shakes += 1
            }
        }
    }

    private static func clean(_ raw: String) -> String {
        String(raw.uppercased().filter { alphabet.contains($0) }.prefix(length))
    }
}

/// Systémové tlačítko Vložit ve velikosti ostatních koleček v liště.
/// Na rozdíl od vlastního tlačítka se iOS nezeptá „Povolit vložení?“.
private struct CodePasteControl: UIViewRepresentable {
    var onPaste: (String) -> Void

    func makeUIView(context: Context) -> UIView {
        let target = PasteTarget()
        target.onPaste = onPaste
        let configuration = UIPasteControl.Configuration()
        configuration.displayMode = .iconOnly
        configuration.cornerStyle = .capsule
        configuration.baseBackgroundColor = UIColor(white: 0.16, alpha: 1)
        configuration.baseForegroundColor = .white
        let control = UIPasteControl(configuration: configuration)
        control.target = target
        control.translatesAutoresizingMaskIntoConstraints = false
        target.addSubview(control)
        NSLayoutConstraint.activate([
            control.leadingAnchor.constraint(equalTo: target.leadingAnchor),
            control.trailingAnchor.constraint(equalTo: target.trailingAnchor),
            control.topAnchor.constraint(equalTo: target.topAnchor),
            control.bottomAnchor.constraint(equalTo: target.bottomAnchor)
        ])
        return target
    }

    func updateUIView(_ view: UIView, context: Context) {
        (view as? PasteTarget)?.onPaste = onPaste
    }

    final class PasteTarget: UIView {
        var onPaste: ((String) -> Void)?

        override init(frame: CGRect) {
            super.init(frame: frame)
            pasteConfiguration = UIPasteConfiguration(forAccepting: NSString.self)
        }

        required init?(coder: NSCoder) { nil }

        override func paste(itemProviders: [NSItemProvider]) {
            guard let provider = itemProviders.first(where: { $0.canLoadObject(ofClass: NSString.self) }) else { return }
            _ = provider.loadObject(ofClass: NSString.self) { [weak self] value, _ in
                guard let text = value as? String else { return }
                DispatchQueue.main.async { self?.onPaste?(text) }
            }
        }
    }
}

/// Vodorovné zatřesení po špatném kódu.
private struct Shake: GeometryEffect {
    var amount: CGFloat
    var animatableData: CGFloat {
        get { amount }
        set { amount = newValue }
    }

    func effectValue(size: CGSize) -> ProjectionTransform {
        ProjectionTransform(CGAffineTransform(translationX: 10 * sin(amount * .pi * 4), y: 0))
    }
}
