import SwiftUI

/// Stránka jedné ligy: odznak se září, tři úrovně jako dlaždice, stupně vítězů s fotkami a zbytek žebříčku.
/// Klepnutím na úroveň se žebříček zúží jen na ni.
struct RankedLeagueBoardView: View {
    var league: RankedLeague
    var standing: RankedStanding
    var players: Int?

    @ObservedObject private var account = DartiqoAccount.shared
    @State private var board: RankedLeaderboard?
    @State private var notice: String?
    @State private var division: Int?
    @State private var glow = false

    private var signedIn: Bool { account.user != nil }
    private var isMine: Bool { signedIn && standing.league == league }
    private var all: [RankedBoardPlayer] { board?.players ?? [] }
    private var shown: [RankedBoardPlayer] {
        guard let division else { return all }
        return all.filter { $0.division == division }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 26) {
                hero
                if !league.isTop { divisionTiles }
                routeCard
                if let notice { OnlineNotice(text: notice) }
                standings
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 30)
            .frame(maxWidth: 760, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .scrollIndicators(.hidden)
        .background(Color.black.ignoresSafeArea())
        .background(alignment: .top) {
            RadialGradient(colors: [league.style.mid.opacity(0.32), .clear], center: .top, startRadius: 10, endRadius: 420)
                .frame(height: 560)
                .ignoresSafeArea()
        }
        .navigationTitle(league.name)
        .navigationBarTitleDisplayMode(.inline)
        .task { await load() }
        .refreshable { await load() }
        .sensoryFeedback(.selection, trigger: division)
        .onAppear { glow = true }
    }

    // MARK: Hlavička

    private var hero: some View {
        let style = league.style
        return VStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(style.mid.opacity(0.45))
                    .frame(width: 150, height: 150)
                    .blur(radius: 46)
                    .scaleEffect(glow ? 1.08 : 0.9)
                    .animation(.easeInOut(duration: 2.6).repeatForever(autoreverses: true), value: glow)
                RankedBadge(league: league, division: isMine ? standing.division : nil, size: 128)
            }
            .frame(height: 160)
            VStack(spacing: 4) {
                Text(league.name)
                    .font(.system(size: 38, weight: .black).width(.expanded))
                    .kerning(-1)
                    .foregroundStyle(style.gradient)
                Text(league.tagline)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(.white.opacity(0.55))
            }
            HStack(spacing: 8) {
                statChip("person.2.fill", "\(players ?? all.count) \(playerWord(players ?? all.count))")
                if league.isTop {
                    statChip("infinity", "Bez stropu")
                } else {
                    statChip("flag.checkered", "Celá liga \(number(league.thresholds.reduce(0, +))) b.")
                }
                if let status { OnlinePill(text: status) }
            }
        }
        .frame(maxWidth: .infinity)
    }

    /// Kde je hráč vůči lize: tady, za ní, nebo před ní.
    private var status: String? {
        guard signedIn else { return nil }
        if standing.league == league { return "TVOJE LIGA" }
        return standing.league > league ? "MÁŠ ZA SEBOU" : nil
    }

    private func statChip(_ symbol: String, _ text: String) -> some View {
        Label(text, systemImage: symbol)
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(.white.opacity(0.7))
            .lineLimit(1)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(Color.white.opacity(0.07), in: Capsule())
            .fixedSize()
    }

    // MARK: Úrovně

    /// Tři úrovně od III po I. Klepnutí zúží žebříček, druhé klepnutí ukáže zase celou ligu.
    private var divisionTiles: some View {
        VStack(alignment: .leading, spacing: 12) {
            OnlineSectionHeader(title: "Úrovně", value: division.map { "Jen \(RankedRank.roman($0))" })
            HStack(spacing: 10) {
                ForEach([3, 2, 1], id: \.self) { tile($0) }
            }
        }
    }

    private func tile(_ value: Int) -> some View {
        let style = league.style
        let selected = division == value
        let mine = isMine && standing.division == value
        let limit = league.promoteAt(value) ?? 0
        let count = all.filter { $0.division == value }.count
        let progress = mine ? min(max(Double(standing.points) / Double(max(limit, 1)), 0), 1) : (isMine && (standing.division ?? 3) < value) || standing.league > league ? 1 : 0
        return Button {
            withAnimation(.spring(duration: 0.35, bounce: 0.25)) { division = selected ? nil : value }
        } label: {
            VStack(spacing: 8) {
                RankedBadge(league: league, division: value, size: 40)
                    .frame(width: 46, height: 50)
                    .scaleEffect(selected ? 1.08 : 1)
                VStack(spacing: 1) {
                    Text("\(number(limit)) b.")
                        .font(.system(size: 15, weight: .heavy).width(.expanded))
                        .foregroundStyle(.white)
                        .monospacedDigit()
                    Text("\(count) \(playerWord(count))")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.45))
                }
                Capsule()
                    .fill(Color.white.opacity(0.08))
                    .overlay(alignment: .leading) {
                        GeometryReader { proxy in
                            Capsule().fill(mine ? AnyShapeStyle(Theme.brand) : AnyShapeStyle(style.gradient))
                                .frame(width: proxy.size.width * progress)
                        }
                    }
                    .frame(height: 5)
                    .clipShape(Capsule())
            }
            .padding(.vertical, 12)
            .padding(.horizontal, 10)
            .frame(maxWidth: .infinity)
            .background(style.mid.opacity(selected ? 0.24 : 0.08), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(mine ? Theme.brand : style.light.opacity(selected ? 0.6 : 0.1), lineWidth: mine || selected ? 1.5 : 1)
            }
            .overlay(alignment: .topTrailing) {
                if mine {
                    OnlinePill(text: "TY").offset(x: -6, y: -8)
                }
            }
        }
        .buttonStyle(OnlinePressScale())
        .accessibilityLabel("\(RankedRank.title(league, value)), postup na \(limit) bodech, \(count) \(playerWord(count))")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    // MARK: Postup a sestup

    private var routeCard: some View {
        VStack(spacing: 0) {
            routeRow(
                symbol: "arrow.up.circle.fill",
                color: Theme.positive,
                badge: league.next,
                text: league.next.map { "Z úrovně I postoupíš do ligy \($0.name)." } ?? "Nejvyšší liga. Body nemají strop a určují pořadí nejlepších."
            )
            OnlineRowDivider(leading: 52)
            routeRow(
                symbol: "arrow.down.circle.fill",
                color: Color(red: 1, green: 0.36, blue: 0.36),
                badge: league == .bronze ? nil : league.previous,
                text: downText
            )
        }
        .padding(.horizontal, 14)
        .modifier(LobbyPanel())
    }

    private var downText: String {
        switch league {
        case .bronze: "Z Bronzu III se nesestupuje a prohra tu bere jen polovinu bodů."
        case .legend: "Pod nulou spadneš do Mistra I."
        default: "Když v úrovni III klesneš pod nulu, spadneš do \(genitive(league.previous ?? .bronze)) I."
        }
    }

    private func routeRow(symbol: String, color: Color, badge: RankedLeague?, text: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: symbol)
                .font(.system(size: 22, weight: .bold))
                .foregroundStyle(color)
                .frame(width: 28)
            Text(text)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(.white.opacity(0.75))
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 6)
            if let badge {
                RankedBadge(league: badge, size: 26)
                    .frame(width: 30, height: 32)
            }
        }
        .padding(.vertical, 12)
    }

    // MARK: Žebříček

    @ViewBuilder
    private var standings: some View {
        VStack(alignment: .leading, spacing: 14) {
            OnlineSectionHeader(title: division.map { "Žebříček · \(RankedRank.title(league, $0))" } ?? "Žebříček", value: board.map { _ in "\(shown.count) \(playerWord(shown.count))" })
            if board == nil {
                ProgressView()
                    .frame(maxWidth: .infinity)
                    .padding(30)
            } else if shown.isEmpty {
                Text(division == nil ? "V téhle lize zatím nikdo nehraje." : "V téhle úrovni teď nikdo není.")
                    .font(.system(size: 15))
                    .foregroundStyle(.white.opacity(0.5))
                    .frame(maxWidth: .infinity)
                    .padding(24)
                    .modifier(LobbyPanel())
            } else {
                podium(Array(shown.prefix(3)))
                if shown.count > 3 {
                    RankedBoardRows(league: league, players: Array(shown.dropFirst(3)))
                }
            }
        }
        .animation(.spring(duration: 0.4, bounce: 0.2), value: division)
    }

    /// Stupně vítězů: první uprostřed a nejvýš, druhý vlevo, třetí vpravo.
    private func podium(_ top: [RankedBoardPlayer]) -> some View {
        let order = [1, 0, 2].filter { $0 < top.count }
        return HStack(alignment: .bottom, spacing: 10) {
            ForEach(order, id: \.self) { index in
                step(top[index], place: index + 1)
                    .frame(maxWidth: .infinity)
            }
        }
        .padding(.top, 8)
    }

    private func step(_ player: RankedBoardPlayer, place: Int) -> some View {
        let medal = Self.medal(place)
        let style = league.style
        let avatar: CGFloat = place == 1 ? 76 : 60
        let height: CGFloat = place == 1 ? 96 : place == 2 ? 72 : 56
        return VStack(spacing: 8) {
            ZStack(alignment: .bottom) {
                RankedAvatar(name: player.name, photo: player.photo, you: player.you, league: league, size: avatar, ring: medal)
                    .shadow(color: medal.opacity(0.45), radius: place == 1 ? 14 : 8)
                Text("\(place)")
                    .font(.system(size: 12, weight: .black))
                    .foregroundStyle(.black)
                    .frame(width: 22, height: 22)
                    .background(medal, in: Circle())
                    .offset(y: 10)
            }
            .overlay(alignment: .top) {
                if place == 1 {
                    Image(systemName: "crown.fill")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(medal)
                        .offset(y: -22)
                }
            }
            .padding(.bottom, 8)
            VStack(spacing: 2) {
                HStack(spacing: 4) {
                    Text(firstName(player.name))
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    if player.you { OnlinePill(text: "TY") }
                }
                Text(player.division.map { RankedRank.title(league, $0) } ?? league.name)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.45))
            }
            ZStack(alignment: .top) {
                UnevenRoundedRectangle(topLeadingRadius: 14, topTrailingRadius: 14, style: .continuous)
                    .fill(LinearGradient(colors: [style.mid.opacity(place == 1 ? 0.55 : 0.35), style.dark.opacity(0.15)], startPoint: .top, endPoint: .bottom))
                    .overlay(alignment: .top) {
                        UnevenRoundedRectangle(topLeadingRadius: 14, topTrailingRadius: 14, style: .continuous)
                            .strokeBorder(medal.opacity(0.35), lineWidth: 1)
                    }
                VStack(spacing: 0) {
                    Text(number(player.points))
                        .font(.system(size: place == 1 ? 22 : 18, weight: .black).width(.expanded))
                        .foregroundStyle(.white)
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    Text("bodů · \(player.wins)V \(player.losses)P")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.5))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                .padding(.top, 10)
                .padding(.horizontal, 6)
            }
            .frame(height: height)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(place). \(player.name), \(player.points) bodů")
    }

    // MARK: Pomocné

    private static func medal(_ place: Int) -> Color {
        switch place {
        case 1: Color(hex: 0xFFD54A)
        case 2: Color(hex: 0xD5DDE6)
        default: Color(hex: 0xE09A62)
        }
    }

    /// „do Bronzu I“, „do Mistra I“.
    private func genitive(_ league: RankedLeague) -> String {
        switch league {
        case .bronze: "Bronzu"
        case .silver: "Stříbra"
        case .gold: "Zlata"
        case .platinum: "Platiny"
        case .diamond: "Diamantu"
        case .master, .legend: "Mistra"
        }
    }

    private func firstName(_ name: String) -> String {
        let parts = name.split(separator: " ")
        guard parts.count > 1, let last = parts.last?.first else { return name }
        return "\(parts[0]) \(last)."
    }

    private func number(_ value: Int) -> String {
        value.formatted(.number.locale(Locale(identifier: "cs_CZ")))
    }

    private func playerWord(_ count: Int) -> String {
        count == 1 ? "hráč" : (2...4).contains(count) ? "hráči" : "hráčů"
    }

    private func load() async {
        guard let api = account.api, signedIn else {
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
}
