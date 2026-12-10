import SwiftUI

/// Sdílený zápas jako malý animovaný banner ve stylu appky: tmavá karta se žlutou
/// září, která se pomalu přelévá, a pod hlavičkou tabulka skóre jako v přenosu:
/// řádek na hráče (vítěz nahoře), průměr, nejvyšší nához, nejvyšší zavření a skóre.
struct SocialMatchCardView: View {
    var match: SocialMatchCard

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// Řádky po zobrazení postupně naskočí.
    @State private var shown = false
    /// Záře v pozadí pomalu putuje ze strany na stranu.
    @State private var drift = false
    /// Světelný pruh, který jednou přejede přes banner.
    @State private var sweep = false


    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header
            scoreboard
        }
        .padding(14)
        .background { banner }
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(LinearGradient(colors: [Theme.brand.opacity(0.35), .white.opacity(0.06)], startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1)
        }
        .onAppear(perform: animateIn)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilitySummary)
    }

    private func animateIn() {
        guard !reduceMotion else { shown = true; return }
        // Řádky mají vlastní .animation(value: shown), stačí jen přepnout.
        shown = true
        withAnimation(.easeInOut(duration: 1.1).delay(0.3)) { sweep = true }
        // Bez withAnimation: nekonečná animace v onAppear by rozhýbala i rozložení řádků.
        // Přelévání záře má vlastní .animation přímo u kruhů.
        drift = true
    }

    // MARK: Pozadí

    private var banner: some View {
        ZStack {
            LinearGradient(colors: [Color(white: 0.15), Color(white: 0.06)], startPoint: .topLeading, endPoint: .bottomTrailing)
            // Teplá záře jako v hlavičce feedu, pomalu se přelévá.
            Circle()
                .fill(Theme.brand.opacity(0.22))
                .frame(width: 220, height: 160)
                .blur(radius: 60)
                .offset(x: drift ? 90 : -90, y: -50)
                .animation(reduceMotion ? nil : .easeInOut(duration: 5).repeatForever(autoreverses: true), value: drift)
            Circle()
                .fill(Color(red: 1, green: 0.62, blue: 0).opacity(0.12))
                .frame(width: 160, height: 120)
                .blur(radius: 50)
                .offset(x: drift ? -70 : 80, y: 60)
                .animation(reduceMotion ? nil : .easeInOut(duration: 5).repeatForever(autoreverses: true), value: drift)
            // Jednou přejede světelný pruh.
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

    // MARK: Hlavička

    private var header: some View {
        HStack(spacing: 6) {
            Label(match.mode, systemImage: "target")
                .font(.system(size: 12, weight: .heavy))
                .kerning(0.6)
                .textCase(.uppercase)
                .foregroundStyle(Theme.brand)
            if let detail = match.detail {
                Text("· " + detail)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.55))
            }
            Spacer(minLength: 6)
            Text(match.duration.flatMap { $0 >= 60 ? Self.duration($0) : nil } ?? match.scoreLabel)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.white.opacity(0.55))
        }
        .lineLimit(1)
    }

    // MARK: Tabulka skóre

    /// Sloupec tabulky: popisek nahoře, hodnota v řádku každého hráče.
    private struct Column {
        var title: String
        var value: (SocialMatchCard.Player) -> String?
    }

    /// Jen sloupce, které má aspoň jeden hráč (starší karty mají jen průměr).
    private var columns: [Column] {
        [
            Column(title: "Ø") { $0.average.map(Self.decimal) },
            Column(title: "Max") { $0.best.map(String.init) },
            Column(title: "Zavř.") { $0.highestCheckout.map(String.init) },
        ].filter { column in match.players.contains { column.value($0) != nil } }
    }

    /// „Legy“ nebo „Sety“ podle zápasu.
    private var scoreTitle: String {
        match.scoreLabel.split(separator: " ").first.map(String.init) ?? "Skóre"
    }

    /// Jako tabulka v přenosu: řádek na hráče, vítěz nahoře žlutě.
    private var scoreboard: some View {
        let cols = columns
        let order = match.players.indices.sorted { a, b in
            let pa = match.players[a], pb = match.players[b]
            if pa.winner != pb.winner { return pa.winner }
            return pa.score > pb.score
        }
        return VStack(spacing: 6) {
            HStack(spacing: 0) {
                Spacer(minLength: 0)
                ForEach(cols.indices, id: \.self) { index in
                    Text(cols[index].title)
                        .frame(width: Self.statWidth, alignment: .trailing)
                }
                Text(scoreTitle)
                    .frame(width: Self.scoreWidth, alignment: .trailing)
            }
            .font(.system(size: 10, weight: .bold))
            .textCase(.uppercase)
            .foregroundStyle(.white.opacity(0.4))
            ForEach(Array(order.enumerated()), id: \.element) { position, index in
                row(match.players[index], columns: cols, position: position)
            }
        }
    }

    private func row(_ player: SocialMatchCard.Player, columns: [Column], position: Int) -> some View {
        HStack(spacing: 0) {
            HStack(spacing: 8) {
                Image(systemName: player.winner ? "trophy.fill" : "circle.fill")
                    .font(.system(size: player.winner ? 12 : 5))
                    .foregroundStyle(player.winner ? Theme.brand : .white.opacity(0.25))
                    .symbolEffect(.bounce, value: shown && player.winner)
                    .frame(width: 16)
                Text(player.name)
                    .font(.system(size: 15, weight: player.winner ? .bold : .medium))
                    .foregroundStyle(.white.opacity(player.winner ? 1 : 0.75))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .layoutPriority(1)
            }
            Spacer(minLength: 6)
            ForEach(columns.indices, id: \.self) { index in
                Text(columns[index].value(player) ?? "–")
                    .font(.system(size: 14, weight: .semibold).monospacedDigit())
                    .foregroundStyle(.white.opacity(player.winner ? 0.95 : 0.6))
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

    private static let statWidth: CGFloat = 40
    private static let scoreWidth: CGFloat = 32

    private var accessibilitySummary: String {
        let players = match.players.map { player in
            "\(player.name) \(player.score)" + (player.average.map { ", průměr " + Self.decimal($0) } ?? "")
        }
        let winner = match.players.first(where: \.winner).map { ". Vyhrál \($0.name)" } ?? ""
        return "Zápas \(match.mode). " + players.joined(separator: "; ") + winner
    }

    // MARK: Formátování

    nonisolated static func decimal(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(1)))
    }

    static func duration(_ seconds: Int) -> String {
        let minutes = seconds / 60
        return minutes >= 60 ? "\(minutes / 60) h \(minutes % 60) min" : "\(minutes) min"
    }
}
