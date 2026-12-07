import SwiftUI

/// Barva bilance: výhra zelená, prohra červená, remíza oranžová.
private func h2hStandingTint(mine: Int, theirs: Int) -> Color {
    if mine > theirs { return Theme.positive }
    if mine < theirs { return Color.red.opacity(0.85) }
    return .orange
}

/// Barva proher, stejná jako na kartě Head-to-Head v profilu.
private let h2hLoss = Color(red: 1, green: 0.36, blue: 0.33)

// MARK: - Sdílené kusy stránek

/// Česká čísla: 1 zápas, 2 zápasy, 5 zápasů.
private func h2hCount(_ count: Int, _ one: String, _ few: String, _ many: String) -> String {
    "\(count) " + (count == 1 ? one : (2...4).contains(count) ? few : many)
}

/// Výhra žlutě, prohra červeně, remíza šedě.
private func h2hOutcomeColor(_ outcome: H2HOutcome) -> Color {
    switch outcome {
    case .win: return Theme.brand
    case .loss: return h2hLoss
    case .draw: return Color.white.opacity(0.45)
    }
}

/// Popisek ve skleněném panelu.
private struct H2HPanelLabel: View {
    var text: String
    var body: some View {
        Text(text)
            .font(.system(size: 10, weight: .semibold))
            .kerning(1)
            .foregroundStyle(.white.opacity(0.5))
            .lineLimit(1)
            .minimumScaleFactor(0.7)
    }
}

/// Ukazatel ve skleněném panelu: popisek, hodnota a pruh.
private struct H2HPanelMeter: View {
    var label: String
    var value: String
    var fraction: Double
    var color: Color

    var body: some View {
        VStack(spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                H2HPanelLabel(text: label)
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
}

/// Skleněný štítek pod nadpisem: vedeš, prohráváš, nebo vyrovnáno.
private struct H2HStandingBadge: View {
    var wins: Int
    var losses: Int

    var body: some View {
        let diff = abs(wins - losses)
        let (title, symbol, color): (String, String, Color) = wins > losses
            ? ("VEDEŠ", "arrow.up", Theme.brand)
            : wins < losses ? ("PROHRÁVÁŠ", "arrow.down", h2hLoss) : ("VYROVNÁNO", "equal", .white)
        HStack(spacing: 8) {
            Image(systemName: symbol)
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(.black)
                .frame(width: 22, height: 22)
                .background(color, in: Circle())
            Text(title)
                .font(.system(size: 11, weight: .heavy))
                .kerning(1)
                .foregroundStyle(.white)
            if diff > 0 {
                Rectangle().fill(Color.white.opacity(0.25)).frame(width: 1, height: 12)
                Text("o " + h2hCount(diff, "výhru", "výhry", "výher"))
                    .font(.system(size: 12, weight: .semibold))
                    .monospacedDigit()
                    .foregroundStyle(color)
            }
        }
        .padding(.leading, 4)
        .padding(.trailing, 12)
        .padding(.vertical, 4)
        .glassEffect(.regular.tint(Color.black.opacity(0.3)), in: Capsule())
        .accessibilityElement(children: .combine)
    }
}

/// Fotka, portrét bota, nebo iniciály v šedém kolečku jako na kartě v profilu.
private struct H2HFace: View {
    var name: String
    var photo: Data?
    var asset: String?
    var size: CGFloat

    var body: some View {
        ZStack {
            if let asset {
                Image(asset)
                    .resizable()
                    .scaledToFill()
            } else if let photo, let image = UIImage(data: photo) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                Circle().fill(Color(white: 0.2))
                Text(ProfileBadge.initials(name))
                    .font(.system(size: size * 0.36, weight: .bold))
                    .foregroundStyle(.white)
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .accessibilityHidden(true)
    }
}

/// Hub vzájemných zápasů — seznam soupeřů a bilancí.
/// Kostra jako ostatní stránky: žlutá záře nahoře, velký nadpis, skleněný panel a sekce s kapitálkovým nadpisem.
struct HeadToHeadListView: View {
    @EnvironmentObject private var store: AppStore

    private var rivals: [HeadToHead] {
        guard let me = store.profile?.id else { return [] }
        return HeadToHead.rivals(from: store.matches, me: me)
    }

    var body: some View {
        let rivals = rivals
        let wins = rivals.reduce(0) { $0 + $1.myWins }
        let losses = rivals.reduce(0) { $0 + $1.theirWins }
        let played = rivals.reduce(0) { $0 + $1.played }
        ScrollView {
            VStack(spacing: 18) {
                hero(rivals: rivals.count, wins: wins, losses: losses, played: played)
                if rivals.isEmpty {
                    OverviewSection(title: "Soupeři", symbol: "person.2.fill") {
                        Text("Až dohraješ proti příteli, botovi nebo ghostovi, uvidíš tu bilanci.")
                            .font(.system(size: 15))
                            .foregroundStyle(.white.opacity(0.5))
                            .padding(18)
                    }
                } else {
                    OverviewSection(title: "Soupeři · \(rivals.count)", symbol: "person.2.fill") {
                        VStack(spacing: 0) {
                            ForEach(Array(rivals.enumerated()), id: \.element.id) { index, series in
                                if index > 0 {
                                    Rectangle()
                                        .fill(Color.white.opacity(0.08))
                                        .frame(height: 1)
                                        .padding(.leading, 76)
                                }
                                NavigationLink {
                                    HeadToHeadDetailView(rivalKey: series.key)
                                } label: {
                                    RivalRow(series: series)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    Text("Bilance jen ze zápasů, kde jsi hrál ty. Boti se sčítají podle úrovně.")
                        .font(.footnote)
                        .foregroundStyle(.white.opacity(0.42))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 9)
                }
            }
            .frame(maxWidth: 700)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 16)
            .padding(.bottom, 24)
            // Barva značky jede se scrollem jako na domovské obrazovce.
            .background(alignment: .top) {
                HomeHeroBackground()
                    .offset(y: -HomeHeroBackground.overhang)
            }
        }
        .scrollIndicators(.hidden)
        .background(Color.black.ignoresSafeArea())
        .environment(\.colorScheme, .dark)
        .navigationTitle("Head-to-Head")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(removing: .title)
        .toolbarBackground(.hidden, for: .navigationBar)
    }

    // MARK: Hlavička

    private func hero(rivals: Int, wins: Int, losses: Int, played: Int) -> some View {
        let decided = wins + losses
        let share = decided > 0 ? Double(wins) / Double(decided) : 0
        return VStack(spacing: 0) {
            ZStack {
                HomeDots()
                    .frame(height: 230)
                    .mask(
                        RadialGradient(colors: [.black, .black.opacity(0.6), .clear], center: .center, startRadius: 20, endRadius: 210)
                    )
                VStack(spacing: 10) {
                    Avatar(name: store.profile?.name ?? "Já", size: 96, photo: store.profile?.photoJPEG)
                        .overlay(Circle().strokeBorder(Theme.brand, lineWidth: 3))
                        .shadow(color: .black.opacity(0.35), radius: 12, y: 6)
                    Text("HEAD-TO-HEAD")
                        .font(.system(size: 30, weight: .black).width(.expanded))
                        .kerning(-1)
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                        .foregroundStyle(ProfileChrome.gradient)
                        .shadow(color: .black.opacity(0.45), radius: 8, y: 4)
                        .padding(.horizontal, 8)
                        .accessibilityAddTraits(.isHeader)
                    Text(h2hCount(rivals, "soupeř", "soupeři", "soupeřů") + "  ·  " + h2hCount(played, "zápas", "zápasy", "zápasů"))
                        .font(.system(size: 15, weight: .semibold))
                        .monospacedDigit()
                        .foregroundStyle(.white.opacity(0.75))
                    if decided > 0 {
                        H2HStandingBadge(wins: wins, losses: losses)
                    }
                }
                .padding(.vertical, 14)
            }

            // Skleněný panel jako na domovské obrazovce: bilance velká, vpravo úspěšnost a zápasy.
            HStack(spacing: 18) {
                VStack(alignment: .leading, spacing: 2) {
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text("\(wins)")
                            .foregroundStyle(Theme.brand)
                        Text(":")
                            .foregroundStyle(.white.opacity(0.35))
                        Text("\(losses)")
                            .foregroundStyle(.white)
                    }
                    .font(.system(size: 40, weight: .black).width(.expanded))
                    .kerning(-1.2)
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    H2HPanelLabel(text: "VÝHRY : PROHRY")
                }
                .layoutPriority(1)
                Rectangle()
                    .fill(Color.white.opacity(0.12))
                    .frame(width: 1, height: 52)
                VStack(spacing: 12) {
                    H2HPanelMeter(label: "ÚSPĚŠNOST", value: "\(Int((share * 100).rounded())) %", fraction: share, color: Theme.brand)
                    H2HPanelMeter(label: "PROHRY", value: "\(losses)", fraction: decided > 0 ? Double(losses) / Double(decided) : 0, color: h2hLoss)
                }
                .frame(maxWidth: .infinity)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
            .glassEffect(.regular.tint(Color.black.opacity(0.25)), in: RoundedRectangle(cornerRadius: 26, style: .continuous))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Celkem \(wins) výher a \(losses) proher, úspěšnost \(Int((share * 100).rounded())) procent")
        }
        .padding(.top, 8)
        .padding(.bottom, 6)
    }
}

/// Detail souboje s jedním soupeřem. Stejná kostra jako seznam: záře, velký nadpis, panel a sekce.
struct HeadToHeadDetailView: View {
    @EnvironmentObject private var store: AppStore
    let rivalKey: RivalKey
    @State private var selectedMatch: UUID?

    private var series: HeadToHead? {
        guard let me = store.profile?.id else { return nil }
        return HeadToHead.series(from: store.matches, me: me, key: rivalKey)
    }

    var body: some View {
        let series = series
        Group {
            if let series, let me = store.profile?.id {
                ScrollView {
                    HeadToHeadStandingView(
                        series: series,
                        me: me,
                        myName: store.profile?.name ?? "Já",
                        myPhoto: store.profile?.photoJPEG,
                        theirPhoto: opponentPhoto(series),
                        onSelectMatch: { selectedMatch = $0 }
                    )
                    .frame(maxWidth: 700)
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 24)
                    .background(alignment: .top) {
                        HomeHeroBackground()
                            .offset(y: -HomeHeroBackground.overhang)
                    }
                }
                .scrollIndicators(.hidden)
            } else {
                ContentUnavailableView(
                    "Soupeř nenalezen",
                    systemImage: "person.slash",
                    description: Text("K tomuto soupeři už nemáš žádný uložený zápas.")
                )
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black.ignoresSafeArea())
        .environment(\.colorScheme, .dark)
        .navigationTitle(series?.opponentName ?? "Head-to-Head")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(removing: .title)
        .toolbarBackground(.hidden, for: .navigationBar)
        .navigationDestination(item: $selectedMatch) { id in
            if let match = store.matches.first(where: { $0.id == id }) {
                MatchDetailView(match: match, profileID: store.profile?.id, showsHeadToHeadLink: false)
            }
        }
    }

    private func opponentPhoto(_ series: HeadToHead) -> Data? {
        if series.isGhost { return store.profile?.photoJPEG }
        guard case .person(let id) = series.key.kind else { return nil }
        return store.photo(for: id)
    }
}

/// Obrazovka před startem. Bilance, nebo premiérový plakát, když spolu hráči ještě nehráli.
struct HeadToHeadPregameView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var series: HeadToHead
    var myName: String
    var myPhoto: Data?
    var theirPhoto: Data?
    var onContinue: () -> Void
    var onCancel: (() -> Void)?
    /// Los a rozhoz odpočítají samy. Ruční výběr hráče počká na klepnutí.
    var automatic = true

    @State private var progress: CGFloat = 0
    @State private var appeared = false
    @State private var didContinue = false
    @State private var autoToken = UUID()

    private var isDebut: Bool { series.played == 0 }
    private var duration: Double { reduceMotion ? 1.2 : 3.5 }
    private var opponentIsBot: Bool { series.opponentBotLevel != nil || series.isGhost }
    private var opponentAsset: String? { series.opponentBotLevel.map { BotLevel.get($0).photo } }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            Group {
                if isDebut {
                    debutLayout
                } else {
                    rivalryLayout
                }
            }
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .foregroundStyle(.white)
        .safeAreaInset(edge: .bottom, spacing: 0) { bottomBar }
        .statusBarHidden(true)
        .persistentSystemOverlays(.hidden)
        .preferredColorScheme(.dark)
        .onAppear(perform: startAutoContinue)
        .onDisappear { autoToken = UUID() }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityHint(automatic ? "Klepni Začít hru nebo počkej" : "Klepni Začít hru")
    }

    private var accessibilityLabel: String {
        if isDebut {
            return "První vzájemný zápas proti \(series.opponentName). Bilance se teprve založí."
        }
        return "Head-to-Head proti \(series.opponentName). \(series.standingTitle) \(series.recordLine)."
    }

    /// První zápas: obrazovka rozdělená napůl, ty nahoře, soupeř dole, mezi vámi šikmý žlutý pruh.
    private var debutLayout: some View {
        let shown = appeared || reduceMotion
        return VStack(spacing: 0) {
            debutHalf(
                name: myName,
                kicker: "Ty",
                photo: myPhoto,
                bot: false,
                asset: nil,
                badge: nil,
                top: true
            )
            .debutReveal(shown, step: 0, x: -60)
            debutBand
                .zIndex(1)
                .debutReveal(shown, step: 1, scale: true)
            debutHalf(
                name: series.opponentName,
                kicker: opponentKicker,
                photo: theirPhoto,
                bot: opponentIsBot,
                asset: opponentAsset,
                badge: series.opponentBotLevel.map { "Lv. \($0)" },
                top: false
            )
            .debutReveal(shown, step: 2, x: 60)
        }
    }

    private var opponentKicker: String {
        if series.isGhost { return "Ghost" }
        if series.opponentBotLevel != nil { return "Bot" }
        return "Soupeř"
    }

    private func debutHalf(
        name: String,
        kicker: String,
        photo: Data?,
        bot: Bool,
        asset: String?,
        badge: String?,
        top: Bool
    ) -> some View {
        HStack(spacing: 18) {
            if !top { Spacer(minLength: 0) }
            if top { debutPortrait(name: name, photo: photo, bot: bot, asset: asset) }
            VStack(alignment: top ? .leading : .trailing, spacing: 6) {
                Text(kicker.uppercased())
                    .font(.caption.weight(.heavy))
                    .tracking(1.4)
                    .foregroundStyle(Theme.brand)
                Text(name)
                    .font(AppFont.display(30, weight: .black))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(top ? .leading : .trailing)
                    .lineLimit(2)
                    .minimumScaleFactor(0.55)
                if let badge {
                    Text(badge)
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.black)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Theme.brand, in: Capsule())
                }
            }
            if !top { debutPortrait(name: name, photo: photo, bot: bot, asset: asset) }
            if top { Spacer(minLength: 0) }
        }
        .padding(.horizontal, 28)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityElement(children: .combine)
    }

    private func debutPortrait(name: String, photo: Data?, bot: Bool, asset: String?) -> some View {
        Avatar(name: name, bot: bot, size: 116, photo: photo, asset: asset)
            .overlay(Circle().strokeBorder(Theme.brand, lineWidth: 3))
            .shadow(color: Theme.brand.opacity(0.18), radius: 22)
            .accessibilityHidden(true)
    }

    /// Už odehraná série: stejné portréty, uprostřed skóre a krátká řada výsledků.
    private var rivalryLayout: some View {
        let shown = appeared || reduceMotion
        return VStack(spacing: 0) {
            Spacer(minLength: 12)
            faces
                .padding(.horizontal, 32)
                .debutReveal(shown, step: 0)
            Text(series.recordLine)
                .font(AppFont.display(72, weight: .black))
                .monospacedDigit()
                .foregroundStyle(leadTint)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .padding(.top, 8)
                .debutReveal(shown, step: 1)
            Text(series.standingTitle)
                .font(.subheadline.weight(.heavy))
                .foregroundStyle(.white.opacity(0.72))
                .padding(.top, 4)
                .debutReveal(shown, step: 1)
            if let me = store.profile?.id {
                resultRail(me: me)
                    .padding(.top, 22)
                    .debutReveal(shown, step: 2)
            }
            names
                .padding(.horizontal, 24)
                .padding(.top, 22)
                .debutReveal(shown, step: 2)
            Spacer(minLength: 12)
        }
    }

    private var faces: some View {
        HStack(alignment: .center, spacing: 28) {
            face(name: myName, photo: myPhoto, bot: false, asset: nil)
            face(
                name: series.opponentName,
                photo: theirPhoto,
                bot: opponentIsBot,
                asset: opponentAsset
            )
        }
    }

    private var names: some View {
        HStack(alignment: .top, spacing: 16) {
            laneName(myName, badge: nil)
            laneName(series.opponentName, badge: series.opponentBotLevel.map { "Lv. \($0)" })
        }
    }

    /// Pruh je širší než obrazovka, aby po natočení nebyly vidět jeho konce.
    private var debutBand: some View {
        Text("První vzájemný zápas")
            .font(AppFont.display(24, weight: .black))
            .foregroundStyle(.black)
            .lineLimit(1)
            .minimumScaleFactor(0.55)
            .padding(.horizontal, 40)
            .frame(maxWidth: .infinity)
            .frame(height: 66)
            .background(Theme.brand)
            .padding(.horizontal, -60)
            .rotationEffect(.degrees(-7))
            .accessibilityAddTraits(.isHeader)
    }

    private func face(name: String, photo: Data?, bot: Bool, asset: String?) -> some View {
        Avatar(name: name, bot: bot, size: 112, photo: photo, asset: asset)
            .overlay(Circle().strokeBorder(Color.black, lineWidth: 5))
            .overlay(Circle().strokeBorder(Theme.brand, lineWidth: 2))
            .shadow(color: .black.opacity(0.5), radius: 14, y: 8)
            .accessibilityHidden(true)
    }

    private func laneName(_ name: String, badge: String?) -> some View {
        VStack(spacing: 6) {
            Text(name)
                .font(AppFont.display(18, weight: .bold))
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.65)
            if let badge {
                Text(badge)
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(.black)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Theme.brand, in: Capsule())
            }
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }

    private var leadTint: Color {
        if series.myWins > series.theirWins { return Theme.positive }
        if series.myWins < series.theirWins { return Color(red: 1, green: 0.38, blue: 0.32) }
        return .white
    }

    private func resultRail(me: UUID) -> some View {
        let marks = Array(series.outcomesChronological(me: me).suffix(8))
        return HStack(spacing: 8) {
            ForEach(Array(marks.enumerated()), id: \.offset) { _, outcome in
                Text(outcome.short)
                    .font(.caption.weight(.heavy))
                    .foregroundStyle(.black)
                    .frame(width: 30, height: 30)
                    .background(chipColor(outcome), in: Circle())
                    .accessibilityLabel(outcome.title)
            }
        }
        .accessibilityElement(children: .contain)
    }

    private func chipColor(_ outcome: H2HOutcome) -> Color {
        switch outcome {
        case .win: return Theme.positive
        case .loss: return Color(red: 1, green: 0.38, blue: 0.32)
        case .draw: return Color.white.opacity(0.72)
        }
    }

    /// Stejná spodní lišta jako setup — glass menu, progress animace uvnitř tlačítka.
    private var bottomBar: some View {
        GlassEffectContainer(spacing: 10) {
            HStack(spacing: 10) {
                if onCancel != nil {
                    Button(action: cancel) {
                        Image(systemName: "xmark")
                            .font(.title3.weight(.semibold))
                            .foregroundStyle(.primary)
                            .frame(width: 56, height: 56)
                            .contentShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .glassEffect(.regular.interactive(), in: Circle())
                    .accessibilityLabel("Zavřít")
                }

                Button(action: continueNow) {
                    HStack(spacing: 8) {
                        Text("Začít hru")
                            .font(.headline)
                        Image(systemName: "play.fill")
                            .font(.subheadline.weight(.bold))
                    }
                    .foregroundStyle(.black)
                    .frame(maxWidth: .infinity, minHeight: 56, maxHeight: 56)
                    .background {
                        // U losu a rozhozu se kapsla plní a hra začne sama. Po ručním výběru čeká na klepnutí.
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Theme.brand
                                if automatic {
                                    Rectangle()
                                        .fill(.white.opacity(0.34))
                                        .frame(width: geo.size.width * progress)
                                }
                            }
                        }
                    }
                    .clipShape(Capsule())
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Začít hru")
                .accessibilityHint(automatic ? "Nebo počkej, hra začne sama" : "Spustí zápas")
            }
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 6)
    }

    private func startAutoContinue() {
        progress = 0
        didContinue = false
        let token = UUID()
        autoToken = token
        withAnimation(reduceMotion ? nil : .spring(response: 0.45, dampingFraction: 0.82)) {
            appeared = true
        }
        guard automatic else { return }
        withAnimation(.linear(duration: duration)) { progress = 1 }
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: UInt64(duration * 1_000_000_000))
            guard autoToken == token else { return }
            continueNow()
        }
    }

    private func continueNow() {
        guard !didContinue else { return }
        didContinue = true
        autoToken = UUID()
        onContinue()
    }

    private func cancel() {
        autoToken = UUID()
        didContinue = true
        onCancel?()
    }
}

private extension View {
    /// Nástup premiéry: nejdřív nadpis, pak hráči.
    func debutReveal(_ visible: Bool, step: Int, x: CGFloat = 0, scale: Bool = false) -> some View {
        opacity(visible ? 1 : 0)
            .offset(x: visible ? 0 : x)
            .scaleEffect(!scale || visible ? 1 : 0.7)
            .animation(.spring(response: 0.55, dampingFraction: 0.84).delay(Double(step) * 0.07), value: visible)
    }
}

// MARK: - Přehled bilance

/// Obsah detailu soupeře: hlavička s bilancí, výkon, terče a historie zápasů.
struct HeadToHeadStandingView: View {
    @EnvironmentObject private var store: AppStore
    var series: HeadToHead
    var me: UUID
    var myName: String
    var myPhoto: Data?
    var theirPhoto: Data?
    var onSelectMatch: ((UUID) -> Void)?

    private var isBehind: Bool { series.myWins < series.theirWins }
    private var isAhead: Bool { series.myWins > series.theirWins }
    private var decided: Int { series.myWins + series.theirWins }
    private var opponentAsset: String? { series.opponentBotLevel.map { BotLevel.get($0).photo } }
    private var historyMatches: [Match] { Array(series.matches.prefix(30)) }

    var body: some View {
        VStack(spacing: 18) {
            hero
            performanceSection
            boardsSection
            historySection
        }
    }

    // MARK: Hlavička

    private var hero: some View {
        VStack(spacing: 0) {
            ZStack {
                HomeDots()
                    .frame(height: 250)
                    .mask(
                        RadialGradient(colors: [.black, .black.opacity(0.6), .clear], center: .center, startRadius: 20, endRadius: 220)
                    )
                VStack(spacing: 10) {
                    HStack(spacing: 16) {
                        heroFace(name: myName, photo: myPhoto, asset: nil, leading: !isBehind && decided > 0, badge: nil)
                        Text("VS")
                            .font(.system(size: 15, weight: .black).width(.expanded))
                            .foregroundStyle(.white.opacity(0.45))
                        heroFace(
                            name: series.opponentName,
                            photo: theirPhoto,
                            asset: opponentAsset,
                            leading: isBehind,
                            badge: series.opponentBotLevel.map { "\($0)" }
                        )
                    }
                    Text(series.opponentName.uppercased())
                        .font(.system(size: 30, weight: .black).width(.expanded))
                        .kerning(-1)
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                        .foregroundStyle(ProfileChrome.gradient)
                        .shadow(color: .black.opacity(0.45), radius: 8, y: 4)
                        .padding(.horizontal, 8)
                        .padding(.top, 4)
                        .accessibilityAddTraits(.isHeader)
                    Text(subtitle)
                        .font(.system(size: 15, weight: .semibold))
                        .monospacedDigit()
                        .foregroundStyle(.white.opacity(0.75))
                    if decided > 0 {
                        H2HStandingBadge(wins: series.myWins, losses: series.theirWins)
                    }
                    if let completion = completionLine {
                        Text(completion)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(.white.opacity(0.45))
                    }
                }
                .padding(.vertical, 14)
            }

            if series.played > 0 {
                panel
            }
        }
        .padding(.top, 8)
        .padding(.bottom, 6)
    }

    private func heroFace(name: String, photo: Data?, asset: String?, leading: Bool, badge: String?) -> some View {
        H2HFace(name: name, photo: photo, asset: asset, size: 84)
            .overlay(Circle().strokeBorder(leading ? Theme.brand : Color.white.opacity(0.18), lineWidth: 3))
            .shadow(color: .black.opacity(0.35), radius: 12, y: 6)
            .overlay(alignment: .bottomTrailing) {
                if let badge {
                    Text("Lv.\(badge)")
                        .font(.system(size: 10, weight: .heavy))
                        .foregroundStyle(.black)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 3)
                        .background(Theme.brand, in: Capsule())
                        .offset(x: 4, y: 2)
                }
            }
    }

    private var subtitle: String {
        let games = h2hCount(series.played, "zápas", "zápasy", "zápasů")
        if let level = series.opponentBotLevel { return "Bot · Lv. \(level)  ·  \(games)" }
        if series.isGhost { return "Ghost  ·  \(games)" }
        if series.draws > 0 { return "\(games)  ·  " + h2hCount(series.draws, "remíza", "remízy", "remíz") }
        return games
    }

    /// Kolik zápasů kdo dohraje, jen když to aplikace ví.
    private var completionLine: String? {
        var parts: [String] = []
        if let mine = store.completionCaption(for: me) { parts.append("Ty: \(mine.lowercased())") }
        if case .person(let id) = series.key.kind, let theirs = store.completionCaption(for: id) {
            parts.append("\(series.opponentName): \(theirs.lowercased())")
        }
        return parts.isEmpty ? nil : parts.joined(separator: "  ·  ")
    }

    /// Skleněný panel: bilance velká, vpravo úspěšnost a forma.
    private var panel: some View {
        let outcomes = Array(series.outcomesChronological(me: me).suffix(5))
        return HStack(spacing: 18) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text("\(series.myWins)")
                        .foregroundStyle(isBehind ? .white : Theme.brand)
                    Text(":")
                        .foregroundStyle(.white.opacity(0.35))
                    Text("\(series.theirWins)")
                        .foregroundStyle(isBehind ? h2hLoss : .white)
                }
                .font(.system(size: 40, weight: .black).width(.expanded))
                .kerning(-1.2)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                H2HPanelLabel(text: "TY : SOUPEŘ")
            }
            .layoutPriority(1)
            Rectangle()
                .fill(Color.white.opacity(0.12))
                .frame(width: 1, height: 52)
            VStack(spacing: 12) {
                H2HPanelMeter(
                    label: "ÚSPĚŠNOST",
                    value: decided > 0 ? "\(Int((series.myWinRate * 100).rounded())) %" : "—",
                    fraction: series.myWinRate,
                    color: Theme.brand
                )
                HStack {
                    H2HPanelLabel(text: "FORMA")
                    Spacer(minLength: 6)
                    HStack(spacing: 5) {
                        ForEach(0..<5, id: \.self) { index in
                            let offset = index - (5 - outcomes.count)
                            Circle()
                                .fill(offset >= 0 ? h2hOutcomeColor(outcomes[offset]) : .clear)
                                .strokeBorder(Color.white.opacity(0.28), lineWidth: offset >= 0 ? 0 : 1)
                                .frame(width: 10, height: 10)
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
        .glassEffect(.regular.tint(Color.black.opacity(0.25)), in: RoundedRectangle(cornerRadius: 26, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Bilance \(series.myWins) ku \(series.theirWins), úspěšnost \(Int((series.myWinRate * 100).rounded())) procent, forma \(outcomes.map(\.title).joined(separator: ", "))")
    }

    // MARK: Výkon

    private var performanceSection: some View {
        let mine = series.side(me: me, mine: true)
        let theirs = series.side(me: me, mine: false)
        let percent: (Double?) -> String = { $0.map { "\(Int($0.rounded())) %" } ?? "—" }
        var rows: [(String, String, String, Double, Double)] = []
        if mine.average != nil || theirs.average != nil {
            rows.append(("Průměr", decimal(mine.average), decimal(theirs.average), mine.average ?? 0, theirs.average ?? 0))
        }
        if mine.first9 != nil || theirs.first9 != nil {
            rows.append(("Prvních 9", decimal(mine.first9), decimal(theirs.first9), mine.first9 ?? 0, theirs.first9 ?? 0))
        }
        if mine.oneEighties > 0 || theirs.oneEighties > 0 {
            rows.append(("180", "\(mine.oneEighties)", "\(theirs.oneEighties)", Double(mine.oneEighties), Double(theirs.oneEighties)))
        }
        if mine.tons > 0 || theirs.tons > 0 {
            rows.append(("100+", "\(mine.tons)", "\(theirs.tons)", Double(mine.tons), Double(theirs.tons)))
        }
        if mine.bestVisit > 0 || theirs.bestVisit > 0 {
            rows.append(("Nejlepší kolo", "\(mine.bestVisit)", "\(theirs.bestVisit)", Double(mine.bestVisit), Double(theirs.bestVisit)))
        }
        if mine.checkout.hasData || theirs.checkout.hasData {
            rows.append(("Zavírání", percent(mine.checkout.percentage), percent(theirs.checkout.percentage), mine.checkout.percentage ?? 0, theirs.checkout.percentage ?? 0))
        }
        if mine.checkout.attempts > 0 || theirs.checkout.attempts > 0 {
            rows.append((
                "Zásahy na double",
                "\(mine.checkout.hits)/\(mine.checkout.attempts)",
                "\(theirs.checkout.hits)/\(theirs.checkout.attempts)",
                mine.checkout.attempts > 0 ? Double(mine.checkout.hits) / Double(mine.checkout.attempts) : 0,
                theirs.checkout.attempts > 0 ? Double(theirs.checkout.hits) / Double(theirs.checkout.attempts) : 0
            ))
        }
        if mine.checkout.highest > 0 || theirs.checkout.highest > 0 {
            rows.append((
                "Nejvyšší checkout",
                mine.checkout.highest > 0 ? "\(mine.checkout.highest)" : "—",
                theirs.checkout.highest > 0 ? "\(theirs.checkout.highest)" : "—",
                Double(mine.checkout.highest),
                Double(theirs.checkout.highest)
            ))
        }
        if mine.legsWon > 0 || theirs.legsWon > 0 {
            rows.append(("Legy", "\(mine.legsWon)", "\(theirs.legsWon)", Double(mine.legsWon), Double(theirs.legsWon)))
        }
        if mine.darts > 0 || theirs.darts > 0 {
            rows.append(("Šipky", "\(mine.darts)", "\(theirs.darts)", Double(mine.darts), Double(theirs.darts)))
        }

        return OverviewSection(title: "Výkon", symbol: "chart.bar.fill") {
            if rows.isEmpty {
                Text("Po společných zápasech tu uvidíš průměr, skóre, zavírání a hody.")
                    .font(.system(size: 15))
                    .foregroundStyle(.white.opacity(0.5))
                    .padding(18)
            } else {
                VStack(spacing: 0) {
                    HStack(spacing: 8) {
                        H2HFace(name: myName, photo: myPhoto, asset: nil, size: 26)
                        Text("Ty")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.7))
                        Spacer(minLength: 8)
                        Text(series.opponentName)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.7))
                            .lineLimit(1)
                        H2HFace(name: series.opponentName, photo: theirPhoto, asset: opponentAsset, size: 26)
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 16)
                    .padding(.bottom, 6)
                    ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                        duelRow(row.0, row.1, row.2, row.3, row.4)
                    }
                }
                .padding(.bottom, 8)
            }
        }
    }

    /// Ty | metrika | soupeř, pod tím pruh rozdělený uprostřed.
    private func duelRow(_ title: String, _ mine: String, _ theirs: String, _ mineValue: Double, _ theirValue: Double) -> some View {
        let ceiling = max(mineValue, theirValue, 1)
        let mineLead = mineValue > theirValue
        let theirLead = theirValue > mineValue
        return VStack(spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text(mine)
                    .foregroundStyle(mineLead ? Theme.brand : .white.opacity(theirLead ? 0.55 : 0.9))
                    .frame(maxWidth: .infinity, alignment: .leading)
                H2HPanelLabel(text: title.uppercased())
                    .fixedSize()
                Text(theirs)
                    .foregroundStyle(theirLead ? .white : .white.opacity(mineLead ? 0.55 : 0.9))
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
            .font(.system(size: 20, weight: .heavy).width(.expanded))
            .monospacedDigit()
            .lineLimit(1)
            .minimumScaleFactor(0.6)

            GeometryReader { geo in
                let half = geo.size.width / 2 - 1
                HStack(spacing: 2) {
                    HStack(spacing: 0) {
                        Spacer(minLength: 0)
                        Capsule()
                            .fill(mineLead ? Theme.brand : Theme.brand.opacity(0.4))
                            .frame(width: max(half * CGFloat(mineValue / ceiling), mineValue > 0 ? 4 : 0))
                    }
                    .frame(width: half)
                    HStack(spacing: 0) {
                        Capsule()
                            .fill(theirLead ? h2hLoss : Color.white.opacity(0.3))
                            .frame(width: max(half * CGFloat(theirValue / ceiling), theirValue > 0 ? 4 : 0))
                        Spacer(minLength: 0)
                    }
                    .frame(width: half)
                }
                .frame(maxHeight: .infinity)
                .background(Capsule().fill(Color.white.opacity(0.08)))
            }
            .frame(height: 4)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 10)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(title): ty \(mine), \(series.opponentName) \(theirs)")
    }

    private func decimal(_ value: Double?) -> String {
        value.map { $0.formatted(.number.precision(.fractionLength(1))) } ?? "—"
    }

    // MARK: Terče

    @ViewBuilder
    private var boardsSection: some View {
        let mine = series.side(me: me, mine: true)
        let theirs = series.side(me: me, mine: false)
        if !mine.positioned.isEmpty || !theirs.positioned.isEmpty {
            OverviewSection(title: "Terče", symbol: "target") {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(alignment: .top, spacing: 12) {
                        boardLink(name: myName, label: "Ty", photo: myPhoto, asset: nil, darts: mine.positioned)
                        boardLink(name: series.opponentName, label: series.opponentName, photo: theirPhoto, asset: opponentAsset, darts: theirs.positioned)
                    }
                    Text("Klepnutím otevřeš heatmapu a rozpad zásahů.")
                        .font(.system(size: 13))
                        .foregroundStyle(.white.opacity(0.45))
                }
                .padding(16)
            }
        }
    }

    @ViewBuilder
    private func boardLink(name: String, label: String, photo: Data?, asset: String?, darts: [Dart]) -> some View {
        let face = VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                H2HFace(name: name, photo: photo, asset: asset, size: 24)
                Text(label)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Spacer(minLength: 0)
            }
            if darts.isEmpty {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Color.white.opacity(0.05))
                    .aspectRatio(1, contentMode: .fit)
                    .overlay {
                        Text("Bez přesných hodů")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.45))
                            .multilineTextAlignment(.center)
                            .padding(8)
                    }
            } else {
                TouchDartboard(marks: darts, interactive: false, showMarkNumbers: false) { _ in }
                    .allowsHitTesting(false)
                    .padding(6)
                    .background(BoardFace.plate, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                H2HPanelLabel(text: h2hCount(darts.count, "šipka", "šipky", "šipek").uppercased())
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)

        if darts.isEmpty {
            face
        } else {
            NavigationLink {
                HeatmapView(darts: darts, title: name)
            } label: {
                face
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: Historie

    private var historySection: some View {
        let matches = historyMatches
        let title = series.played > matches.count ? "Posledních \(matches.count) zápasů" : "Historie zápasů"
        return OverviewSection(title: title, symbol: "clock.arrow.circlepath") {
            if matches.isEmpty {
                Text("Zatím žádný společný zápas")
                    .font(.system(size: 15))
                    .foregroundStyle(.white.opacity(0.5))
                    .padding(18)
            } else {
                LazyVStack(spacing: 0) {
                    ForEach(Array(matches.enumerated()), id: \.element.id) { index, match in
                        if index > 0 {
                            Rectangle()
                                .fill(Color.white.opacity(0.08))
                                .frame(height: 1)
                                .padding(.leading, 62)
                        }
                        resultRow(match)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func resultRow(_ match: Match) -> some View {
        let outcome = series.outcome(of: match, me: me)
        let date = match.completedAt ?? match.createdAt
        let tone = h2hOutcomeColor(outcome)
        let content = HStack(spacing: 14) {
            Text(outcome.short)
                .font(.system(size: 13, weight: .black).width(.expanded))
                .foregroundStyle(outcome == .loss ? .white : .black)
                .frame(width: 32, height: 32)
                .background(outcome == .draw ? Color.white.opacity(0.7) : tone, in: Circle())
            VStack(alignment: .leading, spacing: 3) {
                Text(series.scoreLine(of: match, me: me))
                    .font(.system(size: 17, weight: .heavy).width(.expanded))
                    .monospacedDigit()
                    .foregroundStyle(outcome == .draw ? .white : tone)
                Text("\(match.config.mode.shortTitle) · \(date.formatted(date: .abbreviated, time: .shortened))")
                    .font(.system(size: 13))
                    .foregroundStyle(.white.opacity(0.5))
            }
            Spacer(minLength: 8)
            if onSelectMatch != nil {
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.3))
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(outcome.title), \(series.scoreLine(of: match, me: me)), \(match.config.mode.shortTitle), \(date.formatted(date: .abbreviated, time: .shortened))")

        if let onSelectMatch {
            Button { onSelectMatch(match.id) } label: { content }
                .buttonStyle(.plain)
        } else {
            content
        }
    }
}

// MARK: - Seznam / náhledy

private struct RivalRow: View {
    @EnvironmentObject private var store: AppStore
    let series: HeadToHead

    /// Skóre v akcentu, když vedeš, v červené, když prohráváš.
    private var tint: Color {
        if series.myWins > series.theirWins { return Theme.brand }
        if series.myWins < series.theirWins { return h2hLoss }
        return .white
    }

    private var opponentPhoto: Data? {
        if series.isGhost { return store.profile?.photoJPEG }
        guard case .person(let id) = series.key.kind else { return nil }
        return store.photo(for: id)
    }

    var body: some View {
        HStack(spacing: 12) {
            face
            .overlay(alignment: .bottomTrailing) {
                if let level = series.opponentBotLevel {
                    Text("\(level)")
                        .font(.system(size: 10, weight: .heavy))
                        .monospacedDigit()
                        .foregroundStyle(Theme.brandBlack)
                        .frame(minWidth: 18, minHeight: 18)
                        .background(Theme.brand, in: Circle())
                        .overlay(Circle().strokeBorder(Color(white: 0.085), lineWidth: 2))
                        .offset(x: 3, y: 3)
                }
            }

            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .firstTextBaseline) {
                    Text(series.opponentName)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    Spacer(minLength: 8)
                    Text("\(series.myWins) : \(series.theirWins)")
                        .font(.system(size: 17, weight: .heavy).width(.expanded))
                        .monospacedDigit()
                        .foregroundStyle(tint)
                }
                HStack(spacing: 8) {
                    Text(subtitle)
                        .font(.system(size: 13))
                        .foregroundStyle(.white.opacity(0.5))
                        .lineLimit(1)
                    Spacer(minLength: 8)
                    formDots
                }
                bar
            }

            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.white.opacity(0.3))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(series.opponentName), \(series.myWins) ku \(series.theirWins), \(series.standingTitle)")
    }

    private var face: some View {
        H2HFace(
            name: series.opponentName,
            photo: opponentPhoto,
            asset: series.opponentBotLevel.map { BotLevel.get($0).photo },
            size: 46
        )
    }

    private var bar: some View {
        let total = max(series.myWins + series.theirWins, 1)
        return GeometryReader { proxy in
            HStack(spacing: 2) {
                Capsule()
                    .fill(Theme.brand)
                    .frame(width: max(series.myWins > 0 ? 4 : 0, (proxy.size.width - 2) * CGFloat(series.myWins) / CGFloat(total)))
                Capsule()
                    .fill(series.theirWins > 0 ? h2hLoss.opacity(0.85) : Color.white.opacity(0.12))
            }
        }
        .frame(height: 4)
        .accessibilityHidden(true)
    }

    private var formDots: some View {
        let outcomes = Array(series.outcomesChronological(me: store.profile?.id ?? UUID()).suffix(5))
        return HStack(spacing: 4) {
            ForEach(Array(outcomes.enumerated()), id: \.offset) { _, outcome in
                Circle()
                    .fill(dot(outcome))
                    .frame(width: 7, height: 7)
            }
        }
        .accessibilityHidden(true)
    }

    private func dot(_ outcome: H2HOutcome) -> Color { h2hOutcomeColor(outcome) }

    private var subtitle: String {
        let games = h2hCount(series.played, "zápas", "zápasy", "zápasů")
        if let level = series.opponentBotLevel { return "Bot · Lv. \(level) · \(games)" }
        if series.isGhost { return "Ghost · \(games)" }
        return games
    }
}

/// Kompaktní náhled vzájemné bilance (např. v detailu zápasu).
struct HeadToHeadPreviewCard: View {
    @EnvironmentObject private var store: AppStore
    let series: HeadToHead

    private var tint: Color { h2hStandingTint(mine: series.myWins, theirs: series.theirWins) }

    private var opponentPhoto: Data? {
        if series.isGhost { return store.profile?.photoJPEG }
        guard case .person(let id) = series.key.kind else { return nil }
        return store.photo(for: id)
    }

    var body: some View {
        HStack(spacing: 14) {
            ZStack(alignment: .bottomLeading) {
                Avatar(
                    name: series.opponentName,
                    bot: series.opponentBotLevel != nil || series.isGhost,
                    size: 44,
                    photo: opponentPhoto,
                    asset: series.opponentBotLevel.map { BotLevel.get($0).photo }
                )
                .offset(x: 16)
                Avatar(name: store.profile?.name ?? "Já", size: 28, photo: store.profile?.photoJPEG)
                    .overlay(Circle().strokeBorder(Theme.card, lineWidth: 2))
            }
            .frame(width: 62, height: 48, alignment: .bottomLeading)
            VStack(alignment: .leading, spacing: 3) {
                Text(series.opponentName)
                    .font(.headline)
                    .lineLimit(1)
                Text("\(series.standingTitle) · \(series.recordLine)")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(tint)
            }
            Spacer()
            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.tertiary)
        }
        .padding(14)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(tint.opacity(0.28), lineWidth: 1)
        )
    }
}

/// Vstup do H2H hubu z Profilu.
struct HeadToHeadProfileEntry: View {
    @EnvironmentObject private var store: AppStore

    private var rivals: [HeadToHead] {
        guard let me = store.profile?.id else { return [] }
        return HeadToHead.rivals(from: store.matches, me: me)
    }

    private var totalWins: Int { rivals.reduce(0) { $0 + $1.myWins } }
    private var totalLosses: Int { rivals.reduce(0) { $0 + $1.theirWins } }
    private var standingTint: Color { h2hStandingTint(mine: totalWins, theirs: totalLosses) }

    var body: some View {
        NavigationLink {
            HeadToHeadListView()
        } label: {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top) {
                    Image(systemName: "person.line.dotted.person.fill")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(standingTint)
                        .frame(width: 36, height: 36)
                        .background(standingTint.opacity(0.14), in: Circle())
                    Spacer(minLength: 8)
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.tertiary)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("Head-to-Head")
                        .font(.headline)
                    if rivals.isEmpty {
                        Text("Zatím bez vzájemných zápasů")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                    } else {
                        Text("\(totalWins) : \(totalLosses)")
                            .font(.title3.weight(.heavy))
                            .monospacedDigit()
                            .foregroundStyle(standingTint)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .topLeading)
            .padding(14)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(Theme.stroke, lineWidth: 0.5)
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityHint("Otevře vzájemné bilance")
    }

    private var accessibilityLabel: String {
        if rivals.isEmpty { return "Head-to-Head" }
        return "Head-to-Head, \(totalWins) ku \(totalLosses)"
    }
}

#if DEBUG
#Preview("Seznam") {
    NavigationStack { HeadToHeadListView() }.dartiqoPreview()
}
#Preview("Detail") {
    NavigationStack {
        HeadToHeadDetailView(rivalKey: PreviewSupport.sampleHeadToHead.key)
    }
    .dartiqoPreview()
}
#Preview("Před zápasem") {
    HeadToHeadPregameView(
        series: PreviewSupport.sampleHeadToHead,
        myName: "Ty",
        myPhoto: nil,
        theirPhoto: nil,
        onContinue: {},
        onCancel: {}
    )
    .dartiqoPreview()
}
#Preview("První vzájemný zápas") {
    HeadToHeadPregameView(
        series: .empty(key: RivalKey(kind: .person(UUID())), name: "Novák"),
        myName: "Ty",
        myPhoto: nil,
        theirPhoto: nil,
        onContinue: {},
        onCancel: {}
    )
    .dartiqoPreview()
}
#endif
