import SwiftUI

// MARK: - Tým

/// Domovská obrazovka Fantasy. Nahoře banner v barvě klubu přes celý horní okraj: body sezóny, pořadí
/// a poslední kolo. Pod ním sestava: pět karet hráčů s dresy (2 + 3); klepnutí na kartu otevře okno výběru
/// hráče dané kategorie (tam je i kapitán, vicekapitán a role). V uzamčeném kole otevře detail hráče.
/// Ceny, hotovost po změně i chyby počítá server (náhled). Změny se ukládají samy, lišta nad tab barem se objeví,
/// jen když by uložení stálo body nebo neprošlo.
struct FantasyTeamTab: View {
    @Binding var tab: FantasyTab
    @EnvironmentObject private var store: FantasyStore
    @EnvironmentObject private var appStore: AppStore
    @State private var selected: FantasyStore.SlotView?
    @State private var picking: FantasySlotRef?
    @State private var pendingPick: FantasySlotRef?
    @State private var showAnalysis = false
    @State private var showRules = false
    @State private var showChips = false
    @State private var suggestion: FantasyAutopick?
    @State private var share: FantasyShareRef?
    @State private var history: [FantasyHistoryRow] = []
    @State private var scrolled = false
    @State private var showBoard = false
    /// Táhne se dolů nebo se obnovuje: odpočet v liště uvolní místo kapce z ostrůvku.
    @State private var refreshing = false
    @ObservedObject private var island = IslandToast.shared
    @State private var bannerHeight: CGFloat = 240
    /// Podoba podle velikosti okna: na iPadu velká sestava, v širokém okně vedle ní karty.
    @State private var page = PageShape.last

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                banner
                MainAside(wide: page == .wide, gap: 0) { lineup }
            }
            .padding(.bottom, 30)
        }
        .scrollIndicators(.hidden)
        .tracksPage($page)
        .onScrollGeometryChange(for: Bool.self) { $0.contentOffset.y + $0.contentInsets.top > bannerHeight - 8 } action: { _, now in
            withAnimation(.easeInOut(duration: 0.2)) { scrolled = now }
        }
        // Nad světlým bannerem tmavý stavový řádek a tlačítka, po odscrollování zpět do tmavého režimu
        .toolbarColorScheme(!scrolled && FantasyStyle.ink(on: store.clubColor) == .black ? .light : .dark, for: .navigationBar)
        .islandRefresh(active: $refreshing, fill: false) { await store.load(); await loadHistory() }
        .task(id: store.revision) { await loadHistory() }
        .task(id: changes) { await reload(at: changes) }
        // Na iPadu jsou záložky v liště i nad otevřeným žebříčkem, ten má tmavé pozadí
        .onChange(of: scrolled || (showBoard && WideLayout.usesColumns) ? nil : FantasyStyle.ink(on: store.clubColor), initial: true) { _, ink in store.setBannerInk(ink, for: .team) }
        .onChange(of: lightChrome, initial: true) { _, now in store.setLightChrome(now, for: .team) }
        .onDisappear { store.setLightChrome(false, for: .team) }
        .toolbar {
            // Na iPadu je uprostřed lišty místo pro záložky, odpočet stojí v pruhu
            if page == .phone {
                ToolbarItem(placement: .principal) {
                    FantasyRoundCountdown(gameweeks: store.gameweeks, ink: scrolled ? .white : FantasyStyle.ink(on: store.clubColor)) { tab = .gameweek }
                        .opacity(refreshing || island.visible ? 0 : 1)
                        .scaleEffect(refreshing || island.visible ? 0.8 : 1)
                        // Zmizí hned, vrátí se až po vtažení kapky zpět do ostrůvku
                        .animation(refreshing ? .easeOut(duration: 0.12) : .snappy(duration: 0.3).delay(0.4), value: refreshing)
                        .animation(island.visible ? .easeOut(duration: 0.12) : .snappy(duration: 0.3), value: island.visible)
                        .allowsHitTesting(!refreshing)
                        .accessibilityHidden(refreshing)
                }
                .sharedBackgroundVisibility(.hidden)
            }
            ToolbarItem(placement: .topBarTrailing) { menu.tint(store.barTint(.team)).badge(issues.count) }
        }
        .animation(.snappy, value: store.needsDecision)
        .navigationDestination(isPresented: $showBoard) { FantasyLeaderboardScreen().tint(Theme.brand) }
        .steadySheet(item: $selected, onDismiss: {
            if let p = pendingPick { pendingPick = nil; picking = p }
        }) { slot in
            FantasyPlayerSheet(slot: slot, openMarket: { pendingPick = FantasySlotRef(id: slot.slot) })
                .presentationDetents([.large])
        }
        .steadySheet(item: $picking) { ref in
            FantasyPickSheet(slot: ref.id)
                .presentationDetents([.large])
        }
        .steadySheet(isPresented: $showAnalysis) {
            FantasyAnalysisSheet()
                .presentationDetents([.large])
        }
        .steadySheet(isPresented: $showRules) {
            FantasyScoringSheet(gameweekID: store.team?.gameweek?.id)
                .presentationDetents([.large])
        }
        .steadySheet(isPresented: $showChips) {
            FantasyChipsSheet()
                .presentationDetents([.large])
        }
        .steadySheet(item: $share) { ref in
            FantasyShareSheet(ref: ref)
                .presentationDetents([.large])
        }
        .steadySheet(item: $suggestion) { s in
            FantasyAutopickSheet(suggestion: s)
                .presentationDetents([.medium, .large])
        }
    }

    /// Nahoře je vidět světlý banner a nic ho nepřekrývá: stavový řádek má být tmavý.
    private var lightChrome: Bool {
        !scrolled && FantasyStyle.ink(on: store.clubColor) == .black
            && selected == nil && picking == nil && !showAnalysis && !showRules && !showChips && share == nil && suggestion == nil && !showBoard
    }

    /// Sestava s rozpočtem. Pořadí platí pro karty pod sebou, `aside()` jdou v širokém okně do pravého sloupce.
    @ViewBuilder private var lineup: some View {
        if let t = store.team {
            if t.isTactical {
                tacticalHeader(t).fantasyPanel("ROZPOČET", on: page != .phone).aside()
                FantasyTacticalBoard(editable: t.editable, scale: page == .wide ? 1.5 : page == .tall ? 1.3 : 1) { s in
                    // Hráč otevře svůj detail (výměna je v něm), volné místo rovnou výběr
                    if s.playerId != nil { selected = s } else if t.editable { picking = FantasySlotRef(id: s.slot) }
                }
                insights(t)
            } else {
                lineupHeader(t)
                slots(t)
            }
        } else {
            closed
        }
        if page != .phone {
            FantasyRoundCard(history: history) { tab = .gameweek }.aside()
            if store.team != nil { FantasyChipsCard { showChips = true }.aside() }
        }
    }

    // MARK: Banner

    /// Plocha v barvě klubu od horního okraje displeje: klub, body sezóny a pořadí velkým písmem,
    /// dole poslední kolo (klepnutím na body kola). Na iPadu jde přes celé okno, obsah drží hrany karet
    /// a poslední kolo má vlastní kartu.
    private var banner: some View {
        let club = store.club
        let season = club?.season
        let color = store.clubColor
        let ink = FantasyStyle.ink(on: color)
        let shape = UnevenRoundedRectangle(bottomLeadingRadius: 38, bottomTrailingRadius: 38, style: .continuous)
        let roomy = page != .phone
        let rows = roomy ? AnyLayout(HStackLayout(alignment: .center, spacing: 24)) : AnyLayout(VStackLayout(alignment: .leading, spacing: 14))
        return rows {
            HStack(spacing: roomy ? 16 : 12) {
                FantasyEmblemBadge(code: club?.emblem.code ?? "", primary: ink, secondary: color, size: roomy ? 64 : 46, logo: club?.logo)
                Text(club?.name ?? "Můj tým")
                    .font(FantasyStyle.display(roomy ? 28 : 21))
                    .kerning(-0.6)
                    .lineLimit(roomy ? 2 : 1)
                    .minimumScaleFactor(0.6)
                Spacer(minLength: 0)
            }
            if roomy {
                FantasyRoundCountdown(gameweeks: store.gameweeks, ink: ink) { tab = .gameweek }
                    .environment(\.colorScheme, ink == .black ? .light : .dark)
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
                if roomy { Color.clear.frame(width: 20, height: 1) } else { Spacer(minLength: 8) }
                Button { showBoard = true } label: {
                    VStack(alignment: .trailing, spacing: -2) {
                        HStack(spacing: 4) {
                            bannerLabel("POŘADÍ")
                            Image(systemName: "chevron.right").font(.system(size: 9, weight: .heavy)).opacity(0.62)
                        }
                        Text(season?.globalRank.map { "\($0)." } ?? "—")
                            .font(FantasyStyle.display(40))
                            .kerning(-1.5)
                            .lineLimit(1)
                            .minimumScaleFactor(0.5)
                            .contentTransition(.numericText())
                    }
                    .contentShape(Rectangle())
                    .accessibilityElement(children: .combine)
                }
                .buttonStyle(FantasyPressStyle())
                .accessibilityHint("Otevře globální žebříček")
            }
            .fixedSize(horizontal: roomy, vertical: false)
            if !roomy { lastRound(ink: ink) }
        }
        .foregroundStyle(ink)
        .padding(.horizontal, 20)
        .padding(.top, 6)
        .padding(.bottom, roomy ? 20 : 14)
        .frame(maxWidth: page == .wide ? MainAside.widest : WideLayout.readable)
        .frame(maxWidth: WideLayout.usesColumns ? .infinity : WideLayout.readable)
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
        .frame(maxWidth: .infinity)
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

    /// Uzávěrky a začátky všech vyhlášených kol. Nezávisí na aktuálním čase, aby se čekání nerušilo samo.
    private var changes: [Date] {
        Set(store.gameweeks.flatMap { [FantasyText.date($0.deadlineAt), FantasyText.date($0.startsAt)] }.compactMap { $0 }).sorted()
    }

    /// Po každé uzávěrce a začátku kola načte data znovu, ať se sestava sama zamkne nebo otevře.
    private func reload(at dates: [Date]) async {
        for date in dates where date > .now {
            // Malá rezerva, ať už server kolo opravdu přepnul
            try? await Task.sleep(for: .seconds(max(date.timeIntervalSinceNow, 0) + 2))
            guard !Task.isCancelled else { return }
            // Samostatná úloha: nová data mohou tohle čekání ukončit, načtení musí doběhnout
            Task { await store.load() }
        }
    }

    // MARK: Sestava

    /// Nadpis s uzávěrkou, vedle něj kolik zbývá z rozpočtu, a pruh, kdo kolik zabírá.
    private func lineupHeader(_ t: FantasyTeam) -> some View {
        let open = store.lineup.filter { $0.playerId == nil }.count
        return VStack(spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Sestava").font(FantasyStyle.display(26)).kerning(-0.8)
                    HStack(spacing: 5) {
                        Image(systemName: t.editable ? "timer" : "lock.fill")
                        Text(t.editable ? "Změny do \(FantasyText.deadline(t.gameweek?.deadlineAt))" : "Uzamčeno")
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

    /// Tactical Five: jen živý rozpočet. Uzávěrku drží odpočet v liště, bodování pozic a upozornění menu.
    private func tacticalHeader(_ t: FantasyTeam) -> some View {
        let open = store.lineup.filter { $0.playerId == nil }.count
        return VStack(spacing: 10) {
            if let cash = store.budgetCash {
                let over = cash.amount < 0
                HStack(alignment: .firstTextBaseline) {
                    Text(over ? cash.unsigned : cash.display)
                        .font(FantasyStyle.display(26)).kerning(-0.8).monospacedDigit()
                        .foregroundStyle(over ? .red : .white)
                        .contentTransition(.numericText(value: Double(cash.amount)))
                    Spacer(minLength: 8)
                    Text(over ? "chybí v rozpočtu" : open == 0 ? "zbývá" : "zbývá na \(open) \(open == 1 ? "hráče" : "hráčů")")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .contentTransition(.numericText())
                }
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .animation(.snappy, value: cash.amount)
                .accessibilityElement(children: .combine)
            }
            FantasyBudgetBar(height: 12)
            if t.editable, t.positionsStatus == "PROPOSED", !store.hasDraft { proposal }
        }
        .padding(.horizontal, page == .phone ? 20 : 0)
    }

    /// Sestava převedená z kategorií: pozice navrhl server a čekají na potvrzení.
    private var proposal: some View {
        HStack(spacing: 10) {
            Text("Pozice jsme navrhli za tebe. Uprav je, nebo potvrď.").font(.footnote.weight(.semibold)).lineLimit(2)
            Spacer(minLength: 0)
            Button("Potvrdit") { store.confirmProposedPositions() }
                .font(.footnote.weight(.bold)).foregroundStyle(.black)
                .padding(.horizontal, 14).frame(minHeight: 34).background(store.clubColor, in: Capsule())
                .buttonStyle(FantasyPressStyle())
        }
        .padding(.leading, 14).padding(.trailing, 8).padding(.vertical, 8)
        .background(FantasyStyle.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    /// Pod sestavou: rozbor a návrhy; výměna pozic přetažením se jinak nedá uhodnout.
    @ViewBuilder private func insights(_ t: FantasyTeam) -> some View {
        if t.editable, t.players.count >= 2 {
            VStack(spacing: 10) {
                Button { showAnalysis = true } label: {
                    Label("Rozbor sestavy", systemImage: "chart.bar.xaxis")
                        .font(.headline).foregroundStyle(.white)
                        .frame(maxWidth: page == .phone ? .infinity : 420, minHeight: 50)
                        .background(FantasyStyle.raised, in: Capsule())
                }
                .buttonStyle(FantasyPressStyle())
                Text("Podrž kartu a přetáhni ji na jinou, pozice se vymění. Nestojí to přestup.").font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 16)
        }
    }

    /// Sestava jako rozestavení na terči: v první řadě Superstar a Elite, v druhé Challenger, Contender a Underdog.
    /// Klepnutí otevře okno výběru hráče, v uzamčeném kole jen detail nasazeného hráče.
    private func slots(_ t: FantasyTeam) -> some View {
        let all = store.lineup
        return VStack(spacing: 8) {
            HStack(alignment: .top, spacing: 0) { ForEach(all.prefix(2)) { slotCard($0, t) } }
                .padding(.horizontal, 34)
            HStack(alignment: .top, spacing: 0) {
                ForEach(Array(all.dropFirst(2).enumerated()), id: \.element.id) { i, s in
                    // Prostřední stojí níž, řada tak kopíruje oblouk terče
                    slotCard(s, t).padding(.top, i == 1 ? 10 : 0)
                }
            }
        }
        .padding(.horizontal, 6)
        .padding(.top, 12)
        .padding(.bottom, 10)
        .background { FantasyBoardFloor(color: store.clubColor) }
        .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
        .padding(.horizontal, 12)
    }

    private func slotCard(_ s: FantasyStore.SlotView, _ t: FantasyTeam) -> some View {
        Button {
            appStore.tapHaptic(.light)
            if t.editable { picking = FantasySlotRef(id: s.slot) } else { selected = s }
        } label: {
            FantasyLineupSpot(slot: s,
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
                        if let transfers = t.transfers { Text(transfersText(transfers)) }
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
                if store.isTactical { Button("Jak pozice bodují", systemImage: "info.circle") { showRules = true } }
            }
            if store.needsDecision {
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
            picking = FantasySlotRef(id: s.slot)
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

/// Místo sestavy, pro které se otevírá výběr.
struct FantasySlotRef: Identifiable, Hashable {
    var id: String
}

// MARK: - Hráč v rozestavení

/// Rozostřená půlka terče jako plocha, na které sestava stojí: střed nahoře, výseče a oba kroužky v barvě klubu.
struct FantasyBoardFloor: View {
    var color: Color

    var body: some View {
        Canvas { context, size in
            let center = CGPoint(x: size.width / 2, y: -size.height * 0.04)
            let radius = size.height * 0.98
            func sector(_ i: Int, _ inner: CGFloat, _ outer: CGFloat) -> Path {
                let from = Angle.degrees(Double(i) * 18 - 9), to = Angle.degrees(Double(i) * 18 + 9)
                var p = Path()
                p.addArc(center: center, radius: radius * outer, startAngle: from, endAngle: to, clockwise: false)
                p.addArc(center: center, radius: radius * inner, startAngle: to, endAngle: from, clockwise: true)
                p.closeSubpath()
                return p
            }
            for i in 0...10 {
                let even = i.isMultiple(of: 2)
                context.fill(sector(i, 0.1, 1), with: .color(.white.opacity(even ? 0.075 : 0.02)))
                for ring in [(0.53, 0.58), (0.95, 1.0)] {
                    context.fill(sector(i, ring.0, ring.1), with: .color(even ? color.opacity(0.24) : .white.opacity(0.1)))
                }
            }
            let bull = CGRect(x: center.x - radius * 0.1, y: center.y - radius * 0.1, width: radius * 0.2, height: radius * 0.2)
            context.fill(Path(ellipseIn: bull), with: .color(color.opacity(0.24)))
        }
        // Rozostřené jako pozadí na fotce, ostří zůstává na hráčích
        .blur(radius: 5)
        .background(Color(white: 0.06))
        .accessibilityHidden(true)
    }
}

/// Jeden hráč v rozestavení: profilovka, přes její spodek štítek kategorie, pod ní jméno, cena s vývojem a případný problém.
/// Kdo nemá fotku, má dres s iniciálami; volné místo má obrys dresu s plusem.
struct FantasyLineupSpot: View {
    var slot: FantasyStore.SlotView
    var captain: Bool
    var vice: Bool
    var warning: Bool
    var editable: Bool

    private var color: Color { FantasyStyle.categoryColor(slot.slot) }

    var body: some View {
        VStack(spacing: 4) {
            FantasyFace(name: slot.name, photo: slot.photo, color: color, size: 72)
                .background { if slot.photo != nil { Circle().fill(.black) } }
                .compositingGroup()
                .shadow(color: .black.opacity(0.6), radius: 8, y: 5)
                .overlay(alignment: .topTrailing) { badges.offset(x: 6, y: -2) }
                .padding(.bottom, 9)
                .overlay(alignment: .bottom) {
                    FantasyCategoryTag(code: slot.slot)
                        .padding(2)
                        .background(Color(white: 0.06), in: Capsule())
                }
            VStack(spacing: 0) {
                Text(slot.name.map({ FantasyJersey.surname($0) }) ?? (editable ? "Vybrat hráče" : "Neobsazeno"))
                    .font(.system(size: 15, weight: .heavy))
                    .foregroundStyle(slot.name == nil ? color : .white)
                HStack(spacing: 3) {
                    Text(slot.price?.display ?? " ").monospacedDigit().contentTransition(.numericText())
                    if let change, change != 0 {
                        Image(systemName: change > 0 ? "arrow.up.right" : "arrow.down.right")
                            .font(.caption2.weight(.heavy))
                            .foregroundStyle(change > 0 ? Theme.positive : .red)
                    }
                }
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(.white)
                if let problem {
                    Text(problem).font(.caption2.weight(.bold)).foregroundStyle(.orange)
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .shadow(color: .black.opacity(0.9), radius: 3)
        }
        .padding(.horizontal, 4)
        .frame(maxWidth: .infinity)
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibility)
    }

    /// Změna tržní ceny od nákupu.
    private var change: Int? { slot.owned.map { $0.marketPrice.amount - $0.purchasePrice.amount } }

    /// Proč hráč v kole nebude bodovat.
    private var problem: String? {
        guard warning, let o = slot.owned else { return nil }
        return o.rotation?.blocked == true ? "Odpočívá" : FantasyText.entryShort(o.mandatoryTransfer ?? o.entryStatus)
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
        if slot.incoming { parts.append("neuložený") }
        if let problem { parts.append(problem) }
        return parts.joined(separator: ", ")
    }
}
