import SwiftUI

// MARK: - Trh

/// Přestupový trh otevřeného kola: zafixované ceny kola, účast, rotace a výběrovost.
/// Výběr hráče jen přidá záměr do rozpracované sestavy; dopad na rozpočet spočítá server v náhledu.
struct FantasyMarketTab: View {
    /// Kategorie, na které se trh otevře (z hráče na scéně). Bez ní první slot, který potřebuje obsadit.
    var initialCategory: FantasyCategory? = nil
    /// Po výběru hráče (přepne na tým / zavře list).
    var onPicked: () -> Void = {}
    @EnvironmentObject private var store: FantasyStore
    @EnvironmentObject private var appStore: AppStore
    @State private var category: FantasyCategory = .superstar
    @State private var query = ""
    @State private var sort = "price_desc"
    @State private var page: FantasyMarketPage?
    @State private var loading = false
    @State private var detail: FantasyMarketPlayer?

    private var gameweekID: Int? { store.team?.gameweek?.id }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 10, pinnedViews: [.sectionHeaders]) {
                Section {
                    if gameweekID != nil { slotCard.padding(.bottom, 6) }
                    if gameweekID == nil {
                        FantasyPlaceholder(symbol: "cart", title: "Trh je zavřený", text: "Nakupovat jde, když je otevřené herní kolo.")
                    } else if let players = page?.players, !players.isEmpty {
                        HStack {
                            Text("\(page?.total ?? players.count) hráčů").font(.footnote.weight(.semibold)).foregroundStyle(.secondary)
                            Spacer()
                            Text(sortName).font(.footnote).foregroundStyle(.secondary)
                        }
                        .padding(.horizontal, 22)
                        ForEach(players) { p in
                            Button { detail = p } label: { row(p) }
                                .buttonStyle(FantasyPressStyle())
                        }
                    } else if loading {
                        ForEach(0..<6, id: \.self) { _ in FantasySkeleton(height: 78).padding(.horizontal, 16) }
                    } else {
                        FantasyPlaceholder(symbol: "magnifyingglass", title: "Nikdo neodpovídá filtru")
                    }
                } header: {
                    categories
                }
            }
            .padding(.bottom, store.hasDraft ? 120 : 40)
            .frame(maxWidth: 700)
            .frame(maxWidth: .infinity)
        }
        .scrollIndicators(.hidden)
        .scrollDismissesKeyboard(.immediately)
        .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Hledat hráče")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Picker("Řazení", selection: $sort) {
                        Label("Nejdražší", systemImage: "arrow.down").tag("price_desc")
                        Label("Nejlevnější", systemImage: "arrow.up").tag("price_asc")
                        Label("Body v kole", systemImage: "star").tag("points")
                        Label("Jméno", systemImage: "textformat").tag("name")
                    }
                } label: {
                    Label("Řazení", systemImage: "arrow.up.arrow.down")
                }
            }
        }
        .task(id: "\(category.rawValue)|\(sort)|\(query)|\(gameweekID ?? 0)|\(store.revision)") {
            try? await Task.sleep(for: .milliseconds(query.isEmpty ? 0 : 300))
            await load()
        }
        .onAppear {
            if let initialCategory { category = initialCategory; return }
            // Otevře se na první kategorii, kterou je potřeba obsadit nebo vyměnit
            if let slot = store.lineup.first(where: { $0.playerId == nil || $0.owned?.mandatoryTransfer != nil || $0.owned?.rotation?.blocked == true })?.slot,
               let c = FantasyCategory(rawValue: slot) { category = c }
        }
        .sheet(item: $detail) { p in
            FantasyMarketPlayerSheet(player: p) {
                store.pick(p)
                appStore.tapHaptic(.medium)
                store.toast = "\(p.name) v rozpracované sestavě"
                detail = nil
                onPicked()
            }
            .presentationDetents([.medium, .large])
        }
    }

    private var sortName: String {
        switch sort {
        case "price_asc": "od nejlevnějších"
        case "points": "podle bodů"
        case "name": "podle jména"
        default: "od nejdražších"
        }
    }

    // MARK: Kategorie

    /// Kategorie jako skleněné čipy v barvě kategorie; připnuté nahoře při scrollu. Prázdný slot má plus.
    private var categories: some View {
        ScrollView(.horizontal) {
            GlassEffectContainer(spacing: 8) {
                HStack(spacing: 8) {
                    ForEach(FantasyCategory.allCases) { c in
                        let on = category == c
                        let color = FantasyStyle.categoryColor(c.rawValue)
                        let empty = store.lineup.first { $0.slot == c.rawValue }?.playerId == nil
                        Button { withAnimation(.snappy) { category = c } } label: {
                            HStack(spacing: 6) {
                                if empty {
                                    Image(systemName: "plus.circle.fill").font(.caption)
                                        .foregroundStyle(on ? .black : color)
                                } else {
                                    Circle().fill(on ? Color.black : color).frame(width: 8, height: 8)
                                }
                                Text(c.name)
                                    .font(.subheadline.weight(on ? .heavy : .semibold))
                                    .foregroundStyle(on ? .black : .white.opacity(0.8))
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 9)
                            .glassEffect(on ? .regular.tint(color).interactive() : .regular.interactive(), in: Capsule())
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(on ? .isSelected : [])
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 6)
            }
        }
        .scrollIndicators(.hidden)
    }

    // MARK: Slot

    /// Kdo je teď ve slotu kategorie (a za kolik by šel prodat), vedle hotovost a přestupy zdarma.
    /// Čísla jsou ze serveru; dopad nákupu ukáže náhled po výběru.
    private var slotCard: some View {
        let current = store.lineup.first { $0.slot == category.rawValue }
        let color = FantasyStyle.categoryColor(category.rawValue)
        let cash = store.preview?.preview.cashAfter ?? store.team?.finance.cash
        let transfers = store.team?.transfers
        return HStack(spacing: 14) {
            if let name = current?.name {
                FantasyPlayerAvatar(name: name, category: category.rawValue, size: 46)
            } else {
                Circle()
                    .strokeBorder(color, style: StrokeStyle(lineWidth: 1.5, dash: [4, 3]))
                    .frame(width: 46, height: 46)
                    .overlay(Image(systemName: "plus").font(.headline.weight(.bold)).foregroundStyle(color))
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(current?.name == nil ? "VOLNÝ SLOT" : "NAHRAZUJEŠ")
                    .font(.caption2.weight(.heavy)).kerning(1.2).foregroundStyle(color)
                Text(current?.name ?? category.name)
                    .font(.headline.weight(.bold)).lineLimit(1)
                if let sell = current?.owned?.sellingPrice {
                    Text("prodej \(sell.display)").font(.caption).foregroundStyle(.secondary)
                } else {
                    Text("\(category.multiplier) bodů").font(.caption).foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 8)
            VStack(alignment: .trailing, spacing: 2) {
                Text(cash?.display ?? "—")
                    .font(.system(size: 18, weight: .heavy).width(.expanded))
                    .foregroundStyle((cash?.amount ?? 0) < 0 ? .red : .white)
                    .lineLimit(1).minimumScaleFactor(0.6)
                Text("hotovost").font(.caption).foregroundStyle(.secondary)
                if let t = transfers {
                    Text(t.initialPhase ? "přestupy zdarma" : "\(t.freeLeft)/\(t.freeTotal) zdarma")
                        .font(.caption2.weight(.bold)).foregroundStyle(store.clubColor)
                }
            }
        }
        .padding(16)
        .background {
            LinearGradient(colors: [color.opacity(0.22), .clear], startPoint: .leading, endPoint: .trailing)
                .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        }
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .padding(.horizontal, 16)
        .accessibilityElement(children: .combine)
    }

    // MARK: Hráč

    private func row(_ p: FantasyMarketPlayer) -> some View {
        let inLineup = store.lineup.contains { $0.playerId == p.playerId }
        let unavailable = p.entryStatus != "CONFIRMED" && p.entryStatus != "UNCONFIRMED"
        let color = FantasyStyle.categoryColor(p.category)
        return HStack(spacing: 12) {
            FantasyPlayerAvatar(name: p.name, category: p.category, size: 50)
            VStack(alignment: .leading, spacing: 6) {
                Text(p.name).font(.body.weight(.bold)).foregroundStyle(.white).lineLimit(1).minimumScaleFactor(0.85)
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 6) { chips(p, unavailable: unavailable) }
                    HStack(spacing: 6) { chips(p, unavailable: unavailable, compact: true) }
                }
            }
            .layoutPriority(1)
            Spacer(minLength: 4)
            VStack(alignment: .trailing, spacing: 4) {
                Text(p.price.display)
                    .font(.system(size: 15, weight: .heavy).width(.expanded))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .fixedSize()
                Text([p.country, p.points.map { "\(FantasyText.points($0)) b." }].compactMap { $0 }.joined(separator: " · "))
                    .font(.caption.weight(.bold)).foregroundStyle(.secondary).lineLimit(1).fixedSize()
            }
            Image(systemName: inLineup ? "checkmark" : "plus")
                .font(.subheadline.weight(.heavy))
                .foregroundStyle(inLineup ? .black : color)
                .frame(width: 34, height: 34)
                .glassEffect(inLineup ? .regular.tint(color) : .regular, in: Circle())
                .accessibilityLabel(inLineup ? "V sestavě" : "Vybrat")
        }
        .padding(.leading, 12)
        .padding(.trailing, 10)
        .padding(.vertical, 12)
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .opacity(unavailable ? 0.5 : 1)
        .padding(.horizontal, 16)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private func chips(_ p: FantasyMarketPlayer, unavailable: Bool, compact: Bool = false) -> some View {
        chip(FantasyText.entryShort(p.entryStatus),
             icon: p.entryStatus == "CONFIRMED" ? "checkmark" : unavailable ? "xmark" : "questionmark",
             tint: p.entryStatus == "CONFIRMED" ? Theme.positive : unavailable ? .orange : .secondary)
        if let r = p.rotation {
            chip("\(r.used)/\(r.max)", icon: "arrow.triangle.2.circlepath", tint: r.blocked ? .orange : .secondary)
        }
        if !compact { chip("\(p.selectedBy)×", icon: "person.2.fill", tint: .secondary) }
    }

    private func chip(_ text: String, icon: String, tint: Color) -> some View {
        HStack(spacing: 3) {
            Image(systemName: icon).font(.system(size: 9, weight: .heavy))
            Text(text)
        }
        .font(.system(size: 11, weight: .bold))
        .foregroundStyle(tint)
        .lineLimit(1)
        .fixedSize()
        .padding(.horizontal, 7)
        .padding(.vertical, 3)
        .background(tint.opacity(0.14), in: Capsule())
    }

    private func load() async {
        guard let id = gameweekID, let backend = store.backend else { return }
        loading = true
        defer { loading = false }
        do {
            page = try await backend.gameweekPlayers(id, category: category.rawValue, query: query, sort: sort, page: 1)
        } catch is CancellationError {
        } catch {
            store.error = error.localizedDescription
        }
    }
}

struct FantasyMarketPlayerSheet: View {
    var player: FantasyMarketPlayer
    var pick: () -> Void
    @EnvironmentObject private var store: FantasyStore

    var body: some View {
        let p = player
        let current = store.lineup.first { $0.slot == p.category }
        let inLineup = current?.playerId == p.playerId
        let color = FantasyStyle.categoryColor(p.category)
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 14) {
                    FantasyPlayerAvatar(name: p.name, category: p.category, size: 68)
                        .shadow(color: color.opacity(0.5), radius: 14, y: 4)
                    VStack(alignment: .leading, spacing: 6) {
                        FantasyCategoryTag(code: p.category, showMultiplier: true)
                        Text(p.name).font(FantasyStyle.display(24)).kerning(-0.6).foregroundStyle(.white).lineLimit(2).minimumScaleFactor(0.7)
                        if let c = p.country { Text(c).font(.footnote.weight(.semibold)).foregroundStyle(.secondary) }
                    }
                }
                HStack(spacing: 10) {
                    stat(p.price.display, "Cena v kole", tint: color)
                    stat(FantasyText.points(p.points), "Body v kole")
                    stat("\(p.selectedBy)×", "Vybrán")
                }
                VStack(alignment: .leading, spacing: 0) {
                    Text("Turnaje kola").font(.headline).padding(.bottom, 8)
                    if p.tournaments.isEmpty {
                        Text(FantasyText.entry(p.entryStatus)).font(.subheadline).foregroundStyle(.secondary)
                    }
                    ForEach(Array(p.tournaments.enumerated()), id: \.element.tournamentId) { i, t in
                        if i > 0 { Divider().overlay(Color.white.opacity(0.08)) }
                        HStack {
                            Image(systemName: "trophy").foregroundStyle(.secondary)
                            Text(t.tournament).font(.subheadline.weight(.semibold)).lineLimit(1)
                            Spacer()
                            Text(FantasyText.entry(t.status)).font(.caption.weight(.bold))
                                .foregroundStyle(t.status == "CONFIRMED" ? Theme.positive : .orange)
                        }
                        .padding(.vertical, 9)
                    }
                    if let r = p.rotation {
                        Divider().overlay(Color.white.opacity(0.08))
                        Label(r.blocked ? "Za tvůj klub už nastoupil \(r.used)× v posledních 10 kolech. Znovu od kola \(r.availableFromSequence ?? 0)." :
                                "Rotace: \(r.used) z \(r.max) nasazení v posledních 10 kolech.",
                              systemImage: "arrow.triangle.2.circlepath")
                            .font(.footnote)
                            .foregroundStyle(r.blocked ? .orange : .secondary)
                            .padding(.top, 10)
                    }
                }
                .padding(16)
                .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                if let c = current, let name = c.name, !inLineup {
                    HStack(spacing: 12) {
                        FantasyPlayerAvatar(name: name, category: p.category, size: 36)
                        Image(systemName: "arrow.right").foregroundStyle(.secondary)
                        FantasyPlayerAvatar(name: p.name, category: p.category, size: 36)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Nahradí \(name)").font(.subheadline.weight(.semibold)).lineLimit(1)
                            Text(c.owned.map { "prodej \($0.sellingPrice.display) · hotovost ukáže náhled" } ?? "hotovost a penalizaci ukáže náhled")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                }
                Button(action: pick) {
                    Label(inLineup ? "Už je v sestavě" : "Vybrat do sestavy", systemImage: inLineup ? "checkmark" : "plus")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                }
                .buttonStyle(.glassProminent)
                .tint(Theme.brand)
                .foregroundStyle(.black)
                .disabled(inLineup || store.team?.editable != true)
            }
            .padding(22)
        }
        .environment(\.colorScheme, .dark)
    }

    private func stat(_ value: String, _ label: String, tint: Color = .white) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value)
                .font(.system(size: 17, weight: .heavy).width(.expanded))
                .foregroundStyle(tint)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(label).font(.caption).foregroundStyle(.secondary).lineLimit(1)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Kolo

/// Gameweek Center: kola sezóny, moje sestava s body a rozpadem, nejlepší hráči a stav ověření.
struct FantasyGameweekTab: View {
    @EnvironmentObject private var store: FantasyStore
    @State private var selectedID: Int?
    @State private var results: FantasyResults?
    @State private var loading = false
    @State private var detail: FantasyResults.LineupPlayer?
    @State private var share: FantasyShareRef?
    @Namespace private var ns

    @State private var scrolled = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                picker
                if let r = results {
                    header(r)
                    score(r)
                    if let l = r.myLineup { lineup(l) }
                    top(r)
                } else if loading {
                    VStack(spacing: 12) { FantasySkeleton(height: 150); FantasySkeleton(height: 300) }.padding(.horizontal, 16)
                } else if store.gameweeks.isEmpty {
                    FantasyPlaceholder(symbol: "calendar", title: "Zatím žádná kola", text: "Kola vznikají z ověřeného kalendáře PDC.").padding(.top, 30)
                }
            }
            .padding(.bottom, 40)
            .frame(maxWidth: 700)
            .frame(maxWidth: .infinity)
        }
        .scrollIndicators(.hidden)
        .onScrollGeometryChange(for: Bool.self) { $0.contentOffset.y + $0.contentInsets.top > 110 } action: { _, now in
            withAnimation(.easeInOut(duration: 0.2)) { scrolled = now }
        }
        .navigationTitle(scrolled ? (results?.gameweek.name.components(separatedBy: " · ").first ?? "Kolo") : "")
        .toolbar {
            if let r = results, let l = r.myLineup, l.valid, l.totalPoints != nil {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { share = FantasyShareRef(kind: .result, gameweekID: r.gameweek.id) } label: {
                        Label("Sdílet výsledek", systemImage: "square.and.arrow.up")
                    }
                }
            }
        }
        .task(id: selectedID) { await load() }
        .onAppear {
            if selectedID == nil {
                selectedID = store.gameweeks.first(where: { ["IN_PROGRESS", "VERIFYING", "COMPLETED", "LOCKED"].contains($0.status) })?.id ?? store.gameweeks.first?.id
            }
        }
        .islandRefresh(fill: false) { await load() }
        .sheet(item: $share) { ref in
            FantasyShareSheet(ref: ref)
                .presentationDetents([.large])
        }
        .sheet(item: $detail) { p in
            pointsSheet(p)
                .presentationDetents([.medium, .large])
        }
    }

    // MARK: Výběr kola

    /// Kola jako skleněné čipy (nejnovější vlevo) se stavovou tečkou: otevřené svítí, vyhodnocené mají fajfku.
    private var picker: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal) {
                GlassEffectContainer(spacing: 8) {
                    HStack(spacing: 8) {
                        ForEach(store.gameweeks) { gw in
                            let on = selectedID == gw.id
                            Button { withAnimation(.snappy) { selectedID = gw.id } } label: {
                                HStack(spacing: 6) {
                                    statusMark(gw.status, selected: on)
                                    Text("Kolo \(gw.sequence)")
                                        .font(.subheadline.weight(on ? .heavy : .semibold))
                                        .foregroundStyle(on ? .black : .white.opacity(0.75))
                                }
                                .padding(.horizontal, 14)
                                .padding(.vertical, 9)
                                .glassEffect(on ? .regular.tint(store.clubColor).interactive() : .regular.interactive(), in: Capsule())
                            }
                            .buttonStyle(.plain)
                            .id(gw.id)
                            .accessibilityLabel(gw.name + ", " + FantasyText.gameweekStatus(gw.status))
                            .accessibilityAddTraits(on ? .isSelected : [])
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 2)
                }
            }
            .scrollIndicators(.hidden)
            .onAppear { if let id = selectedID { proxy.scrollTo(id, anchor: .center) } }
        }
        .padding(.top, 2)
    }

    @ViewBuilder
    private func statusMark(_ status: String, selected: Bool) -> some View {
        switch status {
        case "COMPLETED":
            Image(systemName: "checkmark.circle.fill").font(.caption).foregroundStyle(selected ? Color.black : Theme.positive)
        case "IN_PROGRESS", "VERIFYING", "LOCKED":
            Circle().fill(selected ? Color.black : Color.orange).frame(width: 7, height: 7)
        case "OPEN":
            Circle().fill(selected ? Color.black : store.clubColor).frame(width: 7, height: 7)
        default:
            Circle().strokeBorder(selected ? Color.black : Color.white.opacity(0.4), lineWidth: 1.5).frame(width: 7, height: 7)
        }
    }

    // MARK: Hlavička

    /// Stav ověření jako nadtitulek, název kola velkým písmem a pod tím stav, Major a turnaje kola.
    private func header(_ r: FantasyResults) -> some View {
        let gw = r.gameweek
        let verified = gw.dataVerification == "VERIFIED"
        let tint: Color = verified ? Theme.positive : (gw.dataVerification == "PROVISIONAL" ? .orange : .secondary)
        let tournaments = (gw.tournaments ?? []).map(\.name)
        return VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                Image(systemName: verified ? "checkmark.seal.fill" : "clock.arrow.circlepath")
                Text(verification(gw.dataVerification).uppercased())
                if let s = r.myLineup?.pointsStatus {
                    Text("·")
                    Text(s == "FINAL" ? "FINÁLNÍ BODY" : "PRŮBĚŽNÉ BODY")
                }
            }
            .font(.caption2.weight(.heavy))
            .kerning(1.3)
            .foregroundStyle(tint)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            Text(gw.name.components(separatedBy: " · ").first ?? gw.name)
                .font(FantasyStyle.display(30))
                .kerning(-1)
                .foregroundStyle(LinearGradient(colors: [.white, .white.opacity(0.72)], startPoint: .top, endPoint: .bottom))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            HStack(spacing: 10) {
                Label(FantasyText.gameweekStatus(gw.status), systemImage: "flag.checkered")
                if gw.tournamentMultiplier != 1 {
                    Label("Major ×\(FantasyText.points(gw.tournamentMultiplier))", systemImage: "star.fill")
                        .foregroundStyle(store.clubColor)
                }
                if let first = tournaments.first {
                    Label(tournaments.count > 1 ? "\(first) +\(tournaments.count - 1)" : first, systemImage: "trophy")
                }
            }
            .font(.footnote.weight(.semibold))
            .foregroundStyle(.secondary)
            .lineLimit(1)
        }
        .padding(.horizontal, 20)
        .accessibilityElement(children: .combine)
    }

    // MARK: Body

    /// Karta bodů: moje body v kole, pořadí a kruh s tím, do kolika procent hráčů patřím;
    /// pod tím penalizace, karta a odměna.
    private func score(_ r: FantasyResults) -> some View {
        let l = r.myLineup
        // Server posílá percentil jako „top X %“ (pořadí / počet × 100)
        let topPercent: Double? = l.flatMap { l in
            if let p = l.percentile { return p }
            guard let rank = l.rank, l.participants > 0 else { return nil }
            return Double(rank) / Double(l.participants) * 100
        }
        return VStack(alignment: .leading, spacing: 16) {
            if let l {
                HStack(alignment: .center, spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("MOJE BODY")
                            .font(.caption2.weight(.heavy))
                            .kerning(1.3)
                            .foregroundStyle(.secondary)
                        HStack(alignment: .firstTextBaseline, spacing: 5) {
                            Text(FantasyText.points(l.totalPoints))
                                .font(FantasyStyle.display(58))
                                .kerning(-2.5)
                                .lineLimit(1)
                                .minimumScaleFactor(0.5)
                                .contentTransition(.numericText())
                            Text("b.").font(.title3.weight(.heavy)).foregroundStyle(.secondary)
                        }
                        Text(l.rank.map { "\($0). z \(l.participants.formatted())" } ?? "Pořadí zatím není")
                            .font(.footnote.weight(.bold))
                            .foregroundStyle(store.clubColor)
                    }
                    Spacer(minLength: 8)
                    if let topPercent { percentileRing(topPercent) }
                }
                if !l.valid {
                    Label(l.invalidReason ?? "Sestava nebyla platná.", systemImage: "exclamationmark.triangle.fill")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.orange)
                }
                Divider().overlay(Color.white.opacity(0.1))
                HStack(spacing: 0) {
                    metric(l.transferPenalty > 0 ? "−\(FantasyText.points(l.transferPenalty))" : "0", "Penalizace",
                           tint: l.transferPenalty > 0 ? .red : .white)
                    metric(l.chip.map { c in store.chips.first { $0.code == c }?.name ?? c } ?? "—", "Karta")
                    metric(l.reward?.amount.display ?? "—", "Odměna", tint: l.reward == nil ? .white : Theme.positive)
                }
            } else {
                Label("V tomto kole jsi neměl uzamčenou sestavu.", systemImage: "moon.zzz")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
        }
        .foregroundStyle(.white)
        .padding(20)
        .background {
            LinearGradient(colors: [store.clubColor.opacity(0.22), .clear], startPoint: .topLeading, endPoint: .bottomTrailing)
                .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        }
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
        .padding(.horizontal, 16)
    }

    /// Kruh „top X %“: vyplněná část je podíl hráčů, kteří skončili za mnou.
    private func percentileRing(_ topPercent: Double) -> some View {
        let top = max(1, Int(topPercent.rounded(.up)))
        let share = 1 - min(100, max(0, topPercent)) / 100
        return ZStack {
            Circle().stroke(Color.white.opacity(0.1), lineWidth: 8)
            Circle()
                .trim(from: 0, to: max(0.02, min(1, share)))
                .stroke(store.clubColor, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .shadow(color: store.clubColor.opacity(0.6), radius: 6)
            VStack(spacing: -2) {
                Text("TOP").font(.system(size: 9, weight: .heavy)).kerning(1).foregroundStyle(.secondary)
                Text("\(top) %").font(.system(size: 17, weight: .heavy).width(.expanded)).minimumScaleFactor(0.6)
            }
        }
        .frame(width: 84, height: 84)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Mezi nejlepšími \(top) procenty")
    }

    private func metric(_ value: String, _ label: String, tint: Color = .white) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value)
                .font(.system(size: 17, weight: .heavy).width(.expanded))
                .monospacedDigit()
                .foregroundStyle(tint)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
            Text(label).font(.caption).foregroundStyle(.secondary).lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    private func sectionTitle(_ title: String, trailing: String? = nil) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title).font(.title3.weight(.bold))
            Spacer()
            if let trailing { Text(trailing).font(.footnote).foregroundStyle(.secondary) }
        }
        .padding(.horizontal, 20)
        .padding(.top, 6)
    }

    private func verification(_ s: String) -> String {
        switch s {
        case "VERIFIED": "Výsledky ověřené"
        case "PROVISIONAL": "Čeká se na ověření výsledků"
        default: "Výsledky zatím nejsou"
        }
    }

    private func lineup(_ l: FantasyResults.Lineup) -> some View {
        let slots = l.players.map { p in
            FantasyStageSlot(slot: p.slot, playerId: p.playerId, name: p.name, value: p.points.map { FantasyText.points($0) } ?? "—",
                             valueHighlight: p.playerId == l.effectiveCaptainPlayerId,
                             captain: p.playerId == l.effectiveCaptainPlayerId,
                             vice: p.isViceCaptain && p.playerId != l.effectiveCaptainPlayerId,
                             role: p.role != nil, warning: p.breakdown?.benched != nil,
                             faded: p.played == false)
        }
        return VStack(alignment: .leading, spacing: 12) {
            sectionTitle("Moje sestava", trailing: "klepni pro rozpad")
            FantasyStage(slots: slots, editable: false, accent: store.clubColor) { s in
                detail = l.players.first { $0.slot == s.slot }
            }
        }
    }

    private func pointsSheet(_ p: FantasyResults.LineupPlayer) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 14) {
                    FantasyPlayerAvatar(name: p.name, category: p.category, size: 58)
                    VStack(alignment: .leading, spacing: 6) {
                        FantasyCategoryTag(code: p.category, showMultiplier: true)
                        Text(p.name).font(FantasyStyle.display(22)).kerning(-0.6).foregroundStyle(.white)
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 0) {
                        Text(FantasyText.points(p.points)).font(FantasyStyle.display(34)).foregroundStyle(Theme.brand)
                        Text("bodů").font(.system(size: 12, weight: .bold)).foregroundStyle(FantasyStyle.dim)
                    }
                }
                if p.breakdown?.benched != nil {
                    Label("Nenastoupil – vyčerpaná rotace", systemImage: "arrow.triangle.2.circlepath").font(.system(size: 14, weight: .semibold)).foregroundStyle(.orange)
                } else if p.played == false {
                    Label("V kole nehrál", systemImage: "moon.zzz.fill").font(.system(size: 14, weight: .semibold)).foregroundStyle(FantasyStyle.dim)
                }
                if p.isTemporary { Label("Dočasný hráč (Money Boost)", systemImage: "bolt.fill").font(.system(size: 13, weight: .bold)).foregroundStyle(Theme.brand) }
                if let b = p.breakdown {
                    breakdown(b)
                        .padding(16)
                        .background(FantasyStyle.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                } else {
                    Text("Rozpad bodů zatím není – čeká se na výsledky.").font(.system(size: 14)).foregroundStyle(FantasyStyle.dim)
                }
            }
            .padding(22)
        }
        .environment(\.colorScheme, .dark)
    }

    private func breakdown(_ b: FantasyBreakdown) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach((b.events ?? [:]).sorted { $0.key < $1.key }, id: \.key) { k, v in
                line(FantasyText.event(k), FantasyText.points(v))
            }
            Divider().overlay(FantasyStyle.line)
            line("Základ", FantasyText.points(b.base))
            if let r = b.roleBonus, r != 0 { line("Taktická role", "+" + FantasyText.points(r)) }
            if let m = b.categoryMultiplier { line("Kategorie", "×" + FantasyText.points(m)) }
            if let c = b.captainFactor, c != 1 { line("Kapitán", "×" + FantasyText.points(c)) }
            if let x = b.chipExtra, x != 0 { line("Karta", "+" + FantasyText.points(x)) }
            if let t = b.tournamentMultiplier, t != 1 { line("Major", "×" + FantasyText.points(t)) }
        }
        .font(.system(size: 13))
        .padding(.top, 4)
    }

    private func line(_ a: String, _ b: String) -> some View {
        HStack {
            Text(a).foregroundStyle(FantasyStyle.dim)
            Spacer()
            Text(b).foregroundStyle(.white).fontWeight(.bold)
        }
    }

    /// Nejlepší hráči kola: medaile pro první tři, sloupec bodů vůči nejlepšímu a značka hráčů z mé sestavy.
    @ViewBuilder
    private func top(_ r: FantasyResults) -> some View {
        if !r.topPlayers.isEmpty {
            let players = Array(r.topPlayers.prefix(10))
            let best = max(players.map(\.points).max() ?? 1, 1)
            let mine = Set(r.myLineup?.players.map(\.playerId) ?? [])
            VStack(alignment: .leading, spacing: 12) {
                sectionTitle("Nejlepší hráči kola")
                VStack(spacing: 0) {
                    ForEach(Array(players.enumerated()), id: \.element.id) { i, p in
                        HStack(spacing: 12) {
                            rankBadge(i + 1)
                            VStack(alignment: .leading, spacing: 5) {
                                HStack(spacing: 6) {
                                    Text(p.name).font(.subheadline.weight(.semibold)).lineLimit(1)
                                    if mine.contains(p.playerId) {
                                        Text("MŮJ")
                                            .font(.system(size: 9, weight: .heavy))
                                            .foregroundStyle(.black)
                                            .padding(.horizontal, 5)
                                            .padding(.vertical, 2)
                                            .background(store.clubColor, in: Capsule())
                                    }
                                    if p.dataStatus != "VERIFIED" {
                                        Image(systemName: "clock").font(.caption2).foregroundStyle(.orange)
                                    }
                                }
                                GeometryReader { g in
                                    Capsule().fill(Color.white.opacity(0.08))
                                        .overlay(alignment: .leading) {
                                            Capsule()
                                                .fill(i == 0 ? AnyShapeStyle(store.clubColor) : AnyShapeStyle(Color.white.opacity(0.35)))
                                                .frame(width: g.size.width * max(0.04, p.points / best))
                                        }
                                }
                                .frame(height: 4)
                            }
                            VStack(alignment: .trailing, spacing: 0) {
                                Text(FantasyText.points(p.points)).font(.body.weight(.heavy)).monospacedDigit()
                                Text("\(p.matchesPlayed) záp.").font(.caption2).foregroundStyle(.secondary)
                            }
                            .frame(minWidth: 52, alignment: .trailing)
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 11)
                        .accessibilityElement(children: .combine)
                        if i < players.count - 1 {
                            Divider().overlay(Color.white.opacity(0.08)).padding(.leading, 58)
                        }
                    }
                }
                .padding(.vertical, 4)
                .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                .padding(.horizontal, 16)
            }
        }
    }

    private func rankBadge(_ n: Int) -> some View {
        let medal: Color? = switch n {
        case 1: Color(red: 1.0, green: 0.80, blue: 0.25)
        case 2: Color(white: 0.78)
        case 3: Color(red: 0.85, green: 0.55, blue: 0.32)
        default: nil
        }
        return Text("\(n)")
            .font(.system(size: 13, weight: .heavy).width(.expanded))
            .foregroundStyle(medal == nil ? Color.secondary : Color.black)
            .frame(width: 30, height: 30)
            .background {
                if let medal {
                    Circle().fill(LinearGradient(colors: [medal, medal.opacity(0.65)], startPoint: .top, endPoint: .bottom))
                } else {
                    Circle().fill(Color.white.opacity(0.06))
                }
            }
    }

    private func load() async {
        guard let id = selectedID, let backend = store.backend else { return }
        loading = true
        defer { loading = false }
        results = try? await backend.results(id)
    }
}

// MARK: - Žebříčky

struct FantasyLeaderboardTab: View {
    @EnvironmentObject private var store: FantasyStore
    @State private var scope = "SEASON"
    @State private var board: FantasyLeaderboard?
    @State private var loading = false

    private var key: String {
        switch scope {
        case "COUNTRY": store.club?.country ?? ""
        case "MONTH": store.nextGameweek?.month ?? String(Date().formatted(.iso8601.year().month()))
        case "GAMEWEEK": String(store.gameweeks.first { $0.status == "COMPLETED" }?.id ?? 0)
        default: ""
        }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                Picker("Žebříček", selection: $scope) {
                    Text("Sezóna").tag("SEASON")
                    Text("Kolo").tag("GAMEWEEK")
                    Text("Měsíc").tag("MONTH")
                    Text("Země").tag("COUNTRY")
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 20)
                .padding(.vertical, 8)
                if let me = board?.me { row(me, highlight: true).padding(.horizontal, 20).padding(.bottom, 10) }
                if let b = board, !b.entries.isEmpty {
                    VStack(spacing: 0) {
                        ForEach(b.entries) { e in row(e, highlight: e.club.id == store.club?.id) }
                    }
                    .background(FantasyStyle.surface, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                    .padding(.horizontal, 20)
                    Text("\(b.total) klubů").font(.system(size: 12)).foregroundStyle(FantasyStyle.dim).padding(.top, 10)
                } else if loading {
                    FantasySkeleton(height: 400)
                } else {
                    FantasyPlaceholder(symbol: "list.number", title: "Žebříček je zatím prázdný", text: "Pořadí vznikne po prvním vyhodnoceném kole.")
                }
                Text("Při shodě bodů rozhoduje víc bodů bez taktických karet, potom méně placených přestupů.")
                    .font(.system(size: 12)).foregroundStyle(FantasyStyle.dim).multilineTextAlignment(.center).padding(24)
            }
            .padding(.bottom, 30)
            .frame(maxWidth: 700)
            .frame(maxWidth: .infinity)
        }
        .scrollIndicators(.hidden)
        .task(id: scope) { await load() }
        .islandRefresh(fill: false) { await load() }
    }

    private func row(_ e: FantasyLeaderboard.Entry, highlight: Bool) -> some View {
        HStack(spacing: 12) {
            Text("\(e.rank)")
                .font(.system(size: 16, weight: .heavy).width(.expanded))
                .foregroundStyle(highlight ? .black : .white)
                .frame(width: 44, alignment: .leading)
            FantasyEmblemBadge(code: e.club.emblem, primary: FantasyStyle.color(hex: e.club.primaryColor), secondary: FantasyStyle.color(hex: e.club.secondaryColor), size: 34)
            VStack(alignment: .leading, spacing: 2) {
                Text(e.club.name).font(.system(size: 15, weight: .heavy)).foregroundStyle(highlight ? .black : .white).lineLimit(1)
                if let m = e.movement, m != 0 {
                    Label("\(abs(m))", systemImage: m > 0 ? "arrowtriangle.up.fill" : "arrowtriangle.down.fill")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(highlight ? .black.opacity(0.6) : (m > 0 ? Theme.positive : .red))
                }
            }
            Spacer()
            Text(FantasyText.points(e.points)).font(.system(size: 16, weight: .heavy).width(.expanded)).foregroundStyle(highlight ? .black : .white)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(highlight ? Theme.brand : Color.clear, in: RoundedRectangle(cornerRadius: highlight ? 20 : 0, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    private func load() async {
        guard let backend = store.backend else { return }
        loading = true
        defer { loading = false }
        board = try? await backend.leaderboard(scope: scope, key: key, page: 1)
    }
}

// MARK: - Klub

/// Profil klubu: emblém, úroveň a XP, trofeje, finance, historie kol a účetní pohyby.
struct FantasyClubTab: View {
    @EnvironmentObject private var store: FantasyStore
    @State private var history: [FantasyHistoryRow] = []
    @State private var wallet: FantasyWallet?

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                if let club = store.club { profile(club) }
                if let f = store.club?.season?.finance { finance(f) }
                if !history.isEmpty { historySection }
                if let w = wallet, !w.transactions.isEmpty { walletSection(w) }
                FantasyPrivacyCard()
                Text("Virtuální rozpočet Fantasy nejde vyplatit ani koupit za skutečné peníze.")
                    .font(.system(size: 12)).foregroundStyle(FantasyStyle.dim).multilineTextAlignment(.center).padding(24)
            }
            .padding(.bottom, 30)
            .frame(maxWidth: 700)
            .frame(maxWidth: .infinity)
        }
        .scrollIndicators(.hidden)
        .task(id: store.revision) { await load() }
        .islandRefresh(fill: false) { await load() }
    }

    private func profile(_ club: FantasyClub) -> some View {
        VStack(spacing: 14) {
            FantasyEmblemBadge(code: club.emblem.code, primary: FantasyStyle.color(hex: club.emblem.primaryColor), secondary: FantasyStyle.color(hex: club.emblem.secondaryColor), size: 92)
            Text(club.name).font(FantasyStyle.display(28)).kerning(-0.8).foregroundStyle(.white).multilineTextAlignment(.center)
            Text("Založen \(FantasyText.date(club.foundedAt)?.formatted(date: .long, time: .omitted) ?? "")")
                .font(.system(size: 13)).foregroundStyle(FantasyStyle.dim)
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("Úroveň \(club.manager.level) · \(club.manager.name)").font(.system(size: 14, weight: .heavy)).foregroundStyle(.white)
                    Spacer()
                    Text("\(club.manager.xp) XP").font(.system(size: 13, weight: .bold)).foregroundStyle(Theme.brand)
                }
                if let next = club.manager.nextAt {
                    ProgressView(value: Double(club.manager.xp - club.manager.currentFloor), total: Double(max(1, next - club.manager.currentFloor)))
                        .tint(Theme.brand)
                }
            }
            .padding(16)
            .background(FantasyStyle.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            HStack {
                FantasyStat(label: "Trofeje", value: "\(club.trophies)")
                FantasyStat(label: "Body", value: FantasyText.points(club.season?.totalPoints))
                FantasyStat(label: "Hodnota", value: club.season?.finance.totalAvailableValue.display ?? "—")
            }
            .padding(16)
            .background(FantasyStyle.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
        .padding(.horizontal, 20)
        .padding(.top, 10)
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

    private var historySection: some View {
        VStack(spacing: 0) {
            FantasySectionTitle(title: "Historie kol")
            FantasyCard(padding: 4) {
                VStack(spacing: 0) {
                    ForEach(history) { h in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(h.name).font(.system(size: 15, weight: .heavy)).foregroundStyle(.white)
                                Text([h.rank.map { "\($0). místo" }, h.chip.map { c in store.chips.first { $0.code == c }?.name ?? c }, h.status == "FINAL" ? nil : "průběžně"].compactMap { $0 }.joined(separator: " · "))
                                    .font(.system(size: 12)).foregroundStyle(FantasyStyle.dim)
                            }
                            Spacer()
                            VStack(alignment: .trailing, spacing: 2) {
                                Text(FantasyText.points(h.points)).font(.system(size: 17, weight: .heavy).width(.expanded)).foregroundStyle(.white)
                                if let r = h.reward { Text("+" + r.display).font(.system(size: 12, weight: .bold)).foregroundStyle(Theme.positive) }
                            }
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 11)
                    }
                }
            }
        }
    }

    private func walletSection(_ w: FantasyWallet) -> some View {
        VStack(spacing: 0) {
            FantasySectionTitle(title: "Účetní pohyby")
            FantasyCard(padding: 4) {
                VStack(spacing: 0) {
                    ForEach(w.transactions.prefix(20)) { t in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(FantasyText.walletKind(t.kind)).font(.system(size: 14, weight: .bold)).foregroundStyle(.white)
                                Text(t.note ?? FantasyText.deadline(t.at)).font(.system(size: 12)).foregroundStyle(FantasyStyle.dim).lineLimit(1)
                            }
                            Spacer()
                            VStack(alignment: .trailing, spacing: 2) {
                                Text((t.amount.amount > 0 ? "+" : "") + t.amount.display).font(.system(size: 14, weight: .heavy)).foregroundStyle(t.amount.amount >= 0 ? Theme.positive : .white)
                                Text(t.balanceAfter.display).font(.system(size: 11)).foregroundStyle(FantasyStyle.dim)
                            }
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                    }
                }
            }
        }
    }

    private func load() async {
        guard let backend = store.backend else { return }
        async let h = try? backend.history()
        async let w = try? backend.wallet()
        history = await h ?? []
        wallet = await w
    }
}

/// Ikona a text těsně u sebe (řádky trhu).
struct FantasyCompactLabel: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 3) {
            configuration.icon.imageScale(.small)
            configuration.title
        }
    }
}
