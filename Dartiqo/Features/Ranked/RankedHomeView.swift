import SwiftUI

enum RankedRoute: Hashable {
    case search
    case room(String)
    case league(Int)
    case overall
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
    @State private var showStats = false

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
                    ToolbarItem(placement: .principal) {
                        seasonTitle
                    }
                    .sharedBackgroundVisibility(.hidden)
                }
                ToolbarItemGroup(placement: .topBarTrailing) {
                    // Vždy v liště: podmíněná položka by se po přihlášení nemusela objevit.
                    Button("Celkový žebříček", systemImage: "trophy") { path.append(.overall) }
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
            RankedRulesSheet(rules: overview?.rules, standing: standing)
        }
        .fullScreenCover(item: $result) { item in
            RankedResultView(change: item.change, forfeit: item.forfeit, opponentLeft: item.opponentLeft) {
                result = nil
                if exitAfterResult {
                    dismiss()
                } else if item.opponentLeft {
                    // Soupeř odešel: hned se hledá další zápas, až se výsledek zavře.
                    Task { @MainActor in
                        try? await Task.sleep(for: .milliseconds(350))
                        findMatch()
                    }
                }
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
        case .overall:
            RankedOverallBoardView()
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
                    eyebrow: "Online ligy",
                    title: "Ranked",
                    subtitle: "Vyhrávej, sbírej body a postupuj ligami až do Legendy."
                )
                if let notice, !notice.isEmpty {
                    OnlineNotice(text: notice)
                }
                hero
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
        if standing.peak > standing.league || (standing.peak == standing.league && (standing.peakDivision ?? 1) < (standing.division ?? 1)) {
            parts.append("max \(standing.peakTitle)")
        }
        return parts.joined(separator: " · ")
    }

    /// Sezóna a bilance uprostřed horní lišty. Klepnutím se otevře celá statistika.
    private var seasonTitle: some View {
        Button { showStats = true } label: {
            VStack(spacing: 2) {
                Text((overview?.season.name ?? "Ranked").uppercased())
                    .font(.system(size: 10, weight: .heavy))
                    .kerning(1)
                    .foregroundStyle(Theme.brand)
                HStack(spacing: 8) {
                    record("\(standing.wins)", "V", Theme.positive)
                    record("\(standing.losses)", "P", Color(red: 1, green: 0.42, blue: 0.42))
                    if standing.streak != 0 {
                        HStack(spacing: 1) {
                            Image(systemName: standing.streak > 0 ? "flame.fill" : "arrow.down")
                                .font(.system(size: 9, weight: .bold))
                            Text("\(abs(standing.streak))")
                                .font(.system(size: 13, weight: .heavy, design: .rounded))
                                .monospacedDigit()
                        }
                        .foregroundStyle(standing.streak > 0 ? Theme.brand : .white.opacity(0.6))
                    }
                }
            }
            .fixedSize()
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .opacity(overview == nil ? 0 : 1)
        .animation(.smooth, value: standing)
        .popover(isPresented: $showStats) {
            statsPopover
                .presentationCompactAdaptation(.popover)
        }
        .accessibilityLabel(overview?.season.name ?? "Ranked")
        .accessibilityValue("\(standing.wins) výher, \(standing.losses) proher")
        .accessibilityHint("Ukáže celou statistiku sezóny")
    }

    private func record(_ value: String, _ unit: String, _ color: Color) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 1) {
            Text(value)
                .font(.system(size: 13, weight: .heavy, design: .rounded))
                .monospacedDigit()
                .contentTransition(.numericText())
            Text(unit)
                .font(.system(size: 10, weight: .bold))
                .opacity(0.7)
        }
        .foregroundStyle(color)
    }

    /// Statistika sezóny v bublině z horní lišty.
    private var statsPopover: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                RankedBadge(league: standing.league, division: standing.division, size: 30)
                    .frame(width: 34, height: 38)
                VStack(alignment: .leading, spacing: 1) {
                    Text(overview?.season.name ?? "Ranked")
                        .font(.system(size: 16, weight: .heavy))
                        .foregroundStyle(.white)
                    Text("\(standing.played) \(playedWord(standing.played)) v sezóně")
                        .font(.system(size: 12))
                        .foregroundStyle(.white.opacity(0.5))
                }
            }
            winBar
            Grid(horizontalSpacing: 18, verticalSpacing: 10) {
                GridRow {
                    popoverStat("Výhry", "\(standing.wins)", Theme.positive)
                    popoverStat("Prohry", "\(standing.losses)", Color(red: 1, green: 0.42, blue: 0.42))
                }
                GridRow {
                    popoverStat("Série", streakText, standing.streak > 0 ? Theme.brand : .white)
                    popoverStat("Maximum", standing.peakTitle, standing.peak.style.light)
                }
            }
        }
        .padding(18)
        .frame(width: 270)
        .preferredColorScheme(.dark)
    }

    /// Poměr výher a proher jako jeden pruh s procentem.
    private var winBar: some View {
        let rate = standing.winRate
        return VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("Úspěšnost")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.5))
                Spacer()
                Text(rate.map { "\(Int(($0 * 100).rounded())) %" } ?? "–")
                    .font(.system(size: 14, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
            }
            GeometryReader { proxy in
                HStack(spacing: 3) {
                    if let rate {
                        Capsule().fill(Theme.positive)
                            .frame(width: max(4, (proxy.size.width - 3) * rate))
                        Capsule().fill(Color.red.opacity(0.7))
                    } else {
                        Capsule().fill(Color.white.opacity(0.1))
                    }
                }
            }
            .frame(height: 6)
        }
    }

    private func popoverStat(_ label: String, _ value: String, _ color: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value)
                .font(.system(size: 18, weight: .heavy).width(.expanded))
                .foregroundStyle(color)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(label.uppercased())
                .font(.system(size: 10, weight: .semibold))
                .kerning(0.8)
                .foregroundStyle(.white.opacity(0.4))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func playedWord(_ count: Int) -> String {
        switch count {
        case 1: "zápas"
        case 2...4: "zápasy"
        default: "zápasů"
        }
    }

    private var streakText: String {
        let count = abs(standing.streak)
        guard count > 0 else { return "—" }
        let few = (2...4).contains(count)
        if standing.streak > 0 { return "\(count) " + (count == 1 ? "výhra" : few ? "výhry" : "výher") }
        return "\(count) " + (count == 1 ? "prohra" : few ? "prohry" : "proher")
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
                    let counted = entry.won && entry.event != .void
                    Text(entry.event == .void ? "–" : entry.won ? "V" : "P")
                        .font(.system(size: 14, weight: .black))
                        .foregroundStyle(counted ? Color.black : .white)
                        .frame(width: 30, height: 30)
                        .background(counted ? Theme.positive : Color.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(entry.opponent.map { "vs \($0)" } ?? "Ranked zápas")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                        Text(eventLine(entry))
                            .font(.system(size: 12))
                            .foregroundStyle(eventColor(entry))
                        if let bonuses = entry.bonuses, !bonuses.isEmpty {
                            RankedBonusChips(bonuses: bonuses)
                                .padding(.top, 4)
                        }
                    }
                    Spacer(minLength: 8)
                    Text(entry.delta > 0 ? "+\(entry.delta)" : entry.delta == 0 ? "±0" : "\(entry.delta)")
                        .font(.system(size: 17, weight: .heavy).width(.expanded))
                        .monospacedDigit()
                        .foregroundStyle(entry.delta > 0 ? Theme.positive : entry.delta < 0 ? .red : .white.opacity(0.45))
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
        case .void: return "Soupeř odešel hned na začátku · nezapočítáno"
        case nil: return "\(entry.change.afterTitle) · \(entry.pointsAfter) bodů"
        }
    }

    private func eventColor(_ entry: RankedHistoryEntry) -> Color {
        switch entry.event {
        case .promoted: return Theme.brand
        case .relegated: return .red
        case .shielded: return Theme.positive
        case .void, nil: return .white.opacity(0.45)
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
        case .bronze: return "Startovní liga. Začínáš v Bronzu III, úrovně III, II a I chtějí \(league.thresholds.map(String.init).joined(separator: ", ")) bodů. Prohra tu bere jen polovinu bodů."
        case .legend: return "Nejvyšší liga bez úrovní. Body nemají strop a určují pořadí nejlepších hráčů."
        default: return "Úrovně III, II a I chtějí \(league.thresholds.map(String.init).joined(separator: ", ")) bodů. Z úrovně I postoupíš do ligy \(league.next?.name ?? ""). Pod nulou v úrovni III sestoupíš do ligy \(league.previous?.name ?? "")."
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

/// Info k rankedu: kalkulačka bodů za výhru a prohru podle ligy soupeře, pod ní pravidla.
private struct RankedRulesSheet: View {
    var rules: RankedRules?
    var standing: RankedStanding
    @Environment(\.dismiss) private var dismiss
    @State private var opponent: RankedLeague
    @State private var onStreak: Bool
    @State private var won = true
    @State private var count180 = 0
    @State private var checkout: CheckoutBand = .middle

    /// Pásmo procenta zavírání. Pod hranicí pokusů se nepočítá, tak to kalkulačka bere jako střed.
    enum CheckoutBand: CaseIterable {
        case poor, middle, good
    }

    private static let lossRed = Color(red: 1, green: 0.36, blue: 0.36)

    init(rules: RankedRules?, standing: RankedStanding) {
        self.rules = rules
        self.standing = standing
        _opponent = State(initialValue: standing.league)
        _onStreak = State(initialValue: standing.streak >= 2)
    }

    private var mine: RankedLeague { standing.league }
    private var winPoints: Int { RankedPoints.win(mine: mine, opponent: opponent, streak: onStreak ? 2 : 0) }
    private var lossPoints: Int { RankedPoints.loss(mine: mine, opponent: opponent) }

    private var bonus180: Int { min(bonusRules.max180, count180 * bonusRules.per180) }
    private var bonusCheckout: Int { bandPoints(checkout) }
    private var bonusTotal: Int { bonus180 + bonusCheckout }
    /// Stejně jako RankedLeagues::apply: bonusy se přičtou, prohra ale vezme aspoň lossMin.
    private var winDelta: Int { winPoints + bonusTotal }
    private var lossDelta: Int { min(-bonusRules.lossMin, -lossPoints + bonusTotal) }
    private var delta: Int { won ? winDelta : lossDelta }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 26) {
                    VStack(alignment: .leading, spacing: 12) {
                        OnlineSectionHeader(title: "Formát zápasu")
                        matchFormat
                        Text("Stejná pravidla pro všechny zápasy v rankedu.")
                            .font(.system(size: 13))
                            .foregroundStyle(.white.opacity(0.45))
                    }
                    calculator
                    VStack(alignment: .leading, spacing: 12) {
                        OnlineSectionHeader(title: "Cesta nahoru", value: standing.title)
                        RankedLadder(standing: standing, winPoints: RankedPoints.win(mine: mine, opponent: mine, streak: 0))
                    }
                    VStack(alignment: .leading, spacing: 16) {
                        OnlineSectionHeader(title: "Jak to funguje")
                        rulesList
                    }
                }
                .padding(20)
            }
            .scrollIndicators(.hidden)
            .background(Color.black.ignoresSafeArea())
            .navigationTitle("Jak se hraje o body")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Hotovo") { dismiss() }
                }
            }
        }
        .preferredColorScheme(.dark)
        .presentationDetents([.large])
        .sensoryFeedback(.selection, trigger: opponent)
        .sensoryFeedback(.selection, trigger: won)
        .sensoryFeedback(.selection, trigger: count180)
        .sensoryFeedback(.selection, trigger: checkout)
    }

    /// Formát je pro všechny zápasy stejný, proto stojí v infu a ne při hledání.
    private var matchFormat: some View {
        HStack(spacing: 8) {
            formatChip("scope", "501")
            formatChip("2.circle", "Double out")
            formatChip("trophy", "Na 3 legy")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Formát zápasu: 501, double out, na tři vítězné legy")
    }

    private func formatChip(_ symbol: String, _ text: String) -> some View {
        Label(text, systemImage: symbol)
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(.white.opacity(0.6))
            .lineLimit(1)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .fixedSize()
            .background(Color.white.opacity(0.06), in: Capsule())
    }

    // MARK: Kalkulačka

    private var calculator: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 4) {
                Text("O kolik bodů hraješ")
                    .font(.system(size: 22, weight: .heavy).width(.expanded))
                    .foregroundStyle(.white)
                Text("Vyber ligu soupeře, přidej 180 a zavírání a uvidíš, co ti dá výhra a co vezme prohra.")
                    .font(.system(size: 14))
                    .foregroundStyle(.white.opacity(0.5))
                    .fixedSize(horizontal: false, vertical: true)
            }
            leaguePicker
            HStack(spacing: 12) {
                outcomeCard(win: true)
                outcomeCard(win: false)
            }
            streakToggle
            bonusControls
            breakdown
            preview
        }
        .padding(18)
        .modifier(LobbyPanel())
    }

    /// Sedm lig jako odznaky. Vybraná je zvýrazněná barvou ligy.
    private var leaguePicker: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 0) {
                ForEach(RankedLeague.allCases) { league in
                    let selected = league == opponent
                    Button {
                        withAnimation(.spring(duration: 0.35, bounce: 0.35)) { opponent = league }
                    } label: {
                        RankedBadge(league: league, size: 30)
                            .frame(width: 42, height: 46)
                            .scaleEffect(selected ? 1.12 : 1)
                            .opacity(selected ? 1 : 0.45)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 6)
                            .background {
                                if selected {
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .fill(league.style.mid.opacity(0.22))
                                        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(league.style.light.opacity(0.5), lineWidth: 1))
                                }
                            }
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(league.name)
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
            }
            HStack(spacing: 6) {
                Text("Soupeř: \(opponent.name)")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(opponent.style.light)
                Text("· \(gapText)")
                    .font(.system(size: 14))
                    .foregroundStyle(.white.opacity(0.5))
                if opponent == mine { OnlinePill(text: "TVOJE LIGA") }
            }
            .contentTransition(.opacity)
        }
    }

    private var gapText: String {
        let gap = opponent.rawValue - mine.rawValue
        switch gap {
        case 0: return "stejná liga"
        case 1: return "o ligu výš"
        case -1: return "o ligu níž"
        case 2...4: return "o \(gap) ligy výš"
        case -4 ... -2: return "o \(-gap) ligy níž"
        default: return gap > 0 ? "o \(gap) lig výš" : "o \(-gap) lig níž"
        }
    }

    /// Velké číslo bodů. Klepnutím se náhled dole přepne na výhru nebo prohru.
    private func outcomeCard(win: Bool) -> some View {
        let selected = won == win
        let color = win ? Theme.positive : Self.lossRed
        let value = win ? winDelta : -lossDelta
        return Button {
            withAnimation(.spring(duration: 0.4, bounce: 0.3)) { won = win }
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                Label(win ? "Výhra" : "Prohra", systemImage: win ? "arrow.up.circle.fill" : "arrow.down.circle.fill")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(color)
                Text(win ? signed(value) : "−\(value)")
                    .font(.system(size: 38, weight: .black).width(.expanded))
                    .monospacedDigit()
                    .foregroundStyle(.white)
                    .contentTransition(.numericText(value: Double(value)))
                Text(win ? winNote : lossNote)
                    .font(.system(size: 12))
                    .foregroundStyle(.white.opacity(0.5))
                    .lineLimit(2, reservesSpace: true)
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(color.opacity(selected ? 0.16 : 0.05), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(color.opacity(selected ? 0.7 : 0.12), lineWidth: selected ? 1.5 : 1))
            .scaleEffect(selected ? 1 : 0.97)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(win ? "Výhra \(signed(value)) bodů" : "Prohra minus \(value) bodů")
    }

    private var winNote: String {
        let gap = opponent.rawValue - mine.rawValue
        var parts: [String] = [gap > 0 ? "silnější soupeř dá víc" : gap < 0 ? "slabší soupeř dá míň" : "základ 25 bodů"]
        if onStreak { parts.append("+5 za sérii") }
        if bonusTotal != 0 { parts.append("\(signed(bonusTotal)) bonusy") }
        return parts.joined(separator: ", ")
    }

    private var lossNote: String {
        if bonusTotal > 0 && lossDelta == -bonusRules.lossMin { return "bonusy zmírní, aspoň −\(bonusRules.lossMin)" }
        if bonusTotal != 0 { return "\(signed(bonusTotal)) bonusy" }
        if mine == .bronze { return "v Bronzu jen polovina" }
        let gap = opponent.rawValue - mine.rawValue
        return gap > 0 ? "se silnějším bolí míň" : gap < 0 ? "se slabším bolí víc" : "základ 20 bodů"
    }

    private var streakToggle: some View {
        Toggle(isOn: $onStreak.animation(.spring(duration: 0.35))) {
            HStack(spacing: 10) {
                Image(systemName: "flame.fill")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(onStreak ? Theme.brand : .white.opacity(0.35))
                    .symbolEffect(.bounce, value: onStreak)
                VStack(alignment: .leading, spacing: 1) {
                    Text("Jsem v sérii")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.white)
                    Text("Třetí a každá další výhra v řadě +5 bodů")
                        .font(.system(size: 12))
                        .foregroundStyle(.white.opacity(0.45))
                }
            }
        }
        .tint(Theme.brand)
    }

    // MARK: Bonusy

    private func signed(_ value: Int) -> String { value > 0 ? "+\(value)" : value < 0 ? "−\(-value)" : "0" }

    /// 180 a zavírání jako dvě řady voleb. Body stojí přímo na volbách.
    private var bonusControls: some View {
        VStack(alignment: .leading, spacing: 14) {
            bonusRow(symbol: "flame.fill", title: "180 v zápase", note: "+\(bonusRules.per180) za každou, nejvýš +\(bonusRules.max180)") {
                ForEach(0...3, id: \.self) { count in
                    choice(selected: count180 == count, title: count == 3 ? "3+" : "\(count)", points: min(bonusRules.max180, count * bonusRules.per180)) {
                        count180 = count
                    }
                }
            }
            bonusRow(symbol: "scope", title: "Zavírání", note: "počítá se od \(bonusRules.checkoutMinAttempts) pokusů na double") {
                ForEach(CheckoutBand.allCases, id: \.self) { band in
                    choice(selected: checkout == band, title: bandTitle(band), points: bandPoints(band)) {
                        checkout = band
                    }
                }
            }
        }
    }

    private func bandTitle(_ band: CheckoutBand) -> String {
        switch band {
        case .poor: "pod \(bonusRules.checkoutPoor) %"
        case .middle: "\(bonusRules.checkoutPoor)–\(bonusRules.checkoutGood - 1) %"
        case .good: "\(bonusRules.checkoutGood) % a víc"
        }
    }

    private func bandPoints(_ band: CheckoutBand) -> Int {
        switch band {
        case .poor: -bonusRules.checkoutPoorPoints
        case .middle: 0
        case .good: bonusRules.checkoutGoodPoints
        }
    }

    private func bonusRow<Content: View>(symbol: String, title: String, note: String, @ViewBuilder choices: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: symbol)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(Theme.brand)
                    .frame(width: 18)
                Text(title)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
                Spacer(minLength: 6)
                Text(note)
                    .font(.system(size: 11))
                    .foregroundStyle(.white.opacity(0.4))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            HStack(spacing: 6) { choices() }
        }
    }

    /// Jedna volba: hodnota nahoře, body pod ní zeleně nebo červeně.
    private func choice(selected: Bool, title: String, points: Int, action: @escaping () -> Void) -> some View {
        let color = points > 0 ? Theme.positive : points < 0 ? Self.lossRed : Color.white.opacity(0.4)
        return Button {
            withAnimation(.spring(duration: 0.35, bounce: 0.3)) { action() }
        } label: {
            VStack(spacing: 2) {
                Text(title)
                    .font(.system(size: 14, weight: .heavy))
                    .foregroundStyle(selected ? .white : .white.opacity(0.6))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text(signed(points))
                    .font(.system(size: 11, weight: .bold))
                    .monospacedDigit()
                    .foregroundStyle(color)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .padding(.horizontal, 4)
            .background(Color.white.opacity(selected ? 0.12 : 0.04), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(selected ? Theme.brand.opacity(0.8) : .clear, lineWidth: 1.5))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(title), \(signed(points)) bodů")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    /// Rozpis vybraného výsledku: základ, série, 180, zavírání a celkem.
    private var breakdown: some View {
        let base = won ? winPoints - (onStreak ? 5 : 0) : -lossPoints
        var parts: [(String, Int)] = [(won ? "výhra" : "prohra", base)]
        if won && onStreak { parts.append(("série", 5)) }
        if bonus180 != 0 { parts.append(("180", bonus180)) }
        if bonusCheckout != 0 { parts.append(("zavírání", bonusCheckout)) }
        let floored = !won && lossDelta != -lossPoints + bonusTotal
        return HStack(alignment: .top, spacing: 8) {
            ForEach(Array(parts.enumerated()), id: \.offset) { index, part in
                if index > 0 { operatorText("+") }
                term(signed(part.1), part.0, part.1 >= 0 ? Theme.positive : Self.lossRed)
            }
            operatorText("=")
            VStack(alignment: .leading, spacing: 1) {
                Text(signed(delta))
                    .font(.system(size: 20, weight: .black).width(.expanded))
                    .foregroundStyle(.white)
                    .contentTransition(.numericText(value: Double(delta)))
                Text(floored ? "aspoň −\(bonusRules.lossMin)" : "celkem")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(floored ? Self.lossRed : .white.opacity(0.4))
            }
            Spacer(minLength: 0)
        }
        .monospacedDigit()
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Celkem \(signed(delta)) bodů")
    }

    private func term(_ value: String, _ label: String, _ color: Color) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(value)
                .font(.system(size: 16, weight: .heavy))
                .foregroundStyle(color)
            Text(label)
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(.white.opacity(0.4))
                .fixedSize()
        }
    }

    private func operatorText(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 15, weight: .bold))
            .foregroundStyle(.white.opacity(0.3))
            .padding(.top, 2)
    }


    // MARK: Náhled

    private struct Projection {
        var points: Int
        var promoteAt: Int?
        var league: RankedLeague
        var division: Int?
        var message: String?
        var event: RankedEvent?
    }

    /// Kde po zápase skončíš. Stejná logika jako RankedLeagues::apply na serveru.
    private var projection: Projection {
        let limit = standing.promoteAt ?? mine.promoteAt(standing.division) ?? 100
        var league = mine
        var division = standing.division
        if won {
            var points = standing.points + delta
            guard !league.isTop, points >= limit else {
                return Projection(points: points, promoteAt: standing.promoteAt, league: league, division: division)
            }
            points -= limit
            if let current = division, current > 1 {
                division = current - 1
            } else if let up = league.next {
                league = up
                division = up.isTop ? nil : RankedRank.divisions
            }
            let shield = league != mine ? " a ochranu na \(rules?.shieldMatches ?? 3) zápasy" : ""
            return Projection(points: points, promoteAt: league.promoteAt(division), league: league, division: division,
                              message: "Postup na \(RankedRank.title(league, division))\(shield)", event: .promoted)
        }
        let points = standing.points + delta
        guard points < 0 else {
            return Projection(points: points, promoteAt: standing.promoteAt, league: league, division: division)
        }
        if league == .bronze && (division ?? RankedRank.divisions) == RankedRank.divisions {
            return Projection(points: 0, promoteAt: limit, league: league, division: division, message: "Z Bronzu III se nesestupuje")
        }
        if standing.shield > 0 {
            return Projection(points: 0, promoteAt: limit, league: league, division: division,
                              message: "Ochrana tě podrží, nesestoupíš", event: .shielded)
        }
        if !league.isTop, let current = division, current < RankedRank.divisions {
            division = current + 1
        } else if let down = RankedLeague(rawValue: league.rawValue - 1) {
            league = down
            division = 1
        }
        return Projection(points: league.relegatedPoints(division), promoteAt: league.promoteAt(division), league: league, division: division,
                          message: "Sestup na \(RankedRank.title(league, division))", event: .relegated)
    }

    private var preview: some View {
        let next = projection
        let color = won ? Theme.positive : Self.lossRed
        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text(won ? "PO VÝHŘE" : "PO PROHŘE")
                    .font(.system(size: 11, weight: .heavy))
                    .kerning(1)
                    .foregroundStyle(color)
                Spacer()
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text("\(standing.points)")
                        .foregroundStyle(.white.opacity(0.45))
                    Image(systemName: "arrow.right")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(.white.opacity(0.35))
                    Text("\(next.points)")
                        .foregroundStyle(.white)
                        .contentTransition(.numericText(value: Double(next.points)))
                    Text(next.promoteAt.map { "/ \($0)" } ?? "bodů")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.4))
                }
                .font(.system(size: 17, weight: .heavy).width(.expanded))
                .monospacedDigit()
            }
            deltaBar(next)
            HStack(spacing: 8) {
                RankedBadge(league: next.league, division: next.division, size: 22)
                    .frame(width: 26, height: 28)
                Text(next.message ?? RankedRank.title(next.league, next.division))
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(messageColor(next.event))
                    .contentTransition(.opacity)
            }
        }
        .padding(14)
        .background(Color.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .animation(.spring(duration: 0.45, bounce: 0.2), value: won)
        .animation(.spring(duration: 0.45, bounce: 0.2), value: opponent)
        .animation(.spring(duration: 0.45, bounce: 0.2), value: onStreak)
        .animation(.spring(duration: 0.45, bounce: 0.2), value: count180)
        .animation(.spring(duration: 0.45, bounce: 0.2), value: checkout)
    }

    private func messageColor(_ event: RankedEvent?) -> Color {
        switch event {
        case .promoted: Theme.brand
        case .relegated: Self.lossRed
        case .shielded: Theme.positive
        case .void, nil: .white.opacity(0.6)
        }
    }

    /// Pruh bodů v aktuální úrovni: co přibude zeleně, co ubude červeně přes původní stav.
    private func deltaBar(_ next: Projection) -> some View {
        let limit = Double(standing.promoteAt ?? mine.promoteAt(standing.division) ?? 100)
        let current = min(max(Double(standing.points) / limit, 0), 1)
        let target: Double = {
            if won { return next.event == .promoted ? 1 : min(max(Double(standing.points + delta) / limit, 0), 1) }
            return next.event == nil ? max(Double(standing.points + delta) / limit, 0) : 0
        }()
        let style = mine.style
        return GeometryReader { proxy in
            let width = proxy.size.width
            ZStack(alignment: .leading) {
                Capsule().fill(Color.white.opacity(0.08))
                if won {
                    Capsule().fill(Theme.positive.opacity(0.85))
                        .frame(width: max(10, width * target))
                    Capsule().fill(style.gradient)
                        .frame(width: max(10, width * current))
                } else {
                    Capsule().fill(Self.lossRed.opacity(0.85))
                        .frame(width: max(10, width * current))
                    Capsule().fill(style.gradient)
                        .frame(width: max(target > 0 ? 10 : 0, width * target))
                }
            }
        }
        .frame(height: 12)
        .accessibilityHidden(true)
    }

    // MARK: Pravidla

    private var bonusRules: RankedBonusRules { rules?.bonuses ?? .standard }

    private var rulesList: some View {
        VStack(alignment: .leading, spacing: 18) {
            rule("chart.bar.fill", "Ligy a úrovně", "Sedm lig od Bronzu po Legendu, každá kromě Legendy má úrovně III, II a I. Začínáš v Bronzu III.")
            rule("arrow.up.circle.fill", "Postup", "Na hranici úrovně jdeš o úroveň výš: Bronz III chce 100 bodů, Bronz II 145 a odstup roste s každou úrovní, až Mistr I chce 2 225. Z úrovně I postoupíš do další ligy. Body navíc si neseš s sebou.")
            rule("flame.fill", "Bonus za 180", "Každá 180 přidá \(bonusRules.per180) body, nejvýš \(bonusRules.max180) za zápas.")
            rule("scope", "Zavírání", "Kdo zavírá aspoň \(bonusRules.checkoutGood) %, dostane +\(bonusRules.checkoutGoodPoints). Pod \(bonusRules.checkoutPoor) % ztratí \(bonusRules.checkoutPoorPoints) body. Počítá se od \(bonusRules.checkoutMinAttempts) pokusů na double.")
            rule("minus.circle.fill", "Bonusy u prohry", "Bonusy prohru zmírní, ale vždycky vezme aspoň \(bonusRules.lossMin) body. Kdo zápas opustí, bonusy nedostane.")
            rule("shield.lefthalf.filled", "Ochrana", "Po postupu do nové ligy máš \(rules?.shieldMatches ?? 3) zápasy, ve kterých nesestoupíš.")
            rule("arrow.down.circle.fill", "Sestup", "Když body klesnou pod nulu, spadneš o úroveň níž a začneš na 70 % její hranice. Z Bronzu III se nesestupuje.")
            rule("crown.fill", "Legenda", "Nejvyšší liga nemá strop. Body rozhodují o pořadí nejlepších.")
            rule("flag.checkered", "Opuštění zápasu", "Kdo rozehraný zápas opustí, prohrává a soupeř bere body za výhru.")
        }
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
