import SwiftUI

/// Tvůj hráč: statistiky, dovednosti, trofeje a rivalové.
struct CareerProfileView: View {
    @EnvironmentObject private var store: CareerStore
    @State private var achievements: [CareerAchievement] = []
    @State private var rivals: [CareerHistory.Rival] = []
    /// Poslední dohrané zápasy tvého hráče, nil = ještě se načítají.
    @State private var samples: [CareerMatchSample]?

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                if let s = store.state, let p = s.player {
                    hero(s, p)
                    CareerSkillsCard(attributes: p.attributes, samples: samples)
                    trophies
                    rivalsSection
                } else {
                    ProgressView().padding(.top, 160)
                }
            }
            .frame(maxWidth: .infinity)
            .readableWidth()
            .padding(.horizontal, 16)
            .padding(.bottom, 24)
            // Barva značky jede se scrollem jako na domovské obrazovce.
            .background(alignment: .top) {
                HomeHeroBackground()
                    .offset(y: -HomeHeroBackground.overhang)
            }
        }
        .scrollIndicators(.hidden)
        // Obnova jako na domovské obrazovce: kapka z ostrůvku.
        .islandRefresh { await store.reload(); await load() }
        .background(Color.black)
        .toolbarBackground(.hidden, for: .navigationBar)
        .task(id: store.revision) { await load() }
    }

    // MARK: Hlavička

    private func hero(_ s: CareerState, _ p: CareerState.Player) -> some View {
        let a = p.attributes
        return VStack(spacing: 0) {
            ZStack {
                HomeDots()
                    .frame(height: 230)
                    .mask(
                        RadialGradient(colors: [.black, .black.opacity(0.6), .clear], center: .center, startRadius: 20, endRadius: 210)
                    )
                VStack(spacing: 10) {
                    CareerAvatar(name: "\(p.firstName) \(p.lastName)", isUser: true, size: 104)
                        .shadow(color: .black.opacity(0.35), radius: 12, y: 6)
                    VStack(spacing: 2) {
                        Text(verbatim: "\(p.firstName) \(p.lastName)".uppercased())
                            .font(.system(size: 30, weight: .black).width(.expanded))
                            .kerning(-1)
                            .lineLimit(1)
                            .minimumScaleFactor(0.5)
                            .foregroundStyle(ProfileChrome.gradient)
                            .shadow(color: .black.opacity(0.45), radius: 8, y: 4)
                        if let nick = p.nickname, !nick.isEmpty {
                            Text(verbatim: "„\(nick)“")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(Theme.brand)
                        }
                    }
                    .padding(.horizontal, 8)
                    Text(verbatim: [[CareerText.flag(p.country), CareerText.countryName(p.country)].compactMap { $0 }.joined(separator: " "),
                                    p.age.map { "\($0) let" }].compactMap { $0 }.joined(separator: "  ·  "))
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.75))
                    statusBadge(s, p)
                }
                .padding(.vertical, 14)
            }

            // Skleněný panel jako na domovské obrazovce: průměr velký, vpravo prvních 9 a checkout s ukazateli.
            HStack(spacing: 18) {
                VStack(alignment: .leading, spacing: 2) {
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text("Ø")
                            .font(.system(size: 20, weight: .bold))
                            .foregroundStyle(Theme.brand)
                        Text(String(format: "%.1f", a.threeDartAverage))
                            .font(.system(size: 40, weight: .black).width(.expanded))
                            .kerning(-1.2)
                            .monospacedDigit()
                            .foregroundStyle(.white)
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)
                    }
                    panelLabel("PRŮMĚR")
                }
                .layoutPriority(1)
                panelDivider
                VStack(spacing: 12) {
                    panelMeter("PRVNÍCH 9", String(format: "%.1f", a.first9Average), fraction: a.first9Average / 100, color: Theme.brand)
                    panelMeter("CHECKOUT", String(format: "%.0f %%", a.checkoutPct), fraction: a.checkoutPct / 100, color: Theme.positive)
                }
                .frame(maxWidth: .infinity)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
            .glassEffect(.regular.tint(Color.black.opacity(0.25)), in: RoundedRectangle(cornerRadius: 26, style: .continuous))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Průměr \(String(format: "%.1f", a.threeDartAverage)), prvních 9 \(String(format: "%.1f", a.first9Average)), checkout \(String(format: "%.0f", a.checkoutPct)) procent")
        }
        .padding(.top, 8)
        .padding(.bottom, 6)
    }

    /// Štítek pod jménem: Tour Card a do konce které sezóny platí, jinak úroveň hráče.
    @ViewBuilder
    private func statusBadge(_ s: CareerState, _ p: CareerState.Player) -> some View {
        let season = s.career.currentSeason
        if p.tourCard.holder {
            let until = p.tourCard.validUntilSeason ?? season
            let last = until <= season
            HStack(spacing: 8) {
                Image(systemName: "creditcard.fill")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(.black)
                    .frame(width: 22, height: 22)
                    .background(Theme.brand, in: Circle())
                Text("TOUR CARD")
                    .font(.system(size: 11, weight: .heavy))
                    .kerning(1)
                    .foregroundStyle(.white)
                Rectangle().fill(Color.white.opacity(0.25)).frame(width: 1, height: 12)
                Text(last ? "poslední sezóna \(String(until))" : "platí do konce \(String(until))")
                    .font(.system(size: 12, weight: .semibold))
                    .monospacedDigit()
                    .foregroundStyle(last ? Color.orange : Theme.brand)
            }
            .padding(.leading, 4)
            .padding(.trailing, 12)
            .padding(.vertical, 4)
            .glassEffect(.regular.tint(Color.black.opacity(0.3)), in: Capsule())
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(last ? "Tour Card, poslední sezóna \(until)" : "Tour Card platí do konce sezóny \(until)")
        } else {
            HStack(spacing: 8) {
                Image(systemName: "person.fill")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 22, height: 22)
                    .background(Color.white.opacity(0.18), in: Circle())
                Text(CareerText.level(s.career.startLevel).uppercased())
                    .font(.system(size: 11, weight: .heavy))
                    .kerning(1)
                    .foregroundStyle(.white.opacity(0.9))
            }
            .padding(.leading, 4)
            .padding(.trailing, 12)
            .padding(.vertical, 4)
            .glassEffect(.regular.tint(Color.black.opacity(0.3)), in: Capsule())
        }
    }

    /// Řádek v panelu: popisek, hodnota a tenký ukazatel pod nimi.
    private func panelMeter(_ label: String, _ value: String, fraction: Double, color: Color) -> some View {
        VStack(spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                panelLabel(label)
                Spacer(minLength: 6)
                Text(value)
                    .font(.system(size: 17, weight: .heavy).width(.expanded))
                    .monospacedDigit()
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .fixedSize()
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.12))
                    Capsule().fill(color)
                        .frame(width: max(4, geo.size.width * CGFloat(min(max(fraction, 0), 1))))
                }
            }
            .frame(height: 4)
        }
    }

    private func panelLabel(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 10, weight: .semibold))
            .kerning(1)
            .foregroundStyle(.white.opacity(0.5))
            .lineLimit(1)
            .minimumScaleFactor(0.7)
    }

    private var panelDivider: some View {
        Rectangle()
            .fill(Color.white.opacity(0.12))
            .frame(width: 1, height: 52)
    }

    private var trophies: some View {
        OverviewSection(title: "Trofeje a milníky", symbol: "trophy.fill") {
            if achievements.isEmpty {
                OverviewPlaceholder(symbol: "trophy", text: "První výhra, první titul, Tour Card… všechno se tu objeví.")
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(achievements.enumerated()), id: \.element.id) { index, a in
                        HStack(spacing: 14) {
                            OverviewIcon(symbol: symbol(a.type), color: Theme.brand)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(a.title)
                                    .font(.system(size: 17, weight: .semibold))
                                    .foregroundStyle(.white)
                                    .lineLimit(2)
                                Text(verbatim: CareerText.date(a.date) + (a.detail.map { " · \($0)" } ?? ""))
                                    .font(.system(size: 14))
                                    .foregroundStyle(.white.opacity(0.5))
                                    .lineLimit(2)
                            }
                            Spacer(minLength: 0)
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                        if index < achievements.count - 1 {
                            Rectangle().fill(Color.white.opacity(0.08)).frame(height: 0.5).padding(.leading, 70)
                        }
                    }
                }
                .padding(.vertical, 4)
            }
        }
    }

    @ViewBuilder
    private var rivalsSection: some View {
        if !rivals.isEmpty {
            OverviewSection(title: "Rivalové", symbol: "flame.fill") {
                VStack(spacing: 0) {
                    ForEach(Array(rivals.enumerated()), id: \.element.id) { index, r in
                        let winning = r.won * 2 >= r.played
                        NavigationLink(value: CareerRoute.player(r.player.id)) {
                            HStack(spacing: 14) {
                                r.player.avatar(size: 40)
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(verbatim: r.player.name)
                                        .font(.system(size: 17, weight: .semibold))
                                        .foregroundStyle(.white)
                                        .lineLimit(1)
                                    Text(verbatim: [CareerText.flag(r.player.country), "\(r.played) zápasů"].joined(separator: "  "))
                                        .font(.system(size: 14))
                                        .foregroundStyle(.white.opacity(0.5))
                                }
                                Spacer(minLength: 8)
                                VStack(alignment: .trailing, spacing: 2) {
                                    Text(verbatim: "\(r.won):\(r.played - r.won)")
                                        .font(.system(size: 20, weight: .heavy).width(.expanded))
                                        .monospacedDigit()
                                        .foregroundStyle(.white)
                                    Text(winning ? "VEDEŠ" : "ZTRÁCÍŠ")
                                        .font(.system(size: 10, weight: .heavy))
                                        .kerning(1)
                                        .foregroundStyle(winning ? Theme.positive : .red)
                                }
                                Image(systemName: "arrowtriangle.right.fill")
                                    .font(.system(size: 10))
                                    .foregroundStyle(.white.opacity(0.35))
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 12)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(OverviewRowPressStyle())
                        if index < rivals.count - 1 {
                            Rectangle().fill(Color.white.opacity(0.08)).frame(height: 0.5).padding(.leading, 70)
                        }
                    }
                }
                .padding(.vertical, 4)
            }
        }
    }

    private func symbol(_ type: String) -> String {
        switch type {
        case "title", "first_title": "trophy.fill"
        case "major": "crown.fill"
        case "final": "medal.fill"
        case "tour_card": "creditcard.fill"
        case "first_win": "hand.thumbsup.fill"
        default: "star.fill"
        }
    }

    private func load() async {
        guard let api = store.api else { return }
        async let a = api.achievements(store.careerID)
        async let h = api.history(store.careerID)
        if let a = try? await a { achievements = a }
        if let h = try? await h { rivals = h.rivals }
        await loadSamples(api)
    }

    /// Posledních 10 dohraných zápasů tvého hráče a z nich statistiky pro dovednosti.
    private func loadSamples(_ api: CareerAPI) async {
        guard let p = store.state?.player else { return }
        let career = store.careerID
        guard let page = try? await api.players(career, search: "\(p.firstName) \(p.lastName)", filter: "all"),
              let me = page.rows.first(where: { $0.isUser == true }),
              let detail = try? await api.player(career, player: me.id) else {
            if samples == nil { samples = [] }
            return
        }
        let recent = detail.recent
        let matches = await withTaskGroup(of: (Int, CareerMatch?).self) { group in
            for (index, r) in recent.enumerated() {
                group.addTask { (index, try? await api.match(career, match: r.id)) }
            }
            var out: [Int: CareerMatch] = [:]
            for await (index, match) in group {
                if let match { out[index] = match }
            }
            return out
        }
        let loaded = recent.enumerated().compactMap { index, r in
            matches[index].flatMap { CareerMatchAnalyzer.sample($0, fallback: r) }
        }
        withAnimation(.easeOut(duration: 0.25)) { samples = loaded }
    }
}
