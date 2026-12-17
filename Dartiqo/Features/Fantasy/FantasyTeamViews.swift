import SwiftUI

// MARK: - Tým

/// Můj tým: body (poslední kolo, celkem, pořadí), sestava jako karty hráčů nad terčem, stav týmu a tahy kola.
/// Klepnutí na hráče otevře detail (kapitán, role, výměna), na volné místo rovnou výběr hráče.
/// Ceny, hotovost po změně i chyby ukazuje server (náhled), aplikace je nepočítá. Uložení je v liště nad tab barem.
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

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                header
                score
                if let t = store.team {
                    stage(t)
                    status
                    moves(t)
                } else {
                    emptyStage
                }
            }
            .padding(.bottom, 30)
            .frame(maxWidth: 700)
            .frame(maxWidth: .infinity)
        }
        .scrollIndicators(.hidden)
        .onScrollGeometryChange(for: Bool.self) { $0.contentOffset.y + $0.contentInsets.top > 70 } action: { _, now in
            withAnimation(.easeInOut(duration: 0.2)) { scrolled = now }
        }
        .navigationTitle(scrolled ? (store.club?.name ?? "Můj tým") : "")
        .islandRefresh(fill: false) { await store.load(); await loadHistory() }
        .task(id: store.revision) { await loadHistory() }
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

    // MARK: Hlavička

    /// Erb a název klubu, pod tím kolo, uzávěrka a přestupy jako malé štítky.
    private var header: some View {
        let club = store.club
        let t = store.team
        // Jen „Kolo N“ – doplňky názvu za tečkou patří do detailu kola
        let gameweek = (t?.gameweek?.name ?? store.nextGameweek?.name)?
            .components(separatedBy: " · ").first
        return HStack(alignment: .center, spacing: 16) {
            FantasyEmblemBadge(code: club?.emblem.code ?? "",
                               primary: FantasyStyle.color(hex: club?.emblem.primaryColor ?? ""),
                               secondary: FantasyStyle.color(hex: club?.emblem.secondaryColor ?? "#0B0B0F"),
                               size: 68, logo: club?.logo)
                .shadow(color: store.clubColor.opacity(0.5), radius: 18, y: 6)
            VStack(alignment: .leading, spacing: 4) {
                // Nadtitulek: kolo a jestli je sestava otevřená
                if let gameweek {
                    HStack(spacing: 6) {
                        Circle()
                            .fill(t?.editable == false ? Color.secondary : store.clubColor)
                            .frame(width: 7, height: 7)
                            .shadow(color: store.clubColor.opacity(t?.editable == false ? 0 : 0.9), radius: 4)
                        Text("\(gameweek.uppercased()) · \(t?.editable == false ? "UZAMČENO" : "OTEVŘENO")")
                    }
                    .font(.caption2.weight(.heavy))
                    .kerning(1.4)
                    .foregroundStyle(t?.editable == false ? Color.secondary : store.clubColor)
                }
                Text(club?.name ?? "Můj tým")
                    .font(FantasyStyle.display(30))
                    .kerning(-1)
                    .foregroundStyle(LinearGradient(colors: [.white, .white.opacity(0.72)], startPoint: .top, endPoint: .bottom))
                    .lineLimit(1)
                    .minimumScaleFactor(0.55)
                // Uzávěrka a přestupy jako jeden tichý řádek
                if let t {
                    HStack(spacing: 10) {
                        if t.editable {
                            HStack(spacing: 4) {
                                Image(systemName: "timer")
                                Text("za")
                                FantasyCountdown(deadline: t.gameweek?.deadlineAt).foregroundStyle(.white)
                            }
                        }
                        HStack(spacing: 4) {
                            Image(systemName: "arrow.left.arrow.right")
                            Text(t.transfers.initialPhase ? "neomezeně" : "\(t.transfers.freeLeft)/\(t.transfers.freeTotal) zdarma")
                                .foregroundStyle(.white)
                        }
                        if let trophies = club?.trophies, trophies > 0 {
                            HStack(spacing: 4) {
                                Image(systemName: "trophy.fill")
                                Text("\(trophies)").foregroundStyle(.white)
                            }
                        }
                    }
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 20)
        .padding(.top, 2)
        .padding(.bottom, 4)
        .accessibilityElement(children: .combine)
    }

    // MARK: Body

    /// Karta bodů: body posledního kola velkým písmem, sloupce bodů v posledních kolech a pod tím
    /// celkové body, pořadí a hotovost. Klepnutí otevře body kola.
    private var score: some View {
        let last = history.max { $0.sequence < $1.sequence }
        let recent = Array(history.sorted { $0.sequence < $1.sequence }.suffix(6))
        let top = max(recent.map(\.points).max() ?? 1, 1)
        let season = store.club?.season
        let cash = store.preview?.preview.cashAfter ?? store.team?.finance.cash ?? season?.finance.cash
        return Button { tab = .gameweek } label: {
            VStack(alignment: .leading, spacing: 16) {
                HStack(alignment: .bottom, spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(last.map { $0.name.uppercased() } ?? "POSLEDNÍ KOLO")
                            .font(.caption2.weight(.heavy))
                            .kerning(1.3)
                            .foregroundStyle(.secondary)
                        HStack(alignment: .firstTextBaseline, spacing: 5) {
                            Text(last.map { FantasyText.points($0.points) } ?? "—")
                                .font(FantasyStyle.display(58))
                                .kerning(-2.5)
                                .contentTransition(.numericText())
                            Text("b.").font(.title3.weight(.heavy)).foregroundStyle(.secondary)
                        }
                        if let r = last?.rank {
                            Label("\(r). v kole", systemImage: "chart.line.uptrend.xyaxis")
                                .font(.footnote.weight(.bold))
                                .foregroundStyle(store.clubColor)
                        }
                    }
                    Spacer(minLength: 8)
                    if !recent.isEmpty {
                        HStack(alignment: .bottom, spacing: 6) {
                            ForEach(recent) { row in
                                let isLast = row.id == last?.id
                                VStack(spacing: 4) {
                                    Capsule()
                                        .fill(isLast ? AnyShapeStyle(store.clubColor) : AnyShapeStyle(Color.white.opacity(0.22)))
                                        .frame(width: 12, height: max(6, 58 * row.points / top))
                                    Text("\(row.sequence)")
                                        .font(.system(size: 9, weight: .bold))
                                        .foregroundStyle(isLast ? .white : .secondary)
                                }
                            }
                        }
                        .accessibilityHidden(true)
                    }
                }
                Divider().overlay(Color.white.opacity(0.1))
                HStack(spacing: 0) {
                    metric(FantasyText.points(season?.totalPoints), "Celkem")
                    metric(season?.globalRank.map { "\($0)." } ?? "—", "Pořadí")
                    metric(cash?.display ?? "—", "Hotovost", tint: (cash?.amount ?? 0) < 0 ? .red : .white)
                }
            }
            .foregroundStyle(.white)
            .padding(20)
            .background {
                LinearGradient(colors: [store.clubColor.opacity(0.22), .clear], startPoint: .topLeading, endPoint: .bottomTrailing)
                    .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
            }
            .glassEffect(.regular.interactive(), in: RoundedRectangle(cornerRadius: 28, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityHint("Otevře body kola")
        .padding(.horizontal, 16)
    }

    private func metric(_ value: String, _ label: String, tint: Color = .white) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value)
                .font(.system(size: 17, weight: .heavy).width(.expanded))
                .monospacedDigit()
                .foregroundStyle(tint)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .contentTransition(.numericText())
            Text(label).font(.caption).foregroundStyle(.secondary).lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    // MARK: Sestava

    private func stage(_ t: FantasyTeam) -> some View {
        let slots = store.lineup.map { s in
            FantasyStageSlot(slot: s.slot, playerId: s.playerId, name: s.name, value: s.price?.display,
                             captain: s.playerId != nil && s.playerId == store.effectiveCaptain,
                             vice: s.playerId != nil && s.playerId == store.effectiveVice,
                             role: s.playerId.flatMap(store.effectiveRole) != nil,
                             warning: Self.needsAttention(s), incoming: s.incoming)
        }
        return FantasyStage(slots: slots, editable: t.editable, accent: store.clubColor) { s in
            appStore.tapHaptic(.light)
            guard let slot = store.lineup.first(where: { $0.slot == s.slot }) else { return }
            if slot.playerId == nil {
                if t.editable { picking = FantasyCategory(rawValue: slot.slot) }
            } else {
                selected = slot
            }
        }
    }

    private var emptyStage: some View {
        FantasyStage(slots: [], editable: false) { _ in }
            .overlay {
                VStack(spacing: 8) {
                    Image(systemName: "calendar.badge.clock").font(.title).foregroundStyle(Theme.brand)
                    Text("Žádné otevřené kolo").font(.headline)
                    Text("Sestavu půjde upravit, jakmile se otevře další herní kolo (po ověření termínu a startovní listiny).")
                        .font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center)
                    Button("Body posledního kola") { tab = .gameweek }
                        .buttonStyle(.glass)
                        .padding(.top, 4)
                }
                .padding(22)
                .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
                .padding(.horizontal, 40)
            }
    }

    static func needsAttention(_ s: FantasyStore.SlotView) -> Bool {
        guard let o = s.owned else { return false }
        return o.mandatoryTransfer != nil || o.rotation?.blocked == true || (o.entryStatus != nil && o.entryStatus != "CONFIRMED")
    }

    /// Stav týmu: chyby náhledu rozpracované změny, jinak připravenost sestavy na kolo.
    @ViewBuilder private var status: some View {
        let problems: [String] = {
            if store.hasDraft, let p = store.preview, !p.errors.isEmpty { return p.errors.map(\.message) }
            return store.hasDraft ? [] : store.readiness
        }()
        let ok = problems.isEmpty
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: store.hasDraft && ok ? "square.and.pencil" : ok ? "checkmark.seal.fill" : "exclamationmark.triangle.fill")
                .font(.title3)
                .foregroundStyle(store.hasDraft && ok ? Theme.brand : ok ? Theme.positive : .orange)
            VStack(alignment: .leading, spacing: 3) {
                Text(store.hasDraft ? (ok ? "Změny jsou platné" : "Změny nejde uložit") : ok ? "Tým je připravený" : "Tým potřebuje pozornost")
                    .font(.subheadline.weight(.bold))
                ForEach(problems, id: \.self) { Text($0).font(.footnote).foregroundStyle(.secondary) }
                if ok {
                    Text(store.hasDraft ? "Ulož je v liště dole, nebo je zahoď." : "Klepni na hráče: kapitán, role nebo výměna.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                if store.hasDraft, let p = store.preview, p.counts.mandatory > 0 {
                    Label("Povinná výměna je zdarma.", systemImage: "checkmark.circle.fill").font(.footnote).foregroundStyle(Theme.positive)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(16)
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .padding(.horizontal, 16)
    }

    // MARK: Tahy kola

    private func moves(_ t: FantasyTeam) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Tahy kola")
                .font(.title3.weight(.bold))
                .padding(.horizontal, 22)
                .padding(.top, 6)
            VStack(spacing: 0) {
                row("arrow.left.arrow.right", "Přestupy zdarma", value: t.transfers.initialPhase ? "neomezeně" : "\(t.transfers.freeLeft) z \(t.transfers.freeTotal)")
                Divider().padding(.leading, 56)
                row("minus.circle", "Penalizace", value: t.transfers.penaltyTotal > 0 ? "−\(FantasyText.points(t.transfers.penaltyTotal)) b." : "0 b.",
                    tint: t.transfers.penaltyTotal > 0 ? .orange : nil)
                Divider().padding(.leading, 56)
                Button { showChips = true } label: {
                    row(t.chip.map { FantasyText.chipSymbol($0.code) } ?? "rectangle.stack", "Taktická karta",
                        value: t.chip.map { active in store.chips.first(where: { $0.code == active.code })?.name ?? active.code } ?? "Žádná",
                        tint: t.chip == nil ? nil : Theme.brand, chevron: t.editable)
                }
                .buttonStyle(.plain)
                .disabled(!t.editable)
                if t.editable {
                    Divider().padding(.leading, 56)
                    Button { suggest() } label: {
                        row("wand.and.stars", "Navrhnout sestavu", chevron: !loadingSuggestion, loading: loadingSuggestion)
                    }
                    .buttonStyle(.plain)
                }
                if !t.players.isEmpty && !store.hasDraft {
                    Divider().padding(.leading, 56)
                    Button { share = FantasyShareRef(kind: .lineup) } label: {
                        row("square.and.arrow.up", "Sdílet sestavu do Social", chevron: true)
                    }
                    .buttonStyle(.plain)
                }
            }
            .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
            .padding(.horizontal, 16)
        }
    }

    private func row(_ symbol: String, _ title: String, value: String? = nil, tint: Color? = nil, chevron: Bool = false, loading: Bool = false) -> some View {
        HStack(spacing: 12) {
            Image(systemName: symbol)
                .font(.body.weight(.semibold))
                .foregroundStyle(Theme.brand)
                .frame(width: 28)
            Text(title).foregroundStyle(.primary)
            Spacer(minLength: 8)
            if let value {
                Text(value).fontWeight(.semibold).foregroundStyle(tint ?? .secondary)
            }
            if loading { ProgressView().controlSize(.small) }
            if chevron {
                Image(systemName: "chevron.right").font(.footnote.weight(.bold)).foregroundStyle(.tertiary)
            }
        }
        .font(.body)
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .contentShape(Rectangle())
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

extension FantasyAutopick: Identifiable {
    var id: String { players.map { String($0.playerId) }.joined(separator: "-") }
}

// MARK: - Detail hráče v sestavě

struct FantasyPlayerSheet: View {
    var slot: FantasyStore.SlotView
    var openMarket: () -> Void
    @EnvironmentObject private var store: FantasyStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack(spacing: 14) {
                    FantasyPlayerAvatar(name: slot.name ?? "", category: slot.slot, size: 64)
                    VStack(alignment: .leading, spacing: 6) {
                        FantasyCategoryTag(code: slot.slot, showMultiplier: true)
                        Text(slot.name ?? "").font(FantasyStyle.display(24)).kerning(-0.6).foregroundStyle(.white)
                    }
                }
                if let o = slot.owned {
                    HStack {
                        FantasyStat(label: "Nákup", value: o.purchasePrice.display)
                        FantasyStat(label: "Trh", value: o.marketPrice.display)
                        FantasyStat(label: "Prodej", value: o.sellingPrice.display, tint: Theme.brand)
                    }
                    if let r = o.rotation {
                        HStack(spacing: 6) {
                            ForEach(0..<r.max, id: \.self) { i in
                                Capsule().fill(i < r.used ? (r.blocked ? Color.orange : Theme.brand) : Color.white.opacity(0.15)).frame(height: 6)
                            }
                        }
                        Text(r.blocked ? "Rotace vyčerpaná – znovu od kola \(r.availableFromSequence ?? 0)." : "Nasazení v posledních 10 kolech: \(r.used) z \(r.max).")
                            .font(.system(size: 13)).foregroundStyle(FantasyStyle.dim)
                    }
                    Text("Prodej vrací nákupní cenu a polovinu zhodnocení; ztrátu neseš celou.")
                        .font(.system(size: 12)).foregroundStyle(FantasyStyle.dim)
                }

                if store.team?.editable == true, let id = slot.playerId {
                    VStack(spacing: 10) {
                        HStack(spacing: 10) {
                            choice("Kapitán", symbol: "c.circle.fill", on: store.effectiveCaptain == id) { store.setCaptain(id) }
                            choice("Vicekapitán", symbol: "v.circle.fill", on: store.effectiveVice == id) { store.setVice(id) }
                        }
                        Text("TAKTICKÁ ROLE").font(.system(size: 12, weight: .heavy)).kerning(1.4).foregroundStyle(FantasyStyle.dim).frame(maxWidth: .infinity, alignment: .leading).padding(.top, 6)
                        ForEach(FantasyText.roles(profile: store.team?.gameweek?.scoringProfile ?? "BASIC"), id: \.self) { role in
                            let on = store.effectiveRole(id) == role
                            Button { store.setRole(on ? nil : role, for: id) } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(FantasyText.role(role) ?? role).font(.system(size: 15, weight: .heavy))
                                        Text(FantasyText.roleHelp(role)).font(.system(size: 12)).opacity(0.65)
                                    }
                                    Spacer()
                                    Image(systemName: on ? "checkmark.circle.fill" : "circle")
                                }
                                .foregroundStyle(on ? .black : .white)
                                .padding(14)
                                .background(on ? Theme.brand : FantasyStyle.raised, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                            }
                            .buttonStyle(FantasyPressStyle())
                        }
                        HStack(spacing: 10) {
                            if slot.incoming {
                                Button("Vrátit změnu") { store.revert(slot: slot.slot); dismiss() }
                                    .buttonStyle(FantasyPrimaryButtonStyle(enabled: false))
                            }
                            Button("Vyměnit hráče") { dismiss(); openMarket() }
                                .buttonStyle(FantasyPrimaryButtonStyle())
                        }
                        .padding(.top, 8)
                    }
                }
            }
            .padding(22)
        }
        .environment(\.colorScheme, .dark)
    }

    private func choice(_ title: String, symbol: String, on: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: symbol)
                .font(.system(size: 15, weight: .heavy))
                .foregroundStyle(on ? .black : .white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(on ? Theme.brand : FantasyStyle.raised, in: Capsule())
        }
        .buttonStyle(FantasyPressStyle())
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}

// MARK: - Karty

struct FantasyChipsSheet: View {
    @EnvironmentObject private var store: FantasyStore
    @Environment(\.dismiss) private var dismiss
    @State private var confirming: FantasyChips.Chip?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("Taktické karty").font(FantasyStyle.display(28)).kerning(-0.8).foregroundStyle(.white)
                Text("Nejvýš jedna karta na kolo. Zrušit ji jde jen do uzávěrky.").font(.system(size: 14)).foregroundStyle(FantasyStyle.dim)
                ForEach(store.chips) { chip in
                    HStack(spacing: 14) {
                        Image(systemName: FantasyText.chipSymbol(chip.code))
                            .font(.system(size: 28, weight: .bold))
                            .foregroundStyle(chip.activeNow ? .black : Theme.brand)
                            .frame(width: 40)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(chip.name).font(.system(size: 16, weight: .heavy))
                            Text(chip.description).font(.system(size: 13)).opacity(0.7)
                            Text("Zbývá \(chip.left) z \(chip.granted)").font(.system(size: 12, weight: .bold)).opacity(0.55)
                        }
                        .foregroundStyle(chip.activeNow ? .black : .white)
                        Spacer()
                        if chip.activeNow {
                            Button("Zrušit") { Task { await store.deactivate() } }
                                .font(.system(size: 14, weight: .heavy)).foregroundStyle(.black)
                        } else if chip.availableNow {
                            Button("Použít") { confirming = chip }
                                .font(.system(size: 14, weight: .heavy)).foregroundStyle(Theme.brand)
                        }
                    }
                    .padding(16)
                    .background(chip.activeNow ? Theme.brand : FantasyStyle.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .opacity(chip.availableNow || chip.activeNow ? 1 : 0.45)
                }
            }
            .padding(22)
        }
        .environment(\.colorScheme, .dark)
        .confirmationDialog("Použít kartu?", isPresented: Binding(get: { confirming != nil }, set: { if !$0 { confirming = nil } }), titleVisibility: .visible, presenting: confirming) { chip in
            Button("Použít \(chip.name) v tomto kole") { Task { await store.activate(chip.code) } }
        } message: { chip in
            Text(chip.description + " Kartu půjde zrušit do uzávěrky.")
        }
    }
}

// MARK: - Návrh sestavy

struct FantasyAutopickSheet: View {
    var suggestion: FantasyAutopick
    @EnvironmentObject private var store: FantasyStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("Návrh sestavy").font(FantasyStyle.display(28)).kerning(-0.8).foregroundStyle(.white)
                Text("Podle formy, dostupnosti, rotace a rozpočtu. Nic se nekoupí, dokud změnu neuložíš.")
                    .font(.system(size: 14)).foregroundStyle(FantasyStyle.dim)
                ForEach(suggestion.players) { p in
                    HStack(spacing: 12) {
                        FantasyPlayerAvatar(name: p.name, category: p.category, size: 40)
                        VStack(alignment: .leading, spacing: 3) {
                            FantasyCategoryTag(code: p.category)
                            Text(p.name).font(.system(size: 16, weight: .heavy)).foregroundStyle(.white)
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 2) {
                            Text(p.price.display).font(.system(size: 15, weight: .heavy)).foregroundStyle(.white)
                            Text("Ø \(FantasyText.points(p.recentPoints)) b.").font(.system(size: 12)).foregroundStyle(FantasyStyle.dim)
                        }
                    }
                    .padding(12)
                    .background(FantasyStyle.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                }
                HStack {
                    FantasyStat(label: "Cena týmu", value: suggestion.cost.display)
                    FantasyStat(label: "Rozpočet", value: suggestion.budget.display)
                }
                .padding(.vertical, 6)
                Button("Převzít návrh") {
                    store.applyAutopick(suggestion)
                    dismiss()
                }
                .buttonStyle(FantasyPrimaryButtonStyle())
            }
            .padding(22)
        }
        .environment(\.colorScheme, .dark)
    }
}
