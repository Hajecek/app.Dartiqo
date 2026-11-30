import SwiftUI

/// Přehled kariéry: kdo jsi, co čeká na rozhodnutí, čísla, žebříčky, program a zprávy.
struct CareerOverviewView: View {
    var openTab: (CareerShellView.Tab) -> Void
    @EnvironmentObject private var store: CareerStore
    @State private var news: [CareerNewsItem] = []

    var body: some View {
        List {
            if let s = store.state {
                Section { header(s) }
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets(top: 4, leading: 4, bottom: 4, trailing: 4))
                if let error = store.error {
                    Section {
                        Label(error, systemImage: "exclamationmark.triangle.fill")
                            .foregroundStyle(.red)
                            .font(.subheadline)
                    }
                }
                if s.career.gameStatus == "in_match", let match = s.activeMatchId {
                    Section("Rozehraný zápas") { resume(match) }
                } else if let d = s.pendingDecision {
                    CareerDecisionSection(decision: d)
                }
                Section { metrics(s) }
                rankings(s)
                upcoming(s)
                newsSection
            } else if let error = store.error {
                ContentUnavailableView("Kariéru se nepodařilo načíst", systemImage: "exclamationmark.triangle", description: Text(error))
                    .listRowBackground(Color.clear)
            } else {
                ProgressView().frame(maxWidth: .infinity, minHeight: 240).listRowBackground(Color.clear)
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Přehled")
        .refreshable {
            await store.reload()
            await loadNews()
        }
        .task(id: store.revision) { await loadNews() }
    }

    // MARK: Hlavička

    private func header(_ s: CareerState) -> some View {
        HStack(spacing: 14) {
            CareerDateBadge(date: s.career.currentGameDate)
            VStack(alignment: .leading, spacing: 4) {
                if let p = s.player {
                    HStack(spacing: 8) {
                        CareerAvatar(name: "\(p.firstName) \(p.lastName)", isUser: true, size: 30)
                        Text(verbatim: "\(p.firstName) \(p.lastName) \(CareerText.flag(p.country))")
                            .font(.title2.weight(.bold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }
                    HStack(spacing: 6) {
                        if p.tourCard.holder {
                            Label {
                                Text(verbatim: "Tour Card do \(p.tourCard.validUntilSeason ?? s.career.currentSeason)")
                            } icon: {
                                Image(systemName: "creditcard.fill")
                            }
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 8).padding(.vertical, 3)
                            .background(Theme.accentFill, in: Capsule())
                            .foregroundStyle(Theme.onAccent)
                        } else {
                            Text("Bez Tour Card")
                                .font(.caption.weight(.semibold))
                                .padding(.horizontal, 8).padding(.vertical, 3)
                                .background(.quaternary, in: Capsule())
                        }
                        if let age = p.age {
                            Text("\(age) let").font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
                Text(verbatim: "Sezóna \(s.career.currentSeason) · \(CareerText.level(s.career.startLevel))")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
        }
    }

    private func resume(_ match: Int) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Pokračuj tam, kde jsi skončil. Každá šipka je uložená.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Button {
                store.playingMatch = match
            } label: {
                Label("Pokračovat v zápase", systemImage: "target")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .tint(Theme.accentFill)
            .foregroundStyle(Theme.onAccent)
        }
        .padding(.vertical, 4)
    }

    // MARK: Čísla

    private func metrics(_ s: CareerState) -> some View {
        Grid(horizontalSpacing: 12, verticalSpacing: 14) {
            GridRow {
                CareerMetric(title: "Zůstatek", value: CareerText.compactMoney(s.finance?.balance ?? 0), symbol: "banknote")
                CareerMetric(title: "Výdělek", value: CareerText.compactMoney(s.finance?.careerEarnings ?? 0), symbol: "sterlingsign")
            }
            if let a = s.player?.attributes {
                GridRow {
                    CareerMetric(title: "Průměr", value: String(format: "%.1f", a.threeDartAverage), symbol: "scope")
                    CareerMetric(title: "Checkout", value: String(format: "%.1f %%", a.checkoutPct), symbol: "checkmark.circle")
                }
                GridRow {
                    CareerMeter(title: "Forma", value: a.form, good: true)
                    CareerMeter(title: "Únava", value: a.fatigue, good: false)
                }
            }
        }
        .padding(.vertical, 6)
    }

    // MARK: Žebříčky

    @ViewBuilder
    private func rankings(_ s: CareerState) -> some View {
        let ranks = (s.rankings ?? [:]).sorted { order($0.key) < order($1.key) }
        Section {
            if ranks.isEmpty {
                Text("Zatím nemáš body v žádném žebříčku. Zahraj první turnaj.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            ForEach(ranks, id: \.key) { code, rank in
                Button {
                    openTab(.rankings)
                } label: {
                    HStack {
                        Text(CareerText.system(code))
                            .foregroundStyle(.primary)
                        Spacer()
                        Text(CareerText.money(rank.amount))
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                        Text(verbatim: "#\(rank.position)")
                            .font(.headline)
                            .monospacedDigit()
                            .foregroundStyle(.primary)
                            .frame(minWidth: 48, alignment: .trailing)
                        Image(systemName: "chevron.right")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(.tertiary)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        } header: {
            Text("Tvoje žebříčky")
        }
    }

    private func order(_ code: String) -> Int {
        ["pdc_order_of_merit", "protour_order_of_merit", "players_championship_order_of_merit", "european_tour_order_of_merit",
         "challenge_tour_order_of_merit", "development_tour_order_of_merit", "qschool_order_of_merit", "regional_order_of_merit"].firstIndex(of: code) ?? 99
    }

    // MARK: Program

    @ViewBuilder
    private func upcoming(_ s: CareerState) -> some View {
        if !s.upcomingEvents.isEmpty || !s.registrations.isEmpty {
            Section {
                ForEach(s.registrations.filter { ($0.inDays ?? 0) >= 0 }.prefix(3), id: \.id) { t in
                    NavigationLink(value: CareerRoute.tournament(t.id)) {
                        CareerTournamentRow(name: t.name, tier: t.tier, start: t.startDate, end: t.endDate, badge: "Přihlášen")
                    }
                }
                ForEach(s.upcomingEvents.prefix(5)) { e in
                    HStack(spacing: 12) {
                        Text(CareerText.date(e.date, year: false))
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                            .frame(width: 70, alignment: .leading)
                        Text(e.title)
                            .font(.subheadline)
                            .lineLimit(2)
                        Spacer(minLength: 0)
                        if e.requiresDecision {
                            Image(systemName: "hand.raised.fill")
                                .font(.caption)
                                .foregroundStyle(Theme.accent)
                                .accessibilityLabel("Vyžaduje rozhodnutí")
                        }
                    }
                }
            } header: {
                Text("Program")
            } footer: {
                Button("Celý kalendář") { openTab(.calendar) }
                    .font(.footnote.weight(.semibold))
            }
        }
    }

    // MARK: Zprávy

    @ViewBuilder
    private var newsSection: some View {
        if !news.isEmpty {
            Section("Zprávy") {
                ForEach(news.prefix(4)) { item in CareerNewsRow(item: item) }
                NavigationLink("Všechny zprávy", value: CareerRoute.news)
            }
        }
    }

    private func loadNews() async {
        guard let api = store.api, let items = try? await api.news(store.careerID) else { return }
        news = items
    }
}

/// Rozhodnutí, na které kariéra čeká (přihláška, zápas, konec sezóny).
struct CareerDecisionSection: View {
    let decision: CareerState.Decision
    @EnvironmentObject private var store: CareerStore

    var body: some View {
        Section {
            VStack(alignment: .leading, spacing: 6) {
                Text(decision.tournament?.name ?? decision.title)
                    .font(.title3.weight(.bold))
                if let t = decision.tournament {
                    Label {
                        Text(verbatim: "\(CareerText.tier(t.tier)) · \(CareerText.range(t.startDate, t.endDate))\(t.city.map { " · \($0)" } ?? "")")
                    } icon: {
                        Image(systemName: CareerText.tierSymbol(t.tier)).foregroundStyle(CareerText.tierColor(t.tier))
                    }
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                }
            }
            .padding(.vertical, 2)
            if let m = decision.match {
                LabeledContent("Kolo", value: m.round)
                LabeledContent("Formát", value: m.setsToWin > 1 ? "Na \(m.setsToWin) vítězné sety" : "Na \(m.legsToWin) vítězných legů")
                if let op = m.opponent {
                    NavigationLink(value: CareerRoute.player(op.id)) {
                        HStack(spacing: 12) {
                            CareerAvatar(name: op.name, photo: op.photo, size: 46)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(verbatim: "\(op.name) \(CareerText.flag(op.country))").font(.headline)
                                Text(verbatim: String(format: "Ø %.1f · checkout %.1f %%", op.average, op.checkoutPct) + (op.oom.map { " · #\($0) OoM" } ?? ""))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
            VStack(spacing: 8) {
                ForEach(Array(decision.options.enumerated()), id: \.element.choice) { index, option in
                    Button {
                        Task { await store.decide(decision, option.choice) }
                    } label: {
                        Text(option.label)
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(index == 0 ? AnyPrimitiveButtonStyle(.borderedProminent) : AnyPrimitiveButtonStyle(.bordered))
                    .controlSize(.large)
                    .tint(index == 0 ? Theme.accentFill : nil)
                    .foregroundStyle(index == 0 ? Theme.onAccent : Theme.accent)
                    .disabled(!option.available || store.busy)
                    if let note = option.note, !option.available {
                        Text(note).font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
            .padding(.vertical, 4)
        } header: {
            Label(title, systemImage: "hand.raised.fill")
        }
    }

    private var title: String {
        switch decision.type {
        case "registration": "Přihláška · " + CareerText.date(decision.date, year: false)
        case "round": "Tvůj zápas · " + CareerText.date(decision.date, year: false)
        case "season_end": "Konec sezóny"
        case "tournament_start": "Start turnaje"
        default: decision.title
        }
    }
}

/// Obecný obal, aby šlo styl tlačítka vybrat podmínkou.
struct AnyPrimitiveButtonStyle: PrimitiveButtonStyle {
    private let make: (Configuration) -> AnyView
    init<S: PrimitiveButtonStyle>(_ style: S) { make = { AnyView(style.makeBody(configuration: $0)) } }
    func makeBody(configuration: Configuration) -> some View { make(configuration) }
}

// MARK: Společné prvky

struct CareerDateBadge: View {
    let date: String

    var body: some View {
        let parts = date.split(separator: "-").compactMap { Int($0) }
        let months = ["led", "úno", "bře", "dub", "kvě", "čvn", "čvc", "srp", "zář", "říj", "lis", "pro"]
        VStack(spacing: 0) {
            Text(CareerText.date(date).split(separator: " ").first.map(String.init) ?? "")
                .font(.caption2.weight(.bold))
                .textCase(.uppercase)
            Text(verbatim: parts.count == 3 ? "\(parts[2])" : "–")
                .font(.system(size: 30, weight: .bold, design: .rounded))
                .monospacedDigit()
            Text(verbatim: parts.count == 3 ? months[parts[1] - 1] : "")
                .font(.caption2.weight(.semibold))
        }
        .foregroundStyle(Theme.onAccent)
        .frame(width: 62, height: 70)
        .background(Theme.accentFill, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(CareerText.date(date))
    }
}

struct CareerMetric: View {
    let title: String
    let value: String
    let symbol: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Label(title, systemImage: symbol)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.title3.weight(.semibold))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

/// Hodnota 0–100 jako proužek (forma, únava, atributy).
struct CareerMeter: View {
    let title: String
    let value: Int
    var good = true

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title).font(.caption).foregroundStyle(.secondary)
                Spacer()
                Text("\(value)").font(.subheadline.weight(.semibold)).monospacedDigit()
            }
            Gauge(value: Double(min(max(value, 0), 100)), in: 0...100) { EmptyView() }
                .gaugeStyle(.accessoryLinearCapacity)
                .tint(color)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(title) \(value) ze 100")
    }

    private var color: Color {
        let high = value >= 60
        let low = value < 35
        if good { return high ? Theme.positive : (low ? .orange : Theme.accent) }
        return high ? .orange : (low ? Theme.positive : Theme.accent)
    }
}

struct CareerTournamentRow: View {
    let name: String
    let tier: String
    let start: String
    let end: String
    var badge: String? = nil
    var detail: String? = nil

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: CareerText.tierSymbol(tier))
                .font(.body)
                .foregroundStyle(CareerText.tierColor(tier))
                .frame(width: 30, height: 30)
                .background(CareerText.tierColor(tier).opacity(0.15), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(name).font(.subheadline.weight(.semibold)).lineLimit(1)
                Text(verbatim: detail ?? "\(CareerText.tier(tier)) · \(CareerText.range(start, end))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
            if let badge {
                Text(badge)
                    .font(.caption2.weight(.semibold))
                    .padding(.horizontal, 7).padding(.vertical, 3)
                    .background(Theme.accentFill.opacity(0.9), in: Capsule())
                    .foregroundStyle(Theme.onAccent)
            }
        }
    }
}

struct CareerNewsRow: View {
    let item: CareerNewsItem

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 6) {
                if item.aboutUser {
                    Circle().fill(Theme.accentFill).frame(width: 7, height: 7).accessibilityHidden(true)
                }
                Text(CareerText.date(item.date, year: false)).font(.caption).foregroundStyle(.secondary)
            }
            Text(item.title).font(.subheadline.weight(item.aboutUser ? .semibold : .regular))
            if let body = item.body, !body.isEmpty {
                Text(body).font(.caption).foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 2)
    }
}

struct CareerNewsView: View {
    @EnvironmentObject private var store: CareerStore
    @State private var news: [CareerNewsItem] = []
    @State private var onlyMine = false

    var body: some View {
        List(news.filter { !onlyMine || $0.aboutUser }) { CareerNewsRow(item: $0) }
            .listStyle(.insetGrouped)
            .navigationTitle("Zprávy")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Toggle(isOn: $onlyMine) { Label("Jen o mně", systemImage: "person.fill") }
                        .toggleStyle(.button)
                }
            }
            .task(id: store.revision) {
                if let api = store.api, let items = try? await api.news(store.careerID) { news = items }
            }
    }
}
