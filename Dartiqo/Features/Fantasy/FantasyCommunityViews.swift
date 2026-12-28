import SwiftUI

// MARK: - Záložka Ligy

/// Jedna obrazovka bez přepínání: nahoře globální žebříček s mým místem, pod ním pozvánky, moje ligy
/// a vstupy k přátelům a soutěžím. Pořadí lig počítá server ze stejných bodů jako globální žebříček.
struct FantasyLeaguesTab: View {
    private enum Route: Hashable { case leaderboard, friends, competitions }

    @EnvironmentObject private var store: FantasyStore
    @EnvironmentObject private var appStore: AppStore
    @State private var data: FantasyLeagues?
    @State private var board: FantasyLeaderboard?
    @State private var around: [FantasyLeaderboard.Entry] = []
    @State private var boardFailed = false
    @State private var loading = false
    @State private var opened: FantasyLeagueOpen?
    /// Založená liga nebo liga, do které se hráč připojil: otevře se, až se zavře okno, ze kterého přišla.
    @State private var entered: FantasyLeagueOpen?
    @State private var creating = false
    @State private var joining = false

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                NavigationLink(value: Route.leaderboard) {
                    FantasyGlobalCard(board: board, around: around, failed: boardFailed)
                }
                .buttonStyle(FantasyPressStyle())
                .accessibilityHint("Otevře celý žebříček")
                .padding(.horizontal, 16)
                .padding(.top, 8)
                if let invites = data?.invites, !invites.isEmpty {
                    FantasySectionTitle(title: "Pozvánky", trailing: "\(invites.count)")
                    VStack(spacing: 10) { ForEach(invites) { invite($0) } }.padding(.horizontal, 16)
                }
                FantasySectionTitle(title: "Moje ligy")
                leagues
                FantasySectionTitle(title: "Další srovnání")
                VStack(spacing: 0) {
                    link(.friends, "Přátelé", "Kdo z kamarádů má víc bodů", symbol: "person.2.fill")
                    Divider().overlay(Color.white.opacity(0.06)).padding(.leading, 66)
                    link(.competitions, "Divize a Premier League", "Postupy, sestupy a večery Premier League", symbol: "flag.checkered")
                }
                .background(FantasyStyle.surface, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                .padding(.horizontal, 16)
                Text("Ligy jsou jen o bodech a pořadí. Nic se nesází a o nic skutečného se nehraje.")
                    .font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center).padding(24)
            }
            .padding(.bottom, 30)
            .frame(maxWidth: 700)
            .frame(maxWidth: .infinity)
        }
        .scrollIndicators(.hidden)
        .task(id: store.revision) { await load() }
        .islandRefresh(fill: false) { await load() }
        .navigationDestination(for: Route.self) { route in
            Group { switch route {
            case .leaderboard: FantasyLeaderboardScreen()
            case .friends:
                FantasyFriendsView()
                    .background(FantasyBackdrop(color: store.clubColor))
                    .navigationTitle("Přátelé").navigationBarTitleDisplayMode(.inline)
            case .competitions:
                FantasyCompetitionsView()
                    .background(FantasyBackdrop(color: store.clubColor))
                    .navigationTitle("Soutěže").navigationBarTitleDisplayMode(.inline)
            } }
            .tint(Theme.brand)
        }
        .steadySheet(item: $opened, onDismiss: { Task { await load() } }) { o in
            FantasyLeagueDetailSheet(leagueID: o.id)
                .presentationDetents([.large])
        }
        .steadySheet(isPresented: $creating, onDismiss: openEntered) {
            FantasyCreateLeagueSheet { id in entered = .init(id: id) }
                .presentationDetents([.large])
        }
        .steadySheet(isPresented: $joining, onDismiss: openEntered) {
            FantasyJoinLeagueSheet { id in entered = .init(id: id) }
                .presentationDetents([.large])
        }
    }

    private func openEntered() {
        opened = entered
        entered = nil
        Task { await load() }
    }

    /// Ligy v jednom seznamu, pod nimi založení a připojení.
    @ViewBuilder private var leagues: some View {
        if data == nil && loading {
            FantasySkeleton(height: 160)
        } else {
            VStack(spacing: 0) {
                if let leagues = data?.leagues, !leagues.isEmpty {
                    ForEach(leagues) { l in
                        Button { opened = .init(id: l.id) } label: { FantasyLeagueRow(league: l) }
                            .buttonStyle(FantasyPressStyle())
                        Divider().overlay(Color.white.opacity(0.06)).padding(.leading, 74)
                    }
                } else {
                    FantasyPlaceholder(symbol: "person.3.fill", title: "Zatím žádná liga",
                                       text: "Založ ligu pro kamarády nebo se připoj kódem. Liga počítá body od kola, kdy vznikla.")
                }
                HStack(spacing: 10) {
                    action("Založit", symbol: "plus") { creating = true }
                    action("Připojit se", symbol: "ticket.fill") { joining = true }
                }
                .padding(12)
            }
            .background(FantasyStyle.surface, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
            .padding(.horizontal, 16)
        }
    }

    private func action(_ title: String, symbol: String, perform: @escaping () -> Void) -> some View {
        Button(action: perform) {
            Label(title, systemImage: symbol)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(store.clubColor)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 13)
                .background(store.clubColor.opacity(0.13), in: Capsule())
        }
        .buttonStyle(FantasyPressStyle())
    }

    private func link(_ route: Route, _ title: String, _ text: String, symbol: String) -> some View {
        NavigationLink(value: route) {
            HStack(spacing: 14) {
                Image(systemName: symbol).font(.system(size: 16, weight: .bold)).foregroundStyle(store.clubColor)
                    .frame(width: 38, height: 38)
                    .background(store.clubColor.opacity(0.13), in: Circle())
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.headline.weight(.bold)).foregroundStyle(.white)
                    Text(text).font(.caption).foregroundStyle(.secondary)
                }
                .lineLimit(1)
                Spacer(minLength: 4)
                Image(systemName: "chevron.right").font(.caption.weight(.bold)).foregroundStyle(.tertiary)
            }
            .padding(14)
            .contentShape(Rectangle())
        }
        .buttonStyle(FantasyPressStyle())
    }

    private func invite(_ i: FantasyLeagueInvite) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                FantasyEmblemBadge(code: i.league.logo, primary: store.clubColor, secondary: .black, size: 44)
                VStack(alignment: .leading, spacing: 2) {
                    Text("POZVÁNKA").font(.caption2.weight(.heavy)).kerning(1.2).foregroundStyle(store.clubColor)
                    Text(i.league.name).font(.headline.weight(.bold)).lineLimit(1)
                    Text("Zve \(i.inviter.name) · \(i.league.members) členů").font(.caption).foregroundStyle(.secondary).lineLimit(1)
                }
                Spacer(minLength: 0)
            }
            HStack(spacing: 10) {
                Button { Task { await respond(i, accept: false) } } label: {
                    Text("Odmítnout").frame(maxWidth: .infinity).padding(.vertical, 4)
                }
                .buttonStyle(.glass)
                .foregroundStyle(.white)
                Button { Task { await respond(i, accept: true) } } label: {
                    Text("Přijmout").frame(maxWidth: .infinity).padding(.vertical, 4)
                }
                .buttonStyle(.glassProminent)
                .tint(store.clubColor)
                .foregroundStyle(.black)
            }
            .font(.subheadline.weight(.bold))
        }
        .padding(16)
        .background {
            LinearGradient(colors: [store.clubColor.opacity(0.2), .clear], startPoint: .topLeading, endPoint: .bottomTrailing)
                .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        }
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private func respond(_ i: FantasyLeagueInvite, accept: Bool) async {
        do {
            try await store.backend?.respondInvite(i.id, accept: accept)
            appStore.tapHaptic(.light)
            store.toast = accept ? "Jsi v lize \(i.league.name)" : "Pozvánka odmítnuta"
            await load()
        } catch {
            store.error = error.localizedDescription
        }
    }

    private func load() async {
        guard let backend = store.backend else { return }
        loading = true
        defer { loading = false }
        async let global: Void = loadBoard(backend)
        do { data = try await backend.leagues() } catch { store.error = error.localizedDescription }
        await global
    }

    /// Vedoucí klub a moje místo z první stránky; soupeři kolem mě ze stránky, na které jsem.
    private func loadBoard(_ backend: FantasyBackend) async {
        do {
            let first = try await backend.leaderboard(scope: "SEASON", key: "", page: 1)
            var near = first.entries
            if let me = first.me, !near.contains(where: { $0.id == me.id }) {
                near = (try? await backend.leaderboard(scope: "SEASON", key: "", page: FantasyLeaderboard.page(of: me.rank)))?.entries ?? []
                if !near.contains(where: { $0.id == me.id }) { near = [me] }
            }
            board = first
            if let i = near.firstIndex(where: { $0.id == first.me?.id }) {
                around = Array(near[max(0, i - 1)...min(near.count - 1, i + 1)])
            } else {
                around = []
            }
            boardFailed = false
        } catch {
            boardFailed = board == nil && !Task.isCancelled
        }
    }
}

struct FantasyLeagueOpen: Identifiable, Hashable { var id: Int }

struct FantasyLeagueRow: View {
    var league: FantasyLeagueSummary
    @EnvironmentObject private var store: FantasyStore

    var body: some View {
        HStack(spacing: 14) {
            FantasyEmblemBadge(code: league.logo, primary: store.clubColor, secondary: FantasyStyle.ink(on: store.clubColor), size: 46)
            VStack(alignment: .leading, spacing: 3) {
                Text(league.name).font(.headline.weight(.bold)).foregroundStyle(.white)
                Text(info).font(.caption).foregroundStyle(.secondary)
            }
            .lineLimit(1)
            Spacer(minLength: 4)
            if let rank = league.myRank {
                VStack(alignment: .trailing, spacing: 1) {
                    HStack(spacing: 6) {
                        FantasyMoveArrow(value: league.myMovement)
                        Text("\(rank).").font(FantasyStyle.display(22)).foregroundStyle(rank == 1 ? store.clubColor : .white)
                    }
                    if let p = league.myPoints {
                        Text("\(FantasyText.points(p)) b.").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                    }
                }
                .fixedSize()
            }
            Image(systemName: "chevron.right").font(.caption.weight(.bold)).foregroundStyle(.tertiary)
        }
        .padding(14)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    private var info: String {
        var parts = [league.members == 1 ? "1 člen" : ((2...4).contains(league.members) ? "\(league.members) členové" : "\(league.members) členů")]
        parts.append(league.isPublic ? "veřejná" : "soukromá")
        if league.type == "HEAD_TO_HEAD" { parts.append("souboje") }
        return parts.joined(separator: " · ")
    }
}

// MARK: - Detail ligy

struct FantasyLeagueDetailSheet: View {
    var leagueID: Int
    @EnvironmentObject private var store: FantasyStore
    @EnvironmentObject private var appStore: AppStore
    @Environment(\.dismiss) private var dismiss
    @State private var league: FantasyLeagueDetail?
    @State private var inviting = false
    @State private var share: FantasyShareRef?
    @State private var confirmLeave = false
    @State private var removing: FantasyLeagueDetail.Standing?

    var body: some View {
        NavigationStack {
            ScrollView {
                if let l = league {
                    VStack(spacing: 0) {
                        header(l)
                        if l.isMember { memberActions(l) } else { joinButton(l) }
                        if let h2h = l.headToHead {
                            FantasyHeadToHeadSection(h2h: h2h)
                        }
                        FantasySectionTitle(title: l.isHeadToHead ? "Body celkem" : "Pořadí", trailing: "od kola \(l.startGameweekSequence)")
                        standings(l)
                        if !l.history.isEmpty {
                            FantasySectionTitle(title: "Historie kol")
                            history(l)
                        }
                        if l.isMember {
                            Button(role: .destructive) { confirmLeave = true } label: {
                                Text("Opustit ligu").font(.system(size: 15, weight: .bold)).foregroundStyle(.red)
                                    .frame(maxWidth: .infinity).padding(.vertical, 14)
                            }
                            .padding(.top, 20)
                        }
                    }
                    .padding(.bottom, 30)
                } else {
                    VStack(spacing: 12) { FantasySkeleton(height: 170); FantasySkeleton(height: 320) }.padding(.top, 16)
                }
            }
            .scrollIndicators(.hidden)
            .navigationTitle("Liga")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) { Button("Hotovo") { dismiss() }.tint(FantasyStyle.bar) }
            }
        }
        .environment(\.colorScheme, .dark)
        .task { await load() }
        .sheet(isPresented: $inviting) {
            FantasyInviteFriendsSheet(leagueID: leagueID)
                .presentationDetents([.medium, .large])
        }
        .sheet(item: $share) { ref in
            FantasyShareSheet(ref: ref)
                .presentationDetents([.large])
        }
        .confirmationDialog("Opustit ligu?", isPresented: $confirmLeave, titleVisibility: .visible) {
            Button("Opustit", role: .destructive) { Task { await leave() } }
        } message: {
            Text(league?.myRole == "OWNER" ? "Správu ligy převezme nejstarší člen. Vrátit se můžeš kódem." : "Vrátit se můžeš znovu kódem ligy.")
        }
        .confirmationDialog("Vyřadit z ligy?", isPresented: Binding(get: { removing != nil }, set: { if !$0 { removing = nil } }), titleVisibility: .visible, presenting: removing) { s in
            Button("Vyřadit \(s.club.name)", role: .destructive) { Task { await remove(s) } }
        } message: { _ in
            Text("Vyřazený klub se kódem nevrátí, jen na tvoji osobní pozvánku.")
        }
    }

    private func header(_ l: FantasyLeagueDetail) -> some View {
        VStack(spacing: 10) {
            FantasyEmblemBadge(code: l.logo, primary: Theme.brand, secondary: .black, size: 74)
            Text(l.name).font(FantasyStyle.display(24)).kerning(-0.6).foregroundStyle(.white).multilineTextAlignment(.center)
            HStack(spacing: 6) {
                Image(systemName: l.isPublic ? "globe" : "lock.fill")
                Text("\(l.isPublic ? "Veřejná" : "Soukromá") · \(l.members)/\(l.maxMembers) členů · \(l.isHeadToHead ? "head-to-head" : "klasická")")
            }
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(FantasyStyle.dim)
            if let d = l.description {
                Text(d).font(.system(size: 14)).foregroundStyle(.white.opacity(0.8)).multilineTextAlignment(.center).padding(.top, 2)
            }
        }
        .padding(.horizontal, 24)
        .padding(.top, 12)
    }

    private func memberActions(_ l: FantasyLeagueDetail) -> some View {
        VStack(spacing: 10) {
            if let code = l.inviteCode {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("KÓD LIGY").font(.system(size: 11, weight: .heavy)).kerning(1.2).foregroundStyle(FantasyStyle.dim)
                        Text(code).font(.system(size: 26, weight: .black, design: .monospaced)).kerning(3).foregroundStyle(Theme.brand).textSelection(.enabled)
                    }
                    Spacer()
                    Button {
                        UIPasteboard.general.string = code
                        appStore.tapHaptic(.light)
                        store.toast = "Kód zkopírován"
                    } label: {
                        Image(systemName: "doc.on.doc").font(.system(size: 17, weight: .bold)).foregroundStyle(.white).frame(width: 44, height: 44)
                            .background(FantasyStyle.raised, in: Circle())
                    }
                    .accessibilityLabel("Zkopírovat kód")
                    ShareLink(item: "Přidej se do mé fantasy ligy \(l.name) v Dartiqo. Kód ligy: \(code)") {
                        Image(systemName: "square.and.arrow.up").font(.system(size: 17, weight: .bold)).foregroundStyle(.white).frame(width: 44, height: 44)
                            .background(FantasyStyle.raised, in: Circle())
                    }
                    .accessibilityLabel("Poslat kód")
                }
                .padding(16)
                .background(FantasyStyle.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            }
            HStack(spacing: 10) {
                Button { inviting = true } label: { tile("person.badge.plus", "Pozvat přátele") }
                Button { share = FantasyShareRef(kind: .league, leagueID: l.id) } label: { tile("bubble.left.and.text.bubble.right.fill", "Sdílet do Social") }
            }
            .buttonStyle(FantasyPressStyle())
        }
        .padding(.horizontal, 20)
        .padding(.top, 18)
    }

    private func tile(_ symbol: String, _ title: String) -> some View {
        VStack(spacing: 8) {
            Image(systemName: symbol).font(.system(size: 19, weight: .bold)).foregroundStyle(Theme.brand)
            Text(title).font(.system(size: 13, weight: .bold)).foregroundStyle(.white).lineLimit(1).minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(FantasyStyle.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private func joinButton(_ l: FantasyLeagueDetail) -> some View {
        Button {
            Task {
                do {
                    league = try await store.backend?.joinLeague(code: nil, leagueID: l.id)
                    store.toast = "Jsi v lize \(l.name)"
                } catch { store.error = error.localizedDescription }
            }
        } label: { Text("Připojit se") }
            .buttonStyle(FantasyPrimaryButtonStyle())
            .padding(.horizontal, 20)
            .padding(.top, 18)
    }

    private func standings(_ l: FantasyLeagueDetail) -> some View {
        VStack(spacing: 0) {
            ForEach(l.standings) { s in
                HStack(spacing: 12) {
                    Text(s.rank.map { "\($0)" } ?? "–")
                        .font(.system(size: 16, weight: .heavy).width(.expanded))
                        .foregroundStyle(s.isMe ? .black : .white)
                        .frame(width: 34, alignment: .leading)
                    FantasyEmblemBadge(code: s.club.emblem, primary: FantasyStyle.color(hex: s.club.primaryColor), secondary: FantasyStyle.color(hex: s.club.secondaryColor), size: 32, logo: s.club.logo)
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 5) {
                            Text(s.club.name).font(.system(size: 15, weight: .heavy)).foregroundStyle(s.isMe ? .black : .white).lineLimit(1)
                            if s.role == "OWNER" {
                                Image(systemName: "crown.fill").font(.system(size: 10)).foregroundStyle(s.isMe ? .black.opacity(0.7) : Theme.brand)
                                    .accessibilityLabel("správce")
                            }
                        }
                        if let g = s.lastGameweekPoints {
                            Text("poslední kolo \(FantasyText.points(g))").font(.system(size: 11, weight: .semibold)).foregroundStyle(s.isMe ? .black.opacity(0.6) : FantasyStyle.dim)
                        }
                    }
                    Spacer(minLength: 0)
                    if let m = s.movement, m != 0 {
                        Image(systemName: m > 0 ? "arrowtriangle.up.fill" : "arrowtriangle.down.fill").font(.system(size: 9))
                            .foregroundStyle(s.isMe ? .black.opacity(0.6) : (m > 0 ? Theme.positive : .red))
                    }
                    Text(FantasyText.points(s.points)).font(.system(size: 16, weight: .heavy).width(.expanded)).foregroundStyle(s.isMe ? .black : .white)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 11)
                .background(s.isMe ? Theme.brand : Color.clear, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .contentShape(Rectangle())
                .contextMenu {
                    if l.canRemove && !s.isMe && s.role != "OWNER" {
                        Button("Vyřadit z ligy", systemImage: "person.fill.xmark", role: .destructive) { removing = s }
                    }
                }
                .accessibilityElement(children: .combine)
            }
        }
        .padding(4)
        .background(FantasyStyle.surface, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .padding(.horizontal, 20)
    }

    private func history(_ l: FantasyLeagueDetail) -> some View {
        FantasyCard(padding: 4) {
            VStack(spacing: 0) {
                ForEach(l.history) { r in
                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(r.name).font(.system(size: 14, weight: .heavy)).foregroundStyle(.white)
                            Label("\(r.winner.name) · \(FantasyText.points(r.winner.points))", systemImage: "trophy.fill")
                                .font(.system(size: 12, weight: .semibold)).foregroundStyle(FantasyStyle.dim).lineLimit(1)
                        }
                        Spacer(minLength: 0)
                        VStack(alignment: .trailing, spacing: 3) {
                            Text(FantasyText.points(r.myPoints)).font(.system(size: 16, weight: .heavy)).foregroundStyle(.white)
                            if !r.final { Text("průběžné").font(.system(size: 10, weight: .bold)).foregroundStyle(.orange) }
                        }
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 11)
                }
            }
        }
    }

    private func load() async {
        do { league = try await store.backend?.league(leagueID) } catch { store.error = error.localizedDescription; dismiss() }
    }

    private func leave() async {
        do {
            try await store.backend?.leaveLeague(leagueID)
            store.toast = "Ligu jsi opustil"
            dismiss()
        } catch { store.error = error.localizedDescription }
    }

    private func remove(_ s: FantasyLeagueDetail.Standing) async {
        do {
            try await store.backend?.removeMember(league: leagueID, club: s.club.id)
            await load()
        } catch { store.error = error.localizedDescription }
    }
}

// MARK: - Založení a připojení

struct FantasyCreateLeagueSheet: View {
    var created: (Int) -> Void
    @EnvironmentObject private var store: FantasyStore
    @Environment(\.dismiss) private var dismiss
    @State private var form = FantasyLeagueForm()
    @State private var saving = false
    private let logos = ["bullseye", "crown", "flame", "wolf", "star"]

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Název ligy", text: $form.name)
                        .textInputAutocapitalization(.words)
                    TextField("Popis (nepovinný)", text: $form.description, axis: .vertical)
                        .lineLimit(2...4)
                } footer: {
                    Text("3–40 znaků. Popis nejvýš 280 znaků.")
                }
                Section("Logo") {
                    HStack(spacing: 12) {
                        ForEach(logos, id: \.self) { code in
                            Button { form.logo = code } label: {
                                FantasyEmblemBadge(code: code, primary: form.logo == code ? Theme.brand : .white.opacity(0.35), secondary: .black, size: 44)
                                    .overlay(Circle().stroke(form.logo == code ? Theme.brand : .clear, lineWidth: 2).padding(-4))
                            }
                            .buttonStyle(.plain)
                            .accessibilityAddTraits(form.logo == code ? .isSelected : [])
                        }
                    }
                    .padding(.vertical, 6)
                }
                Section {
                    Toggle("Head-to-Head", isOn: $form.headToHead)
                } footer: {
                    Text(form.headToHead ? "Každé kolo hraješ proti jednomu soupeři z ligy: kdo má víc bodů kola, vyhrává (výhra 3, remíza 1). Soupeři se losují při uzávěrce kola, liga má nejvýš 20 členů."
                                         : "Bodová liga: pořadí podle součtu bodů od začátku ligy.")
                }
                Section {
                    Toggle("Veřejná liga", isOn: $form.isPublic)
                } footer: {
                    Text(form.isPublic ? "Ligu najde kdokoli v seznamu veřejných lig." : "Do ligy se dostane jen ten, kdo má kód nebo osobní pozvánku.")
                }
                Section {
                    Text("Liga začne počítat body od nejbližšího otevřeného kola. Dřívější kola se do ní nezapočítají.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            .scrollContentBackground(.hidden)
            .navigationTitle("Nová liga")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Zrušit") { dismiss() }.tint(FantasyStyle.bar) }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Založit") { Task { await create() } }.tint(FantasyStyle.bar).disabled(!form.isValid || saving)
                }
            }
        }
        .environment(\.colorScheme, .dark)
    }

    private func create() async {
        saving = true
        defer { saving = false }
        do {
            guard let l = try await store.backend?.createLeague(form) else { return }
            store.toast = "Liga \(l.name) je založená"
            dismiss()
            created(l.id)
        } catch { store.error = error.localizedDescription }
    }
}

struct FantasyJoinLeagueSheet: View {
    var joined: (Int) -> Void
    @EnvironmentObject private var store: FantasyStore
    @Environment(\.dismiss) private var dismiss
    @State private var code = ""
    @State private var query = ""
    @State private var publicLeagues: [FantasyLeagueSummary] = []
    @State private var busy = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack {
                        TextField("Kód ligy (8 znaků)", text: $code)
                            .textInputAutocapitalization(.characters)
                            .autocorrectionDisabled()
                            .font(.system(size: 18, weight: .bold, design: .monospaced))
                        Button("Připojit") { Task { await join(code: code, id: nil) } }
                            .fontWeight(.heavy)
                            .disabled(code.filter { $0.isLetter || $0.isNumber }.count != 8 || busy)
                    }
                } header: {
                    Text("Soukromá liga")
                } footer: {
                    Text("Kód ti pošle správce ligy. Pokusů je omezený počet kvůli ochraně proti hádání kódů.")
                }
                Section("Veřejné ligy") {
                    if publicLeagues.isEmpty {
                        Text("Žádná veřejná liga s volným místem.").foregroundStyle(.secondary)
                    }
                    ForEach(publicLeagues) { l in
                        HStack(spacing: 12) {
                            FantasyEmblemBadge(code: l.logo, primary: Theme.brand, secondary: .black, size: 34)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(l.name).font(.system(size: 15, weight: .bold))
                                Text("\(l.members) členů · od kola \(l.startGameweekSequence)").font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Button("Vstoupit") { Task { await join(code: nil, id: l.id) } }
                                .buttonStyle(.borderedProminent)
                                .tint(Theme.brand)
                                .foregroundStyle(.black)
                                .disabled(busy)
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .searchable(text: $query, prompt: "Hledat veřejnou ligu")
            .navigationTitle("Připojit se")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Zavřít") { dismiss() }.tint(FantasyStyle.bar) } }
        }
        .environment(\.colorScheme, .dark)
        .task(id: query) {
            try? await Task.sleep(for: .milliseconds(250))
            publicLeagues = (try? await store.backend?.publicLeagues(query: query)) ?? []
        }
    }

    private func join(code: String?, id: Int?) async {
        busy = true
        defer { busy = false }
        do {
            guard let l = try await store.backend?.joinLeague(code: code, leagueID: id) else { return }
            store.toast = "Jsi v lize \(l.name)"
            dismiss()
            joined(l.id)
        } catch { store.error = error.localizedDescription }
    }
}

/// Pozvání přátel z Dartiqo (jen potvrzení přátelé; server ověří přátelství i blokace).
struct FantasyInviteFriendsSheet: View {
    var leagueID: Int
    @EnvironmentObject private var store: FantasyStore
    @Environment(\.dismiss) private var dismiss
    @State private var friends: FantasyFriends?
    @State private var invited: Set<String> = []

    private var people: [FantasyUserRef] {
        guard let f = friends else { return [] }
        return f.entries.filter { !$0.isMe }.compactMap(\.user) + f.withoutClub.map(\.user)
    }

    var body: some View {
        NavigationStack {
            List {
                if friends != nil && people.isEmpty {
                    Text("Zatím nemáš v Dartiqo žádné přátele. Přidej si je v Social.").foregroundStyle(.secondary)
                }
                ForEach(people, id: \.publicId) { u in
                    HStack {
                        Text(u.displayName).font(.system(size: 16, weight: .semibold))
                        Spacer()
                        if invited.contains(u.publicId) {
                            Label("Pozváno", systemImage: "checkmark").foregroundStyle(Theme.positive).font(.system(size: 14, weight: .bold))
                        } else {
                            Button("Pozvat") { Task { await invite(u) } }.fontWeight(.heavy).tint(Theme.brand)
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .navigationTitle("Pozvat přátele")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Hotovo") { dismiss() }.tint(FantasyStyle.bar) } }
        }
        .environment(\.colorScheme, .dark)
        .task { friends = try? await store.backend?.friends() }
    }

    private func invite(_ u: FantasyUserRef) async {
        do {
            try await store.backend?.inviteFriend(league: leagueID, publicId: u.publicId)
            invited.insert(u.publicId)
        } catch { store.error = error.localizedDescription }
    }
}

// MARK: - Přátelé

struct FantasyFriendsView: View {
    @EnvironmentObject private var store: FantasyStore
    @State private var data: FantasyFriends?

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                if let d = data, d.entries.count > 1 {
                    FantasySectionTitle(title: "Porovnání s přáteli", trailing: "\(d.entries.count)")
                    VStack(spacing: 0) {
                        ForEach(Array(d.entries.enumerated()), id: \.element.id) { i, e in
                            if i > 0 { Divider().overlay(Color.white.opacity(0.06)).padding(.leading, 60) }
                            row(e)
                        }
                    }
                    .padding(.vertical, 4)
                    .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                    .padding(.horizontal, 16)
                } else if data == nil {
                    FantasySkeleton(height: 260).padding(.top, 6)
                } else {
                    FantasyPlaceholder(symbol: "person.2.fill", title: "Zatím tu nikdo není",
                                       text: "Porovnání ukáže tvé přátele z Dartiqo, kteří mají fantasy klub a neskrývají ho.")
                }
                if let without = data?.withoutClub, !without.isEmpty {
                    FantasySectionTitle(title: "Přátelé bez klubu")
                    FantasyCard(padding: 14) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(without.map(\.user.displayName).joined(separator: ", ")).font(.subheadline.weight(.semibold)).foregroundStyle(.white)
                            Text("Pozvi je do své ligy – pozvánka počká, než si klub založí.").font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
                FantasyPrivacyCard()
            }
            .padding(.bottom, 30)
            .frame(maxWidth: 700)
            .frame(maxWidth: .infinity)
        }
        .scrollIndicators(.hidden)
        .task { await load() }
        .islandRefresh(fill: false) { await load() }
    }

    private func row(_ e: FantasyFriends.Entry) -> some View {
        HStack(spacing: 12) {
            FantasyRankBadge(rank: e.rank)
            FantasyEmblemBadge(code: e.club.emblem, primary: FantasyStyle.color(hex: e.club.primaryColor), secondary: FantasyStyle.color(hex: e.club.secondaryColor ?? "#0B0B0F"), size: 34, logo: e.club.logo)
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(e.isMe ? "Já" : (e.user?.displayName ?? "Kamarád")).font(.subheadline.weight(.bold)).foregroundStyle(.white).lineLimit(1)
                    if e.isMe {
                        Text("TY").font(.system(size: 9, weight: .black)).foregroundStyle(.black)
                            .padding(.horizontal, 6).padding(.vertical, 2)
                            .background(store.clubColor, in: Capsule())
                    }
                }
                Text(e.club.name + (e.globalRank.map { " · \($0). celkově" } ?? "")).font(.caption).foregroundStyle(.secondary).lineLimit(1)
            }
            Spacer(minLength: 0)
            VStack(alignment: .trailing, spacing: 1) {
                Text(FantasyText.points(e.points)).font(.system(size: 16, weight: .heavy).width(.expanded))
                    .foregroundStyle(e.isMe ? store.clubColor : .white)
                if let g = e.lastGameweekPoints {
                    Text("kolo \(FantasyText.points(g))").font(.caption2.weight(.bold)).foregroundStyle(.secondary)
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(e.isMe ? store.clubColor.opacity(0.1) : .clear)
        .accessibilityElement(children: .combine)
    }

    private func load() async {
        do { data = try await store.backend?.friends() } catch { store.error = error.localizedDescription }
    }
}

/// Kdo vidí můj fantasy klub (profil, sestavy po uzávěrce, porovnání).
struct FantasyPrivacyCard: View {
    @EnvironmentObject private var store: FantasyStore
    @State private var value = "FRIENDS"

    var body: some View {
        VStack(spacing: 0) {
            FantasySectionTitle(title: "Soukromí")
            FantasyCard(padding: 16) {
                VStack(alignment: .leading, spacing: 10) {
                    Picker("Můj fantasy klub vidí", selection: $value) {
                        Text("Všichni").tag("EVERYONE")
                        Text("Přátelé").tag("FRIENDS")
                        Text("Nikdo").tag("NOBODY")
                    }
                    .pickerStyle(.segmented)
                    Text(explain).font(.system(size: 12)).foregroundStyle(FantasyStyle.dim)
                }
            }
        }
        .onAppear { value = store.club?.visibility ?? "FRIENDS" }
        .onChange(of: value) { _, new in
            guard new != (store.club?.visibility ?? "FRIENDS") else { return }
            Task {
                do {
                    try await store.backend?.setPrivacy(new)
                    await store.load()
                } catch { store.error = error.localizedDescription }
            }
        }
    }

    private var explain: String {
        switch value {
        case "EVERYONE": "Klub, body a sestavy po uzávěrce uvidí kdokoli v Dartiqo (kromě blokovaných)."
        case "NOBODY": "Klub uvidíš jen ty. V ligách zůstane vidět jen název a body v pořadí."
        default: "Klub uvidí tví přátelé a spoluhráči ze společné ligy. Sestavy jen po uzávěrce kola."
        }
    }
}

// MARK: - Notifikace

struct FantasyNotificationsSheet: View {
    @EnvironmentObject private var store: FantasyStore
    @Environment(\.dismiss) private var dismiss
    @State private var data: FantasyNotifications?
    @State private var settings = false

    var body: some View {
        NavigationStack {
            List {
                if let d = data, d.notifications.isEmpty {
                    Text("Zatím žádné notifikace.").foregroundStyle(.secondary)
                }
                ForEach(data?.notifications ?? []) { n in
                    HStack(alignment: .top, spacing: 12) {
                        Image(systemName: Self.symbol(n.type))
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(n.read ? .white.opacity(0.5) : .black)
                            .frame(width: 34, height: 34)
                            .background(n.read ? FantasyStyle.raised : Theme.brand, in: Circle())
                        VStack(alignment: .leading, spacing: 3) {
                            Text(n.title).font(.system(size: 15, weight: .heavy))
                            Text(n.body).font(.system(size: 14)).foregroundStyle(.secondary)
                            if let d = FantasyText.date(n.createdAt) {
                                Text(d.formatted(.dateTime.day().month(.abbreviated).hour().minute())).font(.system(size: 11)).foregroundStyle(.tertiary)
                            }
                        }
                    }
                    .padding(.vertical, 4)
                    .accessibilityElement(children: .combine)
                }
            }
            .scrollContentBackground(.hidden)
            .navigationTitle("Notifikace")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button { settings = true } label: { Image(systemName: "gearshape") }.tint(FantasyStyle.bar).accessibilityLabel("Nastavení notifikací")
                }
                ToolbarItem(placement: .confirmationAction) { Button("Hotovo") { dismiss() }.tint(FantasyStyle.bar) }
            }
            .navigationDestination(isPresented: $settings) { FantasyNotificationSettingsView().tint(Theme.brand) }
        }
        // Tlačítko Zpět
        .tint(FantasyStyle.bar)
        .environment(\.colorScheme, .dark)
        .task {
            data = try? await store.backend?.notifications()
            if (data?.unread ?? 0) > 0 {
                try? await store.backend?.markNotificationsRead()
                store.unread = 0
            }
        }
    }

    static func symbol(_ type: String) -> String {
        switch type {
        case "GAMEWEEK_OPEN": "calendar.badge.plus"
        case "DEADLINE_24H", "DEADLINE_2H": "clock.fill"
        case "LINEUP_INVALID", "PLAYER_UNAVAILABLE", "PLAYER_WITHDRAWN": "exclamationmark.triangle.fill"
        case "PLAYER_PERFORMANCE": "flame.fill"
        case "RESULTS_UPDATED": "arrow.triangle.2.circlepath"
        case "GAMEWEEK_RESULT": "chart.bar.fill"
        case "REWARD": "sterlingsign.circle.fill"
        case "PRICE_CHANGE": "arrow.up.arrow.down"
        case "LEAGUE_INVITE": "person.3.fill"
        case "TROPHY": "trophy.fill"
        default: "bell.fill"
        }
    }
}

struct FantasyNotificationSettingsView: View {
    @EnvironmentObject private var store: FantasyStore
    @State private var prefs: [FantasyNotificationPreference] = []

    private var groups: [String] {
        var seen: [String] = []
        for p in prefs where !seen.contains(p.group) { seen.append(p.group) }
        return seen
    }

    var body: some View {
        List {
            ForEach(groups, id: \.self) { g in
                Section(g) {
                    ForEach(prefs.filter { $0.group == g }) { p in
                        Toggle(p.label, isOn: Binding(get: { p.enabled }, set: { v in Task { await set(p.type, v) } }))
                            .tint(Theme.brand)
                    }
                }
            }
            Section {
                Text("Opakované notifikace slučujeme a posíláme nejvýš několik upozornění denně. Vše najdeš i v seznamu notifikací.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
        }
        .scrollContentBackground(.hidden)
        .navigationTitle("Upozornění")
        .task { prefs = (try? await store.backend?.notificationPreferences()) ?? [] }
    }

    private func set(_ type: String, _ enabled: Bool) async {
        do { prefs = try await store.backend?.setNotificationPreference(type, enabled: enabled) ?? prefs } catch { store.error = error.localizedDescription }
    }
}

// MARK: - Sdílení do Dartiqo Social

/// Náhled karty a sdílení. Nic se nesdílí samo: příspěvek vznikne až po klepnutí na „Sdílet“.
struct FantasyShareSheet: View {
    @State var ref: FantasyShareRef
    @EnvironmentObject private var store: FantasyStore
    @Environment(\.dismiss) private var dismiss
    @State private var card: FantasyShareCard?
    @State private var text = ""
    @State private var audience: SocialAudience = .friends
    @State private var posting = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if let card {
                        FantasyShareCardView(card: card)
                    } else {
                        FantasySkeleton(height: 220).padding(.horizontal, -20)
                    }
                    TextField("Napiš k tomu něco (nepovinné)", text: $text, axis: .vertical)
                        .lineLimit(2...5)
                        .padding(14)
                        .background(FantasyStyle.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    if ref.kind == .league {
                        Toggle("Přidat kód ligy", isOn: $ref.includeCode)
                            .tint(Theme.brand)
                            .font(.system(size: 15, weight: .semibold))
                        Text("Kód sdílí jen správce soukromé ligy, u veřejné kterýkoli člen.").font(.system(size: 12)).foregroundStyle(FantasyStyle.dim)
                    }
                    Picker("Kdo příspěvek uvidí", selection: $audience) {
                        ForEach(SocialAudience.allCases) { Text($0.title).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    Button { Task { await post() } } label: {
                        if posting { ProgressView().tint(.black) } else { Text("Sdílet do Social") }
                    }
                    .buttonStyle(FantasyPrimaryButtonStyle(enabled: card != nil))
                    .disabled(card == nil || posting)
                    if store.isDemo {
                        Text("Ukázkový režim: nic se neodešle.").font(.system(size: 12, weight: .bold)).foregroundStyle(.orange).frame(maxWidth: .infinity)
                    }
                }
                .padding(20)
            }
            .navigationTitle("Sdílet")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Zrušit") { dismiss() }.tint(FantasyStyle.bar) } }
        }
        .environment(\.colorScheme, .dark)
        .task(id: ref.includeCode) {
            do { card = try await store.backend?.sharePreview(ref) } catch { store.error = error.localizedDescription; dismiss() }
        }
    }

    private func post() async {
        if store.isDemo {
            store.toast = "Ukázka: příspěvek se neodeslal"
            dismiss()
            return
        }
        guard let api = SocialAPI() else { store.error = "Pro sdílení se přihlas k Dartiqo."; return }
        posting = true
        defer { posting = false }
        var draft = SocialDraft(kind: .fantasy, body: text.trimmingCharacters(in: .whitespacesAndNewlines))
        draft.fantasy = ref.body
        draft.audience = audience
        do {
            _ = try await api.create(id: UUID(), draft: draft)
            store.toast = "Sdíleno do Social"
            dismiss()
        } catch {
            store.error = error.localizedDescription
        }
    }
}

/// Fantasy karta v příspěvku Social a v náhledu sdílení.
struct FantasyShareCardView: View {
    var card: FantasyShareCard

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                FantasyEmblemBadge(code: card.club.emblem, primary: FantasyStyle.color(hex: card.club.primaryColor),
                                   secondary: FantasyStyle.color(hex: card.club.secondaryColor ?? "#0B0B0F"), size: 36, logo: card.club.logo)
                VStack(alignment: .leading, spacing: 1) {
                    Text(card.club.name).font(.system(size: 15, weight: .heavy)).foregroundStyle(.white).lineLimit(1)
                    Text(card.headline).font(.system(size: 12, weight: .semibold)).foregroundStyle(.white.opacity(0.55)).lineLimit(1)
                }
                Spacer(minLength: 0)
                Text("FANTASY").font(.system(size: 10, weight: .black).width(.expanded)).kerning(1).foregroundStyle(.black)
                    .padding(.horizontal, 8).padding(.vertical, 4).background(Theme.brand, in: Capsule())
            }
            content
        }
        .padding(16)
        .background(
            LinearGradient(colors: [Color(white: 0.11), Color(white: 0.06)], startPoint: .topLeading, endPoint: .bottomTrailing),
            in: RoundedRectangle(cornerRadius: 22, style: .continuous)
        )
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(Color.white.opacity(0.08)))
        .environment(\.colorScheme, .dark)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder private var content: some View {
        switch card.kind {
        case "GAMEWEEK_RESULT":
            HStack(alignment: .firstTextBaseline, spacing: 18) {
                big(FantasyText.points(card.points), "bodů")
                if let r = card.rank { big("\(r).", "z \(card.participants ?? 0)") }
                if let reward = card.reward { big(reward.display, "odměna") }
            }
            if let b = card.bestPlayer {
                Label("\(b.name) · \(FantasyText.points(b.points)) b.\(b.captain == true ? " (C)" : "")", systemImage: "star.fill")
                    .font(.system(size: 13, weight: .bold)).foregroundStyle(Theme.brand)
            }
            if card.final == false { Text("Průběžné body – mohou se ještě změnit.").font(.system(size: 11)).foregroundStyle(.orange) }
        case "LEAGUE":
            if let top = card.top, !top.isEmpty {
                VStack(spacing: 6) {
                    ForEach(top, id: \.club.id) { t in
                        HStack {
                            Text("\(t.rank).").font(.system(size: 14, weight: .heavy)).frame(width: 28, alignment: .leading)
                            Text(t.club.name).font(.system(size: 14, weight: .semibold)).lineLimit(1)
                            Spacer()
                            Text(FantasyText.points(t.points)).font(.system(size: 14, weight: .heavy))
                        }
                        .foregroundStyle(t.club.id == card.club.id ? Theme.brand : .white)
                    }
                }
            }
            HStack {
                if let l = card.league { Text("\(l.members) členů").font(.system(size: 12, weight: .semibold)).foregroundStyle(.white.opacity(0.55)) }
                Spacer()
                if let code = card.inviteCode {
                    Text("Kód \(code)").font(.system(size: 14, weight: .black, design: .monospaced)).foregroundStyle(Theme.brand).textSelection(.enabled)
                }
            }
        case "TROPHY":
            HStack(spacing: 12) {
                Image(systemName: "trophy.fill").font(.system(size: 30)).foregroundStyle(Theme.gold)
                VStack(alignment: .leading, spacing: 2) {
                    Text(card.trophy?.title ?? "Trofej").font(.system(size: 18, weight: .heavy)).foregroundStyle(.white)
                    if let d = FantasyText.date(card.trophy?.awardedAt) {
                        Text(d.formatted(date: .long, time: .omitted)).font(.system(size: 12)).foregroundStyle(.white.opacity(0.55))
                    }
                }
            }
        default:
            VStack(spacing: 6) {
                ForEach(Array((card.players ?? []).enumerated()), id: \.offset) { _, p in
                    HStack(spacing: 8) {
                        FantasyCategoryTag(code: p.category)
                        Text(p.name).font(.system(size: 14, weight: .semibold)).foregroundStyle(.white).lineLimit(1)
                        if p.captain { FantasyArmband(letter: "C") }
                        Spacer(minLength: 0)
                        if let pts = p.points { Text(FantasyText.points(pts)).font(.system(size: 14, weight: .heavy)).foregroundStyle(.white) }
                    }
                }
            }
            if let t = card.totalPoints { Text("Celkem \(FantasyText.points(t)) bodů").font(.system(size: 13, weight: .heavy)).foregroundStyle(Theme.brand) }
        }
    }

    private func big(_ value: String, _ label: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(value).font(.system(size: 26, weight: .black).width(.expanded)).foregroundStyle(.white).lineLimit(1).minimumScaleFactor(0.7)
            Text(label).font(.system(size: 11, weight: .bold)).foregroundStyle(.white.opacity(0.5))
        }
    }
}
