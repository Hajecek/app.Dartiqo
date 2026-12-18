import SwiftUI

// MARK: - Tým

/// Domovská obrazovka Fantasy. Nahoře banner v barvě klubu přes celý horní okraj: body sezóny, pořadí
/// a poslední kolo. Pod ním sestava: pět karet hráčů s dresy (2 + 3); klepnutí na kartu otevře okno výběru
/// hráče dané kategorie (tam je i kapitán, vicekapitán a role). V uzamčeném kole otevře detail hráče.
/// Ceny, hotovost po změně i chyby počítá server (náhled); uložení je v liště nad tab barem.
struct FantasyTeamTab: View {
    @Binding var tab: FantasyTab
    @EnvironmentObject private var store: FantasyStore
    @EnvironmentObject private var appStore: AppStore
    @State private var selected: FantasyStore.SlotView?
    @State private var picking: FantasyCategory?
    @State private var pendingPick: FantasyCategory?
    @State private var showChips = false
    @State private var suggestion: FantasyAutopick?
    @State private var share: FantasyShareRef?
    @State private var history: [FantasyHistoryRow] = []
    @State private var scrolled = false
    @State private var bannerHeight: CGFloat = 240

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                banner
                if let t = store.team {
                    lineupHeader(t)
                    slots(t)
                } else {
                    closed
                }
            }
            .padding(.bottom, 30)
            .frame(maxWidth: 700)
            .frame(maxWidth: .infinity)
        }
        .scrollIndicators(.hidden)
        .onScrollGeometryChange(for: Bool.self) { $0.contentOffset.y + $0.contentInsets.top > bannerHeight - 8 } action: { _, now in
            withAnimation(.easeInOut(duration: 0.2)) { scrolled = now }
        }
        .navigationTitle(scrolled ? (store.club?.name ?? "Můj tým") : "")
        // Nad světlým bannerem tmavý stavový řádek a tlačítka, po odscrollování zpět do tmavého režimu
        .toolbarColorScheme(!scrolled && FantasyStyle.ink(on: store.clubColor) == .black ? .light : .dark, for: .navigationBar)
        .islandRefresh(fill: false) { await store.load(); await loadHistory() }
        .task(id: store.revision) { await loadHistory() }
        .onChange(of: lightChrome, initial: true) { _, now in store.lightChrome = now }
        .onDisappear { store.lightChrome = false }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) { menu.badge(issues.count) }
        }
        .animation(.snappy, value: store.hasDraft)
        .sheet(item: $selected, onDismiss: {
            if let p = pendingPick { pendingPick = nil; picking = p }
        }) { slot in
            FantasyPlayerSheet(slot: slot, openMarket: { pendingPick = FantasyCategory(rawValue: slot.slot) })
                .presentationDetents([.medium, .large])
        }
        .sheet(item: $picking) { c in
            FantasyPickSheet(category: c)
                .presentationDetents([.large])
        }
        .sheet(isPresented: $showChips) {
            FantasyChipsSheet()
                .presentationDetents([.large])
        }
        .sheet(item: $share) { ref in
            FantasyShareSheet(ref: ref)
                .presentationDetents([.large])
        }
        .sheet(item: $suggestion) { s in
            FantasyAutopickSheet(suggestion: s)
                .presentationDetents([.medium, .large])
        }
    }

    /// Nahoře je vidět světlý banner a nic ho nepřekrývá: stavový řádek má být tmavý.
    private var lightChrome: Bool {
        !scrolled && FantasyStyle.ink(on: store.clubColor) == .black
            && selected == nil && picking == nil && !showChips && share == nil && suggestion == nil
    }

    // MARK: Banner

    /// Plocha v barvě klubu od horního okraje displeje: klub, body sezóny a pořadí velkým písmem,
    /// dole poslední kolo (klepnutím na body kola).
    private var banner: some View {
        let club = store.club
        let season = club?.season
        let color = store.clubColor
        let ink = FantasyStyle.ink(on: color)
        let shape = UnevenRoundedRectangle(bottomLeadingRadius: 38, bottomTrailingRadius: 38, style: .continuous)
        return VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                FantasyEmblemBadge(code: club?.emblem.code ?? "", primary: ink, secondary: color, size: 46, logo: club?.logo)
                VStack(alignment: .leading, spacing: 1) {
                    Text(club?.name ?? "Můj tým")
                        .font(FantasyStyle.display(21))
                        .kerning(-0.6)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                    Text([season?.name, club.map { "\($0.manager.name) · úroveň \($0.manager.level)" }].compactMap { $0 }.joined(separator: " · "))
                        .font(.caption.weight(.semibold))
                        .opacity(0.62)
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
            }
            HStack(alignment: .lastTextBaseline, spacing: 12) {
                VStack(alignment: .leading, spacing: -2) {
                    bannerLabel("BODY SEZÓNY")
                    Text(FantasyText.points(season?.totalPoints))
                        .font(FantasyStyle.display(56))
                        .kerning(-3)
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                        .contentTransition(.numericText())
                }
                .accessibilityElement(children: .combine)
                Spacer(minLength: 8)
                VStack(alignment: .trailing, spacing: -2) {
                    bannerLabel("POŘADÍ")
                    Text(season?.globalRank.map { "\($0)." } ?? "—")
                        .font(FantasyStyle.display(40))
                        .kerning(-1.5)
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                        .contentTransition(.numericText())
                }
                .accessibilityElement(children: .combine)
            }
            lastRound(ink: ink)
        }
        .foregroundStyle(ink)
        .padding(.horizontal, 20)
        .padding(.top, 6)
        .padding(.bottom, 14)
        .background {
            ZStack(alignment: .top) {
                shape.fill(color)
                // Kruhy terče vykukující zprava, jen o odstín tmavší než plocha; nesahají k hornímu okraji
                GeometryReader { geo in
                    let reach = geo.size.height * 0.58
                    ForEach(0..<5, id: \.self) { i in
                        let d = reach * 2 * (0.24 + CGFloat(i) * 0.19)
                        Circle()
                            .strokeBorder(ink.opacity(0.07), lineWidth: i % 2 == 0 ? reach * 0.13 : 2)
                            .frame(width: d, height: d)
                            .position(x: geo.size.width - 30, y: reach)
                    }
                }
                .clipShape(shape)
            }
            .accessibilityHidden(true)
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { bannerHeight = $0 }
        // Barva pokračuje nahoru pod lištu a stavový řádek i při přetažení dolů
        .background(alignment: .top) { color.frame(height: 1200).offset(y: -1199) }
    }

    private func bannerLabel(_ text: String) -> some View {
        Text(text).font(.caption2.weight(.heavy)).kerning(1.4).opacity(0.62)
    }

    /// Poslední vyhodnocené kolo: body, pořadí v kole a sloupce posledních kol.
    private func lastRound(ink: Color) -> some View {
        let rows = history.sorted { $0.sequence < $1.sequence }
        let last = rows.last
        let recent = Array(rows.suffix(6))
        let top = max(recent.map(\.points).max() ?? 1, 1)
        return Button { tab = .gameweek } label: {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 1) {
                    Text(last.map { $0.name.uppercased() } ?? "POSLEDNÍ KOLO")
                        .font(.caption2.weight(.heavy)).kerning(1.2).opacity(0.62)
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text(last.map { "\(FantasyText.points($0.points)) b." } ?? "Zatím bez bodů")
                            .font(.system(size: 19, weight: .heavy).width(.expanded))
                            .contentTransition(.numericText())
                        if let r = last?.rank {
                            Text("\(r). v kole").font(.footnote.weight(.bold)).opacity(0.62)
                        }
                    }
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                }
                Spacer(minLength: 4)
                HStack(alignment: .bottom, spacing: 4) {
                    ForEach(recent) { row in
                        Capsule()
                            .fill(ink.opacity(row.id == last?.id ? 1 : 0.28))
                            .frame(width: 7, height: max(5, 30 * row.points / top))
                    }
                }
                .frame(height: 30, alignment: .bottom)
                .accessibilityHidden(true)
                Image(systemName: "chevron.right").font(.footnote.weight(.heavy)).opacity(0.5)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(ink.opacity(0.09), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
        .buttonStyle(FantasyPressStyle())
        .accessibilityHint("Otevře body kola")
    }

    // MARK: Sestava

    /// Nadpis s uzávěrkou, vedle něj kolik zbývá z rozpočtu, a pruh, kdo kolik zabírá.
    private func lineupHeader(_ t: FantasyTeam) -> some View {
        // Jen „Kolo N“ – doplňky názvu za tečkou patří do detailu kola
        let gameweek = t.gameweek?.name.components(separatedBy: " · ").first ?? "Kolo"
        let open = store.lineup.filter { $0.playerId == nil }.count
        return VStack(spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Sestava").font(FantasyStyle.display(26)).kerning(-0.8)
                    HStack(spacing: 5) {
                        Image(systemName: t.editable ? "timer" : "lock.fill")
                        if t.editable {
                            Text("\(gameweek) za")
                            FantasyCountdown(deadline: t.gameweek?.deadlineAt).foregroundStyle(.white)
                        } else {
                            Text("\(gameweek) · uzamčeno")
                        }
                    }
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.secondary)
                }
                .accessibilityElement(children: .combine)
                Spacer(minLength: 0)
                if let cash = store.budgetCash {
                    let over = cash.amount < 0
                    VStack(alignment: .trailing, spacing: 3) {
                        Text(over ? cash.unsigned : cash.display)
                            .font(FantasyStyle.display(26)).kerning(-0.8)
                            .foregroundStyle(over ? .red : .white)
                            .contentTransition(.numericText())
                        Text(over ? "chybí v rozpočtu" : open == 0 ? "zbývá" : "zbývá na \(open) \(open == 1 ? "hráče" : "hráčů")")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(.secondary)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            FantasyBudgetBar()
        }
        .padding(.horizontal, 20)
    }

    /// Sestava jako karty hráčů s fotkou a cenou: nahoře Superstar a Elite, pod nimi Challenger, Contender a Underdog.
    /// Klepnutí otevře okno výběru hráče, v uzamčeném kole jen detail nasazeného hráče.
    private func slots(_ t: FantasyTeam) -> some View {
        let all = store.lineup
        return VStack(spacing: 8) {
            HStack(spacing: 8) { ForEach(all.prefix(2)) { slotCard($0, t, large: true) } }
            HStack(spacing: 8) { ForEach(all.dropFirst(2)) { slotCard($0, t, large: false) } }
        }
        .padding(.horizontal, 16)
    }

    private func slotCard(_ s: FantasyStore.SlotView, _ t: FantasyTeam, large: Bool) -> some View {
        Button {
            appStore.tapHaptic(.light)
            if t.editable { picking = FantasyCategory(rawValue: s.slot) } else { selected = s }
        } label: {
            FantasySlotCard(slot: s, large: large,
                            captain: s.playerId != nil && s.playerId == store.effectiveCaptain,
                            vice: s.playerId != nil && s.playerId == store.effectiveVice,
                            warning: Self.needsAttention(s), editable: t.editable)
        }
        .buttonStyle(FantasyPressStyle())
        .disabled(!t.editable && s.playerId == nil)
        .accessibilityHint(t.editable ? "Otevře výběr hráče" : "Otevře detail hráče")
    }

    static func needsAttention(_ s: FantasyStore.SlotView) -> Bool {
        guard let o = s.owned else { return false }
        return o.mandatoryTransfer != nil || o.rotation?.blocked == true || (o.entryStatus != nil && o.entryStatus != "CONFIRMED")
    }

    /// Proč hráč potřebuje pozornost (stav vrací server).
    static func note(_ s: FantasyStore.SlotView) -> String? {
        guard let o = s.owned else { return nil }
        if let m = o.mandatoryTransfer { return "\(FantasyText.entry(m)) – výměna je zdarma." }
        if let r = o.rotation, r.blocked { return "Rotace vyčerpaná, v kole nebude bodovat." }
        if let e = o.entryStatus, e != "CONFIRMED" { return FantasyText.entry(e) + "." }
        return nil
    }

    // MARK: Menu

    /// Co brání uložení nebo připravenosti sestavy (počet svítí na tlačítku menu).
    private var issues: [String] {
        if store.hasDraft { return store.preview?.errors.map(\.message) ?? [] }
        return store.team?.editable == true ? store.readiness : []
    }

    private var closed: some View {
        VStack(spacing: 8) {
            Image(systemName: "calendar.badge.clock").font(.title).foregroundStyle(store.clubColor)
            Text("Žádné otevřené kolo").font(.headline)
            Text("Sestavu půjde upravit, jakmile se otevře další herní kolo (po ověření termínu a startovní listiny).")
                .font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center)
            Button("Body posledního kola") { tab = .gameweek }
                .buttonStyle(.glass)
                .padding(.top, 4)
        }
        .padding(24)
        .frame(maxWidth: .infinity)
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
        .padding(.horizontal, 16)
    }

    private var menu: some View {
        Menu {
            if !issues.isEmpty {
                Section(store.hasDraft ? "Změny nejde uložit" : "Tým potřebuje pozornost") {
                    ForEach(issues, id: \.self) { issue in
                        Button(issue, systemImage: "exclamationmark.triangle") { fix(issue) }
                    }
                }
            }
            if let t = store.team {
                Section {
                    Button { tab = .market } label: {
                        Label("Přestupy", systemImage: "arrow.left.arrow.right")
                        Text(transfersText(t.transfers))
                    }
                    Button { showChips = true } label: {
                        Label("Taktická karta", systemImage: t.chip.map { FantasyText.chipSymbol($0.code) } ?? "rectangle.stack")
                        Text(t.chip.map { active in store.chips.first { $0.code == active.code }?.name ?? active.code } ?? "Žádná")
                    }
                    .disabled(!t.editable)
                }
            }
            Section {
                if store.team?.editable == true {
                    Button("Navrhnout sestavu", systemImage: "wand.and.stars") { suggest() }
                }
                if store.team?.players.isEmpty == false && !store.hasDraft {
                    Button("Sdílet sestavu", systemImage: "square.and.arrow.up") { share = FantasyShareRef(kind: .lineup) }
                }
                Button("Body kola", systemImage: "chart.bar.xaxis") { tab = .gameweek }
            }
            if store.hasDraft {
                Button("Zahodit změny", systemImage: "arrow.uturn.backward", role: .destructive) { store.discardDraft() }
            }
        } label: {
            Label("Akce", systemImage: "ellipsis")
        }
        .accessibilityValue(issues.isEmpty ? "" : "Tým potřebuje pozornost")
    }

    /// Otevře místo, kterého se upozornění týká: jmenovaný hráč, jinak první volné místo, jinak první hráč (chybí kapitán).
    private func fix(_ issue: String) {
        let lineup = store.lineup
        if let s = lineup.first(where: { s in s.name.map { issue.contains($0) } ?? false }) ?? lineup.first(where: { $0.playerId == nil }) {
            picking = FantasyCategory(rawValue: s.slot)
        } else {
            selected = lineup.first
        }
    }

    private func transfersText(_ t: FantasyTeam.Transfers) -> String {
        if t.initialPhase { return "Zatím bez omezení" }
        let free = "Zdarma \(t.freeLeft) z \(t.freeTotal)"
        return t.penaltyTotal > 0 ? "\(free), penalizace −\(FantasyText.points(t.penaltyTotal)) b." : free
    }

    // MARK: Akce

    private func suggest() {
        Task {
            do { suggestion = try await store.backend?.autopick() } catch { store.error = error.localizedDescription }
        }
    }

    private func loadHistory() async {
        if let rows = try? await store.backend?.history() { history = rows }
    }
}

// MARK: - Karta hráče v sestavě

/// Jedno místo sestavy jako karta: profilovka přes celou plochu, kategorie, jméno, cena s vývojem a stav hráče.
/// Kdo nemá fotku, má dres s iniciálami; volné místo má obrys dresu s plusem.
struct FantasySlotCard: View {
    var slot: FantasyStore.SlotView
    /// Široká karta má fotku vlevo, úzká nahoře.
    var large: Bool
    var captain: Bool
    var vice: Bool
    var warning: Bool
    var editable: Bool

    private var color: Color { FantasyStyle.categoryColor(slot.slot) }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 24, style: .continuous)
        Group {
            if large {
                HStack(spacing: 0) {
                    photo.frame(width: 78)
                    texts
                        .padding(.horizontal, 10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .frame(height: 100)
            } else {
                VStack(spacing: 0) {
                    photo.frame(height: 88)
                    texts
                        .padding(.horizontal, 10)
                        .padding(.top, 7)
                        .padding(.bottom, 9)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
        .background(Color(white: 0.085))
        .clipShape(shape)
        .overlay { shape.strokeBorder(Color.white.opacity(0.1), lineWidth: 1) }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibility)
    }

    private var photo: some View {
        FantasyPhotoFill(photo: slot.photo) {
            FantasyJersey(name: slot.name, shirt: color, ink: slot.name == nil ? color : .black, width: 56)
        }
        .background(LinearGradient(colors: [color.opacity(0.42), color.opacity(0.14)], startPoint: .top, endPoint: .bottom))
        .overlay(alignment: .topLeading) { badges.padding(7) }
    }

    private var texts: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(FantasyCategory(rawValue: slot.slot)?.name ?? slot.slot)
                .font(.caption2.weight(.bold))
                .foregroundStyle(color)
            Text(slot.name.map({ FantasyJersey.surname($0) }) ?? "Volné místo")
                .font(.system(size: large ? 16 : 14, weight: .heavy).width(.expanded))
                .kerning(-0.3)
                .foregroundStyle(slot.name == nil ? Color.secondary : .white)
            HStack(spacing: 4) {
                Text(slot.price?.display ?? (editable ? "Vybrat" : "—"))
                    .monospacedDigit()
                    .contentTransition(.numericText())
                if let change, change != 0 {
                    Image(systemName: change > 0 ? "arrow.up.right" : "arrow.down.right")
                        .font(.caption2.weight(.heavy))
                        .foregroundStyle(change > 0 ? Theme.positive : .red)
                }
            }
            .font(.subheadline.weight(.bold))
            .foregroundStyle(slot.name == nil ? color : .white)
            Text(status.text)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(status.warning ? AnyShapeStyle(.orange) : AnyShapeStyle(.secondary))
        }
        .lineLimit(1)
        .minimumScaleFactor(0.65)
    }

    /// Změna tržní ceny od nákupu.
    private var change: Int? { slot.owned.map { $0.marketPrice.amount - $0.purchasePrice.amount } }

    /// Poslední řádek karty: problém hráče, jinak že ještě není uložený, jinak kolikrát z povolených kol už nastoupil.
    private var status: (text: String, warning: Bool) {
        guard slot.name != nil else { return (" ", false) }
        if let o = slot.owned, warning {
            if o.rotation?.blocked == true { return ("Odpočívá", true) }
            return (FantasyText.entryShort(o.mandatoryTransfer ?? o.entryStatus ?? ""), true)
        }
        if slot.incoming { return ("Neuložený", false) }
        return (slot.owned?.rotation.map { "Nasazen \($0.used)/\($0.max)" } ?? " ", false)
    }

    @ViewBuilder private var badges: some View {
        HStack(spacing: 4) {
            if captain {
                FantasyArmband(letter: "C")
            } else if vice {
                FantasyArmband(letter: "V", filled: false).background(.black.opacity(0.7), in: Circle())
            }
            if warning {
                Image(systemName: "exclamationmark")
                    .font(.system(size: 10, weight: .black))
                    .foregroundStyle(.black)
                    .frame(width: 20, height: 20)
                    .background(Color.orange, in: Circle())
            }
        }
    }

    private var accessibility: String {
        let cat = FantasyCategory(rawValue: slot.slot)?.name ?? slot.slot
        guard let name = slot.name else { return "\(cat): volné místo" }
        var parts = [cat, name]
        if let p = slot.price?.display { parts.append(p) }
        if let change, change != 0 { parts.append(change > 0 ? "cena roste" : "cena klesá") }
        if captain { parts.append("kapitán") }
        if vice { parts.append("vicekapitán") }
        if status.text != " " { parts.append(status.text) }
        return parts.joined(separator: ", ")
    }
}
