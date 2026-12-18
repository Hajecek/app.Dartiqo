import SwiftUI
import PhotosUI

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
    @State private var scouting = false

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
                Button { scouting = true } label: { Label("Scout", systemImage: "binoculars") }
            }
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
        .sheet(isPresented: $scouting) {
            FantasyScoutSheet().presentationDetents([.large])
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
                FantasyPlayerAvatar(name: name, category: category.rawValue, size: 46, photo: current?.photo)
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
            FantasyPlayerAvatar(name: p.name, category: p.category, size: 50, photo: p.photo)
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
                    FantasyPlayerAvatar(name: p.name, category: p.category, size: 68, photo: p.photo)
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
                        FantasyPlayerAvatar(name: name, category: p.category, size: 36, photo: c.photo)
                        Image(systemName: "arrow.right").foregroundStyle(.secondary)
                        FantasyPlayerAvatar(name: p.name, category: p.category, size: 36, photo: p.photo)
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
                FantasyPhotoCredit(photo: p.photo)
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

/// Kolo: všechna kola s mými body, výsledek vybraného kola a celá sestava s body po hráčích.
struct FantasyGameweekTab: View {
    @EnvironmentObject private var store: FantasyStore
    @State private var selectedID: Int?
    /// Načtená kola, ať je přepínání mezi nimi okamžité.
    @State private var loaded: [Int: FantasyResults] = [:]
    @State private var history: [Int: FantasyHistoryRow] = [:]
    @State private var failed = false
    @State private var detail: FantasyResults.LineupPlayer?
    @State private var share: FantasyShareRef?
    @State private var scrolled = false

    private var results: FantasyResults? { selectedID.flatMap { loaded[$0] } }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                picker
                if let r = results {
                    score(r)
                    lineup(r)
                    FantasyMissionsSection(gameweekID: r.gameweek.id)
                    top(r)
                } else if store.gameweeks.isEmpty {
                    FantasyPlaceholder(symbol: "calendar", title: "Zatím žádná kola", text: "Kola vznikají z ověřeného kalendáře PDC.").padding(.top, 30)
                } else if failed {
                    VStack(spacing: 12) {
                        Text("Kolo se nepodařilo načíst.").foregroundStyle(.secondary)
                        Button("Zkusit znovu") { Task { await load() } }.buttonStyle(.glass)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 60)
                } else {
                    VStack(spacing: 12) { FantasySkeleton(height: 150); FantasySkeleton(height: 300) }.padding(.horizontal, 16)
                }
            }
            .padding(.bottom, 40)
            .frame(maxWidth: 700)
            .frame(maxWidth: .infinity)
        }
        .scrollIndicators(.hidden)
        .onScrollGeometryChange(for: Bool.self) { $0.contentOffset.y + $0.contentInsets.top > 130 } action: { _, now in
            withAnimation(.easeInOut(duration: 0.2)) { scrolled = now }
        }
        .navigationTitle(scrolled ? scrolledTitle : "")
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
        .task {
            guard let rows = try? await store.backend?.history() else { return }
            withAnimation(.snappy) { history = Dictionary(rows.map { ($0.gameweekId, $0) }, uniquingKeysWith: { a, _ in a }) }
        }
        .onChange(of: store.gameweeks.map(\.id), initial: true) {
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

    /// Po odscrollování zůstane v liště název kola i s body.
    private var scrolledTitle: String {
        guard let r = results else { return "Kolo" }
        return [Self.shortName(r.gameweek), r.myLineup?.totalPoints.map { "\(FantasyText.points($0)) b." }].compactMap { $0 }.joined(separator: " · ")
    }

    /// Jen „Kolo N“, doplněk názvu za tečkou se vynechává.
    private static func shortName(_ gw: FantasyGameweek) -> String {
        gw.name.components(separatedBy: " · ").first ?? gw.name
    }

    // MARK: Výběr kola

    /// Moje body v kole: z načtených výsledků, jinak z historie.
    private func points(_ gw: FantasyGameweek) -> Double? {
        loaded[gw.id]?.myLineup?.totalPoints ?? history[gw.id]?.points
    }

    /// Kola jako sloupce s mými body (nejnovější vlevo); výška sloupce ukazuje, jak se kolo povedlo proti ostatním.
    private var picker: some View {
        let best = max(store.gameweeks.compactMap { points($0) }.max() ?? 1, 1)
        return ScrollViewReader { proxy in
            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    ForEach(store.gameweeks) { gw in round(gw, best: best).id(gw.id) }
                }
                .padding(.horizontal, 16)
            }
            .scrollIndicators(.hidden)
            .onChange(of: selectedID, initial: true) { old, id in
                guard let id else { return }
                withAnimation(old == id ? nil : .snappy) { proxy.scrollTo(id, anchor: .center) }
            }
        }
        .padding(.top, 2)
    }

    private func round(_ gw: FantasyGameweek, best: Double) -> some View {
        let on = selectedID == gw.id
        let pts = points(gw)
        let shape = RoundedRectangle(cornerRadius: 18, style: .continuous)
        return Button { withAnimation(.snappy) { selectedID = gw.id } } label: {
            VStack(spacing: 5) {
                VStack {
                    Spacer(minLength: 0)
                    if let pts {
                        Capsule()
                            .fill(on ? Color.black : store.clubColor)
                            .frame(width: 8, height: max(6, 26 * max(pts, 0) / best))
                    } else {
                        Image(systemName: Self.statusSymbol(gw.status))
                            .font(.footnote.weight(.bold))
                            .foregroundStyle(on ? AnyShapeStyle(.black.opacity(0.6)) : AnyShapeStyle(.secondary))
                    }
                }
                .frame(height: 26)
                Text(pts.map { FantasyText.points($0) } ?? "—")
                    .font(.system(size: 16, weight: .heavy).width(.expanded))
                    .monospacedDigit()
                    .contentTransition(.numericText())
                Text("Kolo \(gw.sequence)")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(on ? AnyShapeStyle(.black.opacity(0.65)) : AnyShapeStyle(.secondary))
            }
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .foregroundStyle(on ? .black : .white)
            .padding(.horizontal, 6)
            .padding(.vertical, 10)
            .frame(width: 68)
            .background(on ? store.clubColor : Color.white.opacity(0.07), in: shape)
        }
        .buttonStyle(FantasyPressStyle())
        .accessibilityLabel("\(gw.name), \(pts.map { "\(FantasyText.points($0)) bodů" } ?? FantasyText.gameweekStatus(gw.status))")
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    private static func statusSymbol(_ status: String) -> String {
        switch status {
        case "OPEN": "pencil"
        case "LOCKED": "lock.fill"
        case "IN_PROGRESS", "VERIFYING": "hourglass"
        case "COMPLETED": "minus"
        case "CANCELLED", "POSTPONED", "SUSPENDED": "xmark"
        default: "calendar"
        }
    }

    // MARK: Výsledek kola

    /// Název a stav kola, moje body velkým písmem, pořadí a kruh „top X %“; penalizace, karta a odměna jen když jsou.
    private func score(_ r: FantasyResults) -> some View {
        let l = r.myLineup
        let gw = r.gameweek
        // Server posílá percentil jako „top X %“ (pořadí / počet × 100)
        let topPercent: Double? = l.flatMap { l in
            if let p = l.percentile { return p }
            guard let rank = l.rank, l.participants > 0 else { return nil }
            return Double(rank) / Double(l.participants) * 100
        }
        let status = [FantasyText.gameweekStatus(gw.status), l?.totalPoints == nil ? nil : l?.pointsStatus == "FINAL" ? "finální body" : "průběžné body"]
        let more = extras(r)
        return VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(Self.shortName(gw)).font(FantasyStyle.display(22)).kerning(-0.6)
                    Text(status.compactMap { $0 }.joined(separator: " · "))
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.secondary)
                    if let first = gw.tournaments?.first {
                        let others = (gw.tournaments?.count ?? 1) - 1
                        Text(others > 0 ? "\(first.name) +\(others)" : first.name).font(.footnote).foregroundStyle(.secondary)
                    }
                    if let total = l?.totalPoints {
                        HStack(alignment: .firstTextBaseline, spacing: 5) {
                            Text(FantasyText.points(total))
                                .font(FantasyStyle.display(60))
                                .kerning(-2.5)
                                .foregroundStyle(store.clubColor)
                                .contentTransition(.numericText())
                            Text("b.").font(.title3.weight(.heavy)).foregroundStyle(.secondary)
                        }
                        .minimumScaleFactor(0.5)
                        Text(l?.rank.map { "\($0). místo z \((l?.participants ?? 0).formatted())" } ?? "Pořadí zatím není")
                            .font(.subheadline.weight(.bold))
                    }
                }
                .lineLimit(1)
                Spacer(minLength: 8)
                if l?.totalPoints != nil, let topPercent { percentileRing(topPercent) }
            }
            if let l, !l.valid {
                Label(l.invalidReason ?? "Sestava nebyla platná.", systemImage: "exclamationmark.triangle.fill")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.orange)
            }
            if !more.isEmpty {
                HStack(alignment: .top, spacing: 12) {
                    ForEach(more, id: \.label) { metric($0.value, $0.label, tint: $0.tint) }
                }
            }
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 20)
        .accessibilityElement(children: .combine)
    }

    private func extras(_ r: FantasyResults) -> [(value: String, label: String, tint: Color)] {
        var out: [(value: String, label: String, tint: Color)] = []
        if let l = r.myLineup {
            if l.transferPenalty > 0 { out.append(("−\(FantasyText.points(l.transferPenalty)) b.", "Za přestupy", .red)) }
            if let c = l.chip { out.append((store.chips.first { $0.code == c }?.name ?? c, "Taktická karta", .white)) }
            if let reward = l.reward { out.append((reward.amount.display, "Odměna", Theme.positive)) }
        }
        if r.gameweek.tournamentMultiplier != 1 { out.append(("×\(FantasyText.points(r.gameweek.tournamentMultiplier))", "Major", .white)) }
        return out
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

    // MARK: Sestava

    /// Řádek sestavy: hráč, jeho body a proč jich má tolik.
    private struct Line: Identifiable {
        var slot: String
        var name: String?
        var photo: FantasyPhoto?
        var points: Double?
        var note: String
        var captain = false
        var vice = false
        var role = false
        var muted = false
        var player: FantasyResults.LineupPlayer?
        var id: String { slot }
    }

    /// Celá pětice pod sebou s body. Dokud kolo nezačne, ukazuje se sestava, která je na něj připravená.
    @ViewBuilder private func lineup(_ r: FantasyResults) -> some View {
        let upcoming = r.gameweek.id == store.team?.gameweek?.id
        if let l = r.myLineup {
            lineupCard(l.players.map { line($0, l) }, title: "Moje sestava", hint: "Klepni na hráče pro rozpad", lineup: l)
        } else if upcoming, store.lineup.contains(where: { $0.playerId != nil }) {
            lineupCard(store.lineup.map { s in
                Line(slot: s.slot, name: s.name, photo: s.photo, note: s.incoming ? "neuložený" : "",
                     captain: s.playerId != nil && s.playerId == store.effectiveCaptain, vice: s.playerId != nil && s.playerId == store.effectiveVice)
            }, title: "Moje sestava", hint: "Body naskočí po začátku kola")
        } else {
            Label(upcoming ? "Na tohle kolo ještě nemáš vybranou sestavu." : "V tomto kole nemáš uzamčenou sestavu.", systemImage: "moon.zzz")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
                .padding(.horizontal, 20)
        }
    }

    private func line(_ p: FantasyResults.LineupPlayer, _ l: FantasyResults.Lineup) -> Line {
        let captain = p.playerId == l.effectiveCaptainPlayerId
        let idle = p.breakdown?.benched != nil ? "nenastoupil, vyčerpaná rotace" : p.played == false ? "v kole nehrál" : nil
        var notes: [String] = []
        if let idle {
            notes.append(idle)
        } else {
            if let f = p.breakdown?.captainFactor, f != 1 { notes.append("kapitán ×\(FantasyText.points(f))") }
            if let b = p.breakdown?.roleBonus, b != 0 { notes.append("role +\(FantasyText.points(b))") }
        }
        if p.isTemporary { notes.append("dočasný") }
        return Line(slot: p.slot, name: p.name, photo: p.photo, points: p.points, note: notes.joined(separator: " · "), captain: captain,
                    vice: p.isViceCaptain && !captain, role: p.role != nil, muted: idle != nil, player: p)
    }

    private func lineupCard(_ lines: [Line], title: String, hint: String, lineup l: FantasyResults.Lineup? = nil) -> some View {
        let best = max(lines.compactMap(\.points).max() ?? 1, 1)
        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text(title).font(.title3.weight(.bold))
                Spacer()
                Text(hint).font(.footnote).foregroundStyle(.secondary).lineLimit(1).minimumScaleFactor(0.7)
            }
            .padding(.horizontal, 20)
            VStack(spacing: 0) {
                ForEach(lines) { line in
                    Button { detail = line.player } label: { lineupRow(line, best: best) }
                        .buttonStyle(FantasyPressStyle())
                        .disabled(line.player == nil)
                }
                if let sum = l.flatMap({ Self.sumText($0) }) {
                    Divider().overlay(Color.white.opacity(0.12)).padding(.horizontal, 14)
                    Text(sum)
                        .font(.footnote.weight(.semibold))
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                }
            }
            .padding(.vertical, 6)
            .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 26, style: .continuous))
            .padding(.horizontal, 16)
        }
        .foregroundStyle(.white)
    }

    /// Z čeho se skládají body kola; jen když se liší od součtu bodů hráčů (přestupy, mise a úpravy).
    private static func sumText(_ l: FantasyResults.Lineup) -> String? {
        guard let players = l.playersPoints, let total = l.totalPoints, abs(total - players) >= 0.005 else { return nil }
        var text = "hráči \(FantasyText.points(players))"
        if l.transferPenalty > 0 { text += " − přestupy \(FantasyText.points(l.transferPenalty))" }
        let rest = total - players + l.transferPenalty
        if abs(rest) >= 0.005 { text += " \(rest < 0 ? "−" : "+") mise a úpravy \(FantasyText.points(abs(rest)))" }
        return text + " = \(FantasyText.points(total)) b."
    }

    private func lineupRow(_ line: Line, best: Double) -> some View {
        let color = FantasyStyle.categoryColor(line.slot)
        let cat = FantasyCategory(rawValue: line.slot)
        return HStack(spacing: 12) {
            FantasyFace(name: line.name, photo: line.photo, color: color, size: 48)
                .overlay(alignment: .topTrailing) {
                    Group {
                        if line.captain { FantasyArmband(letter: "C") } else if line.vice { FantasyArmband(letter: "V", filled: false).background(.black, in: Circle()) }
                    }
                    .offset(x: 7, y: -5)
                }
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 5) {
                    Text(line.name ?? "Volné místo").font(.body.weight(.bold)).foregroundStyle(line.name == nil ? .secondary : .primary)
                    if line.role { Image(systemName: "bolt.fill").font(.caption2).foregroundStyle(Theme.brand) }
                }
                HStack(spacing: 5) {
                    Text(cat?.name ?? line.slot).foregroundStyle(color)
                    if !line.note.isEmpty { Text(line.note).foregroundStyle(line.muted ? AnyShapeStyle(.orange) : AnyShapeStyle(.secondary)) }
                }
                .font(.footnote.weight(.semibold))
                if let pts = line.points {
                    GeometryReader { g in
                        Capsule().fill(Color.white.opacity(0.08))
                            .overlay(alignment: .leading) { Capsule().fill(color).frame(width: g.size.width * min(1, max(0, pts / best))) }
                    }
                    .frame(height: 4)
                    .padding(.top, 2)
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.75)
            Spacer(minLength: 0)
            Text(line.points.map { FantasyText.points($0) } ?? "—")
                .font(.system(size: 22, weight: .heavy).width(.expanded))
                .monospacedDigit()
                .foregroundStyle(line.points == nil ? .secondary : .primary)
                .contentTransition(.numericText())
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .frame(width: 84, alignment: .trailing)
        }
        .opacity(line.muted ? 0.6 : 1)
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel([cat?.name ?? line.slot, line.name ?? "volné místo", line.captain && !line.note.contains("kapitán") ? "kapitán" : nil, line.vice ? "vicekapitán" : nil,
                             line.note.isEmpty ? nil : line.note, line.points.map { "\(FantasyText.points($0)) bodů" }].compactMap { $0 }.joined(separator: ", "))
    }

    private func pointsSheet(_ p: FantasyResults.LineupPlayer) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 14) {
                    FantasyFace(name: p.name, photo: p.photo, color: FantasyStyle.categoryColor(p.slot), size: 62)
                    VStack(alignment: .leading, spacing: 6) {
                        FantasyCategoryTag(code: p.category, showMultiplier: true)
                        Text(p.name).font(FantasyStyle.display(20)).kerning(-0.6).foregroundStyle(.white).lineLimit(1).minimumScaleFactor(0.6)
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
                FantasyPhotoCredit(photo: p.photo)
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
                            FantasyRankBadge(rank: i + 1)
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

    private func load() async {
        guard let id = selectedID, let backend = store.backend else { return }
        failed = false
        do {
            let r = try await backend.results(id)
            guard !Task.isCancelled else { return }
            withAnimation(.snappy) { loaded[id] = r }
        } catch {
            if !Task.isCancelled && selectedID == id { failed = loaded[id] == nil }
        }
    }
}

// MARK: - Žebříčky

struct FantasyLeaderboardTab: View {
    @EnvironmentObject private var store: FantasyStore
    @State private var scope = "SEASON"
    @State private var board: FantasyLeaderboard?
    @State private var loading = false

    private static let scopes = ["SEASON", "GAMEWEEK", "MONTH", "COUNTRY"]

    private var key: String {
        switch scope {
        case "COUNTRY": store.club?.country ?? ""
        case "MONTH": store.nextGameweek?.month ?? String(Date().formatted(.iso8601.year().month()))
        case "GAMEWEEK": String(store.gameweeks.first { $0.status == "COMPLETED" }?.id ?? 0)
        default: ""
        }
    }

    private func scopeName(_ s: String) -> String {
        switch s {
        case "GAMEWEEK": "Kolo"
        case "MONTH": "Měsíc"
        case "COUNTRY": "Země"
        default: "Sezóna"
        }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                FantasyChipPicker(options: Self.scopes, selection: $scope, tint: .white.opacity(0.9), label: scopeName)
                    .padding(.top, 8)
                if let me = board?.me { myCard(me, total: board?.total ?? 0).padding(.top, 12) }
                if let b = board, !b.entries.isEmpty {
                    FantasySectionTitle(title: "Pořadí", trailing: "\(b.total.formatted()) klubů")
                    VStack(spacing: 0) {
                        ForEach(Array(b.entries.enumerated()), id: \.element.id) { i, e in
                            if i > 0 { Divider().overlay(Color.white.opacity(0.06)).padding(.leading, 60) }
                            row(e, top: b.entries.first?.points ?? 1, mine: e.club.id == store.club?.id)
                        }
                    }
                    .padding(.vertical, 4)
                    .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                    .padding(.horizontal, 16)
                } else if loading {
                    FantasySkeleton(height: 400).padding(.top, 12)
                } else {
                    FantasyPlaceholder(symbol: "list.number", title: "Žebříček je zatím prázdný", text: "Pořadí vznikne po prvním vyhodnoceném kole.")
                }
                Text("Při shodě bodů rozhoduje víc bodů bez taktických karet, potom méně placených přestupů.")
                    .font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center).padding(24)
            }
            .padding(.bottom, 30)
            .frame(maxWidth: 700)
            .frame(maxWidth: .infinity)
        }
        .scrollIndicators(.hidden)
        .task(id: scope) { await load() }
        .islandRefresh(fill: false) { await load() }
    }

    /// Moje místo v žebříčku: velké pořadí, body a posun.
    private func myCard(_ e: FantasyLeaderboard.Entry, total: Int) -> some View {
        HStack(alignment: .center, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text("MOJE POZICE · \(scopeName(scope).uppercased())")
                    .font(.caption2.weight(.heavy)).kerning(1.2).foregroundStyle(store.clubColor)
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text("\(e.rank)")
                        .font(FantasyStyle.display(44)).kerning(-1.5)
                        .foregroundStyle(LinearGradient(colors: [.white, .white.opacity(0.75)], startPoint: .top, endPoint: .bottom))
                    Text(total > 0 ? ". místo z \(total.formatted())" : ". místo").font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)
                }
                HStack(spacing: 8) {
                    FantasyMovement(value: e.movement)
                    if let best = e.bestRank { Text("nejlépe \(best).").font(.caption).foregroundStyle(.secondary) }
                }
            }
            Spacer(minLength: 8)
            VStack(alignment: .trailing, spacing: 2) {
                Text(FantasyText.points(e.points))
                    .font(.system(size: 26, weight: .heavy).width(.expanded))
                    .foregroundStyle(store.clubColor)
                    .lineLimit(1).minimumScaleFactor(0.6)
                Text("bodů").font(.caption).foregroundStyle(.secondary)
                if let g = e.lastGameweekPoints {
                    Text("kolo \(FantasyText.points(g))").font(.caption2.weight(.bold)).foregroundStyle(.secondary)
                }
            }
        }
        .padding(18)
        .background {
            LinearGradient(colors: [store.clubColor.opacity(0.26), store.clubColor.opacity(0.04)], startPoint: .topLeading, endPoint: .bottomTrailing)
                .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        }
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
        .padding(.horizontal, 16)
        .accessibilityElement(children: .combine)
    }

    private func row(_ e: FantasyLeaderboard.Entry, top: Double, mine: Bool) -> some View {
        HStack(spacing: 12) {
            FantasyRankBadge(rank: e.rank)
            FantasyEmblemBadge(code: e.club.emblem, primary: FantasyStyle.color(hex: e.club.primaryColor), secondary: FantasyStyle.color(hex: e.club.secondaryColor), size: 34, logo: e.club.logo)
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 6) {
                    Text(e.club.name).font(.subheadline.weight(.bold)).foregroundStyle(.white).lineLimit(1)
                    FantasyMovement(value: e.movement)
                }
                GeometryReader { g in
                    Capsule().fill(Color.white.opacity(0.06))
                        .overlay(alignment: .leading) {
                            Capsule().fill(mine ? store.clubColor : Color.white.opacity(0.3))
                                .frame(width: g.size.width * CGFloat(top > 0 ? max(0.03, min(1, e.points / top)) : 0))
                        }
                }
                .frame(height: 4)
            }
            Text(FantasyText.points(e.points))
                .font(.system(size: 15, weight: .heavy).width(.expanded))
                .foregroundStyle(mine ? store.clubColor : .white)
                .lineLimit(1)
                .fixedSize()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(mine ? store.clubColor.opacity(0.1) : .clear)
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
    @EnvironmentObject private var appStore: AppStore
    @State private var history: [FantasyHistoryRow] = []
    @State private var wallet: FantasyWallet?
    // Logo klubu
    @State private var logoItem: PhotosPickerItem?
    @State private var pickingLogo = false
    @State private var uploadingLogo = false
    // Dynamic Island (stejně jako profil chatu): logo se při scrollu změní v kapku a vteče do ostrůvku
    @State private var offset: CGFloat = 0
    @State private var emblemY: CGFloat = 0
    @State private var nameBottom: CGFloat = .infinity
    @State private var viewport: CGFloat = 0

    private static let emblemSize: CGFloat = 104

    var body: some View {
        let island = SocialChatIsland.rect
        let targetY = island?.midY ?? SocialChatIsland.topInset / 2
        let restY = emblemY + offset
        let travel = max(1, restY - targetY)
        let progress = min(1, max(0, offset / travel))

        ScrollView {
            VStack(spacing: 0) {
                if let club = store.club {
                    header(club)
                    level(club).padding(.top, 18)
                    stats(club).padding(.top, 10)
                    FantasyCareerSection()
                }
                if let f = store.club?.season?.finance { finance(f) }
                if !history.isEmpty { historySection }
                if let w = wallet, !w.transactions.isEmpty { walletSection(w) }
                FantasyPrivacyCard()
                Text("Virtuální rozpočet Fantasy nejde vyplatit ani koupit za skutečné peníze.")
                    .font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center).padding(24)
            }
            .padding(.bottom, 30)
            .frame(maxWidth: 700)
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
                        progress: progress,
                        stretch: max(0, -offset),
                        island: island.map { $0.offsetBy(dx: 0, dy: -originY) },
                        content: AnyView(emblem(club))
                    )
                }
                .ignoresSafeArea()
                .allowsHitTesting(false)
            }
        }
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text(store.club?.name ?? "Klub")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .opacity(Double(SocialChatIslandAvatar.smooth(SocialChatIsland.topInset + 44 - nameBottom, 0, 16)))
            }
        }
        .scrollEdgeEffectHidden(true, for: .top)
        .photosPicker(isPresented: $pickingLogo, selection: $logoItem, matching: .images, photoLibrary: .shared())
        .onChange(of: logoItem) { _, item in
            guard let item else { return }
            logoItem = nil
            Task { await uploadLogo(item) }
        }
        .task(id: store.revision) { await load() }
        .islandRefresh(fill: false) { await load() }
    }

    private func emblem(_ club: FantasyClub) -> some View {
        FantasyEmblemBadge(code: club.emblem.code, primary: FantasyStyle.color(hex: club.emblem.primaryColor),
                           secondary: FantasyStyle.color(hex: club.emblem.secondaryColor), size: Self.emblemSize, logo: club.logo)
            .shadow(color: store.clubColor.opacity(0.55), radius: 26, y: 8)
    }

    /// Velké logo (kreslí ho překryv kvůli animaci do ostrůvku), název klubu, sezóna a úprava loga.
    private func header(_ club: FantasyClub) -> some View {
        VStack(spacing: 12) {
            // Místo pro logo: jen měří polohu, logo samotné kreslí překryv
            Color.clear
                .frame(width: Self.emblemSize, height: Self.emblemSize)
                .onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).midY } action: { emblemY = $0 }
                .overlay {
                    if uploadingLogo {
                        ProgressView().tint(.white)
                            .frame(width: Self.emblemSize, height: Self.emblemSize)
                            .background(.black.opacity(0.45), in: RoundedRectangle(cornerRadius: Self.emblemSize * 0.3, style: .continuous))
                    }
                }
            VStack(spacing: 6) {
                if let season = club.season {
                    HStack(spacing: 6) {
                        Circle().fill(store.clubColor).frame(width: 7, height: 7).shadow(color: store.clubColor.opacity(0.9), radius: 4)
                        Text(season.name.uppercased())
                    }
                    .font(.caption2.weight(.heavy)).kerning(1.4).foregroundStyle(store.clubColor)
                    .modifier(SocialChatFadeUnderBar())
                }
                Text(club.name)
                    .font(FantasyStyle.display(30)).kerning(-1)
                    .foregroundStyle(LinearGradient(colors: [.white, .white.opacity(0.72)], startPoint: .top, endPoint: .bottom))
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.6)
                    .modifier(SocialChatFadeUnderBar())
                    .onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).maxY } action: { nameBottom = $0 }
                HStack(spacing: 10) {
                    if let c = club.country { Label(c, systemImage: "mappin") }
                    if let d = FantasyText.date(club.foundedAt) {
                        Label("od \(d.formatted(.dateTime.month(.abbreviated).year()))", systemImage: "calendar")
                    }
                }
                .labelStyle(FantasyCompactLabel())
                .font(.footnote)
                .foregroundStyle(.secondary)
                .modifier(SocialChatFadeUnderBar())
            }
            logoControls(club)
                .modifier(SocialChatFadeUnderBar())
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 20)
        .padding(.top, 8)
    }

    /// Nastavení vlastního loga; nové logo ostatní uvidí až po kontrole obsahu.
    @ViewBuilder
    private func logoControls(_ club: FantasyClub) -> some View {
        HStack(spacing: 8) {
            Menu {
                Button(club.logo == nil && club.logoPending != true ? "Nahrát vlastní logo" : "Vybrat nové logo", systemImage: "photo.on.rectangle") {
                    pickingLogo = true
                }
                if club.logo != nil || club.logoPending == true {
                    Button("Odebrat logo", systemImage: "trash", role: .destructive) { Task { await removeLogo() } }
                }
            } label: {
                Label(club.logo == nil ? "Vlastní logo" : "Upravit logo", systemImage: "photo")
                    .font(.footnote.weight(.semibold))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
            }
            .buttonStyle(.glass)
            .tint(.white)
            .disabled(uploadingLogo || store.backend == nil)
            if club.logoPending == true {
                Label("Čeká na schválení", systemImage: "clock")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.orange)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Color.orange.opacity(0.14), in: Capsule())
            }
        }
        .padding(.top, 4)
    }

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

    /// Úroveň manažera s kruhem postupu do další úrovně.
    private func level(_ club: FantasyClub) -> some View {
        let m = club.manager
        let span = max(1, (m.nextAt ?? m.xp) - m.currentFloor)
        let progress = m.nextAt == nil ? 1 : min(1, max(0, Double(m.xp - m.currentFloor) / Double(span)))
        return HStack(spacing: 16) {
            ZStack {
                Circle().stroke(Color.white.opacity(0.08), lineWidth: 7)
                Circle().trim(from: 0, to: progress)
                    .stroke(store.clubColor, style: StrokeStyle(lineWidth: 7, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .shadow(color: store.clubColor.opacity(0.6), radius: 6)
                VStack(spacing: -2) {
                    Text("\(m.level)").font(FantasyStyle.display(24)).foregroundStyle(.white)
                    Text("ÚROVEŇ").font(.system(size: 8, weight: .heavy)).kerning(0.8).foregroundStyle(.secondary)
                }
            }
            .frame(width: 72, height: 72)
            VStack(alignment: .leading, spacing: 4) {
                Text("MANAŽER").font(.caption2.weight(.heavy)).kerning(1.2).foregroundStyle(.secondary)
                Text(m.name).font(.headline.weight(.bold)).lineLimit(1)
                if let next = m.nextAt {
                    Text("\(m.xp) / \(next) XP · zbývá \(max(0, next - m.xp))").font(.caption).foregroundStyle(.secondary)
                } else {
                    Text("\(m.xp) XP · nejvyšší úroveň").font(.caption).foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(16)
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .padding(.horizontal, 16)
        .accessibilityElement(children: .combine)
    }

    private func stats(_ club: FantasyClub) -> some View {
        GlassEffectContainer(spacing: 10) {
            HStack(spacing: 10) {
                tile("\(club.trophies)", "Trofeje", symbol: "trophy.fill")
                tile(FantasyText.points(club.season?.totalPoints), "Body", symbol: "star.fill")
                tile(club.season?.globalRank.map { "\($0)." } ?? "—", "Pořadí", symbol: "list.number")
            }
        }
        .padding(.horizontal, 16)
    }

    private func tile(_ value: String, _ label: String, symbol: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Image(systemName: symbol).font(.caption.weight(.bold)).foregroundStyle(store.clubColor)
            Text(value)
                .font(.system(size: 20, weight: .heavy).width(.expanded))
                .lineLimit(1).minimumScaleFactor(0.6)
                .contentTransition(.numericText())
            Text(label).font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    /// Hodnota klubu a z čeho se skládá (sestava vs. hotovost) – čísla jsou ze serveru.
    private func finance(_ f: FantasyFinance) -> some View {
        let squad = max(0, f.squadSellingValue.amount)
        let cash = max(0, f.cash.amount)
        let sum = max(1, squad + cash)
        return VStack(spacing: 0) {
            FantasySectionTitle(title: "Finance")
            FantasyCard {
                VStack(alignment: .leading, spacing: 14) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("HODNOTA KLUBU").font(.caption2.weight(.heavy)).kerning(1.2).foregroundStyle(.secondary)
                        Text(f.totalAvailableValue.display)
                            .font(FantasyStyle.display(34)).kerning(-1)
                            .foregroundStyle(store.clubColor)
                            .contentTransition(.numericText())
                    }
                    GeometryReader { g in
                        HStack(spacing: 3) {
                            Capsule().fill(store.clubColor).frame(width: max(4, (g.size.width - 3) * CGFloat(squad) / CGFloat(sum)))
                            Capsule().fill(Color.white.opacity(0.35))
                        }
                    }
                    .frame(height: 8)
                    HStack {
                        legend(store.clubColor, "Sestava (prodej)", f.squadSellingValue.display)
                        Spacer()
                        legend(.white.opacity(0.35), "Hotovost", f.cash.display)
                    }
                    Divider().overlay(Color.white.opacity(0.08))
                    HStack {
                        FantasyStat(label: "Sestava (trh)", value: f.squadMarketValue.display)
                        FantasyStat(label: "Odměny", value: f.rewardsTotal?.display ?? "—", tint: Theme.positive)
                        FantasyStat(label: "Zisk z prodejů", value: f.realizedProfit?.display ?? "—")
                    }
                }
            }
        }
    }

    private func legend(_ color: Color, _ label: String, _ value: String) -> some View {
        HStack(spacing: 6) {
            Circle().fill(color).frame(width: 8, height: 8)
            VStack(alignment: .leading, spacing: 0) {
                Text(value).font(.subheadline.weight(.bold))
                Text(label).font(.caption2).foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private var historySection: some View {
        let best = history.map(\.points).max() ?? 1
        return VStack(spacing: 0) {
            FantasySectionTitle(title: "Historie kol", trailing: "\(history.count) kol")
            VStack(spacing: 0) {
                ForEach(Array(history.enumerated()), id: \.element.id) { i, h in
                    if i > 0 { Divider().overlay(Color.white.opacity(0.06)).padding(.leading, 16) }
                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 5) {
                            HStack(spacing: 6) {
                                Text(h.name.components(separatedBy: " · ").first ?? h.name).font(.subheadline.weight(.bold))
                                if h.status != "FINAL" {
                                    Text("PRŮBĚŽNĚ").font(.system(size: 9, weight: .black)).foregroundStyle(.orange)
                                }
                            }
                            Text([h.rank.map { "\($0). místo" }, h.chip.map { c in store.chips.first { $0.code == c }?.name ?? c }].compactMap { $0 }.joined(separator: " · "))
                                .font(.caption).foregroundStyle(.secondary)
                            GeometryReader { g in
                                Capsule().fill(Color.white.opacity(0.06))
                                    .overlay(alignment: .leading) {
                                        Capsule().fill(h.points == best ? store.clubColor : Color.white.opacity(0.3))
                                            .frame(width: g.size.width * CGFloat(best > 0 ? max(0.03, h.points / best) : 0))
                                    }
                            }
                            .frame(height: 4)
                        }
                        VStack(alignment: .trailing, spacing: 2) {
                            Text(FantasyText.points(h.points)).font(.system(size: 17, weight: .heavy).width(.expanded))
                            if let r = h.reward { Text("+" + r.display).font(.caption.weight(.bold)).foregroundStyle(Theme.positive) }
                        }
                        .frame(width: 92, alignment: .trailing)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 11)
                    .accessibilityElement(children: .combine)
                }
            }
            .padding(.vertical, 4)
            .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
            .padding(.horizontal, 16)
        }
    }

    private func walletSymbol(_ kind: String) -> String {
        switch kind {
        case "STARTING_CAPITAL": "banknote.fill"
        case "PURCHASE": "cart.fill"
        case "SALE": "tag.fill"
        case "REWARD", "REWARD_CORRECTION": "trophy.fill"
        default: "wrench.and.screwdriver.fill"
        }
    }

    private func walletSection(_ w: FantasyWallet) -> some View {
        VStack(spacing: 0) {
            FantasySectionTitle(title: "Účetní pohyby")
            VStack(spacing: 0) {
                ForEach(Array(w.transactions.prefix(20).enumerated()), id: \.element.id) { i, t in
                    if i > 0 { Divider().overlay(Color.white.opacity(0.06)).padding(.leading, 60) }
                    let plus = t.amount.amount >= 0
                    HStack(spacing: 12) {
                        Image(systemName: walletSymbol(t.kind))
                            .font(.footnote.weight(.bold))
                            .foregroundStyle(plus ? Theme.positive : .white.opacity(0.8))
                            .frame(width: 34, height: 34)
                            .background((plus ? Theme.positive : Color.white).opacity(0.12), in: Circle())
                        VStack(alignment: .leading, spacing: 2) {
                            Text(FantasyText.walletKind(t.kind)).font(.subheadline.weight(.bold))
                            Text(t.note ?? FantasyText.deadline(t.at)).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                        }
                        Spacer(minLength: 4)
                        VStack(alignment: .trailing, spacing: 2) {
                            Text((t.amount.amount > 0 ? "+" : "") + t.amount.display).font(.subheadline.weight(.heavy))
                                .foregroundStyle(plus ? Theme.positive : .white)
                            Text(t.balanceAfter.display).font(.caption2).foregroundStyle(.secondary)
                        }
                        .fixedSize()
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .accessibilityElement(children: .combine)
                }
            }
            .padding(.vertical, 4)
            .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
            .padding(.horizontal, 16)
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
