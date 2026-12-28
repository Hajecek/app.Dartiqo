import SwiftUI

/// Obrazovka před startem zápasu. Žlutá nahoře přechází do tmy, nahoře hráči a bilance,
/// pod nimi souboj v číslech a graf. U prvního vzájemného zápasu tvoje forma proti soupeři.
struct HeadToHeadPregameView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var series: HeadToHead
    var myName: String
    var myPhoto: Data?
    var theirPhoto: Data?
    var onContinue: () -> Void
    var onCancel: (() -> Void)?
    /// Los a rozhoz odpočítají samy. Ruční výběr hráče počká na klepnutí.
    var automatic = true

    @State private var progress: CGFloat = 0
    @State private var appeared = false
    @State private var chartRevealed = false
    @State private var didContinue = false
    @State private var autoToken = UUID()

    private var isDebut: Bool { series.played == 0 }
    private var duration: Double { reduceMotion ? 1.2 : 6 }
    private var opponentIsBot: Bool { series.opponentBotLevel != nil || series.isGhost }
    private var opponentAsset: String? { series.opponentBotLevel.map { BotLevel.get($0).photo } }

    var body: some View {
        let stats = H2HPregameStats.make(series: series, me: store.profile?.id ?? UUID(), allMatches: store.matches)
        GeometryReader { geo in
            let compact = geo.size.height < 700
            ZStack(alignment: .top) {
                H2HPregameBackground(shown: appeared)
                // Na výšku se vše vejde, na šířku nebo s malou výškou jde obsah posunout a nic nezajede pod tlačítko.
                ScrollView(.vertical) {
                VStack(spacing: 14) {
                    hero
                    if !stats.rows.isEmpty || stats.winShare != nil {
                        compareCard(stats, compact: compact)
                            .reveal(appeared, delay: 0.9)
                    }
                    if let chart = stats.chart {
                        chartCard(chart, stats: stats, plotHeight: Self.plotHeight(for: geo.size.height, stats: stats, compact: compact))
                            .reveal(appeared, delay: 1.1)
                    }
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 14)
                .padding(.top, 8)
                .padding(.bottom, 12)
                .frame(maxWidth: 560)
                .frame(maxWidth: .infinity)
                }
                .scrollBounceBehavior(.basedOnSize)
                .scrollIndicators(.hidden)
            }
        }
        .foregroundStyle(.white)
        .background(Color.black.ignoresSafeArea())
        .safeAreaInset(edge: .bottom, spacing: 0) { bottomBar.readableWidth(560) }
        .statusBarHidden(true)
        .persistentSystemOverlays(.hidden)
        .preferredColorScheme(.dark)
        .onAppear(perform: start)
        .onDisappear { autoToken = UUID() }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityLabel(stats))
        .accessibilityHint(automatic ? "Klepni Začít hru nebo počkej" : "Klepni Začít hru")
    }

    // MARK: Hlavička

    private var hero: some View {
        VStack(spacing: 10) {
            Text(kicker)
                .font(.system(size: 10, weight: .bold))
                .kerning(1.6)
                .foregroundStyle(.black.opacity(0.55))
                .lineLimit(1)
                .reveal(appeared, delay: 0.4)
            HStack(alignment: .top, spacing: 8) {
                player(name: myName, photo: myPhoto, bot: false, asset: nil, ring: H2HPalette.mine, badge: nil)
                    .reveal(appeared, delay: 0.45, x: -60)
                score
                    .layoutPriority(1)
                    .reveal(appeared, delay: 0.7, scale: true)
                player(
                    name: series.opponentName,
                    photo: theirPhoto,
                    bot: opponentIsBot,
                    asset: opponentAsset,
                    ring: H2HPalette.theirs,
                    badge: series.opponentBotLevel.map { "Lv.\($0)" }
                )
                .reveal(appeared, delay: 0.45, x: 60)
            }
            .padding(.horizontal, 4)
        }
        .padding(.top, 6)
        .padding(.bottom, 4)
        .background(alignment: .top) {
            // Tečky jen tady za hráči, do stran a dolů se ztratí.
            HomeDots(color: .black.opacity(0.16))
                .frame(height: 190)
                .padding(.horizontal, -14)
                .mask(
                    EllipticalGradient(
                        colors: [.black, .black.opacity(0.6), .clear],
                        center: .center,
                        startRadiusFraction: 0,
                        endRadiusFraction: 0.62
                    )
                )
                .offset(y: -20)
                .allowsHitTesting(false)
        }
    }

    private var kicker: String {
        if isDebut { return "✦ PREMIÉRA" }
        let games = h2hPregameCount(series.played, "ZÁPAS", "ZÁPASY", "ZÁPASŮ")
        return "HEAD-TO-HEAD · \(games)"
    }

    private func player(name: String, photo: Data?, bot: Bool, asset: String?, ring: Color, badge: String?) -> some View {
        VStack(spacing: 6) {
            Avatar(name: name, bot: bot, size: 64, photo: photo, asset: asset)
                .overlay(Circle().strokeBorder(Color.black, lineWidth: 3))
                .padding(2)
                .overlay(Circle().strokeBorder(ring, lineWidth: 2))
                .shadow(color: .black.opacity(0.3), radius: 10, y: 5)
                .overlay(alignment: .bottomTrailing) {
                    if let badge {
                        Text(badge)
                            .font(.system(size: 9, weight: .heavy))
                            .foregroundStyle(Theme.brand)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 2)
                            .background(Color.black, in: Capsule())
                            .offset(x: 4, y: 2)
                    }
                }
            Text(name.uppercased())
                .font(.system(size: 12, weight: .black).width(.expanded))
                .foregroundStyle(.black)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        // Pružný sloupec: kapsle pod skóre má přednost, jméno se radši zmenší nebo zkrátí.
        .frame(minWidth: 72, maxWidth: .infinity)
        .accessibilityHidden(true)
    }

    private var score: some View {
        VStack(spacing: 8) {
            HStack(spacing: 2) {
                Text("\(series.myWins)")
                Text(":").opacity(0.3)
                Text("\(series.theirWins)")
            }
            .font(.system(size: 48, weight: .black).width(.expanded))
            .kerning(-1.2)
            .monospacedDigit()
            .foregroundStyle(.black)
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            standing
        }
        .padding(.top, 6)
    }

    private var standing: some View {
        let (title, symbol, color): (String, String?, Color) = {
            if isDebut { return ("PRVNÍ VZÁJEMNÝ ZÁPAS", nil, .white) }
            if series.myWins > series.theirWins { return ("VEDEŠ", "arrow.up", H2HPalette.mine) }
            if series.myWins < series.theirWins { return ("PROHRÁVÁŠ", "arrow.down", H2HPalette.loss) }
            return ("VYROVNÁNO", "equal", .white)
        }()
        return HStack(spacing: 5) {
            if let symbol {
                Image(systemName: symbol)
                    .font(.system(size: 8, weight: .black))
                    .foregroundStyle(.black)
                    .frame(width: 15, height: 15)
                    .background(color, in: Circle())
            }
            Text(title)
                .font(.system(size: 9, weight: .heavy))
                .kerning(0.8)
                .foregroundStyle(.white)
                .lineLimit(1)
                .fixedSize()
        }
        .padding(.leading, symbol == nil ? 9 : 3)
        .padding(.trailing, 9)
        .padding(.vertical, 3)
        .background(Color.black, in: Capsule())
    }

    // MARK: Souboj v číslech

    private func compareCard(_ stats: H2HPregameStats, compact: Bool) -> some View {
        let rows = compact ? stats.rows.filter { $0.kind != .first9 } : stats.rows
        return VStack(spacing: 0) {
            if isDebut {
                HStack {
                    H2HPregameLabel(text: "TVOJE FORMA", color: H2HPalette.mine)
                    Spacer()
                    H2HPregameLabel(text: series.opponentName.uppercased())
                }
                .padding(.bottom, 4)
            }
            if let share = stats.winShare {
                winShare(share)
                    .padding(.bottom, rows.isEmpty ? 0 : 6)
            }
            ForEach(Array(rows.enumerated()), id: \.element.id) { index, row in
                if index > 0 || stats.winShare != nil {
                    Rectangle().fill(Color.white.opacity(0.06)).frame(height: 1)
                }
                H2HCompareRowView(row: row, shown: appeared, delay: 1.1 + Double(index) * 0.06)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .glassEffect(.regular.tint(Color.black.opacity(0.55)), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private func winShare(_ share: Double) -> some View {
        let mine = Int((share * 100).rounded())
        return VStack(spacing: 7) {
            HStack(alignment: .firstTextBaseline) {
                Text("\(mine) %")
                    .foregroundStyle(H2HPalette.mine)
                    .opacity(share >= 0.5 ? 1 : H2HPalette.dimmed)
                Spacer()
                H2HPregameLabel(text: "ÚSPĚŠNOST")
                Spacer()
                Text("\(100 - mine) %")
                    .foregroundStyle(H2HPalette.theirs)
                    .opacity(share <= 0.5 ? 1 : H2HPalette.dimmed)
            }
            .font(.system(size: 20, weight: .black).width(.expanded))
            .monospacedDigit()
            GeometryReader { geo in
                HStack(spacing: 3) {
                    Capsule().fill(H2HPalette.mine)
                        .frame(width: max(4, (geo.size.width - 3) * share))
                        .scaleEffect(x: appeared ? 1 : 0, anchor: .leading)
                    Capsule().fill(H2HPalette.theirs.opacity(0.85))
                        .scaleEffect(x: appeared ? 1 : 0, anchor: .trailing)
                }
                .animation(reduceMotion ? nil : .spring(response: 0.9, dampingFraction: 0.85).delay(1.05), value: appeared)
            }
            .frame(height: 8)
        }
    }

    // MARK: Graf

    /// Graf zabere místo, které na obrazovce zbude, ať pod ním nezeje prázdno.
    /// Odhad počítá s výškou hlavičky a řádků srovnání, krajní meze drží graf čitelný.
    static func plotHeight(for height: CGFloat, stats: H2HPregameStats, compact: Bool) -> CGFloat {
        let rows = CGFloat(compact ? stats.rows.filter { $0.kind != .first9 }.count : stats.rows.count)
        let fixed: CGFloat = 330 + rows * 34 + (stats.winShare == nil ? 0 : 26) + (stats.gapToReference == nil ? 0 : 22)
        return min(220, max(90, height - fixed))
    }

    private func chartCard(_ chart: H2HChart, stats: H2HPregameStats, plotHeight: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                H2HPregameLabel(text: chartTitle(chart))
                    .fixedSize()
                Spacer()
                if chart.kind != .form {
                    HStack(spacing: 8) {
                        legend("Ty", color: H2HPalette.mine)
                        legend(series.opponentName, color: H2HPalette.theirs)
                    }
                }
            }
            H2HLineChart(chart: chart, opponentName: series.opponentName, revealed: chartRevealed, plotHeight: plotHeight)
            if let gap = stats.gapToReference {
                gapLine(gap)
                    .opacity(chartRevealed ? 1 : 0)
                    .animation(reduceMotion ? nil : .easeOut(duration: 0.4).delay(1.4), value: chartRevealed)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 11)
        .glassEffect(.regular.tint(Color.black.opacity(0.55)), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private func chartTitle(_ chart: H2HChart) -> String {
        switch chart.kind {
        case .averages:
            return chart.mine.count >= H2HPregameStats.chartLength ? "PRŮMĚR · POSLEDNÍCH \(chart.mine.count)" : "PRŮMĚR V ZÁPASECH"
        case .record:
            return chart.mine.count >= H2HPregameStats.chartLength ? "BILANCE · POSLEDNÍCH \(chart.mine.count)" : "VÝVOJ BILANCE"
        case .form: return "TVŮJ PRŮMĚR · POSLEDNÍCH \(chart.mine.count)"
        }
    }

    private func legend(_ name: String, color: Color) -> some View {
        HStack(spacing: 3) {
            Circle().fill(color).frame(width: 6, height: 6)
            Text(name)
                .font(.system(size: 9, weight: .bold))
                .foregroundStyle(color.opacity(0.85))
                .lineLimit(1)
        }
    }

    private func gapLine(_ gap: Double) -> some View {
        let amount = abs(gap).formatted(.number.precision(.fractionLength(1)))
        let text: AttributedString = {
            var lead = AttributedString(gap > 0 ? "Na \(series.opponentName) ti chybí " : "Jsi nad jeho úrovní o ")
            lead.foregroundColor = .white.opacity(0.6)
            // Číslo má vždy jedno desetinné místo, proto vždy „bodu“.
            var value = AttributedString("\(amount) bodu")
            value.foregroundColor = H2HPalette.mine
            value.font = .system(size: 11, weight: .heavy)
            var end = AttributedString(".")
            end.foregroundColor = .white.opacity(0.6)
            return lead + value + end
        }()
        return Text(text)
            .font(.system(size: 11))
            .padding(.horizontal, 2)
    }

    // MARK: Spodní lišta

    /// Stejná spodní lišta jako setup: glass menu, plnění uvnitř tlačítka.
    private var bottomBar: some View {
        GlassEffectContainer(spacing: 10) {
            HStack(spacing: 10) {
                if onCancel != nil {
                    Button(action: cancel) {
                        Image(systemName: "xmark")
                            .font(.title3.weight(.semibold))
                            .foregroundStyle(.primary)
                            .frame(width: 56, height: 56)
                            .contentShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .glassEffect(.regular.interactive(), in: Circle())
                    .accessibilityLabel("Zavřít")
                }

                Button(action: continueNow) {
                    HStack(spacing: 8) {
                        Text("Začít hru")
                            .font(.headline)
                        Image(systemName: "play.fill")
                            .font(.subheadline.weight(.bold))
                    }
                    .foregroundStyle(.black)
                    .frame(maxWidth: .infinity, minHeight: 56, maxHeight: 56)
                    .background {
                        // U losu a rozhozu se kapsle plní a hra začne sama. Po ručním výběru čeká na klepnutí.
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Theme.brand
                                if automatic {
                                    Rectangle()
                                        .fill(.white.opacity(0.34))
                                        .frame(width: geo.size.width * progress)
                                }
                            }
                        }
                    }
                    .clipShape(Capsule())
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Začít hru")
                .accessibilityHint(automatic ? "Nebo počkej, hra začne sama" : "Spustí zápas")
            }
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 6)
        .frame(maxWidth: 560)
        .frame(maxWidth: .infinity)
    }

    // MARK: Průběh

    private func start() {
        progress = 0
        didContinue = false
        let token = UUID()
        autoToken = token
        if reduceMotion {
            appeared = true
            chartRevealed = true
        } else {
            appeared = true
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(1400))
                guard autoToken == token else { return }
                chartRevealed = true
            }
        }
        guard automatic else { return }
        withAnimation(.linear(duration: duration)) { progress = 1 }
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(duration))
            guard autoToken == token else { return }
            continueNow()
        }
    }

    private func continueNow() {
        guard !didContinue else { return }
        didContinue = true
        autoToken = UUID()
        onContinue()
    }

    private func cancel() {
        autoToken = UUID()
        didContinue = true
        onCancel?()
    }

    private func accessibilityLabel(_ stats: H2HPregameStats) -> String {
        var parts: [String]
        if isDebut {
            parts = ["První vzájemný zápas proti \(series.opponentName). Bilance se teprve založí."]
        } else {
            parts = ["Head-to-Head proti \(series.opponentName). \(series.standingTitle) \(series.recordLine)."]
        }
        if let share = stats.winShare {
            parts.append("Úspěšnost \(Int((share * 100).rounded())) procent.")
        }
        if let average = stats.rows.first(where: { $0.kind == .average }) {
            let mine = average.mine.map { H2HCompareRowView.text($0, format: .decimal) } ?? "neznámý"
            let theirs = average.theirs.map { H2HCompareRowView.text($0, format: .decimal) } ?? "neznámý"
            parts.append("Průměr \(mine) proti \(theirs).")
        }
        return parts.joined(separator: " ")
    }
}

// MARK: - Části

/// Česká čísla: 1 zápas, 2 zápasy, 5 zápasů.
private func h2hPregameCount(_ count: Int, _ one: String, _ few: String, _ many: String) -> String {
    "\(count) " + (count == 1 ? one : (2...4).contains(count) ? few : many)
}

/// Kapitálkový popisek v kartách.
private struct H2HPregameLabel: View {
    var text: String
    var color: Color = .white.opacity(0.5)

    var body: some View {
        Text(text)
            .font(.system(size: 9, weight: .bold))
            .kerning(1.2)
            .foregroundStyle(color)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
    }
}

/// Řádek srovnání: tvoje hodnota vlevo, popisek s pruhy od středu, soupeřova vpravo.
private struct H2HCompareRowView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var row: H2HCompareRow
    var shown: Bool
    var delay: Double

    var body: some View {
        let top = max(row.mine ?? 0, row.theirs ?? 0)
        // Bez obou hodnot nejde říct, kdo je lepší: nic se nezvýrazní a tvůj pruh je neutrální.
        let comparable = row.mine != nil && row.theirs != nil
        let mineStrong = comparable && row.better != .theirs
        let theirsStrong = comparable && row.better != .mine
        HStack(spacing: 10) {
            value(row.mine, color: H2HPalette.mine, strong: mineStrong, alignment: .leading)
            VStack(spacing: 5) {
                H2HPregameLabel(text: row.title)
                HStack(spacing: 3) {
                    bar(row.mine, top: top, color: comparable ? H2HPalette.mine : .white, strong: mineStrong, anchor: .trailing)
                    bar(row.theirs, top: top, color: H2HPalette.theirs, strong: theirsStrong, anchor: .leading)
                }
                .frame(height: 5)
            }
            value(row.theirs, color: H2HPalette.theirs, strong: theirsStrong, alignment: .trailing)
        }
        .padding(.vertical, 7)
    }

    private func value(_ number: Double?, color: Color, strong: Bool, alignment: Alignment) -> some View {
        Text(number.map { Self.text($0, format: row.format) } ?? "—")
            .font(.system(size: 16, weight: strong ? .heavy : .semibold))
            .monospacedDigit()
            .foregroundStyle(number == nil ? Color.white.opacity(0.3) : color)
            .opacity(number != nil && !strong ? H2HPalette.dimmed : 1)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .frame(width: 60, alignment: alignment)
    }

    private func bar(_ number: Double?, top: Double, color: Color, strong: Bool, anchor: UnitPoint) -> some View {
        GeometryReader { geo in
            let fraction = top > 0 ? (number ?? 0) / top : 0
            ZStack(alignment: anchor == .trailing ? .trailing : .leading) {
                Capsule().fill(Color.white.opacity(0.07))
                Capsule()
                    .fill(color.opacity(strong ? 1 : H2HPalette.dimmed))
                    .frame(width: geo.size.width * CGFloat(min(max(fraction, 0), 1)))
                    .scaleEffect(x: shown ? 1 : 0, anchor: anchor)
                    .animation(reduceMotion ? nil : .spring(response: 0.9, dampingFraction: 0.85).delay(delay), value: shown)
            }
        }
    }

    static func text(_ value: Double, format: H2HValueFormat) -> String {
        switch format {
        case .decimal:
            return value.formatted(.number.precision(.fractionLength(1)))
        case .percent:
            return "\(Int(value.rounded())) %"
        case .integer:
            return "\(Int(value.rounded()))"
        case .perLeg:
            return value.formatted(.number.precision(.fractionLength(value < 0.1 && value > 0 ? 2 : 1)))
        }
    }
}

/// Pozadí: žlutá nahoře přechází přes jantarovou do černé, přes ni plují dvě záře.
/// Při nástupu se barva rozleje shora.
private struct H2HPregameBackground: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var shown: Bool

    @State private var drift = false

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .top) {
                LinearGradient(
                    stops: [
                        .init(color: Theme.brand, location: 0),
                        .init(color: Color(red: 0.93, green: 0.82, blue: 0.0), location: 0.12),
                        .init(color: Color(red: 0.66, green: 0.53, blue: 0.0), location: 0.26),
                        .init(color: Color(red: 0.29, green: 0.22, blue: 0.0), location: 0.38),
                        .init(color: Color(red: 0.08, green: 0.06, blue: 0.0), location: 0.5),
                        .init(color: .black, location: 0.6)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                glow(Color(red: 1, green: 0.5, blue: 0), size: 300, blur: 70)
                    .offset(x: drift ? 150 : 90, y: drift ? 120 : 40)
                glow(Color(red: 1, green: 1, blue: 0.6), size: 250, blur: 60)
                    .offset(x: drift ? -110 : -170, y: drift ? 60 : -30)
            }
            .mask(alignment: .top) {
                Rectangle().frame(height: shown ? geo.size.height : 0)
            }
            .animation(reduceMotion ? nil : .easeOut(duration: 1.1).delay(0.1), value: shown)
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 8).repeatForever(autoreverses: true)) { drift = true }
        }
    }

    private func glow(_ color: Color, size: CGFloat, blur: CGFloat) -> some View {
        Circle()
            .fill(color.opacity(0.45))
            .frame(width: size, height: size)
            .blur(radius: blur)
    }
}

private extension View {
    /// Nástup prvku: zespodu, zboku nebo zvětšením, s pružinou a zpožděním.
    func reveal(_ visible: Bool, delay: Double, x: CGFloat = 0, scale: Bool = false) -> some View {
        modifier(H2HRevealModifier(visible: visible, delay: delay, x: x, scale: scale))
    }
}

private struct H2HRevealModifier: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var visible: Bool
    var delay: Double
    var x: CGFloat
    var scale: Bool

    func body(content: Content) -> some View {
        let shown = visible || reduceMotion
        content
            .opacity(shown ? 1 : 0)
            .offset(x: shown ? 0 : x, y: shown || x != 0 || scale ? 0 : 18)
            .scaleEffect(!scale || shown ? 1 : 0.6)
            .animation(reduceMotion ? nil : .spring(response: 0.55, dampingFraction: 0.82).delay(delay), value: visible)
    }
}

#if DEBUG
@MainActor
private enum PregamePreview {
    /// Store se sérií proti příteli a formou z X01 zápasů s návštěvami.
    static func store() -> (AppStore, HeadToHead?) {
        let store = PreviewSupport.store(activeMatch: false)
        guard let me = store.profile?.id else { return (store, nil) }
        let rival = Player(id: UUID(), name: "Tomáš")
        let results: [(Int, Int, Int)] = [(48, 52, 0), (52, 50, 1), (50, 54, 1), (58, 49, 0), (56, 52, 0), (62, 50, 0), (60, 53, 1), (63, 51, 0)]
        var matches: [Match] = []
        for (index, result) in results.enumerated() {
            var game = Match(config: GameConfig(legsToWin: 1), players: [Player(id: me, name: "Ty"), rival])
            game.finished = true
            game.completedAt = Date().addingTimeInterval(Double(index - results.count) * 3600)
            game.winner = result.2
            game.states[result.2].legs = 1
            game.visits = [
                Visit(player: 0, leg: 1, darts: [Dart(20), Dart(20), Dart(20)], credited: result.0, bust: false, checkout: false, remaining: 501 - result.0),
                Visit(player: 1, leg: 1, darts: [Dart(20), Dart(20), Dart(20)], credited: result.1, bust: false, checkout: false, remaining: 501 - result.1)
            ]
            matches.append(game)
        }
        store.data.matches = matches
        let series = HeadToHead.series(from: matches, me: me, key: RivalKey(kind: .person(rival.id)))
        return (store, series)
    }
}

#Preview("Vzájemné zápasy") {
    let (store, series) = PregamePreview.store()
    return HeadToHeadPregameView(
        series: series ?? PreviewSupport.sampleHeadToHead,
        myName: "Ty",
        myPhoto: nil,
        theirPhoto: nil,
        onContinue: {},
        onCancel: {}
    )
    .dartiqoPreview(store)
}

#Preview("První zápas · bot") {
    let (store, _) = PregamePreview.store()
    return HeadToHeadPregameView(
        series: .empty(key: RivalKey(kind: .bot(7)), name: "Viktor", botLevel: 7),
        myName: "Ty",
        myPhoto: nil,
        theirPhoto: nil,
        onContinue: {},
        onCancel: {}
    )
    .dartiqoPreview(store)
}

#Preview("První zápas · přítel") {
    let (store, _) = PregamePreview.store()
    return HeadToHeadPregameView(
        series: .empty(key: RivalKey(kind: .person(UUID())), name: "Novák"),
        myName: "Ty",
        myPhoto: nil,
        theirPhoto: nil,
        onContinue: {},
        onCancel: {}
    )
    .dartiqoPreview(store)
}
#endif
