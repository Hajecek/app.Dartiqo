import SwiftUI

/// Sdílený zápas jako malý animovaný banner ve stylu appky: tmavá karta se žlutou
/// září, která se pomalu přelévá, skóre se po zobrazení napočítá, pod ním tečky
/// legů a jeden řádek základních statistik.
struct SocialMatchCardView: View {
    var match: SocialMatchCard

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// Skóre se napočítá od nuly a tečky legů naskočí postupně.
    @State private var shown = false
    /// Záře v pozadí pomalu putuje ze strany na stranu.
    @State private var drift = false
    /// Světelný pruh, který jednou přejede přes banner.
    @State private var sweep = false

    private var duel: Bool { match.players.count == 2 }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header
            if duel { duelScore } else { tableScore }
            if let legs = match.legs, legs.count > 1, duel {
                legDots(legs)
            }
            if !basics.isEmpty {
                basicsRow
            }
        }
        .padding(14)
        .background { banner }
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(LinearGradient(colors: [Theme.brand.opacity(0.35), .white.opacity(0.06)], startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1)
        }
        .onAppear(perform: animateIn)
        .accessibilityElement(children: .combine)
    }

    private func animateIn() {
        guard !reduceMotion else { shown = true; return }
        withAnimation(.spring(response: 0.9, dampingFraction: 0.9).delay(0.15)) { shown = true }
        withAnimation(.easeInOut(duration: 1.1).delay(0.3)) { sweep = true }
        withAnimation(.easeInOut(duration: 5).repeatForever(autoreverses: true)) { drift = true }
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
            Circle()
                .fill(Color(red: 1, green: 0.62, blue: 0).opacity(0.12))
                .frame(width: 160, height: 120)
                .blur(radius: 50)
                .offset(x: drift ? -70 : 80, y: 60)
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

    // MARK: Skóre

    private var duelScore: some View {
        let left = match.players[0], right = match.players[1]
        return HStack(spacing: 8) {
            side(left, leading: true)
            HStack(spacing: 8) {
                Text("\(shown ? left.score : 0)")
                    .foregroundStyle(left.winner ? Theme.brand : .white)
                Text(":")
                    .foregroundStyle(.white.opacity(0.3))
                Text("\(shown ? right.score : 0)")
                    .foregroundStyle(right.winner ? Theme.brand : .white)
            }
            .font(.system(size: 34, weight: .black).monospacedDigit())
            .contentTransition(.numericText())
            .fixedSize()
            side(right, leading: false)
        }
    }

    private func side(_ player: SocialMatchCard.Player, leading: Bool) -> some View {
        VStack(alignment: leading ? .leading : .trailing, spacing: 2) {
            HStack(spacing: 4) {
                if player.winner && !leading { trophy }
                Text(player.name)
                    .font(.system(size: 15, weight: player.winner ? .bold : .medium))
                    .foregroundStyle(.white.opacity(player.winner ? 1 : 0.75))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                if player.winner && leading { trophy }
            }
            if player.winner {
                Text("Vítěz")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(Theme.brand)
            }
        }
        .frame(maxWidth: .infinity, alignment: leading ? .leading : .trailing)
    }

    private var trophy: some View {
        Image(systemName: "trophy.fill")
            .font(.system(size: 11))
            .foregroundStyle(Theme.brand)
            .symbolEffect(.bounce, value: shown)
    }

    /// Víc hráčů nebo sólo: krátké řádky.
    private var tableScore: some View {
        VStack(spacing: 6) {
            ForEach(Array(match.players.enumerated()), id: \.offset) { _, player in
                HStack(spacing: 10) {
                    Image(systemName: player.winner ? "trophy.fill" : "circle.fill")
                        .font(.system(size: player.winner ? 12 : 6))
                        .foregroundStyle(player.winner ? Theme.brand : .white.opacity(0.25))
                        .frame(width: 16)
                    Text(player.name)
                        .font(.system(size: 15, weight: player.winner ? .bold : .medium))
                        .foregroundStyle(.white.opacity(player.winner ? 1 : 0.75))
                        .lineLimit(1)
                    Spacer()
                    if let average = player.average {
                        Text("Ø " + Self.decimal(average))
                            .font(.system(size: 12, weight: .semibold).monospacedDigit())
                            .foregroundStyle(.white.opacity(0.5))
                    }
                    Text("\(shown ? player.score : 0)")
                        .font(.system(size: 20, weight: .black).monospacedDigit())
                        .foregroundStyle(player.winner ? Theme.brand : .white)
                        .contentTransition(.numericText())
                        .frame(minWidth: 24, alignment: .trailing)
                }
            }
        }
    }

    // MARK: Legy

    /// Malé tečky: kdo vyhrál který leg (žlutá = hráč vlevo). Naskakují postupně.
    private func legDots(_ legs: [SocialMatchCard.Leg]) -> some View {
        HStack(spacing: 4) {
            ForEach(Array(legs.prefix(30).enumerated()), id: \.offset) { index, leg in
                Capsule()
                    .fill(leg.winner == 0 ? Theme.brand : (leg.winner == nil ? Color.white.opacity(0.1) : Color.white.opacity(0.45)))
                    .frame(height: 5)
                    .frame(maxWidth: 22)
                    .scaleEffect(x: shown ? 1 : 0.01, anchor: .leading)
                    .animation(reduceMotion ? nil : .spring(response: 0.4, dampingFraction: 0.8).delay(0.25 + Double(index) * 0.05), value: shown)
            }
        }
        .accessibilityHidden(true)
    }

    // MARK: Základní statistiky

    private struct Basic: Identifiable {
        var id: String { label }
        var label: String
        var value: String
    }

    /// Průměr, nejvyšší nához a nejvyšší zavření; u dvou hráčů „vlevo · vpravo“.
    private var basics: [Basic] {
        func pair(_ label: String, _ value: (SocialMatchCard.Player) -> String?) -> Basic? {
            let values = match.players.prefix(2).map(value)
            guard values.contains(where: { $0 != nil }) else { return nil }
            return Basic(label: label, value: values.map { $0 ?? "–" }.joined(separator: " · "))
        }
        if duel {
            return [
                pair("Průměr", { $0.average.map(Self.decimal) }),
                pair("Nejvyšší nához", { $0.best.map(String.init) }),
                pair("Zavření", { $0.highestCheckout.map(String.init) }),
            ].compactMap { $0 }
        }
        return [
            match.highestCheckout.map { Basic(label: "Nejvyšší zavření", value: "\($0)") },
            match.oneEighties > 0 ? Basic(label: "180", value: "\(match.oneEighties)×") : nil,
        ].compactMap { $0 }
    }

    private var basicsRow: some View {
        HStack(spacing: 0) {
            ForEach(Array(basics.enumerated()), id: \.offset) { index, basic in
                if index > 0 {
                    Rectangle()
                        .fill(.white.opacity(0.1))
                        .frame(width: 1, height: 26)
                }
                VStack(spacing: 2) {
                    Text(basic.value)
                        .font(.system(size: 14, weight: .heavy).monospacedDigit())
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    Text(basic.label)
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.5))
                        .lineLimit(1)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .padding(.vertical, 8)
        .background(.black.opacity(0.25), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    // MARK: Formátování

    static func decimal(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(1)))
    }

    static func duration(_ seconds: Int) -> String {
        let minutes = seconds / 60
        return minutes >= 60 ? "\(minutes / 60) h \(minutes % 60) min" : "\(minutes) min"
    }
}
