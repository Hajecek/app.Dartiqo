import SwiftUI

/// Přehled kariéry: barevná hlavička s hráčem a datem, rozhodnutí, žebříčky, program a zprávy.
struct CareerOverviewView: View {
    var openTab: (CareerShellView.Tab) -> Void
    @EnvironmentObject private var store: CareerStore
    @State private var news: [CareerNewsItem] = []
    @State private var detail: OverviewDetail?

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                if let s = store.state {
                    hero(s)
                    if let error = store.error {
                        Label(error, systemImage: "exclamationmark.triangle.fill")
                            .font(.subheadline)
                            .foregroundStyle(.red)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(14)
                            .background(Color.red.opacity(0.12), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                    if s.career.gameStatus == "in_match", let match = s.activeMatchId {
                        resume(match)
                    } else if let d = s.pendingDecision {
                        if d.type == "round", let m = d.match {
                            CareerNextMatchCard(decision: d, match: m, state: s)
                        } else {
                            CareerDecisionCard(decision: d)
                        }
                    } else if let next = upNext(s) {
                        next
                    }
                    if s.career.calibration == "pending" {
                        Label("Tvoje úroveň je zatím odhad. Po prvních 3 zápasech, které dohraješ šipku po šipce, se síla soupeřů nastaví podle tvého skutečného průměru.", systemImage: "dial.medium")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(14)
                            .background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                    rankings(s)
                    upcoming(s)
                    newsCard
                } else if let error = store.error {
                    ContentUnavailableView("Kariéru se nepodařilo načíst", systemImage: "exclamationmark.triangle", description: Text(error))
                        .padding(.top, 80)
                } else {
                    ProgressView().padding(.top, 160).transition(.opacity)
                }
            }
            // Plná šířka i během načítání: jinak se ScrollView i barevné pozadí stáhnou na šířku ProgressView
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 16)
            .padding(.bottom, 24)
            .animation(.easeOut(duration: 0.25), value: store.state != nil)
        }
        .background(alignment: .top) { OverviewBackdrop() }
        .background(Color(uiColor: .systemBackground))
        .toolbarBackground(.hidden, for: .navigationBar)
        .toolbar {
            if let s = store.state {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { detail = .date } label: {
                        CareerToolbarIcon(symbol: "calendar", badge: dayNumber(s.career.currentGameDate), tint: .white)
                    }
                    .accessibilityLabel("Herní datum " + CareerText.date(s.career.currentGameDate))
                }
                if let p = s.player {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button { detail = .tourCard } label: {
                            CareerToolbarIcon(symbol: p.tourCard.holder ? "creditcard.fill" : "creditcard",
                                        badge: p.tourCard.holder ? String((p.tourCard.validUntilSeason ?? s.career.currentSeason) % 100) : nil,
                                        tint: p.tourCard.holder ? Theme.brand : .white.opacity(0.6))
                        }
                        .accessibilityLabel(p.tourCard.holder ? "Tour Card do \(p.tourCard.validUntilSeason ?? s.career.currentSeason)" : "Bez Tour Card")
                    }
                }
            }
        }
        .sheet(item: $detail) { which in
            NavigationStack {
                switch which {
                case .date: CareerDateSheet(openCalendar: { detail = nil; openTab(.calendar) })
                case .tourCard: CareerTourCardSheet(openRankings: { detail = nil; openTab(.rankings) })
                }
            }
            .environmentObject(store)
            .presentationDetents([.medium, .large])
        }
        .refreshable {
            await store.reload()
            await loadNews()
        }
        .task(id: store.revision) { await loadNews() }
    }

    // MARK: Hlavička

    private func hero(_ s: CareerState) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top, spacing: 14) {
                if let p = s.player {
                    CareerAvatar(name: "\(p.firstName) \(p.lastName)", isUser: true, size: 72)
                    VStack(alignment: .leading, spacing: 5) {
                        Text(verbatim: "\(p.firstName) \(p.lastName)")
                            .font(.title2.weight(.bold))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                        Text(verbatim: [CareerText.flag(p.country), p.age.map { "\($0) let" }, CareerText.level(s.career.startLevel)].compactMap { $0 }.joined(separator: "  "))
                            .font(.subheadline)
                            .foregroundStyle(.white.opacity(0.75))
                            .lineLimit(2)
                    }
                }
                Spacer(minLength: 0)
            }
            HStack(spacing: 8) {
                HeroPill(title: "Zůstatek", value: CareerText.compactMoney(s.finance?.balance ?? 0), symbol: "banknote.fill") { openTab(.money) }
                HeroPill(title: "Žebříček", value: s.rankings?["pdc_order_of_merit"].map { "#\($0.position)" } ?? "–", symbol: "list.number") { openTab(.rankings) }
                HeroPill(title: "Průměr", value: s.player.map { String(format: "%.1f", $0.attributes.threeDartAverage) } ?? "–", symbol: "scope") { openTab(.player) }
            }
            if let a = s.player?.attributes {
                HStack(spacing: 14) {
                    HeroMeter(title: "Forma", value: a.form, good: true)
                    HeroMeter(title: "Únava", value: a.fatigue, good: false)
                    HeroMeter(title: "Checkout", value: Int(a.checkoutPct.rounded()), good: true, suffix: " %")
                }
            }
        }
        .padding(.top, 4)
        .padding(.bottom, 6)
    }

    private func resume(_ match: Int) -> some View {
        OverviewCard(title: "Rozehraný zápas", symbol: "target", highlight: true) {
            VStack(alignment: .leading, spacing: 12) {
                Text("Pokračuj tam, kde jsi skončil. Každá šipka je uložená.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Button {
                    store.playingMatch = match
                } label: {
                    Label("Pokračovat v zápase", systemImage: "play.fill")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .tint(Theme.accentFill)
                .foregroundStyle(Theme.onAccent)
            }
        }
    }

    /// Den v měsíci pro odznak kalendáře v liště.
    private func dayNumber(_ value: String) -> String {
        value.split(separator: "-").last.flatMap { Int($0) }.map(String.init) ?? ""
    }

    /// Když zrovna není co rozhodnout: nejbližší přihlášený turnaj, jinak tvůj další zápas v běžícím turnaji.
    private func upNext(_ s: CareerState) -> CareerUpNextCard? {
        if let t = s.registrations.filter({ ($0.inDays ?? 0) >= 0 }).min(by: { ($0.inDays ?? 0) < ($1.inDays ?? 0) }) {
            return CareerUpNextCard(title: t.name, tier: t.tier, detail: CareerText.range(t.startDate, t.endDate) + (t.city.map { " · \($0)" } ?? ""),
                                    inDays: t.inDays ?? 0, tournamentID: t.id)
        }
        if let e = s.upcomingEvents.first(where: { $0.type == "round" && $0.requiresDecision }) {
            return CareerUpNextCard(title: e.title, tier: s.nextTournament?.tier ?? "", detail: CareerText.date(e.date, year: false),
                                    inDays: e.inDays, tournamentID: s.nextTournament?.id)
        }
        return nil
    }

    // MARK: Žebříčky

    @ViewBuilder
    private func rankings(_ s: CareerState) -> some View {
        let ranks = (s.rankings ?? [:]).sorted { order($0.key) < order($1.key) }
        OverviewCard(title: "Tvoje žebříčky", symbol: "list.number", action: ("Vše", { openTab(.rankings) })) {
            if ranks.isEmpty {
                HStack(spacing: 12) {
                    Image(systemName: "chart.bar.xaxis")
                        .font(.title2)
                        .foregroundStyle(.secondary)
                        .frame(width: 48, height: 48)
                        .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    Text("Zatím nemáš peníze v žádném žebříčku. Zahraj první turnaj.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(ranks.enumerated()), id: \.element.key) { index, item in
                        RankingRow(code: item.key, rank: item.value) { openTab(.rankings) }
                        if index < ranks.count - 1 { Divider().padding(.leading, 50) }
                    }
                }
            }
        }
    }

    private func order(_ code: String) -> Int {
        ["pdc_order_of_merit", "protour_order_of_merit", "players_championship_order_of_merit", "european_tour_order_of_merit",
         "challenge_tour_order_of_merit", "development_tour_order_of_merit", "qschool_order_of_merit", "regional_order_of_merit"].firstIndex(of: code) ?? 99
    }

    // MARK: Program

    @ViewBuilder
    private func upcoming(_ s: CareerState) -> some View {
        let shown = s.pendingDecision == nil && s.career.gameStatus != "in_match" ? upNext(s)?.tournamentID : nil
        let registered = s.registrations.filter { ($0.inDays ?? 0) >= 0 && $0.id != shown }.prefix(3)
        if s.upcomingEvents.contains(where: { $0.type != "round" || $0.requiresDecision }) || !registered.isEmpty {
            OverviewCard(title: "Program", symbol: "calendar", action: ("Kalendář", { openTab(.calendar) })) {
                VStack(alignment: .leading, spacing: 14) {
                    if !registered.isEmpty {
                        VStack(spacing: 10) {
                            ForEach(Array(registered), id: \.id) { t in
                                NavigationLink(value: CareerRoute.tournament(t.id)) {
                                    CareerTournamentRow(name: t.name, tier: t.tier, start: t.startDate, end: t.endDate, badge: "Přihlášen")
                                        .padding(10)
                                        .background(CareerText.tierColor(t.tier).opacity(0.10), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    VStack(alignment: .leading, spacing: 0) {
                        // Kola turnajů ukazuje jen s rozhodnutím (tvůj zápas), ostatní kola by program zahltila
                        let events = Array(s.upcomingEvents.filter { $0.type != "round" || $0.requiresDecision }.prefix(5))
                        ForEach(Array(events.enumerated()), id: \.element.id) { index, e in
                            HStack(alignment: .top, spacing: 12) {
                                VStack(spacing: 0) {
                                    Circle()
                                        .fill(e.requiresDecision ? Theme.accentFill : Color.secondary.opacity(0.5))
                                        .frame(width: 10, height: 10)
                                        .padding(.top, 4)
                                    if index < events.count - 1 {
                                        Rectangle().fill(Color.secondary.opacity(0.25)).frame(width: 2).frame(maxHeight: .infinity)
                                    }
                                }
                                .frame(width: 10)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(dayLabel(e)).font(.caption.weight(.semibold)).foregroundStyle(e.requiresDecision ? Theme.accent : .secondary)
                                    Text(e.title).font(.subheadline).lineLimit(2)
                                }
                                .padding(.bottom, 12)
                                Spacer(minLength: 0)
                            }
                        }
                    }
                }
            }
        }
    }

    private func dayLabel(_ e: CareerState.Event) -> String {
        let when = switch e.inDays {
        case 0: "Dnes"
        case 1: "Zítra"
        default: "Za \(e.inDays) dní"
        }
        return when + " · " + CareerText.date(e.date, year: false) + (e.requiresDecision ? " · rozhodnutí" : "")
    }

    // MARK: Zprávy

    @ViewBuilder
    private var newsCard: some View {
        if !news.isEmpty {
            OverviewCard(title: "Zprávy", symbol: "newspaper.fill") {
                VStack(alignment: .leading, spacing: 0) {
                    let items = Array(news.prefix(4))
                    ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                        CareerNewsRow(item: item).padding(.vertical, 8)
                        if index < items.count - 1 { Divider() }
                    }
                    NavigationLink(value: CareerRoute.news) {
                        HStack {
                            Text("Všechny zprávy").font(.subheadline.weight(.semibold))
                            Spacer()
                            Image(systemName: "chevron.right").font(.caption.weight(.bold))
                        }
                        .foregroundStyle(Theme.accent)
                        .padding(.top, 10)
                    }
                }
            }
        }
    }

    private func loadNews() async {
        guard let api = store.api, let items = try? await api.news(store.careerID) else { return }
        news = items
    }
}

// MARK: - Prvky přehledu

/// Pozadí od horního okraje v barvě Dartiqo (žlutá do černé).
private struct OverviewBackdrop: View {
    var body: some View {
        ZStack(alignment: .top) {
            LinearGradient(
                colors: [Color(red: 0.42, green: 0.38, blue: 0.02), Color(red: 0.20, green: 0.18, blue: 0.02), Color(red: 0.20, green: 0.18, blue: 0.02).opacity(0)],
                startPoint: .top, endPoint: .bottom
            )
            RadialGradient(colors: [Theme.brand.opacity(0.28), .clear], center: .topLeading, startRadius: 10, endRadius: 340)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 480)
        .ignoresSafeArea(edges: .top)
        .accessibilityHidden(true)
    }
}

private struct HeroPill: View {
    let title: String
    let value: String
    let symbol: String
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 3) {
                Label(title, systemImage: symbol)
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(.white.opacity(0.75))
                    .lineLimit(1)
                Text(value)
                    .font(.title3.weight(.bold))
                    .monospacedDigit()
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 11).padding(.vertical, 10)
            .background(.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
    }
}

private struct HeroMeter: View {
    let title: String
    let value: Int
    var good = true
    var suffix = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack {
                Text(title).font(.caption).foregroundStyle(.white.opacity(0.7))
                Spacer()
                Text("\(value)\(suffix)").font(.caption.weight(.bold)).monospacedDigit().foregroundStyle(.white)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(.white.opacity(0.15))
                    Capsule().fill(color).frame(width: max(4, geo.size.width * CGFloat(min(max(value, 0), 100)) / 100))
                }
            }
            .frame(height: 5)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(title) \(value)\(suffix)")
    }

    private var color: Color {
        let high = value >= 60, low = value < 35
        if good { return high ? Theme.positive : (low ? .orange : Theme.brand) }
        return high ? .orange : (low ? Theme.positive : Theme.brand)
    }
}

private struct OverviewCard<Content: View>: View {
    let title: String
    let symbol: String
    var highlight = false
    var action: (String, () -> Void)? = nil
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Label(title, systemImage: symbol).font(.headline)
                Spacer()
                if let action {
                    Button(action.0, action: action.1)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.accent)
                }
            }
            content
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay {
            if highlight {
                RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(Theme.accent.opacity(0.7), lineWidth: 1.5)
            }
        }
    }
}

/// Rozhodnutí jako karta (přihláška, tvůj zápas, konec sezóny).
struct CareerDecisionCard: View {
    let decision: CareerState.Decision
    @EnvironmentObject private var store: CareerStore

    var body: some View {
        OverviewCard(title: title, symbol: decision.type == "round" ? "target" : "hand.raised.fill", highlight: true) {
            VStack(alignment: .leading, spacing: 14) {
                if let t = decision.tournament {
                    HStack(spacing: 12) {
                        Image(systemName: CareerText.tierSymbol(t.tier))
                            .font(.title3)
                            .foregroundStyle(CareerText.tierColor(t.tier))
                            .frame(width: 44, height: 44)
                            .background(CareerText.tierColor(t.tier).opacity(0.16), in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                        VStack(alignment: .leading, spacing: 2) {
                            Text(t.name).font(.title3.weight(.bold)).lineLimit(2)
                            Text(verbatim: "\(CareerText.tier(t.tier)) · \(CareerText.range(t.startDate, t.endDate))\(t.city.map { " · \($0)" } ?? "")")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                } else {
                    Text(decision.title).font(.title3.weight(.bold))
                }
                if let m = decision.match {
                    if let op = m.opponent {
                        NavigationLink(value: CareerRoute.player(op.id)) {
                            HStack(spacing: 12) {
                                CareerAvatar(name: op.name, photo: op.photo, size: 52)
                                VStack(alignment: .leading, spacing: 3) {
                                    Text("Soupeř").font(.caption).foregroundStyle(.secondary)
                                    Text(verbatim: "\(op.name) \(CareerText.flag(op.country))").font(.headline).lineLimit(1)
                                    Text(verbatim: String(format: "Ø %.1f · CO %.1f %%", op.average, op.checkoutPct) + (op.oom.map { " · #\($0) OoM" } ?? ""))
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer(minLength: 0)
                                Image(systemName: "chevron.right").font(.caption.weight(.bold)).foregroundStyle(.tertiary)
                            }
                            .padding(12)
                            .background(Color.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                    HStack(spacing: 8) {
                        chip(m.round, symbol: "flag.checkered")
                        chip(m.setsToWin > 1 ? "Na \(m.setsToWin) sety" : "Na \(m.legsToWin) legů", symbol: "number")
                    }
                }
                VStack(spacing: 8) {
                    ForEach(Array(decision.options.enumerated()), id: \.element.choice) { index, option in
                        Button {
                            Task { await store.decide(decision, option.choice) }
                        } label: {
                            Text(option.label).font(.headline).frame(maxWidth: .infinity)
                        }
                        .buttonStyle(index == 0 ? AnyPrimitiveButtonStyle(.borderedProminent) : AnyPrimitiveButtonStyle(.bordered))
                        .controlSize(.large)
                        .tint(index == 0 ? Theme.accentFill : .gray)
                        .foregroundStyle(index == 0 ? Theme.onAccent : .primary)
                        .disabled(!option.available || store.busy)
                        if let note = option.note, !option.available {
                            Text(note).font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
    }

    private func chip(_ text: String, symbol: String) -> some View {
        Label(text, systemImage: symbol)
            .font(.caption.weight(.semibold))
            .lineLimit(1)
            .padding(.horizontal, 10).padding(.vertical, 6)
            .background(Color.primary.opacity(0.07), in: Capsule())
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
                .font(.system(size: 30, weight: .bold))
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

// MARK: - Žebříčky

/// Hranice postupu, ke které se v žebříčku míří (podle pravidel kvalifikace PDC).
enum RankingGoal {
    static func target(_ code: String) -> (position: Int, label: String)? {
        switch code {
        case "pdc_order_of_merit": (64, "Tour Card (top 64)")
        case "protour_order_of_merit": (40, "MS (top 40)")
        case "european_tour_order_of_merit": (32, "European Championship (top 32)")
        case "players_championship_order_of_merit": (64, "PC Finals (top 64)")
        case "challenge_tour_order_of_merit", "development_tour_order_of_merit": (2, "Tour Card (top 2)")
        default: nil
        }
    }

    static func color(_ code: String) -> Color {
        switch code {
        case "pdc_order_of_merit": Theme.brand
        case "protour_order_of_merit": .orange
        case "european_tour_order_of_merit": .blue
        case "players_championship_order_of_merit": .pink
        case "challenge_tour_order_of_merit": .teal
        case "development_tour_order_of_merit": .mint
        default: .gray
        }
    }

    static func symbol(_ code: String) -> String {
        switch code {
        case "pdc_order_of_merit": "crown.fill"
        case "protour_order_of_merit": "target"
        case "european_tour_order_of_merit": "globe.europe.africa.fill"
        case "players_championship_order_of_merit": "person.3.fill"
        case "challenge_tour_order_of_merit", "development_tour_order_of_merit": "chart.line.uptrend.xyaxis"
        case "qschool_order_of_merit": "graduationcap.fill"
        default: "flag.fill"
        }
    }
}

/// Řádek žebříčku: ikona, název a peníze vlevo, pozice a stav postupu vpravo.
private struct RankingRow: View {
    let code: String
    let rank: CareerState.Ranking
    var action: () -> Void

    var body: some View {
        let color = RankingGoal.color(code)
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: RankingGoal.symbol(code))
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(color)
                    .frame(width: 36, height: 36)
                    .background(color.opacity(0.16), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                VStack(alignment: .leading, spacing: 2) {
                    Text(CareerText.system(code))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                    Text(CareerText.money(rank.amount))
                        .font(.caption)
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 8)
                VStack(alignment: .trailing, spacing: 2) {
                    HStack(spacing: 6) {
                        CareerMovement(value: rank.previousPosition.map { $0 - rank.position }, compact: true)
                        Text(verbatim: "#\(rank.position)")
                            .font(.system(size: 20, weight: .bold))
                            .monospacedDigit()
                            .foregroundStyle(.primary)
                    }
                    if let status {
                        Text(status.text)
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(status.inside ? Theme.positive : .secondary)
                            .lineLimit(1)
                    }
                }
            }
            .padding(.vertical, 10)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
    }

    private var status: (text: String, inside: Bool)? {
        guard let goal = RankingGoal.target(code) else { return nil }
        if rank.position <= goal.position { return ("v top \(goal.position) ✓", true) }
        return ("\(rank.position - goal.position) do top \(goal.position)", false)
    }
}

// MARK: - Detaily z lišty

/// Ikona v liště s malým odznakem (den, rok platnosti karty).
struct CareerToolbarIcon: View {
    let symbol: String
    let badge: String?
    let tint: Color

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: 17, weight: .semibold))
            .foregroundStyle(tint)
            .frame(width: 30, height: 30)
            .overlay(alignment: .topTrailing) {
                if let badge, !badge.isEmpty {
                    Text(badge)
                        .font(.system(size: 10, weight: .heavy))
                        .monospacedDigit()
                        .foregroundStyle(Theme.onAccent)
                        .padding(.horizontal, 4)
                        .frame(minWidth: 17, minHeight: 17)
                        .background(Theme.brand, in: Capsule())
                        .offset(x: 7, y: -5)
                }
            }
    }
}

enum OverviewDetail: String, Identifiable {
    case date, tourCard
    var id: String { rawValue }
}

/// Herní den: datum, sezóna, co se děje dnes a co přijde.
struct CareerDateSheet: View {
    var openCalendar: () -> Void
    @EnvironmentObject private var store: CareerStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        List {
            if let s = store.state {
                Section {
                    HStack(spacing: 16) {
                        CareerDateBadge(date: s.career.currentGameDate)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(CareerText.date(s.career.currentGameDate)).font(.title3.weight(.bold))
                            Text(verbatim: "Sezóna \(s.career.currentSeason)").foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 4)
                }
                if let season = s.season {
                    Section("Sezóna") {
                        LabeledContent("Turnajů v kalendáři", value: "\(season.tournaments)")
                        if let end = s.upcomingEvents.first(where: { $0.type == "season_end" }) {
                            LabeledContent("Konec sezóny", value: CareerText.date(end.date, year: false))
                        }
                        LabeledContent("Kalendář", value: season.isSimulated ? "vygenerovaný hrou" : "podle skutečné sezóny")
                    }
                }
                let relevant = s.upcomingEvents.filter { $0.type != "round" || $0.requiresDecision }
                let today = relevant.filter { $0.inDays == 0 }
                let later = Array(relevant.filter { $0.inDays > 0 }.prefix(6))
                Section("Dnes") {
                    if today.isEmpty { Text("Dnes už nic dalšího.").foregroundStyle(.secondary) }
                    ForEach(today) { e in eventRow(e) }
                }
                if !later.isEmpty {
                    Section("Další dny") {
                        ForEach(later) { e in eventRow(e) }
                    }
                }
                Section {
                    Button("Otevřít kalendář", systemImage: "calendar", action: openCalendar)
                }
            }
        }
        .navigationTitle("Herní den")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Hotovo") { dismiss() } } }
    }

    private func eventRow(_ e: CareerState.Event) -> some View {
        HStack(spacing: 12) {
            Image(systemName: e.requiresDecision ? "hand.raised.fill" : "circle.fill")
                .font(e.requiresDecision ? .subheadline : .system(size: 7))
                .foregroundStyle(e.requiresDecision ? Theme.accent : .secondary)
                .frame(width: 20)
            VStack(alignment: .leading, spacing: 2) {
                Text(e.title).font(.subheadline)
                Text(CareerText.date(e.date, year: false) + (e.inDays > 0 ? " · za \(e.inDays) dní" : ""))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

/// Tour Card: platnost a jak si ji udržet nebo získat.
struct CareerTourCardSheet: View {
    var openRankings: () -> Void
    @EnvironmentObject private var store: CareerStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        List {
            if let s = store.state, let p = s.player {
                let season = s.career.currentSeason
                let until = p.tourCard.validUntilSeason ?? season
                let oom = s.rankings?["pdc_order_of_merit"]
                Section {
                    HStack(spacing: 14) {
                        Image(systemName: p.tourCard.holder ? "creditcard.fill" : "creditcard")
                            .font(.title)
                            .foregroundStyle(p.tourCard.holder ? Theme.onAccent : .secondary)
                            .frame(width: 60, height: 60)
                            .background(p.tourCard.holder ? AnyShapeStyle(Theme.accentFill) : AnyShapeStyle(.quaternary), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        VStack(alignment: .leading, spacing: 3) {
                            Text(p.tourCard.holder ? "Máš Tour Card" : "Nemáš Tour Card").font(.title3.weight(.bold))
                            Text(p.tourCard.holder ? "Platí do konce sezóny \(String(until))" : "Bez karty hraješ Challenge Tour, Q-School a regionální turnaje.")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 4)
                }
                if p.tourCard.holder {
                    Section {
                        LabeledContent("Zbývá", value: until > season ? "tato a příští sezóna" : "jen tato sezóna")
                        LabeledContent("Světový žebříček", value: oom.map { "#\($0.position)" } ?? "mimo žebříček")
                        if let oom {
                            let safe = oom.position <= 64
                            Label(safe ? "Jsi v top 64, kartu by sis teď udržel." : "Do top 64 ti chybí \(oom.position - 64) míst.",
                                  systemImage: safe ? "checkmark.seal.fill" : "exclamationmark.triangle.fill")
                                .foregroundStyle(safe ? Theme.positive : .orange)
                        }
                    } header: {
                        Text("Jak si kartu udržet")
                    } footer: {
                        Text("Na konci sezóny, ve které ti karta končí, si ji na další dva roky zajistíš umístěním v top 64 světového žebříčku. Jinak ji můžeš získat zpět přes Q-School.")
                    }
                } else {
                    Section("Jak kartu získat") {
                        Label("Q-School v lednu rozdává karty nejlepším.", systemImage: "graduationcap.fill")
                        Label("Nejlepší z Challenge a Development Tour dostanou kartu na konci sezóny.", systemImage: "chart.line.uptrend.xyaxis")
                    }
                }
                Section {
                    Button("Otevřít žebříčky", systemImage: "list.number", action: openRankings)
                }
            }
        }
        .navigationTitle("Tour Card")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Hotovo") { dismiss() } } }
    }
}
