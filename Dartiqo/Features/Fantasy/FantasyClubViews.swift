import PhotosUI
import SwiftUI

// MARK: - Klub

/// Profil klubu. Nahoře plocha v barvě klubu se znakem, názvem a postupem manažera, pod ní police s trofejemi,
/// graf sezóny, finance s posledními pohyby a soukromí. Body a pořadí tu nejsou, ty ukazuje Tým a Ligy.
struct FantasyClubTab: View {
    @EnvironmentObject private var store: FantasyStore
    @EnvironmentObject private var appStore: AppStore
    @Environment(\.horizontalSizeClass) private var widthClass
    @State private var history: [FantasyHistoryRow] = []
    @State private var wallet: FantasyWallet?
    @State private var progress: FantasyProgress?
    @State private var sheet: Sheet?
    // Logo klubu
    @State private var logoItem: PhotosPickerItem?
    @State private var pickingLogo = false
    @State private var uploadingLogo = false
    // Dynamic Island (stejně jako profil chatu): znak se při scrollu změní v kapku a vteče do ostrůvku
    @State private var offset: CGFloat = 0
    @State private var emblemY: CGFloat = 0
    @State private var viewport: CGFloat = 0
    @State private var bannerHeight: CGFloat = 400

    private enum Sheet: String, Identifiable {
        case cabinet, hall, wallet, tactics
        var id: Self { self }
    }

    private static let emblemSize: CGFloat = 104

    private var ink: Color { FantasyStyle.ink(on: store.clubColor) }
    private var scrolled: Bool { offset > bannerHeight - 8 }
    private var lightChrome: Bool { !scrolled && ink == .black && sheet == nil && !pickingLogo }

    var body: some View {
        let island = SocialChatIsland.rect
        let targetY = island?.midY ?? SocialChatIsland.topInset / 2
        let restY = emblemY + offset
        let travel = max(1, restY - targetY)
        let melt = min(1, max(0, offset / travel))

        ScrollView {
            VStack(spacing: 0) {
                if let club = store.club { banner(club) }
                VStack(spacing: 0) {
                    details
                }
                .frame(maxWidth: 700)
            }
            .padding(.bottom, 30)
            .frame(maxWidth: .infinity)
            .frame(minHeight: viewport + travel + 100, alignment: .top)
        }
        .scrollIndicators(.hidden)
        .onScrollGeometryChange(for: CGFloat.self) { $0.contentOffset.y + $0.contentInsets.top } action: { _, new in
            offset = new
        }
        .onScrollGeometryChange(for: CGFloat.self) { $0.containerSize.height } action: { _, new in
            viewport = new
        }
        .overlay(alignment: .top) {
            if let club = store.club {
                GeometryReader { proxy in
                    let originY = proxy.frame(in: .global).minY
                    SocialChatIslandAvatar(
                        author: SocialAuthor(publicId: "", username: "", first: "", last: "", photo: nil),
                        size: Self.emblemSize,
                        centerX: proxy.size.width / 2,
                        naturalY: emblemY - originY,
                        restY: restY - originY,
                        progress: melt,
                        stretch: max(0, -offset),
                        island: island.map { $0.offsetBy(dx: 0, dy: -originY) },
                        content: AnyView(emblem(club))
                    )
                }
                .ignoresSafeArea()
                .allowsHitTesting(false)
            }
        }
        // Nad světlou plochou tmavý stavový řádek a tlačítka, po odscrollování zpět do tmavého režimu
        .toolbarColorScheme(!scrolled && ink == .black ? .light : .dark, for: .navigationBar)
        .onChange(of: scrolled ? nil : ink, initial: true) { _, ink in store.setBannerInk(ink, for: .club) }
        .onChange(of: lightChrome, initial: true) { _, now in store.setLightChrome(now, for: .club) }
        .onDisappear { store.setLightChrome(false, for: .club) }
        .toolbar {
            // Na iPadu jsou uprostřed lišty záložky, titulek by přidal prázdný řádek
            if !WideLayout.tabsOnTop(widthClass) {
                ToolbarItem(placement: .principal) {
                    Text(store.club?.name ?? "Klub")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        // Až za barevnou plochou, ať se nekryje s panelem úrovně
                        .opacity(scrolled ? 1 : 0)
                        .animation(.easeInOut(duration: 0.2), value: scrolled)
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Menu { logoActions } label: { Label("Upravit logo", systemImage: "pencil") }
                    .tint(store.barTint(.club))
                    .disabled(uploadingLogo || store.backend == nil)
            }
        }
        .scrollEdgeEffectHidden(!scrolled, for: .top)
        .photosPicker(isPresented: $pickingLogo, selection: $logoItem, matching: .images, photoLibrary: .shared())
        .onChange(of: logoItem) { _, item in
            guard let item else { return }
            logoItem = nil
            Task { await uploadLogo(item) }
        }
        .steadySheet(item: $sheet, onDismiss: { Task { await load() } }) { s in
            Group {
                switch s {
                case .cabinet: FantasyCabinetSheet()
                case .hall: FantasyHallOfFameSheet()
                case .wallet: FantasyWalletSheet(rows: wallet?.transactions ?? [])
                case .tactics: FantasyTacticalStatsSheet()
                }
            }
            .presentationDetents([.large])
        }
        .task(id: store.revision) { await load() }
        .islandRefresh(fill: false) { await store.load(); await load() }
    }

    /// Co je pod pruhem klubu.
    @ViewBuilder private var details: some View {
        if let club = store.club {
            trophies
            if !history.isEmpty { FantasySeasonChart(history: history).id(history.count) }
            if store.isTactical {
                row("Taktika sezóny", "Síla pozic, nejlepší tahy a speciální žebříčky", symbol: "person.3.sequence.fill") { sheet = .tactics }
                    .background(FantasyStyle.surface, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
                    .padding(.horizontal, 16)
                    .padding(.top, 12)
            }
            if let f = wallet?.finance ?? club.season?.finance { finance(f) }
        }
        FantasyPrivacyCard()
        Text("Virtuální rozpočet Fantasy nejde vyplatit ani koupit za skutečné peníze.")
            .font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center).padding(24)
    }

    // MARK: Hlavička

    private func emblem(_ club: FantasyClub) -> some View {
        FantasyEmblemBadge(code: club.emblem.code, primary: ink, secondary: store.clubColor, size: Self.emblemSize, logo: club.logo)
    }

    /// Plocha v barvě klubu od horního okraje displeje. Znak kreslí překryv kvůli animaci do ostrůvku.
    private func banner(_ club: FantasyClub) -> some View {
        let color = store.clubColor
        let shape = UnevenRoundedRectangle(bottomLeadingRadius: 38, bottomTrailingRadius: 38, style: .continuous)
        return VStack(spacing: 14) {
            Menu { logoActions } label: {
                // Místo pro znak: měří polohu a přijímá klepnutí
                Color.clear
                    .frame(width: Self.emblemSize, height: Self.emblemSize)
                    .contentShape(Rectangle())
            }
            .disabled(uploadingLogo || store.backend == nil)
            .onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).midY } action: { emblemY = $0 }
            .accessibilityLabel("Logo klubu")

            VStack(spacing: 4) {
                Text(club.name)
                    .font(FantasyStyle.display(32)).kerning(-1.2)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.6)
                    .modifier(SocialChatFadeUnderBar())
                Text(subtitle(club))
                    .font(.footnote.weight(.semibold))
                    .opacity(0.62)
                    .multilineTextAlignment(.center)
                    .modifier(SocialChatFadeUnderBar())
            }
            if uploadingLogo || club.logoPending == true {
                HStack(spacing: 6) {
                    if uploadingLogo { ProgressView().controlSize(.mini).tint(ink) } else { Image(systemName: "clock") }
                    Text(uploadingLogo ? "Nahrávám logo" : "Nové logo čeká na schválení")
                }
                .font(.caption.weight(.bold))
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(ink.opacity(0.09), in: Capsule())
            }
            manager(club)
                .modifier(SocialChatFadeUnderBar())
                .frame(maxWidth: WideLayout.readable - 40)
        }
        .foregroundStyle(ink)
        // Na iPadu jde pruh přes celé okno
        .frame(maxWidth: WideLayout.usesColumns ? .infinity : WideLayout.readable - 40)
        .padding(.horizontal, 20)
        .padding(.top, 10)
        .padding(.bottom, 14)
        .background {
            ZStack {
                shape.fill(color)
                // Kruhy terče kolem znaku, jen o odstín tmavší než plocha
                GeometryReader { geo in
                    ForEach(0..<4, id: \.self) { i in
                        let d = Self.emblemSize * (1.75 + CGFloat(i) * 0.85)
                        Circle()
                            .strokeBorder(ink.opacity(0.06), lineWidth: i % 2 == 0 ? 20 : 2)
                            .frame(width: d, height: d)
                            .position(x: geo.size.width / 2, y: 10 + Self.emblemSize / 2)
                    }
                }
                // Nahoře smí kruhy pokračovat pod lištu, dole je ořízne zaoblení
                .mask(alignment: .bottom) { shape.padding(.top, -400) }
            }
            .accessibilityHidden(true)
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { bannerHeight = $0 }
        .background(alignment: .top) { color.frame(height: 1200).offset(y: -1199) }
        .frame(maxWidth: .infinity)
    }

    private func subtitle(_ club: FantasyClub) -> String {
        [club.season?.name, club.country,
         FantasyText.date(club.foundedAt).map { "od \($0.formatted(.dateTime.day().month(.wide).year()))" }]
            .compactMap { $0 }.joined(separator: " · ")
    }

    /// Úroveň manažera a kolik XP zbývá do další; otevře vitrínu s přehledem XP.
    private func manager(_ club: FantasyClub) -> some View {
        let m = club.manager
        let span = max(1, (m.nextAt ?? m.xp) - m.currentFloor)
        let done = m.nextAt == nil ? 1 : min(1, max(0, Double(m.xp - m.currentFloor) / Double(span)))
        return Button { sheet = .cabinet } label: {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 12) {
                    Text("\(m.level)")
                        .font(FantasyStyle.display(19))
                        .foregroundStyle(store.clubColor)
                        .frame(width: 42, height: 42)
                        .background(ink, in: Circle())
                    VStack(alignment: .leading, spacing: 1) {
                        Text("ÚROVEŇ MANAŽERA").font(.caption2.weight(.heavy)).kerning(1.2).opacity(0.62)
                        Text(m.name).font(.system(size: 18, weight: .heavy).width(.expanded))
                    }
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.right").font(.footnote.weight(.heavy)).opacity(0.5)
                }
                GeometryReader { g in
                    Capsule().fill(ink.opacity(0.15))
                        .overlay(alignment: .leading) { Capsule().fill(ink).frame(width: max(8, g.size.width * done)) }
                }
                .frame(height: 8)
                HStack {
                    Text("\(m.xp.formatted()) XP")
                    Spacer()
                    Text(m.nextAt.map { "do další úrovně \(max(0, $0 - m.xp).formatted()) XP" } ?? "nejvyšší úroveň").opacity(0.62)
                }
                .font(.caption.weight(.bold))
            }
            .padding(14)
            .background(ink.opacity(0.09), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .accessibilityElement(children: .combine)
        }
        .buttonStyle(FantasyPressStyle())
        .accessibilityHint("Otevře vitrínu a přehled XP")
    }

    @ViewBuilder private var logoActions: some View {
        let club = store.club
        let own = club?.logo != nil || club?.logoPending == true
        Button(own ? "Vybrat nové logo" : "Nahrát vlastní logo", systemImage: "photo.on.rectangle") { pickingLogo = true }
        if own {
            Button("Odebrat logo", systemImage: "trash", role: .destructive) { Task { await removeLogo() } }
        }
    }

    // MARK: Trofeje

    /// Police s trofejemi: nejdřív získané, za nimi obrysy těch, které ještě chybí.
    private var trophies: some View {
        let types = progress?.cabinet.types ?? []
        let sorted = types.filter(\.earned) + types.filter { !$0.earned }
        let style = [progress?.cosmetics.selected.title?.name, progress?.cosmetics.selected.frame?.name].compactMap { $0 }
        return VStack(spacing: 0) {
            FantasySectionTitle(title: "Vitrína", trailing: types.isEmpty ? nil : "\(types.filter(\.earned).count) z \(types.count) druhů")
            VStack(spacing: 0) {
                ScrollView(.horizontal) {
                    HStack(alignment: .top, spacing: 0) {
                        ForEach(sorted) { t in trophy(t) }
                    }
                    .padding(.horizontal, 8)
                }
                .scrollIndicators(.hidden)
                .frame(minHeight: 136)
                Divider().overlay(Color.white.opacity(0.08))
                row("Celá vitrína", style.isEmpty ? "Trofeje, tituly a rámečky" : style.joined(separator: " · "), symbol: "trophy.fill") { sheet = .cabinet }
                Divider().overlay(Color.white.opacity(0.08)).padding(.leading, 62)
                row("Hall of Fame", "Vítězové sezón a rekordy", symbol: "building.columns.fill") { sheet = .hall }
            }
            .background(FantasyStyle.surface)
            .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
            .padding(.horizontal, 16)
        }
    }

    private func trophy(_ t: FantasyCabinet.TrophyType) -> some View {
        Button { sheet = .cabinet } label: {
            VStack(spacing: 0) {
                FantasyTrophyIcon(code: t.code, earned: t.earned, size: 58)
                    .overlay(alignment: .topTrailing) {
                        if t.count > 1 {
                            Text("×\(t.count)").font(.system(size: 11, weight: .black)).foregroundStyle(.black)
                                .padding(.horizontal, 6).padding(.vertical, 2).background(.white, in: Capsule()).offset(x: 9, y: -7)
                        }
                    }
                    .padding(.top, 18)
                // Deska police navazuje na sousední trofeje
                Rectangle()
                    .fill(LinearGradient(colors: [.white.opacity(0.28), .white.opacity(0.06)], startPoint: .top, endPoint: .bottom))
                    .frame(height: 5)
                Text(t.name)
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(t.earned ? .white : .white.opacity(0.4))
                    .multilineTextAlignment(.center)
                    .lineLimit(2, reservesSpace: true)
                    .padding(.horizontal, 6)
                    .padding(.top, 9)
                    .padding(.bottom, 12)
            }
            .frame(width: 96)
            .contentShape(Rectangle())
            .accessibilityElement(children: .combine)
            .accessibilityValue(t.earned ? "získáno \(t.count)×" : "zatím nezískáno")
        }
        .buttonStyle(.plain)
    }

    private func row(_ title: String, _ text: String, symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: symbol)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(store.clubColor)
                    .frame(width: 34, height: 34)
                    .background(store.clubColor.opacity(0.13), in: Circle())
                VStack(alignment: .leading, spacing: 1) {
                    Text(title).font(.subheadline.weight(.bold)).foregroundStyle(.white)
                    Text(text).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                }
                Spacer(minLength: 4)
                Image(systemName: "chevron.right").font(.footnote.weight(.bold)).foregroundStyle(.secondary)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .contentShape(Rectangle())
            .accessibilityElement(children: .combine)
        }
        .buttonStyle(FantasyPressStyle())
    }

    // MARK: Finance

    /// Hodnota klubu, z čeho se skládá (sestava a hotovost), a poslední pohyby. Čísla jsou ze serveru.
    private func finance(_ f: FantasyFinance) -> some View {
        let squad = max(0, f.squadSellingValue.amount)
        let cash = max(0, f.cash.amount)
        let share = CGFloat(squad) / CGFloat(max(1, squad + cash))
        let rows = wallet?.transactions ?? []
        return VStack(spacing: 0) {
            FantasySectionTitle(title: "Finance")
            VStack(spacing: 0) {
                VStack(alignment: .leading, spacing: 14) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text("HODNOTA KLUBU").font(.caption2.weight(.heavy)).kerning(1.2).foregroundStyle(.secondary)
                        Text(f.totalAvailableValue.display)
                            .font(FantasyStyle.display(40)).kerning(-1.5)
                            .lineLimit(1).minimumScaleFactor(0.6)
                            .contentTransition(.numericText())
                    }
                    .accessibilityElement(children: .combine)
                    GeometryReader { g in
                        HStack(spacing: 3) {
                            if squad > 0 { Capsule().fill(store.clubColor).frame(width: cash > 0 ? max(8, (g.size.width - 3) * share) : g.size.width) }
                            if cash > 0 || squad == 0 { Capsule().fill(Color.white.opacity(0.3)) }
                        }
                    }
                    .frame(height: 12)
                    HStack(alignment: .top) {
                        legend(store.clubColor, "Sestava při prodeji", f.squadSellingValue.display)
                        Spacer()
                        legend(.white.opacity(0.3), "Hotovost", f.cash.display)
                    }
                    HStack(alignment: .top, spacing: 10) {
                        FantasyStat(label: "Tržní cena", value: f.squadMarketValue.display)
                        FantasyStat(label: "Odměny", value: f.rewardsTotal?.display ?? "—")
                        FantasyStat(label: "Zisk", value: f.realizedProfit?.display ?? "—")
                    }
                    .padding(.top, 4)
                }
                .padding(18)
                if !rows.isEmpty {
                    ForEach(rows.prefix(3)) { t in
                        Divider().overlay(Color.white.opacity(0.08)).padding(.leading, 62)
                        FantasyWalletRow(row: t)
                    }
                    if rows.count > 3 {
                        Divider().overlay(Color.white.opacity(0.08))
                        Button { sheet = .wallet } label: {
                            HStack {
                                Text("Všechny pohyby").font(.subheadline.weight(.bold)).foregroundStyle(.white)
                                Spacer()
                                Image(systemName: "chevron.right").font(.footnote.weight(.bold)).foregroundStyle(.secondary)
                            }
                            .padding(16)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(FantasyPressStyle())
                    }
                }
            }
            .background(FantasyStyle.surface, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
            .padding(.horizontal, 16)
        }
    }

    private func legend(_ color: Color, _ label: String, _ value: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 7) {
            Circle().fill(color).frame(width: 9, height: 9)
            VStack(alignment: .leading, spacing: 1) {
                Text(value).font(.subheadline.weight(.heavy))
                Text(label).font(.caption).foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }

    // MARK: Data

    private func uploadLogo(_ item: PhotosPickerItem) async {
        guard let backend = store.backend else { return }
        uploadingLogo = true
        defer { uploadingLogo = false }
        guard let raw = try? await item.loadTransferable(type: Data.self), let jpeg = await SocialMediaPrep.photo(raw) else {
            store.error = "Obrázek se nepodařilo načíst."
            return
        }
        do {
            let result = try await backend.uploadLogo(jpeg)
            appStore.tapHaptic(.medium)
            store.toast = result.logoPending ? "Logo čeká na schválení" : "Logo klubu nastaveno"
            await store.load()
        } catch {
            store.error = error.localizedDescription
        }
    }

    private func removeLogo() async {
        do {
            try await store.backend?.removeLogo()
            store.toast = "Klub má zase emblém"
            await store.load()
        } catch {
            store.error = error.localizedDescription
        }
    }

    /// Co se nepodaří načíst, nechá na obrazovce poslední známá data.
    private func load() async {
        guard let backend = store.backend else { return }
        async let h = try? backend.history()
        async let w = try? backend.wallet()
        async let p = try? backend.progress()
        if let h = await h { history = h }
        if let w = await w { wallet = w }
        if let p = await p { progress = p }
    }
}

// MARK: - Graf sezóny

/// Body všech kol jako sloupce; klepnutím se vybere kolo a nahoře se ukážou jeho body, místo a odměna.
struct FantasySeasonChart: View {
    var history: [FantasyHistoryRow]
    @EnvironmentObject private var store: FantasyStore
    @EnvironmentObject private var appStore: AppStore
    @State private var picked: Int?

    private static let height: CGFloat = 120

    var body: some View {
        let rows = history.sorted { $0.sequence < $1.sequence }
        let done = rows.filter { $0.status == "FINAL" }
        let top = max(rows.map(\.points).max() ?? 1, 1)
        let current = rows.first { $0.id == picked } ?? rows.last
        VStack(spacing: 0) {
            FantasySectionTitle(title: "Sezóna po kolech", trailing: "\(rows.count) \(rows.count == 1 ? "kolo" : (2...4).contains(rows.count) ? "kola" : "kol")")
            VStack(alignment: .leading, spacing: 16) {
                if let current { detail(current) }
                ScrollView(.horizontal) {
                    HStack(alignment: .bottom, spacing: 8) {
                        ForEach(rows) { bar($0, top: top, on: $0.id == current?.id) }
                    }
                    .padding(.horizontal, 18)
                    .containerRelativeFrame(.horizontal, alignment: .leading) { length, _ in max(length, CGFloat(rows.count) * 46 + 28) }
                }
                .scrollIndicators(.hidden)
                .defaultScrollAnchor(.trailing)
                if !done.isEmpty {
                    HStack(alignment: .top, spacing: 10) {
                        FantasyStat(label: "Průměr", value: FantasyText.points((done.map(\.points).reduce(0, +) / Double(done.count) * 10).rounded() / 10))
                        FantasyStat(label: "Nejvíc bodů", value: FantasyText.points(done.map(\.points).max()))
                        FantasyStat(label: "Nejlepší místo", value: done.compactMap(\.rank).min().map { "\($0)." } ?? "—")
                    }
                    .padding(.horizontal, 18)
                }
            }
            .padding(.vertical, 18)
            .background(FantasyStyle.surface, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
            .padding(.horizontal, 16)
        }
    }

    private func detail(_ h: FantasyHistoryRow) -> some View {
        let notes = [h.rank.map { "\($0). místo" }, h.chip.map { c in store.chips.first { $0.code == c }?.name ?? c }].compactMap { $0 }
        return HStack(alignment: .lastTextBaseline) {
            VStack(alignment: .leading, spacing: 0) {
                Text((h.name.components(separatedBy: " · ").first ?? h.name).uppercased() + (h.status == "FINAL" ? "" : " · PRŮBĚŽNĚ"))
                    .font(.caption2.weight(.heavy)).kerning(1.2)
                    .foregroundStyle(h.status == "FINAL" ? Color.secondary : .orange)
                Text("\(FantasyText.points(h.points)) b.")
                    .font(FantasyStyle.display(32)).kerning(-1.2)
                    .contentTransition(.numericText())
            }
            Spacer(minLength: 8)
            VStack(alignment: .trailing, spacing: 2) {
                if let r = h.reward { Text("+" + r.display).font(.subheadline.weight(.heavy)).foregroundStyle(Theme.positive) }
                Text(notes.joined(separator: " · ")).font(.footnote.weight(.semibold)).foregroundStyle(.secondary)
            }
        }
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .padding(.horizontal, 18)
        .accessibilityElement(children: .combine)
    }

    private func bar(_ h: FantasyHistoryRow, top: Double, on: Bool) -> some View {
        Button {
            appStore.tapHaptic(.light)
            withAnimation(.snappy) { picked = h.id }
        } label: {
            VStack(spacing: 7) {
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(on ? store.clubColor : Color.white.opacity(0.16))
                    .frame(height: max(8, Self.height * CGFloat(max(0, h.points) / top)))
                    .frame(height: Self.height, alignment: .bottom)
                Text("\(h.sequence)")
                    .font(.caption.weight(.heavy))
                    .foregroundStyle(on ? .white : .secondary)
            }
            .frame(minWidth: 38, maxWidth: 64)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Kolo \(h.sequence), \(FantasyText.points(h.points)) bodů")
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}

// MARK: - Pohyby na účtu

struct FantasyWalletRow: View {
    var row: FantasyWallet.Row

    private var symbol: String {
        switch row.kind {
        case "STARTING_CAPITAL": "banknote.fill"
        case "PURCHASE": "cart.fill"
        case "SALE": "tag.fill"
        case "REWARD", "REWARD_CORRECTION": "trophy.fill"
        default: "wrench.and.screwdriver.fill"
        }
    }

    var body: some View {
        let plus = row.amount.amount >= 0
        HStack(spacing: 12) {
            Image(systemName: symbol)
                .font(.footnote.weight(.bold))
                .foregroundStyle(plus ? Theme.positive : .white.opacity(0.8))
                .frame(width: 34, height: 34)
                .background((plus ? Theme.positive : Color.white).opacity(0.12), in: Circle())
            VStack(alignment: .leading, spacing: 2) {
                Text(FantasyText.walletKind(row.kind)).font(.subheadline.weight(.bold))
                Text(row.note ?? FantasyText.deadline(row.at)).font(.caption).foregroundStyle(.secondary).lineLimit(1)
            }
            Spacer(minLength: 4)
            VStack(alignment: .trailing, spacing: 2) {
                Text((row.amount.amount > 0 ? "+" : row.amount.amount < 0 ? "−" : "") + row.amount.unsigned).font(.subheadline.weight(.heavy))
                    .foregroundStyle(plus ? Theme.positive : .white)
                Text("zůstatek \(row.balanceAfter.display)").font(.caption2).foregroundStyle(.secondary)
            }
            .fixedSize()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 11)
        .accessibilityElement(children: .combine)
    }
}

struct FantasyWalletSheet: View {
    var rows: [FantasyWallet.Row]
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(rows) { r in
                        if r.id != rows.first?.id { Divider().overlay(Color.white.opacity(0.08)).padding(.leading, 62) }
                        FantasyWalletRow(row: r)
                    }
                }
                .padding(.vertical, 4)
                .background(FantasyStyle.surface, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
                .padding(16)
                .frame(maxWidth: 700)
                .frame(maxWidth: .infinity)
            }
            .scrollIndicators(.hidden)
            .background(FantasyBackdrop())
            .navigationTitle("Všechny pohyby")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { Button { dismiss() } label: { Label("Zavřít", systemImage: "xmark") }.tint(FantasyStyle.bar) }
            }
        }
    }
}
