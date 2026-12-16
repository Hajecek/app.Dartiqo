import SwiftUI

// MARK: - Stavební prvky Group League (karta v chatu i League Hub)

/// Hlavička ligy: zlatý medailon s pohárem, sezóna, název a stav.
struct SocialLeagueBanner: View {
    let title: String
    let season: Int
    var status: SocialLeague.Status?
    var icon = "trophy.fill"
    var large = false

    var body: some View {
        HStack(spacing: 12) {
            SocialLeagueMedallion(icon: icon, size: large ? 56 : 46)
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text("\(season). SEZÓNA")
                        .font(.system(size: 10, weight: .heavy))
                        .tracking(1)
                        .foregroundStyle(Theme.brand.opacity(0.85))
                        .lineLimit(1)
                    Spacer(minLength: 4)
                    if let status { SocialLeagueStatusPill(status: status) }
                }
                Text(title)
                    .font(large ? .title3.weight(.heavy) : .headline.weight(.bold))
                    .foregroundStyle(.white)
                    .lineLimit(2)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

/// Zlatý čtverec s ikonou (pohár, vlajka, koruna).
struct SocialLeagueMedallion: View {
    var icon = "trophy.fill"
    var size: CGFloat = 44

    var body: some View {
        RoundedRectangle(cornerRadius: size * 0.32, style: .continuous)
            .fill(LinearGradient(colors: [Theme.brand, Theme.gold], startPoint: .topLeading, endPoint: .bottomTrailing))
            .overlay {
                Image(systemName: icon)
                    .font(.system(size: size * 0.44, weight: .bold))
                    .foregroundStyle(.black.opacity(0.85))
            }
            .overlay(RoundedRectangle(cornerRadius: size * 0.32, style: .continuous).strokeBorder(.white.opacity(0.35), lineWidth: 1))
            .frame(width: size, height: size)
            .shadow(color: Theme.gold.opacity(0.35), radius: 8, y: 2)
            .accessibilityHidden(true)
    }
}

/// Stav ligy: barevná tečka a text.
struct SocialLeagueStatusPill: View {
    let status: SocialLeague.Status

    private var color: Color {
        switch status {
        case .setup: Theme.gold
        case .running: Theme.positive
        case .completed: Theme.brand
        case .cancelled: .white.opacity(0.45)
        }
    }

    var body: some View {
        HStack(spacing: 5) {
            Circle().fill(color).frame(width: 6, height: 6)
            Text(status.title)
                .font(.caption2.weight(.bold))
                .foregroundStyle(.white.opacity(status == .cancelled ? 0.55 : 0.9))
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(color.opacity(status == .cancelled ? 0.12 : 0.16), in: Capsule())
        .overlay(Capsule().strokeBorder(color.opacity(0.35), lineWidth: 0.5))
        .fixedSize()
    }
}

/// Pravidla ligy jako štítky (hra, formát, body, délka kola).
struct SocialLeagueRuleChips: View {
    let league: SocialLeague

    var body: some View {
        FlowLayout(spacing: 6) {
            chip("target", league.rulesTitle)
            chip("arrow.triangle.2.circlepath", league.rounds == 2 ? "2× každý s každým" : "Každý s každým")

            chip("plus.circle", "\(league.pointsWin) b./výhra")
            chip("calendar", "\(league.roundDays) d./kolo")
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(league.rulesTitle), \(SocialLeagueFormat.pointsText(league))")
    }

    private func chip(_ icon: String, _ text: String) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icon).font(.system(size: 9, weight: .bold))
            Text(text).font(.system(size: 11, weight: .semibold))
        }
        .foregroundStyle(.white.opacity(0.75))
        .padding(.horizontal, 7)
        .padding(.vertical, 4)
        .background(.white.opacity(0.07), in: Capsule())
    }
}

/// Přihlášky: kdo je přihlášený, na koho se čeká, volná místa do minima a ukazatel připravenosti.
struct SocialLeagueSignupPanel: View {
    let league: SocialLeague
    /// Kolik míst ukázat (karta v chatu je úzká).
    var maxSlots = 5

    private var joined: Int { league.players.count }
    private var missing: Int { max(0, league.minPlayers - joined) }

    private enum Slot: Identifiable {
        case joined(SocialAuthor), waiting(SocialAuthor), empty(Int), more(Int)
        var id: String {
            switch self {
            case .joined(let a): "j-\(a.publicId)"
            case .waiting(let a): "w-\(a.publicId)"
            case .empty(let i): "e-\(i)"
            case .more(let n): "m-\(n)"
            }
        }
    }

    private var slots: [Slot] {
        var all: [Slot] = league.players.map { .joined($0) } + league.waiting.map { .waiting($0) }
        let free = max(0, league.minPlayers - all.count)
        all += (0..<free).map { .empty($0) }
        guard all.count > maxSlots else { return all }
        return Array(all.prefix(maxSlots - 1)) + [.more(all.count - maxSlots + 1)]
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text("Přihlášení hráči")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.white.opacity(0.6))
                Spacer()
                (Text("\(joined)").foregroundStyle(.white) + Text(" / \(max(league.minPlayers, joined + league.waiting.count))").foregroundStyle(.white.opacity(0.45)))
                    .font(.system(size: 15, weight: .heavy, design: .rounded).monospacedDigit())
            }
            HStack(alignment: .top, spacing: 8) {
                ForEach(slots) { slot in slotView(slot) }
            }
            meter
            readiness
            if league.declinedCount > 0 || !league.waiting.isEmpty {
                Text(footnote)
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.45))
            }
        }
        .padding(12)
        .background(.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    /// Dílky do minima hráčů na start.
    private var meter: some View {
        HStack(spacing: 4) {
            ForEach(0..<max(league.minPlayers, 1), id: \.self) { i in
                Capsule()
                    .fill(i < joined ? AnyShapeStyle(LinearGradient(colors: [Theme.positive, Theme.positive.opacity(0.7)], startPoint: .leading, endPoint: .trailing)) : AnyShapeStyle(.white.opacity(0.1)))
                    .frame(height: 5)
            }
        }
        .animation(.snappy, value: joined)
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private var readiness: some View {
        if missing > 0 {
            Label {
                Text("Na start \(missing == 1 ? "chybí ještě 1 hráč" : "chybí ještě \(SocialLeagueFormat.players(missing))")")
                    + Text(" · potřeba aspoň \(league.minPlayers)").foregroundStyle(.white.opacity(0.5))
            } icon: {
                Image(systemName: "person.badge.clock.fill").foregroundStyle(Theme.gold)
            }
            .font(.caption.weight(.semibold))
            .foregroundStyle(.white.opacity(0.85))
        } else {
            Label("Připraveno ke startu", systemImage: "checkmark.seal.fill")
                .font(.caption.weight(.bold))
                .foregroundStyle(Theme.positive)
        }
    }

    private var footnote: String {
        var parts: [String] = []
        if !league.waiting.isEmpty {
            parts.append(league.waiting.count == 1 ? "1 pozvánka čeká na odpověď" : "\(league.waiting.count) pozvánky čekají na odpověď")
        }
        if league.declinedCount > 0 { parts.append("\(league.declinedCount) nehraje") }
        return parts.joined(separator: " · ")
    }

    @ViewBuilder
    private func slotView(_ slot: Slot) -> some View {
        let size: CGFloat = 38
        VStack(spacing: 4) {
            switch slot {
            case .joined(let author):
                SocialAvatar(author: author, size: size)
                    .overlay(alignment: .bottomTrailing) { badge("checkmark", Theme.positive, fg: .black) }
                name(author.first.isEmpty ? author.displayName : author.first, dim: false)
            case .waiting(let author):
                SocialAvatar(author: author, size: size)
                    .opacity(0.45)
                    .overlay(alignment: .bottomTrailing) { badge("hourglass", Color(white: 0.3), fg: .white) }
                name(author.first.isEmpty ? author.displayName : author.first, dim: true)
            case .empty:
                Circle()
                    .strokeBorder(style: StrokeStyle(lineWidth: 1.5, dash: [4, 3]))
                    .foregroundStyle(.white.opacity(0.3))
                    .frame(width: size, height: size)
                    .overlay(Image(systemName: "person.fill").font(.system(size: 14)).foregroundStyle(.white.opacity(0.25)))
                name("Volno", dim: true)
            case .more(let count):
                Circle()
                    .fill(.white.opacity(0.08))
                    .frame(width: size, height: size)
                    .overlay(Text("+\(count)").font(.caption.weight(.heavy)).foregroundStyle(.white.opacity(0.8)))
                name(" ", dim: true)
            }
        }
        .frame(width: size + 6)
    }

    private func badge(_ icon: String, _ color: Color, fg: Color) -> some View {
        Image(systemName: icon)
            .font(.system(size: 8, weight: .heavy))
            .foregroundStyle(fg)
            .frame(width: 15, height: 15)
            .background(color, in: Circle())
            .overlay(Circle().strokeBorder(Color(white: 0.12), lineWidth: 2))
            .offset(x: 3, y: 2)
    }

    private func name(_ text: String, dim: Bool) -> some View {
        Text(text)
            .font(.system(size: 10, weight: .semibold))
            .foregroundStyle(.white.opacity(dim ? 0.4 : 0.75))
            .lineLimit(1)
    }
}

/// Průběh běžící ligy: odehrané zápasy, vedoucí hráč, termín konce.
struct SocialLeagueProgressPanel: View {
    let league: SocialLeague

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let progress = league.progress, progress.total > 0 {
                let fraction = min(1, Double(progress.played) / Double(progress.total))
                VStack(alignment: .leading, spacing: 6) {
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text("\(progress.played)")
                            .font(.system(size: 24, weight: .heavy, design: .rounded).monospacedDigit())
                            .foregroundStyle(.white)
                        Text("z \(progress.total) zápasů")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.white.opacity(0.5))
                        Spacer()
                        Text("\(Int((fraction * 100).rounded())) %")
                            .font(.caption.weight(.heavy).monospacedDigit())
                            .foregroundStyle(Theme.brand)
                    }
                    SocialLeagueBar(fraction: fraction)
                }
            }
            if let leader = league.leader, let player = leader.player {
                HStack(spacing: 10) {
                    SocialAvatar(author: player, size: 32)
                        .overlay(alignment: .top) {
                            Image(systemName: "crown.fill")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(Theme.gold)
                                .offset(y: -10)
                        }
                    VStack(alignment: .leading, spacing: 0) {
                        Text("Vede tabulku")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.white.opacity(0.5))
                        Text(player.displayName)
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 4)
                    Text("\(leader.points) b.")
                        .font(.system(size: 15, weight: .heavy, design: .rounded).monospacedDigit())
                        .foregroundStyle(.black)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(Theme.brand, in: Capsule())
                }
            } else {
                SocialLeaguePlayersRow(players: league.players)
            }
            if let ends = league.endsAt, !SocialLeagueFormat.due(ends).isEmpty {
                Label("Konec ligy \(SocialLeagueFormat.due(ends))", systemImage: "flag.checkered")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.5))
            }
        }
        .padding(12)
        .background(.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

/// Ukazatel průběhu ve značkových barvách.
struct SocialLeagueBar: View {
    let fraction: Double

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(.white.opacity(0.08))
                Capsule()
                    .fill(LinearGradient(colors: [Theme.brand, Theme.gold], startPoint: .leading, endPoint: .trailing))
                    .frame(width: max(fraction > 0 ? 8 : 0, proxy.size.width * fraction))
            }
        }
        .frame(height: 7)
        .accessibilityHidden(true)
    }
}

/// Vítěz ligy: velká profilovka se zlatým rámem a korunou.
struct SocialLeagueWinnerPanel: View {
    let winner: SocialAuthor
    var subtitle: String?

    var body: some View {
        HStack(spacing: 14) {
            SocialAvatar(author: winner, size: 52)
                .padding(3)
                .overlay(Circle().strokeBorder(LinearGradient(colors: [Theme.brand, Theme.gold], startPoint: .top, endPoint: .bottom), lineWidth: 3))
                .overlay(alignment: .top) {
                    Image(systemName: "crown.fill")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(Theme.gold)
                        .shadow(color: .black.opacity(0.5), radius: 2)
                        .offset(y: -13)
                }
            VStack(alignment: .leading, spacing: 2) {
                Text("VÍTĚZ LIGY")
                    .font(.system(size: 10, weight: .heavy))
                    .tracking(1.2)
                    .foregroundStyle(Theme.gold)
                Text(winner.displayName)
                    .font(.headline.weight(.heavy))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                if let subtitle {
                    Text(subtitle)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.55))
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 12)
        .padding(.top, 16)
        .padding(.bottom, 12)
        .background(
            LinearGradient(colors: [Theme.gold.opacity(0.28), Theme.gold.opacity(0.05)], startPoint: .topLeading, endPoint: .bottomTrailing),
            in: RoundedRectangle(cornerRadius: 16, style: .continuous)
        )
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Theme.gold.opacity(0.3), lineWidth: 0.5))
        .accessibilityElement(children: .combine)
    }
}

/// Stupně vítězů z tabulky (2 – 1 – 3).
struct SocialLeaguePodium: View {
    let rows: [SocialLeagueRow]

    var body: some View {
        let top = Array(rows.prefix(3))
        let order = [1, 0, 2].filter { $0 < top.count }
        HStack(alignment: .bottom, spacing: 6) {
            ForEach(order, id: \.self) { index in step(top[index]) }
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(top.map { "\($0.position). \($0.player?.displayName ?? "Hráč") \($0.points) bodů" }.joined(separator: ", "))
    }

    private func step(_ row: SocialLeagueRow) -> some View {
        let first = row.position == 1
        let height: CGFloat = row.position == 1 ? 46 : (row.position == 2 ? 32 : 22)
        return VStack(spacing: 5) {
            if let player = row.player {
                SocialAvatar(author: player, size: first ? 44 : 36)
                    .overlay(Circle().strokeBorder(SocialLeagueFormat.medal(row.position), lineWidth: 2))
                    .overlay(alignment: .top) {
                        if first {
                            Image(systemName: "crown.fill")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(Theme.gold)
                                .offset(y: -11)
                        }
                    }
            }
            Text(row.player.map { $0.first.isEmpty ? $0.displayName : $0.first } ?? "Hráč")
                .font(.caption2.weight(.bold))
                .foregroundStyle(.white)
                .lineLimit(1)
            Text("\(row.points) b.")
                .font(.caption2.weight(.heavy).monospacedDigit())
                .foregroundStyle(.white.opacity(0.6))
            UnevenRoundedRectangle(topLeadingRadius: 8, topTrailingRadius: 8, style: .continuous)
                .fill(LinearGradient(colors: [SocialLeagueFormat.medal(row.position).opacity(0.55), SocialLeagueFormat.medal(row.position).opacity(0.12)], startPoint: .top, endPoint: .bottom))
                .frame(height: height)
                .overlay(alignment: .top) {
                    Text("\(row.position)")
                        .font(.system(size: 15, weight: .heavy, design: .rounded))
                        .foregroundStyle(.white)
                        .padding(.top, 4)
                }
        }
        .frame(maxWidth: .infinity)
    }
}

/// Avatary přihlášených hráčů (nejvýš 6) a jejich počet.
struct SocialLeaguePlayersRow: View {
    let players: [SocialAuthor]

    var body: some View {
        HStack(spacing: 8) {
            HStack(spacing: -10) {
                ForEach(players.prefix(6), id: \.publicId) { player in
                    SocialAvatar(author: player, size: 28)
                        .overlay(Circle().strokeBorder(Color(white: 0.15), lineWidth: 2))
                }
            }
            Text(SocialLeagueFormat.players(players.count))
                .font(.caption.weight(.semibold))
                .foregroundStyle(.white.opacity(0.7))
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(SocialLeagueFormat.players(players.count))
    }
}

/// Ligová tabulka: medailové pořadí, forma, zápasy, legy a body. Můj řádek je zvýrazněný.
struct SocialLeagueTable: View {
    let rows: [SocialLeagueRow]
    var compact = false

    var body: some View {
        VStack(spacing: 4) {
            HStack(spacing: 6) {
                Text("#").frame(width: 22)
                Text("HRÁČ").frame(maxWidth: .infinity, alignment: .leading)
                Text("Z").frame(width: 20)
                if !compact { Text("V").frame(width: 20) }
                Text("LEGY").frame(width: 38)
                Text("B").frame(width: 30)
            }
            .font(.system(size: 9, weight: .heavy))
            .tracking(0.6)
            .foregroundStyle(.white.opacity(0.4))
            .padding(.horizontal, 6)
            ForEach(rows) { row in line(row) }
        }
    }

    private func line(_ row: SocialLeagueRow) -> some View {
        let mine = row.me == true
        return HStack(spacing: 6) {
            position(row.position, played: row.played > 0)
            HStack(spacing: 7) {
                if let player = row.player { SocialAvatar(author: player, size: compact ? 22 : 28) }
                VStack(alignment: .leading, spacing: 3) {
                    Text(row.player.map { $0.first.isEmpty ? $0.displayName : $0.first } ?? "Hráč")
                        .font((compact ? Font.caption : .subheadline).weight(.bold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    if !compact, !row.form.isEmpty {
                        HStack(spacing: 3) {
                            ForEach(Array(row.form.enumerated()), id: \.offset) { _, result in
                                Text(result == "W" ? "V" : "P")
                                    .font(.system(size: 8, weight: .heavy))
                                    .foregroundStyle(result == "W" ? .black : .white)
                                    .frame(width: 13, height: 13)
                                    .background(result == "W" ? Theme.positive : Theme.negative.opacity(0.85), in: RoundedRectangle(cornerRadius: 3, style: .continuous))
                            }
                        }
                        .accessibilityHidden(true)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Text("\(row.played)").frame(width: 20)
            if !compact { Text("\(row.won)").frame(width: 20) }
            Text("\(row.legsFor):\(row.legsAgainst)").frame(width: 38)
            Text("\(row.points)")
                .font(.system(size: compact ? 12 : 14, weight: .heavy, design: .rounded).monospacedDigit())
                .foregroundStyle(row.position == 1 && row.played > 0 ? .black : .white)
                .frame(width: 30, height: 22)
                .background(row.position == 1 && row.played > 0 ? AnyShapeStyle(Theme.brand) : AnyShapeStyle(.white.opacity(0.1)), in: RoundedRectangle(cornerRadius: 7, style: .continuous))
        }
        .font(.caption.weight(.semibold).monospacedDigit())
        .foregroundStyle(.white.opacity(0.7))
        .padding(.horizontal, 6)
        .padding(.vertical, compact ? 5 : 7)
        .background(mine ? Theme.brand.opacity(0.12) : .white.opacity(0.035), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(mine ? Theme.brand.opacity(0.35) : .clear, lineWidth: 0.5))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(row.position). \(row.player?.displayName ?? "Hráč"), \(row.points) bodů, \(row.played) zápasů, \(row.won) výher")
    }

    private func position(_ position: Int, played: Bool) -> some View {
        let medal = played && position <= 3
        return Text("\(position)")
            .font(.system(size: 11, weight: .heavy, design: .rounded))
            .foregroundStyle(medal ? .black : .white.opacity(0.55))
            .frame(width: 22, height: 22)
            .background(medal ? AnyShapeStyle(SocialLeagueFormat.medal(position)) : AnyShapeStyle(.clear), in: Circle())
    }
}

/// Nejlepší hráči ligy jako dlaždice: ikona, hodnota, hráč.
struct SocialLeagueLeaders: View {
    let leaders: [SocialLeagueLeader]

    var body: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
            ForEach(leaders) { leader in tile(leader) }
        }
    }

    private func tile(_ leader: SocialLeagueLeader) -> some View {
        let style = SocialLeagueFormat.leaderStyle(leader.key)
        return VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 5) {
                Image(systemName: style.icon)
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(style.color)
                Text(leader.title)
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(.white.opacity(0.55))
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
            Text(leader.value)
                .font(.system(size: 19, weight: .heavy, design: .rounded).monospacedDigit())
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            HStack(spacing: 5) {
                if let player = leader.player { SocialAvatar(author: player, size: 16) }
                Text(leader.player.map { $0.first.isEmpty ? $0.displayName : $0.first } ?? "–")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.7))
                    .lineLimit(1)
            }
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            LinearGradient(colors: [style.color.opacity(0.16), .white.opacity(0.03)], startPoint: .topLeading, endPoint: .bottomTrailing),
            in: RoundedRectangle(cornerRadius: 12, style: .continuous)
        )
        .accessibilityElement(children: .combine)
    }
}

/// Zamčené tlačítko: akce zatím nejde (např. start bez dost hráčů), s důvodem.
struct SocialLeagueLockedButton: View {
    let title: String
    let reason: String

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "lock.fill").font(.caption2.weight(.bold))
            Text(title).font(.subheadline.weight(.bold))
            Text("· \(reason)").font(.caption.weight(.semibold)).foregroundStyle(.white.opacity(0.4))
        }
        .foregroundStyle(.white.opacity(0.55))
        .frame(maxWidth: .infinity, minHeight: 38)
        .background(.white.opacity(0.05), in: Capsule())
        .overlay(Capsule().strokeBorder(style: StrokeStyle(lineWidth: 1, dash: [4, 3])).foregroundStyle(.white.opacity(0.18)))
        .accessibilityElement(children: .combine)
    }
}
