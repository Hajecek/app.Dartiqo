import SwiftUI
import Charts

/// Peníze: zůstatek, prize money v sezóně, výsledky s výplatami, příjmy a výdaje, sponzoři, pohyby.
struct CareerMoneyView: View {
    @EnvironmentObject private var store: CareerStore
    @State private var finance: CareerFinance?
    @State private var history: CareerHistory?
    @State private var error: String?
    @State private var actionError: String?

    var body: some View {
        List {
            if let f = finance {
                balance(f)
                prizeChart
                results
                breakdown(f)
                sponsors(f)
                transactions(f)
            } else if let error {
                ContentUnavailableView("Finance se nepodařilo načíst", systemImage: "exclamationmark.triangle", description: Text(error))
                    .listRowBackground(Color.clear)
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Peníze")
        .overlay { if finance == nil && error == nil { ProgressView() } }
        .refreshable {
            await store.reload()
            await load()
        }
        .task(id: store.revision) { await load() }
    }

    // MARK: Zůstatek

    private func balance(_ f: CareerFinance) -> some View {
        Section {
            VStack(alignment: .leading, spacing: 4) {
                Text("Zůstatek").font(.subheadline).foregroundStyle(.secondary)
                Text(CareerText.money(f.balance))
                    .font(.system(size: 40, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(f.balance < 0 ? .red : .primary)
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
            }
            .padding(.vertical, 4)
            LabeledContent("Prize money celkem", value: CareerText.money(f.careerEarnings))
            if let p = f.prizeMoney {
                LabeledContent("Z rankingových turnajů", value: CareerText.money(p.ranking))
                LabeledContent("Z nerankingových turnajů", value: CareerText.money(p.nonRanking))
            }
        }
    }

    // MARK: Prize money v sezóně

    private struct Point: Identifiable {
        var date: Date
        var total: Double
        var id: Date { date }
    }

    @ViewBuilder
    private var prizeChart: some View {
        let paid = (history?.results ?? []).filter { $0.prize > 0 }
        if paid.count >= 1, let season = store.state?.career.currentSeason {
            let points = cumulative(paid, season: season)
            Section {
                Chart(points) { p in
                    AreaMark(x: .value("Datum", p.date), y: .value("Prize money", p.total))
                        .interpolationMethod(.stepEnd)
                        .foregroundStyle(LinearGradient(colors: [Theme.accentFill.opacity(0.35), Theme.accentFill.opacity(0.02)], startPoint: .top, endPoint: .bottom))
                    LineMark(x: .value("Datum", p.date), y: .value("Prize money", p.total))
                        .interpolationMethod(.stepEnd)
                        .foregroundStyle(Theme.accent)
                }
                .chartYAxis {
                    AxisMarks { value in
                        AxisGridLine()
                        AxisValueLabel { if let v = value.as(Double.self) { Text(CareerText.compactMoney(v)) } }
                    }
                }
                .chartXScale(domain: seasonDomain(season, points: points))
                .chartXAxis {
                    AxisMarks(values: .stride(by: .month, count: 2)) { _ in
                        AxisGridLine()
                        AxisValueLabel(format: .dateTime.month(.abbreviated), centered: false)
                    }
                }
                .frame(height: 180)
                .padding(.vertical, 6)
                .accessibilityLabel("Prize money v sezóně celkem \(CareerText.money(points.last?.total ?? 0))")
            } header: {
                Text(verbatim: "Prize money v sezóně \(season)")
            }
        }
    }

    /// Celá sezóna (leden až prosinec, případně do konce MS v lednu).
    private func seasonDomain(_ season: Int, points: [Point]) -> ClosedRange<Date> {
        let start = CareerText.gameDate("\(season)-01-01") ?? Date()
        let end = max(CareerText.gameDate("\(season)-12-31") ?? start, points.last?.date ?? start)
        return start...end
    }

    private func cumulative(_ results: [CareerHistory.Result], season: Int) -> [Point] {
        var total = 0.0
        var out: [Point] = []
        if let start = CareerText.gameDate("\(season)-01-01") { out.append(Point(date: start, total: 0)) }
        for r in results.sorted(by: { $0.date < $1.date }) {
            guard let d = CareerText.gameDate(r.date) else { continue }
            total += r.prize
            out.append(Point(date: d, total: total))
        }
        if let today = store.state.flatMap({ CareerText.gameDate($0.career.currentGameDate) }), let last = out.last, today > last.date {
            out.append(Point(date: today, total: total))
        }
        return out
    }

    // MARK: Výsledky

    @ViewBuilder
    private var results: some View {
        let list = (history?.results ?? []).reversed()
        if !list.isEmpty {
            Section {
                ForEach(Array(list.prefix(12))) { r in
                    NavigationLink(value: CareerRoute.tournament(r.tournamentId)) {
                        HStack(spacing: 10) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(r.name).font(.subheadline.weight(.semibold)).lineLimit(1)
                                Text(verbatim: "\(CareerText.date(r.date, year: false)) · \(r.result ?? "–")" + (r.average.map { String(format: " · Ø %.1f", $0) } ?? ""))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                            }
                            Spacer(minLength: 4)
                            Text(r.prize > 0 ? CareerText.money(r.prize) : "–")
                                .font(.subheadline.weight(r.prize > 0 ? .semibold : .regular))
                                .monospacedDigit()
                                .foregroundStyle(r.prize > 0 ? Theme.positive : .secondary)
                        }
                    }
                }
            } header: {
                Text("Výsledky a výplaty")
            } footer: {
                if list.count > 12 { Text("Posledních 12 turnajů této sezóny.") }
            }
        }
    }

    // MARK: Příjmy a výdaje

    private struct Flow: Identifiable {
        var label: String
        var amount: Double
        var id: String { label }
    }

    @ViewBuilder
    private func breakdown(_ f: CareerFinance) -> some View {
        let flows = (f.byType?.values ?? [:])
            .filter { $0.value != 0 }
            .map { Flow(label: CareerText.transaction($0.key), amount: $0.value) }
            .sorted { $0.amount > $1.amount }
        if !flows.isEmpty {
            let peak = flows.map { abs($0.amount) }.max() ?? 1
            Section("Příjmy a výdaje") {
                ForEach(flows) { flow in
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(flow.label)
                            Spacer()
                            Text((flow.amount > 0 ? "+" : "−") + CareerText.money(abs(flow.amount)))
                                .monospacedDigit()
                                .foregroundStyle(flow.amount >= 0 ? Theme.positive : .primary)
                        }
                        .font(.subheadline)
                        GeometryReader { geo in
                            Capsule()
                                .fill(flow.amount >= 0 ? Theme.positive : Color.red.opacity(0.75))
                                .frame(width: max(4, geo.size.width * abs(flow.amount) / peak))
                        }
                        .frame(height: 4)
                        .accessibilityHidden(true)
                    }
                    .padding(.vertical, 2)
                }
            }
        }
    }

    // MARK: Sponzoři

    @ViewBuilder
    private func sponsors(_ f: CareerFinance) -> some View {
        let visible = f.sponsors.filter { $0.status == "offered" || $0.status == "active" }
        Section {
            if visible.isEmpty {
                Text("Zatím žádný sponzor. Nabídky přijdou s výsledky a postavením v žebříčku.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            ForEach(visible) { s in
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(s.name).font(.headline)
                            Text(verbatim: "\(CareerText.money(s.monthlyAmount)) měsíčně · bonus \(CareerText.money(s.winBonus)) za titul")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        if s.status == "active" {
                            Text("Aktivní").font(.caption.weight(.semibold)).foregroundStyle(Theme.positive)
                        }
                    }
                    if s.status == "offered" {
                        HStack {
                            Button("Přijmout") { Task { await sponsor(s, accept: true) } }
                                .buttonStyle(.borderedProminent)
                                .tint(Theme.accentFill)
                                .foregroundStyle(Theme.onAccent)
                            Button("Odmítnout") { Task { await sponsor(s, accept: false) } }
                                .buttonStyle(.bordered)
                        }
                        .disabled(store.busy)
                    }
                }
                .padding(.vertical, 2)
            }
            if let actionError {
                Text(actionError).font(.caption).foregroundStyle(.red)
            }
        } header: {
            Text("Sponzoři")
        }
    }

    // MARK: Pohyby

    private func transactions(_ f: CareerFinance) -> some View {
        Section("Pohyby na účtu") {
            ForEach(f.transactions.prefix(10)) { CareerTransactionRow(tx: $0) }
            if f.transactions.count > 10 || f.pages > 1 {
                NavigationLink("Všechny pohyby") { CareerTransactionsView() }
            }
        }
    }

    // MARK: Akce

    private func sponsor(_ s: CareerFinance.Sponsor, accept: Bool) async {
        actionError = await store.perform { api in try await api.sponsor(store.careerID, sponsor: s.id, accept: accept) }
    }

    private func load() async {
        guard let api = store.api else { return }
        do {
            async let f = api.finance(store.careerID)
            async let h = api.history(store.careerID)
            finance = try await f
            history = try? await h
            error = nil
        } catch {
            self.error = error.localizedDescription
        }
    }
}

struct CareerTransactionRow: View {
    let tx: CareerFinance.Transaction

    var body: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text(tx.description).font(.subheadline).lineLimit(2)
                Text(verbatim: CareerText.date(tx.date, year: false) + " · " + CareerText.transaction(tx.type) + (tx.simulated ? " · odhad" : ""))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 4)
            Text((tx.amount > 0 ? "+" : "") + CareerText.money(tx.amount).replacingOccurrences(of: "£-", with: "−£"))
                .font(.subheadline.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(tx.amount >= 0 ? Theme.positive : .primary)
        }
        .accessibilityElement(children: .combine)
    }
}

struct CareerTransactionsView: View {
    @EnvironmentObject private var store: CareerStore
    @State private var items: [CareerFinance.Transaction] = []
    @State private var page = 0
    @State private var pages = 1

    var body: some View {
        List {
            ForEach(items) { tx in
                CareerTransactionRow(tx: tx)
                    .onAppear { if tx.id == items.last?.id { Task { await more() } } }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Pohyby na účtu")
        .task { await more() }
    }

    private func more() async {
        guard page < pages, let api = store.api, let f = try? await api.finance(store.careerID, page: page + 1) else { return }
        page = f.page
        pages = f.pages
        items += f.transactions
    }
}
