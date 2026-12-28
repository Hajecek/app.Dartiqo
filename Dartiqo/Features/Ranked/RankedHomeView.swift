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
    @Environment(\.closeModule) private var closeModule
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
    @State private var page = PageShape.last

    private var wide: Bool { page == .wide }
    private var api: DartiqoAPI? { account.api }
    private var standing: RankedStanding { overview?.standing ?? .empty }

    /// Přes obrazovku se ranked zavře, v záložce iPadu přepne na Domů.
    private func close() {
        exitAfterResult = false
        if let closeModule { closeModule() } else { dismiss() }
    }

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
            .tracksPage($page)
            .background(Color.black.ignoresSafeArea())
            .navigationTitle("")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(.hidden, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                if closeModule == nil {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("Zavřít", systemImage: "xmark") { close() }
                    }
                }
                if account.user != nil {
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
                if account.user != nil, !wide {
                    ToolbarItem(placement: .bottomBar) {
                        searchButton
                    }
                }
            }
            .navigationDestination(for: RankedRoute.self) { route in
                destination(route)
                    .toolbar(closeModule == nil ? .automatic : .hidden, for: .tabBar)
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
                    close()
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
                    close()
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
        if exitAfterResult, result == nil { close() }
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
                MainAside(wide: wide, gap: 20, spacing: 30, narrow: 720) {
                    hero
                    // Vedle ligy je žebříček první, pod sebou až za posledními zápasy.
                    ForEach(wide ? [RankedAsideCard.board, .history] : [.history, .board], id: \.self) { card in
                        asideCard(card)
                    }
                    .aside()
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 20)
            .padding(.bottom, 20)
            .frame(maxWidth: wide ? MainAside.widest : 760, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .scrollIndicators(.hidden)
        .refreshable { await load() }
    }

    @ViewBuilder
    private func asideCard(_ card: RankedAsideCard) -> some View {
        switch card {
        case .board:
            leaderboard
        case .history:
            if let history = overview?.history, !history.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    OnlineSectionHeader(title: "Poslední zápasy")
                    historyCard(history)
                }
            }
        }
    }

    private var hero: some View {
        let league = standing.league
        return Button {
            path.append(.league(league.rawValue))
        } label: {
            // Ve velkém okně musí být i na šířku vidět tlačítko hledání bez posunutí.
            VStack(spacing: wide ? 16 : 18) {
                RankedBadge(league: league, division: standing.division, size: wide ? 150 : 140)
                    .padding(.top, wide ? 0 : 6)
                VStack(spacing: wide ? 6 : 4) {
                    Text(standing.title)
                        .font(.system(size: wide ? 48 : 34, weight: .black).width(.expanded))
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
            .padding(wide ? 28 : 20)
            // Místo pro tlačítko hledání, které leží nad kartou.
            .padding(.bottom, wide ? 84 : 0)
            .frame(maxWidth: .infinity)
            .modifier(LobbyPanel())
        }
        .buttonStyle(OnlinePressScale())
        .accessibilityHint("Otevře žebříček ligy")
        .overlay(alignment: .bottom) {
            if wide { searchInCard }
        }
    }

    /// Hledání soupeře v kartě ligy. V užším okně ho nese dolní lišta.
    private var searchInCard: some View {
        Button(action: findMatch) {
            Label("Hledat soupeře", systemImage: "bolt.fill")
                .font(.system(size: 19, weight: .bold))
                .foregroundStyle(.black)
                .frame(maxWidth: .infinity, minHeight: 60)
                .background(Theme.brand, in: Capsule())
        }
        .buttonStyle(OnlinePressScale())
        .disabled(api == nil)
        .padding(28)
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

/// Karty vedle ligy.
private enum RankedAsideCard { case board, history }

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
                    RankedAvatar(name: player.name, photo: player.photo, you: player.you, league: league, size: 36)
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
        VStack(alignment: .leading, spacing: 22) {
            VStack(alignment: .leading, spacing: 4) {
                Text("O kolik bodů hraješ")
                    .font(.system(size: 22, weight: .heavy).width(.expanded))
                    .foregroundStyle(.white)
                Text("Nastav zápas a dole uvidíš, kolik bodů získáš nebo ztratíš.")
                    .font(.system(size: 14))
                    .foregroundStyle(.white.opacity(0.5))
                    .fixedSize(horizontal: false, vertical: true)
            }
            step(1, "Soupeř", trailing: gapText) { leaguePicker }
            step(2, "Výsledek") { outcomePicker }
            step(3, "Bonusy") { bonusControls }
            resultCard
        }
        .padding(18)
        .modifier(LobbyPanel())
    }

    /// Očíslovaný krok kalkulačky: číslo, název a vpravo krátká poznámka.
    private func step<Content: View>(_ number: Int, _ title: String, trailing: String? = nil, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Text("\(number)")
                    .font(.system(size: 12, weight: .black))
                    .foregroundStyle(.black)
                    .frame(width: 20, height: 20)
                    .background(Theme.brand, in: Circle())
                Text(title.uppercased())
                    .font(.system(size: 13, weight: .heavy))
                    .kerning(1)
                    .foregroundStyle(.white.opacity(0.75))
                Spacer(minLength: 6)
                if let trailing {
                    Text(trailing)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.45))
                        .contentTransition(.opacity)
                }
            }
            content()
        }
    }

    /// Sedm lig jako odznaky. Vybraná je zvýrazněná barvou ligy, pod ní její název.
    private var leaguePicker: some View {
        HStack(spacing: 0) {
            ForEach(RankedLeague.allCases) { league in
                let selected = league == opponent
                Button {
                    withAnimation(.spring(duration: 0.35, bounce: 0.35)) { opponent = league }
                } label: {
                    VStack(spacing: 4) {
                        RankedBadge(league: league, size: 26)
                            .frame(width: 38, height: 40)
                            .scaleEffect(selected ? 1.1 : 1)
                        Text(league == mine ? "Ty" : " ")
                            .font(.system(size: 9, weight: .heavy))
                            .foregroundStyle(Theme.brand)
                    }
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
                .accessibilityLabel(league == mine ? "\(league.name), tvoje liga" : league.name)
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
    }

    private var gapText: String {
        let gap = opponent.rawValue - mine.rawValue
        let name = opponent.name
        switch gap {
        case 0: return "\(name) · stejná liga"
        case 1: return "\(name) · o ligu výš"
        case -1: return "\(name) · o ligu níž"
        case 2...4: return "\(name) · o \(gap) ligy výš"
        case -4 ... -2: return "\(name) · o \(-gap) ligy níž"
        default: return gap > 0 ? "\(name) · o \(gap) lig výš" : "\(name) · o \(-gap) lig níž"
        }
    }

    /// Výhra, nebo prohra: dva segmenty vedle sebe.
    private var outcomePicker: some View {
        HStack(spacing: 6) {
            outcomeSegment(win: true)
            outcomeSegment(win: false)
        }
        .padding(4)
        .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func outcomeSegment(win: Bool) -> some View {
        let selected = won == win
        let color = win ? Theme.positive : Self.lossRed
        return Button {
            withAnimation(.spring(duration: 0.35, bounce: 0.25)) { won = win }
        } label: {
            Label(win ? "Vyhraju" : "Prohraju", systemImage: win ? "arrow.up.circle.fill" : "arrow.down.circle.fill")
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(selected ? color : .white.opacity(0.5))
                .frame(maxWidth: .infinity)
                .frame(height: 42)
                .background {
                    if selected {
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(color.opacity(0.16))
                            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(color.opacity(0.6), lineWidth: 1))
                    }
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private var streakToggle: some View {
        Toggle(isOn: $onStreak.animation(.spring(duration: 0.35))) {
            HStack(spacing: 8) {
                Image(systemName: "bolt.fill")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(onStreak ? Theme.brand : .white.opacity(0.35))
                    .frame(width: 18)
                    .symbolEffect(.bounce, value: onStreak)
                VStack(alignment: .leading, spacing: 1) {
                    Text("Série výher")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.white)
                    Text("3. a další výhra v řadě +5")
                        .font(.system(size: 11))
                        .foregroundStyle(.white.opacity(0.4))
                }
            }
        }
        .tint(Theme.brand)
    }

    // MARK: Bonusy

    private func signed(_ value: Int) -> String { value > 0 ? "+\(value)" : value < 0 ? "−\(-value)" : "0" }

    /// Série (jen u výhry), 180 a zavírání. Body stojí přímo na volbách.
    private var bonusControls: some View {
        VStack(alignment: .leading, spacing: 16) {
            if won {
                streakToggle
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
            bonusRow(symbol: "flame.fill", title: "180 v zápase", note: "+\(bonusRules.per180) za každou, max +\(bonusRules.max180)") {
                ForEach(0...3, id: \.self) { count in
                    choice(selected: count180 == count, title: count == 3 ? "3+" : "\(count)×", points: min(bonusRules.max180, count * bonusRules.per180)) {
                        count180 = count
                    }
                }
            }
            bonusRow(symbol: "scope", title: "Zavírání", note: "od \(bonusRules.checkoutMinAttempts) pokusů na double") {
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
        case .good: "\(bonusRules.checkoutGood) %+"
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

    /// Jedna volba: hodnota nahoře, body pod ní zeleně nebo červeně. Nula je pomlčka.
    private func choice(selected: Bool, title: String, points: Int, action: @escaping () -> Void) -> some View {
        let color = points > 0 ? Theme.positive : points < 0 ? Self.lossRed : Color.white.opacity(0.3)
        return Button {
            withAnimation(.spring(duration: 0.35, bounce: 0.3)) { action() }
        } label: {
            VStack(spacing: 2) {
                Text(title)
                    .font(.system(size: 14, weight: .heavy))
                    .foregroundStyle(selected ? .white : .white.opacity(0.6))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text(points == 0 ? "—" : signed(points))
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

    // MARK: Výsledek

    /// Položky účtu za zápas: výsledek, série, 180 a zavírání.
    private var receipt: [(label: String, points: Int)] {
        var lines: [(String, Int)] = [
            (won ? "Výhra proti lize \(opponent.name)" : "Prohra s ligou \(opponent.name)", won ? winPoints - (onStreak ? 5 : 0) : -lossPoints),
        ]
        if won && onStreak { lines.append(("Série výher", 5)) }
        if bonus180 != 0 { lines.append(("\(count180 == 3 ? "3 a víc" : "\(count180)×") 180", bonus180)) }
        if bonusCheckout != 0 { lines.append(("Zavírání \(bandTitle(checkout))", bonusCheckout)) }
        return lines
    }

    /// Prohru bonusy nezmírní pod minimum.
    private var floored: Bool { !won && lossDelta != -lossPoints + bonusTotal }

    /// Jedna karta s výsledkem: velký součet, rozpis pod sebou a kde po zápase skončíš.
    private var resultCard: some View {
        let next = projection
        let color = won ? Theme.positive : Self.lossRed
        return VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(won ? "ZÍSKÁŠ" : "ZTRATÍŠ")
                        .font(.system(size: 11, weight: .heavy))
                        .kerning(1.2)
                        .foregroundStyle(color)
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text(signed(delta))
                            .font(.system(size: 44, weight: .black).width(.expanded))
                            .monospacedDigit()
                            .foregroundStyle(.white)
                            .contentTransition(.numericText(value: Double(delta)))
                        Text("bodů")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.45))
                    }
                }
                Spacer()
            }

            VStack(spacing: 8) {
                ForEach(Array(receipt.enumerated()), id: \.offset) { _, line in
                    HStack {
                        Text(line.label)
                            .font(.system(size: 13))
                            .foregroundStyle(.white.opacity(0.6))
                        Spacer(minLength: 8)
                        Text(signed(line.points))
                            .font(.system(size: 14, weight: .bold))
                            .monospacedDigit()
                            .foregroundStyle(line.points >= 0 ? Theme.positive : Self.lossRed)
                    }
                }
                if floored {
                    HStack {
                        Text("Prohra bere vždy aspoň \(bonusRules.lossMin) body")
                            .font(.system(size: 13))
                            .foregroundStyle(Self.lossRed.opacity(0.85))
                        Spacer()
                    }
                }
            }
            .padding(.top, 2)

            Rectangle().fill(Color.white.opacity(0.08)).frame(height: 1)

            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    RankedBadge(league: next.league, division: next.division, size: 22)
                        .frame(width: 26, height: 28)
                    Text(next.message ?? RankedRank.title(next.league, next.division))
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(messageColor(next.event))
                        .contentTransition(.opacity)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 6)
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text("\(standing.points)")
                            .foregroundStyle(.white.opacity(0.4))
                        Image(systemName: "arrow.right")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(.white.opacity(0.3))
                        Text("\(next.points)")
                            .foregroundStyle(.white)
                            .contentTransition(.numericText(value: Double(next.points)))
                        if let promoteAt = next.promoteAt {
                            Text("/ \(promoteAt)")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(.white.opacity(0.35))
                        }
                    }
                    .font(.system(size: 15, weight: .heavy).width(.expanded))
                    .monospacedDigit()
                    .fixedSize()
                }
                deltaBar(next)
            }
        }
        .padding(16)
        .background(color.opacity(0.07), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(color.opacity(0.35), lineWidth: 1))
        .animation(.spring(duration: 0.45, bounce: 0.2), value: won)
        .animation(.spring(duration: 0.45, bounce: 0.2), value: opponent)
        .animation(.spring(duration: 0.45, bounce: 0.2), value: onStreak)
        .animation(.spring(duration: 0.45, bounce: 0.2), value: count180)
        .animation(.spring(duration: 0.45, bounce: 0.2), value: checkout)
        .accessibilityElement(children: .combine)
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
