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
    @State private var loadingSuggestion = false
    @State private var share: FantasyShareRef?
    @State private var history: [FantasyHistoryRow] = []
    @State private var scrolled = false
    @State private var bannerHeight: CGFloat = 240

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                banner
                if let t = store.team {
                    lineupHeader(t)
                    slots(t)
                    problems
                    facts(t)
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
            ToolbarItem(placement: .topBarTrailing) { menu }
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
        return VStack(alignment: .leading, spacing: 20) {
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
                        .font(FantasyStyle.display(68))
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
        .padding(.bottom, 16)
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

    private func lineupHeader(_ t: FantasyTeam) -> some View {
        // Jen „Kolo N“ – doplňky názvu za tečkou patří do detailu kola
        let gameweek = t.gameweek?.name.components(separatedBy: " · ").first ?? "Kolo"
        return HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text("Sestava").font(FantasyStyle.display(26)).kerning(-0.8)
                HStack(spacing: 5) {
                    Image(systemName: t.editable ? "timer" : "lock.fill")
                    if t.editable {
                        Text("\(gameweek) · uzávěrka za")
                        FantasyCountdown(deadline: t.gameweek?.deadlineAt).foregroundStyle(.white)
                    } else {
                        Text("\(gameweek) · uzamčeno")
                    }
                }
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.secondary)
                .lineLimit(1)
            }
            Spacer(minLength: 0)
            if t.editable {
                Button { suggest() } label: {
                    HStack(spacing: 6) {
                        if loadingSuggestion { ProgressView().controlSize(.small) } else { Image(systemName: "wand.and.stars") }
                        Text("Navrhnout")
                    }
                    .font(.subheadline.weight(.bold))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 9)
                    .glassEffect(.regular.interactive(), in: Capsule())
                }
                .buttonStyle(.plain)
                .disabled(loadingSuggestion)
                .accessibilityLabel("Navrhnout sestavu")
            }
        }
        .padding(.horizontal, 20)
    }

    /// Sestava jako karty hráčů s dresy: nahoře Superstar a Elite, pod nimi Challenger, Contender a Underdog.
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

    // MARK: Stav a tahy kola

    /// Co brání uložení nebo připravenosti; bez problémů se neukazuje nic.
    @ViewBuilder private var problems: some View {
        let list: [String] = {
            if store.hasDraft { return store.preview?.errors.map(\.message) ?? [] }
            return store.readiness
        }()
        if !list.isEmpty {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: "exclamationmark.triangle.fill").font(.title3).foregroundStyle(.orange)
                VStack(alignment: .leading, spacing: 3) {
                    Text(store.hasDraft ? "Změny nejde uložit" : "Tým potřebuje pozornost").font(.subheadline.weight(.bold))
                    ForEach(list, id: \.self) { Text($0).font(.footnote).foregroundStyle(.secondary) }
                }
                Spacer(minLength: 0)
            }
            .padding(16)
            .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .padding(.horizontal, 16)
        }
    }

    /// Hotovost, přestupy a taktická karta kola jako tři dlaždice.
    private func facts(_ t: FantasyTeam) -> some View {
        let cash = store.preview?.preview.cashAfter ?? t.finance.cash
        let chip = t.chip.map { active in store.chips.first { $0.code == active.code }?.name ?? active.code }
        return HStack(spacing: 10) {
            tile("sterlingsign", cash.display, "Hotovost", tint: cash.amount < 0 ? .red : .white)
            tile("arrow.left.arrow.right", t.transfers.initialPhase ? "Volně" : "\(t.transfers.freeLeft)/\(t.transfers.freeTotal)",
                 t.transfers.penaltyTotal > 0 ? "−\(FantasyText.points(t.transfers.penaltyTotal)) b. penalizace" : "Přestupy zdarma",
                 tint: t.transfers.penaltyTotal > 0 ? .orange : .white)
            Button { showChips = true } label: {
                tile(t.chip.map { FantasyText.chipSymbol($0.code) } ?? "rectangle.stack", chip ?? "Žádná", "Taktická karta",
                     tint: chip == nil ? .white : Theme.brand, interactive: true)
            }
            .buttonStyle(.plain)
            .disabled(!t.editable)
        }
        .padding(.horizontal, 16)
    }

    private func tile(_ symbol: String, _ value: String, _ label: String, tint: Color = .white, interactive: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: symbol).font(.subheadline.weight(.bold)).foregroundStyle(store.clubColor)
            VStack(alignment: .leading, spacing: 2) {
                Text(value)
                    .font(.system(size: 16, weight: .heavy).width(.expanded))
                    .monospacedDigit()
                    .foregroundStyle(tint)
                    .lineLimit(1)
                    .minimumScaleFactor(0.55)
                    .contentTransition(.numericText())
                Text(label).font(.caption).foregroundStyle(.secondary).lineLimit(1).minimumScaleFactor(0.7)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassEffect(interactive ? .regular.interactive() : .regular, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .accessibilityElement(children: .combine)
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
            if store.team?.editable == true {
                Button("Navrhnout sestavu", systemImage: "wand.and.stars") { suggest() }
                Button("Taktické karty", systemImage: "rectangle.stack") { showChips = true }
            }
            if store.team?.players.isEmpty == false && !store.hasDraft {
                Button("Sdílet sestavu", systemImage: "square.and.arrow.up") { share = FantasyShareRef(kind: .lineup) }
            }
            Button("Body kola", systemImage: "chart.bar.xaxis") { tab = .gameweek }
            if store.hasDraft {
                Divider()
                Button("Zahodit změny", systemImage: "arrow.uturn.backward", role: .destructive) { store.discardDraft() }
            }
        } label: {
            Label("Akce", systemImage: "ellipsis")
        }
    }

    // MARK: Akce

    private func suggest() {
        Task {
            loadingSuggestion = true
            defer { loadingSuggestion = false }
            do { suggestion = try await store.backend?.autopick() } catch { store.error = error.localizedDescription }
        }
    }

    private func loadHistory() async {
        if let rows = try? await store.backend?.history() { history = rows }
    }
}

// MARK: - Karta hráče v sestavě

/// Jedno místo sestavy jako karta: kategorie, dres v barvě kategorie s iniciálami, jméno a cena.
/// Volné místo má obrys dresu s plusem.
struct FantasySlotCard: View {
    var slot: FantasyStore.SlotView
    var large: Bool
    var captain: Bool
    var vice: Bool
    var warning: Bool
    var editable: Bool

    var body: some View {
        let color = FantasyStyle.categoryColor(slot.slot)
        let cat = FantasyCategory(rawValue: slot.slot)
        let shape = RoundedRectangle(cornerRadius: 26, style: .continuous)
        VStack(spacing: large ? 10 : 8) {
            HStack(spacing: 4) {
                Text((cat?.name ?? slot.slot).uppercased())
                    .font(.system(size: 9, weight: .heavy)).kerning(0.9)
                    .foregroundStyle(color)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                if large, let cat {
                    Text(cat.multiplier).font(.system(size: 9, weight: .heavy)).foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
                badges
            }
            .frame(height: 20)
            shirt(color)
            VStack(spacing: 1) {
                if large {
                    Text(slot.name.map(Self.firstName) ?? " ")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
                Text(slot.name.map(Self.surname) ?? "Volné místo")
                    .font(.system(size: large ? 17 : 13, weight: .heavy).width(.expanded))
                    .kerning(-0.3)
                    .foregroundStyle(slot.name == nil ? Color.secondary : .white)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            Text(slot.price?.display ?? (editable ? "Vybrat" : "—"))
                .font(.system(size: large ? 13 : 11, weight: .heavy).width(.expanded))
                .monospacedDigit()
                .foregroundStyle(slot.name == nil ? color : .white)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .contentTransition(.numericText())
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .frame(maxWidth: large ? nil : .infinity)
                .background(color.opacity(slot.name == nil ? 0.12 : 0.2), in: Capsule())
        }
        .padding(.horizontal, 10)
        .padding(.top, 10)
        .padding(.bottom, 12)
        .frame(maxWidth: .infinity)
        .background {
            ZStack {
                shape.fill(Color(white: 0.085))
                // Světlo v barvě kategorie shora, za dresem
                shape.fill(RadialGradient(colors: [color.opacity(0.24), .clear], center: UnitPoint(x: 0.5, y: 0.3),
                                          startRadius: 0, endRadius: large ? 130 : 95))
            }
        }
        .overlay {
            shape.strokeBorder(LinearGradient(colors: [.white.opacity(0.16), .white.opacity(0.04)], startPoint: .top, endPoint: .bottom), lineWidth: 1)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibility)
    }

    /// Šipkařský dres: plný v barvě kategorie s iniciálami, u volného místa jen obrys s plusem.
    @ViewBuilder private func shirt(_ color: Color) -> some View {
        let w: CGFloat = large ? 84 : 62
        if slot.name == nil {
            FantasyShirt()
                .stroke(color.opacity(0.85), style: StrokeStyle(lineWidth: 1.5, lineJoin: .round, dash: [5, 4]))
                .background(FantasyShirt().fill(color.opacity(0.08)))
                .overlay(Image(systemName: "plus").font((large ? Font.title2 : .headline).weight(.heavy)).foregroundStyle(color).offset(y: 3))
                .frame(width: w, height: w * 0.9)
        } else {
            FantasyShirt()
                .fill(LinearGradient(colors: [color, color.opacity(0.72)], startPoint: .top, endPoint: .bottom))
                .overlay(FantasyShirtFlame().fill(.black.opacity(0.16)).clipShape(FantasyShirt()))
                .overlay(FantasyShirt().stroke(.white.opacity(0.35), lineWidth: 1))
                .overlay {
                    Text((slot.name ?? "").split(separator: " ").prefix(2).compactMap(\.first).map(String.init).joined())
                        .font(.system(size: w * 0.27, weight: .black).width(.expanded))
                        .foregroundStyle(.black.opacity(0.85))
                        .offset(y: w * 0.06)
                }
                .frame(width: w, height: w * 0.9)
                .shadow(color: color.opacity(0.45), radius: 10, y: 4)
        }
    }

    @ViewBuilder private var badges: some View {
        if warning {
            Image(systemName: "exclamationmark")
                .font(.system(size: 10, weight: .black))
                .foregroundStyle(.black)
                .frame(width: 20, height: 20)
                .background(Color.orange, in: Circle())
        } else if slot.incoming, !large {
            // Na malé kartě jen tečka, ať se vejde celý název kategorie
            Circle().fill(.white).frame(width: 9, height: 9).accessibilityHidden(true)
        } else if slot.incoming {
            Text("NOVÝ").font(.system(size: 9, weight: .black)).foregroundStyle(.black)
                .padding(.horizontal, 6).padding(.vertical, 3)
                .background(.white, in: Capsule())
                .fixedSize()
        }
        if captain {
            FantasyArmband(letter: "C")
        } else if vice {
            FantasyArmband(letter: "V", filled: false)
        }
    }

    /// „Michael van Gerwen“ → „van Gerwen“; jednoslovné jméno beze změny.
    nonisolated static func surname(_ name: String) -> String {
        let parts = name.split(separator: " ")
        return parts.count > 1 ? parts.dropFirst().joined(separator: " ") : name
    }

    nonisolated static func firstName(_ name: String) -> String {
        let parts = name.split(separator: " ")
        return parts.count > 1 ? String(parts[0]) : " "
    }

    private var accessibility: String {
        let cat = FantasyCategory(rawValue: slot.slot)?.name ?? slot.slot
        guard let name = slot.name else { return "\(cat): volné místo" }
        var parts = [cat, name]
        if let p = slot.price?.display { parts.append(p) }
        if captain { parts.append("kapitán") }
        if vice { parts.append("vicekapitán") }
        if warning { parts.append("vyžaduje pozornost") }
        if slot.incoming { parts.append("nový, neuložený") }
        return parts.joined(separator: ", ")
    }
}

/// Boční vzor dresu.
struct FantasyShirtFlame: Shape {
    func path(in rect: CGRect) -> Path {
        let sx = rect.width / 100, sy = rect.height / 90
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: rect.minX + x * sx, y: rect.minY + y * sy) }
        var path = Path()
        for mirror in [false, true] {
            let x: (CGFloat) -> CGFloat = { mirror ? 100 - $0 : $0 }
            path.move(to: p(x(0), 90))
            path.addLine(to: p(x(0), 40))
            path.addQuadCurve(to: p(x(30), 58), control: p(x(14), 52))
            path.addQuadCurve(to: p(x(22), 72), control: p(x(32), 66))
            path.addQuadCurve(to: p(x(36), 90), control: p(x(26), 84))
            path.closeSubpath()
        }
        return path
    }
}
