import Charts
import SwiftUI

// MARK: - Pavučina dovedností

/// Pět dovedností na pětiúhelníku. Vrcholy leží stejně jako pozice v sestavě: Leadership nahoře (Captain),
/// Power vlevo, Finishing vpravo, Accuracy vlevo dole, Winning vpravo dole.
struct FantasySkillRadar: View {
    var skills: FantasyTactical.Skills
    var color: Color

    private static let order: [FantasyPosition] = [.captain, .finisher, .warrior, .sniper, .power]

    var body: some View {
        GeometryReader { geo in
            let center = CGPoint(x: geo.size.width / 2, y: geo.size.height * 0.53)
            let radius = min(geo.size.width / 2 - 52, geo.size.height * 0.4)
            ZStack {
                ForEach(1..<5) { ring in
                    polygon(center, radius) { _ in CGFloat(ring) / 4 }
                        .stroke(Color.white.opacity(ring == 4 ? 0.22 : 0.09), lineWidth: 1)
                }
                let shape = polygon(center, radius) { i in CGFloat(skills[Self.order[i].skill] ?? 0) / 99 }
                shape.fill(color.opacity(0.28))
                shape.stroke(color, style: StrokeStyle(lineWidth: 2.5, lineJoin: .round))
                ForEach(0..<5, id: \.self) { i in
                    let p = Self.order[i]
                    VStack(spacing: -1) {
                        Text(skills[p.skill].map(String.init) ?? "—").font(.system(size: 19, weight: .heavy).width(.expanded)).foregroundStyle(FantasyStyle.categoryColor(p.rawValue))
                        Text(p.skill.name).font(.caption2.weight(.semibold)).foregroundStyle(.secondary)
                    }
                    .fixedSize()
                    .position(point(center, radius + 30, i))
                }
            }
        }
        .frame(height: 260)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Dovednosti: " + FantasySkill.allCases.map { s in "\(s.name) \(skills[s].map(String.init) ?? "bez dat")" }.joined(separator: ", "))
    }

    private func point(_ c: CGPoint, _ r: CGFloat, _ i: Int) -> CGPoint {
        let a = Double(i) * 2 * .pi / 5 - .pi / 2
        return CGPoint(x: c.x + r * cos(a), y: c.y + r * sin(a))
    }

    private func polygon(_ c: CGPoint, _ r: CGFloat, _ value: (Int) -> CGFloat) -> Path {
        var p = Path()
        p.addLines((0..<5).map { point(c, r * max(0.02, value($0)), $0) })
        p.closeSubpath()
        return p
    }
}

// MARK: - Profil hráče

/// Taktický profil: dovednosti, vhodnost a výkon na pozicích, u celého detailu i zápasy, cena a turnaje.
/// Co server nemá z čeho spočítat, je pomlčka a vysvětlení, nic se neodhaduje.
struct FantasyTacticalProfile: View {
    var playerID: Int
    /// Pozice, pro kterou se vybírá.
    var slot: String? = nil
    /// Jen taktické sekce (Scout má zápasy, cenu a turnaje vlastní).
    var compact = false
    @EnvironmentObject private var store: FantasyStore
    @State private var data: FantasyPlayerTactical?
    @State private var prices: [FantasyScoutDetail.PricePoint] = []
    @State private var failed = false

    var body: some View {
        VStack(spacing: 14) {
            if let d = data {
                skills(d)
                positions(d)
                if !d.performance.gameweeks.isEmpty { performance(d.performance.gameweeks) }
                if !compact {
                    if !d.matches.isEmpty { matches(d.matches) }
                    if prices.count > 1 { price }
                    if !d.upcoming.isEmpty { upcoming(d.upcoming) }
                }
            } else if failed {
                VStack(spacing: 10) {
                    Text("Statistiky hráče se nepodařilo načíst.").foregroundStyle(.secondary)
                    Button("Zkusit znovu") { Task { await load() } }.buttonStyle(.glass)
                }
                .padding(.vertical, 20)
            } else {
                RoundedRectangle(cornerRadius: 24, style: .continuous).fill(FantasyStyle.surface).frame(height: 320)
            }
        }
        .foregroundStyle(.white)
        .task(id: playerID) { await load() }
    }

    private func load() async {
        failed = false
        async let scout = compact ? nil : try? store.backend?.scoutPlayer(playerID)
        do { data = try await store.backend?.playerTactical(playerID) } catch { failed = !Task.isCancelled }
        prices = await scout?.priceHistory ?? []
    }

    private func panel<C: View>(_ title: String, _ trailing: String? = nil, @ViewBuilder content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text(title).font(.headline).accessibilityAddTraits(.isHeader)
                Spacer(minLength: 8)
                if let trailing { Text(trailing).font(.footnote).foregroundStyle(.secondary) }
            }
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(FantasyStyle.surface, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private func skills(_ d: FantasyPlayerTactical) -> some View {
        let s = d.skills
        return panel("Dovednosti", s.sampleMatches.map { $0 == 0 ? "bez zápasů" : "z \($0) zápasů" }) {
            if let ovr = s.ovr {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text("\(ovr)").font(FantasyStyle.display(40)).kerning(-2)
                    Text("OVR").font(.headline).foregroundStyle(.secondary)
                    if let c = s.ovrChange, c != 0 {
                        Text("\(c > 0 ? "+" : "−")\(abs(c))").font(.subheadline.weight(.heavy)).foregroundStyle(c > 0 ? Theme.positive : .red)
                    }
                }
                .accessibilityElement(children: .combine)
                FantasySkillRadar(skills: s.skills, color: slot.map(FantasyStyle.categoryColor) ?? store.clubColor)
            }
            // Bez celkového hodnocení aspoň dovednosti, které se spočítat daly
            let known = s.ovr == nil ? FantasySkill.allCases.filter { s.skills[$0] != nil } : []
            ForEach(known, id: \.self) { k in
                HStack(spacing: 12) {
                    Text(k.name).font(.subheadline.weight(.bold)).frame(width: 96, alignment: .leading)
                    GeometryReader { g in
                        Capsule().fill(Color.white.opacity(0.1))
                            .overlay(alignment: .leading) { Capsule().fill(slot.map(FantasyStyle.categoryColor) ?? store.clubColor).frame(width: g.size.width * CGFloat(s.skills[k] ?? 0) / 100) }
                    }
                    .frame(height: 5)
                    Text("\(s.skills[k] ?? 0)").font(.system(size: 18, weight: .heavy).width(.expanded)).monospacedDigit().frame(width: 38, alignment: .trailing)
                }
                .accessibilityElement(children: .combine)
            }
            if !known.isEmpty {
                Text("Ostatní dovednosti a celkové hodnocení se ukážou, až budou k zápasům počty 180 a vysokých zavření.")
                    .font(.footnote).foregroundStyle(.secondary)
            } else if s.limitedData || s.ovr == nil {
                Label(s.ovr == nil ? "Hráč zatím nemá dost ověřených zápasů. Dovednosti se ukážou, až přibudou." : "Málo zápasů s podrobnými statistikami, hodnoty se ještě můžou hodně změnit.",
                      systemImage: "chart.bar.xaxis")
                    .font(.footnote).foregroundStyle(.secondary)
            }
        }
    }

    private func positions(_ d: FantasyPlayerTactical) -> some View {
        panel("Pozice", d.fit.bestPosition.map { "nejlepší je \(FantasySlot.name($0))" }) {
            ForEach(FantasyPosition.allCases) { p in
                let v = d.fit.positions[p.rawValue]
                let color = FantasyStyle.categoryColor(p.rawValue)
                HStack(spacing: 10) {
                    FantasyPositionIcon(code: p.rawValue, size: 15).foregroundStyle(color)
                    VStack(alignment: .leading, spacing: 5) {
                        HStack(spacing: 6) {
                            Text(p.name).font(.subheadline.weight(.bold))
                            if d.fit.bestPosition == p.rawValue { Image(systemName: "star.fill").font(.caption2).foregroundStyle(color).accessibilityLabel("nejlepší pozice") }
                        }
                        GeometryReader { g in
                            Capsule().fill(Color.white.opacity(0.1))
                                .overlay(alignment: .leading) { Capsule().fill(color).frame(width: g.size.width * CGFloat(v?.fit ?? 0) / 100) }
                        }
                        .frame(height: 5)
                    }
                    Text(v?.fit.map(String.init) ?? "—").font(.system(size: 18, weight: .heavy).width(.expanded)).monospacedDigit().frame(width: 38, alignment: .trailing)
                    VStack(alignment: .trailing, spacing: 0) {
                        Text(v?.expectedPoints.map { "\(FantasyText.points($0.rounded())) b." } ?? "—").font(.subheadline.weight(.bold)).monospacedDigit()
                            .foregroundStyle(v?.reliable == true ? .white : .white.opacity(0.65))
                        Text(v?.averagePoints.map { "Ø \(FantasyText.points($0.rounded()))" } ?? "bez bodů").font(.caption2).foregroundStyle(.secondary)
                    }
                    .frame(width: 58, alignment: .trailing)
                }
                .accessibilityElement(children: .combine)
            }
            Text("Vlevo vhodnost 0–99, vpravo očekávané body v příštím kole a průměr za sezónu. Captain má díky dvojnásobku víc bodů u každého, proto se vhodnost počítá zvlášť.")
                .font(.footnote).foregroundStyle(.secondary)
        }
    }

    /// Co by hráč v posledních kolech přinesl: vybíráš-li pro pozici, sloupce jen pro ni, jinak všechny pozice.
    @ViewBuilder private func performance(_ rows: [FantasyPlayerTactical.Performance.Round]) -> some View {
        if let slot, rows.contains(where: { $0.points[slot] != nil }) { columns(rows, slot) } else { grid(rows) }
    }

    private func columns(_ rows: [FantasyPlayerTactical.Performance.Round], _ slot: String) -> some View {
        let shown = rows.prefix(8).sorted { $0.sequence < $1.sequence }
        let color = FantasyStyle.categoryColor(slot)
        return panel("Body na pozici \(FantasySlot.name(slot))", "poslední kola") {
            Chart(shown) { r in
                if let points = r.points[slot] {
                    BarMark(x: .value("Kolo", "\(r.sequence)."), y: .value("Body", points), width: .ratio(0.6))
                        .foregroundStyle(color.opacity(r.id == shown.last?.id ? 1 : 0.55))
                        .cornerRadius(6)
                        .annotation(position: .top, spacing: 4) {
                            Text(FantasyText.points(points.rounded())).font(.caption.weight(.heavy)).monospacedDigit().foregroundStyle(.white)
                        }
                }
            }
            .chartYAxis(.hidden)
            .chartXAxis { AxisMarks { _ in AxisValueLabel().foregroundStyle(Color.white.opacity(0.6)) } }
            .frame(height: 150)
        }
    }

    private func grid(_ rows: [FantasyPlayerTactical.Performance.Round]) -> some View {
        panel("Body na pozicích", "poslední kola") {
            Grid(horizontalSpacing: 4, verticalSpacing: 8) {
                GridRow {
                    Text("Kolo").font(.caption).foregroundStyle(.secondary).gridColumnAlignment(.leading)
                    ForEach(FantasyPosition.allCases) { p in
                        FantasyPositionIcon(code: p.rawValue, size: 13).foregroundStyle(FantasyStyle.categoryColor(p.rawValue)).frame(maxWidth: .infinity)
                    }
                }
                ForEach(rows.prefix(6)) { r in
                    GridRow {
                        Text("\(r.sequence).").font(.footnote.weight(.semibold)).foregroundStyle(.secondary)
                        ForEach(FantasyPosition.allCases) { p in
                            Text(r.points[p.rawValue].map { FantasyText.points($0.rounded()) } ?? "—").font(.footnote.weight(.bold)).monospacedDigit().frame(maxWidth: .infinity)
                        }
                    }
                }
            }
        }
    }

    private func matches(_ rows: [FantasyPlayerTactical.Match]) -> some View {
        panel("Poslední zápasy") {
            ForEach(Array(rows.prefix(8).enumerated()), id: \.offset) { _, m in
                HStack(spacing: 12) {
                    Text(m.won ? "V" : "P").font(.system(size: 12, weight: .black)).foregroundStyle(m.won ? .black : .white)
                        .frame(width: 24, height: 24)
                        .background(m.won ? Theme.positive : Color.white.opacity(0.16), in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                        .accessibilityLabel(m.won ? "výhra" : "prohra")
                    VStack(alignment: .leading, spacing: 1) {
                        Text(m.opponent ?? "Neznámý soupeř").font(.subheadline.weight(.bold))
                        Text([m.average.map { "průměr \(FantasyText.points(($0 * 10).rounded() / 10))" }, m.maximums.map { "\($0)× 180" }, m.highCheckouts.map { "\($0)× 100+" }]
                            .compactMap { $0 }.joined(separator: " · ").ifEmpty("\(m.tournament), bez podrobných statistik"))
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    .lineLimit(1)
                    Spacer(minLength: 4)
                    Text(m.score?.replacingOccurrences(of: ":", with: " : ") ?? "").font(.system(size: 15, weight: .heavy).width(.expanded)).monospacedDigit()
                }
                .accessibilityElement(children: .combine)
            }
        }
    }

    private var price: some View {
        panel("Vývoj ceny", prices.last?.price.display) {
            let points = Array(prices.enumerated())
            let values = prices.map { Double($0.price.amount) / 1_000_000 }
            let low = values.min() ?? 0, high = values.max() ?? 1
            let pad = max((high - low) * 0.2, 0.25)
            Chart(points, id: \.offset) { i, p in
                LineMark(x: .value("Změna", i), y: .value("Cena", Double(p.price.amount) / 1_000_000))
                    .interpolationMethod(.stepEnd)
                    .foregroundStyle(store.clubColor)
                    .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round))
            }
            .chartXAxis(.hidden)
            .chartYAxis {
                AxisMarks(values: .automatic(desiredCount: 3)) { v in
                    AxisGridLine().foregroundStyle(Color.white.opacity(0.1))
                    AxisValueLabel { if let d = v.as(Double.self) { Text(FantasyMoney.estimate(Int(d * 1_000_000)).display) } }
                }
            }
            .chartYScale(domain: (low - pad)...(high + pad))
            .frame(height: 120)
        }
    }

    private func upcoming(_ rows: [FantasyPlayerTactical.Upcoming]) -> some View {
        panel("Nadcházející turnaje") {
            ForEach(rows, id: \.self) { u in
                HStack {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(u.name).font(.subheadline.weight(.bold)).lineLimit(2)
                        if let d = FantasyText.date(u.startDate) { Text(d.formatted(.dateTime.day().month(.wide))).font(.caption).foregroundStyle(.secondary) }
                    }
                    Spacer(minLength: 8)
                    Text(FantasyText.entryShort(u.entryStatus)).font(.caption.weight(.bold)).foregroundStyle(u.entryStatus == "CONFIRMED" ? Theme.positive : .orange)
                }
                .accessibilityElement(children: .combine)
            }
        }
    }
}

private extension String {
    func ifEmpty(_ other: String) -> String { isEmpty ? other : self }
}

// MARK: - Trh

enum FantasyTacticalText {
    static let sorts = [("fit", "Nejvhodnější"), ("expected", "Nejvíc očekávaných bodů"), ("skill", "Podle dovednosti"), ("points", "Nejvíc bodů na pozici"), ("value", "Nejlepší hodnota"),
                        ("ovr", "Nejvyšší OVR"), ("form", "Nejlepší forma"), ("maximums", "Nejvíc 180 na leg"), ("price", "Nejdražší"), ("price_asc", "Nejlevnější"), ("name", "Podle jména")]

    static func badge(_ code: String) -> (name: String, symbol: String) {
        switch code {
        case "BEST_CAPTAIN": ("Best Captain", "crown.fill")
        case "POWER_BEAST": ("Power Beast", "bolt.fill")
        case "CLINICAL_FINISHER": ("Clinical Finisher", "target")
        case "ELITE_SNIPER": ("Elite Sniper", "scope")
        case "PROVEN_WARRIOR": ("Proven Warrior", "shield.lefthalf.filled")
        case "HIDDEN_GEM": ("Hidden Gem", "diamond.fill")
        case "BEST_VALUE": ("Best Value", "sterlingsign.circle.fill")
        case "RISING_STAR": ("Rising Star", "arrow.up.right")
        case "IN_FORM": ("In Form", "flame.fill")
        default: (code, "seal.fill")
        }
    }
    static let badges = ["BEST_CAPTAIN", "POWER_BEAST", "CLINICAL_FINISHER", "ELITE_SNIPER", "PROVEN_WARRIOR", "HIDDEN_GEM", "BEST_VALUE", "RISING_STAR", "IN_FORM"]
}

/// Druhý řádek hráče v nabídce: vhodnost, dovednost pozice a očekávané body; hráč ze sestavy ukazuje svoje místo.
struct FantasyTacticalLine: View {
    var player: FantasyMarketPlayer
    var slot: String
    @EnvironmentObject private var store: FantasyStore

    var body: some View {
        let t = player.tactical
        let here = t?.positions[slot]
        let skill = FantasyPosition(rawValue: slot)?.skill ?? .leadership
        let skillText = t?.skills[skill].map { "\(skill.name) \($0)" }
        // V úzkém řádku zbude to hlavní: vhodnost a očekávané body
        ViewThatFits(in: .horizontal) {
            line(here, skillText: skillText)
            line(here, skillText: nil)
            line(here, skillText: nil, expected: "")
            line(here, skillText: nil, fit: "", expected: "")
            line(here, skillText: nil, fit: "", expected: nil)
        }
        .font(.footnote.weight(.semibold))
        .foregroundStyle(.secondary)
        .lineLimit(1)
    }

    private func line(_ here: FantasyTactical.Position?, skillText: String?, fit fitLabel: String = " vhodnost", expected: String? = "čekáme ") -> some View {
        HStack(spacing: 8) {
            if let seat = store.slot(of: player.playerId) {
                HStack(spacing: 3) { FantasyPositionIcon(code: seat, size: 11); Text(FantasySlot.name(seat)) }.fixedSize()
                    .foregroundStyle(FantasyStyle.categoryColor(seat))
            } else if player.entryStatus == "UNCONFIRMED" {
                Text("Účast nejistá").foregroundStyle(.orange)
            }
            if let fit = here?.fit {
                (Text("\(fit)").fontWeight(.heavy).foregroundStyle(FantasyStyle.categoryColor(slot)) + Text(fitLabel))
                if let skillText { Text(skillText) }
                if let expected, let e = here?.expectedPoints { Text("\(expected)\(FantasyText.points(e.rounded())) b.") }
            } else {
                Text("Málo dat")
            }
        }
    }
}

/// Filtry trhu Tactical Five.
struct FantasyMarketFilterSheet: View {
    var slot: String
    @Binding var filter: FantasyMarketFilter
    @Environment(\.dismiss) private var dismiss

    private static let countries = ["ENG", "NED", "SCO", "WAL", "NIR", "IRL", "GER", "BEL", "AUT", "CZE", "POL", "AUS", "SWE", "POR", "USA", "CAN"]

    var body: some View {
        let skill = FantasyPosition(rawValue: slot)?.skill.name ?? "Dovednost"
        NavigationStack {
            Form {
                Section("Cena a pořadí") {
                    choice("Cena nejvýš", $filter.maxPrice, [5, 10, 15, 20, 25, 30].map { $0 * 1_000_000 }) { "£\($0 / 1_000_000)M" }
                    choice("Cena nejméně", $filter.minPrice, [5, 10, 15, 20, 25].map { $0 * 1_000_000 }) { "£\($0 / 1_000_000)M" }
                    choice("Žebříček do", $filter.maxRank, [16, 32, 64, 128]) { "\($0). místa" }
                    choice("Vývoj ceny", $filter.trend, ["up", "down"]) { $0 == "up" ? "Roste" : "Klesá" }
                }
                Section(FantasySlot.name(slot)) {
                    choice("Vhodnost od", $filter.minFit, [50, 60, 70, 80, 90]) { "\($0)" }
                    choice("\(skill) od", $filter.minSkill, [50, 60, 70, 80, 90]) { "\($0)" }
                    choice("Očekávané body od", $filter.minExpected, [10, 20, 30, 40, 60]) { "\($0)" }
                    choice("Hodnota od", $filter.minValue, [50, 70, 80, 90]) { "\($0)" }
                }
                Section("Hráč") {
                    choice("OVR od", $filter.minOvr, [50, 60, 70, 80, 90]) { "\($0)" }
                    choice("Forma od", $filter.minForm, [50, 70, 90]) { "\($0)" }
                    choice("Země", $filter.country, Self.countries) { $0 }
                    choice("Odznak", $filter.badge, FantasyTacticalText.badges) { FantasyTacticalText.badge($0).name }
                }
            }
            .navigationTitle("Filtry")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { Button("Vymazat") { filter = .init() }.disabled(filter.count == 0).tint(FantasyStyle.bar) }
                ToolbarItem(placement: .topBarTrailing) { Button("Hotovo") { dismiss() }.tint(FantasyStyle.bar) }
            }
        }
        .environment(\.colorScheme, .dark)
    }

    private func choice<V: Hashable>(_ title: String, _ value: Binding<V?>, _ options: [V], _ label: @escaping (V) -> String) -> some View {
        Picker(title, selection: value) {
            Text("Nezáleží").tag(V?.none)
            ForEach(options, id: \.self) { Text(label($0)).tag(V?.some($0)) }
        }
    }
}
