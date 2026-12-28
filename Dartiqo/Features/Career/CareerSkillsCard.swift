import SwiftUI

// MARK: - Statistiky z odehraných zápasů

/// Co se dá vyčíst z jednoho dohraného zápasu kariéry, vždy z pohledu tvého hráče.
struct CareerMatchSample: Identifiable, Hashable {
    var id: Int
    var date: String
    var opponent: String?
    var won: Bool
    var average: Double?
    var first9: Double?
    var s180 = 0
    var s140 = 0
    var s100 = 0
    var highCheckout: Int?
    var checkoutHits = 0
    var checkoutAttempts = 0
    var legsWon = 0
    var legsLost = 0
    /// Legy, kde začínal soupeř: kolik jich bylo a kolik jsi vzal.
    var breakChances = 0
    var breaksWon = 0
    /// Legy hned po prohraném legu: kolik jich bylo a kolik jsi vzal.
    var bounceChances = 0
    var bouncesWon = 0
    /// Rozhodující legy (oba hráči leg od výhry).
    var decidingPlayed = 0
    var decidingWon = 0

    var checkoutPct: Double? { checkoutAttempts > 0 ? Double(checkoutHits) / Double(checkoutAttempts) * 100 : nil }
}

enum CareerMatchAnalyzer {
    /// Vzorek ze zápasu: přednostně podrobné statistiky ze simulace, jinak spočítané ze šipek.
    static func sample(_ m: CareerMatch, fallback: CareerPlayerDetail.Recent) -> CareerMatchSample? {
        guard m.finished else { return nil }
        let userId = m.userPlayerId
        var s = CareerMatchSample(id: m.id, date: fallback.date, opponent: fallback.opponent, won: fallback.won, average: fallback.average)

        if let sim = m.simulation, let p1 = sim.p1, let p2 = sim.p2, !sim.legs.isEmpty {
            let p1Id = m.result?.p1.id
            let userIsP1 = userId == nil || p1Id == nil || userId == p1Id
            let mine = userIsP1 ? p1 : p2
            s.average = mine.average ?? s.average
            s.first9 = mine.first9
            s.s180 = mine.s180
            s.s140 = mine.s140
            s.s100 = mine.s100
            s.highCheckout = mine.highCheckout
            s.checkoutHits = mine.checkoutHits
            s.checkoutAttempts = mine.checkoutAttempts
            let me = userId ?? p1Id ?? -1
            legs(sim.legs.map { (set: $0.set, starterMine: $0.starterId == me, winnerMine: $0.winnerId == me) }, legsToWin: m.legsToWin, into: &s)
            return s
        }

        let slot = m.userSlot ?? m.players.firstIndex { $0.id == userId } ?? 0
        return fromDarts(m.darts, userSlot: slot, legsToWin: m.legsToWin, base: s)
    }

    /// Zápas spočítaný ze šipek: návštěvy, přehozy, pokusy na double a kdo vzal který leg.
    private static func fromDarts(_ darts: [CareerMatch.Thrown], userSlot: Int, legsToWin: Int, base: CareerMatchSample) -> CareerMatchSample? {
        let ordered = darts.sorted { $0.seq < $1.seq }
        guard !ordered.isEmpty else { return base }
        var s = base
        var legResults: [(set: Int, starterMine: Bool, winnerMine: Bool)] = []

        var points = 0, thrown = 0, first9Points = 0, first9Darts = 0
        var index = 0
        while index < ordered.count {
            let legNo = ordered[index].leg
            var legDarts: [CareerMatch.Thrown] = []
            while index < ordered.count, ordered[index].leg == legNo {
                legDarts.append(ordered[index]); index += 1
            }
            var remaining = [501, 501]
            var userDartsInLeg = 0
            var winner: Int?
            var i = 0
            while i < legDarts.count, winner == nil {
                let who = legDarts[i].slot
                let start = remaining[who]
                var visit = 0, count = 0, bust = false
                while i < legDarts.count, legDarts[i].slot == who, count < 3, winner == nil {
                    let d = legDarts[i]
                    let before = remaining[who]
                    let onDouble = before == 50 || (before <= 40 && before % 2 == 0)
                    let after = before - d.score
                    let isDouble = d.multiplier == 2
                    if who == userSlot, onDouble { s.checkoutAttempts += 1 }
                    count += 1; i += 1
                    if after < 0 || after == 1 || (after == 0 && !isDouble) {
                        bust = true
                        remaining[who] = start
                        break
                    }
                    remaining[who] = after
                    visit += d.score
                    if after == 0 {
                        winner = who
                        if who == userSlot {
                            s.checkoutHits += 1
                            s.highCheckout = max(s.highCheckout ?? 0, start)
                        }
                    }
                }
                if who == userSlot {
                    let scored = bust ? 0 : visit
                    points += scored
                    thrown += count
                    if userDartsInLeg < 9 {
                        first9Points += scored
                        first9Darts += min(count, 9 - userDartsInLeg)
                    }
                    userDartsInLeg += count
                    if scored == 180 { s.s180 += 1 } else if scored >= 140 { s.s140 += 1 } else if scored >= 100 { s.s100 += 1 }
                }
            }
            if let winner {
                legResults.append((set: 1, starterMine: legDarts.first?.slot == userSlot, winnerMine: winner == userSlot))
            }
        }
        if thrown > 0 { s.average = Double(points) / Double(thrown) * 3 }
        if first9Darts > 0 { s.first9 = Double(first9Points) / Double(first9Darts) * 3 }
        legs(legResults, legsToWin: legsToWin, into: &s)
        return s
    }

    /// Legy po sobě: brejky, odpověď po ztraceném legu a rozhodující legy.
    private static func legs(_ list: [(set: Int, starterMine: Bool, winnerMine: Bool)], legsToWin: Int, into s: inout CareerMatchSample) {
        var mine = 0, theirs = 0
        var lostPrevious = false
        var currentSet = list.first?.set ?? 1
        for leg in list {
            if leg.set != currentSet { mine = 0; theirs = 0; currentSet = leg.set }
            if leg.winnerMine { s.legsWon += 1 } else { s.legsLost += 1 }
            if !leg.starterMine {
                s.breakChances += 1
                if leg.winnerMine { s.breaksWon += 1 }
            }
            if lostPrevious {
                s.bounceChances += 1
                if leg.winnerMine { s.bouncesWon += 1 }
            }
            if legsToWin > 1, mine == legsToWin - 1, theirs == legsToWin - 1 {
                s.decidingPlayed += 1
                if leg.winnerMine { s.decidingWon += 1 }
            }
            if leg.winnerMine { mine += 1 } else { theirs += 1 }
            if mine >= legsToWin || theirs >= legsToWin { mine = 0; theirs = 0 }
            lostPrevious = !leg.winnerMine
        }
    }
}

// MARK: - Dovednosti

/// Jedna dovednost: hodnocení hráče a k tomu, co ukazují tvoje skutečné zápasy.
struct CareerSkill: Identifiable, Hashable {
    enum Kind: String, CaseIterable { case scoring, finishing, consistency, pressure, mental, deciding }
    let kind: Kind
    let title: String
    let symbol: String
    let rating: Int
    let about: String
    var id: String { kind.rawValue }

    var color: Color { CareerSkill.color(rating) }

    static func color(_ value: Int) -> Color {
        value >= 70 ? Theme.positive : (value >= 40 ? Theme.brand : .orange)
    }

    static func all(_ a: CareerState.Attributes) -> [CareerSkill] {
        [
            CareerSkill(kind: .scoring, title: "Scoring", symbol: "scope", rating: a.scoring, about: "Kolik bodů dáváš za návštěvu. Průměr a velké návštěvy."),
            CareerSkill(kind: .finishing, title: "Zavírání", symbol: "checkmark.circle.fill", rating: a.finishing, about: "Jak často trefíš double, když máš zavřít."),
            CareerSkill(kind: .consistency, title: "Stabilita", symbol: "waveform.path.ecg", rating: a.consistency, about: "Jak moc se tvůj průměr liší zápas od zápasu. Čím menší rozptyl, tím líp."),
            CareerSkill(kind: .pressure, title: "Tlak", symbol: "bolt.fill", rating: a.pressure, about: "Legy, které vezmeš soupeři, když začínal on."),
            CareerSkill(kind: .mental, title: "Psychika", symbol: "brain.head.profile", rating: a.mental, about: "Jak odpovíš hned po prohraném legu."),
            CareerSkill(kind: .deciding, title: "Rozhodující leg", symbol: "flag.checkered", rating: a.decidingLeg, about: "Legy za stavu, kdy oba potřebujete už jen jeden."),
        ]
    }
}

/// Čísla k dovednostem spočítaná z posledních dohraných zápasů.
struct CareerSkillStats {
    /// Od nejnovějšího.
    let samples: [CareerMatchSample]

    struct Summary {
        var value: String
        var label: String
        var facts: [(String, String)]
    }

    /// Od nejstaršího, aby graf šel zleva doprava.
    var chronological: [CareerMatchSample] { samples.reversed() }
    var won: Int { samples.filter(\.won).count }

    func total(_ key: KeyPath<CareerMatchSample, Int>) -> Int { samples.reduce(0) { $0 + $1[keyPath: key] } }

    func percent(_ part: Int, _ whole: Int) -> String? {
        whole > 0 ? String(format: "%.0f %%", Double(part) / Double(whole) * 100) : nil
    }

    var averages: [Double] { samples.compactMap(\.average) }
    var meanAverage: Double? { averages.isEmpty ? nil : averages.reduce(0, +) / Double(averages.count) }
    var spread: Double? {
        guard averages.count >= 2, let mean = meanAverage else { return nil }
        return (averages.reduce(0) { $0 + pow($1 - mean, 2) } / Double(averages.count)).squareRoot()
    }

    /// Krátký řádek pod názvem dovednosti.
    func headline(_ kind: CareerSkill.Kind) -> String? {
        guard !samples.isEmpty else { return nil }
        switch kind {
        case .scoring: return meanAverage.map { String(format: "Ø %.1f průměr", $0) }
        case .finishing: return percent(total(\.checkoutHits), total(\.checkoutAttempts)).map { "\($0) na double" }
        case .consistency: return spread.map { String(format: "± %.1f rozptyl průměru", $0) }
        case .pressure: return percent(total(\.breaksWon), total(\.breakChances)).map { "\($0) brejků" }
        case .mental: return percent(total(\.bouncesWon), total(\.bounceChances)).map { "\($0) legů po ztrátě" }
        case .deciding:
            let played = total(\.decidingPlayed)
            return played > 0 ? "\(total(\.decidingWon)) z \(played) rozhodujících" : "Zatím žádný rozhodující leg"
        }
    }

    func summary(_ kind: CareerSkill.Kind) -> Summary? {
        guard !samples.isEmpty else { return nil }
        switch kind {
        case .scoring:
            let first9 = samples.compactMap(\.first9)
            return Summary(
                value: meanAverage.map { String(format: "%.1f", $0) } ?? "–",
                label: "PRŮMĚR",
                facts: [("180", "\(total(\.s180))"), ("140+", "\(total(\.s140))"), ("100+", "\(total(\.s100))"),
                        ("Prvních 9", first9.isEmpty ? "–" : String(format: "%.1f", first9.reduce(0, +) / Double(first9.count)))]
            )
        case .finishing:
            let high = samples.compactMap(\.highCheckout).max()
            return Summary(
                value: percent(total(\.checkoutHits), total(\.checkoutAttempts)) ?? "–",
                label: "CHECKOUT",
                facts: [("Trefené double", "\(total(\.checkoutHits))"), ("Pokusy", "\(total(\.checkoutAttempts))"), ("Nejvyšší zavření", high.map(String.init) ?? "–")]
            )
        case .consistency:
            return Summary(
                value: spread.map { String(format: "± %.1f", $0) } ?? "–",
                label: "ROZPTYL PRŮMĚRU",
                facts: [("Nejlepší zápas", averages.max().map { String(format: "%.1f", $0) } ?? "–"),
                        ("Nejhorší zápas", averages.min().map { String(format: "%.1f", $0) } ?? "–"),
                        ("Průměr", meanAverage.map { String(format: "%.1f", $0) } ?? "–")]
            )
        case .pressure:
            return Summary(
                value: percent(total(\.breaksWon), total(\.breakChances)) ?? "–",
                label: "BREJKY",
                facts: [("Brejky", "\(total(\.breaksWon))"), ("Legy na nástup soupeře", "\(total(\.breakChances))")]
            )
        case .mental:
            return Summary(
                value: percent(total(\.bouncesWon), total(\.bounceChances)) ?? "–",
                label: "ODPOVĚĎ PO ZTRÁTĚ",
                facts: [("Vzaté legy", "\(total(\.bouncesWon))"), ("Legy po prohraném", "\(total(\.bounceChances))")]
            )
        case .deciding:
            let played = total(\.decidingPlayed), won = total(\.decidingWon)
            return Summary(
                value: played > 0 ? "\(won):\(played - won)" : "–",
                label: "ROZHODUJÍCÍ LEGY",
                facts: [("Odehrané", "\(played)"), ("Úspěšnost", percent(won, played) ?? "–")]
            )
        }
    }

    /// Hodnota dovednosti v jednom zápase (pro graf a sparkline).
    func value(_ kind: CareerSkill.Kind, _ m: CareerMatchSample) -> (Double, String)? {
        switch kind {
        case .scoring, .consistency:
            return m.average.map { ($0, String(format: "%.1f", $0)) }
        case .finishing:
            return m.checkoutPct.map { ($0, "\(m.checkoutHits)/\(m.checkoutAttempts)") }
        case .pressure:
            return m.breakChances > 0 ? (Double(m.breaksWon) / Double(m.breakChances) * 100, "\(m.breaksWon)/\(m.breakChances)") : nil
        case .mental:
            return m.bounceChances > 0 ? (Double(m.bouncesWon) / Double(m.bounceChances) * 100, "\(m.bouncesWon)/\(m.bounceChances)") : nil
        case .deciding:
            return m.decidingPlayed > 0 ? (Double(m.decidingWon) / Double(m.decidingPlayed) * 100, "\(m.decidingWon)/\(m.decidingPlayed)") : nil
        }
    }

    /// Čára průměru v grafu: stejné číslo jako velká hodnota nahoře (sčítané přes všechny zápasy).
    func baseline(_ kind: CareerSkill.Kind) -> (value: Double, text: String)? {
        func pooled(_ part: Int, _ whole: Int) -> (Double, String)? {
            whole > 0 ? (Double(part) / Double(whole) * 100, String(format: "%.0f %%", Double(part) / Double(whole) * 100)) : nil
        }
        switch kind {
        case .scoring, .consistency: return meanAverage.map { ($0, String(format: "%.1f", $0)) }
        case .finishing: return pooled(total(\.checkoutHits), total(\.checkoutAttempts))
        case .pressure: return pooled(total(\.breaksWon), total(\.breakChances))
        case .mental: return pooled(total(\.bouncesWon), total(\.bounceChances))
        case .deciding: return pooled(total(\.decidingWon), total(\.decidingPlayed))
        }
    }

    func points(_ kind: CareerSkill.Kind) -> [SkillChart.Point] {
        chronological.compactMap { m in
            guard let (v, label) = value(kind, m) else { return nil }
            return SkillChart.Point(id: m.id, value: v, label: label, won: m.won, opponent: m.opponent, date: m.date)
        }
    }
}

/// Karta dovedností: radar s hodnocením, pod ním řádky se skutečnými čísly ze zápasů.
/// Klepnutím na dovednost se otevře detail s grafem zápas po zápasu.
struct CareerSkillsCard: View {
    let attributes: CareerState.Attributes
    /// Dohrané zápasy od nejnovějšího, nil = ještě se načítají.
    let samples: [CareerMatchSample]?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var opened: CareerSkill?
    @State private var shown: Double = 0

    private var skills: [CareerSkill] { CareerSkill.all(attributes) }
    private var stats: CareerSkillStats { CareerSkillStats(samples: samples ?? []) }
    private var overall: Int { skills.isEmpty ? 0 : skills.map(\.rating).reduce(0, +) / skills.count }

    var body: some View {
        OverviewSection(title: "Dovednosti", symbol: "chart.bar.fill") {
            VStack(spacing: 0) {
                summaryBlock
                    .padding(18)

                Rectangle().fill(Color.white.opacity(0.08)).frame(height: 0.5).padding(.leading, 18)

                ForEach(Array(skills.enumerated()), id: \.element.id) { index, skill in
                    Button {
                        opened = skill
                    } label: {
                        row(skill)
                    }
                    .buttonStyle(OverviewRowPressStyle())
                    if index < skills.count - 1 {
                        Rectangle().fill(Color.white.opacity(0.08)).frame(height: 0.5).padding(.leading, 70)
                    }
                }

                Rectangle().fill(Color.white.opacity(0.08)).frame(height: 0.5).padding(.leading, 18)
                HStack(spacing: 18) {
                    HeroMeter(title: "Forma", value: attributes.form)
                    HeroMeter(title: "Únava", value: attributes.fatigue, good: false)
                }
                .padding(18)
            }
        }
        .sensoryFeedback(.selection, trigger: opened)
        .steadySheet(item: $opened) { skill in
            CareerSkillDetailSheet(skills: skills, stats: stats, loaded: samples != nil, selected: skill.kind)
        }
        .onAppear {
            guard shown == 0 else { return }
            if reduceMotion { shown = 1; return }
            withAnimation(.timingCurve(0.2, 0.7, 0.2, 1, duration: 1.1).delay(0.15)) { shown = 1 }
        }
    }

    // MARK: Souhrn

    private var summaryBlock: some View {
        HStack(spacing: 16) {
            SkillRadar(skills: skills, shown: shown)
                .frame(width: 138, height: 138)

            VStack(alignment: .leading, spacing: 12) {
                VStack(alignment: .leading, spacing: 0) {
                    Text("\(overall)")
                        .font(.system(size: 44, weight: .black).width(.expanded))
                        .monospacedDigit()
                        .foregroundStyle(ProfileChrome.gradient)
                        .contentTransition(.numericText())
                    Text("CELKOVÉ HODNOCENÍ")
                        .font(.system(size: 10, weight: .semibold))
                        .kerning(0.8)
                        .foregroundStyle(.white.opacity(0.5))
                }
                record
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    @ViewBuilder
    private var record: some View {
        if let samples {
            if samples.isEmpty {
                Text("Po prvních zápasech tu uvidíš, jak ti to jde doopravdy.")
                    .font(.system(size: 12))
                    .foregroundStyle(.white.opacity(0.5))
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 3) {
                        ForEach(stats.chronological) { m in
                            RoundedRectangle(cornerRadius: 2, style: .continuous)
                                .fill(m.won ? Theme.positive : Color.red.opacity(0.85))
                                .frame(width: 7, height: 16)
                        }
                    }
                    Text(verbatim: "\(stats.won):\(samples.count - stats.won) · posledních \(samples.count)")
                        .font(.system(size: 12, weight: .semibold))
                        .monospacedDigit()
                        .foregroundStyle(.white.opacity(0.6))
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Posledních \(samples.count) zápasů, \(stats.won) výher")
            }
        } else {
            HStack(spacing: 8) {
                ProgressView().controlSize(.small)
                Text("Načítám zápasy…")
                    .font(.system(size: 12))
                    .foregroundStyle(.white.opacity(0.5))
            }
        }
    }

    // MARK: Řádek

    private func row(_ skill: CareerSkill) -> some View {
        let line = stats.points(skill.kind).map(\.value)
        return HStack(spacing: 12) {
            OverviewIcon(symbol: skill.symbol, color: skill.color)
            VStack(alignment: .leading, spacing: 3) {
                Text(skill.title)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                Text(samples == nil ? "…" : (stats.headline(skill.kind) ?? "Zatím bez zápasů"))
                    .font(.system(size: 12, weight: .medium))
                    .monospacedDigit()
                    .foregroundStyle(.white.opacity(0.5))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            Spacer(minLength: 6)
            if line.count >= 2 {
                Sparkline(values: line, color: skill.color, shown: shown)
                    .frame(width: 46, height: 22)
                    .accessibilityHidden(true)
            }
            VStack(alignment: .trailing, spacing: 5) {
                Text("\(skill.rating)")
                    .font(.system(size: 18, weight: .heavy).width(.expanded))
                    .monospacedDigit()
                    .foregroundStyle(.white)
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(.white.opacity(0.12))
                        Capsule().fill(skill.color)
                            .frame(width: max(3, geo.size.width * CGFloat(min(max(skill.rating, 0), 100)) / 100 * shown))
                    }
                }
                .frame(width: 40, height: 4)
            }
            Image(systemName: "chevron.right")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.white.opacity(0.3))
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 12)
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(skill.title), hodnocení \(skill.rating), \(stats.headline(skill.kind) ?? "bez dat")")
        .accessibilityHint("Otevře detail s grafem")
        .accessibilityAddTraits(.isButton)
    }
}

// MARK: - Detail dovednosti

/// Detail jedné dovednosti jako list: hodnocení, čísla ze zápasů a graf zápas po zápasu.
/// Mezi dovednostmi se dá přepínat ikonami nahoře nebo tažením do strany.
struct CareerSkillDetailSheet: View {
    let skills: [CareerSkill]
    let stats: CareerSkillStats
    let loaded: Bool
    @State var selected: CareerSkill.Kind
    @Environment(\.dismiss) private var dismiss

    private var current: CareerSkill? { skills.first { $0.kind == selected } }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                ForEach(skills) { skill in
                    let on = skill.kind == selected
                    Button {
                        withAnimation(.snappy(duration: 0.3)) { selected = skill.kind }
                    } label: {
                        Image(systemName: skill.symbol)
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(on ? .black : .white.opacity(0.7))
                            .frame(width: 40, height: 40)
                            .background(on ? AnyShapeStyle(Theme.brand) : AnyShapeStyle(Color.white.opacity(0.08)), in: Circle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(skill.title)
                    .accessibilityAddTraits(on ? .isSelected : [])
                }
                Spacer(minLength: 0)
                Button { dismiss() } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 40, height: 40)
                        .glassEffect(.regular.interactive(), in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Zavřít")
            }
            .padding(.horizontal, 18)
            .padding(.top, 18)
            .padding(.bottom, 6)

            TabView(selection: $selected) {
                ForEach(skills) { skill in
                    CareerSkillPage(skill: skill, stats: stats, loaded: loaded)
                        .tag(skill.kind)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
        }
        .background {
            ZStack(alignment: .top) {
                Color(uiColor: .systemBackground)
                LinearGradient(colors: [(current?.color ?? Theme.brand).opacity(0.28), .clear], startPoint: .top, endPoint: .center)
                    .animation(.easeOut(duration: 0.3), value: selected)
            }
            .ignoresSafeArea()
        }
        .sensoryFeedback(.selection, trigger: selected)
        .presentationDragIndicator(.visible)
        .preferredColorScheme(.dark)
    }
}

private struct CareerSkillPage: View {
    let skill: CareerSkill
    let stats: CareerSkillStats
    let loaded: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shown: Double = 0

    var body: some View {
        let summary = stats.summary(skill.kind)
        let points = stats.points(skill.kind)
        ScrollView {
            VStack(spacing: 18) {
                // Hodnocení
                VStack(spacing: 14) {
                    ZStack {
                        Circle().stroke(Color.white.opacity(0.1), lineWidth: 10)
                        Circle()
                            .trim(from: 0, to: CGFloat(min(max(skill.rating, 0), 100)) / 100 * shown)
                            .stroke(skill.color, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                        VStack(spacing: 0) {
                            Text("\(skill.rating)")
                                .font(.system(size: 40, weight: .black).width(.expanded))
                                .monospacedDigit()
                                .foregroundStyle(.white)
                            Text("ZE 100")
                                .font(.system(size: 9, weight: .semibold))
                                .kerning(0.8)
                                .foregroundStyle(.white.opacity(0.5))
                        }
                    }
                    .frame(width: 128, height: 128)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Hodnocení \(skill.rating) ze 100")

                    VStack(spacing: 6) {
                        Text(skill.title.uppercased())
                            .font(.system(size: 26, weight: .black).width(.expanded))
                            .foregroundStyle(ProfileChrome.gradient)
                            .multilineTextAlignment(.center)
                        Text(skill.about)
                            .font(.system(size: 14))
                            .foregroundStyle(.white.opacity(0.6))
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.horizontal, 12)
                }
                .padding(.top, 8)

                if let summary {
                    // Čísla ze zápasů
                    VStack(alignment: .leading, spacing: 14) {
                        HStack(alignment: .firstTextBaseline) {
                            Text("Z POSLEDNÍCH \(stats.samples.count) ZÁPASŮ")
                                .font(.system(size: 11, weight: .semibold))
                                .kerning(1)
                                .foregroundStyle(.white.opacity(0.5))
                            Spacer()
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text(summary.value)
                                .font(.system(size: 44, weight: .black).width(.expanded))
                                .monospacedDigit()
                                .foregroundStyle(.white)
                                .lineLimit(1)
                                .minimumScaleFactor(0.6)
                            Text(summary.label)
                                .font(.system(size: 11, weight: .semibold))
                                .kerning(0.8)
                                .foregroundStyle(skill.color)
                        }
                        LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible())], spacing: 10) {
                            ForEach(summary.facts, id: \.0) { fact in
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(fact.1)
                                        .font(.system(size: 20, weight: .heavy).width(.expanded))
                                        .monospacedDigit()
                                        .foregroundStyle(.white)
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.7)
                                    Text(fact.0)
                                        .font(.system(size: 12))
                                        .foregroundStyle(.white.opacity(0.55))
                                        .lineLimit(2)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(12)
                                .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                                .accessibilityElement(children: .combine)
                            }
                        }
                    }
                    .padding(16)
                    .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 22, style: .continuous))

                    // Graf
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("ZÁPAS PO ZÁPASU")
                                .font(.system(size: 11, weight: .semibold))
                                .kerning(1)
                                .foregroundStyle(.white.opacity(0.5))
                            Spacer()
                            legend(Theme.positive, "Výhra")
                            legend(.red, "Prohra")
                        }
                        if let base = stats.baseline(skill.kind), !points.isEmpty {
                            HStack(spacing: 6) {
                                Path { p in
                                    p.move(to: CGPoint(x: 0, y: 1))
                                    p.addLine(to: CGPoint(x: 16, y: 1))
                                }
                                .stroke(Theme.brand, style: StrokeStyle(lineWidth: 1.5, dash: [3, 3]))
                                .frame(width: 16, height: 2)
                                Text("Celkem \(base.text)")
                                    .font(.system(size: 11, weight: .semibold))
                                    .monospacedDigit()
                                    .foregroundStyle(Theme.brand)
                            }
                        }
                        if points.isEmpty {
                            Text("V posledních zápasech na tohle nedošlo.")
                                .font(.system(size: 13))
                                .foregroundStyle(.white.opacity(0.45))
                                .padding(.vertical, 20)
                                .frame(maxWidth: .infinity)
                        } else {
                            SkillChart(points: points, shown: shown,
                                       baseline: stats.baseline(skill.kind)?.value,
                                       floor: skill.kind == .scoring || skill.kind == .consistency ? max(0, (points.map(\.value).min() ?? 0) - 12) : 0)
                                .frame(height: 210)
                        }
                    }
                    .padding(16)
                    .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                } else {
                    OverviewPlaceholder(symbol: loaded ? "chart.bar.xaxis" : "hourglass",
                                        text: loaded ? "Zatím žádný dohraný zápas. Po prvních zápasech tu uvidíš graf." : "Načítám tvoje zápasy…")
                        .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                }
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 30)
        }
        .scrollIndicators(.hidden)
        .onAppear {
            guard shown == 0 else { return }
            if reduceMotion { shown = 1; return }
            withAnimation(.timingCurve(0.2, 0.7, 0.2, 1, duration: 0.9).delay(0.1)) { shown = 1 }
        }
    }

    private func legend(_ color: Color, _ text: String) -> some View {
        HStack(spacing: 4) {
            Circle().fill(color).frame(width: 7, height: 7)
            Text(text).font(.system(size: 11, weight: .medium)).foregroundStyle(.white.opacity(0.6))
        }
    }
}

// MARK: - Radar

/// Šestiúhelník dovedností: mřížka a vyplněný tvar podle hodnocení.
private struct SkillRadar: View {
    let skills: [CareerSkill]
    var shown: Double

    var body: some View {
        GeometryReader { geo in
            let size = min(geo.size.width, geo.size.height)
            let center = CGPoint(x: geo.size.width / 2, y: geo.size.height / 2)
            let radius = size / 2 - 14
            ZStack {
                ForEach([0.34, 0.67, 1.0], id: \.self) { level in
                    polygon(center: center, radius: radius, values: Array(repeating: level, count: skills.count))
                        .stroke(Color.white.opacity(level == 1 ? 0.18 : 0.08), lineWidth: 1)
                }
                ForEach(skills.indices, id: \.self) { i in
                    Path { p in
                        p.move(to: center)
                        p.addLine(to: point(center, radius, i, 1))
                    }
                    .stroke(Color.white.opacity(0.08), lineWidth: 1)
                }
                let values = skills.map { Double(min(max($0.rating, 0), 100)) / 100 * shown }
                polygon(center: center, radius: radius, values: values)
                    .fill(Theme.brand.opacity(0.22))
                polygon(center: center, radius: radius, values: values)
                    .stroke(Theme.brand, style: StrokeStyle(lineWidth: 2, lineJoin: .round))
                ForEach(skills.indices, id: \.self) { i in
                    Circle().fill(Theme.brand)
                        .frame(width: 5, height: 5)
                        .position(point(center, radius, i, values[i]))
                    Image(systemName: skills[i].symbol)
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(.white.opacity(0.6))
                        .position(point(center, radius + 10, i, 1))
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(skills.map { "\($0.title) \($0.rating)" }.joined(separator: ", "))
    }

    private func point(_ center: CGPoint, _ radius: CGFloat, _ index: Int, _ value: Double) -> CGPoint {
        let angle = -Double.pi / 2 + Double(index) * 2 * .pi / Double(max(skills.count, 1))
        return CGPoint(x: center.x + cos(angle) * radius * value, y: center.y + sin(angle) * radius * value)
    }

    private func polygon(center: CGPoint, radius: CGFloat, values: [Double]) -> Path {
        Path { p in
            for (i, v) in values.enumerated() {
                let pt = point(center, radius, i, max(v, 0.02))
                if i == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
            }
            p.closeSubpath()
        }
    }
}

// MARK: - Sparkline

private struct Sparkline: View {
    let values: [Double]
    let color: Color
    var shown: Double

    var body: some View {
        GeometryReader { geo in
            let lo = values.min() ?? 0, hi = values.max() ?? 1
            let span = max(hi - lo, 0.0001)
            let pts = values.enumerated().map { i, v in
                CGPoint(x: geo.size.width * CGFloat(i) / CGFloat(max(values.count - 1, 1)),
                        y: geo.size.height - 2 - (geo.size.height - 4) * CGFloat((v - lo) / span))
            }
            ZStack {
                Path { p in
                    guard let first = pts.first else { return }
                    p.move(to: first)
                    pts.dropFirst().forEach { p.addLine(to: $0) }
                }
                .trim(from: 0, to: shown)
                .stroke(color.opacity(0.9), style: StrokeStyle(lineWidth: 1.8, lineCap: .round, lineJoin: .round))
                if let last = pts.last {
                    Circle().fill(color).frame(width: 5, height: 5).position(last).opacity(shown)
                }
            }
        }
    }
}

// MARK: - Graf

/// Sloupce zápas po zápasu s přerušovanou čarou průměru. Klepnutím na sloupec se ukáže zápas.
struct SkillChart: View {
    struct Point: Identifiable, Hashable {
        var id: Int
        var value: Double
        var label: String
        var won: Bool
        var opponent: String?
        var date: String
    }
    let points: [Point]
    var shown: Double = 1
    var baseline: Double?
    /// Spodek osy; u průměrů nezačínáme od nuly, aby byly vidět rozdíly.
    var floor: Double = 0
    @State private var picked: Int?

    private var top: Double { max(points.map(\.value).max() ?? 1, 1) * 1.08 }
    private var low: Double { min(floor, top * 0.9) }
    private func height(_ v: Double, _ h: CGFloat) -> CGFloat { h * CGFloat(max(v - low, 0) / max(top - low, 0.0001)) * shown }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            GeometryReader { geo in
                let h = geo.size.height - 32
                ZStack(alignment: .topLeading) {
                    HStack(alignment: .bottom, spacing: 6) {
                        ForEach(Array(points.enumerated()), id: \.element.id) { index, p in
                            let on = picked == p.id
                            VStack(spacing: 4) {
                                Spacer(minLength: 0)
                                Text(p.label)
                                    .font(.system(size: 9, weight: .bold))
                                    .monospacedDigit()
                                    .foregroundStyle(.white.opacity(on ? 1 : 0.55))
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.6)
                                    .frame(height: 12)
                                RoundedRectangle(cornerRadius: 5, style: .continuous)
                                    .fill((p.won ? Theme.positive : Color.red).opacity(on || picked == nil ? 0.9 : 0.3))
                                    .frame(height: max(4, height(p.value, h)))
                                    .overlay {
                                        if on {
                                            RoundedRectangle(cornerRadius: 5, style: .continuous)
                                                .strokeBorder(.white, lineWidth: 1.5)
                                        }
                                    }
                                Text("\(index + 1)")
                                    .font(.system(size: 10, weight: .semibold))
                                    .monospacedDigit()
                                    .foregroundStyle(.white.opacity(on ? 1 : 0.4))
                                    .frame(height: 12)
                            }
                            .frame(maxWidth: .infinity)
                            .contentShape(Rectangle())
                            .onTapGesture {
                                withAnimation(.snappy(duration: 0.2)) { picked = on ? nil : p.id }
                            }
                        }
                    }
                    if let baseline {
                        // Čára průměru: od spodku sloupců (nad číslem zápasu) nahoru.
                        let y = geo.size.height - 16 - height(baseline, h)
                        Path { p in
                            p.move(to: CGPoint(x: 0, y: y))
                            p.addLine(to: CGPoint(x: geo.size.width, y: y))
                        }
                        .stroke(Theme.brand.opacity(0.9), style: StrokeStyle(lineWidth: 1.2, dash: [4, 4]))
                        .shadow(color: .black.opacity(0.5), radius: 2)
                        .allowsHitTesting(false)
                    }
                }
            }

            Group {
                if let p = points.first(where: { $0.id == picked }) {
                    HStack(spacing: 10) {
                        Text(p.won ? "V" : "P")
                            .font(.system(size: 12, weight: .heavy))
                            .foregroundStyle(.black)
                            .frame(width: 24, height: 24)
                            .background(p.won ? Theme.positive : Color.red, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                        VStack(alignment: .leading, spacing: 1) {
                            Text(p.opponent.map { "vs \($0)" } ?? "Zápas")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(.white)
                                .lineLimit(1)
                            Text(CareerText.date(p.date))
                                .font(.system(size: 11))
                                .foregroundStyle(.white.opacity(0.5))
                        }
                        Spacer(minLength: 8)
                        Text(p.label)
                            .font(.system(size: 17, weight: .heavy).width(.expanded))
                            .monospacedDigit()
                            .foregroundStyle(.white)
                    }
                } else {
                    Text("Klepni na sloupec a uvidíš zápas.")
                        .font(.system(size: 12))
                        .foregroundStyle(.white.opacity(0.4))
                        .frame(height: 24, alignment: .leading)
                }
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .transition(.opacity)
        }
        .sensoryFeedback(.selection, trigger: picked)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Graf posledních \(points.count) zápasů")
    }
}
