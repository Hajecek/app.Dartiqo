import SwiftUI

// MARK: - Tým

/// Hlavní obrazovka Fantasy: tabule s body a pořadím, sestava z karet, rozpočet a jedno tlačítko,
/// které vždy říká další krok. Ceny, hotovost i chyby určuje server (náhled). Ostatní akce jsou v menu.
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

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                scoreboard
                if let t = store.team {
                    squad(t)
                    if t.editable { FantasyBudgetBar(lineup: store.lineup, cash: store.preview?.preview.cashAfter ?? t.finance.cash).padding(.horizontal, 4) }
                    nextStep(t)
                } else {
                    FantasyPlaceholder(symbol: "calendar.badge.clock", title: "Žádné otevřené kolo",
                                       text: "Sestavu půjde vybrat, jakmile se otevře další kolo.")
                        .padding(.top, 40)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 4)
            .padding(.bottom, 20)
            .frame(maxWidth: 700)
            .frame(maxWidth: .infinity)
        }
        .scrollIndicators(.hidden)
        .navigationTitle(store.club?.name ?? "Můj tým")
        .islandRefresh(fill: false) { await store.load(); await loadHistory() }
        .task(id: store.revision) { await loadHistory() }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) { menu }
        }
        .sheet(item: $selected, onDismiss: { picking = pendingPick; pendingPick = nil }) { slot in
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

    // MARK: Body a pořadí

    /// Tabule v barvě klubu: celkové body a pořadí, pod nimi poslední kolo a uzávěrka.
    private var scoreboard: some View {
        let season = store.club?.season
        let last = history.max { $0.sequence < $1.sequence }
        return Button { tab = .gameweek } label: {
            VStack(spacing: 0) {
                HStack(spacing: 0) {
                    figure(FantasyText.points(season?.totalPoints), "Body")
                    Rectangle().fill(.black.opacity(0.18)).frame(width: 2, height: 48)
                    figure(season?.globalRank.map { "\($0)." } ?? "—", "Pořadí")
                }
                .padding(.vertical, 14)
                HStack {
                    Text(last.map { "Minulé kolo \(FantasyText.points($0.points)) bodů" } ?? "První kolo sezóny")
                    Spacer(minLength: 8)
                    if store.team?.editable == true {
                        HStack(spacing: 4) {
                            Text("Uzávěrka za")
                            FantasyCountdown(deadline: store.team?.gameweek?.deadlineAt)
                        }
                    } else if store.team != nil {
                        Label("Uzamčeno", systemImage: "lock.fill")
                    }
                }
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .padding(.horizontal, 16)
                .frame(height: 36)
                .background(.black.opacity(0.82))
            }
            .background(store.clubColor)
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay { RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(store.clubColor, lineWidth: 2) }
        }
        .buttonStyle(FantasyPressStyle())
        .accessibilityHint("Otevře body kola")
    }

    private func figure(_ value: String, _ label: String) -> some View {
        VStack(spacing: 0) {
            Text(value)
                .font(FantasyStyle.display(42))
                .kerning(-1.5)
                .contentTransition(.numericText())
            Text(label).font(.subheadline.weight(.semibold)).opacity(0.7)
        }
        .foregroundStyle(.black)
        .lineLimit(1)
        .minimumScaleFactor(0.5)
        .padding(.horizontal, 10)
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }

    // MARK: Sestava

    private func squad(_ t: FantasyTeam) -> some View {
        let slots = store.lineup.map { s in
            FantasyStageSlot(slot: s.slot, playerId: s.playerId, name: s.name, value: s.price?.display,
                             captain: s.playerId != nil && s.playerId == store.effectiveCaptain,
                             vice: s.playerId != nil && s.playerId == store.effectiveVice,
                             role: s.playerId.flatMap(store.effectiveRole) != nil,
                             warning: Self.needsAttention(s), incoming: s.incoming)
        }
        return FantasySquad(slots: slots) { s in
            appStore.tapHaptic(.light)
            if s.playerId != nil {
                selected = store.lineup.first { $0.slot == s.slot }
            } else if t.editable {
                picking = FantasyCategory(rawValue: s.slot)
            }
        }
    }

    static func needsAttention(_ s: FantasyStore.SlotView) -> Bool {
        guard let o = s.owned else { return false }
        return o.mandatoryTransfer != nil || o.rotation?.blocked == true || (o.entryStatus != nil && o.entryStatus != "CONFIRMED")
    }

    // MARK: Další krok

    /// Jedno tlačítko podle stavu: vybrat hráče → kapitán → uložit → hotovo. Nad ním případný problém ze serveru.
    private func nextStep(_ t: FantasyTeam) -> some View {
        let empty = store.lineup.filter { $0.playerId == nil }
        let valid = store.preview?.preview.valid == true
        return VStack(spacing: 10) {
            if t.editable, empty.isEmpty, let problem = store.hasDraft ? store.preview?.errors.first?.message : store.readiness.first {
                Label(problem, systemImage: "exclamationmark.triangle.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.orange)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            if !t.editable {
                action("Zobrazit body kola") { tab = .gameweek }
            } else if let first = empty.first {
                action(Self.missing(empty.count)) { picking = FantasyCategory(rawValue: first.slot) }
            } else if store.effectiveCaptain == nil {
                Menu {
                    ForEach(store.lineup) { s in
                        if let id = s.playerId, let name = s.name { Button(name) { store.setCaptain(id) } }
                    }
                } label: {
                    actionLabel("Zvolit kapitána")
                }
                .buttonStyle(FantasyPressStyle())
            } else if store.hasDraft {
                HStack(spacing: 10) {
                    Button { store.discardDraft() } label: {
                        Image(systemName: "arrow.uturn.backward")
                            .font(.headline)
                            .foregroundStyle(.white)
                            .frame(width: 56, height: 56)
                            .background(Color.white.opacity(0.1), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                    }
                    .buttonStyle(FantasyPressStyle())
                    .accessibilityLabel("Zahodit změny")
                    action(saveTitle, busy: store.saving || store.previewing, enabled: valid) {
                        Task { if await store.confirm() { appStore.tapHaptic(.heavy) } }
                    }
                }
            } else {
                HStack {
                    Label("Sestava je uložená", systemImage: "checkmark.circle.fill").foregroundStyle(.white)
                    Spacer()
                    Text(Self.transfers(t.transfers)).foregroundStyle(.secondary)
                }
                .font(.subheadline.weight(.semibold))
                .padding(.horizontal, 4)
                .frame(minHeight: 44)
            }
        }
    }

    private var saveTitle: String {
        let penalty = store.preview?.penalty ?? 0
        return penalty > 0 ? "Uložit za −\(FantasyText.points(penalty)) b." : "Uložit sestavu"
    }

    private func action(_ title: String, busy: Bool = false, enabled: Bool = true, run: @escaping () -> Void) -> some View {
        Button(action: run) { actionLabel(title, busy: busy, enabled: enabled) }
            .buttonStyle(FantasyPressStyle())
            .disabled(!enabled || busy)
    }

    private func actionLabel(_ title: String, busy: Bool = false, enabled: Bool = true) -> some View {
        ZStack {
            Text(title)
                .font(.system(size: 18, weight: .heavy).width(.expanded))
                .opacity(busy ? 0 : 1)
            if busy { ProgressView().tint(.black) }
        }
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .foregroundStyle(enabled || busy ? .black : .white.opacity(0.5))
        .padding(.horizontal, 16)
        .frame(maxWidth: .infinity)
        .frame(height: 56)
        .background(enabled || busy ? AnyShapeStyle(.white) : AnyShapeStyle(Color.white.opacity(0.1)),
                    in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    static func missing(_ n: Int) -> String {
        switch n {
        case 1: "Vybrat posledního hráče"
        case 2...4: "Vybrat další \(n) hráče"
        default: "Vybrat \(n) hráčů"
        }
    }

    static func transfers(_ t: FantasyTeam.Transfers) -> String {
        if t.initialPhase { return "Změny bez omezení" }
        switch t.freeLeft {
        case 1: return "1 přestup zdarma"
        case 2...4: return "\(t.freeLeft) přestupy zdarma"
        default: return "\(t.freeLeft) přestupů zdarma"
        }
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

    private var color: Color { FantasyStyle.categoryColor(slot.slot) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack(spacing: 16) {
                    FantasyJersey(name: slot.name, shirt: color, ink: .black, width: 76)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(slot.name ?? "").font(FantasyStyle.display(24)).kerning(-0.6).foregroundStyle(.white)
                            .lineLimit(2).minimumScaleFactor(0.7)
                        Text(FantasyCategory(rawValue: slot.slot).map { "\($0.name), body \($0.multiplier.replacingOccurrences(of: ".", with: ","))" } ?? "")
                            .font(.subheadline.weight(.semibold)).foregroundStyle(color)
                    }
                }
                if store.team?.editable == true, let id = slot.playerId {
                    VStack(spacing: 10) {
                        HStack(spacing: 10) {
                            choice("Kapitán", symbol: "c.circle.fill", on: store.effectiveCaptain == id) { store.setCaptain(id) }
                            choice("Vicekapitán", symbol: "v.circle.fill", on: store.effectiveVice == id) { store.setVice(id) }
                        }
                        HStack(spacing: 10) {
                            if slot.incoming {
                                choice("Vrátit", symbol: "arrow.uturn.backward", on: false) { store.revert(slot: slot.slot); dismiss() }
                                    .accessibilityLabel("Vrátit změnu")
                            }
                            Button("Vyměnit hráče") { openMarket(); dismiss() }
                                .buttonStyle(FantasyPrimaryButtonStyle())
                        }
                    }
                    Text("Taktická role").font(.headline).foregroundStyle(.white).padding(.top, 4)
                    ForEach(FantasyText.roles(profile: store.team?.gameweek?.scoringProfile ?? "BASIC"), id: \.self) { role in
                        let on = store.effectiveRole(id) == role
                        Button { store.setRole(on ? nil : role, for: id) } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(FantasyText.role(role) ?? role).font(.system(size: 15, weight: .heavy))
                                    Text(FantasyText.roleHelp(role)).font(.system(size: 13)).opacity(0.65)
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
                }
                if let o = slot.owned {
                    VStack(spacing: 10) {
                        detail("Nákupní cena", o.purchasePrice.display)
                        detail("Cena na trhu", o.marketPrice.display)
                        detail("Při prodeji dostaneš", o.sellingPrice.display)
                        if let r = o.rotation {
                            detail("Nasazení v posledních 10 kolech", "\(r.used) z \(r.max)", tint: r.blocked ? .orange : .white)
                        }
                    }
                    .padding(.top, 4)
                    if let r = o.rotation, r.blocked {
                        Text("Hráč musí odpočívat, znovu nastoupí v kole \(r.availableFromSequence ?? 0).")
                            .font(.footnote).foregroundStyle(.orange)
                    }
                    Text("Prodej vrací nákupní cenu a polovinu zhodnocení; ztrátu neseš celou.")
                        .font(.footnote).foregroundStyle(FantasyStyle.dim)
                }
            }
            .padding(22)
            .padding(.top, 8)
        }
        .scrollIndicators(.hidden)
        .presentationBackground(Color.black)
        .presentationDragIndicator(.visible)
        .environment(\.colorScheme, .dark)
    }

    private func detail(_ label: String, _ value: String, tint: Color = .white) -> some View {
        HStack {
            Text(label).foregroundStyle(.secondary)
            Spacer()
            Text(value).fontWeight(.bold).monospacedDigit().foregroundStyle(tint)
        }
        .font(.subheadline)
        .accessibilityElement(children: .combine)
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
