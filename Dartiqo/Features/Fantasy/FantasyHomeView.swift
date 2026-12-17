import SwiftUI

/// Vstup do DARTIQO FANTASY. Hlavička s notifikacemi a spodní menu (bez vnořených navigací):
/// Tým (grafická sestava), Přestupy, Kolo (body), Ligy (s přáteli a žebříčky), Klub. Bez klubu provede onboardingem.
struct FantasyHomeView: View {
    @EnvironmentObject private var appStore: AppStore
    @StateObject private var store = FantasyStore()
    @State private var tab: FantasyTab = .team

    var body: some View {
        ZStack(alignment: .top) {
            Color.black.ignoresSafeArea()
            switch store.phase {
            case .loading:
                VStack(spacing: 14) {
                    FantasySkeleton(height: 190)
                    FantasySkeleton(height: 110)
                    FantasySkeleton(height: 260)
                }
                .padding(.top, 70)
            case .signedOut:
                FantasyPlaceholder(symbol: "person.crop.circle.badge.exclamationmark", title: "Přihlas se",
                                   text: "Fantasy klub se ukládá na server Dartiqo. Přihlas se ke svému účtu v Profilu.")
                    .padding(.top, 120)
            case .notOpen(let message):
                FantasyPlaceholder(symbol: "hourglass", title: "Fantasy se připravuje", text: message)
                    .padding(.top, 120)
            case .failed(let message):
                VStack(spacing: 8) {
                    FantasyPlaceholder(symbol: "wifi.exclamationmark", title: "Nepodařilo se načíst", text: message, tint: .orange)
                    Button("Zkusit znovu") { Task { await store.load() } }
                        .buttonStyle(FantasyPrimaryButtonStyle())
                        .frame(maxWidth: 240)
                }
                .padding(.top, 100)
            case .onboarding:
                FantasyOnboardingView(store: store)
            case .ready:
                shell
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
        .toolbar(.hidden, for: .tabBar)
        .environment(\.colorScheme, .dark)
        .environmentObject(store)
        .task { await store.load() }
        .overlay(alignment: .top) { toast }
        .alert("Fantasy", isPresented: Binding(get: { store.error != nil }, set: { if !$0 { store.error = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(store.error ?? "")
        }
    }

    private var shell: some View {
        VStack(spacing: 0) {
            FantasyHeader(tab: tab)
            Group {
                switch tab {
                case .team: FantasyTeamTab(tab: $tab)
                case .market: FantasyMarketTab { tab = .team }
                case .gameweek: FantasyGameweekTab()
                case .leagues: FantasyLeaguesTab()
                case .club: FantasyClubTab()
                }
            }
            .frame(maxHeight: .infinity, alignment: .top)
            .transition(.opacity)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            FantasyBottomBar(tab: $tab, dots: store.hasDraft ? [.team] : [])
        }
        .animation(.snappy(duration: 0.2), value: tab)
        .onChange(of: tab) { appStore.tapHaptic(.light) }
    }

    @ViewBuilder private var toast: some View {
        if let text = store.toast {
            Text(text)
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(.black)
                .padding(.horizontal, 18)
                .padding(.vertical, 12)
                .background(Theme.brand, in: Capsule())
                .padding(.top, 8)
                .transition(.move(edge: .top).combined(with: .opacity))
                .task(id: text) {
                    try? await Task.sleep(for: .seconds(2.4))
                    withAnimation { store.toast = nil }
                }
        }
    }
}

enum FantasyTab: String, CaseIterable, Identifiable {
    case team, market, gameweek, leagues, club
    var id: String { rawValue }

    var title: String {
        switch self {
        case .team: "Tým"
        case .market: "Přestupy"
        case .gameweek: "Kolo"
        case .leagues: "Ligy"
        case .club: "Klub"
        }
    }

    var symbol: String {
        switch self {
        case .team: "tshirt.fill"
        case .market: "arrow.left.arrow.right"
        case .gameweek: "chart.bar.fill"
        case .leagues: "trophy.fill"
        case .club: "shield.lefthalf.filled"
        }
    }
}

/// Hlavička: název sekce, klub a zvonek s notifikacemi.
private struct FantasyHeader: View {
    var tab: FantasyTab
    @EnvironmentObject private var store: FantasyStore
    @State private var showNotifications = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                if let club = store.club {
                    FantasyEmblemBadge(code: club.emblem.code, primary: FantasyStyle.color(hex: club.emblem.primaryColor),
                                       secondary: FantasyStyle.color(hex: club.emblem.secondaryColor), size: 34)
                }
                VStack(alignment: .leading, spacing: 0) {
                    Text("FANTASY · DARTIQO")
                        .font(.system(size: 10, weight: .heavy))
                        .kerning(1.6)
                        .foregroundStyle(Theme.brand)
                    Text(tab == .team ? (store.club?.name ?? "Můj tým") : tab.title)
                        .font(FantasyStyle.display(22))
                        .kerning(-0.6)
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .contentTransition(.opacity)
                }
                Spacer()
                Button { showNotifications = true } label: {
                    Image(systemName: "bell.fill")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 40, height: 40)
                        .background(FantasyStyle.surface, in: Circle())
                        .overlay(alignment: .topTrailing) {
                            if store.unread > 0 {
                                Text("\(min(store.unread, 99))")
                                    .font(.system(size: 10, weight: .black))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 5).frame(minWidth: 18, minHeight: 18)
                                    .background(Color.red, in: Capsule())
                                    .offset(x: 4, y: -2)
                            }
                        }
                }
                .buttonStyle(FantasyPressStyle())
                .accessibilityLabel(store.unread > 0 ? "Notifikace, \(store.unread) nepřečtené" : "Notifikace")
            }
            .padding(.horizontal, 20)
            if store.isDemo { FantasyDemoBanner().padding(.horizontal, 20) }
        }
        .padding(.top, 4)
        .padding(.bottom, 8)
        .background(Color.black)
        .sheet(isPresented: $showNotifications) {
            FantasyNotificationsSheet()
                .presentationDetents([.large])
                .presentationBackground(Color(white: 0.07))
        }
    }
}

// MARK: - Onboarding

/// Založení klubu: uvítání a princip, název, emblém a barva, přidělení rozpočtu. Tým se staví hned potom.
struct FantasyOnboardingView: View {
    @ObservedObject var store: FantasyStore
    @EnvironmentObject private var appStore: AppStore
    @State private var step = 0
    @State private var name = ""
    @State private var emblem = "bullseye"
    @State private var color = "#FAFF00"
    @State private var emblems: [FantasyEmblem] = []
    @State private var creating = false
    @State private var error: String?
    @State private var key = UUID().uuidString
    @FocusState private var nameFocused: Bool

    private let colors = ["#FAFF00", "#FF5A5F", "#FF9F1C", "#33D17A", "#4DA3FF", "#C17CFF", "#FFFFFF"]

    private var nameValid: Bool {
        let n = name.trimmingCharacters(in: .whitespaces)
        return n.count >= 3 && n.count <= 30
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 6) {
                ForEach(0..<4) { i in
                    Capsule().fill(i <= step ? Theme.brand : Color.white.opacity(0.15)).frame(height: 4)
                }
            }
            .padding(.horizontal, 22)
            .padding(.top, 12)
            if store.isDemo { FantasyDemoBanner().padding(.top, 10) }

            Group {
                switch step {
                case 0: welcome
                case 1: principle
                case 2: identity
                default: budget
                }
            }
            .frame(maxHeight: .infinity)
            .id(step)
            .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity), removal: .opacity))

            footer
        }
        .task {
            if store.isDemo && name.isEmpty { name = "Double Top FC" }
            emblems = store.dashboard?.emblems ?? []
            if emblems.isEmpty, let list = try? await store.backend?.emblems() { emblems = list }
        }
    }

    private var welcome: some View {
        VStack(alignment: .leading, spacing: 18) {
            Spacer()
            FantasyEmblemBadge(code: "bullseye", size: 84)
            Text("DARTIQO\nFANTASY")
                .font(FantasyStyle.display(52))
                .kerning(-2)
                .foregroundStyle(.white)
            Text("Postav si tým z profesionálních šipkařů a sbírej body podle jejich skutečných výsledků na PDC turnajích. Celou sezónu.")
                .font(.system(size: 17))
                .foregroundStyle(.white.opacity(0.7))
            Spacer()
        }
        .padding(.horizontal, 26)
    }

    private var principle: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Jak to funguje")
                    .font(FantasyStyle.display(34))
                    .kerning(-1)
                    .foregroundStyle(.white)
                    .padding(.top, 30)
                rule("person.3.sequence.fill", "5 hráčů, 5 kategorií", "Jeden Superstar, Elite, Challenger, Contender a Underdog. Nižší kategorie násobí body víc.")
                rule("star.circle.fill", "Kapitán ×2", "Kapitán získá dvojnásobek bodů. Když nenastoupí, přebírá to vicekapitán.")
                rule("sterlingsign.circle.fill", "Rozpočet £100M", "Ceny hráčů se po každém kole mění podle formy a zájmu. Prodej vrací polovinu zisku.")
                rule("arrow.left.arrow.right.circle.fill", "2 přestupy zdarma", "Každé kolo. Další přestup stojí 4 body. Za odhlášeného hráče je výměna zdarma.")
                rule("arrow.triangle.2.circlepath.circle.fill", "Rotace 3 z 10", "Jeden hráč může za tvůj klub nastoupit nejvýš 3× v 10 kolech.")
                rule("checkmark.seal.fill", "Jen ověřené výsledky", "Finální body a odměny vznikají až z ověřených výsledků. Virtuální měna nejde vyplatit.")
            }
            .padding(.horizontal, 26)
            .padding(.bottom, 20)
        }
        .scrollIndicators(.hidden)
    }

    private func rule(_ symbol: String, _ title: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: symbol)
                .font(.system(size: 24, weight: .bold))
                .foregroundStyle(Theme.brand)
                .frame(width: 32)
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.system(size: 16, weight: .heavy)).foregroundStyle(.white)
                Text(text).font(.system(size: 14)).foregroundStyle(.white.opacity(0.6))
            }
        }
        .accessibilityElement(children: .combine)
    }

    private var identity: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text("Tvůj klub")
                    .font(FantasyStyle.display(34))
                    .kerning(-1)
                    .foregroundStyle(.white)
                    .padding(.top, 30)
                HStack(spacing: 16) {
                    FantasyEmblemBadge(code: emblem, primary: FantasyStyle.color(hex: color), size: 72)
                    VStack(alignment: .leading, spacing: 6) {
                        TextField("Název klubu", text: $name)
                            .font(.system(size: 22, weight: .heavy).width(.expanded))
                            .foregroundStyle(.white)
                            .focused($nameFocused)
                            .submitLabel(.done)
                            .textInputAutocapitalization(.words)
                        Text("3–30 znaků · písmena, číslice, mezery a . ' & -")
                            .font(.system(size: 12))
                            .foregroundStyle(FantasyStyle.dim)
                    }
                }
                .padding(18)
                .background(FantasyStyle.surface, in: RoundedRectangle(cornerRadius: 24, style: .continuous))

                Text("EMBLÉM").font(.system(size: 12, weight: .heavy)).kerning(1.4).foregroundStyle(FantasyStyle.dim)
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 5), spacing: 12) {
                    ForEach(emblems) { e in
                        Button {
                            emblem = e.code
                            appStore.tapHaptic(.light)
                        } label: {
                            FantasyEmblemBadge(code: e.code, primary: e.locked ? Color.white.opacity(0.12) : FantasyStyle.color(hex: color), secondary: e.locked ? .white.opacity(0.4) : .black, size: 54)
                                .overlay(alignment: .bottomTrailing) {
                                    if e.locked { Image(systemName: "lock.fill").font(.system(size: 12, weight: .bold)).foregroundStyle(.white).padding(3) }
                                }
                                .overlay(RoundedRectangle(cornerRadius: 17, style: .continuous).strokeBorder(e.code == emblem ? Color.white : .clear, lineWidth: 2.5).padding(-4))
                        }
                        .buttonStyle(.plain)
                        .disabled(e.locked)
                        .accessibilityLabel(e.name + (e.locked ? ", zamčeno" : ""))
                    }
                }
                Text("BARVA").font(.system(size: 12, weight: .heavy)).kerning(1.4).foregroundStyle(FantasyStyle.dim)
                HStack(spacing: 12) {
                    ForEach(colors, id: \.self) { c in
                        Button { color = c } label: {
                            Circle().fill(FantasyStyle.color(hex: c)).frame(width: 34, height: 34)
                                .overlay(Circle().strokeBorder(.white, lineWidth: c == color ? 3 : 0).padding(-4))
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Barva \(c)")
                    }
                }
            }
            .padding(.horizontal, 26)
            .padding(.bottom, 20)
        }
        .scrollIndicators(.hidden)
        .scrollDismissesKeyboard(.interactively)
    }

    private var budget: some View {
        VStack(alignment: .leading, spacing: 16) {
            Spacer()
            FantasyEmblemBadge(code: emblem, primary: FantasyStyle.color(hex: color), size: 64)
            Text(name.isEmpty ? "Tvůj klub" : name)
                .font(FantasyStyle.display(30))
                .kerning(-1)
                .foregroundStyle(.white)
            Text("POČÁTEČNÍ ROZPOČET").font(.system(size: 12, weight: .heavy)).kerning(1.4).foregroundStyle(FantasyStyle.dim)
            Text(store.dashboard?.startingBudget?.display ?? "£100M")
                .font(FantasyStyle.display(64))
                .kerning(-2)
                .foregroundStyle(Theme.brand)
            Text("Hned po založení sestavíš první tým a vybereš kapitána. Do uzávěrky prvního kola můžeš sestavu měnit bez omezení.")
                .font(.system(size: 15))
                .foregroundStyle(.white.opacity(0.65))
            if let error {
                Text(error).font(.system(size: 14, weight: .semibold)).foregroundStyle(.orange)
            }
            Spacer()
        }
        .padding(.horizontal, 26)
    }

    private var footer: some View {
        HStack(spacing: 12) {
            if step > 0 {
                Button { withAnimation(.snappy) { step -= 1 } } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 56, height: 56)
                        .background(FantasyStyle.surface, in: Circle())
                }
                .accessibilityLabel("Zpět")
            }
            Button {
                Task { await next() }
            } label: {
                if creating { ProgressView().tint(.black) } else { Text(step == 3 ? "Založit klub" : "Pokračovat") }
            }
            .buttonStyle(FantasyPrimaryButtonStyle(enabled: step != 2 || nameValid))
            .disabled((step == 2 && !nameValid) || creating)
        }
        .padding(.horizontal, 22)
        .padding(.bottom, 14)
    }

    private func next() async {
        nameFocused = false
        if step < 3 {
            withAnimation(.snappy) { step += 1 }
            return
        }
        guard let backend = store.backend else { return }
        creating = true
        defer { creating = false }
        do {
            let club = try await backend.createClub(name: name.trimmingCharacters(in: .whitespaces), emblem: emblem, primary: color, key: key)
            appStore.tapHaptic(.heavy)
            await store.created(club)
        } catch let e as FantasyAPIError where e.code.hasPrefix("INVALID_") {
            error = e.message
            step = 2
        } catch {
            self.error = error.localizedDescription
        }
    }
}
