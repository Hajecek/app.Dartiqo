import SwiftUI

// MARK: - Přestupy

/// Přestupy: nahoře kolik jde utratit a kolik přestupů je zdarma, pod tím celá sestava jako přepínač místa
/// (při posouvání zůstává nahoře) a hráči kategorie s tím, kolik po jejich koupi zbude.
/// Plus hráče rovnou nasadí, klepnutí na řádek otevře detail. O platnosti a ceně rozhoduje server v náhledu.
struct FantasyMarketTab: View {
    @EnvironmentObject private var store: FantasyStore
    @EnvironmentObject private var appStore: AppStore
    /// Místo v sestavě: pozice Tactical Five, nebo kategorie.
    @State private var slot = ""
    @State private var positioned = false
    @State private var query = ""
    /// Při psaní do hledání zmizí rozpočet a současný hráč, ať výsledky nezakryje klávesnice.
    @State private var searching = false
    @State private var sort = ""
    @State private var filter = FantasyMarketFilter()
    @State private var filtering = false
    @State private var affordable = false
    @State private var confirmed = false
    @State private var players: [FantasyMarketPlayer] = []
    @State private var total = 0
    @State private var page = 0
    @State private var loaded: String?
    @State private var failed = false
    @State private var attempt = 0
    @State private var detail: FantasyMarketPlayer?
    @State private var scouting = false

    private var gameweekID: Int? { store.team?.gameweek?.id }
    /// Jen prohlížení: kolo není otevřené, hráče a ceny sezóny ale vidět jde.
    private var browsing: Bool { store.browsingMarket }
    private var color: Color { FantasyStyle.categoryColor(slot) }
    private var current: FantasyStore.SlotView? { store.lineup.first { $0.slot == slot } }
    /// Co je právě v seznamu; jiná hodnota znamená nové načtení od první stránky.
    private var request: String { "\(slot)|\(sort)|\(query)|\(gameweekID ?? 0)|\(filter.params.sorted { $0.key < $1.key })" }
    private var hasMore: Bool { players.count < total }

    /// Nabídka bez hráče, který už na místě je (ten má vlastní kartu), a po filtrech.
    private var offered: [FantasyMarketPlayer] {
        let limit = store.spendable(in: slot)?.amount
        return players.filter { p in
            p.playerId != current?.playerId
                && (!affordable || limit.map { p.price.amount <= $0 } ?? true)
                && (!confirmed || (p.entryStatus == "CONFIRMED" && p.rotation?.blocked != true))
        }
    }

    var body: some View {
        ScrollView {
            if gameweekID == nil, !browsing {
                FantasyPlaceholder(symbol: "lock.fill", title: "Přestupy jsou zavřené", text: "Měnit hráče jde, když je otevřené herní kolo.")
                    .padding(.top, 60)
            } else {
                LazyVStack(spacing: 10, pinnedViews: [.sectionHeaders]) {
                    if !searching {
                        if browsing { closedNote } else { FantasyTransferBudget().padding(.horizontal, 16) }
                    }
                    Section {
                        if !searching, let c = current, c.playerId != nil { currentCard(c) }
                        listHeader
                        list
                    } header: {
                        strip
                    }
                }
                .padding(.bottom, store.needsDecision ? 120 : 40)
                .frame(maxWidth: 700)
                .frame(maxWidth: .infinity)
            }
        }
        .scrollIndicators(.hidden)
        .scrollDismissesKeyboard(.immediately)
        // Plocha v barvě klubu by jinak prosvítala pod titulek a tlačítka lišty
        .toolbarBackground(Color.black, for: .navigationBar)
        .toolbarBackgroundVisibility(.visible, for: .navigationBar)
        .searchable(text: $query, isPresented: $searching, placement: WideLayout.usesColumns ? .toolbar : .navigationBarDrawer(displayMode: .always), prompt: store.isTactical ? "Hledat hráče" : "Hledat v kategorii \(FantasySlot.name(slot))")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { scouting = true } label: { Label("Scout", systemImage: "binoculars") }
                    .tint(FantasyStyle.bar)
            }
        }
        .steadySheet(isPresented: $scouting) {
            FantasyScoutSheet().presentationDetents([.large])
        }
        .steadySheet(item: $detail) { p in
            FantasyMarketPlayerSheet(player: p, slot: slot) {
                detail = nil
                pick(p)
            }
            .presentationDetents([.large])
        }
        .task(id: "\(request)|\(store.revision)|\(attempt)") {
            if !query.isEmpty { try? await Task.sleep(for: .milliseconds(300)) }
            await load(1)
        }
        .steadySheet(isPresented: $filtering) {
            FantasyMarketFilterSheet(slot: slot, filter: $filter).presentationDetents([.medium, .large])
        }
        .onChange(of: gameweekID != nil || browsing, initial: true) {
            guard !positioned, gameweekID != nil || browsing else { return }
            positioned = true
            slot = store.slots.first ?? ""
            sort = store.sorts[0].0
            // Otevře se na prvním místě, které je potřeba obsadit nebo vyměnit
            if let slot = store.lineup.first(where: { $0.playerId == nil || $0.owned?.mandatoryTransfer != nil || $0.owned?.rotation?.blocked == true })?.slot { self.slot = slot }
        }
    }

    // MARK: Sestava

    private var closedNote: some View {
        HStack(spacing: 14) {
            Image(systemName: "lock.fill").font(.title3.weight(.bold)).foregroundStyle(.secondary).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text("Přestupy jsou zavřené").font(.headline)
                Text("Hráče a ceny si můžeš prohlédnout. Měnit sestavu půjde, až se otevře další kolo.")
                    .font(.footnote).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .foregroundStyle(.white)
        .padding(16)
        .background(FantasyStyle.surface, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .padding(.horizontal, 16)
        .accessibilityElement(children: .combine)
    }

    private var strip: some View {
        FantasySlotStrip(selection: $slot) { query = "" }
            .padding(6)
            .background(Color(white: 0.09), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay { RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(Color.white.opacity(0.07), lineWidth: 1) }
            .shadow(color: .black.opacity(0.6), radius: 14, y: 6)
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
    }

    /// Kdo na místě je: za kolik se prodá, u neuložené změny jde vrátit.
    private func currentCard(_ s: FantasyStore.SlotView) -> some View {
        let before = s.incoming ? store.team?.player(in: s.slot)?.name : nil
        let info = s.owned.map { "prodáš za \($0.sellingPrice.display)" }
            ?? [s.price.map { "koupíš za \($0.display)" }, before.map { "místo \($0)" }].compactMap { $0 }.joined(separator: " ")
        return HStack(spacing: 14) {
            FantasyFace(name: s.name, photo: s.photo, color: color, size: 56)
            VStack(alignment: .leading, spacing: 2) {
                Text(s.incoming ? "NOVÝ V SESTAVĚ" : "TEĎ V SESTAVĚ").font(.caption2.weight(.heavy)).kerning(1.2).foregroundStyle(color)
                Text(s.name ?? "").font(.system(size: 18, weight: .heavy).width(.expanded)).minimumScaleFactor(0.6)
                Text(info).font(.footnote.weight(.semibold)).foregroundStyle(.secondary).minimumScaleFactor(0.8)
                if let note = FantasyTeamTab.note(s) {
                    Label(note, systemImage: "exclamationmark.triangle.fill")
                        .font(.caption.weight(.semibold)).foregroundStyle(.orange).lineLimit(2).padding(.top, 2)
                }
            }
            .lineLimit(1)
            Spacer(minLength: 0)
            if s.incoming {
                Button {
                    appStore.tapHaptic(.light)
                    withAnimation(.snappy) { store.revert(slot: s.slot) }
                } label: {
                    Image(systemName: "arrow.uturn.backward")
                        .font(.subheadline.weight(.heavy))
                        .frame(width: 44, height: 44)
                        .background(FantasyStyle.raised, in: Circle())
                }
                .buttonStyle(FantasyPressStyle())
                .accessibilityLabel("Vrátit změnu")
            }
        }
        .foregroundStyle(.white)
        .padding(14)
        .background(color.opacity(0.16), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay { RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(color.opacity(0.45), lineWidth: 1) }
        .padding(.horizontal, 16)
    }

    // MARK: Nabídka

    private var listHeader: some View {
        VStack(spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text(browsing ? "Hráči sezóny" : current?.playerId == nil ? "Vyber hráče" : "Vyměnit za")
                    .font(.title3.weight(.bold))
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                Menu {
                    Picker("Řazení", selection: $sort) {
                        ForEach(store.sorts, id: \.0) { Text($0.1).tag($0.0) }
                    }
                } label: {
                    HStack(spacing: 4) {
                        Text(store.sorts.first { $0.0 == sort }?.1 ?? "Řazení")
                        Image(systemName: "chevron.up.chevron.down").imageScale(.small)
                    }
                    .font(.subheadline.weight(.semibold))
                    .frame(minHeight: 32)
                    .contentShape(Rectangle())
                }
                .accessibilityLabel("Řazení")
            }
            HStack(spacing: 8) {
                if !browsing { toggle("Na které mám", "sterlingsign", on: $affordable) }
                toggle("Jistě hrají", "checkmark", on: $confirmed)
                Spacer(minLength: 0)
                if store.isTactical {
                    Button { filtering = true } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "slider.horizontal.3")
                            if filter.count > 0 { Text("\(filter.count)").monospacedDigit() }
                        }
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(filter.count > 0 ? .black : .white.opacity(0.85))
                        .padding(.horizontal, 12)
                        .frame(minWidth: 44, minHeight: 36)
                        .background(filter.count > 0 ? Color.white : FantasyStyle.raised, in: Capsule())
                        .contentShape(Capsule())
                    }
                    .buttonStyle(FantasyPressStyle())
                    .accessibilityLabel(filter.count > 0 ? "Filtry, zapnuto \(filter.count)" : "Filtry")
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
        .padding(.bottom, 2)
    }

    private func toggle(_ title: String, _ symbol: String, on: Binding<Bool>) -> some View {
        Button {
            appStore.tapHaptic(.light)
            withAnimation(.snappy) { on.wrappedValue.toggle() }
        } label: {
            Label(title, systemImage: symbol)
                .labelStyle(FantasyCompactLabel())
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(on.wrappedValue ? .black : .white.opacity(0.85))
                .padding(.horizontal, 14)
                .frame(height: 36)
                .background(on.wrappedValue ? Color.white : FantasyStyle.raised, in: Capsule())
                .contentShape(Capsule())
        }
        .buttonStyle(FantasyPressStyle())
        .accessibilityAddTraits(on.wrappedValue ? .isSelected : [])
    }

    @ViewBuilder private var list: some View {
        if loaded != request {
            if failed {
                VStack(spacing: 12) {
                    Text("Hráče se nepodařilo načíst.").foregroundStyle(.secondary)
                    Button("Zkusit znovu") { attempt += 1 }.buttonStyle(.glass)
                }
                .padding(.top, 40)
            } else {
                // Záporná čísla: kladná by se v líném seznamu spletla s hráči č. 1–4 a jejich řádky by zůstaly prázdné
                ForEach(-5 ..< 0, id: \.self) { _ in
                    RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Color.white.opacity(0.06)).frame(height: 80).padding(.horizontal, 16)
                }
            }
        } else {
            ForEach(offered) { row($0) }
            if hasMore {
                // Další stránka se načte, až když se k ní dojede (nebo když filtr schoval všechny načtené)
                ProgressView().frame(height: 60).task(id: players.count) { await load(page + 1) }
            } else if offered.isEmpty {
                FantasyPlaceholder(symbol: "person.slash", title: "Nikdo tu není", text: emptyText)
            }
        }
    }

    private var emptyText: String {
        if affordable || confirmed || filter.count > 0 { return "Zkus vypnout filtr." }
        if store.isTactical { return query.isEmpty ? "V tomhle kole zatím nikdo není na trhu." : "Zkus jiné jméno." }
        return query.isEmpty ? "V téhle kategorii teď nikdo další nehraje." : "Zkus jiné jméno nebo jinou kategorii."
    }

    private func row(_ p: FantasyMarketPlayer) -> some View {
        let reason = FantasyPickSheet.blocked(p)
        // Kolik po koupi zbude (záporné = nestačí rozpočet); rozhoduje náhled serveru
        let left = reason == nil && !browsing ? store.spendable(in: slot).map { FantasyMoney.estimate($0.amount - p.price.amount) } : nil
        let over = (left?.amount ?? 0) < 0
        let locked = reason != nil || store.team?.editable != true
        // Hráč ze sestavy si s tímhle místem jen vymění pozici
        let seated = store.slot(of: p.playerId) != nil
        return HStack(spacing: 0) {
            Button { detail = p } label: {
                HStack(spacing: 12) {
                    FantasyFace(name: p.name, photo: p.photo, color: color, size: 54)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(p.name).font(.body.weight(.bold)).minimumScaleFactor(0.75)
                        status(p, reason: reason)
                    }
                    Spacer(minLength: 6)
                    VStack(alignment: .trailing, spacing: 4) {
                        Text(p.price.display)
                            .font(.system(size: 17, weight: .heavy).width(.expanded))
                            .foregroundStyle(over && !seated ? .red : .white)
                        if seated {
                            Text("v sestavě").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                        } else if let left {
                            Text(over ? "chybí \(left.unsigned)" : "zbude \(left.display)")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(over ? AnyShapeStyle(.red) : AnyShapeStyle(.secondary))
                                .contentTransition(.numericText())
                        }
                    }
                    .monospacedDigit()
                    .fixedSize()
                }
                .lineLimit(1)
                .foregroundStyle(.white)
                .padding(.leading, 14)
                .frame(maxHeight: .infinity)
                .contentShape(Rectangle())
                .accessibilityElement(children: .combine)
            }
            .buttonStyle(FantasyPressStyle())
            .accessibilityHint("Otevře detail hráče")
            if browsing {
                Color.clear.frame(width: 14)
            } else {
                Button { pick(p) } label: {
                    Image(systemName: locked ? "lock.fill" : seated ? "arrow.left.arrow.right" : "plus")
                        .font(.system(size: locked ? 13 : 16, weight: .black))
                        .foregroundStyle(locked || over && !seated ? .white.opacity(0.6) : .black)
                        .frame(width: 36, height: 36)
                        .background(locked || over && !seated ? AnyShapeStyle(FantasyStyle.raised) : AnyShapeStyle(color), in: Circle())
                        .padding(.horizontal, 12)
                        .frame(maxHeight: .infinity)
                        .contentShape(Rectangle())
                }
                .buttonStyle(FantasyPressStyle())
                .disabled(locked)
                .accessibilityLabel(seated ? "Vyměnit pozici s hráčem \(p.name)" : "Nasadit \(p.name)")
            }
        }
        .frame(height: 80)
        .background(FantasyStyle.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .opacity(reason != nil ? 0.5 : 1)
        .padding(.horizontal, 16)
    }

    /// Body v kole a kolik klubů hráče má; důvod, proč nejde nasadit, má přednost.
    @ViewBuilder private func status(_ p: FantasyMarketPlayer, reason: String?) -> some View {
        if let reason {
            Text(reason).font(.footnote.weight(.semibold)).foregroundStyle(.orange)
        } else if store.isTactical {
            FantasyTacticalLine(player: p, slot: slot)
        } else {
            HStack(spacing: 8) {
                if p.entryStatus == "UNCONFIRMED" {
                    Text("Účast nejistá").foregroundStyle(.orange)
                } else {
                    Text(p.points.map { "\(FantasyText.points($0)) b." } ?? "bez bodů")
                }
                Label("\(p.selectedBy ?? 0)×", systemImage: "person.2.fill")
                    .labelStyle(FantasyCompactLabel())
                    .accessibilityLabel("vybrán \(p.selectedBy ?? 0)×")
            }
            .font(.footnote.weight(.semibold))
            .foregroundStyle(.secondary)
        }
    }

    // MARK: Akce

    private func pick(_ p: FantasyMarketPlayer) {
        let filling = current?.playerId == nil
        let place = slot
        appStore.tapHaptic(.medium)
        withAnimation(.snappy) {
            store.pick(p, slot: place)
            searching = false
        }
        // Při skládání sestavy rovnou nabídne další volné místo; u výměny zůstane, kde je
        guard filling, let next = store.lineup.first(where: { $0.playerId == nil })?.slot else { return }
        Task {
            try? await Task.sleep(for: .milliseconds(450))
            guard slot == place else { return }
            query = ""
            withAnimation(.snappy) { slot = next }
        }
    }

    private func load(_ wanted: Int) async {
        guard !Task.isCancelled, gameweekID != nil || browsing, !slot.isEmpty else { return }
        let key = request
        failed = false
        do {
            let result = try await store.candidates(slot: slot, query: query, sort: sort, filter: filter, page: wanted)
            guard !Task.isCancelled, key == request else { return }
            if wanted == 1 {
                players = result.players
                total = result.total
            } else {
                let known = Set(players.map(\.playerId))
                let fresh = result.players.filter { !known.contains($0.playerId) }
                players += fresh
                // Prázdná stránka = konec, i kdyby počet neseděl
                total = fresh.isEmpty ? players.count : result.total
            }
            page = wanted
            loaded = key
        } catch {
            guard !Task.isCancelled, key == request else { return }
            if loaded == key { total = players.count; store.error = error.localizedDescription } else { failed = true }
        }
    }
}

// MARK: - Rozpočet na přestupy

/// Kolik zbývá utratit a kolik přestupů je zdarma na ploše v barvě klubu, pod ní kdo kolik z rozpočtu zabírá.
struct FantasyTransferBudget: View {
    @EnvironmentObject private var store: FantasyStore

    var body: some View {
        let ink = FantasyStyle.ink(on: store.clubColor)
        let cash = store.budgetCash
        let over = (cash?.amount ?? 0) < 0
        let open = store.lineup.filter { $0.playerId == nil }.count
        VStack(spacing: 0) {
            HStack(alignment: .lastTextBaseline, spacing: 12) {
                VStack(alignment: .leading, spacing: -2) {
                    label(over ? "CHYBÍ V ROZPOČTU" : "MŮŽEŠ UTRATIT")
                    Text(over ? cash?.unsigned ?? "—" : cash?.display ?? "—")
                        .font(FantasyStyle.display(44)).kerning(-2)
                        .minimumScaleFactor(0.5)
                        .contentTransition(.numericText())
                        // Pevná výška, ať karta neposkočí, když se delší částka zmenší
                        .frame(height: 50)
                }
                .accessibilityElement(children: .combine)
                Spacer(minLength: 0)
                if let t = store.team?.transfers {
                    VStack(alignment: .trailing, spacing: 0) {
                        label("PŘESTUPY")
                        Text(transfers(t)).font(FantasyStyle.display(20)).kerning(-0.6).contentTransition(.numericText())
                    }
                    .fixedSize()
                    .accessibilityElement(children: .combine)
                }
            }
            .lineLimit(1)
            .foregroundStyle(ink)
            .padding(.horizontal, 18)
            .padding(.top, 14)
            .padding(.bottom, 12)
            .background { store.clubColor }
            VStack(alignment: .leading, spacing: 10) {
                FantasyBudgetBar()
                HStack {
                    Text(open == 0 ? "Sestava plná" : FantasyBudget.openText(open))
                    Spacer()
                    Text(note(cash: cash?.amount ?? 0, open: open)).foregroundStyle(.secondary)
                }
                .font(.footnote.weight(.semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 14)
        }
        .background(Color(white: 0.09))
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .animation(.snappy, value: cash?.amount)
    }

    private func label(_ text: String) -> some View {
        Text(text).font(.caption2.weight(.heavy)).kerning(1.2).opacity(0.62)
    }

    private func transfers(_ t: FantasyTeam.Transfers) -> String {
        if t.initialPhase { return "Zdarma" }
        let left = store.hasDraft ? store.preview?.preview.freeLeftAfter ?? t.freeLeft : t.freeLeft
        return "\(left) zdarma"
    }

    private func note(cash: Int, open: Int) -> String {
        if let p = store.preview?.penalty, store.hasDraft, p > 0 { return "Penalizace −\(FantasyText.points(p)) b." }
        if open > 0 { return cash > 0 ? "průměrně \(FantasyMoney.estimate(cash / open / 100_000 * 100_000).display) na hráče" : "" }
        guard let t = store.team?.transfers, !t.initialPhase else { return "" }
        return "další přestup −\(FantasyText.points(t.penaltyPerTransfer)) b."
    }
}

// MARK: - Sestava jako přepínač

/// Pět míst sestavy vedle sebe: profilovka, příjmení a cena; klepnutí vybere místo.
struct FantasySlotStrip: View {
    @Binding var selection: String
    /// Před přepnutím na jiné místo (vymaže hledání).
    var onChange: () -> Void = {}
    @EnvironmentObject private var store: FantasyStore

    var body: some View {
        HStack(spacing: 6) { ForEach(store.lineup) { chip($0) } }
    }

    private func chip(_ s: FantasyStore.SlotView) -> some View {
        let on = s.slot == selection
        let tint = FantasyStyle.categoryColor(s.slot)
        return Button {
            if !on { onChange(); withAnimation(.snappy) { selection = s.slot } }
        } label: {
            VStack(spacing: 3) {
                FantasyFace(name: s.name, photo: s.photo, color: tint, size: 38)
                    .overlay(alignment: .bottomTrailing) {
                        if store.isTactical, s.playerId != nil {
                            FantasyPositionIcon(code: s.slot, size: 9).foregroundStyle(.black).frame(width: 18, height: 18).background(tint, in: Circle()).offset(x: 4, y: 3)
                        }
                    }
                    .padding(.bottom, 2)
                Text(s.name.map { FantasyJersey.surname($0) } ?? FantasySlot.name(s.slot))
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(s.name == nil ? AnyShapeStyle(tint) : AnyShapeStyle(.white))
                Text(s.price?.display ?? "volné")
                    .font(.caption2.weight(.bold))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.65)
            // Bez pevné výšky by se text v záhlaví zbytečně zmenšoval
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 4)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity)
            .background(tint.opacity(on ? 0.26 : 0.08), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay { if on { RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(tint, lineWidth: 2) } }
        }
        .foregroundStyle(.white)
        .buttonStyle(FantasyPressStyle())
        .accessibilityLabel("\(FantasySlot.name(s.slot)): \([s.name, s.price?.display].compactMap { $0 }.joined(separator: ", "))\(s.name == nil ? "volné" : "")")
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}

// MARK: - Detail hráče na trhu

/// Detail hráče před koupí: fotka na ploše v barvě kategorie, čísla, co udělá s rozpočtem, turnaje kola a rotace.
struct FantasyMarketPlayerSheet: View {
    var player: FantasyMarketPlayer
    /// Místo, na které se hráč vybírá.
    var slot: String
    var pick: () -> Void
    @EnvironmentObject private var store: FantasyStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let p = player
        let color = FantasyStyle.categoryColor(slot)
        let reason = FantasyPickSheet.blocked(p)
        let seated = store.slot(of: p.playerId)
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    FantasyPlayerHero(name: p.name, photo: p.photo, slot: store.isTactical ? slot : p.category, country: p.country, worldRank: p.worldRank,
                                      badges: p.tactical?.badges ?? [], warning: reason)
                    if store.isTactical { FantasyPlayerNumbers(tactical: p.tactical, slot: slot, price: p.price) }
                    VStack(spacing: 14) {
                    if store.isTactical {
                        if reason == nil, seated == nil, !store.browsingMarket { swap(p, color) }
                        FantasyTacticalProfile(playerID: p.playerId, slot: slot)
                    } else { HStack(alignment: .top, spacing: 10) {
                        FantasyStat(label: "Body v kole", value: FantasyText.points(p.points))
                        FantasyStat(label: "Vybrán", value: "\(p.selectedBy ?? 0)×")
                        FantasyStat(label: "Rotace", value: p.rotation.map { "\($0.used)/\($0.max)" } ?? "—", tint: p.rotation?.blocked == true ? .orange : .white)
                    }
                    .padding(18)
                    .background(FantasyStyle.surface, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                    if reason == nil { swap(p, color) }
                    tournaments(p) }
                    FantasyPhotoCredit(photo: p.photo).padding(.top, 4)
                    }
                    .padding(.horizontal, 16)
                }
                .padding(.bottom, 24)
                .frame(maxWidth: 700)
                .frame(maxWidth: .infinity)
            }
            .scrollIndicators(.hidden)
            .ignoresSafeArea(edges: .top)
            .background(Color.black)
            .safeAreaInset(edge: .bottom) {
                Button(action: pick) {
                    Text(store.browsingMarket ? "Přestupy jsou zavřené" : reason.map { "Nejde nasadit: \($0.lowercased())" } ?? (seated == slot ? "Už je na pozici \(FantasySlot.name(slot))" : seated != nil ? "Vyměnit na pozici \(FantasySlot.name(slot))" : store.isTactical ? "\(FantasySlot.name(slot)) za \(p.price.display)" : "Nasadit za \(p.price.display)")).lineLimit(1).minimumScaleFactor(0.7)
                }
                .buttonStyle(FantasyPrimaryButtonStyle(enabled: canPick(reason) && seated != slot))
                .disabled(!canPick(reason) || seated == slot)
                .padding(.horizontal, 16)
                .padding(.top, 10)
                .padding(.bottom, 6)
                .background(Color.black)
            }
            .navigationTitle("")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { Button("Zavřít", systemImage: "xmark") { dismiss() }.tint(FantasyStyle.bar) }
            }
        }
        .environment(\.colorScheme, .dark)
    }

    private func canPick(_ reason: String?) -> Bool { reason == nil && store.team?.editable == true }

    /// Koho nahradí a kolik po koupi zbude.
    private func swap(_ p: FantasyMarketPlayer, _ color: Color) -> some View {
        let c = store.lineup.first { $0.slot == slot }
        let money = store.spendable(in: slot)
        let left = money.map { FantasyMoney.estimate($0.amount - p.price.amount) }
        let over = (left?.amount ?? 0) < 0
        return VStack(spacing: 12) {
            if let c, let name = c.name {
                line("Nahradí \(name)", c.owned.map { "+\($0.sellingPrice.display)" } ?? c.price.map { "+\($0.display)" } ?? "", tint: Theme.positive)
            }
            line("Cena v kole", "−\(p.price.display)")
            Divider().overlay(Color.white.opacity(0.08))
            HStack(alignment: .firstTextBaseline) {
                Text(over ? "Bude chybět" : "Zbude ti").font(.headline)
                Spacer()
                Text(over ? left?.unsigned ?? "—" : left?.display ?? "—")
                    .font(FantasyStyle.display(24)).kerning(-0.8)
                    .foregroundStyle(over ? .red : .white)
            }
            .accessibilityElement(children: .combine)
        }
        .padding(18)
        .background(FantasyStyle.surface, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private func line(_ title: String, _ value: String, tint: Color = .white) -> some View {
        HStack {
            Text(title).foregroundStyle(.secondary).lineLimit(1)
            Spacer(minLength: 8)
            Text(value).fontWeight(.bold).foregroundStyle(tint).monospacedDigit()
        }
        .font(.subheadline)
        .accessibilityElement(children: .combine)
    }

    private func tournaments(_ p: FantasyMarketPlayer) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Kde v kole hraje").font(.headline)
            if p.tournaments?.isEmpty != false {
                Text(FantasyText.entry(p.entryStatus)).font(.subheadline).foregroundStyle(.secondary)
            }
            ForEach(p.tournaments ?? [], id: \.tournamentId) { t in
                HStack(spacing: 12) {
                    Text(t.tournament).font(.subheadline.weight(.semibold)).lineLimit(2)
                    Spacer(minLength: 0)
                    Text(FantasyText.entryShort(t.status)).font(.caption.weight(.bold))
                        .foregroundStyle(t.status == "CONFIRMED" ? Theme.positive : .orange)
                }
                .accessibilityElement(children: .combine)
            }
            if let r = p.rotation {
                Divider().overlay(Color.white.opacity(0.08))
                Text(r.blocked ? "Za tvůj klub nastoupil \(r.used)× v posledních 10 kolech, teď odpočívá." + (r.availableFromSequence.map { " Znovu od kola \($0)." } ?? "")
                     : "Za tvůj klub nastoupil \(r.used)× v posledních 10 kolech, smí nejvýš \(r.max)×.")
                    .font(.footnote)
                    .foregroundStyle(r.blocked ? .orange : .secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(FantasyStyle.surface, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }
}
