import SwiftUI

// Fáze 9: Scout, mise kola, Manager XP a vitrína trofejí, Hall of Fame, divize, Head-to-Head,
// Premier League Fantasy. Všechno, co se počítá (indikátory, XP, body, pořadí), dodává server.

// MARK: - Scout

struct FantasyScoutSheet: View {
    @EnvironmentObject private var store: FantasyStore
    @Environment(\.dismiss) private var dismiss
    @State private var indicator: FantasyScoutIndicator?
    @State private var sort = "points"
    @State private var query = ""
    @State private var page: FantasyScoutPage?
    @State private var loading = false
    @State private var failed: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 10) {
                    indicators
                    if let next = page?.nextGameweek {
                        Text("Účast a rotace pro \(next.name)")
                            .font(.footnote).foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 22)
                    }
                    if let items = page?.items, !items.isEmpty {
                        ForEach(items) { p in
                            NavigationLink(value: p.id) { FantasyScoutRow(player: p) }
                                .buttonStyle(FantasyPressStyle())
                        }
                    } else if loading {
                        ForEach(0..<6, id: \.self) { _ in FantasySkeleton(height: 92).padding(.horizontal, 16) }
                    } else if let failed {
                        FantasyPlaceholder(symbol: "exclamationmark.triangle", title: "Scout se nenačetl", text: failed)
                    } else {
                        FantasyPlaceholder(symbol: "binoculars", title: "Nikdo neodpovídá filtru",
                                           text: "Ukazatele vznikají z ověřených výsledků a uzamčených sestav. Bez dat se nic nedomýšlí.")
                    }
                    Text("Ukazatele jsou jen nápověda. O sestavě rozhoduješ ty a ceny, rotaci i body počítá server.")
                        .font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center).padding(24)
                }
                .padding(.bottom, 30)
                .frame(maxWidth: 700)
                .frame(maxWidth: .infinity)
            }
            .scrollIndicators(.hidden)
            .background(FantasyBackdrop())
            .navigationTitle("Scout")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Hledat hráče")
            .navigationDestination(for: Int.self) { FantasyScoutDetailView(playerID: $0) }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { dismiss() } label: { Label("Zavřít", systemImage: "xmark") }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Picker("Řazení", selection: $sort) {
                            Label("Body v sezóně", systemImage: "star").tag("points")
                            Label("Forma", systemImage: "flame").tag("form")
                            Label("Body za £1M", systemImage: "sterlingsign").tag("value")
                            Label("Vlastnictví", systemImage: "person.3").tag("ownership")
                            Label("Cena", systemImage: "tag").tag("price")
                        }
                    } label: { Label("Řazení", systemImage: "arrow.up.arrow.down") }
                }
            }
            .task(id: "\(indicator?.rawValue ?? "")|\(sort)|\(query)") {
                try? await Task.sleep(for: .milliseconds(query.isEmpty ? 0 : 300))
                await load()
            }
        }
    }

    private var indicators: some View {
        ScrollView(.horizontal) {
            GlassEffectContainer(spacing: 8) {
                HStack(spacing: 8) {
                    chip(nil, "Všichni", "person.crop.rectangle.stack", count: nil)
                    ForEach(FantasyScoutIndicator.allCases) { i in
                        chip(i, i.name, i.symbol, count: page?.indicators.first { $0.code == i.rawValue }?.count)
                    }
                }
                .padding(.horizontal, 16).padding(.vertical, 4)
            }
        }
        .scrollIndicators(.hidden)
    }

    private func chip(_ value: FantasyScoutIndicator?, _ title: String, _ symbol: String, count: Int?) -> some View {
        let on = indicator == value
        return Button { withAnimation(.snappy) { indicator = value } } label: {
            HStack(spacing: 6) {
                Image(systemName: symbol).font(.caption.weight(.bold))
                Text(title).font(.subheadline.weight(on ? .heavy : .semibold))
                if let count, count > 0 { Text("\(count)").font(.caption.weight(.heavy)).opacity(0.6) }
            }
            .foregroundStyle(on ? .black : .white.opacity(0.8))
            .padding(.horizontal, 14).padding(.vertical, 9)
            .glassEffect(on ? .regular.tint(store.clubColor).interactive() : .regular.interactive(), in: Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    private func load() async {
        guard let backend = store.backend else { return }
        loading = true
        defer { loading = false }
        do {
            page = try await backend.scout(indicator: indicator?.rawValue, category: nil, query: query, sort: sort, page: 1)
            failed = nil
        } catch {
            failed = error.localizedDescription
        }
    }
}

/// Štítek ukazatele Scoutu.
struct FantasyIndicatorTag: View {
    var indicator: FantasyScoutIndicator
    var tint: Color

    var body: some View {
        Label(indicator.name, systemImage: indicator.symbol)
            .font(.system(size: 10, weight: .heavy))
            .labelStyle(FantasyCompactLabel())
            .foregroundStyle(indicator.isWarning ? .orange : tint)
            .padding(.horizontal, 7).padding(.vertical, 3)
            .background((indicator.isWarning ? Color.orange : tint).opacity(0.14), in: Capsule())
            .fixedSize()
    }
}

struct FantasyScoutRow: View {
    var player: FantasyScoutPlayer
    @EnvironmentObject private var store: FantasyStore

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                FantasyPlayerAvatar(name: player.name, category: player.category, size: 44)
                VStack(alignment: .leading, spacing: 3) {
                    Text(player.name).font(.system(size: 16, weight: .heavy)).foregroundStyle(.white).lineLimit(1)
                    HStack(spacing: 6) {
                        FantasyCategoryTag(code: player.category)
                        if let r = player.worldRank { Text("#\(r)").font(.caption.weight(.bold)).foregroundStyle(.secondary).fixedSize() }
                        if let c = player.country { Text(c).font(.caption.weight(.bold)).foregroundStyle(.secondary).fixedSize() }
                    }
                }
                Spacer(minLength: 0)
                VStack(alignment: .trailing, spacing: 2) {
                    Text(player.price.display).font(.system(size: 16, weight: .heavy).width(.expanded)).foregroundStyle(.white)
                    if let c = player.priceChange, c.amount != 0 {
                        Text((c.amount > 0 ? "+" : "") + c.display).font(.caption.weight(.bold)).foregroundStyle(c.amount > 0 ? Theme.positive : .red)
                    }
                }
            }
            HStack(spacing: 0) {
                metric("Body", FantasyText.points(player.seasonPoints))
                metric("Forma", player.form.map { String(format: "%+.0f", $0) } ?? "—")
                metric("Na £1M", player.pointsPerMillion.map { String(format: "%.1f", $0) } ?? "—")
                metric("Vlastní", player.ownershipPct.map { String(format: "%.0f %%", $0) } ?? "—")
                if let r = player.rotation { metric("Rotace", "\(r.remaining)/\(r.max)") }
            }
            if !player.indicatorList.isEmpty {
                ScrollView(.horizontal) {
                    HStack(spacing: 6) { ForEach(player.indicatorList) { FantasyIndicatorTag(indicator: $0, tint: store.clubColor) } }
                }
                .scrollIndicators(.hidden)
            }
            if let results = player.lastResults, !results.isEmpty {
                HStack(spacing: 4) {
                    Text("FORMA").font(.system(size: 9, weight: .heavy)).kerning(0.8).foregroundStyle(FantasyStyle.dim)
                    ForEach(results) { r in
                        Text(r.won ? "V" : "P")
                            .font(.system(size: 10, weight: .black))
                            .foregroundStyle(r.won ? .black : .white)
                            .frame(width: 18, height: 18)
                            .background(r.won ? Theme.positive : Color.white.opacity(0.16), in: RoundedRectangle(cornerRadius: 5, style: .continuous))
                            .accessibilityLabel(r.won ? "výhra" : "prohra")
                    }
                }
            }
        }
        .padding(14)
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .padding(.horizontal, 16)
        .accessibilityElement(children: .combine)
    }

    private func metric(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(label.uppercased()).font(.system(size: 9, weight: .bold)).kerning(0.6).foregroundStyle(FantasyStyle.dim)
            Text(value).font(.system(size: 14, weight: .heavy).width(.expanded)).foregroundStyle(.white).lineLimit(1).minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct FantasyScoutDetailView: View {
    var playerID: Int
    @EnvironmentObject private var store: FantasyStore
    @State private var detail: FantasyScoutDetail?
    @State private var failed: String?

    var body: some View {
        ScrollView {
            if let d = detail {
                VStack(spacing: 0) {
                    header(d)
                    FantasySectionTitle(title: "Statistiky", trailing: d.stats.matches > 0 ? "\(d.stats.matches) ověřených zápasů" : nil)
                    FantasyCard {
                        VStack(spacing: 14) {
                            HStack {
                                FantasyStat(label: "Průměr", value: d.stats.average.map { String(format: "%.1f", $0) } ?? "—")
                                FantasyStat(label: "Výhry", value: d.stats.winRate.map { String(format: "%.0f %%", $0) } ?? "—")
                                FantasyStat(label: "180", value: d.stats.maximums180.map(String.init) ?? "—")
                            }
                            HStack {
                                FantasyStat(label: "Checkouty 100+", value: d.stats.checkouts100Plus.map(String.init) ?? "—")
                                FantasyStat(label: "Nejvyšší", value: d.stats.highestCheckout.map(String.init) ?? "—")
                                FantasyStat(label: "Zavírání", value: d.stats.checkoutPct.map { String(format: "%.0f %%", $0) } ?? "—")
                            }
                            if d.stats.matchesWithStats < d.stats.matches {
                                Text("Podrobné statistiky má \(d.stats.matchesWithStats) z \(d.stats.matches) zápasů – chybějící se nedomýšlejí.")
                                    .font(.caption).foregroundStyle(.secondary).frame(maxWidth: .infinity, alignment: .leading)
                            }
                        }
                    }
                    FantasySectionTitle(title: "Doporučená role")
                    FantasyCard {
                        HStack(spacing: 12) {
                            Image(systemName: "wand.and.stars").font(.title3.weight(.bold)).foregroundStyle(store.clubColor)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(FantasyScoutText.role(d.recommendedRole.code)).font(.headline.weight(.bold))
                                Text(d.recommendedRole.reason).font(.footnote).foregroundStyle(.secondary)
                            }
                        }
                    }
                    if !d.pointsHistory.isEmpty {
                        FantasySectionTitle(title: "Body po kolech", trailing: FantasyText.points(d.seasonPoints) + " celkem")
                        bars(d.pointsHistory)
                    }
                    if !d.lastResults.isEmpty {
                        FantasySectionTitle(title: "Poslední výsledky")
                        VStack(spacing: 0) {
                            ForEach(d.lastResults) { r in
                                HStack(spacing: 10) {
                                    Text(r.won ? "V" : "P").font(.system(size: 12, weight: .black)).foregroundStyle(r.won ? .black : .white)
                                        .frame(width: 24, height: 24).background(r.won ? Theme.positive : Color.white.opacity(0.16), in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                                    VStack(alignment: .leading, spacing: 1) {
                                        Text("vs \(r.opponent ?? "—")").font(.subheadline.weight(.bold))
                                        Text([r.tournament, r.round].compactMap { $0 }.joined(separator: " · ")).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                                    }
                                    Spacer()
                                    Text(r.score).font(.system(size: 15, weight: .heavy).width(.expanded))
                                }
                                .padding(.horizontal, 14).padding(.vertical, 10)
                            }
                        }
                        .background(FantasyStyle.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                        .padding(.horizontal, 16)
                    }
                    if !d.priceHistory.isEmpty {
                        FantasySectionTitle(title: "Vývoj ceny")
                        FantasyCard {
                            VStack(spacing: 8) {
                                ForEach(Array(d.priceHistory.suffix(6).reversed().enumerated()), id: \.offset) { _, p in
                                    HStack {
                                        Text(FantasyText.date(p.at).map { $0.formatted(.dateTime.day().month(.abbreviated)) } ?? "").font(.footnote).foregroundStyle(.secondary)
                                        Spacer()
                                        if p.change.amount != 0 {
                                            Text((p.change.amount > 0 ? "+" : "") + p.change.display).font(.footnote.weight(.bold)).foregroundStyle(p.change.amount > 0 ? Theme.positive : .red)
                                        }
                                        Text(p.price.display).font(.subheadline.weight(.heavy)).frame(width: 80, alignment: .trailing)
                                    }
                                }
                            }
                        }
                    }
                    if !d.upcoming.isEmpty {
                        FantasySectionTitle(title: "Nadcházející turnaje")
                        FantasyCard {
                            VStack(alignment: .leading, spacing: 10) {
                                ForEach(d.upcoming) { u in
                                    HStack {
                                        VStack(alignment: .leading, spacing: 1) {
                                            Text(u.name).font(.subheadline.weight(.bold))
                                            if let s = FantasyText.date(u.startDate) { Text(s.formatted(.dateTime.day().month(.wide))).font(.caption).foregroundStyle(.secondary) }
                                        }
                                        Spacer()
                                        Text(FantasyScoutText.entry(u.entry)).font(.caption.weight(.heavy)).foregroundStyle(u.entry == "CONFIRMED" ? Theme.positive : .orange)
                                    }
                                }
                            }
                        }
                    }
                }
                .padding(.bottom, 40)
                .frame(maxWidth: 700)
                .frame(maxWidth: .infinity)
            } else if let failed {
                FantasyPlaceholder(symbol: "exclamationmark.triangle", title: "Hráč se nenačetl", text: failed).padding(.top, 60)
            } else {
                VStack(spacing: 12) { FantasySkeleton(height: 180); FantasySkeleton(height: 220) }.padding(16)
            }
        }
        .scrollIndicators(.hidden)
        .background(FantasyBackdrop())
        .navigationTitle(detail?.name ?? "Hráč")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            do { detail = try await store.backend?.scoutPlayer(playerID) } catch { failed = error.localizedDescription }
        }
    }

    private func header(_ d: FantasyScoutDetail) -> some View {
        VStack(spacing: 12) {
            FantasyPlayerAvatar(name: d.name, category: d.category, size: 84)
            VStack(spacing: 4) {
                Text(d.name).font(FantasyStyle.display(26)).kerning(-0.8).multilineTextAlignment(.center)
                HStack(spacing: 8) {
                    FantasyCategoryTag(code: d.category, showMultiplier: true)
                    if let r = d.worldRank { Text("Světové pořadí #\(r)").font(.caption.weight(.bold)).foregroundStyle(.secondary) }
                }
            }
            if !d.indicatorList.isEmpty {
                FlowTags(indicators: d.indicatorList, tint: store.clubColor)
            }
            GlassEffectContainer(spacing: 10) {
                HStack(spacing: 10) {
                    tile(d.price.display, "Cena", d.priceChange.map { ($0.amount > 0 ? "+" : "") + $0.display })
                    tile(FantasyText.points(d.seasonPoints), "Body", d.pointsPerMillion.map { String(format: "%.1f na £1M", $0) })
                    tile(d.ownershipPct.map { String(format: "%.0f %%", $0) } ?? "—", "Vlastní", d.rotation.map { "rotace \($0.remaining)/\($0.max)" })
                }
            }
            .padding(.horizontal, 16)
        }
        .padding(.top, 12)
    }

    private func tile(_ value: String, _ label: String, _ sub: String?) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(value).font(.system(size: 18, weight: .heavy).width(.expanded)).lineLimit(1).minimumScaleFactor(0.6)
            Text(label).font(.caption).foregroundStyle(.secondary)
            if let sub { Text(sub).font(.caption2.weight(.semibold)).foregroundStyle(store.clubColor).lineLimit(1).minimumScaleFactor(0.7) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private func bars(_ rows: [FantasyScoutDetail.PointsRow]) -> some View {
        let top = max(1, rows.map(\.points).max() ?? 1)
        return FantasyCard {
            HStack(alignment: .bottom, spacing: 6) {
                ForEach(rows.suffix(12)) { r in
                    VStack(spacing: 4) {
                        Text(FantasyText.points(r.points)).font(.system(size: 9, weight: .bold)).foregroundStyle(.secondary).lineLimit(1).minimumScaleFactor(0.6)
                        RoundedRectangle(cornerRadius: 5, style: .continuous)
                            .fill(store.clubColor.gradient)
                            .frame(height: max(4, 90 * CGFloat(max(0, r.points) / top)))
                        Text("\(r.sequence)").font(.system(size: 10, weight: .heavy)).foregroundStyle(FantasyStyle.dim)
                    }
                    .frame(maxWidth: .infinity)
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel("Kolo \(r.sequence): \(FantasyText.points(r.points)) bodů")
                }
            }
            .frame(height: 124, alignment: .bottom)
        }
    }
}

/// Štítky ukazatelů zalomené do řádků.
private struct FlowTags: View {
    var indicators: [FantasyScoutIndicator]
    var tint: Color

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 6) { ForEach(indicators) { FantasyIndicatorTag(indicator: $0, tint: tint) } }.padding(.horizontal, 16)
        }
        .scrollIndicators(.hidden)
        .fixedSize(horizontal: false, vertical: true)
    }
}

enum FantasyScoutText {
    static func role(_ code: String) -> String {
        switch code {
        case "MAXIMUM_HUNTER": "Maximum Hunter"
        case "FINISHER": "Finisher"
        case "POWER_SCORER": "Power Scorer"
        case "MATCH_WINNER": "Match Winner"
        default: code
        }
    }

    static func entry(_ code: String) -> String {
        switch code {
        case "CONFIRMED": "Potvrzen"
        case "WITHDRAWN": "Odhlášen"
        case "NOT_QUALIFIED": "Nekvalifikován"
        case "NOT_PARTICIPATING": "Nehraje"
        default: "Nepotvrzeno"
        }
    }
}

// MARK: - Mise kola

struct FantasyMissionsSection: View {
    /// Kolo vybrané na záložce Kolo; mise se ukážou, jen když patří k němu.
    var gameweekID: Int?
    @EnvironmentObject private var store: FantasyStore
    @State private var data: FantasyMissions?

    var body: some View {
        VStack(spacing: 0) {
            if let d = data, !d.missions.isEmpty, gameweekID == nil || d.gameweek?.id == gameweekID {
                VStack(spacing: 0) {
                    FantasySectionTitle(title: "Mise kola", trailing: "\(d.missions.filter { $0.status == "COMPLETED" }.count)/\(d.missions.count) splněno")
                    VStack(spacing: 8) { ForEach(d.missions) { row($0) } }.padding(.horizontal, 16)
                    Text("Mise jsou pro všechny stejné. Body se přičtou k bodům kola, XP po jeho uzavření.")
                        .font(.caption).foregroundStyle(.secondary).padding(.horizontal, 22).padding(.top, 8)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
        .task(id: store.revision) { data = try? await store.backend?.missions() }
    }

    private func row(_ m: FantasyMissions.Mission) -> some View {
        let done = m.status == "COMPLETED"
        let failed = m.status == "FAILED"
        let progress: Double? = m.progress.flatMap { p in
            guard let v = p.value, let t = p.target, t > 0 else { return nil }
            return min(1, v / t)
        }
        return HStack(spacing: 12) {
            ZStack {
                Circle().stroke(Color.white.opacity(0.1), lineWidth: 4)
                Circle().trim(from: 0, to: done ? 1 : (progress ?? 0))
                    .stroke(done ? Theme.positive : store.clubColor, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                Image(systemName: done ? "checkmark" : (failed ? "xmark" : FantasyMissionText.symbol(m.code)))
                    .font(.system(size: 14, weight: .black))
                    .foregroundStyle(done ? Theme.positive : (failed ? .red.opacity(0.8) : .white))
            }
            .frame(width: 42, height: 42)
            VStack(alignment: .leading, spacing: 2) {
                Text(m.name).font(.subheadline.weight(.heavy)).foregroundStyle(failed ? .secondary : .primary)
                Text(m.description).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            VStack(alignment: .trailing, spacing: 2) {
                Text("+\(FantasyText.points(m.rewardPoints)) b").font(.system(size: 14, weight: .heavy).width(.expanded)).foregroundStyle(done ? Theme.positive : .white)
                Text("+\(m.rewardXp) XP").font(.caption2.weight(.bold)).foregroundStyle(store.clubColor)
            }
        }
        .padding(12)
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .opacity(failed ? 0.6 : 1)
        .accessibilityElement(children: .combine)
        .accessibilityValue(done ? "splněno" : (failed ? "nesplněno" : "probíhá"))
    }
}

enum FantasyMissionText {
    static func symbol(_ code: String) -> String {
        switch code {
        case "CAPTAIN_DOUBLE": "c.circle"
        case "UNDERDOG_HERO": "hare"
        case "FULL_HOUSE": "person.3"
        case "CHAMPION_PICK": "trophy"
        case "STEADY_HAND": "hand.raised"
        case "BIG_ROUND": "chart.bar"
        case "MAXIMUM_PARTY": "flame"
        case "BIG_FISH": "fish"
        default: "flag"
        }
    }
}

// MARK: - Vitrína, XP a kosmetika (záložka Klub)

struct FantasyCareerSection: View {
    @EnvironmentObject private var store: FantasyStore
    @State private var progress: FantasyProgress?
    @State private var showCabinet = false
    @State private var showHall = false

    var body: some View {
        VStack(spacing: 0) {
            FantasySectionTitle(title: "Vitrína", trailing: progress.map { "\($0.cabinet.total) trofejí" })
            Button { showCabinet = true } label: {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 10) {
                        ForEach((progress?.cabinet.types ?? []).filter(\.earned).prefix(5)) { t in
                            FantasyTrophyIcon(code: t.code, earned: true, size: 44)
                        }
                        if (progress?.cabinet.types ?? []).allSatisfy({ !$0.earned }) {
                            Text("Zatím prázdná. Trofeje přibudou za kola, měsíce a sezónu.").font(.footnote).foregroundStyle(.secondary)
                        }
                        Spacer(minLength: 0)
                        Image(systemName: "chevron.right").font(.footnote.weight(.bold)).foregroundStyle(.secondary)
                    }
                    if let s = progress?.cosmetics.selected, s.title != nil || s.frame != nil {
                        HStack(spacing: 8) {
                            if let t = s.title { Label(t.name, systemImage: "rosette").labelStyle(FantasyCompactLabel()) }
                            if let f = s.frame { Label(f.name, systemImage: "square.dashed").labelStyle(FantasyCompactLabel()) }
                        }
                        .font(.caption.weight(.bold)).foregroundStyle(store.clubColor)
                    }
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .glassEffect(.regular.interactive(), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 16)
            Button { showHall = true } label: {
                HStack(spacing: 12) {
                    Image(systemName: "building.columns.fill").font(.title3.weight(.bold)).foregroundStyle(Color(red: 1, green: 0.8, blue: 0.25))
                    VStack(alignment: .leading, spacing: 1) {
                        Text("Hall of Fame").font(.headline.weight(.bold))
                        Text("Vítězové sezón a rekordy").font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Image(systemName: "chevron.right").font(.footnote.weight(.bold)).foregroundStyle(.secondary)
                }
                .padding(16)
                .glassEffect(.regular.interactive(), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 16)
            .padding(.top, 10)
        }
        .task(id: store.revision) { progress = try? await store.backend?.progress() }
        .sheet(isPresented: $showCabinet, onDismiss: { Task { progress = try? await store.backend?.progress() } }) {
            FantasyCabinetSheet().presentationDetents([.large])
        }
        .sheet(isPresented: $showHall) {
            FantasyHallOfFameSheet().presentationDetents([.large])
        }
    }
}

/// Ikona trofeje (podle kódu), zlatá když je získaná.
struct FantasyTrophyIcon: View {
    var code: String
    var earned: Bool
    var size: CGFloat = 52

    var body: some View {
        let gold = Color(red: 1, green: 0.8, blue: 0.25)
        Image(systemName: FantasyTrophyText.symbol(code))
            .font(.system(size: size * 0.42, weight: .black))
            .foregroundStyle(earned ? .black : .white.opacity(0.3))
            .frame(width: size, height: size)
            .background(
                RoundedRectangle(cornerRadius: size * 0.3, style: .continuous)
                    .fill(earned ? AnyShapeStyle(LinearGradient(colors: [gold, Color(red: 0.85, green: 0.55, blue: 0.1)], startPoint: .topLeading, endPoint: .bottomTrailing)) : AnyShapeStyle(Color.white.opacity(0.06)))
            )
            .shadow(color: earned ? gold.opacity(0.45) : .clear, radius: 10, y: 4)
            .accessibilityHidden(true)
    }
}

enum FantasyTrophyText {
    static func symbol(_ code: String) -> String {
        switch code {
        case "GAMEWEEK_CHAMPION": "trophy.fill"
        case "MONTHLY_CHAMPION": "calendar.badge.checkmark"
        case "SEASON_CHAMPION": "crown.fill"
        case "FINANCIAL_MASTER": "sterlingsign.circle.fill"
        case "MAXIMUM_KING": "flame.fill"
        case "GIANT_KILLER": "figure.fencing"
        case "MASTER_TACTICIAN": "brain.head.profile"
        case "PERFECT_TEAM": "star.circle.fill"
        case "PL_NIGHT_CHAMPION": "moon.stars.fill"
        case "DIVISION_PROMOTED": "arrow.up.circle.fill"
        case "H2H_CHAMPION": "person.2.circle.fill"
        case "CLUB_FOUNDED": "flag.fill"
        case "FIRST_LINEUP": "tshirt.fill"
        default: "rosette"
        }
    }

    static func xpReason(_ code: String) -> String {
        if code.hasPrefix("TROPHY_") { return "Trofej · " + code.dropFirst(7).replacingOccurrences(of: "_", with: " ").capitalized }
        switch code {
        case "GAMEWEEK_PLAYED": return "Odehrané kolo"
        case "GAMEWEEK_RESULT": return "Umístění v kole"
        case "MISSION": return "Splněná mise"
        case "CLUB_FOUNDED": return "Založení klubu"
        case "FIRST_LINEUP": return "První sestava"
        default: return code.hasSuffix("_REVOKED") ? "Oprava výsledku" : code.replacingOccurrences(of: "_", with: " ").capitalized
        }
    }
}

struct FantasyCabinetSheet: View {
    @EnvironmentObject private var store: FantasyStore
    @EnvironmentObject private var appStore: AppStore
    @Environment(\.dismiss) private var dismiss
    @State private var progress: FantasyProgress?
    @State private var saving = false

    var body: some View {
        NavigationStack {
            ScrollView {
                if let p = progress {
                    VStack(spacing: 0) {
                        level(p)
                        FantasySectionTitle(title: "Trofeje", trailing: "\(p.cabinet.types.filter(\.earned).count)/\(p.cabinet.types.count) druhů")
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 100), spacing: 10)], spacing: 10) {
                            ForEach(p.cabinet.types) { t in
                                VStack(spacing: 8) {
                                    FantasyTrophyIcon(code: t.code, earned: t.earned)
                                        .overlay(alignment: .topTrailing) {
                                            if t.count > 1 {
                                                Text("×\(t.count)").font(.system(size: 11, weight: .black)).foregroundStyle(.black)
                                                    .padding(.horizontal, 5).padding(.vertical, 2).background(.white, in: Capsule()).offset(x: 8, y: -6)
                                            }
                                        }
                                    Text(t.name).font(.caption.weight(.heavy)).multilineTextAlignment(.center).lineLimit(2).foregroundStyle(t.earned ? .white : .secondary)
                                    Text(t.description).font(.system(size: 10)).foregroundStyle(.secondary).multilineTextAlignment(.center).lineLimit(3)
                                }
                                .frame(maxWidth: .infinity, minHeight: 150, alignment: .top)
                                .padding(10)
                                .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                                .accessibilityElement(children: .combine)
                                .accessibilityValue(t.earned ? "získáno \(t.count)×" : "zatím nezískáno")
                            }
                        }
                        .padding(.horizontal, 16)
                        if !p.cabinet.items.isEmpty {
                            FantasySectionTitle(title: "Historie trofejí")
                            VStack(spacing: 0) {
                                ForEach(p.cabinet.items.prefix(20)) { i in
                                    HStack(spacing: 10) {
                                        FantasyTrophyIcon(code: i.code, earned: true, size: 30)
                                        VStack(alignment: .leading, spacing: 1) {
                                            Text(i.title).font(.subheadline.weight(.bold)).lineLimit(1)
                                            Text(i.season).font(.caption).foregroundStyle(.secondary)
                                        }
                                        Spacer()
                                        if let d = FantasyText.date(i.awardedAt) { Text(d.formatted(.dateTime.day().month(.abbreviated))).font(.caption).foregroundStyle(.secondary) }
                                    }
                                    .padding(.horizontal, 14).padding(.vertical, 9)
                                }
                            }
                            .background(FantasyStyle.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                            .padding(.horizontal, 16)
                        }
                        cosmetics(p.cosmetics, kind: "title", title: "Titul")
                        cosmetics(p.cosmetics, kind: "frame", title: "Rámeček profilu")
                        if !p.recentXp.isEmpty {
                            FantasySectionTitle(title: "Poslední XP")
                            VStack(spacing: 0) {
                                ForEach(Array(p.recentXp.prefix(10).enumerated()), id: \.offset) { _, x in
                                    HStack {
                                        Text(FantasyTrophyText.xpReason(x.reason)).font(.subheadline)
                                        Spacer()
                                        Text((x.amount > 0 ? "+" : "") + "\(x.amount) XP").font(.subheadline.weight(.heavy)).foregroundStyle(x.amount > 0 ? store.clubColor : .red)
                                    }
                                    .padding(.horizontal, 14).padding(.vertical, 9)
                                }
                            }
                            .background(FantasyStyle.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                            .padding(.horizontal, 16)
                        }
                        Text("XP a trofeje jsou jen ozdoba. Nikdy nezvyšují rozpočet ani nedávají výhodu ve hře.")
                            .font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center).padding(24)
                    }
                    .padding(.bottom, 30)
                    .frame(maxWidth: 700)
                    .frame(maxWidth: .infinity)
                } else {
                    VStack(spacing: 12) { FantasySkeleton(height: 110); FantasySkeleton(height: 320) }.padding(16)
                }
            }
            .scrollIndicators(.hidden)
            .background(FantasyBackdrop())
            .navigationTitle("Vitrína a XP")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { Button { dismiss() } label: { Label("Zavřít", systemImage: "xmark") } }
            }
            .task { await load() }
        }
    }

    private func load() async {
        do { progress = try await store.backend?.progress() } catch { store.error = error.localizedDescription }
    }

    private func level(_ p: FantasyProgress) -> some View {
        let m = p.manager
        return FantasyCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("ÚROVEŇ \(m.level)").font(.caption2.weight(.heavy)).kerning(1.2).foregroundStyle(.secondary)
                        Text(m.name).font(FantasyStyle.display(26)).kerning(-0.8)
                    }
                    Spacer()
                    Text("\(m.xp.formatted()) XP").font(.headline.weight(.heavy)).foregroundStyle(store.clubColor)
                }
                HStack(spacing: 4) {
                    ForEach(p.levels, id: \.level) { l in
                        VStack(spacing: 4) {
                            Capsule().fill(m.level >= l.level ? store.clubColor : Color.white.opacity(0.12)).frame(height: 6)
                            Text(l.name).font(.system(size: 8, weight: .heavy)).foregroundStyle(m.level >= l.level ? .white : FantasyStyle.dim).lineLimit(1).minimumScaleFactor(0.6)
                        }
                    }
                }
                if let next = m.nextAt { Text("Do další úrovně zbývá \((next - m.xp).formatted()) XP.").font(.caption).foregroundStyle(.secondary) }
            }
        }
        .padding(.top, 12)
    }

    @ViewBuilder
    private func cosmetics(_ c: FantasyCosmetics, kind: String, title: String) -> some View {
        let items = c.available.filter { $0.kind == kind }
        let selected = kind == "title" ? c.selected.title?.code : c.selected.frame?.code
        FantasySectionTitle(title: title)
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                option(nil, name: "Žádný", unlocked: true, level: 1, on: selected == nil, kind: kind)
                ForEach(items) { i in option(i.code, name: i.name, unlocked: i.unlocked, level: i.level, on: selected == i.code, kind: kind) }
            }
            .padding(.horizontal, 16).padding(.vertical, 4)
        }
        .scrollIndicators(.hidden)
    }

    private func option(_ code: String?, name: String, unlocked: Bool, level: Int, on: Bool, kind: String) -> some View {
        Button { Task { await select(code, kind: kind) } } label: {
            HStack(spacing: 6) {
                if !unlocked { Image(systemName: "lock.fill").font(.caption2) }
                Text(name).font(.subheadline.weight(on ? .heavy : .semibold))
                if !unlocked { Text("úr. \(level)").font(.caption2.weight(.bold)).opacity(0.7) }
            }
            .foregroundStyle(on ? .black : .white.opacity(unlocked ? 0.85 : 0.4))
            .padding(.horizontal, 14).padding(.vertical, 9)
            .glassEffect(on ? .regular.tint(store.clubColor).interactive() : .regular.interactive(), in: Capsule())
        }
        .buttonStyle(.plain)
        .disabled(!unlocked || saving)
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    private func select(_ code: String?, kind: String) async {
        guard let backend = store.backend else { return }
        saving = true
        defer { saving = false }
        do {
            _ = kind == "title" ? try await backend.setCosmetics(title: .some(code), frame: nil) : try await backend.setCosmetics(title: nil, frame: .some(code))
            appStore.tapHaptic(.light)
            await load()
        } catch {
            store.error = error.localizedDescription
        }
    }
}

// MARK: - Hall of Fame

struct FantasyHallOfFameSheet: View {
    @EnvironmentObject private var store: FantasyStore
    @Environment(\.dismiss) private var dismiss
    @State private var data: FantasyHallOfFame?
    @State private var failed: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 0) {
                    Image(systemName: "building.columns.fill")
                        .font(.system(size: 44, weight: .black))
                        .foregroundStyle(LinearGradient(colors: [Color(red: 1, green: 0.85, blue: 0.3), Color(red: 0.85, green: 0.55, blue: 0.1)], startPoint: .top, endPoint: .bottom))
                        .padding(.top, 16)
                    Text("Síň slávy").font(FantasyStyle.display(28)).kerning(-1).padding(.top, 8)
                    if let d = data {
                        if !d.records.isEmpty {
                            FantasySectionTitle(title: "Rekordy")
                            VStack(spacing: 10) { ForEach(d.records) { record($0) } }.padding(.horizontal, 16)
                        }
                        FantasySectionTitle(title: "Vítězové sezón")
                        if d.seasons.isEmpty {
                            FantasyPlaceholder(symbol: "crown", title: "Zatím žádná dohraná sezóna", text: "Vítěz se do síně slávy zapíše po skončení sezóny.")
                        } else {
                            VStack(spacing: 10) {
                                ForEach(d.seasons, id: \.season) { s in
                                    FantasyCard {
                                        VStack(alignment: .leading, spacing: 10) {
                                            Text(s.season.uppercased()).font(.caption2.weight(.heavy)).kerning(1.2).foregroundStyle(.secondary)
                                            ForEach(Array((s.champions ?? []).enumerated()), id: \.offset) { _, c in clubLine(c, label: "Season Champion", symbol: "crown.fill") }
                                            ForEach(Array((s.financialMasters ?? []).enumerated()), id: \.offset) { _, c in clubLine(c, label: "Financial Master", symbol: "sterlingsign.circle.fill") }
                                        }
                                    }
                                }
                            }
                        }
                        Text("Kluby se skrytým profilem jsou v síni slávy bez jména.")
                            .font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center).padding(24)
                    } else if let failed {
                        FantasyPlaceholder(symbol: "exclamationmark.triangle", title: "Nenačteno", text: failed)
                    } else {
                        VStack(spacing: 12) { FantasySkeleton(height: 90); FantasySkeleton(height: 160) }.padding(16)
                    }
                }
                .padding(.bottom, 30)
                .frame(maxWidth: 700)
                .frame(maxWidth: .infinity)
            }
            .scrollIndicators(.hidden)
            .background(FantasyBackdrop())
            .navigationTitle("Hall of Fame")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { Button { dismiss() } label: { Label("Zavřít", systemImage: "xmark") } }
            }
            .task {
                do { data = try await store.backend?.hallOfFame() } catch { failed = error.localizedDescription }
            }
        }
    }

    private func badge(_ c: FantasyHallOfFame.Club, size: CGFloat) -> some View {
        FantasyEmblemBadge(code: c.emblem, primary: FantasyStyle.color(hex: c.primaryColor), secondary: FantasyStyle.color(hex: c.secondaryColor), size: size, logo: c.logo)
    }

    private func clubLine(_ c: FantasyHallOfFame.Club, label: String, symbol: String) -> some View {
        HStack(spacing: 12) {
            badge(c, size: 38)
            VStack(alignment: .leading, spacing: 1) {
                Text(c.name).font(.headline.weight(.bold)).foregroundStyle(c.clubId == nil ? .secondary : .primary)
                Label(label, systemImage: symbol).labelStyle(FantasyCompactLabel()).font(.caption.weight(.bold)).foregroundStyle(Color(red: 1, green: 0.8, blue: 0.25))
            }
            Spacer()
        }
        .accessibilityElement(children: .combine)
    }

    private func record(_ r: FantasyHallOfFame.Record) -> some View {
        HStack(spacing: 12) {
            badge(r.club, size: 42)
            VStack(alignment: .leading, spacing: 1) {
                Text(r.name.uppercased()).font(.caption2.weight(.heavy)).kerning(1).foregroundStyle(.secondary)
                Text(r.club.name).font(.headline.weight(.bold)).lineLimit(1)
                Text(r.detail).font(.caption).foregroundStyle(.secondary).lineLimit(1)
            }
            Spacer(minLength: 0)
            Text(r.value == r.value.rounded() ? Int(r.value).formatted() : FantasyText.points(r.value))
                .font(.system(size: 20, weight: .heavy).width(.expanded)).foregroundStyle(store.clubColor)
        }
        .padding(14)
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Soutěže (záložka Ligy): divize a Premier League Fantasy

struct FantasyCompetitionsView: View {
    @EnvironmentObject private var store: FantasyStore
    @State private var divisions: FantasyDivisions?
    @State private var premier: FantasyPremierLeague?
    @State private var showPremier = false
    @State private var showHall = false
    @State private var expanded = false

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                premierCard
                FantasySectionTitle(title: "Divize", trailing: divisions?.division.map { "úroveň \($0.tier)" })
                if let d = divisions?.division {
                    division(d)
                } else if divisions != nil {
                    FantasyPlaceholder(symbol: "list.number", title: "Zatím bez divize", text: "Do divize tě server zařadí při otevření příštího kola.")
                } else {
                    FantasySkeleton(height: 260).padding(.horizontal, 16)
                }
                Button { showHall = true } label: {
                    Label("Hall of Fame", systemImage: "building.columns.fill")
                        .font(.subheadline.weight(.bold)).padding(.horizontal, 16).padding(.vertical, 10)
                }
                .buttonStyle(.glass)
                .tint(.white)
                .padding(.top, 24)
                Text("Divize a soutěže jsou jen o bodech a pořadí. Nic se nesází a o nic skutečného se nehraje.")
                    .font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center).padding(24)
            }
            .padding(.bottom, 30)
            .frame(maxWidth: 700)
            .frame(maxWidth: .infinity)
        }
        .scrollIndicators(.hidden)
        .task(id: store.revision) { await load() }
        .islandRefresh(fill: false) { await load() }
        .sheet(isPresented: $showPremier, onDismiss: { Task { await load() } }) {
            FantasyPremierLeagueSheet().presentationDetents([.large])
        }
        .sheet(isPresented: $showHall) { FantasyHallOfFameSheet().presentationDetents([.large]) }
    }

    private func load() async {
        guard let backend = store.backend else { return }
        async let d = try? backend.divisions(id: nil)
        async let p = try? backend.premierLeague()
        divisions = await d ?? FantasyDivisions(division: nil, divisions: [])
        premier = await p
    }

    private var premierCard: some View {
        let open = premier?.gameweeks.first { $0.editable }
        let me = premier?.standings.first { $0.isMe }
        return Button { showPremier = true } label: {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 12) {
                    Image(systemName: "moon.stars.fill").font(.title2.weight(.bold)).foregroundStyle(.black)
                        .frame(width: 48, height: 48).background(Color(red: 0.62, green: 0.45, blue: 1).gradient, in: RoundedRectangle(cornerRadius: 15, style: .continuous))
                    VStack(alignment: .leading, spacing: 2) {
                        Text("SAMOSTATNÁ SOUTĚŽ").font(.caption2.weight(.heavy)).kerning(1.2).foregroundStyle(.secondary)
                        Text("Premier League Fantasy").font(.headline.weight(.heavy))
                    }
                    Spacer()
                    Image(systemName: "chevron.right").font(.footnote.weight(.bold)).foregroundStyle(.secondary)
                }
                if let open {
                    HStack {
                        Text(open.name).font(.subheadline.weight(.bold)).lineLimit(1)
                        Spacer()
                        Text(open.entry == nil ? "Vyber 3 hráče" : "Výběr uložen")
                            .font(.caption.weight(.heavy)).foregroundStyle(open.entry == nil ? .orange : Theme.positive)
                    }
                } else {
                    Text(premier == nil ? "Načítám…" : "Teď není otevřený žádný večer. Večery vznikají jen z ověřeného kalendáře.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                if let me {
                    Text("\(me.rank). místo · \(FantasyText.points(me.points)) bodů · večerů: \(me.nights)").font(.caption.weight(.bold)).foregroundStyle(store.clubColor)
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .glassEffect(.regular.interactive(), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 16)
        .padding(.top, 8)
    }

    private func division(_ d: FantasyDivisions.Table) -> some View {
        let rows = expanded ? d.standings : Array(d.standings.prefix(8))
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(d.name).font(.headline.weight(.heavy))
                Spacer()
                if d.promotionPlaces > 0 { zoneLegend(Theme.positive, "postup \(d.promotionPlaces)") }
                if d.relegationPlaces > 0 { zoneLegend(.red, "sestup \(d.relegationPlaces)") }
            }
            .padding(.horizontal, 20)
            VStack(spacing: 0) {
                ForEach(rows) { r in
                    HStack(spacing: 10) {
                        Rectangle().fill(r.zone == "PROMOTION" ? Theme.positive : (r.zone == "RELEGATION" ? Color.red : .clear)).frame(width: 3, height: 28)
                        Text("\(r.position)").font(.system(size: 15, weight: .heavy).width(.expanded)).frame(width: 28, alignment: .leading)
                            .foregroundStyle(r.isMe ? .black : .white)
                        FantasyEmblemBadge(code: r.club.emblem, primary: FantasyStyle.color(hex: r.club.primaryColor), secondary: FantasyStyle.color(hex: r.club.secondaryColor), size: 28, logo: r.club.logo)
                        Text(r.club.name).font(.system(size: 15, weight: .bold)).lineLimit(1).foregroundStyle(r.isMe ? .black : .white)
                        Spacer(minLength: 0)
                        Text(FantasyText.points(r.points)).font(.system(size: 15, weight: .heavy).width(.expanded)).foregroundStyle(r.isMe ? .black : .white)
                    }
                    .padding(.trailing, 14).padding(.vertical, 8)
                    .background(r.isMe ? store.clubColor : Color.clear, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .accessibilityElement(children: .combine)
                    .accessibilityValue(r.zone == "PROMOTION" ? "postupové místo" : (r.zone == "RELEGATION" ? "sestupové místo" : ""))
                }
                if d.standings.count > 8 {
                    Button(expanded ? "Méně" : "Celá tabulka (\(d.standings.count))") { withAnimation(.snappy) { expanded.toggle() } }
                        .font(.footnote.weight(.bold)).padding(.vertical, 10)
                }
            }
            .padding(4)
            .background(FantasyStyle.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .padding(.horizontal, 16)
            Text("Pořadí podle bodů sezóny. Na konci sezóny vítěz skupiny postupuje a poslední tři sestupují.")
                .font(.caption).foregroundStyle(.secondary).padding(.horizontal, 22)
        }
    }

    private func zoneLegend(_ c: Color, _ t: String) -> some View {
        HStack(spacing: 4) { Circle().fill(c).frame(width: 6, height: 6); Text(t) }.font(.caption2.weight(.bold)).foregroundStyle(.secondary)
    }
}

// MARK: - Premier League Fantasy

struct FantasyPremierLeagueSheet: View {
    @EnvironmentObject private var store: FantasyStore
    @EnvironmentObject private var appStore: AppStore
    @Environment(\.dismiss) private var dismiss
    @State private var data: FantasyPremierLeague?
    @State private var picks: [Int] = []
    @State private var captain: Int?
    @State private var saving = false
    @State private var key = UUID().uuidString

    private var open: FantasyPremierLeague.Night? { data?.gameweeks.first { $0.editable } }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 0) {
                    if let d = data {
                        if let n = open { picker(n, rules: d.rules) }
                        let past = d.gameweeks.filter { !$0.editable }
                        if !past.isEmpty {
                            FantasySectionTitle(title: "Večery")
                            VStack(spacing: 8) { ForEach(past) { nightRow($0) } }.padding(.horizontal, 16)
                        }
                        FantasySectionTitle(title: "Tabulka sezóny")
                        if d.standings.isEmpty {
                            FantasyPlaceholder(symbol: "list.number", title: "Zatím bez výsledků", text: "Tabulka se plní po vyhodnocení prvního večera.")
                        } else {
                            standings(d.standings)
                        }
                        Text("Samostatná soutěž: \(d.rules.picks) hráči z listiny večera, kapitán ×\(Int(d.rules.captainFactor)). Bez rozpočtu, přestupů a rotace – nic se nepřenáší do hlavní hry.")
                            .font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center).padding(24)
                    } else {
                        VStack(spacing: 12) { FantasySkeleton(height: 300); FantasySkeleton(height: 160) }.padding(16)
                    }
                }
                .padding(.bottom, 30)
                .frame(maxWidth: 700)
                .frame(maxWidth: .infinity)
            }
            .scrollIndicators(.hidden)
            .background(FantasyBackdrop())
            .navigationTitle("Premier League Fantasy")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { Button { dismiss() } label: { Label("Zavřít", systemImage: "xmark") } }
            }
            .task { await load() }
        }
    }

    private func load() async {
        do {
            data = try await store.backend?.premierLeague()
            if let e = open?.entry { picks = e.picks; captain = e.captain }
        } catch {
            store.error = error.localizedDescription
        }
    }

    private func picker(_ n: FantasyPremierLeague.Night, rules: FantasyPremierLeague.Rules) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 4) {
                Text(n.name).font(FantasyStyle.display(22)).kerning(-0.6)
                HStack(spacing: 10) {
                    if let d = FantasyText.date(n.deadlineAt) {
                        Label("uzávěrka \(d.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated).hour().minute()))", systemImage: "lock.clock")
                    }
                    Label("\(n.entries) manažerů", systemImage: "person.2")
                }
                .labelStyle(FantasyCompactLabel()).font(.caption.weight(.semibold)).foregroundStyle(.secondary)
            }
            .padding(.horizontal, 20).padding(.top, 14)
            Text("Vyber \(rules.picks) hráče a jednoho z nich jako kapitána (×\(Int(rules.captainFactor))). Podruhé klepnutím na vybraného hráče z něj uděláš kapitána.")
                .font(.footnote).foregroundStyle(.secondary).padding(.horizontal, 20).padding(.top, 8)
            VStack(spacing: 8) {
                ForEach(n.players) { p in
                    let picked = picks.contains(p.id)
                    let isCaptain = captain == p.id
                    Button { toggle(p.id, max: rules.picks) } label: {
                        HStack(spacing: 12) {
                            FantasyPlayerAvatar(name: p.name, category: p.category, size: 40)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(p.name).font(.system(size: 15, weight: .heavy)).foregroundStyle(.white)
                                HStack(spacing: 6) {
                                    FantasyCategoryTag(code: p.category)
                                    if let c = p.country { Text(c).font(.caption.weight(.bold)).foregroundStyle(.secondary) }
                                }
                            }
                            Spacer()
                            if isCaptain { FantasyArmband(letter: "C") }
                            Image(systemName: picked ? "checkmark.circle.fill" : "circle").font(.title3).foregroundStyle(picked ? store.clubColor : .white.opacity(0.35))
                        }
                        .padding(12)
                        .background(picked ? AnyShapeStyle(store.clubColor.opacity(0.16)) : AnyShapeStyle(FantasyStyle.surface), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(picked ? store.clubColor : .clear, lineWidth: 2))
                    }
                    .buttonStyle(FantasyPressStyle())
                    .accessibilityAddTraits(picked ? .isSelected : [])
                    .accessibilityValue(isCaptain ? "kapitán" : "")
                }
            }
            .padding(.horizontal, 16).padding(.top, 12)
            Button { Task { await save(n) } } label: {
                Text(saving ? "Ukládám…" : (n.entry == nil ? "Potvrdit výběr" : "Uložit změnu")).frame(maxWidth: .infinity)
            }
            .buttonStyle(FantasyPrimaryButtonStyle())
            .disabled(picks.count != rules.picks || captain == nil || saving)
            .padding(.horizontal, 16).padding(.top, 14)
        }
    }

    private func toggle(_ id: Int, max: Int) {
        withAnimation(.snappy) {
            if picks.contains(id) {
                if captain == id {
                    picks.removeAll { $0 == id }
                    captain = nil
                } else {
                    captain = id
                }
            } else if picks.count < max {
                picks.append(id)
                if captain == nil { captain = id }
            }
        }
        appStore.tapHaptic(.light)
    }

    private func save(_ n: FantasyPremierLeague.Night) async {
        guard let backend = store.backend, let captain else { return }
        saving = true
        defer { saving = false }
        do {
            _ = try await backend.enterPremierLeague(gameweek: n.id, picks: picks, captain: captain, key: key)
            key = UUID().uuidString
            appStore.tapHaptic(.medium)
            store.toast = "Výběr na večer uložen"
            await load()
        } catch {
            store.error = error.localizedDescription
        }
    }

    private func nightRow(_ n: FantasyPremierLeague.Night) -> some View {
        let names = Dictionary(uniqueKeysWithValues: n.players.map { ($0.id, $0.name) })
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(n.name).font(.subheadline.weight(.heavy)).lineLimit(1)
                Spacer()
                Text(n.status == "COMPLETED" ? "Vyhodnoceno" : "Probíhá").font(.caption.weight(.bold)).foregroundStyle(.secondary)
            }
            if let e = n.entry {
                HStack(alignment: .firstTextBaseline) {
                    Text(e.picks.map { ($0 == e.captain ? "©︎ " : "") + (names[$0] ?? "#\($0)") }.joined(separator: " · "))
                        .font(.caption).foregroundStyle(.secondary).lineLimit(2)
                    Spacer()
                    if let pts = e.points { Text(FantasyText.points(pts)).font(.system(size: 18, weight: .heavy).width(.expanded)).foregroundStyle(store.clubColor) }
                }
                if let r = e.rank { Text("\(r). místo z \(n.entries)").font(.caption.weight(.bold)) }
            } else {
                Text("Bez výběru").font(.caption).foregroundStyle(.secondary)
            }
        }
        .padding(14)
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private func standings(_ rows: [FantasyPremierLeague.Standing]) -> some View {
        VStack(spacing: 0) {
            ForEach(rows) { s in
                HStack(spacing: 10) {
                    Text("\(s.rank)").font(.system(size: 15, weight: .heavy).width(.expanded)).frame(width: 28, alignment: .leading)
                    FantasyEmblemBadge(code: s.club.emblem, primary: FantasyStyle.color(hex: s.club.primaryColor), secondary: FantasyStyle.color(hex: s.club.secondaryColor), size: 28, logo: s.club.logo)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(s.club.name).font(.system(size: 15, weight: .bold)).lineLimit(1)
                        Text("večerů: \(s.nights) · vítěz večera \(s.wins)×").font(.caption2).foregroundStyle(s.isMe ? .black.opacity(0.6) : .secondary)
                    }
                    Spacer()
                    Text(FantasyText.points(s.points)).font(.system(size: 15, weight: .heavy).width(.expanded))
                }
                .foregroundStyle(s.isMe ? .black : .white)
                .padding(.horizontal, 12).padding(.vertical, 9)
                .background(s.isMe ? store.clubColor : Color.clear, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .accessibilityElement(children: .combine)
            }
        }
        .padding(4)
        .background(FantasyStyle.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .padding(.horizontal, 16)
    }
}

// MARK: - Head-to-Head (detail ligy)

struct FantasyHeadToHeadSection: View {
    var h2h: FantasyHeadToHead
    @EnvironmentObject private var store: FantasyStore

    var body: some View {
        VStack(spacing: 0) {
            if !h2h.current.isEmpty {
                FantasySectionTitle(title: "Zápasy kola", trailing: h2h.current.first?.gameweekName)
                VStack(spacing: 8) { ForEach(h2h.current) { fixture($0) } }.padding(.horizontal, 16)
            }
            FantasySectionTitle(title: "Tabulka H2H", trailing: "V 3 · R 1 · P 0")
            VStack(spacing: 0) {
                HStack(spacing: 0) {
                    Text("#").frame(width: 30, alignment: .leading)
                    Text("Klub").frame(maxWidth: .infinity, alignment: .leading)
                    ForEach(["Z", "V", "R", "P"], id: \.self) { Text($0).frame(width: 24) }
                    Text("B").frame(width: 34, alignment: .trailing)
                }
                .font(.system(size: 10, weight: .heavy)).foregroundStyle(FantasyStyle.dim)
                .padding(.horizontal, 12).padding(.vertical, 8)
                ForEach(h2h.standings) { r in
                    HStack(spacing: 0) {
                        Text("\(r.rank)").font(.system(size: 14, weight: .heavy).width(.expanded)).frame(width: 30, alignment: .leading)
                        HStack(spacing: 8) {
                            if let c = r.club {
                                FantasyEmblemBadge(code: c.emblem, primary: FantasyStyle.color(hex: c.primaryColor), secondary: FantasyStyle.color(hex: c.secondaryColor), size: 24, logo: c.logo)
                            }
                            Text(r.club?.name ?? "—").font(.system(size: 14, weight: .bold)).lineLimit(1)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        Group {
                            Text("\(r.played)").frame(width: 24)
                            Text("\(r.won)").frame(width: 24)
                            Text("\(r.drawn)").frame(width: 24)
                            Text("\(r.lost)").frame(width: 24)
                        }
                        .font(.system(size: 13, weight: .semibold)).opacity(0.85)
                        Text("\(r.points)").font(.system(size: 15, weight: .heavy).width(.expanded)).frame(width: 34, alignment: .trailing)
                    }
                    .foregroundStyle(r.isMe ? .black : .white)
                    .padding(.horizontal, 12).padding(.vertical, 9)
                    .background(r.isMe ? store.clubColor : Color.clear, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel("\(r.rank). \(r.club?.name ?? ""), \(r.points) bodů, \(r.won) výher, \(r.drawn) remíz, \(r.lost) proher")
                }
            }
            .padding(4)
            .background(FantasyStyle.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .padding(.horizontal, 16)
            if !h2h.mine.isEmpty {
                FantasySectionTitle(title: "Moje zápasy")
                VStack(spacing: 8) { ForEach(h2h.mine) { fixture($0) } }.padding(.horizontal, 16)
            }
        }
    }

    private func fixture(_ f: FantasyHeadToHead.Fixture) -> some View {
        HStack(spacing: 10) {
            side(f.home, points: f.homePoints, winner: f.result == "HOME", alignment: .leading)
            VStack(spacing: 2) {
                Text(f.bye ? "volno" : (f.final ? "konec" : "VS")).font(.system(size: 10, weight: .heavy)).kerning(0.8).foregroundStyle(FantasyStyle.dim)
                if !f.bye, let h = f.homePoints, let a = f.awayPoints {
                    Text("\(FantasyText.points(h)) : \(FantasyText.points(a))").font(.system(size: 14, weight: .heavy).width(.expanded)).lineLimit(1).minimumScaleFactor(0.6)
                }
            }
            .frame(width: 96)
            side(f.away, points: f.awayPoints, winner: f.result == "AWAY", alignment: .trailing)
        }
        .padding(12)
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private func side(_ c: FantasyHeadToHead.Club?, points: Double?, winner: Bool, alignment: HorizontalAlignment) -> some View {
        VStack(alignment: alignment, spacing: 4) {
            if let c {
                FantasyEmblemBadge(code: c.emblem, primary: FantasyStyle.color(hex: c.primaryColor), secondary: FantasyStyle.color(hex: c.secondaryColor), size: 30, logo: c.logo)
                Text(c.name).font(.caption.weight(winner ? .heavy : .semibold)).foregroundStyle(winner ? store.clubColor : .white).lineLimit(1)
            } else {
                Image(systemName: "moon.zzz").font(.title3).foregroundStyle(FantasyStyle.dim)
                Text("Volno").font(.caption).foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: alignment == .leading ? .leading : .trailing)
    }
}
