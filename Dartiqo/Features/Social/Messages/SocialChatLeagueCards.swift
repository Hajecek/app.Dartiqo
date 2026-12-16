import SwiftUI

// MARK: - Group League v chatu

/// Karta ligy ve skupině: stav, pravidla, hráči, vedoucí hráč a akce, které server povolil.
struct SocialChatLeagueCard: View {
    let league: SocialLeague
    var busy = false
    var onAction: (SocialChatCardAction) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 6) {
                Image(systemName: "trophy.fill")
                    .foregroundStyle(Theme.brand)
                Text("GROUP LEAGUE")
                    .font(.caption.weight(.heavy))
                    .tracking(1.2)
                    .foregroundStyle(.white.opacity(0.7))
                Spacer()
                SocialLeagueStatusPill(status: league.status)
            }
            VStack(alignment: .leading, spacing: 3) {
                Text(league.title)
                    .font(.headline)
                    .foregroundStyle(.white)
                Text("\(league.season). sezóna · \(league.rulesTitle)")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.6))
                Text(SocialLeagueFormat.pointsText(league))
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.5))
            }
            SocialLeaguePlayersRow(players: league.players, invited: league.status == .setup ? league.invitedCount : 0)
            if let progress = league.progress, progress.total > 0, league.status == .running {
                VStack(alignment: .leading, spacing: 4) {
                    ProgressView(value: Double(progress.played), total: Double(progress.total))
                        .tint(Theme.brand)
                    Text("Odehráno \(progress.played) z \(progress.total) zápasů")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.55))
                }
            }
            if let winner = league.winner, league.status == .completed {
                Label("Vítěz: \(winner.displayName)", systemImage: "crown.fill")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(Theme.brand)
            } else if let leader = league.leader, let player = leader.player {
                Label("Vede \(player.displayName) · \(leader.points) b.", systemImage: "chart.line.uptrend.xyaxis")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.8))
            }
            actions
        }
        .smartCard()
        .accessibilityLabel("Liga \(league.title), \(league.status.title)")
    }

    @ViewBuilder
    private var actions: some View {
        let primary = league.actions.filter { $0 != .cancel }
        VStack(spacing: 8) {
            if !primary.isEmpty {
                HStack(spacing: 8) {
                    ForEach(primary, id: \.self) { action in
                        SocialBattleButton(title: SocialLeagueFormat.title(action), icon: SocialLeagueFormat.icon(action),
                                           prominent: action != .decline, busy: busy) {
                            onAction(.league(league, action))
                        }
                    }
                }
            }
            SocialBattleButton(title: "League Hub", icon: "list.number") { onAction(.openHub) }
        }
    }
}

/// Výsledek ligového zápasu nebo konečné pořadí ligy.
struct SocialChatLeagueResultCard: View {
    let result: SocialLeagueResult
    var onAction: (SocialChatCardAction) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 6) {
                Image(systemName: result.final ? "crown.fill" : "flag.checkered")
                    .foregroundStyle(Theme.brand)
                Text(result.final ? "KONEC LIGY" : "LIGOVÝ ZÁPAS")
                    .font(.caption.weight(.heavy))
                    .tracking(1.2)
                    .foregroundStyle(.white.opacity(0.7))
                Spacer()
                Text("\(result.season). sezóna")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(.white.opacity(0.5))
                    .lineLimit(1)
            }
            Text(result.title)
                .font(.headline)
                .foregroundStyle(.white)
                .lineLimit(1)
            if let match = result.match, let home = match.home, let away = match.away {
                SocialBattleVersus(left: home, right: away,
                                   leftScore: match.homeLine.map { String($0.legs) }, rightScore: match.awayLine.map { String($0.legs) },
                                   highlight: match.winner == "home" ? "challenger" : (match.winner == "away" ? "opponent" : nil))
                if match.forfeit {
                    Text("Zápas skončil skrečí.")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.orange)
                }
                if let line = match.winner == "home" ? match.homeLine : match.awayLine, let average = line.average {
                    Text("Průměr vítěze \(SocialBattleFormat.decimal(average))" + (line.bestCheckout.map { " · checkout \($0)" } ?? ""))
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.6))
                }
            }
            if result.final, let winner = result.winner {
                HStack(spacing: 10) {
                    SocialAvatar(author: winner, size: 44)
                        .overlay(alignment: .topTrailing) {
                            Image(systemName: "crown.fill")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(Theme.brand)
                                .offset(x: 4, y: -6)
                        }
                    VStack(alignment: .leading, spacing: 1) {
                        Text("Vítěz ligy")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.white.opacity(0.6))
                        Text(winner.displayName)
                            .font(.headline)
                            .foregroundStyle(.white)
                    }
                }
            }
            if !result.table.isEmpty {
                SocialLeagueTable(rows: result.table, compact: true)
            }
            if result.final, !result.leaders.isEmpty {
                SocialLeagueLeaders(leaders: result.leaders)
            }
            SocialBattleButton(title: "League Hub", icon: "list.number") { onAction(.openHub) }
        }
        .smartCard()
        .accessibilityLabel(result.final ? "Konec ligy \(result.title)" : "Ligový zápas \(result.title)")
    }
}

/// Stav ligy jako štítek.
struct SocialLeagueStatusPill: View {
    let status: SocialLeague.Status

    var body: some View {
        Text(status.title)
            .font(.caption2.weight(.bold))
            .foregroundStyle(status == .running ? .black : .white)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(status == .running ? AnyShapeStyle(Theme.positive) : AnyShapeStyle(.white.opacity(0.15)), in: Capsule())
    }
}

/// Avatary přihlášených hráčů (nejvýš 6) a počet čekajících pozvánek.
struct SocialLeaguePlayersRow: View {
    let players: [SocialAuthor]
    var invited = 0

    var body: some View {
        HStack(spacing: 8) {
            HStack(spacing: -10) {
                ForEach(players.prefix(6), id: \.publicId) { player in
                    SocialAvatar(author: player, size: 30)
                        .overlay(Circle().strokeBorder(Color(white: 0.15), lineWidth: 2))
                }
            }
            Text(SocialLeagueFormat.players(players.count) + (invited > 0 ? " · \(invited) čeká" : ""))
                .font(.caption.weight(.semibold))
                .foregroundStyle(.white.opacity(0.7))
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(SocialLeagueFormat.players(players.count))
    }
}

/// Ligová tabulka: pořadí, zápasy, legy, body (a forma v plném zobrazení).
struct SocialLeagueTable: View {
    let rows: [SocialLeagueRow]
    var compact = false

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 6) {
                Text("#").frame(width: 18, alignment: .leading)
                Text("Hráč").frame(maxWidth: .infinity, alignment: .leading)
                Text("Z").frame(width: 22)
                if !compact { Text("V").frame(width: 22) }
                Text("Legy").frame(width: 40)
                Text("B").frame(width: 24, alignment: .trailing)
            }
            .font(.caption2.weight(.bold))
            .foregroundStyle(.white.opacity(0.45))
            .padding(.bottom, 4)
            ForEach(rows) { row in
                HStack(spacing: 6) {
                    Text("\(row.position)")
                        .font(.caption.weight(.heavy).monospacedDigit())
                        .foregroundStyle(row.position == 1 ? Theme.brand : .white.opacity(0.6))
                        .frame(width: 18, alignment: .leading)
                    HStack(spacing: 6) {
                        if let player = row.player { SocialAvatar(author: player, size: 20) }
                        Text(row.player.map { $0.first.isEmpty ? $0.displayName : $0.first } ?? "Hráč")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                        if !compact, !row.form.isEmpty {
                            HStack(spacing: 2) {
                                ForEach(Array(row.form.enumerated()), id: \.offset) { _, result in
                                    Circle()
                                        .fill(result == "W" ? Theme.positive : Color.red.opacity(0.8))
                                        .frame(width: 5, height: 5)
                                }
                            }
                            .accessibilityHidden(true)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    Text("\(row.played)").frame(width: 22)
                    if !compact { Text("\(row.won)").frame(width: 22) }
                    Text("\(row.legsFor):\(row.legsAgainst)").frame(width: 40)
                    Text("\(row.points)")
                        .font(.caption.weight(.heavy).monospacedDigit())
                        .foregroundStyle(.white)
                        .frame(width: 24, alignment: .trailing)
                }
                .font(.caption.monospacedDigit())
                .foregroundStyle(.white.opacity(0.75))
                .padding(.vertical, 5)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(row.position). \(row.player?.displayName ?? "Hráč"), \(row.points) bodů, \(row.played) zápasů")
                if row.id != rows.last?.id {
                    Divider().overlay(.white.opacity(0.06))
                }
            }
        }
    }
}

/// Nejlepší hráči ligy ve statistikách.
struct SocialLeagueLeaders: View {
    let leaders: [SocialLeagueLeader]

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(leaders) { leader in
                HStack(spacing: 8) {
                    if let player = leader.player { SocialAvatar(author: player, size: 22) }
                    Text(leader.title)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.6))
                    Spacer(minLength: 4)
                    Text(leader.value)
                        .font(.caption.weight(.heavy).monospacedDigit())
                        .foregroundStyle(Theme.brand)
                }
                .accessibilityElement(children: .combine)
            }
        }
    }
}

enum SocialLeagueFormat {
    static func title(_ action: SocialLeague.Action) -> String {
        switch action {
        case .join: "Přihlásit se"
        case .decline: "Nehraju"
        case .start: "Spustit ligu"
        case .cancel: "Zrušit ligu"
        case .newSeason: "Nová sezóna"
        }
    }

    static func icon(_ action: SocialLeague.Action) -> String {
        switch action {
        case .join: "checkmark"
        case .decline: "xmark"
        case .start: "play.fill"
        case .cancel: "xmark.circle"
        case .newSeason: "arrow.clockwise"
        }
    }

    static func members(_ count: Int) -> String {
        count == 1 ? "1 člen" : (2...4).contains(count) ? "\(count) členové" : "\(count) členů"
    }

    static func players(_ count: Int) -> String {
        count == 1 ? "1 hráč" : (2...4).contains(count) ? "\(count) hráči" : "\(count) hráčů"
    }

    static func pointsText(_ league: SocialLeague) -> String {
        let format = league.rounds == 2 ? "Každý s každým dvakrát" : "Každý s každým"
        return "\(format) · výhra \(league.pointsWin) b. · kolo \(league.roundDays) d."
    }

    /// „do pá 20. 12.“
    static func due(_ iso: String) -> String {
        guard let date = SocialBattleFormat.date(iso) else { return "" }
        return "do " + date.formatted(.dateTime.weekday(.abbreviated).day().month(.defaultDigits))
    }
}

// MARK: - Watch Together

/// Sdílený zápas: živé skóre od poskytovatele, tipy na vítěze a výsledek tipování.
/// Živý zápas se obnovuje, dokud je karta vidět (podle `refreshSeconds` ze serveru).
struct SocialChatWatchCard: View {
    let watch: SocialWatch
    var busy = false
    var onAction: (SocialChatCardAction) -> Void
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 6) {
                Image(systemName: "tv.fill")
                    .foregroundStyle(Theme.brand)
                Text("SLEDUJEME SPOLU")
                    .font(.caption.weight(.heavy))
                    .tracking(1.2)
                    .foregroundStyle(.white.opacity(0.7))
                Spacer()
                statusPill
            }
            if let match = watch.match {
                VStack(alignment: .leading, spacing: 2) {
                    Text(match.tournament)
                        .font(.caption.weight(.bold))
                        .foregroundStyle(Theme.brand)
                    Text(match.title)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.6))
                }
                scoreboard(match)
                if !match.stats.isEmpty {
                    VStack(spacing: 4) {
                        ForEach(match.stats) { stat in
                            HStack {
                                Text(Self.number(stat.home)).frame(width: 60, alignment: .leading)
                                Text(stat.label).frame(maxWidth: .infinity)
                                    .foregroundStyle(.white.opacity(0.45))
                                Text(Self.number(stat.away)).frame(width: 60, alignment: .trailing)
                            }
                            .font(.caption.weight(.semibold).monospacedDigit())
                            .foregroundStyle(.white.opacity(0.8))
                        }
                    }
                }
                if match.status == "scheduled", let at = SocialBattleFormat.date(match.startsAt) {
                    Label("Začátek " + SocialBattleFormat.when(at).lowercasedFirst, systemImage: "calendar")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.6))
                }
                if let url = match.detailUrl.flatMap(URL.init(string:)) {
                    Link(destination: url) {
                        Label("Detail zápasu", systemImage: "arrow.up.right.square")
                            .font(.footnote.weight(.semibold))
                    }
                    .tint(Theme.brand)
                }
            } else {
                Text("\(watch.homeName) vs \(watch.awayName)")
                    .font(.headline)
                    .foregroundStyle(.white)
                Text("Živá data teď nejsou k dispozici.")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.55))
            }
            voting
        }
        .smartCard()
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Sledujeme spolu: \(watch.homeName) proti \(watch.awayName)")
        // Živé skóre: obnova jen u běžícího zápasu a v popředí.
        .task(id: "\(watch.refreshSeconds ?? 0)-\(scenePhase == .active)") {
            guard let seconds = watch.refreshSeconds, scenePhase == .active else { return }
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(seconds))
                guard !Task.isCancelled else { break }
                onAction(.refreshWatch(watch.watchId))
            }
        }
    }

    private var statusPill: some View {
        let live = watch.status == "live"
        return HStack(spacing: 4) {
            if live {
                Circle().fill(.red).frame(width: 6, height: 6)
            }
            Text(Self.statusText(watch.status))
        }
        .font(.caption2.weight(.bold))
        .foregroundStyle(.white)
        .padding(.horizontal, 8)
        .padding(.vertical, 3)
        .background(live ? AnyShapeStyle(Color.red.opacity(0.35)) : AnyShapeStyle(.white.opacity(0.15)), in: Capsule())
    }

    private func scoreboard(_ match: SocialWatchMatch) -> some View {
        let sets = (match.format?.setsToWin ?? 1) > 1
        return HStack(alignment: .center, spacing: 8) {
            side(match.home, winner: watch.winner == "home", alignment: .leading)
            Spacer(minLength: 2)
            VStack(spacing: 2) {
                // Skóre má přednost před jmény (jména se zkrátí, číslo ne).
                HStack(spacing: 6) {
                    Text(sets ? "\(match.home.sets)" : "\(match.home.legs)")
                    Text(":").foregroundStyle(.white.opacity(0.4))
                    Text(sets ? "\(match.away.sets)" : "\(match.away.legs)")
                }
                .font(.system(size: 26, weight: .heavy, design: .rounded).monospacedDigit())
                .foregroundStyle(.white)
                .fixedSize()
                Text(sets ? "sety" : "legy")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.45))
            }
            .layoutPriority(1)
            Spacer(minLength: 2)
            side(match.away, winner: watch.winner == "away", alignment: .trailing)
        }
    }

    private func side(_ side: SocialWatchSide, winner: Bool, alignment: HorizontalAlignment) -> some View {
        VStack(alignment: alignment, spacing: 3) {
            SocialAvatar(author: side.author, size: 40)
                .overlay(alignment: .topTrailing) {
                    if winner {
                        Image(systemName: "crown.fill").font(.caption2).foregroundStyle(Theme.brand).offset(x: 3, y: -5)
                    }
                }
            Text(side.name)
                .font(.caption.weight(.bold))
                .foregroundStyle(.white)
                .lineLimit(1)
            if let score = side.score, watch.status == "live" {
                Text("zbývá \(score)")
                    .font(.caption2.weight(.semibold).monospacedDigit())
                    .foregroundStyle(Theme.brand)
            }
        }
        .frame(maxWidth: 96, alignment: alignment == .leading ? .leading : .trailing)
    }

    @ViewBuilder
    private var voting: some View {
        let total = max(watch.votes.total, 1)
        VStack(alignment: .leading, spacing: 8) {
            Text(watch.canVote ? "Kdo vyhraje?" : "Tipy")
                .font(.caption.weight(.bold))
                .foregroundStyle(.white.opacity(0.6))
            HStack(spacing: 8) {
                voteButton("home", name: watch.homeName, count: watch.votes.home, total: total)
                voteButton("away", name: watch.awayName, count: watch.votes.away, total: total)
            }
            if let correct = watch.myVoteCorrect {
                Label(correct ? "Tipnul jsi správně!" : "Tentokrát to nevyšlo.",
                      systemImage: correct ? "checkmark.seal.fill" : "xmark.seal")
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(correct ? Theme.positive : .white.opacity(0.6))
            }
            if !watch.voters.isEmpty {
                HStack(spacing: -8) {
                    ForEach(watch.voters.prefix(8)) { voter in
                        SocialAvatar(author: voter.player, size: 22)
                            .overlay(Circle().strokeBorder(voter.pick == "home" ? Theme.brand : .white.opacity(0.6), lineWidth: 1.5))
                    }
                }
                .accessibilityHidden(true)
            }
        }
    }

    private func voteButton(_ pick: String, name: String, count: Int, total: Int) -> some View {
        let mine = watch.myVote == pick
        let share = Double(count) / Double(total)
        return Button {
            onAction(.vote(watch, pick))
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                Text(name)
                    .font(.caption.weight(.bold))
                    .lineLimit(1)
                Text(watch.votes.total == 0 ? "–" : "\(Int((share * 100).rounded())) % · \(count)")
                    .font(.caption2.weight(.semibold).monospacedDigit())
                    .opacity(0.75)
            }
            .foregroundStyle(mine ? .black : .white)
            .frame(maxWidth: .infinity, minHeight: 40, alignment: .leading)
            .padding(.horizontal, 10)
            .background(alignment: .leading) {
                GeometryReader { proxy in
                    ZStack(alignment: .leading) {
                        Capsule().fill(mine ? AnyShapeStyle(Theme.brand) : AnyShapeStyle(.white.opacity(0.1)))
                        if !mine, watch.votes.total > 0 {
                            Capsule().fill(.white.opacity(0.12)).frame(width: proxy.size.width * share)
                        }
                    }
                }
            }
            .contentShape(Capsule())
        }
        .buttonStyle(SocialTileStyle())
        .disabled(!watch.canVote || busy)
        .accessibilityLabel("\(name), \(count) tipů")
        .accessibilityAddTraits(mine ? .isSelected : [])
    }

    static func statusText(_ status: String) -> String {
        switch status {
        case "live": "ŽIVĚ"
        case "scheduled": "Brzy"
        case "finished": "Dohráno"
        default: "Bez dat"
        }
    }

    static func number(_ value: Double?) -> String {
        guard let value else { return "–" }
        return value.rounded() == value ? String(Int(value)) : value.formatted(.number.precision(.fractionLength(1)))
    }
}

// MARK: - Skupina

/// Avatar skupiny: zaoblený čtverec (hráč má kruh), takže skupina je na první pohled jiná než chat 1:1.
/// Fotka skupiny, když ji správce nastavil; jinak barevná dlaždice s iniciálami názvu.
/// `badge` přidá do rohu odznak se dvěma postavami (seznam konverzací).
struct SocialGroupAvatar: View {
    var title: String = ""
    var photo: String? = nil
    var size: CGFloat = 44
    var badge = false

    @State private var image: UIImage?

    private var shape: RoundedRectangle { RoundedRectangle(cornerRadius: size * 0.3, style: .continuous) }

    var body: some View {
        ZStack {
            if let image = image ?? cached {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                tile
            }
        }
        .frame(width: size, height: size)
        .clipShape(shape)
        .overlay(shape.strokeBorder(.white.opacity(0.14), lineWidth: 1))
        .overlay(alignment: .bottomTrailing) {
            if badge {
                Image(systemName: "person.2.fill")
                    .font(.system(size: size * 0.17, weight: .bold))
                    .foregroundStyle(.black)
                    .frame(width: size * 0.4, height: size * 0.4)
                    .background(Theme.brand, in: Circle())
                    .overlay(Circle().strokeBorder(.black, lineWidth: max(2, size * 0.045)))
                    .offset(x: size * 0.1, y: size * 0.1)
            }
        }
        .task(id: photo) {
            guard let photo else {
                image = nil
                return
            }
            if let data = await SocialMediaCache.shared.messageImage(path: photo) {
                image = UIImage(data: data)
            }
        }
        .accessibilityHidden(true)
    }

    /// Fotka už v mezipaměti: ukáže se hned, bez probliknutí dlaždice.
    private var cached: UIImage? {
        guard let photo, let data = SocialMediaCache.shared.cachedMessageImage(path: photo) else { return nil }
        return UIImage(data: data)
    }

    private var tile: some View {
        let colors = Self.palette[Self.seed(title) % Self.palette.count]
        return ZStack {
            LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing)
            if let initials = Self.initials(title) {
                Text(initials)
                    .font(.system(size: size * (initials.count > 1 ? 0.36 : 0.42), weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
                    .minimumScaleFactor(0.5)
            } else {
                Image(systemName: "person.3.fill")
                    .font(.system(size: size * 0.32))
                    .foregroundStyle(.white.opacity(0.85))
            }
        }
    }

    /// Dvě písmena: první dvou slov názvu („Úterní šipky“ → ÚŠ), u jednoho slova jedno.
    static func initials(_ title: String) -> String? {
        let words = title.split(whereSeparator: { $0.isWhitespace }).compactMap { word in word.first { $0.isLetter || $0.isNumber } }
        guard !words.isEmpty else { return nil }
        return String(words.prefix(2)).uppercased()
    }

    /// Stálá barva podle názvu (stejná skupina má vždy stejnou dlaždici).
    static func seed(_ title: String) -> Int {
        title.unicodeScalars.reduce(0) { ($0 &* 31 &+ Int($1.value)) & 0xFFFF }
    }

    private static let palette: [[Color]] = [
        [Color(red: 0.16, green: 0.45, blue: 0.95), Color(red: 0.10, green: 0.25, blue: 0.62)],
        [Color(red: 0.55, green: 0.30, blue: 0.95), Color(red: 0.32, green: 0.16, blue: 0.62)],
        [Color(red: 0.05, green: 0.66, blue: 0.62), Color(red: 0.02, green: 0.38, blue: 0.40)],
        [Color(red: 0.96, green: 0.45, blue: 0.20), Color(red: 0.70, green: 0.22, blue: 0.10)],
        [Color(red: 0.90, green: 0.25, blue: 0.48), Color(red: 0.58, green: 0.10, blue: 0.30)],
        [Color(red: 0.25, green: 0.70, blue: 0.35), Color(red: 0.10, green: 0.42, blue: 0.20)],
    ]
}
