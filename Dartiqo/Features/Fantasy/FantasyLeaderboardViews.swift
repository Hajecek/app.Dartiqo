import SwiftUI

// MARK: - Společné prvky

/// Řádek pořadí: místo, znak, název s posunem a body. Můj klub je na ploše v barvě klubu.
struct FantasyStandingRow: View {
    var entry: FantasyLeaderboard.Entry
    var mine: Bool
    @EnvironmentObject private var store: FantasyStore

    var body: some View {
        let ink: Color = mine ? FantasyStyle.ink(on: store.clubColor) : .white
        HStack(spacing: 12) {
            Text("\(entry.rank)")
                .font(.system(size: entry.rank > 9_999 ? 11 : (entry.rank > 999 ? 13 : 15), weight: .heavy).width(.expanded))
                .monospacedDigit()
                .lineLimit(1)
                .fixedSize()
                .opacity(mine ? 1 : 0.6)
                .frame(width: 42)
            FantasyEmblemBadge(code: entry.club.emblem, primary: mine ? ink : FantasyStyle.color(hex: entry.club.primaryColor),
                               secondary: mine ? store.clubColor : FantasyStyle.color(hex: entry.club.secondaryColor), size: 34, logo: entry.club.logo)
            VStack(alignment: .leading, spacing: 1) {
                Text(entry.club.name).font(.subheadline.weight(.bold)).lineLimit(1).minimumScaleFactor(0.8)
                if let last = entry.lastGameweekPoints {
                    Text("poslední kolo \(FantasyText.points(last))").font(.caption).opacity(0.6).lineLimit(1)
                }
            }
            .layoutPriority(1)
            Spacer(minLength: 0)
            FantasyMoveArrow(value: entry.movement, ink: mine ? ink : nil)
            Text(FantasyText.points(entry.points))
                .font(.system(size: 16, weight: .heavy).width(.expanded))
                .lineLimit(1)
                .fixedSize()
        }
        .foregroundStyle(ink)
        .padding(.leading, 6)
        .padding(.trailing, 14)
        .padding(.vertical, 9)
        .background(mine ? store.clubColor : .clear, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

/// Posun v pořadí; na barevné ploše v barvě písma, jinak zeleně a červeně.
struct FantasyMoveArrow: View {
    var value: Int?
    var ink: Color?

    var body: some View {
        if let m = value, m != 0 {
            HStack(spacing: 2) {
                Image(systemName: m > 0 ? "arrowtriangle.up.fill" : "arrowtriangle.down.fill").font(.system(size: 8))
                Text("\(abs(m))").monospacedDigit()
            }
            .font(.caption.weight(.bold))
            .foregroundStyle(ink ?? (m > 0 ? Theme.positive : .red))
            .fixedSize()
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(m > 0 ? "posun o \(m) nahoru" : "posun o \(-m) dolů")
        }
    }
}

extension FantasyLeaderboard {
    static let pageSize = 50
    /// Stránka, na které klub s tímto místem leží (při shodě bodů může být až na další).
    static func page(of rank: Int) -> Int { (max(rank, 1) - 1) / pageSize + 1 }
}

// MARK: - Karta v Ligách

/// Globální žebříček v záložce Ligy: moje místo na ploše v barvě klubu, pod ním vedoucí klub a soupeři kolem mě.
struct FantasyGlobalCard: View {
    @EnvironmentObject private var store: FantasyStore
    /// Vedoucí klub a kluby těsně kolem mě.
    var board: FantasyLeaderboard?
    var around: [FantasyLeaderboard.Entry]
    var failed: Bool

    var body: some View {
        let color = store.clubColor
        let ink = FantasyStyle.ink(on: color)
        VStack(spacing: 0) {
            header(ink: ink)
                .foregroundStyle(ink)
                .padding(18)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background { rings(ink: ink, color: color) }
                .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
            if !rows.isEmpty {
                VStack(spacing: 0) {
                    ForEach(Array(rows.enumerated()), id: \.element.id) { i, e in
                        if i > 0, e.rank > rows[i - 1].rank + 1 {
                            Image(systemName: "ellipsis").font(.caption.weight(.bold)).foregroundStyle(.tertiary)
                                .frame(width: 42, height: 14).padding(.leading, 6)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .accessibilityHidden(true)
                        }
                        FantasyStandingRow(entry: e, mine: e.club.id == store.club?.id)
                    }
                }
                .padding(6)
            }
            HStack {
                Text(failed ? "Nepodařilo se načíst, zkusit znovu" : "Celý žebříček")
                Spacer()
                Image(systemName: "chevron.right").font(.footnote.weight(.heavy)).foregroundStyle(.secondary)
            }
            .font(.subheadline.weight(.bold))
            .foregroundStyle(.white)
            .padding(.horizontal, 18)
            .padding(.top, rows.isEmpty ? 14 : 6)
            .padding(.bottom, 16)
        }
        .background(FantasyStyle.surface, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
        .contentShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
    }

    private var rows: [FantasyLeaderboard.Entry] {
        guard let first = board?.entries.first else { return [] }
        if around.isEmpty { return Array(board?.entries.prefix(3) ?? []) }
        return around.contains { $0.id == first.id } ? around : [first] + around
    }

    private func header(ink: Color) -> some View {
        let me = board?.me
        let total = board?.total ?? 0
        return VStack(alignment: .leading, spacing: 0) {
            Text("GLOBÁLNÍ ŽEBŘÍČEK").font(.caption2.weight(.heavy)).kerning(1.4).opacity(0.62)
            HStack(alignment: .lastTextBaseline, spacing: 10) {
                Text((me?.rank ?? store.club?.season?.globalRank).map { "\($0)." } ?? "—")
                    .font(FantasyStyle.display(54)).kerning(-2.5)
                    .contentTransition(.numericText())
                FantasyMoveArrow(value: me?.movement, ink: ink)
                Spacer(minLength: 4)
                if let me {
                    Text("\(FantasyText.points(me.points)) b.").font(FantasyStyle.display(22)).kerning(-0.6)
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            Text(subtitle(me: me, total: total)).font(.footnote.weight(.semibold)).opacity(0.7)
        }
    }

    private func subtitle(me: FantasyLeaderboard.Entry?, total: Int) -> String {
        guard board != nil else { return failed ? "Žebříček se nenačetl" : "Načítám pořadí" }
        guard total > 0 else { return "Pořadí vznikne po prvním vyhodnoceném kole" }
        guard let me else { return "\(total.formatted()) klubů · ty se přidáš po svém prvním kole" }
        let place = "z \(total.formatted()) klubů"
        if me.rank == 1 { return place + " · vedeš" }
        // Kolik chybí na nejbližší klub přede mnou
        if let next = around.last(where: { $0.points > me.points }) {
            return place + " · na \(next.rank). místo chybí \(FantasyText.points(next.points - me.points)) b."
        }
        return place
    }

    private func rings(ink: Color, color: Color) -> some View {
        ZStack {
            color
            GeometryReader { geo in
                ForEach(0..<4, id: \.self) { i in
                    let d = geo.size.height * (0.5 + CGFloat(i) * 0.45)
                    Circle().strokeBorder(ink.opacity(0.07), lineWidth: i % 2 == 0 ? 14 : 2)
                        .frame(width: d, height: d)
                        .position(x: geo.size.width - 34, y: geo.size.height * 0.42)
                }
            }
        }
        .accessibilityHidden(true)
    }
}

// MARK: - Celý žebříček

/// Celý žebříček sezóny, posledního kola, měsíce a země. Další místa se načítají při posouvání;
/// dokud můj řádek není vidět, drží se dole a klepnutím na něj skočí.
struct FantasyLeaderboardScreen: View {
    enum Scope: String, CaseIterable {
        case season = "SEASON", gameweek = "GAMEWEEK", month = "MONTH", country = "COUNTRY", position = "POSITION"
        var name: String {
            switch self {
            case .season: "Sezóna"
            case .gameweek: "Kolo"
            case .month: "Měsíc"
            case .country: "Země"
            case .position: "Pozice"
            }
        }
    }

    @EnvironmentObject private var store: FantasyStore
    @EnvironmentObject private var appStore: AppStore
    @State private var scope: Scope = .season
    /// Speciální žebříček: pozice, nebo MASTERMIND (body navíc díky dobře zvoleným pozicím).
    @State private var board = FantasyPosition.captain.rawValue
    @State private var entries: [FantasyLeaderboard.Entry] = []
    @State private var me: FantasyLeaderboard.Entry?
    @State private var total = 0
    /// Načtené stránky: od první po poslední (po skoku na mé místo nemusí začínat jedničkou).
    @State private var pages: ClosedRange<Int>?
    @State private var loading = false
    @State private var failed = false
    @State private var rowVisible = false
    @State private var podiumVisible = false

    private static let podiumID = "podium"

    /// Stupně vítězů jsou vidět jen u seznamu od prvního místa.
    private var showsPodium: Bool { pages?.lowerBound == 1 && entries.count >= 3 }
    private var onPodium: Bool { showsPodium && entries.prefix(3).contains { $0.id == me?.id } }
    private var meVisible: Bool { onPodium ? podiumVisible : rowVisible }

    /// Poslední kolo, které se hraje nebo už skončilo.
    private var lastRound: FantasyGameweek? {
        store.gameweeks.filter { ["IN_PROGRESS", "VERIFYING", "COMPLETED"].contains($0.status) }.max { $0.sequence < $1.sequence }
    }

    private var scopes: [Scope] { Scope.allCases.filter { ($0 != .country || store.club?.country != nil) && ($0 != .position || store.isTactical) } }

    private var key: String {
        switch scope {
        case .season: ""
        case .gameweek: String(lastRound?.id ?? 0)
        case .month: lastRound?.month ?? String(Date().formatted(.iso8601.year().month()))
        case .country: store.club?.country ?? ""
        case .position: board
        }
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 0) {
                    Picker("Žebříček", selection: $scope) {
                        ForEach(scopes, id: \.self) { Text($0.name).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    if scope == .position {
                        FantasyChipPicker(options: FantasyPosition.allCases.map(\.rawValue) + ["MASTERMIND"], selection: $board, tint: FantasyStyle.categoryColor(board)) { Self.boardName($0) }
                            .padding(.bottom, 6)
                    }
                    Text(caption).font(.footnote).foregroundStyle(.secondary).padding(.bottom, 6)
                    content
                }
                .padding(.bottom, 24)
                .frame(maxWidth: 700)
                .frame(maxWidth: .infinity)
            }
            .scrollIndicators(.hidden)
            .islandRefresh(fill: false) { await load(page: 1, reset: true) }
            .safeAreaInset(edge: .bottom) {
                if let me, !meVisible {
                    Button { jump(proxy, to: me) } label: {
                        FantasyStandingRow(entry: me, mine: true)
                            .shadow(color: .black.opacity(0.5), radius: 14, y: 6)
                    }
                    .buttonStyle(FantasyPressStyle())
                    .accessibilityHint("Přejde na tvoje místo v žebříčku")
                    .padding(.horizontal, 16)
                    .padding(.bottom, 8)
                    .frame(maxWidth: 700)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .animation(.snappy, value: meVisible)
        }
        .background(FantasyBackdrop(color: store.clubColor))
        .navigationTitle("Globální žebříček")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .task(id: scope == .position ? board : scope.rawValue) { await load(page: 1, reset: true) }
    }

    private static func boardName(_ code: String) -> String {
        switch code {
        case "CAPTAIN": "Best Captain"
        case "POWER": "Power King"
        case "FINISHER": "Finishing Master"
        case "SNIPER": "Sniper Elite"
        case "WARRIOR": "Warrior Champion"
        default: "Tactical Mastermind"
        }
    }

    private var caption: String {
        let count = total > 0 ? " · \(total.formatted()) klubů" : ""
        switch scope {
        case .season: return (store.club?.season?.name ?? "Celá sezóna") + count
        case .gameweek: return (lastRound?.name ?? "Zatím žádné kolo") + count
        case .month:
            let date = FantasyText.date(key + "-01")
            return (date?.formatted(.dateTime.month(.wide).year()) ?? key) + count
        case .country:
            let code = store.club?.country ?? ""
            return (Locale.current.localizedString(forRegionCode: code) ?? code) + count
        case .position:
            return (board == "MASTERMIND" ? "Body navíc díky pozicím" : "Body hráčů na pozici \(FantasySlot.name(board))") + count
        }
    }

    @ViewBuilder private var content: some View {
        let fromTop = pages?.lowerBound == 1
        if entries.isEmpty {
            if loading || pages == nil && !failed {
                FantasySkeleton(height: 420).padding(.top, 8)
            } else if failed {
                FantasyPlaceholder(symbol: "wifi.exclamationmark", title: "Nepodařilo se načíst", text: "Zkontroluj připojení a zkus to znovu.", tint: .orange)
                Button("Zkusit znovu") { Task { await load(page: 1, reset: true) } }.buttonStyle(.glass)
            } else {
                FantasyPlaceholder(symbol: "list.number", title: "Žebříček je zatím prázdný", text: "Pořadí vznikne po prvním vyhodnoceném kole.")
            }
        } else {
            if showsPodium {
                FantasyPodium(entries: Array(entries.prefix(3)), myClub: store.club?.id)
                    .padding(.horizontal, 16)
                    .padding(.top, 10)
                    .id(Self.podiumID)
                    .onScrollVisibilityChange(threshold: 0.3) { podiumVisible = $0 }
                    .onDisappear { podiumVisible = false }
            } else if !fromTop {
                HStack(spacing: 10) {
                    Button("Od prvního místa", systemImage: "arrow.up.to.line") { Task { await load(page: 1, reset: true) } }
                    Button("Vyšší místa", systemImage: "chevron.up") { Task { await load(page: (pages?.lowerBound ?? 2) - 1) } }
                }
                .font(.subheadline.weight(.semibold))
                .buttonStyle(.glass)
                .disabled(loading)
                .padding(.vertical, 8)
            }
            ForEach(showsPodium ? Array(entries.dropFirst(3)) : entries) { e in
                let mine = e.id == store.club?.id
                FantasyStandingRow(entry: e, mine: mine)
                    .padding(.horizontal, 16)
                    .id(e.id)
                    .onAppear {
                        if e.id == entries.last?.id { Task { await more() } }
                    }
                    .onScrollVisibilityChange(threshold: 0.6) { if mine { rowVisible = $0 } }
                    .onDisappear { if mine { rowVisible = false } }
            }
            if failed {
                Button("Načíst další místa") { Task { await more() } }.buttonStyle(.glass).padding(.top, 12)
            } else if hasMore {
                ProgressView().padding(.vertical, 18)
            } else {
                Text("Při shodě bodů rozhoduje víc bodů bez taktických karet, potom méně placených přestupů.")
                    .font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center).padding(24)
            }
        }
    }

    private var hasMore: Bool { (pages?.upperBound ?? 0) * FantasyLeaderboard.pageSize < total }

    private func more() async {
        guard hasMore, let last = pages?.upperBound else { return }
        await load(page: last + 1)
    }

    /// Načte stránku a připojí ji k načteným; `reset` začne seznam znovu od ní.
    private func load(page: Int, reset: Bool = false) async {
        guard let backend = store.backend, reset || !loading, page >= 1 else { return }
        let asked = scope, askedKey = key
        loading = true
        failed = false
        defer { if asked == scope, askedKey == key { loading = false } }
        do {
            let b = try await backend.leaderboard(scope: asked.rawValue, key: askedKey, page: page)
            guard asked == scope, askedKey == key, !Task.isCancelled else { return }
            me = b.me
            total = b.total
            if reset || pages == nil {
                entries = b.entries
                pages = page...page
            } else if let p = pages {
                // Pořadí se mohlo mezi stránkami přepočítat: klub se nesmí objevit dvakrát
                let known = Set(entries.map(\.id))
                let fresh = b.entries.filter { !known.contains($0.id) }
                entries = page < p.lowerBound ? fresh + entries : entries + fresh
                pages = min(page, p.lowerBound)...max(page, p.upperBound)
            }
        } catch {
            guard asked == scope, askedKey == key, !Task.isCancelled else { return }
            if reset { entries = []; pages = nil; me = nil; total = 0 }
            failed = true
        }
    }

    /// Skočí na můj řádek; když ještě není načtený, začne seznam stránkou, na které je.
    private func jump(_ proxy: ScrollViewProxy, to me: FantasyLeaderboard.Entry) {
        appStore.tapHaptic(.light)
        Task {
            if !entries.contains(where: { $0.id == me.id }) {
                let page = FantasyLeaderboard.page(of: me.rank)
                await load(page: page, reset: true)
                // Při shodě bodů může být můj řádek až na další stránce
                if !entries.contains(where: { $0.id == me.id }) { await load(page: page + 1) }
                try? await Task.sleep(for: .milliseconds(80))
            }
            withAnimation(.smooth(duration: 0.4)) {
                if onPodium { proxy.scrollTo(Self.podiumID, anchor: .center) } else { proxy.scrollTo(me.id, anchor: .center) }
            }
        }
    }
}

/// Stupně vítězů: první uprostřed a nejvýš.
private struct FantasyPodium: View {
    var entries: [FantasyLeaderboard.Entry]
    var myClub: Int?

    var body: some View {
        HStack(alignment: .bottom, spacing: 8) {
            step(entries[1], height: 74, medal: Color(white: 0.78))
            step(entries[0], height: 104, medal: Color(red: 1, green: 0.8, blue: 0.25))
            step(entries[2], height: 56, medal: Color(red: 0.85, green: 0.55, blue: 0.32))
        }
        .padding(.bottom, 12)
    }

    private func step(_ e: FantasyLeaderboard.Entry, height: CGFloat, medal: Color) -> some View {
        VStack(spacing: 6) {
            FantasyEmblemBadge(code: e.club.emblem, primary: FantasyStyle.color(hex: e.club.primaryColor),
                               secondary: FantasyStyle.color(hex: e.club.secondaryColor), size: height > 100 ? 64 : 50, logo: e.club.logo)
            Text(e.id == myClub ? "Ty" : e.club.name)
                .font(.footnote.weight(.bold)).foregroundStyle(.white)
                .multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.8)
            Text("\(FantasyText.points(e.points)) b.").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
            Text("\(e.rank)")
                .font(FantasyStyle.display(height > 100 ? 40 : 28))
                .foregroundStyle(.black.opacity(0.8))
                .frame(maxWidth: .infinity)
                .frame(height: height)
                .background(medal.gradient, in: UnevenRoundedRectangle(topLeadingRadius: 18, bottomLeadingRadius: 8, bottomTrailingRadius: 8, topTrailingRadius: 18, style: .continuous))
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(e.rank). místo, \(e.club.name), \(FantasyText.points(e.points)) bodů")
    }
}
