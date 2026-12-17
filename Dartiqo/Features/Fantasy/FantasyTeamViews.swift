import SwiftUI

// MARK: - Přehled

/// Dashboard: klub, body, pořadí, hodnota, hotovost, nejbližší kolo s odpočtem a připravenost sestavy.
struct FantasyOverviewTab: View {
    @Binding var tab: FantasyTab
    @EnvironmentObject private var store: FantasyStore

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                if let club = store.club { hero(club) }
                if let gw = store.nextGameweek { nextGameweek(gw) }
                readiness
                if let f = store.club?.season?.finance { finance(f) }
            }
            .padding(.bottom, 40)
            .frame(maxWidth: 700)
            .frame(maxWidth: .infinity)
        }
        .scrollIndicators(.hidden)
        .refreshable { await store.load() }
    }

    private func hero(_ club: FantasyClub) -> some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 14) {
                FantasyEmblemBadge(code: club.emblem.code, primary: FantasyStyle.color(hex: club.emblem.primaryColor), secondary: FantasyStyle.color(hex: club.emblem.secondaryColor), size: 56)
                VStack(alignment: .leading, spacing: 3) {
                    Text(club.name)
                        .font(FantasyStyle.display(24))
                        .kerning(-0.6)
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                    Text("Úroveň \(club.manager.level) · \(club.manager.name)")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(FantasyStyle.dim)
                }
            }
            HStack(alignment: .bottom) {
                FantasyStat(label: "Body v sezóně", value: FantasyText.points(club.season?.totalPoints), tint: Theme.brand, large: true)
                FantasyStat(label: "Globálně", value: club.season?.globalRank.map { "\($0)." } ?? "—")
                FantasyStat(label: "Odehraná kola", value: "\(club.season?.gameweeksPlayed ?? 0)")
            }
        }
        .padding(20)
        .background(
            LinearGradient(colors: [Color(white: 0.14), Color(white: 0.06)], startPoint: .topLeading, endPoint: .bottomTrailing),
            in: RoundedRectangle(cornerRadius: 28, style: .continuous)
        )
        .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous).strokeBorder(FantasyStyle.line))
        .padding(.horizontal, 20)
        .padding(.top, 8)
    }

    private func nextGameweek(_ gw: FantasyGameweek) -> some View {
        VStack(spacing: 0) {
            FantasySectionTitle(title: "Nejbližší kolo", trailing: FantasyText.gameweekStatus(gw.status))
            Button { tab = gw.status == "OPEN" ? .team : .gameweek } label: {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(gw.name)
                                .font(.system(size: 20, weight: .heavy).width(.expanded))
                                .foregroundStyle(.black)
                            Text(gw.tournaments?.map(\.name).joined(separator: " · ") ?? "")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(.black.opacity(0.65))
                                .lineLimit(2)
                        }
                        Spacer()
                        if gw.tournamentMultiplier > 1 {
                            Text("MAJOR ×\(FantasyText.points(gw.tournamentMultiplier))")
                                .font(.system(size: 11, weight: .black))
                                .foregroundStyle(Theme.brand)
                                .padding(.horizontal, 8).padding(.vertical, 4)
                                .background(Color.black, in: Capsule())
                        }
                    }
                    HStack(alignment: .lastTextBaseline) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("UZÁVĚRKA").font(.system(size: 10, weight: .heavy)).kerning(1).foregroundStyle(.black.opacity(0.55))
                            FantasyCountdown(deadline: gw.deadlineAt)
                                .font(FantasyStyle.display(28))
                                .kerning(-1)
                                .foregroundStyle(.black)
                        }
                        Spacer()
                        Text(FantasyText.deadline(gw.deadlineAt))
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(.black.opacity(0.65))
                    }
                }
                .padding(20)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.brand, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
                .padding(.horizontal, 20)
            }
            .buttonStyle(FantasyPressStyle())
            .accessibilityHint(gw.status == "OPEN" ? "Otevře tým" : "Otevře kolo")
        }
    }

    @ViewBuilder private var readiness: some View {
        if let t = store.team {
            FantasySectionTitle(title: "Připravenost sestavy")
            Button { tab = .team } label: {
                FantasyCard {
                    VStack(alignment: .leading, spacing: 12) {
                        let problems = store.readiness
                        HStack(spacing: 10) {
                            Image(systemName: problems.isEmpty ? "checkmark.seal.fill" : "exclamationmark.triangle.fill")
                                .font(.system(size: 22, weight: .bold))
                                .foregroundStyle(problems.isEmpty ? Theme.positive : .orange)
                            Text(problems.isEmpty ? "Tým je připravený" : "Tým potřebuje pozornost")
                                .font(.system(size: 17, weight: .heavy))
                                .foregroundStyle(.white)
                            Spacer()
                            Image(systemName: "chevron.right").foregroundStyle(FantasyStyle.dim)
                        }
                        ForEach(problems, id: \.self) { p in
                            Text("• " + p).font(.system(size: 14)).foregroundStyle(.white.opacity(0.7))
                        }
                        HStack {
                            FantasyStat(label: "Přestupy zdarma", value: t.transfers.initialPhase ? "∞" : "\(t.transfers.freeLeft)/\(t.transfers.freeTotal)")
                            FantasyStat(label: "Hotovost", value: t.finance.cash.display)
                            FantasyStat(label: "Karta", value: t.chip.map { chipName($0.code) } ?? "—")
                        }
                        Text(t.complete ? "Když do uzávěrky nic nezměníš, zamkne se poslední uložená sestava." : "Neúplná sestava se do kola nezapočítá.")
                            .font(.system(size: 12))
                            .foregroundStyle(FantasyStyle.dim)
                    }
                }
            }
            .buttonStyle(FantasyPressStyle())
        }
    }

    private func chipName(_ code: String) -> String {
        store.chips.first { $0.code == code }?.name ?? code
    }

    private func finance(_ f: FantasyFinance) -> some View {
        VStack(spacing: 0) {
            FantasySectionTitle(title: "Finance")
            FantasyCard {
                VStack(spacing: 16) {
                    HStack {
                        FantasyStat(label: "Hodnota klubu", value: f.totalAvailableValue.display, tint: Theme.brand, large: true)
                        FantasyStat(label: "Hotovost", value: f.cash.display, large: true)
                    }
                    HStack {
                        FantasyStat(label: "Sestava (trh)", value: f.squadMarketValue.display)
                        FantasyStat(label: "Odměny", value: f.rewardsTotal?.display ?? "—")
                        FantasyStat(label: "Zisk z prodejů", value: f.realizedProfit?.display ?? "—")
                    }
                }
            }
        }
    }
}

// MARK: - Tým

/// Můj tým: pět hráčských karet podle kategorií, kapitán, role, karta a uložení změn.
/// Ceny, hotovost po změně i chyby ukazuje server (náhled), aplikace je nepočítá.
struct FantasyTeamTab: View {
    @Binding var tab: FantasyTab
    @EnvironmentObject private var store: FantasyStore
    @EnvironmentObject private var appStore: AppStore
    @State private var selected: FantasyStore.SlotView?
    @State private var showChips = false
    @State private var suggestion: FantasyAutopick?
    @State private var loadingSuggestion = false
    @State private var share: FantasyShareRef?

    var body: some View {
        ZStack(alignment: .bottom) {
            ScrollView {
                VStack(spacing: 0) {
                    if let t = store.team {
                        header(t)
                        lineup
                        actions(t)
                    } else {
                        FantasyPlaceholder(symbol: "calendar.badge.clock", title: "Žádné otevřené kolo",
                                           text: "Sestavu půjde upravit, jakmile se otevře další herní kolo (po ověření termínu a startovní listiny).")
                            .padding(.top, 40)
                    }
                }
                .padding(.bottom, store.hasDraft ? 190 : 40)
                .frame(maxWidth: 700)
                .frame(maxWidth: .infinity)
            }
            .scrollIndicators(.hidden)
            .refreshable { await store.refreshTeam() }
            if store.hasDraft { draftBar.transition(.move(edge: .bottom).combined(with: .opacity)) }
        }
        .animation(.snappy, value: store.hasDraft)
        .sheet(item: $selected) { slot in
            FantasyPlayerSheet(slot: slot, openMarket: { tab = .market })
                .presentationDetents([.medium, .large])
                .presentationBackground(Color(white: 0.07))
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

    private func header(_ t: FantasyTeam) -> some View {
        HStack(alignment: .bottom) {
            VStack(alignment: .leading, spacing: 4) {
                Text(t.gameweek?.name ?? "Sestava")
                    .font(FantasyStyle.display(24))
                    .kerning(-0.8)
                    .foregroundStyle(.white)
                HStack(spacing: 6) {
                    Image(systemName: t.editable ? "lock.open.fill" : "lock.fill")
                    if t.editable {
                        Text("Uzávěrka za ")
                        FantasyCountdown(deadline: t.gameweek?.deadlineAt)
                    } else {
                        Text("Sestava je uzamčená")
                    }
                }
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(t.editable ? Theme.brand : FantasyStyle.dim)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text("HOTOVOST").font(.system(size: 10, weight: .heavy)).kerning(1).foregroundStyle(FantasyStyle.dim)
                Text(store.preview?.preview.cashAfter.display ?? t.finance.cash.display)
                    .font(FantasyStyle.display(22))
                    .foregroundStyle((store.preview?.preview.cashAfter.amount ?? 0) < 0 ? .red : .white)
                    .contentTransition(.numericText())
            }
        }
        .padding(.horizontal, 22)
        .padding(.top, 8)
        .padding(.bottom, 14)
    }

    private var lineup: some View {
        VStack(spacing: 10) {
            ForEach(store.lineup) { slot in
                Button {
                    appStore.tapHaptic(.light)
                    if slot.playerId == nil { tab = .market } else { selected = slot }
                } label: {
                    FantasyPlayerCard(slot: slot, captain: slot.playerId != nil && slot.playerId == store.effectiveCaptain,
                                      vice: slot.playerId != nil && slot.playerId == store.effectiveVice, role: slot.playerId.flatMap(store.effectiveRole))
                }
                .buttonStyle(FantasyPressStyle())
                .disabled(store.team?.editable == false && slot.playerId == nil)
            }
        }
        .padding(.horizontal, 20)
    }

    private func actions(_ t: FantasyTeam) -> some View {
        VStack(spacing: 0) {
            FantasySectionTitle(title: "Kolo", trailing: t.transfers.initialPhase ? "Změny zatím bez omezení" : nil)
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

    /// Spodní panel s rozpracovanou změnou: co spočítal server a tlačítko Uložit.
    private var draftBar: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Neuložené změny").font(.system(size: 15, weight: .heavy)).foregroundStyle(.white)
                if store.previewing { ProgressView().controlSize(.small).tint(.white) }
                Spacer()
                Button("Zahodit") { store.discardDraft() }
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(FantasyStyle.dim)
            }
            if let p = store.preview {
                HStack(spacing: 14) {
                    summary("Hotovost po", p.preview.cashAfter.display, p.preview.cashAfter.amount < 0 ? .red : .white)
                    summary("Penalizace", p.penalty > 0 ? "−\(FantasyText.points(p.penalty)) b." : "0", p.penalty > 0 ? .orange : .white)
                    summary("Zdarma zbývá", "\(p.preview.freeLeftAfter)", .white)
                }
                ForEach(p.errors, id: \.self) { e in
                    Label(e.message, systemImage: "exclamationmark.circle.fill")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.orange)
                }
                if p.counts.mandatory > 0 {
                    Label("Povinná výměna je zdarma.", systemImage: "checkmark.circle.fill").font(.system(size: 13)).foregroundStyle(Theme.positive)
                }
            }
            Button {
                Task {
                    if await store.confirm() { appStore.tapHaptic(.heavy) }
                }
            } label: {
                if store.saving { ProgressView().tint(.black) } else {
                    Text(store.preview?.penalty ?? 0 > 0 ? "Uložit s penalizací" : "Uložit sestavu")
                }
            }
            .buttonStyle(FantasyPrimaryButtonStyle(enabled: store.preview?.preview.valid ?? false))
            .disabled(!(store.preview?.preview.valid ?? false) || store.saving || store.previewing)
        }
        .padding(18)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous).strokeBorder(FantasyStyle.line))
        .padding(.horizontal, 12)
        .padding(.bottom, 8)
    }

    private func summary(_ label: String, _ value: String, _ tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label.uppercased()).font(.system(size: 9, weight: .heavy)).kerning(0.8).foregroundStyle(FantasyStyle.dim)
            Text(value).font(.system(size: 17, weight: .heavy).width(.expanded)).foregroundStyle(tint).lineLimit(1).minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

extension FantasyAutopick: Identifiable {
    var id: String { players.map { String($0.playerId) }.joined(separator: "-") }
}

/// Karta hráče v sestavě (nebo prázdný slot).
struct FantasyPlayerCard: View {
    var slot: FantasyStore.SlotView
    var captain: Bool
    var vice: Bool
    var role: String?

    var body: some View {
        let color = FantasyStyle.categoryColor(slot.slot)
        HStack(spacing: 14) {
            if let name = slot.name {
                FantasyPlayerAvatar(name: name, category: slot.slot, size: 52)
                    .overlay(alignment: .bottomTrailing) {
                        if captain { FantasyArmband(letter: "C").offset(x: 4, y: 4) }
                        else if vice { FantasyArmband(letter: "V", filled: false).offset(x: 4, y: 4) }
                    }
                VStack(alignment: .leading, spacing: 5) {
                    HStack(spacing: 6) {
                        FantasyCategoryTag(code: slot.slot, showMultiplier: true)
                        if slot.incoming {
                            Text("NOVÝ").font(.system(size: 10, weight: .black)).foregroundStyle(.black).padding(.horizontal, 6).padding(.vertical, 3).background(.white, in: Capsule())
                        }
                    }
                    Text(name)
                        .font(.system(size: 18, weight: .heavy).width(.expanded))
                        .kerning(-0.4)
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    statusLine
                }
                Spacer(minLength: 4)
                VStack(alignment: .trailing, spacing: 3) {
                    Text(slot.price?.display ?? "—").font(.system(size: 16, weight: .heavy).width(.expanded)).foregroundStyle(.white)
                    if let o = slot.owned, o.purchasePrice.amount != o.marketPrice.amount {
                        Text("koupeno \(o.purchasePrice.display)").font(.system(size: 11)).foregroundStyle(FantasyStyle.dim)
                    }
                }
            } else {
                Image(systemName: "plus")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(color)
                    .frame(width: 52, height: 52)
                    .overlay(Circle().strokeBorder(color.opacity(0.6), style: StrokeStyle(lineWidth: 1.5, dash: [4, 4])))
                VStack(alignment: .leading, spacing: 5) {
                    FantasyCategoryTag(code: slot.slot, showMultiplier: true)
                    Text("Vybrat hráče").font(.system(size: 17, weight: .heavy).width(.expanded)).foregroundStyle(.white.opacity(0.75))
                    Text(FantasyCategory(rawValue: slot.slot)?.rankRange ?? "").font(.system(size: 12)).foregroundStyle(FantasyStyle.dim)
                }
                Spacer()
            }
        }
        .padding(14)
        .background(
            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: 24, style: .continuous).fill(FantasyStyle.surface)
                Rectangle().fill(color).frame(width: 4).padding(.vertical, 18)
            }
        )
        .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(slot.incoming ? Color.white.opacity(0.5) : warning ? Color.orange.opacity(0.7) : .clear, lineWidth: 1.5))
        .accessibilityElement(children: .combine)
    }

    private var warning: Bool {
        guard let o = slot.owned else { return false }
        return o.mandatoryTransfer != nil || o.rotation?.blocked == true || (o.entryStatus != nil && o.entryStatus != "CONFIRMED")
    }

    @ViewBuilder private var statusLine: some View {
        HStack(spacing: 8) {
            if let r = FantasyText.role(role) {
                Label(r, systemImage: "bolt.fill").foregroundStyle(Theme.brand)
            }
            if let o = slot.owned {
                if let m = o.mandatoryTransfer {
                    Label(FantasyText.entry(m), systemImage: "exclamationmark.triangle.fill").foregroundStyle(.orange)
                } else if o.rotation?.blocked == true {
                    Label("Rotace \(o.rotation?.used ?? 0)/\(o.rotation?.max ?? 3)", systemImage: "arrow.triangle.2.circlepath").foregroundStyle(.orange)
                } else {
                    Label(FantasyText.entry(o.entryStatus), systemImage: o.entryStatus == "CONFIRMED" ? "checkmark.circle.fill" : "questionmark.circle")
                        .foregroundStyle(o.entryStatus == "CONFIRMED" ? Theme.positive : FantasyStyle.dim)
                    if let r = o.rotation { Text("· \(r.used)/\(r.max)").foregroundStyle(FantasyStyle.dim) }
                }
            }
        }
        .font(.system(size: 12, weight: .semibold))
        .labelStyle(.titleAndIcon)
        .lineLimit(1)
    }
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
