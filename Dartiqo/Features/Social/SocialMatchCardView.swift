import SwiftUI

/// Karta sdíleného zápasu: skóre jako na tabuli, srovnání statistik se sloupci,
/// které se rozbalí do všech statistik, a průběh po legech, kde jde klepnout na leg.
/// Starší karty bez statistik ukážou jen skóre a pilulky se 180 a zavřením.
struct SocialMatchCardView: View {
    var match: SocialMatchCard

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var expanded = false
    @State private var selectedLeg: Int?
    /// U víc než dvou hráčů: čí statistiky jsou vidět.
    @State private var focusedPlayer = 0
    /// Sloupce srovnání vyrostou, až se karta ukáže.
    @State private var grown = false

    private var duel: Bool { match.players.count == 2 }
    private var hasStats: Bool { match.players.contains { $0.first9 != nil || $0.best != nil } }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            header
            if duel { duelScoreboard } else { tableScoreboard }
            if hasStats {
                Divider().overlay(.white.opacity(0.08))
                if duel { comparison } else { playerStats }
            } else if match.highestCheckout != nil || match.oneEighties > 0 {
                HStack(spacing: 8) {
                    if match.oneEighties > 0 { SocialStatPill(value: "\(match.oneEighties)×", label: "180") }
                    if let checkout = match.highestCheckout { SocialStatPill(value: "\(checkout)", label: "nejvyšší zavření") }
                }
            }
            if let legs = match.legs, legs.count > 1 {
                legTimeline(legs)
            }
        }
        .socialAttachmentFrame()
        .animation(reduceMotion ? nil : .spring(response: 0.42, dampingFraction: 0.86), value: expanded)
        .animation(reduceMotion ? nil : .spring(response: 0.35, dampingFraction: 0.85), value: selectedLeg)
        .animation(.snappy, value: focusedPlayer)
        .sensoryFeedback(.selection, trigger: selectedLeg)
        .sensoryFeedback(.selection, trigger: expanded)
        .onAppear {
            withAnimation(reduceMotion ? nil : .spring(response: 0.8, dampingFraction: 0.85).delay(0.1)) { grown = true }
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
            if let duration = match.duration, duration >= 60 {
                Label(Self.duration(duration), systemImage: "clock")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.55))
                    .labelStyle(.titleAndIcon)
            } else {
                Text(match.scoreLabel)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.55))
            }
        }
        .lineLimit(1)
    }

    // MARK: Skóre

    /// Dva hráči proti sobě: jména po stranách, velké skóre uprostřed.
    private var duelScoreboard: some View {
        let left = match.players[0], right = match.players[1]
        return HStack(alignment: .center, spacing: 8) {
            duelSide(left, alignment: .leading)
            HStack(spacing: 10) {
                Text("\(left.score)")
                    .foregroundStyle(left.winner ? Theme.brand : .white)
                Text(":")
                    .foregroundStyle(.white.opacity(0.3))
                Text("\(right.score)")
                    .foregroundStyle(right.winner ? Theme.brand : .white)
            }
            .font(.system(size: 40, weight: .black).monospacedDigit())
            .fixedSize()
            duelSide(right, alignment: .trailing)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(left.name) \(left.score), \(right.name) \(right.score)\(match.players.first(where: \.winner).map { ", vyhrál \($0.name)" } ?? "")")
    }

    private func duelSide(_ player: SocialMatchCard.Player, alignment: HorizontalAlignment) -> some View {
        VStack(alignment: alignment, spacing: 3) {
            HStack(spacing: 5) {
                if player.winner && alignment == .trailing { trophy }
                Text(player.name)
                    .font(.system(size: 16, weight: player.winner ? .bold : .medium))
                    .foregroundStyle(.white.opacity(player.winner ? 1 : 0.75))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                if player.winner && alignment == .leading { trophy }
            }
            if let average = player.average {
                Text("Ø " + Self.decimal(average))
                    .font(.system(size: 12, weight: .semibold).monospacedDigit())
                    .foregroundStyle(.white.opacity(0.5))
            }
        }
        .frame(maxWidth: .infinity, alignment: alignment == .leading ? .leading : .trailing)
    }

    private var trophy: some View {
        Image(systemName: "trophy.fill")
            .font(.system(size: 11))
            .foregroundStyle(Theme.brand)
    }

    /// Víc hráčů nebo sólo: řádky jako dřív.
    private var tableScoreboard: some View {
        VStack(spacing: 8) {
            ForEach(Array(match.players.enumerated()), id: \.offset) { _, player in
                HStack(spacing: 10) {
                    Image(systemName: player.winner ? "trophy.fill" : "circle.fill")
                        .font(.system(size: player.winner ? 13 : 6))
                        .foregroundStyle(player.winner ? Theme.brand : .white.opacity(0.25))
                        .frame(width: 18)
                    Text(player.name)
                        .font(.system(size: 16, weight: player.winner ? .bold : .medium))
                        .foregroundStyle(.white.opacity(player.winner ? 1 : 0.75))
                        .lineLimit(1)
                    Spacer()
                    if let average = player.average {
                        Text(Self.decimal(average))
                            .font(.system(size: 13, weight: .semibold).monospacedDigit())
                            .foregroundStyle(.white.opacity(0.5))
                    }
                    Text("\(player.score)")
                        .font(.system(size: 22, weight: .black).monospacedDigit())
                        .foregroundStyle(player.winner ? Theme.brand : .white)
                        .frame(minWidth: 28, alignment: .trailing)
                }
            }
        }
    }

    // MARK: Statistiky

    private struct Stat: Identifiable {
        var id: String { label }
        var label: String
        /// Hodnota pro srovnání sloupců.
        var values: [Double?]
        var texts: [String?]
        var lowerIsBetter = false
    }

    private var stats: [Stat] {
        let players = match.players
        func stat(_ label: String, lower: Bool = false, _ value: (SocialMatchCard.Player) -> Double?, _ text: (SocialMatchCard.Player) -> String?) -> Stat? {
            let values = players.map(value)
            // Řádek, kde nikdo nic nemá (třeba 180), by jen zabíral místo.
            guard values.contains(where: { ($0 ?? 0) > 0 }) else { return nil }
            return Stat(label: label, values: values, texts: players.map(text), lowerIsBetter: lower)
        }
        return [
            stat("Průměr", { $0.average }, { $0.average.map(Self.decimal) }),
            stat("Prvních 9", { $0.first9 }, { $0.first9.map(Self.decimal) }),
            stat("Zavření", { $0.checkoutRate }, { player in
                guard let rate = player.checkoutRate, let hits = player.checkoutHits, let darts = player.checkoutDarts else { return nil }
                return "\(Int((rate * 100).rounded())) % · \(hits)/\(darts)"
            }),
            stat("Nejvyšší nához", { $0.best.map(Double.init) }, { $0.best.map(String.init) }),
            stat("Nejvyšší zavření", { $0.highestCheckout.map(Double.init) }, { $0.highestCheckout.map(String.init) }),
            stat("Nejlepší leg", lower: true, { $0.bestLeg.map(Double.init) }, { $0.bestLeg.map { "\($0) š." } }),
            stat("180", { $0.oneEighties.map(Double.init) }, { $0.oneEighties.map(String.init) }),
            stat("140+", { $0.ton40.map(Double.init) }, { $0.ton40.map(String.init) }),
            stat("100+", { $0.ton.map(Double.init) }, { $0.ton.map(String.init) }),
        ].compactMap { $0 }
    }

    /// Srovnání dvou hráčů: hodnota vlevo a vpravo, sloupce rostou od středu.
    private var comparison: some View {
        let all = stats
        let shown = expanded ? all : Array(all.prefix(4))
        return VStack(spacing: 12) {
            ForEach(shown) { stat in
                compareRow(stat)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
            if all.count > 4 {
                Button {
                    expanded.toggle()
                } label: {
                    HStack(spacing: 6) {
                        Text(expanded ? "Méně statistik" : "Všechny statistiky (\(all.count))")
                        Image(systemName: "chevron.down")
                            .rotationEffect(.degrees(expanded ? 180 : 0))
                    }
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(Theme.brand)
                    .frame(maxWidth: .infinity)
                    .frame(height: 34)
                    .background(Theme.brand.opacity(0.10), in: Capsule())
                    .contentShape(Capsule())
                }
                .buttonStyle(SocialTileStyle())
            }
        }
    }

    private func compareRow(_ stat: Stat) -> some View {
        let left = stat.values[0] ?? 0, right = stat.values[1] ?? 0
        let top = max(left, right)
        let leftWins = stat.lowerIsBetter ? (left > 0 && (right == 0 || left < right)) : left > right
        let rightWins = stat.lowerIsBetter ? (right > 0 && (left == 0 || right < left)) : right > left
        // U „méně je lépe“ má lepší hodnota delší sloupec.
        func share(_ value: Double) -> Double {
            guard top > 0, value > 0 else { return 0 }
            if stat.lowerIsBetter {
                let low = min(left > 0 ? left : top, right > 0 ? right : top)
                return low / value
            }
            return value / top
        }
        return VStack(spacing: 5) {
            HStack {
                Text(stat.texts[0] ?? "–")
                    .font(.system(size: 15, weight: leftWins ? .heavy : .semibold).monospacedDigit())
                    .foregroundStyle(leftWins ? Theme.brand : .white.opacity(0.85))
                Spacer()
                Text(stat.label)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.5))
                Spacer()
                Text(stat.texts[1] ?? "–")
                    .font(.system(size: 15, weight: rightWins ? .heavy : .semibold).monospacedDigit())
                    .foregroundStyle(rightWins ? Theme.brand : .white.opacity(0.85))
            }
            HStack(spacing: 4) {
                bar(share(left), win: leftWins, alignment: .trailing)
                bar(share(right), win: rightWins, alignment: .leading)
            }
            .frame(height: 4)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(stat.label): \(match.players[0].name) \(stat.texts[0] ?? "nic"), \(match.players[1].name) \(stat.texts[1] ?? "nic")")
    }

    private func bar(_ share: Double, win: Bool, alignment: Alignment) -> some View {
        GeometryReader { geo in
            ZStack(alignment: alignment) {
                Capsule().fill(.white.opacity(0.07))
                Capsule()
                    .fill(win ? Theme.brand : .white.opacity(0.35))
                    .frame(width: grown ? geo.size.width * share : 0)
            }
        }
    }

    /// Víc hráčů nebo sólo: přepínač hráče a mřížka jeho statistik.
    private var playerStats: some View {
        let all = stats
        let index = min(focusedPlayer, match.players.count - 1)
        return VStack(alignment: .leading, spacing: 10) {
            if match.players.count > 1 {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(Array(match.players.enumerated()), id: \.offset) { offset, player in
                            Button(player.name) { focusedPlayer = offset }
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(offset == index ? .black : .white.opacity(0.8))
                                .padding(.horizontal, 12)
                                .frame(height: 30)
                                .background(offset == index ? Theme.brand : .white.opacity(0.07), in: Capsule())
                                .buttonStyle(SocialTileStyle())
                        }
                    }
                }
            }
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                ForEach(expanded ? all : Array(all.prefix(4))) { stat in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(stat.texts[index] ?? "–")
                            .font(.system(size: 20, weight: .black).monospacedDigit())
                            .foregroundStyle(.white)
                            .contentTransition(.numericText())
                        Text(stat.label)
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.5))
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(10)
                    .background(.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
            }
            if all.count > 4 {
                Button(expanded ? "Méně statistik" : "Všechny statistiky (\(all.count))") { expanded.toggle() }
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(Theme.brand)
                    .buttonStyle(.plain)
            }
        }
    }

    // MARK: Průběh po legech

    private func legTimeline(_ legs: [SocialMatchCard.Leg]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Průběh")
                    .font(.system(size: 12, weight: .heavy))
                    .kerning(0.6)
                    .textCase(.uppercase)
                    .foregroundStyle(.white.opacity(0.55))
                Spacer()
                Text(selectedLeg == nil ? "Klepni na leg" : "Leg \((selectedLeg ?? 0) + 1)")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.4))
                    .contentTransition(.numericText())
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(Array(legs.enumerated()), id: \.offset) { index, leg in
                        legChip(index: index, leg: leg)
                    }
                }
                .padding(.vertical, 1)
            }
            if let selectedLeg, legs.indices.contains(selectedLeg) {
                legDetail(legs[selectedLeg])
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
    }

    private func legChip(index: Int, leg: SocialMatchCard.Leg) -> some View {
        let selected = selectedLeg == index
        let first = leg.winner == 0
        return Button {
            selectedLeg = selected ? nil : index
        } label: {
            VStack(spacing: 3) {
                Text("\(index + 1)")
                    .font(.system(size: 10, weight: .bold).monospacedDigit())
                    .foregroundStyle(.white.opacity(0.45))
                Text(leg.winner.map { Self.initials(match.players[min($0, match.players.count - 1)].name) } ?? "–")
                    .font(.system(size: 13, weight: .heavy))
                    .foregroundStyle(first ? .black : .white)
                    .frame(width: 30, height: 30)
                    .background {
                        Circle().fill(leg.winner == nil ? Color.white.opacity(0.06) : (first ? Theme.brand : Color.white.opacity(0.18)))
                    }
                    .overlay {
                        Circle().strokeBorder(selected ? Color.white : .clear, lineWidth: 2)
                    }
                Text(leg.darts.map { "\($0)" } ?? " ")
                    .font(.system(size: 10, weight: .semibold).monospacedDigit())
                    .foregroundStyle(.white.opacity(0.45))
            }
            .scaleEffect(selected ? 1.08 : 1)
            .contentShape(Rectangle())
        }
        .buttonStyle(SocialTileStyle())
        .accessibilityLabel("Leg \(index + 1)\(leg.winner.map { ", vyhrál \(match.players[min($0, match.players.count - 1)].name)" } ?? "")\(leg.darts.map { " na \($0) šipek" } ?? "")")
    }

    /// Průměry všech hráčů ve vybraném legu.
    private func legDetail(_ leg: SocialMatchCard.Leg) -> some View {
        VStack(spacing: 6) {
            ForEach(Array(match.players.enumerated()), id: \.offset) { index, player in
                let average = leg.averages.indices.contains(index) ? leg.averages[index] : nil
                HStack(spacing: 8) {
                    Image(systemName: leg.winner == index ? "checkmark.circle.fill" : "circle.fill")
                        .font(.system(size: leg.winner == index ? 13 : 5))
                        .foregroundStyle(leg.winner == index ? Theme.brand : .white.opacity(0.25))
                        .frame(width: 16)
                    Text(player.name)
                        .font(.system(size: 13, weight: leg.winner == index ? .bold : .medium))
                        .foregroundStyle(.white.opacity(leg.winner == index ? 1 : 0.7))
                        .lineLimit(1)
                    Spacer()
                    if leg.winner == index, let darts = leg.darts {
                        Text("\(darts) šipek")
                            .font(.system(size: 12, weight: .semibold).monospacedDigit())
                            .foregroundStyle(.white.opacity(0.45))
                    }
                    Text(average.map { "Ø " + Self.decimal($0) } ?? "–")
                        .font(.system(size: 13, weight: .bold).monospacedDigit())
                        .foregroundStyle(.white)
                        .frame(minWidth: 58, alignment: .trailing)
                }
            }
        }
        .padding(10)
        .background(.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    // MARK: Formátování

    static func decimal(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(1)))
    }

    static func duration(_ seconds: Int) -> String {
        let minutes = seconds / 60
        return minutes >= 60 ? "\(minutes / 60) h \(minutes % 60) min" : "\(minutes) min"
    }

    static func initials(_ name: String) -> String {
        let parts = name.split(separator: " ").prefix(2)
        let letters = parts.compactMap(\.first).map(String.init).joined()
        return letters.isEmpty ? "?" : letters.uppercased()
    }
}
