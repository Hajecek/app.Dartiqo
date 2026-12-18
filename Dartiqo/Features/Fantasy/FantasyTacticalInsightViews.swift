import SwiftUI

// MARK: - Rozbor sestavy

/// Rozbor uložené sestavy: lepší rozmístění, síla pozic, kdo nehraje a přestupy, které se vyplatí.
/// Nic se nestane samo, každý návrh se jen připraví jako neuložená změna.
struct FantasyAnalysisSheet: View {
    @EnvironmentObject private var store: FantasyStore
    @EnvironmentObject private var appStore: AppStore
    @Environment(\.dismiss) private var dismiss
    @State private var analysis: FantasyAnalysis?
    @State private var failed: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    if let a = analysis {
                        if store.hasDraft {
                            Text("Rozbor vychází z uložené sestavy, neuložené změny v něm nejsou.").font(.footnote).foregroundStyle(.secondary)
                                .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 4)
                        }
                        if !a.warnings.isEmpty { warnings(a.warnings) }
                        if let o = a.optimizer { optimizer(o) }
                        positions(a.positions)
                        transfers(a.smartTransfers)
                    } else if let failed {
                        FantasyPlaceholder(symbol: "chart.bar.xaxis", title: "Rozbor není k dispozici", text: failed).padding(.top, 40)
                        Button("Zkusit znovu") { Task { await load() } }.buttonStyle(.glass)
                    } else {
                        ForEach([180, 260, 160], id: \.self) { h in
                            RoundedRectangle(cornerRadius: 24, style: .continuous).fill(FantasyStyle.surface).frame(height: h)
                        }
                    }
                }
                .padding(16)
                .frame(maxWidth: 700)
                .frame(maxWidth: .infinity)
            }
            .scrollIndicators(.hidden)
            .foregroundStyle(.white)
            .background(Color.black)
            .navigationTitle("Rozbor sestavy")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarLeading) { Button("Zavřít", systemImage: "xmark") { dismiss() }.tint(FantasyStyle.bar) } }
        }
        .environment(\.colorScheme, .dark)
        .task { await load() }
    }

    private func load() async {
        failed = nil
        do { analysis = try await store.backend?.analysis() } catch { if !Task.isCancelled { failed = error.localizedDescription } }
    }

    private func panel<C: View>(_ title: String, _ text: String? = nil, @ViewBuilder content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.title3.weight(.bold)).accessibilityAddTraits(.isHeader)
                if let text { Text(text).font(.subheadline).foregroundStyle(.secondary) }
            }
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(FantasyStyle.surface, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private func warnings(_ rows: [FantasyAnalysis.Warning]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(rows) { Label($0.message, systemImage: "exclamationmark.triangle.fill") }
        }
        .font(.subheadline.weight(.semibold))
        .foregroundStyle(.orange)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Color.orange.opacity(0.13), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    // MARK: Optimizer

    @ViewBuilder private func optimizer(_ o: FantasyOptimizer) -> some View {
        if !o.available {
            panel("Rozmístění", "Hráči zatím nemají dost ověřených zápasů, podle kterých by šlo radit.") { EmptyView() }
        } else if o.changes.isEmpty {
            panel("Rozmístění", "Tvoji hráči už stojí na nejlepších pozicích ze všech 120 možností.") {
                if let e = o.currentExpected { Text("\(FantasyText.points(e.rounded())) očekávaných bodů").font(.system(size: 20, weight: .heavy).width(.expanded)) }
            }
        } else {
            panel("Lepší rozmístění", o.basis == "EXPECTED" ? "Nejlepší ze 120 možností podle očekávaných bodů. Výměna pozic je zdarma." : "Podle vhodnosti na pozice. Na odhad bodů je zatím málo dat.") {
                if let a = o.currentExpected, let b = o.recommendedExpected, let d = o.difference {
                    HStack(alignment: .firstTextBaseline, spacing: 10) {
                        Text(FantasyText.points(a.rounded())).foregroundStyle(.secondary)
                        Image(systemName: "arrow.right").font(.headline).foregroundStyle(.secondary)
                        Text(FantasyText.points(b.rounded()))
                        Text("+\(FantasyText.points(d)) b.").font(.headline).foregroundStyle(Theme.positive)
                    }
                    .font(FantasyStyle.display(32))
                    .kerning(-1)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Z \(FantasyText.points(a.rounded())) na \(FantasyText.points(b.rounded())) očekávaných bodů")
                }
                ForEach(o.changes) { c in
                    HStack(spacing: 10) {
                        HStack(spacing: 4) {
                            FantasyPositionIcon(code: c.from, size: 14).foregroundStyle(FantasyStyle.categoryColor(c.from)).opacity(0.6)
                            Image(systemName: "arrow.right").font(.caption2.weight(.bold)).foregroundStyle(.secondary)
                            FantasyPositionIcon(code: c.to, size: 16).foregroundStyle(FantasyStyle.categoryColor(c.to))
                        }
                        VStack(alignment: .leading, spacing: 1) {
                            Text("\(c.name) na \(FantasySlot.name(c.to))").font(.subheadline.weight(.bold))
                            Text(c.reason).font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer(minLength: 0)
                    }
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .accessibilityElement(children: .combine)
                }
                if store.team?.editable == true {
                    Button("Převzít rozmístění") {
                        appStore.tapHaptic(.medium)
                        dismiss()
                        // Až po zavření, ať je na rozestavení vidět, jak se hráči přesunou
                        Task { [store] in
                            try? await Task.sleep(for: .milliseconds(420))
                            store.discardDraft()
                            store.applyPositions(o.recommended)
                        }
                    }
                    .buttonStyle(FantasyPrimaryButtonStyle())
                }
            }
        }
    }

    // MARK: Síla pozic

    private func positions(_ rows: [FantasyAnalysis.Position]) -> some View {
        panel("Síla pozic") {
            ForEach(rows) { r in
                let color = FantasyStyle.categoryColor(r.position)
                HStack(spacing: 12) {
                    FantasyPositionIcon(code: r.position, size: 16).foregroundStyle(color)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(r.name).font(.subheadline.weight(.bold)).lineLimit(1)
                        GeometryReader { g in
                            Capsule().fill(Color.white.opacity(0.1))
                                .overlay(alignment: .leading) { Capsule().fill(color).frame(width: g.size.width * CGFloat(r.fit ?? 0) / 100) }
                        }
                        .frame(height: 5)
                        if let b = r.bestPosition, b != r.position {
                            Text("Víc mu sedí \(FantasySlot.name(b))").font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    VStack(alignment: .trailing, spacing: 1) {
                        Text(rating(r.rating).0).font(.subheadline.weight(.heavy)).foregroundStyle(rating(r.rating).1)
                        Text(r.expectedPoints.map { "\(FantasyText.points($0.rounded())) b." } ?? "bez odhadu").font(.caption).foregroundStyle(.secondary)
                    }
                    .frame(width: 78, alignment: .trailing)
                }
                .accessibilityElement(children: .combine)
            }
        }
    }

    private func rating(_ code: String) -> (String, Color) {
        switch code {
        case "STRONG": ("Silná", Theme.positive)
        case "SOLID": ("Solidní", .white)
        case "WEAK": ("Slabá", .orange)
        default: ("Bez dat", .secondary)
        }
    }

    // MARK: Přestupy

    private func transfers(_ rows: [FantasyAnalysis.Transfer]) -> some View {
        panel("Chytré přestupy", rows.isEmpty ? "Teď žádný přestup nepřinese aspoň 2 očekávané body navíc." : "Vejdou se do rozpočtu a mají počítat víc bodů i po případné penalizaci.") {
            ForEach(rows) { t in
                let color = FantasyStyle.categoryColor(t.position)
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 8) {
                        FantasyPositionIcon(code: t.position, size: 14)
                        Text(FantasySlot.name(t.position)).font(.subheadline.weight(.heavy))
                        Spacer()
                        Text("+\(FantasyText.points(t.gain)) b.").font(.headline.weight(.heavy)).foregroundStyle(Theme.positive)
                    }
                    .foregroundStyle(color)
                    HStack(spacing: 10) {
                        side(t.out.name, "\(FantasyText.points(t.out.expectedPoints.rounded())) b.", t.out.sellingPrice.display)
                        Image(systemName: "arrow.right").font(.subheadline.weight(.bold)).foregroundStyle(.secondary)
                        side(t.incoming.name, "\(FantasyText.points(t.incoming.expectedPoints.rounded())) b.", t.incoming.price.display)
                    }
                    HStack {
                        Text([t.mandatory ? "výměna zdarma" : t.penalty > 0 ? "po odečtení −\(FantasyText.points(t.penalty)) b." : "volný přestup", "zbude \(t.cashAfter.display)"].joined(separator: " · "))
                            .font(.caption).foregroundStyle(.secondary)
                        Spacer()
                        if store.team?.editable == true {
                            Button("Připravit") { prepare(t) }
                                .font(.subheadline.weight(.bold)).foregroundStyle(.black)
                                .padding(.horizontal, 16).frame(minHeight: 36).background(color, in: Capsule())
                                .buttonStyle(FantasyPressStyle())
                                .accessibilityLabel("Připravit přestup \(t.out.name) za \(t.incoming.name)")
                        }
                    }
                }
                .padding(14)
                .background(color.opacity(0.1), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            }
        }
    }

    private func side(_ name: String, _ points: String, _ price: String) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(FantasyJersey.surname(name)).font(.subheadline.weight(.bold))
            Text("čekáme \(points) · \(price)").font(.caption).foregroundStyle(.secondary)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func prepare(_ t: FantasyAnalysis.Transfer) {
        appStore.tapHaptic(.medium)
        // Na místě, kde prodávaný hráč právě je (pozice se mohly mezitím vyměnit)
        let slot = store.slot(of: t.out.playerId) ?? t.position
        store.pick(FantasyMarketPlayer(playerId: t.incoming.playerId, name: t.incoming.name, country: t.incoming.country, category: "", price: t.incoming.price,
                                       entryStatus: "CONFIRMED", events: .init(entered: 1, total: 1), photo: t.incoming.photo, tactical: t.incoming.tactical), slot: slot)
        dismiss()
    }
}

// MARK: - Statistiky manažera

/// Jak se daří jednotlivým pozicím proti ostatním manažerům, nejlepší tahy a speciální žebříčky.
struct FantasyTacticalStatsSheet: View {
    @EnvironmentObject private var store: FantasyStore
    @Environment(\.dismiss) private var dismiss
    @State private var stats: FantasyTacticalStats?
    @State private var failed = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    if let s = stats {
                        if s.positions.allSatisfy({ $0.gameweeks == 0 }) {
                            FantasyPlaceholder(symbol: "chart.bar.xaxis", title: "Zatím bez statistik", text: "Objeví se po prvním vyhodnoceném kole.").padding(.top, 40)
                        } else {
                            positions(s)
                            if s.bestPick != nil || s.bestTransfer != nil { best(s) }
                        }
                        if !s.boards.isEmpty { boards(s.boards) }
                        if !s.positionChanges.isEmpty { changes(s.positionChanges) }
                    } else if failed {
                        FantasyPlaceholder(symbol: "wifi.exclamationmark", title: "Nepodařilo se načíst", tint: .orange)
                        Button("Zkusit znovu") { Task { await load() } }.buttonStyle(.glass).frame(maxWidth: .infinity)
                    } else {
                        ForEach([300, 160], id: \.self) { h in RoundedRectangle(cornerRadius: 24, style: .continuous).fill(FantasyStyle.surface).frame(height: h) }
                    }
                }
                .padding(16)
                .frame(maxWidth: 700)
                .frame(maxWidth: .infinity)
            }
            .scrollIndicators(.hidden)
            .foregroundStyle(.white)
            .background(Color.black)
            .navigationTitle("Taktika sezóny")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarLeading) { Button("Zavřít", systemImage: "xmark") { dismiss() }.tint(FantasyStyle.bar) } }
        }
        .environment(\.colorScheme, .dark)
        .task { await load() }
    }

    private func load() async {
        failed = false
        do { stats = try await store.backend?.tacticalStats() } catch { failed = !Task.isCancelled }
    }

    private func panel<C: View>(_ title: String, _ trailing: String? = nil, @ViewBuilder content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                Text(title).font(.title3.weight(.bold)).accessibilityAddTraits(.isHeader)
                Spacer(minLength: 8)
                if let trailing { Text(trailing).font(.footnote).foregroundStyle(.secondary) }
            }
            content()
        }
        .padding(18)
        .background(FantasyStyle.surface, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private func positions(_ s: FantasyTacticalStats) -> some View {
        let top = max(s.positions.flatMap { [$0.average ?? 0, $0.managerAverage ?? 0] }.max() ?? 1, 1)
        return panel("Průměr pozic na kolo") {
            ForEach(s.positions) { p in
                let color = FantasyStyle.categoryColor(p.code)
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 8) {
                        FantasyPositionIcon(code: p.code, size: 14).foregroundStyle(color)
                        Text(FantasySlot.name(p.code)).font(.subheadline.weight(.bold))
                        if s.bestPosition == p.code { Text("tvoje nejsilnější").font(.caption.weight(.semibold)).foregroundStyle(color) }
                        Spacer(minLength: 4)
                        Text(p.average.map { FantasyText.points($0) } ?? "—").font(.system(size: 17, weight: .heavy).width(.expanded)).monospacedDigit()
                    }
                    GeometryReader { g in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Color.white.opacity(0.1))
                            Capsule().fill(color).frame(width: g.size.width * max(0, p.average ?? 0) / top)
                            if let m = p.managerAverage { Rectangle().fill(.white).frame(width: 2, height: 14).offset(x: g.size.width * max(0, m) / top - 1) }
                        }
                        .frame(maxHeight: .infinity)
                    }
                    .frame(height: 8)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(FantasySlot.name(p.code)): průměr \(FantasyText.points(p.average)), ostatní manažeři \(FantasyText.points(p.managerAverage))")
            }
            Text("Bílá čárka je průměr všech manažerů.").font(.footnote).foregroundStyle(.secondary)
            HStack {
                FantasyStat(label: "Navíc za pozice", value: s.specializationPoints.map { "\(FantasyText.points($0)) b." } ?? "—")
                FantasyStat(label: "Zisk z prodejů", value: s.realizedProfit?.display ?? "—")
            }
        }
    }

    private func best(_ s: FantasyTacticalStats) -> some View {
        panel("Nejlepší tahy") {
            if let p = s.bestPick {
                move("Volba kola", "\(p.player.name) na pozici \(FantasySlot.name(p.position))", "\(FantasyText.points(p.points)) b.")
            }
            if let t = s.bestTransfer {
                move("Přestup", t.player.name + (t.sold.map { " místo \($0)" } ?? ""), "\(FantasyText.points(t.points)) b.")
            }
        }
    }

    private func move(_ label: String, _ text: String, _ value: String) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 1) {
                Text(label).font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                Text(text).font(.subheadline.weight(.bold)).lineLimit(2)
            }
            Spacer(minLength: 8)
            Text(value).font(.system(size: 17, weight: .heavy).width(.expanded)).monospacedDigit()
        }
        .accessibilityElement(children: .combine)
    }

    private func boards(_ rows: [FantasyTacticalStats.Board]) -> some View {
        panel("Speciální žebříčky", "neovlivňují hlavní pořadí") {
            ForEach(rows) { b in
                HStack(spacing: 10) {
                    Group {
                        if FantasyPosition(rawValue: b.code) != nil { FantasyPositionIcon(code: b.code, size: 15) } else { Image(systemName: "brain.fill") }
                    }
                    .foregroundStyle(FantasyStyle.categoryColor(b.code))
                    .frame(width: 24)
                    Text(b.name).font(.subheadline.weight(.bold))
                    Spacer()
                    Text(b.points.map { "\(FantasyText.points($0)) b." } ?? "").font(.footnote).foregroundStyle(.secondary)
                    Text(b.rank.map { "\($0)." } ?? "—").font(.system(size: 17, weight: .heavy).width(.expanded)).frame(minWidth: 48, alignment: .trailing)
                }
                .accessibilityElement(children: .combine)
            }
        }
    }

    private func changes(_ rows: [FantasyTacticalStats.Change]) -> some View {
        panel("Změny pozic") {
            ForEach(Array(rows.prefix(10).enumerated()), id: \.offset) { _, c in
                HStack(spacing: 8) {
                    Text(c.player.name).font(.subheadline.weight(.semibold)).lineLimit(1)
                    Spacer(minLength: 8)
                    if let f = c.from { FantasyPositionIcon(code: f, size: 13).foregroundStyle(FantasyStyle.categoryColor(f)).opacity(0.6) }
                    Image(systemName: "arrow.right").font(.caption2).foregroundStyle(.secondary)
                    if let t = c.to { FantasyPositionIcon(code: t, size: 13).foregroundStyle(FantasyStyle.categoryColor(t)) }
                    if let q = c.sequence { Text("kolo \(q)").font(.caption).foregroundStyle(.secondary).frame(width: 56, alignment: .trailing) }
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(c.player.name) z \(c.from.map(FantasySlot.name) ?? "") na \(c.to.map(FantasySlot.name) ?? "")")
            }
        }
    }
}
