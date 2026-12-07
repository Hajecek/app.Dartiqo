import SwiftUI

enum RankedRoute: Hashable {
    case search
    case room(String)
    case league(Int)
}

/// Ranked: samostatný online režim s ligami. Hráč hledá soupeře, sbírá body a postupuje.
/// Samotný zápas běží jako ranked online lobby se stejnými pravidly pro všechny.
struct RankedHomeView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: AppStore
    @ObservedObject private var account = DartiqoAccount.shared
    @StateObject private var session = OnlineSession()
    @State private var path: [RankedRoute] = []
    @State private var overview: RankedOverview?
    @State private var board: RankedLeaderboard?
    @State private var screenWidth: CGFloat = 390
    @State private var notice: String?
    @State private var playedMatch: String?
    @State private var result: RankedResult?
    /// Hráč zápas opustil: po výsledku se ranked zavře a vrátí Domů.
    @State private var exitAfterResult = false
    /// Soupeř opustil ranked zápas, výsledek se ukáže jako výhra odchodem.
    @State private var opponentQuit = false
    @State private var showRules = false

    private var api: DartiqoAPI? { account.api }
    private var standing: RankedStanding { overview?.standing ?? .empty }

    var body: some View {
        NavigationStack(path: $path) {
            Group {
                if account.user == nil {
                    signedOut
                } else {
                    content
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { screenWidth = $0 }
            .background(Color.black.ignoresSafeArea())
            .navigationTitle("")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(.hidden, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Zavřít", systemImage: "xmark") { dismiss() }
                }
                if account.user != nil {
                    ToolbarItem(placement: .topBarLeading) {
                        standingChip
                    }
                    .sharedBackgroundVisibility(.hidden)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Pravidla", systemImage: "info.circle") { showRules = true }
                }
                if account.user != nil {
                    ToolbarItem(placement: .bottomBar) {
                        searchButton
                    }
                }
            }
            .navigationDestination(for: RankedRoute.self) { route in
                destination(route)
            }
        }
        .preferredColorScheme(.dark)
        .task { await load() }
        .onChange(of: path.isEmpty) { _, empty in
            // Samostatná úloha: přechod na hledání ji nezruší, takže body se vždy načtou.
            if empty { Task { await load() } }
        }
        .sheet(isPresented: $showRules) {
            RankedRulesSheet(rules: overview?.rules)
        }
        .fullScreenCover(item: $result) { item in
            RankedResultView(change: item.change, forfeit: item.forfeit, opponentLeft: item.opponentLeft) {
                result = nil
                if exitAfterResult { dismiss() }
            }
        }
    }

    @ViewBuilder
    private func destination(_ route: RankedRoute) -> some View {
        switch route {
        case .search:
            RankedSearchView(
                session: session,
                initialStanding: standing,
                onFound: open,
                onCancel: leaveRoom,
                onHome: {
                    session.returnToHall()
                    dismiss()
                }
            )
        case .room(let id):
            OnlineRoomView(
                session: session,
                matchID: id,
                onLeave: leaveRoom,
                onCancel: leaveRanked,
                onEdit: {},
                onRankedWin: opponentLeft
            )
        case .league(let tier):
            RankedLeagueBoardView(league: RankedLeague(tier: tier), standing: standing, players: overview?.leagues.first { $0.tier == tier }?.players)
        }
    }

    // MARK: Data

    private func load() async {
        guard let api else { return }
        do {
            async let fetched = api.rankedOverview()
            let next = try await fetched
            let leaderboard = try? await api.rankedLeaderboard(tier: next.standing.tier)
            withAnimation(.smooth) {
                overview = next
                board = leaderboard
            }
            notice = nil
            showResultIfNew(next)
        } catch {
            notice = error.localizedDescription
        }
        // Po odchodu bez započítaného výsledku (zrušené lobby) rovnou Domů.
        if exitAfterResult, result == nil { dismiss() }
        if result == nil { opponentQuit = false }
    }

    /// Po návratu ze zápasu ukáže výsledek, když server už zápas započítal.
    private func showResultIfNew(_ next: RankedOverview) {
        guard let played = playedMatch, let entry = next.history.first, entry.matchId == played else { return }
        playedMatch = nil
        result = RankedResult(id: entry.id, change: entry.change, forfeit: exitAfterResult, opponentLeft: opponentQuit)
        opponentQuit = false
    }

    /// Vždy přes obrazovku hledání. Rozehraný ranked zápas si fronta najde sama a pošle hráče rovnou do něj.
    private func findMatch() {
        guard api != nil else { return }
        store.tapHaptic(.medium)
        notice = nil
        path = [.search]
    }

    private func open(_ id: String) {
        playedMatch = id
        path = [.room(id)]
    }

    private func leaveRoom() {
        session.returnToHall()
        path = []
    }

    /// Opuštěný ranked zápas: ukáže prohru se ztrátou bodů a pak zavře celý ranked a vrátí Domů.
    /// Zrušené lobby nemá co ukázat, jde rovnou Domů.
    private func leaveRanked() {
        if let id = session.match?.id { playedMatch = id }
        exitAfterResult = true
        session.returnToHall()
        if path.isEmpty {
            Task { await load() }
        } else {
            // Návrat na ranked obrazovku spustí načtení přehledu a s ním výsledek.
            path = []
        }
    }

    /// Soupeř vzdal: zpět na ranked obrazovku, která načte přehled a ukáže výhru s body.
    private func opponentLeft() {
        guard !opponentQuit else { return }
        if let id = session.match?.id { playedMatch = id }
        opponentQuit = true
        session.returnToHall()
        path = []
    }

    // MARK: Obrazovky

    private var signedOut: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                OnlineHeader(
                    eyebrow: "Ranked",
                    title: "Ranked",
                    subtitle: "Ranked se hraje online na účtu. Přihlas se a začni sbírat body v Bronzu."
                )
                ladder
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 20)
            .frame(maxWidth: 760, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
    }

    private var content: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 30) {
                OnlineHeader(
                    eyebrow: overview?.season.name ?? "Ranked",
                    title: "Ranked",
                    subtitle: "Vyhrávej, sbírej body a postupuj ligami až do Legendy."
                )
                if let notice, !notice.isEmpty {
                    OnlineNotice(text: notice)
                }
                hero
                statsRow
                if let history = overview?.history, !history.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        OnlineSectionHeader(title: "Poslední zápasy")
                        historyCard(history)
                    }
                }
                leaderboard
            }
            .padding(.horizontal, 20)
            .padding(.top, 20)
            .padding(.bottom, 20)
            .frame(maxWidth: 760, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .scrollIndicators(.hidden)
        .refreshable { await load() }
    }

    private var hero: some View {
        let league = standing.league
        return Button {
            path.append(.league(league.rawValue))
        } label: {
            VStack(spacing: 18) {
                RankedBadge(league: league, division: standing.division, size: 140)
                    .padding(.top, 6)
                VStack(spacing: 4) {
                    Text(standing.title)
                        .font(.system(size: 34, weight: .black).width(.expanded))
                        .kerning(-1)
                        .foregroundStyle(league.style.gradient)
                    Text(positionLine)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(.white.opacity(0.5))
                }
                VStack(alignment: .leading, spacing: 10) {
                    HStack(alignment: .firstTextBaseline) {
                        Text("\(standing.points)")
                            .font(.system(size: 28, weight: .black).width(.expanded))
                            .monospacedDigit()
                            .foregroundStyle(.white)
                            .contentTransition(.numericText(value: Double(standing.points)))
                        Text(standing.promoteAt.map { "/ \($0) bodů" } ?? "bodů")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.45))
                        Spacer()
                        if let next = standing.next {
                            HStack(spacing: 6) {
                                Text("Další: \(RankedRank.title(next.league, next.division))")
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(.white.opacity(0.45))
                                RankedBadge(league: next.league, size: 22)
                                    .frame(width: 30, height: 30)
                            }
                        }
                    }
                    RankedPointsBar(league: league, points: standing.points, promoteAt: standing.promoteAt, height: 14)
                    if standing.shield > 0 {
                        Label("Ochrana po postupu: ještě \(standing.shield) \(matchWord(standing.shield)) bez sestupu", systemImage: "shield.lefthalf.filled")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Theme.positive)
                    } else if !(league == .bronze && standing.division == RankedRank.divisions) && standing.points < 20 && standing.played > 0 {
                        Label("Pozor, další prohra může znamenat sestup.", systemImage: "exclamationmark.triangle.fill")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(.orange)
                    }
                }
            }
            .padding(20)
            .frame(maxWidth: .infinity)
            .modifier(LobbyPanel())
        }
        .buttonStyle(OnlinePressScale())
        .accessibilityHint("Otevře žebříček ligy")
    }

    private var positionLine: String {
        guard standing.played > 0 else { return "Odehraj první zápas a objevíš se v žebříčku" }
        var parts: [String] = []
        if let leaguePosition = standing.leaguePosition { parts.append("\(leaguePosition). v lize") }
        if let position = standing.position { parts.append("\(position). celkově") }
        return parts.joined(separator: " · ")
    }

    private var statsRow: some View {
        HStack(spacing: 12) {
            stat("\(standing.wins)", label: "Výhry", color: Theme.positive)
            stat("\(standing.losses)", label: "Prohry", color: .white)
            stat(streakText, label: "Série", color: standing.streak > 0 ? Theme.brand : .white)
            stat(standing.peakTitle, label: "Maximum", color: standing.peak.style.light)
        }
    }

    private var streakText: String {
        if standing.streak > 0 { return "\(standing.streak)V" }
        if standing.streak < 0 { return "\(-standing.streak)P" }
        return "—"
    }

    private func stat(_ value: String, label: String, color: Color) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.system(size: 18, weight: .heavy).width(.expanded))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .foregroundStyle(color)
            Text(label.uppercased())
                .font(.system(size: 10, weight: .semibold))
                .kerning(0.8)
                .foregroundStyle(.white.opacity(0.4))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .modifier(LobbyPanel())
        .accessibilityElement(children: .combine)
    }

    private var ladder: some View {
        VStack(spacing: 0) {
            ForEach(RankedLeague.allCases.reversed()) { league in
                let info = overview?.leagues.first { $0.tier == league.rawValue }
                let mine = account.user != nil && league == standing.league
                let reached = league <= standing.peak
                Button {
                    path.append(.league(league.rawValue))
                } label: {
                    HStack(spacing: 14) {
                        RankedBadge(league: league, division: mine ? standing.division : nil, size: 40, locked: !reached && !mine)
                            .frame(width: 56, height: 56)
                        VStack(alignment: .leading, spacing: 3) {
                            HStack(spacing: 8) {
                                Text(league.name)
                                    .font(.system(size: 17, weight: .bold))
                                    .foregroundStyle(reached ? .white : .white.opacity(0.55))
                                if mine { OnlinePill(text: "TY") }
                            }
                            Text(mine && !league.isTop ? "Teď \(standing.title) · \(standing.points) bodů" : league.isTop ? league.tagline : "\(league.tagline) · III, II, I")
                                .font(.system(size: 13))
                                .foregroundStyle(mine ? league.style.light : .white.opacity(0.45))
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                        }
                        Spacer(minLength: 8)
                        if let players = info?.players {
                            VStack(alignment: .trailing, spacing: 2) {
                                Text("\(players)")
                                    .font(.system(size: 16, weight: .heavy))
                                    .monospacedDigit()
                                    .foregroundStyle(.white.opacity(0.8))
                                Text("hráčů")
                                    .font(.system(size: 11))
                                    .foregroundStyle(.white.opacity(0.4))
                            }
                        }
                        Image(systemName: "chevron.right")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.3))
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(mine ? league.style.mid.opacity(0.12) : .clear)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                if league != .bronze { OnlineRowDivider(leading: 84) }
            }
        }
        .modifier(LobbyPanel())
    }

    private func historyCard(_ history: [RankedHistoryEntry]) -> some View {
        VStack(spacing: 0) {
            ForEach(Array(history.prefix(10).enumerated()), id: \.element.id) { index, entry in
                HStack(spacing: 12) {
                    Text(entry.won ? "V" : "P")
                        .font(.system(size: 14, weight: .black))
                        .foregroundStyle(entry.won ? Color.black : .white)
                        .frame(width: 30, height: 30)
                        .background(entry.won ? Theme.positive : Color.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(entry.opponent.map { "vs \($0)" } ?? "Ranked zápas")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                        Text(eventLine(entry))
                            .font(.system(size: 12))
                            .foregroundStyle(eventColor(entry))
                    }
                    Spacer(minLength: 8)
                    Text(entry.delta > 0 ? "+\(entry.delta)" : "\(entry.delta)")
                        .font(.system(size: 17, weight: .heavy).width(.expanded))
                        .monospacedDigit()
                        .foregroundStyle(entry.delta >= 0 ? Theme.positive : .red)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .accessibilityElement(children: .combine)
                if index < min(history.count, 10) - 1 { OnlineRowDivider(leading: 58) }
            }
        }
        .modifier(LobbyPanel())
    }

    private func eventLine(_ entry: RankedHistoryEntry) -> String {
        switch entry.event {
        case .promoted: return "Postup na \(entry.change.afterTitle)"
        case .relegated: return "Sestup na \(entry.change.afterTitle)"
        case .shielded: return "Ochrana zabránila sestupu"
        case nil: return "\(entry.change.afterTitle) · \(entry.pointsAfter) bodů"
        }
    }

    private func eventColor(_ entry: RankedHistoryEntry) -> Color {
        switch entry.event {
        case .promoted: return Theme.brand
        case .relegated: return .red
        case .shielded: return Theme.positive
        case nil: return .white.opacity(0.45)
        }
    }

    /// Liga a body v horní liště. Klepnutím se otevře žebříček vlastní ligy.
    private var standingChip: some View {
        // Bez Buttonu: lišta by z tlačítka nechala jen odznak a body schovala.
        HStack(spacing: 6) {
            RankedBadge(league: standing.league, division: standing.division, size: 22)
                .frame(width: 30, height: 32)
            Text("\(standing.points)")
                .font(.system(size: 15, weight: .heavy).width(.expanded))
                .monospacedDigit()
                .foregroundStyle(.white)
                .contentTransition(.numericText(value: Double(standing.points)))
        }
        .padding(.leading, 6)
        .padding(.trailing, 12)
        .frame(height: 44)
        .fixedSize()
        .contentShape(Capsule())
        .glassEffect(.regular.interactive(), in: Capsule())
        .onTapGesture { path.append(.league(standing.league.rawValue)) }
        .accessibilityAddTraits(.isButton)
        .opacity(overview == nil ? 0.5 : 1)
        .animation(.smooth, value: standing.points)
        .accessibilityLabel("Moje liga")
        .accessibilityValue("\(standing.title), \(standing.points) bodů")
    }

    /// Hledání soupeře jako běžná položka spodní lišty, přes celou šířku.
    private var searchButton: some View {
        Button(action: findMatch) {
            // Ikona je součástí textu: lišta z tlačítka s obrázkem a textem nechá jen obrázek.
            Text("\(Image(systemName: "bolt.fill"))  Hledat soupeře")
                .font(.headline)
                .lineLimit(1)
                // Lišta položku sama neroztáhne, šířka se proto bere z obrazovky.
                .frame(width: max(160, min(screenWidth, 760) - 72))
        }
        .disabled(api == nil)
    }

    /// Žebříček vlastní ligy. Celý i s úrovněmi je po klepnutí na hlavičku.
    private var leaderboard: some View {
        let league = standing.league
        return VStack(alignment: .leading, spacing: 12) {
            Button {
                path.append(.league(league.rawValue))
            } label: {
                HStack(spacing: 6) {
                    OnlineSectionHeader(title: "Žebříček · \(league.name)", value: "Celý")
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(Theme.brand)
                }
            }
            .buttonStyle(.plain)
            .accessibilityHint("Otevře celý žebříček ligy")
            if let board {
                if board.players.isEmpty {
                    Text("V téhle lize zatím nikdo nehraje. Odehraj zápas a budeš první.")
                        .font(.system(size: 15))
                        .foregroundStyle(.white.opacity(0.5))
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)
                        .padding(24)
                        .modifier(LobbyPanel())
                } else {
                    RankedBoardRows(league: league, players: Array(board.players.prefix(10)))
                }
            } else if overview == nil {
                ProgressView()
                    .frame(maxWidth: .infinity)
                    .padding(30)
            }
        }
    }

    private func matchWord(_ count: Int) -> String {
        count == 1 ? "zápas" : (2...4).contains(count) ? "zápasy" : "zápasů"
    }
}

/// Výsledek k zobrazení jen jednou.
struct RankedResult: Identifiable {
    var id: Int
    var change: RankedChange
    /// Hráč zápas opustil.
    var forfeit = false
    /// Soupeř zápas opustil.
    var opponentLeft = false
}

// MARK: Žebříček ligy

struct RankedLeagueBoardView: View {
    var league: RankedLeague
    var standing: RankedStanding
    var players: Int?
    @ObservedObject private var account = DartiqoAccount.shared
    @State private var board: RankedLeaderboard?
    @State private var notice: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 26) {
                VStack(spacing: 10) {
                    RankedBadge(league: league, size: 120)
                    Text(league.name)
                        .font(.system(size: 34, weight: .black).width(.expanded))
                        .foregroundStyle(league.style.gradient)
                    Text(rangeLine)
                        .font(.system(size: 14))
                        .foregroundStyle(.white.opacity(0.5))
                        .multilineTextAlignment(.center)
                    if !league.isTop {
                        divisions
                            .padding(.top, 6)
                    }
                }
                .frame(maxWidth: .infinity)

                if let notice {
                    OnlineNotice(text: notice)
                }
                VStack(alignment: .leading, spacing: 12) {
                    OnlineSectionHeader(title: "Žebříček", value: players.map { "\($0) hráčů" })
                    if let board {
                        if board.players.isEmpty {
                            Text("V téhle lize zatím nikdo nehraje.")
                                .font(.system(size: 15))
                                .foregroundStyle(.white.opacity(0.5))
                                .frame(maxWidth: .infinity)
                                .padding(24)
                                .modifier(LobbyPanel())
                        } else {
                            rows(board.players)
                        }
                    } else {
                        ProgressView()
                            .frame(maxWidth: .infinity)
                            .padding(30)
                    }
                }
            }
            .padding(20)
            .frame(maxWidth: 760, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .scrollIndicators(.hidden)
        .background(Color.black.ignoresSafeArea())
        .background {
            RadialGradient(colors: [league.style.mid.opacity(0.22), .clear], center: .top, startRadius: 10, endRadius: 380)
                .ignoresSafeArea()
        }
        .navigationTitle(league.name)
        .navigationBarTitleDisplayMode(.inline)
        .task { await load() }
        .refreshable { await load() }
    }

    /// Tři úrovně ligy vedle sebe, od III po I. Hráčova úroveň je zvýrazněná.
    private var divisions: some View {
        HStack(spacing: 18) {
            ForEach([3, 2, 1], id: \.self) { division in
                let mine = standing.league == league && standing.division == division && account.user != nil
                RankedBadge(league: league, division: division, size: 48)
                    .frame(width: 66, height: 66)
                    .padding(6)
                .background(mine ? league.style.mid.opacity(0.18) : .clear, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
        }
    }

    private var rangeLine: String {
        switch league {
        case .bronze: return "Startovní liga. Začínáš v Bronzu III a stovka bodů tě posune o úroveň výš. Prohra tu bere jen polovinu bodů."
        case .legend: return "Nejvyšší liga bez úrovní. Body nemají strop a určují pořadí nejlepších hráčů."
        default: return "Úrovně III, II a I. Ze stovky bodů v úrovni I postoupíš do ligy \(league.next?.name ?? ""). Pod nulou v úrovni III sestoupíš do ligy \(league.previous?.name ?? "")."
        }
    }

    private func load() async {
        guard let api = account.api, account.user != nil else {
            board = RankedLeaderboard(tier: league.rawValue, leagueName: league.name, players: [])
            notice = "Žebříček uvidíš po přihlášení k účtu Dartiqo."
            return
        }
        do {
            board = try await api.rankedLeaderboard(tier: league.rawValue)
            notice = nil
        } catch {
            notice = error.localizedDescription
        }
    }

    private func rows(_ list: [RankedBoardPlayer]) -> some View {
        RankedBoardRows(league: league, players: list)
    }
}

/// Řádky žebříčku ligy: pořadí, hráč, úroveň a body.
struct RankedBoardRows: View {
    var league: RankedLeague
    var players: [RankedBoardPlayer]

    var body: some View {
        let list = players
        return VStack(spacing: 0) {
            ForEach(Array(list.enumerated()), id: \.element.id) { index, player in
                HStack(spacing: 12) {
                    Text("\(player.position)")
                        .font(.system(size: 15, weight: .heavy))
                        .monospacedDigit()
                        .foregroundStyle(player.position <= 3 ? league.style.light : .white.opacity(0.5))
                        .frame(width: 28)
                    Text(initials(player.name))
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 36, height: 36)
                        .background(league.style.mid.opacity(0.35), in: Circle())
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 6) {
                            Text(player.name)
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(.white)
                                .lineLimit(1)
                            if player.you { OnlinePill(text: "TY") }
                        }
                        Text(player.division.map { "\(league.name) \(RankedRank.roman($0)) · \(player.wins)V · \(player.losses)P" } ?? "\(player.wins)V · \(player.losses)P")
                            .font(.system(size: 12))
                            .foregroundStyle(.white.opacity(0.45))
                    }
                    Spacer(minLength: 8)
                    Text("\(player.points)")
                        .font(.system(size: 17, weight: .heavy).width(.expanded))
                        .monospacedDigit()
                        .foregroundStyle(.white)
                    Text("b.")
                        .font(.system(size: 12))
                        .foregroundStyle(.white.opacity(0.4))
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(player.you ? league.style.mid.opacity(0.14) : .clear)
                .accessibilityElement(children: .combine)
                if index < list.count - 1 { OnlineRowDivider(leading: 54) }
            }
        }
        .modifier(LobbyPanel())
    }

    private func initials(_ name: String) -> String {
        name.split(separator: " ").prefix(2).compactMap(\.first).map(String.init).joined().uppercased()
    }
}

// MARK: Pravidla

private struct RankedRulesSheet: View {
    var rules: RankedRules?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    rule("bolt.fill", "Zápas", "Každý ranked zápas je 501, double out, na tři vítězné legy (nejvýš pět). Stejná pravidla pro všechny.")
                    rule("chart.bar.fill", "Ligy a úrovně", "Sedm lig od Bronzu po Legendu. Každá kromě Legendy má tři úrovně: III, II a I. Začínáš v Bronzu III.")
                    rule("plus.circle.fill", "Body za výhru", "Výhra dá 25 bodů. Za každou ligu, o kterou je soupeř výš, +5, za každou níž −5. Třetí výhra v řadě přidá bonus +5.")
                    rule("minus.circle.fill", "Body za prohru", "Prohra vezme 20 bodů, se silnějším soupeřem méně. V Bronzu jen polovinu.")
                    rule("arrow.up.circle.fill", "Postup", "Na \(rules?.promoteAt ?? 100) bodech postoupíš o úroveň výš: III → II → I. Z úrovně I jdeš do další ligy na III. Body navíc si neseš s sebou.")
                    rule("shield.lefthalf.filled", "Ochrana", "Po postupu do nové ligy máš \(rules?.shieldMatches ?? 3) zápasy ochranu. Během ní nesestoupíš.")
                    rule("arrow.down.circle.fill", "Sestup", "Když body klesnou pod nulu, spadneš o úroveň níž (z III do předchozí ligy na I) a začneš na \(rules?.relegatedPoints ?? 70) bodech. Z Bronzu III se nesestupuje.")
                    rule("flame.fill", "Legenda", "Nejvyšší liga nemá strop. Body rozhodují o pořadí nejlepších.")
                    rule("flag.checkered", "Opuštění zápasu", "Kdo rozehraný ranked zápas opustí, prohrává a soupeř bere body za výhru.")
                }
                .padding(20)
            }
            .background(Color.black.ignoresSafeArea())
            .navigationTitle("Pravidla rankedu")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Hotovo") { dismiss() }
                }
            }
        }
        .preferredColorScheme(.dark)
        .presentationDetents([.large])
    }

    private func rule(_ symbol: String, _ title: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            OnlineTileIcon(symbol: symbol, filled: false, size: 40)
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(.white)
                Text(text)
                    .font(.system(size: 14))
                    .foregroundStyle(.white.opacity(0.55))
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}
