import SwiftUI

/// Sdílený zápas ve feedu: tmavá prémiová karta se žlutou září (sourozenec karty úspěchu).
/// Nahoře výsledek s vítězem ve značkové žluté a trofejí, pod ním název, režim, délka a datum,
/// dole statistické dlaždice (u dvou hráčů dvě srovnané řady, vítěz nahoře).
/// U tří a víc hráčů je místo dlaždic kompaktní tabulka. S omezeným pohybem je karta statická.
struct SocialMatchCardView: View {
    var match: SocialMatchCard

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// Řádky po zobrazení postupně naskočí.
    @State private var shown = false
    /// Záře v pozadí pomalu putuje ze strany na stranu (jen dokud je karta vidět).
    @State private var drift = false
    /// Světelný pruh, který jednou přejede přes kartu.
    @State private var sweep = false

    private static let radius: CGFloat = 18

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if isDuel {
                duelResult
                info
                // Bez statistik (jiný režim než X01, starší karta) sekci vynecháme.
                if !columns.isEmpty { duelStats }
            } else {
                info
                table
            }
        }
        .padding(16)
        .background { backdrop }
        .clipShape(RoundedRectangle(cornerRadius: Self.radius, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: Self.radius, style: .continuous)
                .strokeBorder(LinearGradient(colors: [Theme.brand.opacity(0.4), .white.opacity(0.06)], startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1)
        }
        .onAppear(perform: animateIn)
        // Nekonečné přelévání záře mimo obrazovku zastavíme.
        .onDisappear { drift = false }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(match.accessibilitySummary)
    }

    private func animateIn() {
        guard !reduceMotion else { shown = true; return }
        // Řádky mají vlastní .animation(value: shown), stačí jen přepnout.
        shown = true
        if !sweep { withAnimation(.easeInOut(duration: 1.2).delay(0.3)) { sweep = true } }
        // Bez withAnimation: nekonečná animace v onAppear by rozhýbala i rozložení.
        // Přelévání má vlastní .animation přímo u kruhů.
        drift = true
    }

    private var isDuel: Bool { match.players.count == 2 }

    /// Vítěz nahoře, pak podle skóre.
    private var ordered: [SocialMatchCard.Player] {
        match.players.sorted { a, b in
            if a.winner != b.winner { return a.winner }
            return a.score > b.score
        }
    }

    // MARK: Pozadí

    private var backdrop: some View {
        ZStack {
            LinearGradient(colors: [Theme.brand.opacity(0.16), Theme.cardInk], startPoint: .topLeading, endPoint: .bottomTrailing)
            Circle()
                .fill(Theme.brand.opacity(0.2))
                .frame(width: 220, height: 160)
                .blur(radius: 60)
                .offset(x: drift ? 90 : -90, y: -60)
                .animation(glowAnimation, value: drift)
            Circle()
                .fill(Theme.gold.opacity(0.12))
                .frame(width: 160, height: 120)
                .blur(radius: 50)
                .offset(x: drift ? -70 : 80, y: 70)
                .animation(glowAnimation, value: drift)
            GeometryReader { geo in
                LinearGradient(colors: [.clear, .white.opacity(0.10), .clear], startPoint: .leading, endPoint: .trailing)
                    .frame(width: 90)
                    .rotationEffect(.degrees(18))
                    .offset(x: sweep ? geo.size.width + 60 : -150)
                    .frame(height: geo.size.height * 1.6)
                    .offset(y: -geo.size.height * 0.3)
            }
            .allowsHitTesting(false)
        }
    }

    /// Přelévání běží jen při zapnutém `drift`; vypnutí po zmizení karty je okamžité.
    private var glowAnimation: Animation? {
        reduceMotion || !drift ? nil : .easeInOut(duration: 5).repeatForever(autoreverses: true)
    }

    // MARK: Výsledek (dva hráči)

    /// Jména po stranách a skóre uprostřed, vítěz žlutě s trofejí.
    private var duelResult: some View {
        let home = match.players[0], away = match.players[1]
        return HStack(alignment: .center, spacing: 10) {
            side(home, alignment: .leading)
            VStack(spacing: 2) {
                HStack(spacing: 6) {
                    Text("\(home.score)").foregroundStyle(home.winner ? Theme.brand : .white)
                    Text(":").foregroundStyle(.white.opacity(0.35))
                    Text("\(away.score)").foregroundStyle(away.winner ? Theme.brand : .white)
                }
                .font(.system(size: 34, weight: .black).width(.expanded).monospacedDigit())
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .shadow(color: Theme.brand.opacity(0.3), radius: 10)
                Text(scoreTitle)
                    .font(.system(size: 10, weight: .heavy))
                    .kerning(0.6)
                    .textCase(.uppercase)
                    .foregroundStyle(.white.opacity(0.45))
            }
            .fixedSize()
            side(away, alignment: .trailing)
        }
    }

    private func side(_ player: SocialMatchCard.Player, alignment: HorizontalAlignment) -> some View {
        VStack(alignment: alignment, spacing: 4) {
            Image(systemName: "trophy.fill")
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(LinearGradient(colors: [Theme.brand, Theme.gold], startPoint: .top, endPoint: .bottom))
                .shadow(color: Theme.brand.opacity(0.5), radius: 6)
                .symbolEffect(.bounce, value: !reduceMotion && shown && player.winner)
                .opacity(player.winner ? 1 : 0)
            Text(player.name)
                .font(.system(size: 16, weight: player.winner ? .heavy : .semibold))
                .foregroundStyle(player.winner ? Theme.brand : .white.opacity(0.8))
                .lineLimit(2)
                .minimumScaleFactor(0.75)
                .multilineTextAlignment(alignment == .leading ? .leading : .trailing)
        }
        .frame(maxWidth: .infinity, alignment: alignment == .leading ? .leading : .trailing)
    }

    /// „Legy“ nebo „Sety“ podle zápasu.
    private var scoreTitle: String {
        match.scoreLabel.split(separator: " ").first.map(String.init) ?? "Skóre"
    }

    // MARK: Název a údaje

    /// Název (když není jen „A vs B“) a řádek s režimem, pravidlem, délkou a datem.
    private var info: some View {
        VStack(alignment: .leading, spacing: 3) {
            if let title = shownTitle {
                Text(title)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(.white)
                    .lineLimit(2)
            }
            HStack(spacing: 5) {
                Image(systemName: "target")
                    .foregroundStyle(Theme.brand)
                Text(meta)
                    .foregroundStyle(.white.opacity(0.55))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .font(.system(size: 12, weight: .semibold))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// Výchozí název karty jsou jména hráčů, ta už jsou ve výsledku.
    private var shownTitle: String? {
        let names = match.players.map(\.name).joined(separator: " vs ")
        let title = match.title.trimmingCharacters(in: .whitespaces)
        return title.isEmpty || title == names ? nil : title
    }

    private var meta: String {
        [
            match.mode,
            match.detail,
            match.duration.flatMap { $0 >= 60 ? Self.duration($0) : nil },
            match.playedAt.flatMap(Self.date),
            isDuel ? nil : match.scoreLabel,
        ]
        .compactMap { $0 }
        .joined(separator: " · ")
    }

    // MARK: Statistiky (dva hráči)

    /// Statistika karty: popisek a hodnota hráče. Texty jsou jen tady.
    private struct Stat {
        var title: String
        /// Krátký popisek do sloupce tabulky.
        var short: String
        var value: (SocialMatchCard.Player) -> String?
    }

    private static let stats: [Stat] = [
        Stat(title: "Průměr", short: "Ø") { $0.average.map(decimal) },
        Stat(title: "Nejv. zavření", short: "Zavř.") { $0.highestCheckout.map(String.init) },
        Stat(title: "180", short: "180") { $0.oneEighties.map(String.init) },
        Stat(title: "Zavírání", short: "Zavř. %") { $0.checkoutRate.map(percent) },
    ]

    /// Dvě srovnané řady dlaždic, vítěz nahoře.
    private var duelStats: some View {
        let cols = columns
        return VStack(alignment: .leading, spacing: 10) {
            ForEach(Array(ordered.enumerated()), id: \.offset) { position, player in
                VStack(alignment: .leading, spacing: 5) {
                    Text(player.name)
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(player.winner ? Theme.brand : .white.opacity(0.5))
                        .lineLimit(1)
                    HStack(spacing: 6) {
                        ForEach(cols.indices, id: \.self) { index in
                            tile(cols[index], player: player)
                        }
                    }
                }
                .opacity(shown ? 1 : 0)
                .offset(y: shown ? 0 : 8)
                .animation(reduceMotion ? nil : .spring(response: 0.5, dampingFraction: 0.85).delay(0.15 + Double(position) * 0.08), value: shown)
            }
        }
    }

    private func tile(_ stat: Stat, player: SocialMatchCard.Player) -> some View {
        VStack(spacing: 2) {
            Text(stat.value(player) ?? "–")
                .font(.system(size: 18, weight: .black).monospacedDigit())
                .foregroundStyle(player.winner ? .white : .white.opacity(0.7))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(stat.title)
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(.white.opacity(0.45))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 4)
        .frame(maxWidth: .infinity)
        .background(player.winner ? Theme.brand.opacity(0.10) : .black.opacity(0.25), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(player.winner ? Theme.brand.opacity(0.25) : .white.opacity(0.05), lineWidth: 1)
        }
    }

    /// Jen statistiky, které má aspoň jeden hráč (starší karty mají jen průměr,
    /// jiné režimy než X01 žádnou). Platí pro dvojici dlaždic i tabulku.
    private var columns: [Stat] {
        Self.stats.filter { stat in match.players.contains { stat.value($0) != nil } }
    }

    // MARK: Tabulka (tři a víc hráčů)

    private var table: some View {
        let cols = columns
        return VStack(spacing: 6) {
            HStack(spacing: 0) {
                Spacer(minLength: 0)
                ForEach(cols.indices, id: \.self) { index in
                    Text(cols[index].short)
                        .frame(width: Self.statWidth, alignment: .trailing)
                }
                Text(scoreTitle)
                    .frame(width: Self.scoreWidth, alignment: .trailing)
            }
            .font(.system(size: 10, weight: .bold))
            .textCase(.uppercase)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .foregroundStyle(.white.opacity(0.4))
            .padding(.horizontal, 10)
            ForEach(Array(ordered.enumerated()), id: \.offset) { position, player in
                row(player, columns: cols, position: position)
            }
        }
    }

    private func row(_ player: SocialMatchCard.Player, columns: [Stat], position: Int) -> some View {
        HStack(spacing: 0) {
            HStack(spacing: 8) {
                Image(systemName: player.winner ? "trophy.fill" : "circle.fill")
                    .font(.system(size: player.winner ? 12 : 5))
                    .foregroundStyle(player.winner ? Theme.brand : .white.opacity(0.25))
                    .symbolEffect(.bounce, value: !reduceMotion && shown && player.winner)
                    .frame(width: 16)
                Text(player.name)
                    .font(.system(size: 15, weight: player.winner ? .bold : .medium))
                    .foregroundStyle(player.winner ? Theme.brand : .white.opacity(0.75))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .layoutPriority(1)
            }
            Spacer(minLength: 6)
            ForEach(columns.indices, id: \.self) { index in
                Text(columns[index].value(player) ?? "–")
                    .font(.system(size: 14, weight: .semibold).monospacedDigit())
                    .foregroundStyle(.white.opacity(player.winner ? 0.95 : 0.6))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .frame(width: Self.statWidth, alignment: .trailing)
            }
            // Skóre je pevné: napočítávání přes numericText se při živé obnově feedu
            // zaseklo v půlce přechodu a číslo zmizelo.
            Text("\(player.score)")
                .font(.system(size: 22, weight: .black).monospacedDigit())
                .foregroundStyle(player.winner ? Theme.brand : .white)
                .frame(width: Self.scoreWidth, alignment: .trailing)
        }
        .padding(.horizontal, 10)
        .frame(height: 42)
        .background(player.winner ? Theme.brand.opacity(0.10) : .black.opacity(0.22), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .opacity(shown ? 1 : 0)
        .offset(y: shown ? 0 : 8)
        .animation(reduceMotion ? nil : .spring(response: 0.5, dampingFraction: 0.85).delay(0.1 + Double(position) * 0.08), value: shown)
    }

    private static let statWidth: CGFloat = 42
    private static let scoreWidth: CGFloat = 32

    // MARK: Formátování (česky, desetinná čárka)

    nonisolated private static let czech = Locale(identifier: "cs_CZ")

    nonisolated static func decimal(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(1)).locale(czech))
    }

    /// Úspěšnost zavírání („38 %“).
    nonisolated static func percent(_ rate: Double) -> String {
        "\(Int((rate * 100).rounded()))\u{00A0}%"
    }

    static func duration(_ seconds: Int) -> String {
        let minutes = seconds / 60
        return minutes >= 60 ? "\(minutes / 60) h \(minutes % 60) min" : "\(minutes) min"
    }

    /// Datum odehrání („3. prosince 2026“), nebo nil, když nejde přečíst.
    static func date(_ value: String) -> String? {
        guard let date = isoParser.date(from: value) ?? isoFractionParser.date(from: value) else { return nil }
        return datePrinter.string(from: date)
    }

    private static let isoParser = ISO8601DateFormatter()

    private static let isoFractionParser: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter
    }()

    private static let datePrinter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = czech
        formatter.dateFormat = "d. MMMM y"
        return formatter
    }()
}

// MARK: - Náhledy

#Preview("Karta zápasu") {
    ScrollView {
        VStack(spacing: 16) {
            // Dva hráči se statistikami.
            SocialMatchCardView(match: SocialMatchCard(
                id: nil, title: "Michal vs Petr", mode: "501", playedAt: "2026-12-10T19:42:00Z",
                scoreLabel: "Legy 3 : 1",
                players: [
                    .init(name: "Michal", score: 3, average: 78.42, winner: true,
                          checkoutHits: 3, checkoutDarts: 8, best: 140, highestCheckout: 96, oneEighties: 2),
                    .init(name: "Petr", score: 1, average: 64.1, winner: false,
                          checkoutHits: 1, checkoutDarts: 9, best: 100, highestCheckout: 40, oneEighties: 0),
                ],
                highestCheckout: 96, oneEighties: 2, detail: "Double out", duration: 1_460))
            // Tři hráči: kompaktní tabulka.
            SocialMatchCardView(match: SocialMatchCard(
                id: nil, title: "Páteční liga", mode: "301", playedAt: "2026-12-05T20:10:00Z",
                scoreLabel: "Sety 2 : 1 : 0",
                players: [
                    .init(name: "Jana", score: 1, average: 55.3, winner: false,
                          checkoutHits: 2, checkoutDarts: 11, highestCheckout: 60, oneEighties: 0),
                    .init(name: "Tomáš", score: 2, average: 61.07, winner: true,
                          checkoutHits: 4, checkoutDarts: 10, highestCheckout: 81, oneEighties: 1),
                    .init(name: "Ondřej", score: 0, average: 48.9, winner: false,
                          checkoutHits: 0, checkoutDarts: 6, highestCheckout: nil, oneEighties: 0),
                ],
                highestCheckout: 81, oneEighties: 1, detail: "Double out", duration: 2_700))
            // Starší karta bez statistik.
            SocialMatchCardView(match: SocialMatchCard(
                id: nil, title: "Michal vs Petr", mode: "Cricket", playedAt: nil,
                scoreLabel: "Legy 2 : 0",
                players: [
                    .init(name: "Michal", score: 2, average: nil, winner: true),
                    .init(name: "Petr", score: 0, average: nil, winner: false),
                ],
                highestCheckout: nil, oneEighties: 0))
        }
        .padding()
    }
    .background(.black)
}

extension SocialMatchCard {
    /// Popis pro VoiceOver; sdílí ho plná karta ve feedu i nálepka ve Story.
    var accessibilitySummary: String {
        let players = self.players.map { player in
            "\(player.name) \(player.score)" + (player.average.map { ", průměr " + SocialMatchCardView.decimal($0) } ?? "")
        }
        let winner = self.players.first(where: \.winner).map { ". Vyhrál \($0.name)" } ?? ""
        return "Zápas \(mode). " + players.joined(separator: "; ") + winner
    }
}
