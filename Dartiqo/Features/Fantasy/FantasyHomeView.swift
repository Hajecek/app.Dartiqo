import SwiftUI

/// Vstup do DARTIQO FANTASY jako samostatná obrazovka přes celý displej se systémovým TabView:
/// Tým (sestava a body), Přestupy, Kolo, Ligy a Klub. Každá záložka má vlastní navigaci s velkým titulkem,
/// toolbarem (zavřít, notifikace, menu akcí) a jemným barevným přechodem nahoře. Bez klubu provede onboardingem.
struct FantasyHomeView: View {
    @EnvironmentObject private var appStore: AppStore
    @Environment(\.dismiss) private var dismiss
    @StateObject private var store = FantasyStore()
    @State private var tab: FantasyTab = .team
    @Environment(\.horizontalSizeClass) private var widthClass
    /// Na iPadu dostane lišta barvy dřív, než se záložky poprvé ukážou. Jinak by tlačítka při otevření chvíli
    /// stála o řádek níž a obsah by pak poskočil (`barsInOneRow`).
    @State private var chromeReady = !WideLayout.usesColumns

    /// Na iPadu leží záložky nahoře na ploše v barvě klubu: na světlé jsou tmavé, jinak by nešly přečíst.
    /// V úzkém okně jsou dole na černé jako na iPhonu.
    private var darkTabs: Bool {
        WideLayout.tabsOnTop(widthClass) && store.barTint(tab) == .black
    }

    var body: some View {
        Group {
            if store.phase == .ready, chromeReady {
                shell
            } else {
                NavigationStack {
                    phaseContent
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                        .background { FantasyBackdrop() }
                        .navigationTitle(store.phase == .onboarding ? "" : "Fantasy")
                        .navigationBarTitleDisplayMode(.inline)
                        .toolbar { FantasyCloseItem() }
                }
            }
        }
        .tint(Theme.brand)
        // Obsah je vždy tmavý; světlý režim okna jen ztmaví stavový řádek nad světlým bannerem Týmu a Klubu
        .preferredColorScheme(store.phase == .ready && store.lightChrome.contains(tab) && !store.chromeCovered ? .light : .dark)
        .environment(\.colorScheme, .dark)
        .environmentObject(store)
        .environment(\.fantasyClose, FantasyCloseAction { dismiss() })
        .task { await store.load() }
        .task(id: store.phase) {
            guard store.phase == .ready, !chromeReady else { return }
            store.prepareTeamChrome()
            try? await Task.sleep(for: .milliseconds(60))
            chromeReady = true
        }
        .onChange(of: store.toast) { _, text in
            guard let text else { return }
            store.toast = nil
            IslandToast.shared.show(text)
        }
        .alert("Fantasy", isPresented: Binding(get: { store.error != nil }, set: { if !$0 { store.error = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(store.error ?? "")
        }
    }

    @ViewBuilder private var phaseContent: some View {
        switch store.phase {
        case .loading, .ready:
            VStack(spacing: 14) {
                FantasySkeleton(height: 190)
                FantasySkeleton(height: 110)
                FantasySkeleton(height: 260)
            }
            .padding(.top, 20)
        case .signedOut:
            FantasyPlaceholder(symbol: "person.crop.circle.badge.exclamationmark", title: "Přihlas se",
                               text: "Fantasy klub se ukládá na server Dartiqo. Přihlas se ke svému účtu v Profilu.")
                .padding(.top, 80)
        case .notOpen(let message):
            FantasyPlaceholder(symbol: "hourglass", title: "Fantasy se připravuje", text: message)
                .padding(.top, 80)
        case .failed(let message):
            VStack(spacing: 8) {
                FantasyPlaceholder(symbol: "wifi.exclamationmark", title: "Nepodařilo se načíst", text: message, tint: .orange)
                Button("Zkusit znovu") { Task { await store.load() } }
                    .buttonStyle(.glassProminent)
            }
            .padding(.top, 60)
        case .onboarding:
            FantasyOnboardingView(store: store)
        }
    }

    private var shell: some View {
        TabView(selection: $tab) {
            Tab(FantasyTab.team.title, systemImage: FantasyTab.team.symbol, value: FantasyTab.team) {
                FantasyTabRoot(tab: .team) { FantasyTeamTab(tab: $tab) }
            }
            Tab(FantasyTab.market.title, systemImage: FantasyTab.market.symbol, value: FantasyTab.market) {
                FantasyTabRoot(tab: .market) { FantasyMarketTab() }
            }
            Tab(FantasyTab.gameweek.title, systemImage: FantasyTab.gameweek.symbol, value: FantasyTab.gameweek) {
                FantasyTabRoot(tab: .gameweek) { FantasyGameweekTab() }
            }
            Tab(FantasyTab.leagues.title, systemImage: FantasyTab.leagues.symbol, value: FantasyTab.leagues) {
                FantasyTabRoot(tab: .leagues) { FantasyLeaguesTab() }
            }
            Tab(FantasyTab.club.title, systemImage: FantasyTab.club.symbol, value: FantasyTab.club) {
                FantasyTabRoot(tab: .club) { FantasyClubTab() }
            }
        }
        // Tým se většinou vejde bez posouvání: sbalená lišta by se po návratu ze žebříčku sama nerozbalila
        .tabBarMinimizeBehavior(tab == .team ? .never : .onScrollDown)
        .toolbarColorScheme(darkTabs ? .light : .dark, for: .tabBar)
        .tint(darkTabs ? .black : Theme.brand)
        // Pět záložek se vejde nahoru; s tlačítkem postranního panelu by se lišta rozpadla do dvou řádků
        .tabViewStyle(.tabBarOnly)
        .tabViewBottomAccessory(isEnabled: store.needsDecision) { FantasyDraftAccessory().environment(\.colorScheme, .dark) }
        // Jen pro záložky, jejich obsah zůstává tmavý (`FantasyTabRoot`)
        .environment(\.colorScheme, darkTabs ? .light : .dark)
        .onChange(of: tab) { appStore.tapHaptic(.light) }
    }
}

/// UI testy a ukázka: `-fantasyDemo` s `DARTIQO_FANTASY_DEMO` otevře Fantasy hned po startu, bez účtu (jen DEBUG).
enum FantasyDemo {
    static var opensAtLaunch: Bool {
        #if DEBUG
        ProcessInfo.processInfo.arguments.contains("-fantasyDemo") && ProcessInfo.processInfo.environment["DARTIQO_FANTASY_DEMO"] != nil
        #else
        false
        #endif
    }
}

/// Otevře Fantasy přes celý displej (vlastní tab bar a navigace modulu).
struct FantasyLaunchLink<Label: View>: View {
    @ViewBuilder var label: Label
    @State private var open = false

    var body: some View {
        Button { open = true } label: { label }
            .fullScreenCover(isPresented: $open) { FantasyHomeView() }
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
        case .team: "tshirt"
        case .market: "arrow.left.arrow.right"
        case .gameweek: "chart.bar.xaxis"
        case .leagues: "trophy"
        case .club: "shield.lefthalf.filled"
        }
    }
}

/// Zavření celé Fantasy obrazovky (z toolbaru libovolné záložky).
struct FantasyCloseAction {
    var action: () -> Void = {}
    func callAsFunction() { action() }
}

private struct FantasyCloseKey: EnvironmentKey {
    static let defaultValue = FantasyCloseAction()
}

extension EnvironmentValues {
    var fantasyClose: FantasyCloseAction {
        get { self[FantasyCloseKey.self] }
        set { self[FantasyCloseKey.self] = newValue }
    }
}

/// Tlačítko Zavřít v levé části toolbaru.
struct FantasyCloseItem: ToolbarContent {
    var tint = FantasyStyle.bar
    @Environment(\.fantasyClose) private var close

    var body: some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            Button("Zavřít", systemImage: "xmark") { close() }.tint(tint)
        }
    }
}

/// Kořen záložky: navigace s velkým titulkem, přechodem v barvě klubu a toolbarem (zavřít, notifikace).
/// Vlastní akce záložky si přidává obsah do toolbaru sám.
struct FantasyTabRoot<Content: View>: View {
    var tab: FantasyTab
    @ViewBuilder var content: Content
    @EnvironmentObject private var store: FantasyStore
    @State private var showNotifications = false

    var body: some View {
        NavigationStack {
            content
                .tint(Theme.brand)
                // Tým, Přestupy a Klub mají vlastní plochu v barvě klubu, Kolo žádnou: pod nimi čistá černá
                .background {
                    if tab == .leagues { FantasyBackdrop(color: store.clubColor) } else { Color.black.ignoresSafeArea() }
                }
                .barsInOneRow()
                // Tým, Kolo a Klub mají vlastní hlavičku; titulek do lišty si nastavuje sám až po odscrollování
                .modifier(FantasyRootTitle(title: tab == .team || tab == .gameweek || tab == .club ? nil : tab.title, large: tab != .market))
                .toolbar {
                    FantasyCloseItem(tint: store.barTint(tab))
                    ToolbarItem(placement: .topBarTrailing) {
                        Button { showNotifications = true } label: {
                            Label("Notifikace", systemImage: store.unread > 0 ? "bell.badge" : "bell")
                        }
                        .tint(store.barTint(tab))
                        .badge(store.unread)
                        .accessibilityLabel(store.unread > 0 ? "Notifikace, \(store.unread) nepřečtené" : "Notifikace")
                    }
                    ToolbarSpacer(.fixed, placement: .topBarTrailing)
                }
                .onChange(of: showNotifications) { _, now in store.chromeCovered = now }
                .steadySheet(isPresented: $showNotifications) {
                    FantasyNotificationsSheet()
                        .tint(Theme.brand)
                        .presentationDetents([.large])
                }
        }
        // Tlačítko Zpět
        .tint(FantasyStyle.bar)
        .environment(\.colorScheme, .dark)
    }
}

/// Velký titulek záložky (Přestupy malý, nahoře mají hledání a rozpočet; na iPadu všechny malé, obsah stojí uprostřed); bez titulku (Tým) jen malá lišta, titulek si obrazovka řídí sama.
private struct FantasyRootTitle: ViewModifier {
    var title: String?
    var large = true

    func body(content: Content) -> some View {
        if let title {
            content.navigationTitle(title).navigationBarTitleDisplayMode(large && !WideLayout.usesColumns ? .large : .inline)
        } else {
            content.navigationBarTitleDisplayMode(.inline)
        }
    }
}

/// Pozadí obrazovek: černá s jemným světlem v barvě klubu nahoře, které se ztrácí do tmy.
struct FantasyBackdrop: View {
    var color: Color = Theme.brand

    var body: some View {
        ZStack(alignment: .top) {
            Color.black
            LinearGradient(stops: [
                .init(color: color.opacity(0.17), location: 0),
                .init(color: color.opacity(0.05), location: 0.5),
                .init(color: .clear, location: 1),
            ], startPoint: .top, endPoint: .bottom)
            .frame(height: 520)
            RadialGradient(colors: [color.opacity(0.14), .clear], center: UnitPoint(x: 0.85, y: 0), startRadius: 0, endRadius: 380)
                .frame(height: 520)
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}

/// Nativní lišta nad tab barem. Změny se ukládají samy; tady se ukáže jen ta, která by stála body, neprošla, nebo se nepovedla uložit.
struct FantasyDraftAccessory: View {
    @EnvironmentObject private var store: FantasyStore
    @Environment(\.tabViewBottomAccessoryPlacement) private var placement

    var body: some View {
        let valid = store.preview?.preview.valid ?? false
        let ready = valid || store.saveFailed
        HStack(spacing: 12) {
            Image(systemName: valid ? "tshirt.fill" : "exclamationmark.triangle.fill")
                .foregroundStyle(valid ? Theme.brand : .orange)
            VStack(alignment: .leading, spacing: 0) {
                Text(store.saveFailed ? "Nepodařilo se uložit" : valid ? "Přestup navíc stojí body" : "Změna nejde uložit").font(.subheadline.weight(.semibold)).lineLimit(1)
                if placement != .inline, let p = store.preview {
                    Text(p.errors.first?.message ?? stats(p)).font(.caption)
                        .foregroundStyle(p.errors.isEmpty ? AnyShapeStyle(.secondary) : AnyShapeStyle(.orange))
                        .lineLimit(p.errors.isEmpty ? 1 : 2).minimumScaleFactor(0.8)
                        .contentTransition(.numericText())
                }
            }
            Spacer(minLength: 4)
            if store.previewing || store.saving { ProgressView().controlSize(.small) }
            Button("Zahodit", systemImage: "arrow.uturn.backward") { store.discardDraft() }
                .labelStyle(.iconOnly)
            Button {
                if store.saveFailed { store.retrySave() } else { Task { await store.confirm() } }
            } label: {
                Text(store.saveFailed ? "Zkusit znovu" : (store.preview?.penalty ?? 0) > 0 ? "Uložit za −\(FantasyText.points(store.preview?.penalty)) b." : "Uložit")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(ready ? .black : .secondary)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 7)
                    .background(ready ? Theme.brand : Color.white.opacity(0.12), in: Capsule())
            }
            .buttonStyle(.plain)
            .disabled(!ready || store.saving || store.previewing)
        }
        .padding(.horizontal, 16)
    }

    private func stats(_ p: FantasyPreview) -> String {
        var parts = ["Hotovost \(p.preview.cashAfter.display)", "\(p.preview.freeLeftAfter) zdarma"]
        if p.penalty > 0 { parts.append("−\(FantasyText.points(p.penalty)) b.") }
        return parts.joined(separator: " · ")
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
        .readableWidth(560)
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
                if store.isTactical {
                    rule("person.3.sequence.fill", "5 hráčů, 5 pozic", "Vyber kohokoli a dej ho na Captain, Power, Finisher, Sniper nebo Warrior. Každá pozice boduje jinak.")
                    rule("crown.fill", "Captain ×2, ostatní se specializují", "Captain zdvojnásobí všechno. Power dostane víc za 180, Finisher za checkouty, Sniper za průměr a Warrior za výhry.")
                    rule("arrow.left.arrow.right", "Pozice měníš zdarma", "Až do uzávěrky přeskládej pětici, jak chceš. Výměna pozic není přestup.")
                } else {
                rule("person.3.sequence.fill", "5 hráčů, 5 kategorií", "Jeden Superstar, Elite, Challenger, Contender a Underdog. Nižší kategorie násobí body víc.")
                rule("star.circle.fill", "Kapitán ×2", "Kapitán získá dvojnásobek bodů. Když nenastoupí, přebírá to vicekapitán.")
                }
                rule("sterlingsign.circle.fill", "Rozpočet £100M", "Ceny hráčů se po každém kole mění podle formy a zájmu. Prodej vrací polovinu zisku.")
                rule("arrow.left.arrow.right.circle.fill", "2 přestupy zdarma", "Každé kolo. Další přestup stojí 4 body. Za odhlášeného hráče je výměna zdarma.")
                if !store.isTactical { rule("arrow.triangle.2.circlepath.circle.fill", "Rotace 3 z 10", "Jeden hráč může za tvůj klub nastoupit nejvýš 3× v 10 kolech.") }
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
            Text("Hned po založení sestavíš první tým. Do uzávěrky prvního kola můžeš sestavu měnit bez omezení.")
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
