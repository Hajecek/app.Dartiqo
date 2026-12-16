import SwiftUI

/// Sdílený zápas v chatu: kompaktní výsledková tabule do bubliny.
/// Nahoře režim, pod ním hráči pod sebou (vítěz první, žlutě s trofejí) s průměrem a skóre,
/// pak průběh legů tečkami a u dvou hráčů srovnání „hlava na hlavu“ s děleným proužkem.
/// Na rozdíl od karty ve feedu je statická (v seznamu zpráv nic nepřelévá).
struct SocialChatMatchCard: View {
    var match: SocialMatchCard

    static let width: CGFloat = 268
    private static let radius: CGFloat = 20

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header
            VStack(spacing: 6) {
                ForEach(Array(ordered.enumerated()), id: \.offset) { position, player in
                    playerRow(player, rank: position + 1)
                }
            }
            if let legs = legWinners, !legs.isEmpty {
                legStrip(legs)
            }
            if isDuel, !headToHead.isEmpty {
                VStack(spacing: 9) {
                    ForEach(headToHead.indices, id: \.self) { index in
                        compare(headToHead[index])
                    }
                }
                .padding(.top, 2)
            }
            if let footer {
                Text(footer)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.4))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
        }
        .padding(14)
        .frame(width: Self.width, alignment: .leading)
        .background {
            ZStack {
                Theme.cardInk
                LinearGradient(colors: [Theme.brand.opacity(0.18), .clear], startPoint: .topLeading, endPoint: .center)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: Self.radius, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: Self.radius, style: .continuous)
                .strokeBorder(LinearGradient(colors: [Theme.brand.opacity(0.45), .white.opacity(0.06)],
                                             startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(match.accessibilitySummary)
    }

    private var isDuel: Bool { match.players.count == 2 }

    /// Vítěz první, pak podle skóre. Nese i původní pořadí (legy odkazují na index hráče).
    private var orderedIndices: [Int] {
        match.players.indices.sorted { a, b in
            let pa = match.players[a], pb = match.players[b]
            if pa.winner != pb.winner { return pa.winner }
            return pa.score > pb.score
        }
    }

    private var ordered: [SocialMatchCard.Player] { orderedIndices.map { match.players[$0] } }

    // MARK: Hlavička

    private var header: some View {
        HStack(spacing: 6) {
            Image(systemName: "target")
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(Theme.brand)
            Text([match.mode, match.detail].compactMap { $0 }.joined(separator: " · "))
                .font(.system(size: 12, weight: .heavy))
                .foregroundStyle(.white.opacity(0.85))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Spacer(minLength: 4)
            // Jednotka skóre; u legů ji už nese řada teček pod hráči.
            Text(showsUnit ? scoreTitle : "")
                .font(.system(size: 10, weight: .heavy))
                .kerning(0.6)
                .textCase(.uppercase)
                .foregroundStyle(.white.opacity(0.4))
        }
    }

    private var showsUnit: Bool {
        legWinners?.isEmpty != false || scoreTitle.lowercased() != "legy"
    }

    /// „Legy“ nebo „Sety“ podle zápasu.
    private var scoreTitle: String {
        match.scoreLabel.split(separator: " ").first.map(String.init) ?? "Skóre"
    }

    // MARK: Hráči

    private func playerRow(_ player: SocialMatchCard.Player, rank: Int) -> some View {
        HStack(spacing: 10) {
            Group {
                if player.winner {
                    Image(systemName: "trophy.fill")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(LinearGradient(colors: [Theme.brand, Theme.gold], startPoint: .top, endPoint: .bottom))
                } else {
                    Text("\(rank)")
                        .font(.system(size: 12, weight: .heavy).monospacedDigit())
                        .foregroundStyle(.white.opacity(0.35))
                }
            }
            .frame(width: 18)
            VStack(alignment: .leading, spacing: 1) {
                Text(player.name)
                    .font(.system(size: 15, weight: player.winner ? .heavy : .semibold))
                    .foregroundStyle(player.winner ? Theme.brand : .white.opacity(0.85))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                if let average = player.average {
                    Text("Ø \(SocialMatchCardView.decimal(average))")
                        .font(.system(size: 11, weight: .semibold).monospacedDigit())
                        .foregroundStyle(.white.opacity(0.5))
                }
            }
            Spacer(minLength: 6)
            Text("\(player.score)")
                .font(.system(size: 20, weight: .black).width(.expanded).monospacedDigit())
                .foregroundStyle(player.winner ? .black : .white)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .frame(minWidth: 38, minHeight: 38)
                .padding(.horizontal, 2)
                .background(player.winner ? AnyShapeStyle(Theme.brand) : AnyShapeStyle(.white.opacity(0.08)),
                            in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .padding(.leading, 8)
        .padding(.trailing, 5)
        .padding(.vertical, 5)
        .background(player.winner ? Theme.brand.opacity(0.10) : .black.opacity(0.22),
                    in: RoundedRectangle(cornerRadius: 13, style: .continuous))
    }

    // MARK: Legy

    /// Pro každý leg: vyhrál ho vítěz zápasu? (`nil` = neznámý vítěz legu).
    private var legWinners: [Bool?]? {
        guard let legs = match.legs, (2...21).contains(legs.count), let top = orderedIndices.first else { return nil }
        return legs.map { leg in leg.winner.map { $0 == top } }
    }

    private func legStrip(_ legs: [Bool?]) -> some View {
        HStack(spacing: 5) {
            Text("Legy")
                .font(.system(size: 10, weight: .heavy))
                .kerning(0.5)
                .textCase(.uppercase)
                .foregroundStyle(.white.opacity(0.4))
                .padding(.trailing, 2)
            ForEach(legs.indices, id: \.self) { index in
                Capsule()
                    .fill(legs[index] == true ? AnyShapeStyle(Theme.brand) : AnyShapeStyle(.white.opacity(legs[index] == nil ? 0.12 : 0.3)))
                    .frame(maxWidth: 18, minHeight: 6, maxHeight: 6)
            }
            Spacer(minLength: 0)
        }
    }

    // MARK: Hlava na hlavu

    /// Řádek srovnání: popisek, hodnoty obou hráčů a jejich čísla pro proužek.
    private struct Compare {
        var title: String
        var left: String
        var right: String
        var leftValue: Double
        var rightValue: Double
    }

    /// Statistiky, které má aspoň jeden z dvojice (průměr je už u jména).
    private var headToHead: [Compare] {
        let a = ordered[0], b = ordered[1]
        var rows: [Compare] = []
        if a.highestCheckout != nil || b.highestCheckout != nil {
            rows.append(Compare(title: "Nejv. zavření",
                                left: a.highestCheckout.map(String.init) ?? "–", right: b.highestCheckout.map(String.init) ?? "–",
                                leftValue: Double(a.highestCheckout ?? 0), rightValue: Double(b.highestCheckout ?? 0)))
        }
        if a.oneEighties != nil || b.oneEighties != nil {
            rows.append(Compare(title: "180",
                                left: a.oneEighties.map(String.init) ?? "–", right: b.oneEighties.map(String.init) ?? "–",
                                leftValue: Double(a.oneEighties ?? 0), rightValue: Double(b.oneEighties ?? 0)))
        }
        if a.checkoutRate != nil || b.checkoutRate != nil {
            rows.append(Compare(title: "Zavírání",
                                left: a.checkoutRate.map(SocialMatchCardView.percent) ?? "–",
                                right: b.checkoutRate.map(SocialMatchCardView.percent) ?? "–",
                                leftValue: a.checkoutRate ?? 0, rightValue: b.checkoutRate ?? 0))
        }
        return rows
    }

    private func compare(_ row: Compare) -> some View {
        let total = row.leftValue + row.rightValue
        let share = total > 0 ? row.leftValue / total : 0.5
        let leftBetter = row.leftValue > row.rightValue
        let rightBetter = row.rightValue > row.leftValue
        return VStack(spacing: 4) {
            HStack {
                Text(row.left)
                    .foregroundStyle(leftBetter ? Theme.brand : .white.opacity(0.75))
                Spacer(minLength: 4)
                Text(row.title)
                    .font(.system(size: 10, weight: .bold))
                    .textCase(.uppercase)
                    .kerning(0.4)
                    .foregroundStyle(.white.opacity(0.45))
                    .lineLimit(1)
                Spacer(minLength: 4)
                Text(row.right)
                    .foregroundStyle(rightBetter ? .white : .white.opacity(0.75))
            }
            .font(.system(size: 14, weight: .heavy).monospacedDigit())
            GeometryReader { geo in
                let gap: CGFloat = 3
                let leftWidth = max(0, (geo.size.width - gap) * share)
                HStack(spacing: gap) {
                    Capsule()
                        .fill(leftBetter ? AnyShapeStyle(Theme.brand) : AnyShapeStyle(.white.opacity(0.25)))
                        .frame(width: leftWidth)
                    Capsule()
                        .fill(.white.opacity(rightBetter ? 0.6 : 0.25))
                }
            }
            .frame(height: 4)
        }
    }

    // MARK: Patička

    /// Délka a datum („16 min · 25. 11. 2026“).
    private var footer: String? {
        let parts = [
            match.duration.flatMap { $0 >= 60 ? SocialMatchCardView.duration($0) : nil },
            match.playedAt.flatMap(Self.shortDate),
        ].compactMap { $0 }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    private static func shortDate(_ value: String) -> String? {
        let iso = ISO8601DateFormatter()
        let fraction = ISO8601DateFormatter()
        fraction.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        guard let date = iso.date(from: value) ?? fraction.date(from: value) else { return nil }
        return date.formatted(.dateTime.day().month(.defaultDigits).year().locale(Locale(identifier: "cs_CZ")))
    }
}

#Preview("Zápas v chatu") {
    ScrollView {
        VStack(spacing: 16) {
            SocialChatMatchCard(match: SocialMatchCard(
                id: nil, title: "Michal vs Matěj", mode: "501", playedAt: "2026-11-25T19:42:00Z",
                scoreLabel: "Legy 3 : 1",
                players: [
                    .init(name: "Michal", score: 3, average: 40.1, winner: true,
                          checkoutHits: 3, checkoutDarts: 20, highestCheckout: 40, oneEighties: 0),
                    .init(name: "Matěj", score: 1, average: 36.1, winner: false,
                          checkoutHits: 1, checkoutDarts: 30, highestCheckout: 8, oneEighties: 0),
                ],
                highestCheckout: 40, oneEighties: 0, detail: "Double out", duration: 960,
                legs: [.init(winner: 0, darts: 30, averages: []), .init(winner: 0, darts: 27, averages: []),
                       .init(winner: 1, darts: 33, averages: []), .init(winner: 0, darts: 24, averages: [])]))
            SocialChatMatchCard(match: SocialMatchCard(
                id: nil, title: "Páteční liga", mode: "301", playedAt: "2026-12-05T20:10:00Z",
                scoreLabel: "Sety 2 : 1 : 0",
                players: [
                    .init(name: "Jana", score: 1, average: 55.3, winner: false),
                    .init(name: "Tomáš", score: 2, average: 61.07, winner: true),
                    .init(name: "Ondřej", score: 0, average: 48.9, winner: false),
                ],
                highestCheckout: 81, oneEighties: 1, detail: "Double out", duration: 2_700))
        }
        .padding()
    }
    .background(.black)
}
