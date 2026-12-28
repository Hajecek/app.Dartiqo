import SwiftUI

/// Přehled kariéry: barevná hlavička s hráčem a datem, rozhodnutí, žebříčky a program. Zprávy jsou v toolbaru.
struct CareerOverviewView: View {
    var openTab: (CareerShellView.Tab) -> Void
    @EnvironmentObject private var store: CareerStore
    @State private var detail: OverviewDetail?
    /// Podoba podle velikosti okna: na iPadu nízká hlavička, v širokém okně zápas vlevo a žebříčky vpravo.
    @State private var page = PageShape.last

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                if let s = store.state {
                    if page == .phone { hero(s) } else { strip(s) }
                    MainAside(wide: page == .wide, gap: 18, spacing: 18, narrow: WideLayout.usesColumns ? WideLayout.readable : .infinity) {
                        now(s)
                        rankings(s).aside()
                        defence(s).aside()
                        playerCard(s).aside()
                        upcoming(s)
                    }
                    .environment(\.overviewTitleInCard, page != .phone)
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
            // Barva značky jede se scrollem jako na domovské obrazovce.
            .background(alignment: .top) {
                HomeHeroBackground()
                    .offset(y: -HomeHeroBackground.overhang)
            }
        }
        .scrollIndicators(.hidden)
        .tracksPage($page)
        // Obnova jako na domovské obrazovce: kapka z ostrůvku.
        .islandRefresh { await store.reload(); await store.loadNews() }
        .background(Color.black)
        .toolbarBackground(.hidden, for: .navigationBar)
        .toolbar {
            if let s = store.state {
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
        .steadySheet(item: $detail) { which in
            NavigationStack {
                switch which {
                case .date: CareerDateSheet(openCalendar: { detail = nil; openTab(.calendar) })
                case .tourCard: CareerTourCardSheet(openRankings: { detail = nil; openTab(.rankings) })
                }
            }
            .environmentObject(store)
            .presentationDetents([.medium, .large])
        }
    }

    /// Co je teď na řadě: rozehraný nebo další zápas, rozhodnutí, nejbližší turnaj.
    @ViewBuilder
    private func now(_ s: CareerState) -> some View {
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
                CareerNextMatchCard(decision: d, match: m, state: s, large: page != .phone)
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
    }

    // MARK: Hlavička

    /// Nízká hlavička velkého okna: hráč s datem vlevo, peníze a žebříček vpravo, ať je další zápas hned vidět.
    private func strip(_ s: CareerState) -> some View {
        HStack(spacing: 18) {
            if let p = s.player {
                Button { openTab(.player) } label: {
                    CareerAvatar(name: "\(p.firstName) \(p.lastName)", isUser: true, size: 84)
                        .shadow(color: .black.opacity(0.35), radius: 12, y: 6)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Profil hráče")
            }
            VStack(alignment: .leading, spacing: 3) {
                Button { detail = .date } label: {
                    HStack(spacing: 6) {
                        Text(verbatim: "SEZÓNA \(s.career.currentSeason) · \(CareerText.date(s.career.currentGameDate, year: false))")
                            .kerning(0.6)
                        Image(systemName: "chevron.right").font(.system(size: 10, weight: .heavy)).opacity(0.6)
                    }
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.65))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Herní datum " + CareerText.date(s.career.currentGameDate))
                Text(verbatim: (s.player.map { "\($0.firstName) \($0.lastName)" } ?? s.career.name).uppercased())
                    .font(.system(size: 34, weight: .black).width(.expanded))
                    .kerning(-1.2)
                    .minimumScaleFactor(0.5)
                    .foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.35), radius: 8, y: 3)
                    .accessibilityAddTraits(.isHeader)
                if let p = s.player {
                    Text(verbatim: [[CareerText.flag(p.country), CareerText.countryName(p.country)].compactMap { $0 }.joined(separator: " "),
                                    p.age.map { "\($0) let" }].compactMap { $0 }.joined(separator: "  ·  "))
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.75))
                }
            }
            .lineLimit(1)
            .frame(maxWidth: .infinity, alignment: .leading)
            panel(s).frame(width: page == .wide ? 420 : 330)
        }
        .padding(.top, 10)
        .padding(.bottom, 4)
        .frame(maxWidth: page == .wide ? MainAside.widest : WideLayout.readable)
    }

    private func panel(_ s: CareerState) -> some View {
        CareerHeroPanel(
            prize: s.finance?.careerEarnings ?? s.rankings?["pdc_order_of_merit"]?.amount ?? 0,
            ranks: (s.rankings ?? [:]).sorted { order($0.key) < order($1.key) }.map { ($0.key, $0.value) },
            openMoney: { openTab(.money) }
        )
    }

    /// Hlavička jako na domovské obrazovce: datum na stupnici, jméno velkým písmem a skleněný panel s penězi a žebříčkem.
    private func hero(_ s: CareerState) -> some View {
        VStack(spacing: 0) {
            Button { detail = .date } label: {
                ZStack {
                    HomeTicks()
                        .frame(height: 80)
                    VStack(spacing: 6) {
                        Text(verbatim: "SEZÓNA \(s.career.currentSeason)")
                            .font(.system(size: 14, weight: .semibold))
                            .kerning(1)
                            .foregroundStyle(.white.opacity(0.55))
                        Text(CareerText.date(s.career.currentGameDate, year: false))
                            .font(.system(size: 22, weight: .bold).width(.expanded))
                            .kerning(-0.6)
                            .foregroundStyle(.white)
                    }
                }
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Herní datum " + CareerText.date(s.career.currentGameDate))

            ZStack {
                HomeDots()
                    .frame(height: 200)
                    .mask(
                        RadialGradient(colors: [.black, .black.opacity(0.6), .clear], center: .center, startRadius: 20, endRadius: 200)
                    )
                VStack(spacing: 12) {
                    if let p = s.player {
                        Button { openTab(.player) } label: {
                            CareerAvatar(name: "\(p.firstName) \(p.lastName)", isUser: true, size: 96)
                                .shadow(color: .black.opacity(0.35), radius: 12, y: 6)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Profil hráče")
                    }
                    Text(verbatim: (s.player.map { "\($0.firstName) \($0.lastName)" } ?? s.career.name).uppercased())
                        .font(.system(size: 30, weight: .black).width(.expanded))
                        .kerning(-1)
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                        .foregroundStyle(ProfileChrome.gradient)
                        .shadow(color: .black.opacity(0.45), radius: 8, y: 4)
                        .padding(.horizontal, 8)
                    if let p = s.player {
                        Text(verbatim: [[CareerText.flag(p.country), CareerText.countryName(p.country)].compactMap { $0 }.joined(separator: " "),
                                        p.age.map { "\($0) let" }].compactMap { $0 }.joined(separator: "  ·  "))
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.75))
                            .padding(.top, -6)
                    }
                }
                .padding(.vertical, 10)
            }

            panel(s).padding(.top, 4)
        }
        .padding(.bottom, 10)
    }

    /// Hráč zvlášť: fotka, věk, status a kondice.
    @ViewBuilder
    private func playerCard(_ s: CareerState) -> some View {
        if let p = s.player {
            OverviewSection(title: "Hráč", symbol: "person.fill", action: ("Profil", { openTab(.player) })) {
                VStack(spacing: 0) {
                    Button { openTab(.player) } label: {
                        HStack(spacing: 14) {
                            OverviewIcon(symbol: p.tourCard.holder ? "person.crop.circle.badge.checkmark" : "person.fill", color: p.tourCard.holder ? Theme.brand : .gray)
                            VStack(alignment: .leading, spacing: 4) {
                                Text(verbatim: "\(p.firstName) \(p.lastName)")
                                    .font(.system(size: 17, weight: .semibold))
                                    .foregroundStyle(.white)
                                    .lineLimit(1)
                                Text(verbatim: [CareerText.flag(p.country), p.age.map { "\($0) let" }].compactMap { $0 }.joined(separator: "  "))
                                    .font(.system(size: 14))
                                    .foregroundStyle(.white.opacity(0.5))
                                Text(p.tourCard.holder ? "PROFESIONÁL · TOUR CARD" : CareerText.level(s.career.startLevel).uppercased())
                                    .font(.system(size: 10, weight: .heavy))
                                    .kerning(0.8)
                                    .foregroundStyle(p.tourCard.holder ? .black : .white.opacity(0.8))
                                    .padding(.horizontal, 8).padding(.vertical, 4)
                                    .background(p.tourCard.holder ? Theme.brand : Color.white.opacity(0.12), in: Capsule())
                                    .padding(.top, 2)
                            }
                            Spacer(minLength: 8)
                            Image(systemName: "arrowtriangle.right.fill")
                                .font(.system(size: 10))
                                .foregroundStyle(.white.opacity(0.35))
                        }
                        .padding(16)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(OverviewRowPressStyle())
                    Rectangle().fill(Color.white.opacity(0.08)).frame(height: 0.5).padding(.leading, 16)
                    HStack(spacing: 14) {
                        HeroMeter(title: "Forma", value: p.attributes.form, good: true)
                        HeroMeter(title: "Únava", value: p.attributes.fatigue, good: false)
                        HeroMeter(title: "Checkout", value: Int(p.attributes.checkoutPct.rounded()), good: true, suffix: " %")
                    }
                    .padding(16)
                }
            }
        }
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
                .readableWidth(440)
            }
        }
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

    // MARK: Obhajoba

    /// Kolik hráč do konce sezóny obhajuje v obou žebříčcích a nejbližší turnaje, kde mu peníze odpadnou.
    @ViewBuilder
    private func defence(_ s: CareerState) -> some View {
        if let o = s.defenceOutlook, o.count > 0 || !o.next.isEmpty {
            OverviewSection(title: "Obhajoba \(o.season)", symbol: "shield.lefthalf.filled", action: ("Kalendář", { openTab(.calendar) })) {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 10) {
                        DefenceTotalTile(ranking: .oom, amount: o.total)
                        DefenceTotalTile(ranking: .protour, amount: o.totalProtour)
                    }
                    Text(verbatim: CareerText.defenceCount(o.count) + " do konce sezóny. Peníze odpadnou po skončení turnaje, zároveň přibudou nové.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    VStack(spacing: 12) {
                        ForEach(o.next, id: \.id) { t in
                            NavigationLink(value: CareerRoute.tournament(t.id)) {
                                CareerTournamentRow(name: t.name, tier: t.tier, start: t.startDate, end: t.endDate,
                                                    detail: [CareerText.range(t.startDate, t.endDate), t.inDays.map { CareerText.inDays($0) }].compactMap { $0 }.joined(separator: " · "),
                                                    defenses: t.defenses)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(16)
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
            let defendingText = t.flatMap { CareerText.defensesShort($0.defenses) }
            let (title, detail, symbol, color): (String, String, String, Color) = switch e.type {
            case "round": (e.title, "Tvůj zápas", "target", Theme.brand)
            case "registration": (name, ["Přihláška", tierText, defendingText].compactMap { $0 }.joined(separator: " · "), "hand.raised.fill", tint)
            case "tournament_start": (name, ["Začíná", tierText, t?.city, defendingText].compactMap { $0 }.joined(separator: " · "), tier.map { CareerText.tierSymbol($0) } ?? "flag.fill", tint)
            case "month": (e.title, "Výplaty a žebříčky", "calendar", .gray)
            case "season_end": (e.title, "Bilance sezóny", "trophy.fill", Theme.brand)
            default: (e.title, "", "circle.fill", .gray)
            }
            let locked = e.access == "none"
            let badge: String? = locked ? "Bez přístupu" : e.requiresDecision ? "Rozhodni" : (e.tournamentId.map { registered.contains($0) } == true ? "Přihlášen" : nil)
            items.append(ProgramItem(id: "e\(e.id)", date: e.date, inDays: e.inDays, title: title, detail: detail, symbol: symbol,
                                     color: color, badge: badge, urgent: e.requiresDecision, tournamentID: e.tournamentId, locked: locked))
        }
        for t in s.registrations where (t.inDays ?? 0) >= 0 && t.id != shown && !covered.contains(t.id) {
            items.append(ProgramItem(id: "t\(t.id)", date: t.startDate, inDays: t.inDays ?? 0, title: t.name,
                                     detail: [CareerText.tier(t.tier), t.city, CareerText.defensesShort(t.defenses)].compactMap { $0 }.joined(separator: " · "),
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
            ("darts masters", "world_series"), ("q-school", "qschool"), ("qualifying", "qschool"), ("protour", "protour"), ("players championship", "protour"),
            ("challenge", "challenge"), ("development", "development"), ("women", "womens"),
            ("european", "european"), ("regional", "regional"),
        ]
        return rules.first { n.contains($0.0) }?.1
    }

}

// MARK: - Prvky přehledu

/// Skleněný panel pod jménem: prize money a pozice v žebříčku. Čísla při zobrazení naběhnou,
/// klepnutím na žebříček se přepíná mezi tvými žebříčky.
private struct CareerHeroPanel: View {
    var prize: Double
    var ranks: [(code: String, rank: CareerState.Ranking)]
    var openMoney: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var index = 0
    @State private var counted: Double = 0

    var body: some View {
        HStack(spacing: 0) {
            Button(action: openMoney) {
                VStack(alignment: .leading, spacing: 4) {
                    label("banknote.fill", "PRIZE MONEY", Theme.positive)
                    HStack(alignment: .firstTextBaseline, spacing: 3) {
                        Text("£")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(Theme.brand)
                        MoneyCounter(value: prize * counted)
                            .font(.system(size: 24, weight: .black).width(.expanded))
                            .kerning(-1)
                            .monospacedDigit()
                            .foregroundStyle(.white)
                            .lineLimit(1)
                            .minimumScaleFactor(0.5)
                    }
                    Text("Výdělky v kariéře")
                        .font(.system(size: 11))
                        .foregroundStyle(.white.opacity(0.45))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.trailing, 12)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Prize money \(CareerText.money(prize))")

            Rectangle()
                .fill(Color.white.opacity(0.12))
                .frame(width: 1, height: 52)

            rankSide
                .padding(.leading, 14)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 12)
        .glassEffect(.regular.tint(Color.black.opacity(0.25)), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .sensoryFeedback(.selection, trigger: index)
        .onAppear {
            guard counted == 0 else { return }
            if reduceMotion { counted = 1; return }
            withAnimation(.timingCurve(0.2, 0.7, 0.2, 1, duration: 1.4).delay(0.25)) { counted = 1 }
        }
    }

    @ViewBuilder
    private var rankSide: some View {
        if ranks.isEmpty {
            VStack(alignment: .leading, spacing: 4) {
                label("list.number", "ŽEBŘÍČEK", .gray)
                Text("–")
                    .font(.system(size: 24, weight: .black).width(.expanded))
                    .foregroundStyle(.white)
                Text("Zatím bez bodů")
                    .font(.system(size: 11))
                    .foregroundStyle(.white.opacity(0.45))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            let item = ranks[index % ranks.count]
            let color = RankingGoal.color(item.code)
            let movement = item.rank.previousPosition.map { $0 - item.rank.position }
            Button {
                guard ranks.count > 1 else { return }
                withAnimation(.snappy(duration: 0.35)) { index = (index + 1) % ranks.count }
            } label: {
                VStack(alignment: .leading, spacing: 4) {
                    label(RankingGoal.symbol(item.code), CareerText.system(item.code).uppercased(), color)
                    HStack(alignment: .firstTextBaseline, spacing: 5) {
                        RankCounter(value: Double(item.rank.position) * counted)
                            .font(.system(size: 24, weight: .black).width(.expanded))
                            .kerning(-1)
                            .monospacedDigit()
                            .foregroundStyle(.white)
                            .contentTransition(.numericText(value: Double(item.rank.position)))
                            .lineLimit(1)
                            .minimumScaleFactor(0.5)
                        if let movement, movement != 0 {
                            HStack(spacing: 1) {
                                Image(systemName: movement > 0 ? "arrowtriangle.up.fill" : "arrowtriangle.down.fill")
                                    .font(.system(size: 8))
                                Text("\(abs(movement))")
                                    .font(.system(size: 11, weight: .bold))
                                    .monospacedDigit()
                            }
                            .foregroundStyle(movement > 0 ? Theme.positive : .red)
                        }
                    }
                    goalBar(item.code, position: item.rank.position, color: color)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .overlay(alignment: .topTrailing) {
                if ranks.count > 1 {
                    HStack(spacing: 3) {
                        ForEach(ranks.indices, id: \.self) { i in
                            Capsule()
                                .fill(i == index % ranks.count ? color : Color.white.opacity(0.22))
                                .frame(width: i == index % ranks.count ? 10 : 4, height: 4)
                        }
                    }
                    .padding(.top, 5)
                    .accessibilityHidden(true)
                }
            }
            .accessibilityLabel("\(CareerText.system(item.code)), \(item.rank.position). místo")
            .accessibilityHint(ranks.count > 1 ? "Klepnutím přepneš na další žebříček" : "")
        }
    }

    /// Ukazatel cesty k hranici postupu, u žebříčků bez hranice jen částka.
    @ViewBuilder
    private func goalBar(_ code: String, position: Int, color: Color) -> some View {
        if let goal = RankingGoal.target(code) {
            let done = position <= goal.position
            VStack(alignment: .leading, spacing: 4) {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.white.opacity(0.12))
                        Capsule().fill(color)
                            .frame(width: max(4, geo.size.width * min(1, Double(goal.position) / Double(max(position, 1))) * counted))
                    }
                }
                .frame(height: 3)
                Text(done ? "V top \(goal.position) ✓" : "\(position - goal.position) míst do top \(goal.position)")
                    .font(.system(size: 11))
                    .foregroundStyle(done ? Theme.positive : .white.opacity(0.45))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
        } else {
            Text("Ve žebříčku")
                .font(.system(size: 11))
                .foregroundStyle(.white.opacity(0.45))
        }
    }

    private func label(_ symbol: String, _ text: String, _ color: Color) -> some View {
        HStack(spacing: 5) {
            Image(systemName: symbol)
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(color)
            Text(text)
                .font(.system(size: 9, weight: .semibold))
                .kerning(0.9)
                .foregroundStyle(.white.opacity(0.5))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .padding(.trailing, 30)
    }
}

/// Částka, která plynule naběhne: celé libry s mezerami po tisících, od milionu zkráceně.
private struct MoneyCounter: View, Animatable {
    var value: Double
    var animatableData: Double {
        get { value }
        set { value = newValue }
    }

    var body: some View {
        Text(text)
    }

    private var text: String {
        if value >= 1_000_000 {
            return String(format: "%.2f", value / 1_000_000).replacingOccurrences(of: ".", with: ",") + " mil."
        }
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.groupingSeparator = "\u{2009}"
        f.maximumFractionDigits = 0
        return f.string(from: NSNumber(value: value.rounded())) ?? "0"
    }
}

/// Pozice v žebříčku, která při zobrazení naběhne.
private struct RankCounter: View, Animatable {
    var value: Double
    var animatableData: Double {
        get { value }
        set { value = newValue }
    }

    var body: some View {
        Text(verbatim: "\(Int(value.rounded()))")
    }
}

struct HeroMeter: View {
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

/// Obhajoba v seznamech: štít a za každý žebříček barevná kapsle („£10 tis. Světový“), vše na jednom řádku.
/// Za co peníze byly a co se stane po turnaji, je v detailu turnaje.
struct CareerDefenseChips: View {
    let defenses: [CareerDefense]

    var body: some View {
        if !defenses.isEmpty {
            HStack(spacing: 5) {
                Image(systemName: "shield.lefthalf.filled")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(.secondary)
                ForEach(defenses) { d in
                    let tint = RankingGoal.color(d.ranking.code)
                    HStack(spacing: 4) {
                        Text(verbatim: CareerText.compactMoney(d.value.amount)).monospacedDigit()
                        Text(verbatim: d.ranking.short).opacity(0.7)
                    }
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(tint)
                    .padding(.horizontal, 7).padding(.vertical, 3)
                    .background(tint.opacity(0.14), in: Capsule())
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Obhajuješ " + defenses.map { CareerText.compactMoney($0.value.amount) + " ve " + ($0.ranking == .oom ? "světovém" : "ProTour") + " žebříčku" }.joined(separator: " a "))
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
                            CareerDefenseChips(defenses: t.defenses).padding(.top, 4)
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
                .readableWidth(440)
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
    /// Hráč na turnaj nesmí (např. Q-School s Tour Card) – řádek je šedý.
    var locked = false
    /// Prize money, kterou hráč u turnaje obhajuje (Order of Merit, ProTour).
    var defenses: [CareerDefense] = []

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
                CareerDefenseChips(defenses: defenses).padding(.top, 2)
            }
            Spacer(minLength: 0)
            if locked {
                Text("Bez přístupu")
                    .font(.caption2.weight(.semibold))
                    .padding(.horizontal, 7).padding(.vertical, 3)
                    .background(Color.gray.opacity(0.25), in: Capsule())
                    .foregroundStyle(.secondary)
            } else if let badge {
                Text(badge)
                    .font(.caption2.weight(.semibold))
                    .padding(.horizontal, 7).padding(.vertical, 3)
                    .background(Theme.accentFill.opacity(0.9), in: Capsule())
                    .foregroundStyle(Theme.onAccent)
            }
        }
        .saturation(locked ? 0 : 1)
        .opacity(locked ? 0.5 : 1)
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

/// Součet obhajoby v jednom žebříčku do konce sezóny.
private struct DefenceTotalTile: View {
    let ranking: CareerDefense.Ranking
    let amount: Double

    var body: some View {
        let tint = RankingGoal.color(ranking.code)
        VStack(alignment: .leading, spacing: 3) {
            Text(ranking.rawValue.uppercased())
                .font(.system(size: 10, weight: .heavy))
                .kerning(0.8)
                .foregroundStyle(tint)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(verbatim: amount > 0 ? CareerText.money(amount) : "—")
                .font(.title3.weight(.black))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(tint.opacity(0.12), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(alignment: .topTrailing) {
            Image(systemName: "shield.lefthalf.filled")
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(tint.opacity(0.6))
                .padding(10)
        }
        .accessibilityElement(children: .combine)
    }
}

extension EnvironmentValues {
    /// Nadpis sekce uvnitř karty, ať karty vedle sebe začínají ve stejné výšce.
    @Entry var overviewTitleInCard = false
}

/// Nadpis sekce velkými písmeny se žlutou ikonou a pod ním tmavá karta, stejně jako v Tréninku a na Domů.
struct OverviewSection<Content: View>: View {
    let title: String
    let symbol: String
    var action: (String, () -> Void)? = nil
    @ViewBuilder var content: Content
    @Environment(\.overviewTitleInCard) private var inCard

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 26, style: .continuous)
        VStack(alignment: .leading, spacing: inCard ? 0 : 12) {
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
            .padding(.horizontal, inCard ? 18 : 9)
            .padding(.top, inCard ? 4 : 0)
            .frame(minHeight: 44)
            content
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(inCard ? .clear : Color(white: 0.085), in: shape)
                .clipShape(shape)
        }
        .background(inCard ? Color(white: 0.085) : .clear, in: shape)
        .padding(.top, inCard ? 0 : 8)
    }
}

/// Čtvercová ikona v barvě kategorie s černým symbolem (neutrální šedá má bílý).
struct OverviewIcon: View {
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

struct OverviewPlaceholder: View {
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

struct OverviewRowPressStyle: ButtonStyle {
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
    var locked = false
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
        .saturation(item.locked ? 0 : 1)
        .opacity(item.locked ? 0.5 : 1)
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
