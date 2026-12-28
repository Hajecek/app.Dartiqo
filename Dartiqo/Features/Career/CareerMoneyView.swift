import SwiftUI
import Charts

/// Peníze: zůstatek v barevné hlavičce, výsledky s výplatami, příjmy a výdaje, sponzoři a pohyby na účtu.
struct CareerMoneyView: View {
    @EnvironmentObject private var store: CareerStore
    @State private var finance: CareerFinance?
    @State private var history: CareerHistory?
    @State private var error: String?
    @State private var actionError: String?

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                if let f = finance {
                    hero(f)
                    results
                    flows(f)
                    sponsors(f)
                    transactions(f)
                } else if let error {
                    ContentUnavailableView("Finance se nepodařilo načíst", systemImage: "exclamationmark.triangle", description: Text(error))
                        .padding(.top, 80)
                } else {
                    ProgressView().padding(.top, 160).transition(.opacity)
                }
            }
            // Plná šířka i během načítání: jinak se ScrollView i barevné pozadí stáhnou na šířku ProgressView
            .frame(maxWidth: .infinity)
            .readableWidth()
            .padding(.horizontal, 16)
            .padding(.bottom, 24)
            .animation(.easeOut(duration: 0.25), value: finance != nil)
        }
        .background(alignment: .top) { MoneyBackdrop() }
        .background(Color.black)
        .navigationTitle("Peníze")
        .smallTitleOnPad()
        .toolbarBackground(.hidden, for: .navigationBar)
        .refreshable {
            await store.reload()
            await load()
        }
        .task(id: store.revision) { await load() }
    }

    // MARK: Hlavička

    private func hero(_ f: CareerFinance) -> some View {
        let season = store.state?.career.currentSeason ?? 0
        let seasonPrize = (history?.results ?? []).reduce(0) { $0 + $1.prize }
        let monthly = f.sponsors.filter { $0.status == "active" }.reduce(0) { $0 + $1.monthlyAmount }
        return VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Zůstatek")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.white.opacity(0.75))
                Text(CareerText.money(f.balance))
                    .font(.system(size: 48, weight: .bold))
                    .monospacedDigit()
                    .foregroundStyle(f.balance < 0 ? Color(red: 1, green: 0.55, blue: 0.5) : .white)
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)
                    .contentTransition(.numericText(value: f.balance))
            }
            HStack(spacing: 8) {
                MoneyPill(title: "Prize money", value: CareerText.compactMoney(f.careerEarnings), symbol: "trophy.fill")
                MoneyPill(title: "Sezóna \(String(season))", value: CareerText.compactMoney(seasonPrize), symbol: "calendar")
                MoneyPill(title: "Sponzoři/měs.", value: CareerText.compactMoney(monthly), symbol: "building.2.fill")
            }
            if let points = seasonPoints(), points.count > 1 {
                Chart(points) { p in
                    AreaMark(x: .value("Datum", p.date), y: .value("Prize money", p.total))
                        .interpolationMethod(.stepEnd)
                        .foregroundStyle(LinearGradient(colors: [Theme.brand.opacity(0.45), Theme.brand.opacity(0.0)], startPoint: .top, endPoint: .bottom))
                    LineMark(x: .value("Datum", p.date), y: .value("Prize money", p.total))
                        .interpolationMethod(.stepEnd)
                        .lineStyle(StrokeStyle(lineWidth: 2.5))
                        .foregroundStyle(Theme.brand)
                }
                .chartXScale(domain: seasonDomain(points))
                .chartYAxis {
                    AxisMarks(position: .trailing) { value in
                        AxisGridLine().foregroundStyle(.white.opacity(0.12))
                        AxisValueLabel { if let v = value.as(Double.self) { Text(CareerText.compactMoney(v)).foregroundStyle(.white.opacity(0.6)) } }
                    }
                }
                .chartXAxis {
                    AxisMarks(values: .stride(by: .month, count: 2)) { _ in
                        AxisValueLabel(format: .dateTime.month(.abbreviated), centered: false).foregroundStyle(.white.opacity(0.6))
                    }
                }
                .frame(height: 120)
                .accessibilityLabel("Prize money v sezóně celkem \(CareerText.money(seasonPrize))")
                Text("Prize money v sezóně \(String(season))")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.6))
            }
            if let p = f.prizeMoney {
                HStack(spacing: 6) {
                    Text("Rankingové \(CareerText.money(p.ranking))")
                    Text("·")
                    Text("Nerankingové \(CareerText.money(p.nonRanking))")
                }
                .font(.caption)
                .foregroundStyle(.white.opacity(0.7))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 4)
        .padding(.bottom, 10)
    }

    private struct Point: Identifiable {
        var date: Date
        var total: Double
        var id: Date { date }
    }

    private func seasonPoints() -> [Point]? {
        guard let season = store.state?.career.currentSeason, let start = CareerText.gameDate("\(season)-01-01") else { return nil }
        var total = 0.0
        var out = [Point(date: start, total: 0)]
        for r in (history?.results ?? []).filter({ $0.prize > 0 }).sorted(by: { $0.date < $1.date }) {
            guard let d = CareerText.gameDate(r.date) else { continue }
            total += r.prize
            out.append(Point(date: d, total: total))
        }
        if let today = store.state.flatMap({ CareerText.gameDate($0.career.currentGameDate) }), let last = out.last, today > last.date {
            out.append(Point(date: today, total: total))
        }
        return out
    }

    private func seasonDomain(_ points: [Point]) -> ClosedRange<Date> {
        let season = store.state?.career.currentSeason ?? 2026
        let start = CareerText.gameDate("\(season)-01-01") ?? Date()
        let end = max(CareerText.gameDate("\(season)-12-31") ?? start, points.last?.date ?? start)
        return start...end
    }

    // MARK: Výsledky

    @ViewBuilder
    private var results: some View {
        let list = Array((history?.results ?? []).reversed().prefix(6))
        if !list.isEmpty {
            MoneyCard(title: "Výsledky a výplaty", symbol: "rosette") {
                VStack(spacing: 0) {
                    ForEach(Array(list.enumerated()), id: \.element.id) { index, r in
                        NavigationLink(value: CareerRoute.tournament(r.tournamentId)) {
                            HStack(spacing: 12) {
                                MoneyIcon(symbol: resultSymbol(r.resultKey), color: resultColor(r.resultKey))
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(r.name).font(.subheadline.weight(.semibold)).lineLimit(1)
                                    Text(verbatim: "\(CareerText.date(r.date, year: false)) · \(r.result ?? "–")" + (r.average.map { String(format: " · Ø %.1f", $0) } ?? ""))
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                        .lineLimit(1)
                                }
                                Spacer(minLength: 6)
                                Text(r.prize > 0 ? "+" + CareerText.money(r.prize) : "–")
                                    .font(.subheadline.weight(.semibold))
                                    .monospacedDigit()
                                    .foregroundStyle(r.prize > 0 ? Theme.positive : .secondary)
                                Image(systemName: "chevron.right").font(.caption2.weight(.bold)).foregroundStyle(.tertiary)
                            }
                            .padding(.vertical, 10)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        if index < list.count - 1 { Divider().padding(.leading, 48) }
                    }
                }
            }
        }
    }

    private func resultSymbol(_ key: String?) -> String {
        switch key {
        case "winner": "trophy.fill"
        case "runner_up": "medal.fill"
        case "semi_final", "quarter_final": "star.fill"
        default: "target"
        }
    }

    private func resultColor(_ key: String?) -> Color {
        switch key {
        case "winner": Theme.brand
        case "runner_up": Color(white: 0.8)
        case "semi_final", "quarter_final": .orange
        default: .gray
        }
    }

    // MARK: Příjmy a výdaje

    private struct Flow: Identifiable {
        var type: String
        var amount: Double
        var id: String { type }
    }

    @ViewBuilder
    private func flows(_ f: CareerFinance) -> some View {
        let all = (f.byType?.values ?? [:]).filter { $0.value != 0 && $0.key != "starting_balance" }.map { Flow(type: $0.key, amount: $0.value) }
        let income = all.filter { $0.amount > 0 }.sorted { $0.amount > $1.amount }
        let expenses = all.filter { $0.amount < 0 }.sorted { $0.amount < $1.amount }
        let totalIn = income.reduce(0) { $0 + $1.amount }
        let totalOut = -expenses.reduce(0) { $0 + $1.amount }
        if !all.isEmpty {
            MoneyCard(title: "Příjmy a výdaje", symbol: "arrow.left.arrow.right") {
                VStack(alignment: .leading, spacing: 16) {
                    HStack(spacing: 10) {
                        MoneyTotal(title: "Příjmy", value: "+" + CareerText.compactMoney(totalIn), color: Theme.positive)
                        MoneyTotal(title: "Výdaje", value: "−" + CareerText.compactMoney(totalOut), color: Color(red: 1, green: 0.42, blue: 0.38))
                        MoneyTotal(title: "Bilance", value: (totalIn >= totalOut ? "+" : "−") + CareerText.compactMoney(abs(totalIn - totalOut)), color: .primary)
                    }
                    if !expenses.isEmpty {
                        HStack(alignment: .center, spacing: 16) {
                            Chart(expenses) { e in
                                SectorMark(angle: .value("Částka", -e.amount), innerRadius: .ratio(0.62), angularInset: 2)
                                    .cornerRadius(4)
                                    .foregroundStyle(TransactionStyle.color(e.type))
                            }
                            .chartLegend(.hidden)
                            .frame(width: 112, height: 112)
                            .overlay {
                                VStack(spacing: 0) {
                                    Text("Výdaje").font(.caption2).foregroundStyle(.secondary)
                                    Text(CareerText.compactMoney(totalOut)).font(.subheadline.weight(.bold)).monospacedDigit()
                                }
                            }
                            .accessibilityHidden(true)
                            VStack(alignment: .leading, spacing: 8) {
                                ForEach(expenses.prefix(5)) { e in
                                    HStack(spacing: 8) {
                                        Circle().fill(TransactionStyle.color(e.type)).frame(width: 8, height: 8)
                                        Text(CareerText.transaction(e.type)).font(.caption).lineLimit(1)
                                        Spacer(minLength: 4)
                                        Text(percent(-e.amount, of: totalOut)).font(.caption.weight(.semibold)).monospacedDigit().foregroundStyle(.secondary)
                                    }
                                }
                            }
                        }
                    }
                    if !income.isEmpty {
                        flowList("Odkud peníze přišly", income, total: totalIn)
                    }
                    if !expenses.isEmpty {
                        flowList("Kam peníze odešly", expenses, total: totalOut)
                    }
                    if let start = f.byType?.values["starting_balance"], start > 0 {
                        Text("Počáteční vklad \(CareerText.money(start)) není započítaný v příjmech.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
    }

    private func flowList(_ title: String, _ items: [Flow], total: Double) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).font(.caption.weight(.semibold)).foregroundStyle(.secondary)
            ForEach(items) { item in
                HStack(spacing: 12) {
                    MoneyIcon(symbol: TransactionStyle.symbol(item.type), color: TransactionStyle.color(item.type), size: 30)
                    VStack(alignment: .leading, spacing: 5) {
                        HStack {
                            Text(CareerText.transaction(item.type)).font(.subheadline)
                            Spacer()
                            Text((item.amount > 0 ? "+" : "−") + CareerText.money(abs(item.amount)))
                                .font(.subheadline.weight(.semibold))
                                .monospacedDigit()
                                .foregroundStyle(item.amount > 0 ? Theme.positive : .primary)
                        }
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule().fill(Color.primary.opacity(0.08))
                                Capsule()
                                    .fill(TransactionStyle.color(item.type))
                                    .frame(width: max(4, geo.size.width * abs(item.amount) / max(total, 1)))
                            }
                        }
                        .frame(height: 5)
                        .accessibilityHidden(true)
                    }
                }
                .accessibilityElement(children: .combine)
            }
        }
    }

    private func percent(_ part: Double, of total: Double) -> String {
        total > 0 ? "\(Int((part / total * 100).rounded())) %" : "–"
    }

    // MARK: Sponzoři

    @ViewBuilder
    private func sponsors(_ f: CareerFinance) -> some View {
        let offered = f.sponsors.filter { $0.status == "offered" }
        let active = f.sponsors.filter { $0.status == "active" }
        MoneyCard(title: "Sponzoři", symbol: "building.2.fill", trailing: active.isEmpty ? nil : "\(CareerText.money(active.reduce(0) { $0 + $1.monthlyAmount })) / měs.") {
            VStack(spacing: 12) {
                if offered.isEmpty && active.isEmpty {
                    HStack(spacing: 12) {
                        MoneyIcon(symbol: "building.2", color: .gray)
                        Text("Zatím žádný sponzor. Nabídky přijdou s výsledky a postavením v žebříčku.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                ForEach(offered) { s in sponsorCard(s, offer: true) }
                ForEach(active) { s in sponsorCard(s, offer: false) }
                if let actionError {
                    Label(actionError, systemImage: "exclamationmark.triangle.fill").font(.caption).foregroundStyle(.red)
                }
            }
        }
    }

    private func sponsorCard(_ s: CareerFinance.Sponsor, offer: Bool) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                SponsorMonogram(name: s.name)
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(s.name).font(.headline).lineLimit(1)
                        if let tier = s.tier {
                            Text(sponsorTier(tier))
                                .font(.caption2.weight(.semibold))
                                .padding(.horizontal, 6).padding(.vertical, 2)
                                .background(.quaternary, in: Capsule())
                        }
                    }
                    Text(offer ? "Nabídka smlouvy" : "Aktivní smlouva" + (s.startDate.map { " od \(CareerText.date($0, year: false))" } ?? ""))
                        .font(.caption)
                        .foregroundStyle(offer ? Theme.accent : Theme.positive)
                }
                Spacer(minLength: 0)
            }
            HStack(spacing: 10) {
                MoneyTotal(title: "Měsíčně", value: CareerText.money(s.monthlyAmount), color: .primary)
                MoneyTotal(title: "Bonus za titul", value: CareerText.money(s.winBonus), color: .primary)
            }
            if offer {
                HStack(spacing: 10) {
                    Button {
                        Task { await sponsor(s, accept: true) }
                    } label: {
                        Text("Přijmout").font(.subheadline.weight(.semibold)).frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(Theme.accentFill)
                    .foregroundStyle(Theme.onAccent)
                    Button {
                        Task { await sponsor(s, accept: false) }
                    } label: {
                        Text("Odmítnout").font(.subheadline.weight(.semibold)).frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .tint(.gray)
                    .foregroundStyle(.primary)
                }
                .controlSize(.large)
                .disabled(store.busy)
            }
        }
        .padding(14)
        .background(Color.primary.opacity(0.04), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(offer ? Theme.accent.opacity(0.6) : Color.clear, style: StrokeStyle(lineWidth: 1.2, dash: [5, 4]))
        }
    }

    private func sponsorTier(_ tier: String) -> String {
        ["regional": "Regionální", "national": "Národní", "international": "Mezinárodní", "global": "Globální"][tier] ?? tier.capitalized
    }

    // MARK: Pohyby

    private func transactions(_ f: CareerFinance) -> some View {
        MoneyCard(title: "Pohyby na účtu", symbol: "list.bullet.rectangle") {
            VStack(spacing: 0) {
                ForEach(Array(f.transactions.prefix(8).enumerated()), id: \.element.id) { index, tx in
                    CareerTransactionRow(tx: tx)
                        .padding(.vertical, 9)
                    if index < min(8, f.transactions.count) - 1 { Divider().padding(.leading, 48) }
                }
                if f.transactions.count > 8 || f.pages > 1 {
                    NavigationLink {
                        CareerTransactionsView()
                    } label: {
                        HStack {
                            Text("Všechny pohyby").font(.subheadline.weight(.semibold))
                            Spacer()
                            Image(systemName: "chevron.right").font(.caption.weight(.bold))
                        }
                        .foregroundStyle(Theme.accent)
                        .padding(.top, 12)
                    }
                }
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
            let loaded = try await f
            withAnimation(.snappy) { finance = loaded }
            history = try? await h
            error = nil
        } catch {
            self.error = error.localizedDescription
        }
    }
}

// MARK: - Prvky

/// Barevné pozadí od horního okraje obrazovky, které se pod obsahem ztrácí.
private struct MoneyBackdrop: View {
    var body: some View {
        ZStack(alignment: .top) {
            LinearGradient(
                colors: [Color(red: 0.04, green: 0.42, blue: 0.27), Color(red: 0.02, green: 0.24, blue: 0.16), Color(red: 0.02, green: 0.24, blue: 0.16).opacity(0)],
                startPoint: .top, endPoint: .bottom
            )
            RadialGradient(colors: [Theme.brand.opacity(0.22), .clear], center: .topTrailing, startRadius: 10, endRadius: 320)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 520)
        .ignoresSafeArea(edges: .top)
        .accessibilityHidden(true)
    }
}

private struct MoneyPill: View {
    let title: String
    let value: String
    let symbol: String

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Label(title, systemImage: symbol)
                .font(.caption2.weight(.medium))
                .foregroundStyle(.white.opacity(0.75))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Text(value)
                .font(.subheadline.weight(.bold))
                .monospacedDigit()
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 10).padding(.vertical, 9)
        .background(.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

private struct MoneyCard<Content: View>: View {
    let title: String
    let symbol: String
    var trailing: String? = nil
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Label(title, systemImage: symbol)
                    .font(.headline)
                Spacer()
                if let trailing {
                    Text(trailing).font(.subheadline.weight(.semibold)).monospacedDigit().foregroundStyle(Theme.positive)
                }
            }
            content
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }
}

private struct MoneyTotal: View {
    let title: String
    let value: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.caption).foregroundStyle(.secondary)
            Text(value).font(.headline).monospacedDigit().foregroundStyle(color).lineLimit(1).minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(Color.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

private struct MoneyIcon: View {
    let symbol: String
    let color: Color
    var size: CGFloat = 36

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: size * 0.42, weight: .semibold))
            .foregroundStyle(color)
            .frame(width: size, height: size)
            .background(color.opacity(0.16), in: RoundedRectangle(cornerRadius: size * 0.3, style: .continuous))
            .accessibilityHidden(true)
    }
}

private struct SponsorMonogram: View {
    let name: String

    var body: some View {
        let hue = Double(name.unicodeScalars.reduce(0) { ($0 &* 31 &+ Int($1.value)) & 0xFFFF } % 360) / 360
        Text(String(name.split(separator: " ").compactMap(\.first).prefix(2)).uppercased())
            .font(.system(size: 17, weight: .heavy))
            .foregroundStyle(.white)
            .frame(width: 46, height: 46)
            .background(
                LinearGradient(colors: [Color(hue: hue, saturation: 0.6, brightness: 0.75), Color(hue: hue, saturation: 0.7, brightness: 0.45)], startPoint: .topLeading, endPoint: .bottomTrailing),
                in: RoundedRectangle(cornerRadius: 13, style: .continuous)
            )
            .accessibilityHidden(true)
    }
}

/// Ikona a barva podle druhu pohybu na účtu.
enum TransactionStyle {
    static func symbol(_ type: String) -> String {
        switch type {
        case "prize_money": "trophy.fill"
        case "bonus": "star.fill"
        case "sponsor": "building.2.fill"
        case "exhibition": "sparkles"
        case "starting_balance": "banknote.fill"
        case "entry_fee": "ticket.fill"
        case "travel": "airplane"
        case "membership": "person.text.rectangle.fill"
        case "training": "figure.run"
        case "equipment": "bag.fill"
        default: "creditcard.fill"
        }
    }

    static func color(_ type: String) -> Color {
        switch type {
        case "prize_money": Theme.brand
        case "bonus": .orange
        case "sponsor": .teal
        case "exhibition": .purple
        case "starting_balance": .gray
        case "entry_fee": Color(red: 1, green: 0.42, blue: 0.38)
        case "travel": .blue
        case "membership": .cyan
        case "training": .mint
        case "equipment": .indigo
        default: .gray
        }
    }
}

struct CareerTransactionRow: View {
    let tx: CareerFinance.Transaction

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: TransactionStyle.symbol(tx.type))
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(TransactionStyle.color(tx.type))
                .frame(width: 36, height: 36)
                .background(TransactionStyle.color(tx.type).opacity(0.16), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(tx.description).font(.subheadline).lineLimit(1)
                Text(verbatim: CareerText.date(tx.date, year: false) + " · " + CareerText.transaction(tx.type) + (tx.simulated ? " · odhad" : ""))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 6)
            Text((tx.amount > 0 ? "+" : "−") + CareerText.money(abs(tx.amount)))
                .font(.subheadline.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(tx.amount >= 0 ? Theme.positive : .primary)
        }
        .accessibilityElement(children: .combine)
    }
}

/// Všechny pohyby po měsících, s filtrem příjmy / výdaje.
struct CareerTransactionsView: View {
    @EnvironmentObject private var store: CareerStore
    @State private var items: [CareerFinance.Transaction] = []
    @State private var page = 0
    @State private var pages = 1
    @State private var filter = 0

    var body: some View {
        List {
            Section {
                Picker("Filtr", selection: $filter) {
                    Text("Vše").tag(0)
                    Text("Příjmy").tag(1)
                    Text("Výdaje").tag(2)
                }
                .pickerStyle(.segmented)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
            }
            ForEach(months, id: \.self) { month in
                let rows = grouped[month] ?? []
                Section {
                    ForEach(rows) { tx in
                        CareerTransactionRow(tx: tx)
                            .onAppear { if tx.id == items.last?.id { Task { await more() } } }
                    }
                } header: {
                    HStack {
                        Text(CareerText.monthTitle(month))
                        Spacer()
                        let sum = rows.reduce(0) { $0 + $1.amount }
                        Text((sum >= 0 ? "+" : "−") + CareerText.money(abs(sum)))
                            .monospacedDigit()
                            .foregroundStyle(sum >= 0 ? Theme.positive : .secondary)
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .readableList()
        .navigationTitle("Pohyby na účtu")
        .task { await more() }
    }

    private var filtered: [CareerFinance.Transaction] {
        switch filter {
        case 1: items.filter { $0.amount > 0 }
        case 2: items.filter { $0.amount < 0 }
        default: items
        }
    }

    private var grouped: [String: [CareerFinance.Transaction]] { Dictionary(grouping: filtered) { String($0.date.prefix(7)) } }
    private var months: [String] { grouped.keys.sorted(by: >) }

    private func more() async {
        guard page < pages, let api = store.api, let f = try? await api.finance(store.careerID, page: page + 1) else { return }
        page = f.page
        pages = f.pages
        items += f.transactions
    }
}
