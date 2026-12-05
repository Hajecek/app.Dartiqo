import SwiftUI

/// Přehled kariéry: barevná hlavička s hráčem a datem, rozhodnutí, žebříčky a program. Zprávy jsou v toolbaru.
struct CareerOverviewView: View {
    var openTab: (CareerShellView.Tab) -> Void
    @EnvironmentObject private var store: CareerStore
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
            await store.loadNews()
        }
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
        OverviewSection(title: "Tvoje žebříčky", symbol: "list.number", action: ("Vše", { openTab(.rankings) })) {
            if ranks.isEmpty {
                OverviewPlaceholder(symbol: "chart.bar.xaxis", text: "Zatím nemáš peníze v žádném žebříčku. Zahraj první turnaj.")
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(ranks.enumerated()), id: \.element.key) { index, item in
                        RankingRow(code: item.key, rank: item.value, last: index == ranks.count - 1) { openTab(.rankings) }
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
        let items = programItems(s)
        if !items.isEmpty {
            OverviewSection(title: "Program", symbol: "calendar", action: ("Kalendář", { openTab(.calendar) })) {
                VStack(spacing: 0) {
                    ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                        let row = ProgramRow(item: item, first: index == 0, last: index == items.count - 1)
                        if let id = item.tournamentID {
                            NavigationLink(value: CareerRoute.tournament(id)) { row }
                                .buttonStyle(OverviewRowPressStyle())
                        } else {
                            Button { openTab(.calendar) } label: { row }
                                .buttonStyle(OverviewRowPressStyle())
                        }
                    }
                }
            }
        }
    }

    /// Události a přihlášené turnaje jako jedna časová osa. Kola turnajů jen s tvým zápasem.
    private func programItems(_ s: CareerState) -> [ProgramItem] {
        let shown = s.pendingDecision == nil && s.career.gameStatus != "in_match" ? upNext(s)?.tournamentID : nil
        var known: [Int: CareerState.Tournament] = [:]
        for t in [s.nextTournament, s.pendingDecision?.tournament].compactMap({ $0 }) + s.registrations { known[t.id] = t }
        let registered = Set(s.registrations.map(\.id))
        var items: [ProgramItem] = []
        var covered = Set<Int>()
        for e in s.upcomingEvents where e.type != "round" || e.requiresDecision {
            let t = e.tournamentId.flatMap { known[$0] }
            if let id = e.tournamentId { covered.insert(id) }
            let name = t?.name ?? Self.strippedTitle(e.title)
            let tier = t?.tier ?? Self.guessedTier(name)
            let tierText = tier.map { CareerText.tier($0) }
            let tint = tier.map { CareerText.tierColor($0) } ?? .gray
            let (title, detail, symbol, color): (String, String, String, Color) = switch e.type {
            case "round": (e.title, "Tvůj zápas", "target", Theme.brand)
            case "registration": (name, ["Přihláška", tierText].compactMap { $0 }.joined(separator: " · "), "hand.raised.fill", tint)
            case "tournament_start": (name, ["Začíná", tierText, t?.city].compactMap { $0 }.joined(separator: " · "), tier.map { CareerText.tierSymbol($0) } ?? "flag.fill", tint)
            case "month": (e.title, "Výplaty a žebříčky", "calendar", .gray)
            case "season_end": (e.title, "Bilance sezóny", "trophy.fill", Theme.brand)
            default: (e.title, "", "circle.fill", .gray)
            }
            let badge: String? = e.requiresDecision ? "Rozhodni" : (e.tournamentId.map { registered.contains($0) } == true ? "Přihlášen" : nil)
            items.append(ProgramItem(id: "e\(e.id)", date: e.date, inDays: e.inDays, title: title, detail: detail, symbol: symbol,
                                     color: color, badge: badge, urgent: e.requiresDecision, tournamentID: e.tournamentId))
        }
        for t in s.registrations where (t.inDays ?? 0) >= 0 && t.id != shown && !covered.contains(t.id) {
            items.append(ProgramItem(id: "t\(t.id)", date: t.startDate, inDays: t.inDays ?? 0, title: t.name,
                                     detail: [CareerText.tier(t.tier), t.city].compactMap { $0 }.joined(separator: " · "),
                                     symbol: CareerText.tierSymbol(t.tier), color: CareerText.tierColor(t.tier),
                                     badge: "Přihlášen", urgent: false, tournamentID: t.id))
        }
        return Array(items.sorted { $0.inDays < $1.inDays }.prefix(6))
    }

    /// Název turnaje bez předpony, kterou server dává do názvu události.
    private static func strippedTitle(_ title: String) -> String {
        for prefix in ["Registrace: ", "Registrace ", "Začíná "] where title.hasPrefix(prefix) {
            return String(title.dropFirst(prefix.count))
        }
        return title
    }

    /// Úroveň turnaje odhadnutá z názvu, když turnaj není ve stavu kariéry.
    private static func guessedTier(_ name: String) -> String? {
        let n = name.lowercased()
        let rules: [(String, String)] = [
            ("q-school", "qschool"), ("qualifying", "qschool"), ("protour", "protour"), ("players championship", "protour"),
            ("challenge", "challenge"), ("development", "development"), ("women", "womens"),
            ("european", "european"), ("regional", "regional"),
        ]
        return rules.first { n.contains($0.0) }?.1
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

/// Řádek žebříčku ve stylu aplikace: barevná ikona, název a peníze, pozice, pod tím cesta k hranici postupu.
private struct RankingRow: View {
    let code: String
    let rank: CareerState.Ranking
    var last = false
    var action: () -> Void

    var body: some View {
        let color = RankingGoal.color(code)
        Button(action: action) {
            HStack(alignment: .top, spacing: 14) {
                OverviewIcon(symbol: RankingGoal.symbol(code), color: color)
                VStack(alignment: .leading, spacing: 8) {
                    HStack(alignment: .firstTextBaseline) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(CareerText.system(code))
                                .font(.system(size: 17, weight: .semibold))
                                .foregroundStyle(.white)
                                .lineLimit(1)
                            Text(CareerText.money(rank.amount))
                                .font(.system(size: 14))
                                .monospacedDigit()
                                .foregroundStyle(.white.opacity(0.5))
                        }
                        Spacer(minLength: 8)
                        CareerMovement(value: rank.previousPosition.map { $0 - rank.position }, compact: true)
                        Text(verbatim: "#\(rank.position)")
                            .font(.system(size: 24, weight: .heavy).width(.expanded))
                            .monospacedDigit()
                            .foregroundStyle(.white)
                    }
                    if let goal = RankingGoal.target(code) {
                        let inside = rank.position <= goal.position
                        VStack(alignment: .leading, spacing: 5) {
                            GeometryReader { geo in
                                ZStack(alignment: .leading) {
                                    Capsule().fill(.white.opacity(0.1))
                                    Capsule()
                                        .fill(inside ? Theme.positive : color)
                                        .frame(width: max(5, geo.size.width * min(1, Double(goal.position) / Double(max(rank.position, 1)))))
                                }
                            }
                            .frame(height: 5)
                            Text(inside ? "V top \(goal.position) ✓" : "\(rank.position - goal.position) míst do top \(goal.position)")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(inside ? Theme.positive : .white.opacity(0.5))
                        }
                    }
                }
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 14)
            .overlay(alignment: .bottom) {
                if !last { Rectangle().fill(Color.white.opacity(0.08)).frame(height: 0.5).padding(.leading, 72) }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(OverviewRowPressStyle())
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Program a sekce ve stylu aplikace

/// Nadpis sekce velkými písmeny se žlutou ikonou a pod ním tmavá karta, stejně jako v Tréninku a na Domů.
private struct OverviewSection<Content: View>: View {
    let title: String
    let symbol: String
    var action: (String, () -> Void)? = nil
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: symbol)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Theme.brand)
                    .accessibilityHidden(true)
                Text(title.uppercased())
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: 8)
                if let action {
                    Button(action: action.1) {
                        HStack(spacing: 5) {
                            Text(action.0.uppercased())
                            Image(systemName: "arrowtriangle.right.fill").font(.system(size: 8))
                        }
                        .foregroundStyle(Theme.brand)
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
            .font(.system(size: 13, weight: .semibold))
            .kerning(1.2)
            .foregroundStyle(.white.opacity(0.42))
            .padding(.horizontal, 9)
            .frame(minHeight: 44)
            content
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(white: 0.085), in: RoundedRectangle(cornerRadius: 26, style: .continuous))
                .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        }
        .padding(.top, 8)
    }
}

/// Čtvercová ikona v barvě kategorie s černým symbolem (neutrální šedá má bílý).
private struct OverviewIcon: View {
    let symbol: String
    let color: Color
    var neutral: Bool { color == .gray }

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: 17, weight: .semibold))
            .foregroundStyle(neutral ? .white.opacity(0.8) : .black)
            .frame(width: 40, height: 40)
            .background(neutral ? AnyShapeStyle(Color.white.opacity(0.12)) : AnyShapeStyle(color), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .accessibilityHidden(true)
    }
}

private struct OverviewPlaceholder: View {
    let symbol: String
    let text: String

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: symbol)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(.white.opacity(0.5))
                .accessibilityHidden(true)
            Text(text)
                .font(.system(size: 14))
                .foregroundStyle(.white.opacity(0.5))
        }
        .padding(18)
    }
}

private struct OverviewRowPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(Color.white.opacity(configuration.isPressed ? 0.06 : 0))
    }
}

struct ProgramItem: Identifiable {
    let id: String
    let date: String
    let inDays: Int
    let title: String
    let detail: String
    let symbol: String
    let color: Color
    let badge: String?
    let urgent: Bool
    let tournamentID: Int?
}

/// Řádek časové osy: ikona turnaje na svislé čáře, název a typ, vpravo kdy a štítek.
private struct ProgramRow: View {
    let item: ProgramItem
    let first: Bool
    let last: Bool

    private var when: String {
        switch item.inDays {
        case 0: "Dnes"
        case 1: "Zítra"
        default: CareerText.date(item.date, year: false)
        }
    }

    var body: some View {
        HStack(alignment: .center, spacing: 14) {
            OverviewIcon(symbol: item.symbol, color: item.color)
                .overlay(item.urgent ? RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(.white, lineWidth: 2) : nil)
                .padding(.vertical, 12)
                .background {
                    // Čára osy: nad ikonou k předchozí události, pod ní k další
                    VStack(spacing: 0) {
                        Rectangle().fill(first ? .clear : Color.white.opacity(0.14)).frame(width: 2)
                        Spacer().frame(height: 40)
                        Rectangle().fill(last ? .clear : Color.white.opacity(0.14)).frame(width: 2)
                    }
                }
            VStack(alignment: .leading, spacing: 3) {
                Text(item.title)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1).minimumScaleFactor(0.85)
                if !item.detail.isEmpty {
                    Text(item.detail)
                        .font(.system(size: 14))
                        .foregroundStyle(.white.opacity(0.5))
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 8)
            VStack(alignment: .trailing, spacing: 5) {
                Text(when)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(item.inDays <= 1 ? Theme.brand : .white.opacity(0.55))
                    .lineLimit(1)
                if let badge = item.badge {
                    Text(badge.uppercased())
                        .font(.system(size: 10, weight: .heavy))
                        .kerning(0.6)
                        .padding(.horizontal, 7).padding(.vertical, 3)
                        .background(item.urgent ? Theme.brand : Color.white.opacity(0.12), in: Capsule())
                        .foregroundStyle(item.urgent ? .black : .white.opacity(0.8))
                }
            }
        }
        .padding(.horizontal, 18)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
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
