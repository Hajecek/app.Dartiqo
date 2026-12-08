import SwiftUI

/// Celkový žebříček sezóny: všichni hráči od Legendy až po Bronz v jednom seznamu.
/// Hráči se načítají po stránkách podle toho, kam hráč doscrolluje. Lišta dole
/// přeskočí na začátek ligy nebo na vlastní pozici a ukazuje, ve které lize se právě je.
struct RankedOverallBoardView: View {
    @ObservedObject private var account = DartiqoAccount.shared
    @State private var meta: RankedOverallPage?
    @State private var players: [Int: RankedOverallPlayer] = [:]
    @State private var loading: Set<Int> = []
    @State private var notice: String?
    /// Nejvyšší viditelná pozice. Z ní se pozná aktuální liga.
    @State private var topPosition: Int?

    private static let pageSize = 50
    private static let rowHeight: CGFloat = 60

    private var leagues: [RankedOverallPage.League] { meta?.leagues ?? [] }
    private var filled: [RankedOverallPage.League] { leagues.filter { $0.players > 0 } }

    /// Liga, kterou má hráč právě na obrazovce.
    private var currentTier: Int? {
        guard let topPosition else { return filled.first?.tier }
        return filled.first { $0.positions.contains(topPosition) }?.tier ?? filled.first?.tier
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 26) {
                hero
                if let notice {
                    OnlineNotice(text: notice)
                }
                if meta == nil, notice == nil {
                    ProgressView()
                        .frame(maxWidth: .infinity)
                        .padding(30)
                } else if meta?.total == 0 {
                    Text("V sezóně zatím nikdo nehrál. Odehraj zápas a budeš první.")
                        .font(.system(size: 15))
                        .foregroundStyle(.white.opacity(0.5))
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)
                        .padding(24)
                        .modifier(LobbyPanel())
                }
                LazyVStack(spacing: 0) {
                    ForEach(filled) { league in
                        ForEach(league.positions, id: \.self) { position in
                            VStack(spacing: 0) {
                                if position == league.start {
                                    leagueHeader(league)
                                }
                                row(position, in: league)
                            }
                            .id(position)
                            .onAppear { request(position) }
                        }
                    }
                }
                .scrollTargetLayout()
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 24)
            .frame(maxWidth: 760, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .scrollIndicators(.hidden)
        .scrollPosition(id: $topPosition, anchor: .top)
        .background(Color.black.ignoresSafeArea())
        .background {
            RadialGradient(
                colors: [(RankedLeague(tier: currentTier ?? RankedLeague.legend.rawValue)).style.mid.opacity(0.2), .clear],
                center: .top, startRadius: 10, endRadius: 420
            )
            .ignoresSafeArea()
            .animation(.smooth(duration: 0.5), value: currentTier)
        }
        .safeAreaInset(edge: .bottom) {
            if !filled.isEmpty { jumpBar }
        }
        .sensoryFeedback(.selection, trigger: currentTier)
        .navigationTitle("Celkový žebříček")
        .navigationBarTitleDisplayMode(.inline)
        .task { await reload() }
        .refreshable { await reload() }
    }

    // MARK: Hlavička a stupně vítězů

    private var hero: some View {
        VStack(spacing: 14) {
            VStack(spacing: 4) {
                Text(meta?.season.name.uppercased() ?? "SEZÓNA")
                    .font(.system(size: 12, weight: .heavy))
                    .kerning(1.4)
                    .foregroundStyle(Theme.brand)
                Text("Celkové pořadí")
                    .font(.system(size: 30, weight: .black).width(.expanded))
                    .foregroundStyle(.white)
                Text(subtitle)
                    .font(.system(size: 14))
                    .foregroundStyle(.white.opacity(0.5))
                    .multilineTextAlignment(.center)
            }
            if (meta?.total ?? 0) > 0 {
                podium
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var subtitle: String {
        guard let meta else { return "Všechny ligy od Legendy po Bronz" }
        var line = "\(meta.total) \(playerWord(meta.total)) od Legendy po Bronz"
        if let you = meta.you { line += " · ty jsi \(you)." }
        return line
    }

    /// První tři celkově: vítěz uprostřed a nejvýš.
    private var podium: some View {
        HStack(alignment: .bottom, spacing: 10) {
            podiumPlace(2, height: 74)
            podiumPlace(1, height: 100)
            podiumPlace(3, height: 58)
        }
        .frame(maxWidth: 420)
    }

    private func podiumPlace(_ position: Int, height: CGFloat) -> some View {
        let player = players[position]
        let medal = Self.medal(position) ?? .white
        return VStack(spacing: 8) {
            if let player {
                RankedBadge(league: player.league, division: player.division, size: position == 1 ? 40 : 32)
                    .frame(height: position == 1 ? 58 : 48)
                Text(player.name)
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Text("\(player.points) b.")
                    .font(.system(size: 12, weight: .semibold))
                    .monospacedDigit()
                    .foregroundStyle(.white.opacity(0.55))
            } else if position <= (meta?.total ?? 0) {
                ProgressView().frame(height: 80)
            } else {
                Text("—")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(.white.opacity(0.25))
                    .frame(height: 80)
            }
            Text("\(position)")
                .font(.system(size: 26, weight: .black).width(.expanded))
                .foregroundStyle(medal)
                .frame(maxWidth: .infinity)
                .frame(height: height)
                .background(
                    LinearGradient(colors: [medal.opacity(0.32), medal.opacity(0.06)], startPoint: .top, endPoint: .bottom),
                    in: UnevenRoundedRectangle(topLeadingRadius: 14, topTrailingRadius: 14, style: .continuous)
                )
                .overlay(alignment: .top) {
                    Rectangle().fill(medal.opacity(0.7)).frame(height: 2)
                        .clipShape(UnevenRoundedRectangle(topLeadingRadius: 14, topTrailingRadius: 14, style: .continuous))
                }
        }
        .frame(maxWidth: .infinity)
        .overlay(alignment: .topTrailing) {
            if player?.you == true { OnlinePill(text: "TY") }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(player.map { "\(position). místo, \($0.name), \($0.title), \($0.points) bodů" } ?? "\(position). místo")
        .onTapGesture { if player != nil { jump(to: position) } }
    }

    // MARK: Seznam

    private func leagueHeader(_ league: RankedOverallPage.League) -> some View {
        let style = league.league.style
        return HStack(spacing: 12) {
            RankedBadge(league: league.league, size: 30)
                .frame(width: 42, height: 42)
            VStack(alignment: .leading, spacing: 2) {
                Text(league.name)
                    .font(.system(size: 20, weight: .black).width(.expanded))
                    .foregroundStyle(style.gradient)
                Text("\(league.players) \(playerWord(league.players)) · \(rangeText(league))")
                    .font(.system(size: 12, weight: .semibold))
                    .monospacedDigit()
                    .foregroundStyle(.white.opacity(0.45))
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 4)
        .padding(.top, league.start == filled.first?.start ? 0 : 26)
        .padding(.bottom, 12)
        .accessibilityAddTraits(.isHeader)
    }

    private func rangeText(_ league: RankedOverallPage.League) -> String {
        league.players == 1 ? "\(league.start). místo" : "\(league.start).–\(league.start + league.players - 1). místo"
    }

    @ViewBuilder
    private func row(_ position: Int, in league: RankedOverallPage.League) -> some View {
        let first = position == league.start
        let last = position == league.positions.upperBound - 1
        let shape = UnevenRoundedRectangle(
            topLeadingRadius: first ? 22 : 0, bottomLeadingRadius: last ? 22 : 0,
            bottomTrailingRadius: last ? 22 : 0, topTrailingRadius: first ? 22 : 0,
            style: .continuous
        )
        let player = players[position]
        VStack(spacing: 0) {
            Group {
                if let player {
                    playerRow(player)
                } else {
                    placeholderRow(position)
                }
            }
            .frame(height: Self.rowHeight)
            .padding(.horizontal, 14)
            .background(player?.you == true ? league.league.style.mid.opacity(0.16) : .clear)
            if !last { OnlineRowDivider(leading: 54) }
        }
        .background(Color(white: 0.085), in: shape)
        .clipShape(shape)
        .overlay(shape.strokeBorder(player?.you == true ? league.league.style.mid.opacity(0.8) : .clear, lineWidth: 1.5))
    }

    private func playerRow(_ player: RankedOverallPlayer) -> some View {
        let style = player.league.style
        return HStack(spacing: 12) {
            Text("\(player.position)")
                .font(.system(size: player.position >= 1000 ? 12 : 15, weight: .heavy))
                .monospacedDigit()
                .foregroundStyle(Self.medal(player.position) ?? .white.opacity(0.5))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .frame(width: 30)
            Text(initials(player.name))
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 36, height: 36)
                .background(style.mid.opacity(0.35), in: Circle())
                .overlay(Circle().strokeBorder(style.light.opacity(0.35), lineWidth: 1))
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(player.name)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    if player.you { OnlinePill(text: "TY") }
                }
                Text("\(player.title) · \(player.wins)V · \(player.losses)P")
                    .font(.system(size: 12))
                    .foregroundStyle(.white.opacity(0.45))
                    .lineLimit(1)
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
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(player.position). \(player.name)\(player.you ? ", ty" : ""), \(player.title), \(player.points) bodů")
    }

    /// Řádek, který se teprve načítá. Má stejnou výšku, ať skok na pozici sedí.
    private func placeholderRow(_ position: Int) -> some View {
        HStack(spacing: 12) {
            Text("\(position)")
                .font(.system(size: position >= 1000 ? 12 : 15, weight: .heavy))
                .monospacedDigit()
                .foregroundStyle(.white.opacity(0.25))
                .frame(width: 30)
            Circle().fill(.white.opacity(0.06)).frame(width: 36, height: 36)
            VStack(alignment: .leading, spacing: 6) {
                Capsule().fill(.white.opacity(0.08)).frame(width: 120, height: 10)
                Capsule().fill(.white.opacity(0.05)).frame(width: 80, height: 8)
            }
            Spacer()
        }
        .accessibilityHidden(true)
    }

    // MARK: Lišta lig

    /// Ligy od Legendy po Bronz. Klepnutím skočí na začátek ligy, „Já“ na vlastní pozici.
    private var jumpBar: some View {
        GlassEffectContainer(spacing: 10) {
            HStack(spacing: 10) {
                HStack(spacing: 2) {
                    ForEach(leagues) { league in
                        let active = league.tier == currentTier
                        Button {
                            jump(to: league.start)
                        } label: {
                            RankedBadge(league: league.league, size: active ? 22 : 18, locked: league.players == 0)
                                .frame(width: 34, height: 40)
                                .opacity(active || league.players == 0 ? 1 : 0.7)
                                .animation(.smooth(duration: 0.25), value: active)
                        }
                        .buttonStyle(.plain)
                        .disabled(league.players == 0)
                        .accessibilityLabel(league.name)
                        .accessibilityValue("\(league.players) \(playerWord(league.players))")
                        .accessibilityAddTraits(active ? .isSelected : [])
                    }
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .glassEffect(.regular.interactive(), in: Capsule())

                if let you = meta?.you {
                    Button {
                        jump(to: you)
                    } label: {
                        Text("\(Image(systemName: "person.fill")) Já")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(.black)
                            .padding(.horizontal, 14)
                            .frame(height: 48)
                    }
                    .buttonStyle(.plain)
                    .glassEffect(.regular.tint(Theme.brand).interactive(), in: Capsule())
                    .accessibilityLabel("Moje pozice")
                    .accessibilityValue("\(you). místo")
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 6)
    }

    // MARK: Data

    private func jump(to position: Int) {
        request(position)
        withAnimation(.smooth(duration: 0.45)) { topPosition = position }
    }

    private func reload() async {
        guard let api = account.api, account.user != nil else {
            notice = "Žebříček uvidíš po přihlášení k účtu Dartiqo."
            return
        }
        do {
            let page = try await api.rankedOverall(offset: 0, limit: Self.pageSize)
            withAnimation(.smooth) {
                meta = page
                players = Dictionary(uniqueKeysWithValues: page.players.map { ($0.position, $0) })
            }
            loading = []
            notice = nil
            // Načte rovnou i stránku s vlastní pozicí, ať tlačítko „Já“ skočí na hotový řádek.
            if let you = page.you { request(you) }
        } catch {
            notice = error.localizedDescription
        }
    }

    /// Načte stránku, ve které leží pozice, pokud už není načtená nebo se nenačítá.
    private func request(_ position: Int) {
        guard meta != nil, players[position] == nil else { return }
        let page = (position - 1) / Self.pageSize
        guard !loading.contains(page), let api = account.api else { return }
        loading.insert(page)
        Task {
            do {
                let result = try await api.rankedOverall(offset: page * Self.pageSize, limit: Self.pageSize)
                for player in result.players { players[player.position] = player }
                // Pořadí se mezitím mohlo změnit, počty lig se drží té poslední stránky.
                if result.total != meta?.total || result.leagues != meta?.leagues {
                    meta?.leagues = result.leagues
                    meta?.total = result.total
                }
                if result.you != meta?.you { meta?.you = result.you }
            } catch {
                notice = error.localizedDescription
            }
            loading.remove(page)
        }
    }

    // MARK: Pomocné

    /// Zlato, stříbro a bronz pro první tři místa.
    private static func medal(_ position: Int) -> Color? {
        switch position {
        case 1: Color(hex: 0xFFD54A)
        case 2: Color(hex: 0xD5DDE6)
        case 3: Color(hex: 0xE09A62)
        default: nil
        }
    }

    private func playerWord(_ count: Int) -> String {
        count == 1 ? "hráč" : (2...4).contains(count) ? "hráči" : "hráčů"
    }

    private func initials(_ name: String) -> String {
        name.split(separator: " ").prefix(2).compactMap(\.first).map(String.init).joined().uppercased()
    }
}
