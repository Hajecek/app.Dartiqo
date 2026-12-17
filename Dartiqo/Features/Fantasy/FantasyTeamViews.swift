import SwiftUI

// MARK: - Tým

/// Můj tým: grafická scéna s pěti hráči (dres, cena, kapitán, role, upozornění), souhrn kola a uložení změn.
/// Klepnutí na hráče otevře detail (kapitán, role, výměna), na volné místo rovnou výběr hráče.
/// Ceny, hotovost po změně i chyby ukazuje server (náhled), aplikace je nepočítá.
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

    var body: some View {
        ZStack(alignment: .bottom) {
            ScrollView {
                VStack(spacing: 0) {
                    summary
                    if let t = store.team {
                        stage(t)
                        readiness
                        actions(t)
                    } else {
                        FantasyStage(slots: [], editable: false) { _ in }
                            .overlay {
                                VStack(spacing: 8) {
                                    Image(systemName: "calendar.badge.clock").font(.system(size: 30, weight: .bold)).foregroundStyle(Theme.brand)
                                    Text("Žádné otevřené kolo").font(.system(size: 18, weight: .heavy)).foregroundStyle(.white)
                                    Text("Sestavu půjde upravit, jakmile se otevře další herní kolo (po ověření termínu a startovní listiny).")
                                        .font(.system(size: 13)).foregroundStyle(.white.opacity(0.7)).multilineTextAlignment(.center)
                                    Button("Body posledního kola") { tab = .gameweek }
                                        .font(.system(size: 14, weight: .bold)).foregroundStyle(Theme.brand).padding(.top, 4)
                                }
                                .padding(22)
                                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                                .padding(.horizontal, 40)
                            }
                            .padding(.top, 12)
                    }
                }
                .padding(.bottom, store.hasDraft ? 110 : 24)
                .frame(maxWidth: 700)
                .frame(maxWidth: .infinity)
            }
            .scrollIndicators(.hidden)
            .refreshable { await store.load() }
            if store.hasDraft { draftBar.transition(.move(edge: .bottom).combined(with: .opacity)) }
        }
        .animation(.snappy, value: store.hasDraft)
        .sheet(item: $selected, onDismiss: {
            if let p = pendingPick { pendingPick = nil; picking = p }
        }) { slot in
            FantasyPlayerSheet(slot: slot, openMarket: { pendingPick = FantasyCategory(rawValue: slot.slot) })
                .presentationDetents([.medium, .large])
                .presentationBackground(Color(white: 0.07))
        }
        .sheet(item: $picking) { c in
            FantasyPickSheet(category: c)
                .presentationDetents([.large])
                .presentationBackground(Color(white: 0.05))
        }
        .sheet(isPresented: $showChips) {
            FantasyChipsSheet()
                .presentationDetents([.large])
                .presentationBackground(Color(white: 0.07))
        }
        .sheet(item: $share) { ref in
            FantasyShareSheet(ref: ref)
                .presentationDetents([.large])
                .presentationBackground(Color(white: 0.07))
        }
        .sheet(item: $suggestion) { s in
            FantasyAutopickSheet(suggestion: s)
                .presentationDetents([.medium, .large])
                .presentationBackground(Color(white: 0.07))
        }
    }

    /// Souhrn: kolo s uzávěrkou, hotovost a přestupy; pod tím body, pořadí a hodnota klubu v sezóně.
    private var summary: some View {
        let t = store.team
        let gw = t?.gameweek.map { $0.name } ?? store.nextGameweek?.name
        let season = store.club?.season
        return VStack(spacing: 0) {
            HStack(alignment: .center, spacing: 0) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(gw ?? "Bez otevřeného kola")
                        .font(.system(size: 19, weight: .heavy).width(.expanded))
                        .foregroundStyle(.black)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                    HStack(spacing: 5) {
                        Image(systemName: t?.editable == true ? "lock.open.fill" : "lock.fill")
                        if t?.editable == true {
                            Text("Uzávěrka za")
                            FantasyCountdown(deadline: t?.gameweek?.deadlineAt).fontWeight(.black)
                        } else if let next = store.nextGameweek {
                            Text(FantasyText.gameweekStatus(next.status))
                        } else {
                            Text("Sestava uzamčená")
                        }
                    }
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(.black.opacity(0.7))
                }
                Spacer(minLength: 8)
                Rectangle().fill(Color.black.opacity(0.15)).frame(width: 1, height: 40).padding(.horizontal, 12)
                VStack(alignment: .trailing, spacing: 2) {
                    Text(store.preview?.preview.cashAfter.display ?? t?.finance.cash.display ?? season?.finance.cash.display ?? "—")
                        .font(FantasyStyle.display(22))
                        .kerning(-0.6)
                        .foregroundStyle((store.preview?.preview.cashAfter.amount ?? 0) < 0 ? .red : .black)
                        .contentTransition(.numericText())
                    Text("hotovost").font(.system(size: 11, weight: .bold)).foregroundStyle(.black.opacity(0.6))
                }
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 14)
            .background(Theme.brand)
            HStack(spacing: 0) {
                cell(FantasyText.points(season?.totalPoints), "body sezóny")
                cell(season?.globalRank.map { "\($0)." } ?? "—", "pořadí")
                cell(t.map { $0.transfers.initialPhase ? "∞" : "\($0.transfers.freeLeft)/\($0.transfers.freeTotal)" } ?? "—", "přestupy zdarma")
                cell(season?.finance.totalAvailableValue.display ?? "—", "hodnota klubu")
            }
            .padding(.vertical, 12)
            .background(FantasyStyle.surface)
        }
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(FantasyStyle.line))
        .padding(.horizontal, 14)
        .padding(.top, 4)
        .padding(.bottom, 12)
    }

    private func cell(_ value: String, _ label: String) -> some View {
        VStack(spacing: 2) {
            Text(value).font(.system(size: 15, weight: .heavy).width(.expanded)).foregroundStyle(.white).lineLimit(1).minimumScaleFactor(0.6)
            Text(label).font(.system(size: 10, weight: .semibold)).foregroundStyle(FantasyStyle.dim).lineLimit(1).minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }

    private func stage(_ t: FantasyTeam) -> some View {
        let slots = store.lineup.map { s in
            FantasyStageSlot(slot: s.slot, playerId: s.playerId, name: s.name, value: s.price?.display,
                             captain: s.playerId != nil && s.playerId == store.effectiveCaptain,
                             vice: s.playerId != nil && s.playerId == store.effectiveVice,
                             role: s.playerId.flatMap(store.effectiveRole) != nil,
                             warning: Self.needsAttention(s), incoming: s.incoming)
        }
        return FantasyStage(slots: slots, editable: t.editable) { s in
            appStore.tapHaptic(.light)
            guard let slot = store.lineup.first(where: { $0.slot == s.slot }) else { return }
            if slot.playerId == nil {
                if t.editable { picking = FantasyCategory(rawValue: slot.slot) }
            } else {
                selected = slot
            }
        }
    }

    static func needsAttention(_ s: FantasyStore.SlotView) -> Bool {
        guard let o = s.owned else { return false }
        return o.mandatoryTransfer != nil || o.rotation?.blocked == true || (o.entryStatus != nil && o.entryStatus != "CONFIRMED")
    }

    @ViewBuilder private var readiness: some View {
        let problems = store.hasDraft ? ["Rozpracované změny ještě nejsou uložené – ulož je v panelu dole."] : store.readiness
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: problems.isEmpty ? "checkmark.seal.fill" : "exclamationmark.triangle.fill")
                .font(.system(size: 17, weight: .bold))
                .foregroundStyle(problems.isEmpty ? Theme.positive : .orange)
            VStack(alignment: .leading, spacing: 3) {
                Text(problems.isEmpty ? "Tým je připravený" : "Tým potřebuje pozornost")
                    .font(.system(size: 15, weight: .heavy)).foregroundStyle(.white)
                ForEach(problems, id: \.self) { p in
                    Text(p).font(.system(size: 13)).foregroundStyle(.white.opacity(0.7))
                }
                if problems.isEmpty {
                    Text("Klepni na hráče: kapitán, role nebo výměna.").font(.system(size: 13)).foregroundStyle(FantasyStyle.dim)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(14)
        .background(FantasyStyle.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .padding(.horizontal, 14)
        .padding(.top, 12)
    }

    private func actions(_ t: FantasyTeam) -> some View {
        VStack(spacing: 0) {
            FantasySectionTitle(title: "Tahy kola", trailing: t.transfers.initialPhase ? "Změny zatím bez omezení" : nil)
            HStack(spacing: 10) {
                tile(symbol: "arrow.left.arrow.right", title: t.transfers.initialPhase ? "∞" : "\(t.transfers.freeLeft)", subtitle: "přestupy zdarma")
                tile(symbol: "minus.circle", title: t.transfers.penaltyTotal > 0 ? "−\(FantasyText.points(t.transfers.penaltyTotal))" : "0", subtitle: "penalizace")
                Button { showChips = true } label: {
                    tile(symbol: t.chip.map { FantasyText.chipSymbol($0.code) } ?? "rectangle.stack.fill", title: t.chip.map { active in store.chips.first(where: { $0.code == active.code })?.name ?? active.code } ?? "Karty",
                         subtitle: t.chip == nil ? "taktické karty" : "aktivní karta", highlighted: t.chip != nil)
                }
                .buttonStyle(FantasyPressStyle())
                .disabled(!t.editable)
            }
            .padding(.horizontal, 20)
            if t.editable {
                Button {
                    Task {
                        loadingSuggestion = true
                        defer { loadingSuggestion = false }
                        do { suggestion = try await store.backend?.autopick() } catch { store.error = error.localizedDescription }
                    }
                } label: {
                    HStack {
                        if loadingSuggestion { ProgressView().tint(.white) } else { Image(systemName: "wand.and.stars") }
                        Text("Navrhnout sestavu")
                    }
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 15)
                    .background(FantasyStyle.surface, in: Capsule())
                }
                .buttonStyle(FantasyPressStyle())
                .padding(.horizontal, 20)
                .padding(.top, 12)
            }
            if !t.players.isEmpty && !store.hasDraft {
                Button { share = FantasyShareRef(kind: .lineup) } label: {
                    Label("Sdílet sestavu do Social", systemImage: "square.and.arrow.up")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(Theme.brand)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 13)
                }
                .buttonStyle(FantasyPressStyle())
                .padding(.horizontal, 20)
                .padding(.top, 4)
            }
        }
    }

    private func tile(symbol: String, title: String, subtitle: String, highlighted: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Image(systemName: symbol).font(.system(size: 17, weight: .bold)).foregroundStyle(highlighted ? .black : Theme.brand)
            Text(title).font(.system(size: 17, weight: .heavy).width(.expanded)).foregroundStyle(highlighted ? .black : .white).lineLimit(1).minimumScaleFactor(0.6)
            Text(subtitle).font(.system(size: 11, weight: .semibold)).foregroundStyle(highlighted ? .black.opacity(0.6) : FantasyStyle.dim).lineLimit(1)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(highlighted ? Theme.brand : FantasyStyle.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    /// Kompaktní panel s rozpracovanou změnou nad spodním menu: co spočítal server a tlačítko Uložit.
    private var draftBar: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 5) {
                    HStack(spacing: 6) {
                        Text("Neuložené změny").font(.system(size: 15, weight: .heavy)).foregroundStyle(.white).lineLimit(1)
                        if store.previewing { ProgressView().controlSize(.mini).tint(.white) }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Button { store.discardDraft() } label: {
                    Image(systemName: "arrow.uturn.backward")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 42, height: 42)
                        .background(FantasyStyle.raised, in: Circle())
                }
                .buttonStyle(FantasyPressStyle())
                .accessibilityLabel("Zahodit změny")
                let valid = store.preview?.preview.valid ?? false
                Button {
                    Task {
                        if await store.confirm() { appStore.tapHaptic(.heavy) }
                    }
                } label: {
                    Group {
                        if store.saving { ProgressView().tint(.black) } else { Text(store.preview?.penalty ?? 0 > 0 ? "Uložit s pen." : "Uložit") }
                    }
                    .font(.system(size: 15, weight: .heavy))
                    .foregroundStyle(valid ? .black : .white.opacity(0.5))
                    .padding(.horizontal, 18)
                    .frame(height: 42)
                    .background(valid ? Theme.brand : FantasyStyle.raised, in: Capsule())
                }
                .buttonStyle(FantasyPressStyle())
                .fixedSize()
                .disabled(!valid || store.saving || store.previewing)
            }
            if let p = store.preview {
                HStack(spacing: 14) { draftStats(p) }
            }
            if let p = store.preview {
                ForEach(p.errors, id: \.self) { e in
                    Label(e.message, systemImage: "exclamationmark.circle.fill")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.orange)
                }
                if p.counts.mandatory > 0 {
                    Label("Povinná výměna je zdarma.", systemImage: "checkmark.circle.fill").font(.system(size: 12)).foregroundStyle(Theme.positive)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .background(Color.black.opacity(0.5), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(FantasyStyle.line))
        .padding(.horizontal, 14)
        .padding(.bottom, 6)
    }

    @ViewBuilder private func draftStats(_ p: FantasyPreview) -> some View {
        summary("po", p.preview.cashAfter.display, p.preview.cashAfter.amount < 0 ? .red : .white)
        summary("penal.", p.penalty > 0 ? "−\(FantasyText.points(p.penalty))" : "0", p.penalty > 0 ? .orange : .white)
        summary("zdarma", "\(p.preview.freeLeftAfter)", .white)
    }

    private func summary(_ label: String, _ value: String, _ tint: Color) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 3) {
            Text(value).font(.system(size: 14, weight: .heavy).width(.expanded)).foregroundStyle(tint).lineLimit(1)
            Text(label).font(.system(size: 10, weight: .bold)).foregroundStyle(FantasyStyle.dim).lineLimit(1)
        }
        .fixedSize()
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
