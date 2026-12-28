import SwiftUI
import Charts

/// Profil hráče. Otevírá se zoomem z avataru na domovské obrazovce.
/// Nahoře velký avatar a jméno, pod tím seznam stránek profilu.
/// Stav tahu a rozsvícení drží tenhle pohled, obsah jsou samostatné části,
/// které se při tahu ani při animaci nepřepočítávají.
struct ProfileView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(ProfileZoom.self) private var zoom
    /// Obsah je odscrollovaný úplně nahoru, jen tehdy tah dolů zavírá profil.
    @State private var atTop = true
    /// Rozhodnutí pro právě běžící tah: nil = ještě nevíme, true = zavírá profil, false = scroll.
    @State private var dragClosing: Bool?
    /// Běží tah prstem. Systém ho umí zrušit bez onEnded, pak se karta musí vrátit.
    @GestureState private var fingerDown = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// Po doletu zoomu se pozadí i avatar rozsvítí barvou značky.
    @State private var lit = false
    /// Celá záře naskakuje rovnoměrně, roh vpravo nahoře k tomu krátce blikne dřív. Měřeno z předlohy.
    @State private var glowShown = false
    @State private var cornerFlash = false
    /// Záblesk teček kolem avataru, který se pak rozplyne do stran.
    /// Po rozsvícení od avataru pravidelně odjíždí vlna rozsvícených teček.
    @State private var pulsing = false
    /// Výběr avataru po klepnutí na fotku.
    @State private var showAvatar = false
    /// Kde je fotka v profilu, ať z ní karta avataru vyroste.
    @State private var avatarFrame: CGRect = .zero
    /// Čísla do řádků, spočítaná jednou při otevření.
    @State private var summary: ProfileSummary?
    @State private var page = PageShape.last

    var body: some View {
        ZStack(alignment: .top) {
            Color.black
                .ignoresSafeArea()
            ProfileHeroBackground(shown: glowShown, flash: cornerFlash)
                .ignoresSafeArea()
            ScrollView {
                VStack(spacing: 0) {
                    ProfileHero(
                        lit: lit,
                        pulsing: pulsing && zoom.rootVisible && !zoom.dragging,
                        onAvatarTap: {
                            store.tapHaptic()
                            showAvatar = true
                        },
                        onAvatarFrame: { avatarFrame = $0 }
                    )
                        .padding(.bottom, 34)
                    ProfileRows(summary: summary ?? zoom.summary ?? .empty, pairs: page != .phone)
                }
                .padding(.bottom, 40)
                .frame(maxWidth: page == .phone ? 700 : 1080)
                .frame(maxWidth: .infinity)
            }
            .tracksPage($page)
            .scrollIndicators(.hidden)
            .onScrollGeometryChange(for: Bool.self) { geometry in
                geometry.contentOffset.y + geometry.contentInsets.top <= 1
            } action: { _, top in
                atTop = top
            }
            .scrollDisabled(zoom.dragging)
            .simultaneousGesture(dismissDrag)

            if showAvatar {
                AvatarPicker(isPresented: $showAvatar, source: avatarFrame)
                    .zIndex(10)
            }
        }
        .coordinateSpace(.named(ProfileDotGrid.space))
        // Zavírací X profilu se při výběru avataru schová za rozmazané pozadí.
        .onChange(of: showAvatar) { _, open in zoom.rootVisible = !open }
        .toolbarVisibility(.hidden, for: .navigationBar)
        .onAppear {
            zoom.rootVisible = true
            if summary == nil { summary = zoom.summary ?? ProfileSummary.make(store) }
        }
        .onDisappear { zoom.rootVisible = false }
        .onChange(of: fingerDown) { _, down in
            if !down {
                dragClosing = nil
                zoom.dragCancelled()
            }
        }
        .navigationDestination(isPresented: $store.openFriends) {
            FriendsView()
        }
        .task { await lightUp() }
        .task { await store.refreshAccountFriends() }
    }

    /// Tah dolů, když je obsah nahoře: karta jde za prstem a po puštění se buď zavře do avataru, nebo odpruží zpátky.
    private var dismissDrag: some Gesture {
        DragGesture(minimumDistance: 8, coordinateSpace: .global)
            .updating($fingerDown) { _, down, _ in down = true }
            .onChanged { value in
                if dragClosing == nil {
                    let t = value.translation
                    dragClosing = atTop && t.height > 0 && t.height > abs(t.width)
                }
                guard dragClosing == true else { return }
                zoom.dragChanged(start: value.startLocation, translation: value.translation)
            }
            .onEnded { value in
                defer { dragClosing = nil }
                guard dragClosing == true else { return }
                if zoom.dragEnded(translation: value.translation, predicted: value.predictedEndTranslation) {
                    store.tapHaptic()
                    store.showProfile = false
                }
            }
    }

    /// Stejné pořadí jako v předloze: zoom doletí, kolem avataru blikne rastr teček,
    /// barva se rozleje z pravého horního rohu a tečky se rozplynou.
    private func lightUp() async {
        guard !lit else { return }
        if reduceMotion {
            withAnimation(.easeInOut(duration: 0.4)) {
                lit = true
                glowShown = true
            }
            return
        }
        // Předloha: barva naskočí ~0,1 s po doletu zoomu. Levý okraj roste rovnoměrně
        // (0,1 s → 14 %, 0,6 s → 39 %, 1,1 s → 72 %, 1,6 s → 100 %), pravý horní roh je napřed
        // (0,1 s → 51 %, 0,6 s → 81 %). Žádná putující hrana.
        try? await Task.sleep(for: .milliseconds(380))
        // První vlna teček vyjede od avataru hned se světlem, jako v předloze, pak se opakuje.
        pulsing = true
        withAnimation(.timingCurve(0.3, 0.15, 0.55, 1, duration: 1.9)) { glowShown = true }
        withAnimation(.easeOut(duration: 0.18)) { cornerFlash = true }
        withAnimation(.easeInOut(duration: 1.5)) { lit = true }
        Task {
            try? await Task.sleep(for: .milliseconds(450))
            withAnimation(.easeInOut(duration: 1.4)) { cornerFlash = false }
        }
    }
}

// MARK: - Hlavička

/// Fotka se při stisku lehce zmáčkne, ať je vidět, že jde klepnout.
private struct AvatarPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.94 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

private struct ProfileHero: View {
    @EnvironmentObject private var store: AppStore
    var lit: Bool
    var pulsing: Bool
    var onAvatarTap: () -> Void = {}
    var onAvatarFrame: (CGRect) -> Void = { _ in }

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                // Tečky jedou i pod avatarem, ať je vidět, jak se lámou ve skle.
                ProfileDotPulse(active: pulsing, hole: 0)
                    .frame(width: 680, height: 680)
                    .frame(width: 110, height: 110)
                Button(action: onAvatarTap) {
                    ProfileGlassBadge(size: 110, lit: lit)
                        .contentShape(Circle())
                        .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { onAvatarFrame($0) }
                }
                .buttonStyle(AvatarPressStyle())
                .accessibilityLabel("Změnit avatar")
            }
            .padding(.bottom, 32)
            Text(store.profile?.name ?? "Hráč")
                .font(.system(size: 44, weight: .black).width(.expanded))
                .kerning(-1.4)
                .foregroundStyle(ProfileChrome.gradient)
                .lineLimit(1)
                .minimumScaleFactor(0.45)
                .padding(.horizontal, 24)
            Text(memberSince)
                .font(.system(size: 14, weight: .regular))
                .kerning(0.4)
                .foregroundStyle(.white.opacity(0.42))
                .padding(.top, 6)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 40)
        .accessibilityElement(children: .combine)
    }

    private var memberSince: String {
        let date = store.profile?.createdAt ?? Date()
        let months = ["ledna", "února", "března", "dubna", "května", "června",
                      "července", "srpna", "září", "října", "listopadu", "prosince"]
        let parts = Calendar.current.dateComponents([.month, .year], from: date)
        let month = months[max(1, min(12, parts.month ?? 1)) - 1]
        return "V Dartiqo od \(month) \(parts.year ?? 2026)"
    }
}

// MARK: - Řádky

/// Hodnoty řádků profilu. Počítají se jednou, ne při každém překreslení:
/// projít všechny hody a vzájemné zápasy je drahé a při animaci by to škubalo.
struct ProfileSummary: Equatable {
    var average = "—"
    /// Karta statistik X01 za celou dobu.
    var winRate = "—"
    var oneEighties = "0"
    var highestCheckout = "—"
    var matches = 0
    /// Průměry posledních zápasů pro graf formy, nejstarší první.
    var form: [Double] = []
    var milestones: [Milestone] = []
    var headToHead: String?
    /// Vzájemné zápasy: celková bilance a poslední soupeři.
    var h2hWins = 0
    var h2hLosses = 0
    var rivals: [RivalSummary] = []
    var level = 1
    var xp = ""
    var completion = "—"
    var streak = "—"

    static let empty = ProfileSummary()

    @MainActor
    static func make(_ store: AppStore) -> ProfileSummary {
        var summary = ProfileSummary()
        let visits = store.ownVisits
        let darts = visits.reduce(0) { $0 + $1.darts.count }
        if darts > 0 {
            let average = Double(visits.reduce(0) { $0 + $1.credited }) * 3 / Double(darts)
            summary.average = "Ø " + String(format: "%.1f", average)
        }
        let bestCheckout = visits.filter(\.checkout).map(\.credited).max() ?? 0
        let matched180 = visits.contains { $0.credited == 180 }
        let trained180 = store.trainingHistory.contains { ($0.result?.oneEighties ?? 0) > 0 }
        var items: [Milestone] = [
            Milestone(title: "První zápas", symbol: "shoeprints.fill", done: !store.matches.isEmpty),
            Milestone(title: "První výhra", symbol: "trophy.fill", done: store.wins > 0),
            Milestone(title: "Maximum 180", symbol: "flame.fill", done: matched180 || trained180),
            Milestone(title: "Zavření 100+", symbol: "sparkles", done: bestCheckout >= 100),
            Milestone(title: "20 zápasů", symbol: "medal.fill", done: store.matches.count >= 20)
        ]
        items += TrainingAchievements.keys.map { key in
            Milestone(title: TrainingAchievements.title(key), symbol: TrainingAchievements.symbol(key), done: store.trainingUnlocked(key))
        }
        summary.milestones = items
        if let me = store.profile?.id {
            let rivals = HeadToHead.rivals(from: store.matches, me: me)
            if !rivals.isEmpty {
                summary.headToHead = "\(rivals.reduce(0) { $0 + $1.myWins }) : \(rivals.reduce(0) { $0 + $1.theirWins })"
            }
            summary.h2hWins = rivals.reduce(0) { $0 + $1.myWins }
            summary.h2hLosses = rivals.reduce(0) { $0 + $1.theirWins }
            summary.rivals = rivals.map { series in
                var person: UUID?
                if case .person(let id) = series.key.kind { person = id }
                return RivalSummary(
                    id: series.id,
                    name: series.opponentName,
                    wins: series.myWins,
                    losses: series.theirWins,
                    personID: person,
                    ghost: series.isGhost,
                    botAsset: series.opponentBotLevel.map { BotLevel.get($0).photo }
                )
            }
        }
        if let me = store.profile?.id {
            let stats = PlayerStats.make(matches: store.matches, playerID: me, mode: .x01, range: nil)
            summary.matches = stats.matches
            if stats.competitiveMatches > 0 { summary.winRate = "\(Int(stats.winRate.rounded())) %" }
            summary.oneEighties = "\(stats.n180)"
            if stats.checkout.highest > 0 { summary.highestCheckout = "\(stats.checkout.highest)" }
            summary.form = stats.timeline.suffix(14).map(\.average)
        }
        let progress = PlayerLevel.progress(forXP: store.xp)
        summary.level = PlayerLevel.level(forXP: store.xp)
        summary.xp = "\(progress.intoLevel) / \(progress.needed) XP"
        if let rate = store.matchCompletion.percent {
            summary.completion = "\(Int(rate.rounded())) %"
        }
        let days = store.trainingStreak
        switch days {
        case 0: summary.streak = "—"
        case 1: summary.streak = "1 den"
        case 2...4: summary.streak = "\(days) dny"
        default: summary.streak = "\(days) dní"
        }
        return summary
    }
}

private struct ProfileRows: View {
    @EnvironmentObject private var store: AppStore
    var summary: ProfileSummary
    /// Karty po dvou vedle sebe, v řadě stejně vysoké.
    var pairs = false
    @ObservedObject private var moments = MomentStore.shared

    private var momentCount: String? { moments.moments.isEmpty ? nil : "\(moments.moments.count)" }

    var body: some View {
        let milestones = summary.milestones
        VStack(spacing: 0) {
            EvenGrid(columns: pairs ? 2 : 1, gap: 16) {
                ProfileStatsCard(summary: summary)
                    .padding(.bottom, pairs ? 0 : 14)
                ProfileFriendsCard()
                    .padding(.bottom, pairs ? 0 : 14)
                ProfileHeadToHeadCard(summary: summary)
                    .padding(.bottom, pairs ? 0 : 14)
                VStack(spacing: 0) {
                    ProfileGroup {
                        ProfileLink(symbol: "film.stack", title: "Moments", value: momentCount, isLast: false) {
                            MomentsView()
                        }
                        ProfileLink(symbol: "rosette", title: "Milníky", value: "\(milestones.filter(\.done).count)/\(milestones.count)", isLast: true) {
                            MilestonesView(items: milestones)
                        }
                    }
                    if pairs { Spacer(minLength: 16) }
                    // Nastavení úplně dole, odděleně od obsahu profilu.
                    ProfileGroup {
                        ProfileLink(symbol: "gearshape.fill", title: "Nastavení", value: nil, isLast: true) {
                            SettingsView()
                        }
                    }
                    .padding(.top, pairs ? 0 : 32)
                }
            }
            .environment(\.profileCardEdge, pairs ? 0 : 20)
            .padding(.horizontal, pairs ? 24 : 0)
            ProfileFooter()
                .frame(maxWidth: 700)
        }
    }
}

private extension EnvironmentValues {
    /// Okraj karet profilu po stranách. Vedle sebe ho drží mřížka.
    @Entry var profileCardEdge: CGFloat = 20
}

// MARK: - Karta Head-to-Head

struct RivalSummary: Equatable, Identifiable {
    var id: String
    var name: String
    var wins: Int
    var losses: Int
    var personID: UUID?
    var ghost: Bool
    var botAsset: String?
}

/// Vzájemné zápasy: celková bilance velkým písmem a poslední soupeři s pruhem výher a proher.
private struct ProfileHeadToHeadCard: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.profileCardEdge) private var edge
    var summary: ProfileSummary

    private static let loss = Color(red: 1, green: 0.36, blue: 0.33)

    var body: some View {
        NavigationLink {
            HeadToHeadListView()
        } label: {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 8) {
                    Image(systemName: "person.line.dotted.person.fill")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(Theme.brand)
                    Text("HEAD-TO-HEAD")
                        .font(.system(size: 13, weight: .semibold))
                        .kerning(1.2)
                        .foregroundStyle(.white.opacity(0.6))
                    if !summary.rivals.isEmpty {
                        Text("\(summary.rivals.count) \(rivalWord(summary.rivals.count))")
                            .font(.system(size: 13))
                            .foregroundStyle(.white.opacity(0.35))
                    }
                    Spacer(minLength: 8)
                    Image(systemName: "arrowtriangle.right.fill")
                        .font(.system(size: 10))
                        .foregroundStyle(.white.opacity(0.55))
                }
                if summary.rivals.isEmpty {
                    Text("Zahraj si s kamarádem nebo botem a uvidíš tu vzájemné bilance.")
                        .font(.system(size: 15))
                        .foregroundStyle(.white.opacity(0.5))
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    total
                    VStack(spacing: 12) {
                        ForEach(summary.rivals.prefix(3)) { rival in
                            row(rival)
                        }
                    }
                }
            }
            .padding(18)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(Color(white: 0.085), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .padding(.horizontal, edge)
        }
        .buttonStyle(ProfileCardButtonStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(summary.rivals.isEmpty
            ? "Head-to-Head, zatím bez vzájemných zápasů"
            : "Head-to-Head, celkem \(summary.h2hWins) výher a \(summary.h2hLosses) proher")
        .accessibilityAddTraits(.isButton)
    }

    private var total: some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Text("\(summary.h2hWins)")
                .foregroundStyle(Theme.brand)
            Text(":")
                .foregroundStyle(.white.opacity(0.3))
            Text("\(summary.h2hLosses)")
                .foregroundStyle(.white)
            Text("výhry : prohry")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(.white.opacity(0.4))
                .padding(.leading, 4)
        }
        .font(.system(size: 34, weight: .heavy))
        .monospacedDigit()
    }

    private func row(_ rival: RivalSummary) -> some View {
        let played = max(1, rival.wins + rival.losses)
        return HStack(spacing: 12) {
            face(rival)
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(rival.name)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    Spacer(minLength: 8)
                    Text("\(rival.wins) : \(rival.losses)")
                        .font(.system(size: 15, weight: .bold))
                        .monospacedDigit()
                        .foregroundStyle(rival.wins > rival.losses ? Theme.brand : (rival.wins < rival.losses ? Self.loss : .white))
                }
                GeometryReader { proxy in
                    HStack(spacing: 2) {
                        Capsule()
                            .fill(Theme.brand)
                            .frame(width: max(rival.wins > 0 ? 4 : 0, (proxy.size.width - 2) * CGFloat(rival.wins) / CGFloat(played)))
                        Capsule()
                            .fill(Self.loss.opacity(0.85))
                    }
                }
                .frame(height: 4)
            }
        }
    }

    private func face(_ rival: RivalSummary) -> some View {
        let size: CGFloat = 36
        return ZStack {
            if let asset = rival.botAsset {
                Image(asset)
                    .resizable()
                    .scaledToFill()
            } else if let data = photo(rival), let image = ProfilePhoto.thumbnail(data, key: rivalKey(rival)) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                Circle().fill(Color(white: 0.2))
                Text(ProfileBadge.initials(rival.name))
                    .font(.system(size: size * 0.36, weight: .bold))
                    .foregroundStyle(.white)
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .accessibilityHidden(true)
    }

    private func photo(_ rival: RivalSummary) -> Data? {
        if rival.ghost { return store.profile?.photoJPEG }
        return rival.personID.flatMap { store.photo(for: $0) }
    }

    /// Stálý klíč pro mezipaměť fotek, odvozený z id soupeře.
    private func rivalKey(_ rival: RivalSummary) -> UUID {
        rival.personID ?? UUID(uuidString: "00000000-0000-0000-0000-\(String(format: "%012x", abs(rival.id.hashValue) % 0xFFFFFFFFFFFF))") ?? UUID()
    }

    private func rivalWord(_ count: Int) -> String {
        switch count {
        case 1: return "soupeř"
        case 2...4: return "soupeři"
        default: return "soupeřů"
        }
    }
}

// MARK: - Karta statistik

/// Statistiky hned na očích: hlavní čísla a graf formy. Klepnutí otevře všechny statistiky.
private struct ProfileStatsCard: View {
    @Environment(\.profileCardEdge) private var edge
    var summary: ProfileSummary

    var body: some View {
        NavigationLink {
            PlayerStatsView()
        } label: {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 8) {
                    Image(systemName: "chart.bar.xaxis")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(Theme.brand)
                    Text("STATISTIKY")
                        .font(.system(size: 13, weight: .semibold))
                        .kerning(1.2)
                        .foregroundStyle(.white.opacity(0.6))
                    Text("X01 · \(summary.matches) \(matchWord)")
                        .font(.system(size: 13))
                        .foregroundStyle(.white.opacity(0.35))
                    Spacer(minLength: 8)
                    Image(systemName: "arrowtriangle.right.fill")
                        .font(.system(size: 10))
                        .foregroundStyle(.white.opacity(0.55))
                }
                HStack(alignment: .firstTextBaseline, spacing: 14) {
                    figure(summary.average.replacingOccurrences(of: "Ø ", with: ""), "průměr", highlight: true)
                    figure(summary.winRate, "výhry")
                    figure(summary.oneEighties, "180")
                    figure(summary.highestCheckout, "max. zavření")
                }
                if summary.form.count >= 2 {
                    formChart
                }
            }
            .padding(18)
            .frame(maxHeight: .infinity, alignment: .top)
            .background(Color(white: 0.085), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .padding(.horizontal, edge)
        }
        .buttonStyle(ProfileCardButtonStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Statistiky. Průměr \(summary.average), výhry \(summary.winRate), 180 \(summary.oneEighties)×, nejvyšší zavření \(summary.highestCheckout).")
        .accessibilityAddTraits(.isButton)
    }

    private var matchWord: String {
        switch summary.matches {
        case 1: return "zápas"
        case 2...4: return "zápasy"
        default: return "zápasů"
        }
    }

    private func figure(_ value: String, _ label: String, highlight: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(value)
                .font(.system(size: highlight ? 28 : 22, weight: .heavy))
                .monospacedDigit()
                .foregroundStyle(highlight ? Theme.brand : .white)
                .lineLimit(1)
                .minimumScaleFactor(0.55)
            Text(label)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.white.opacity(0.45))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var formChart: some View {
        let points = Array(summary.form.enumerated())
        let low = (summary.form.min() ?? 0) - 4
        let high = (summary.form.max() ?? 0) + 4
        return VStack(alignment: .leading, spacing: 6) {
            Chart(points, id: \.offset) { index, value in
                AreaMark(x: .value("Zápas", index), yStart: .value("Spodek", low), yEnd: .value("Průměr", value))
                    .foregroundStyle(LinearGradient(colors: [Theme.brand.opacity(0.32), Theme.brand.opacity(0)], startPoint: .top, endPoint: .bottom))
                    .interpolationMethod(.catmullRom)
                LineMark(x: .value("Zápas", index), y: .value("Průměr", value))
                    .foregroundStyle(Theme.brand)
                    .lineStyle(StrokeStyle(lineWidth: 2.2, lineCap: .round))
                    .interpolationMethod(.catmullRom)
            }
            .chartXAxis(.hidden)
            .chartYAxis(.hidden)
            .chartYScale(domain: low...high)
            .frame(height: 54)
            Text("Forma · posledních \(summary.form.count) zápasů")
                .font(.system(size: 12))
                .foregroundStyle(.white.opacity(0.35))
        }
        .accessibilityHidden(true)
    }
}

/// Kamarádi jako karta: jejich avatary vedle sebe, počet a čekající žádosti.
private struct ProfileFriendsCard: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.profileCardEdge) private var edge

    private static let shown = 5
    private static let face: CGFloat = 46

    var body: some View {
        let friends = store.friends
        let incoming = store.incomingFriendRequests
        NavigationLink {
            FriendsView()
        } label: {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 8) {
                    Image(systemName: "person.2.fill")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(Theme.brand)
                    Text("KAMARÁDI")
                        .font(.system(size: 13, weight: .semibold))
                        .kerning(1.2)
                        .foregroundStyle(.white.opacity(0.6))
                    if !friends.isEmpty {
                        Text("\(friends.count)")
                            .font(.system(size: 13))
                            .monospacedDigit()
                            .foregroundStyle(.white.opacity(0.35))
                    }
                    Spacer(minLength: 8)
                    Image(systemName: "arrowtriangle.right.fill")
                        .font(.system(size: 10))
                        .foregroundStyle(.white.opacity(0.55))
                }
                if friends.isEmpty {
                    empty
                } else {
                    HStack(spacing: 14) {
                        faces(friends)
                        names(friends)
                    }
                }
                if incoming > 0 {
                    HStack(spacing: 8) {
                        Circle()
                            .fill(Theme.brand)
                            .frame(width: 8, height: 8)
                        Text(requestsText(incoming))
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(Theme.brand)
                    }
                } else if let last = friends.first(where: { $0.lastPlayed != nil }), let date = last.lastPlayed {
                    Text("Naposledy s \(last.name) · \(date.formatted(.relative(presentation: .named)))")
                        .font(.system(size: 13))
                        .foregroundStyle(.white.opacity(0.4))
                        .lineLimit(1)
                }
            }
            .padding(18)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(Color(white: 0.085), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .padding(.horizontal, edge)
        }
        .buttonStyle(ProfileCardButtonStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibility(friends: friends.count, incoming: incoming))
        .accessibilityAddTraits(.isButton)
    }

    /// Avatary se zasouvají přes sebe, každý s černým okrajem, ať jsou od sebe vidět.
    private func faces(_ friends: [Friend]) -> some View {
        let visible = Array(friends.prefix(Self.shown))
        let rest = friends.count - visible.count
        return HStack(spacing: -12) {
            ForEach(Array(visible.enumerated()), id: \.element.id) { index, friend in
                FriendFace(friend: friend, size: Self.face)
                    .zIndex(Double(Self.shown - index))
            }
            if rest > 0 {
                Text("+\(rest)")
                    .font(.system(size: 15, weight: .bold))
                    .monospacedDigit()
                    .foregroundStyle(.white)
                    .frame(width: Self.face, height: Self.face)
                    .background(Color(white: 0.2), in: Circle())
                    .overlay(Circle().strokeBorder(Color(white: 0.085), lineWidth: 3))
            }
        }
    }

    /// Jména vedle avatarů: jeden kamarád i s přezdívkou, víc kamarádů výčtem.
    private func names(_ friends: [Friend]) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            if friends.count == 1, let friend = friends.first {
                Text(friend.name)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.white)
                if let username = friend.username, !username.isEmpty {
                    Text("@\(username)")
                        .font(.system(size: 13))
                        .foregroundStyle(.white.opacity(0.45))
                }
            } else {
                Text(friends.prefix(2).map(\.name).joined(separator: ", "))
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
                if friends.count > 2 {
                    Text("a \(friends.count - 2) \(friends.count - 2 == 1 ? "další" : "dalších")")
                        .font(.system(size: 13))
                        .foregroundStyle(.white.opacity(0.45))
                }
            }
        }
        .lineLimit(1)
    }

    private var empty: some View {
        HStack(spacing: 12) {
            Image(systemName: "person.badge.plus")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(Theme.onAccent)
                .frame(width: Self.face, height: Self.face)
                .background(Theme.brand, in: Circle())
            VStack(alignment: .leading, spacing: 2) {
                Text("Přidej kamaráda")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.white)
                Text("Hledej podle jména nebo přezdívky")
                    .font(.system(size: 13))
                    .foregroundStyle(.white.opacity(0.45))
            }
        }
    }

    private func requestsText(_ count: Int) -> String {
        switch count {
        case 1: return "1 žádost čeká"
        case 2...4: return "\(count) žádosti čekají"
        default: return "\(count) žádostí čeká"
        }
    }

    private func accessibility(friends: Int, incoming: Int) -> String {
        var text = friends == 0 ? "Kamarádi, zatím žádní" : "Kamarádi, \(friends)"
        if incoming > 0 { text += ". \(requestsText(incoming))" }
        return text
    }
}

/// Kulatý avatar kamaráda: fotka, jinak iniciály na barevném podkladu.
private struct FriendFace: View {
    @EnvironmentObject private var store: AppStore
    var friend: Friend
    var size: CGFloat

    var body: some View {
        ZStack {
            if let data = friend.photoJPEG ?? store.photo(for: friend.id), let image = ProfilePhoto.thumbnail(data, key: friend.id) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                Circle().fill(tint)
                Text(ProfileBadge.initials(friend.name))
                    .font(.system(size: size * 0.36, weight: .bold))
                    .foregroundStyle(.black.opacity(0.75))
                    .minimumScaleFactor(0.6)
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .overlay(Circle().strokeBorder(Color(white: 0.085), lineWidth: 3))
        .accessibilityHidden(true)
    }

    /// Stálá barva podle jména, ať má každý kamarád svou.
    private var tint: Color {
        let index = friend.name.unicodeScalars.reduce(0) { $0 &+ Int($1.value) }
        return Theme.playerColor(index)
    }
}

private struct ProfileCardButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .opacity(configuration.isPressed ? 0.85 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.8), value: configuration.isPressed)
    }
}

// MARK: - Avatar

/// Profilová fotka dekódovaná jednou a připravená k vykreslení.
/// Dekódovat JPEG v každém překreslení bylo vidět jako čekání na fotku.
@MainActor
enum ProfilePhoto {
    private static var cached: (data: Data, image: UIImage)?

    private static var thumbnails: [UUID: (data: Data, image: UIImage)] = [:]

    /// Malé fotky kamarádů, dekódované jednou.
    static func thumbnail(_ data: Data, key: UUID) -> UIImage? {
        if let cached = thumbnails[key], cached.data == data { return cached.image }
        guard let decoded = UIImage(data: data) else { return nil }
        let image = decoded.preparingThumbnail(of: CGSize(width: 140, height: 140)) ?? decoded
        thumbnails[key] = (data, image)
        return image
    }

    static func image(_ data: Data?) -> UIImage? {
        guard let data else { return nil }
        if let cached, cached.data == data { return cached.image }
        guard let decoded = UIImage(data: data) else { return nil }
        let image = decoded.preparingForDisplay() ?? decoded
        cached = (data, image)
        return image
    }
}

/// Kulatý avatar profilu: průsvitné kolečko v barvě značky, tečkovaný paprsek uvnitř,
/// skleněný okraj a iniciály. Stejný vzhled na domovské obrazovce i v profilu, aby zoom navazoval.
struct ProfileBadge: View {
    @EnvironmentObject private var store: AppStore
    var size: CGFloat
    /// Nerozsvícený avatar je neutrální šedé sklo s jasnými tečkami, rozsvícený dostane barvu značky.
    var lit = true

    var body: some View {
        let photo = ProfilePhoto.image(store.profile?.photoJPEG)
        ZStack {
            if let photo {
                Image(uiImage: photo)
                    .resizable()
                    .scaledToFill()
            } else {
                Circle()
                    .fill(Color.black)
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [Color.white.opacity(0.10), Color.white.opacity(0.18), Color.white.opacity(0.26)],
                            center: .center,
                            startRadius: 0,
                            endRadius: size / 2
                        )
                    )
                    .opacity(lit ? 0 : 1)
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [Theme.brand.opacity(0.16), Theme.brand.opacity(0.34), Theme.brand.opacity(0.52)],
                            center: .center,
                            startRadius: 0,
                            endRadius: size / 2
                        )
                    )
                    .opacity(lit ? 1 : 0)
                if size >= 60 {
                    ProfileBadgeRays()
                        .padding(size * 0.06)
                        .opacity(lit ? 0.35 : 1)
                }
                Text(initials)
                    .font(.system(size: size * 0.34, weight: .black).width(.expanded))
                    .kerning(-size * 0.012)
                    .foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.35), radius: size * 0.03, y: size * 0.01)
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)
                    .padding(.horizontal, size * 0.12)
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .overlay {
            Circle()
                .strokeBorder(
                    LinearGradient(
                        colors: [.white.opacity(0.6), .white.opacity(0.08), Theme.brand.opacity(0.25), .white.opacity(0.35)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: max(1, size * 0.014)
                )
        }
        .shadow(color: Theme.brand.opacity(size >= 60 ? 0.22 : 0), radius: size * 0.2)
        .accessibilityHidden(true)
    }

    private var initials: String { Self.initials(store.profile?.name) }

    static func initials(_ name: String?) -> String {
        let words = (name ?? "").split(whereSeparator: \.isWhitespace)
        let letters = words.prefix(2).compactMap(\.first).map { String($0).uppercased() }
        return letters.isEmpty ? "?" : letters.joined()
    }
}

/// Velký avatar v profilu: skleněná bublina s iniciálami jako v liště.
/// Sklo láme a odráží všechno pod sebou, záři i pulzující tečky.
struct ProfileGlassBadge: View {
    @EnvironmentObject private var store: AppStore
    var size: CGFloat
    /// Nerozsvícené sklo je čiré, rozsvícené dostane nádech barvy značky.
    var lit = true
    /// V liště se sklo při dotyku nafoukne jako v předloze.
    var interactive = false

    var body: some View {
        let photo = ProfilePhoto.image(store.profile?.photoJPEG)
        ZStack {
            if let photo {
                // Fotka uvnitř bubliny, kolem ní zůstane skleněný prstenec, ve kterém se lámou tečky.
                Image(uiImage: photo)
                    .resizable()
                    .scaledToFill()
                    .frame(width: size * 0.84, height: size * 0.84)
                    .clipShape(Circle())
                    .overlay {
                        Circle()
                            .strokeBorder(.white.opacity(0.35), lineWidth: 1)
                    }
                    .shadow(color: .black.opacity(0.35), radius: size * 0.04, y: size * 0.015)
            } else {
                Text(ProfileBadge.initials(store.profile?.name))
                    .font(.system(size: size * 0.34, weight: .black).width(.expanded))
                    .kerning(-size * 0.012)
                    .foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.3), radius: size * 0.03, y: size * 0.01)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .padding(.horizontal, size * 0.12)
            }
        }
        .frame(width: size, height: size)
        // Čiré sklo: nerozmazává, jen láme a odráží, takže tečky pod ním zůstanou vidět.
        .glassEffect(.clear.tint(Theme.brand.opacity(lit ? 0.08 : 0)).interactive(interactive), in: .circle)
        .animation(.easeInOut(duration: 1.5), value: lit)
        .accessibilityHidden(true)
    }
}

/// Avatar na domovské obrazovce, ze kterého profil vyjíždí. Sám hlásí svou polohu
/// a schová se, když je profil otevřený. Domovská obrazovka se kvůli tomu nepřekresluje.
struct ProfileZoomSourceBadge: View {
    @EnvironmentObject private var store: AppStore
    @Environment(ProfileZoom.self) private var zoom
    var source: ProfileZoom.Source
    var size: CGFloat
    /// Skleněná bublina v liště. Schová se spolu s avatarem, ať po zavření nezůstane prázdné kolečko.
    var glass = false

    var body: some View {
        Group {
            if glass && ProfilePhoto.image(store.profile?.photoJPEG) != nil {
                // V liště stejně jako v profilu: fotka ve skleněné bublině.
                ProfileGlassBadge(size: size, interactive: true)
            } else if glass {
                // Bez fotky skleněná bublina s iniciálami, jako v předloze.
                Text(ProfileBadge.initials(store.profile?.name))
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .frame(width: size, height: size)
                    .glassEffect(.regular.interactive(), in: .circle)
            } else {
                ProfileBadge(size: size)
            }
        }
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { frame in
                zoom.sources[source] = frame
            }
            // Avatar zůstává pořád na místě. Karta ho při otevření zakryje a při zavření do něj zapadne,
            // takže po zavření není ani jeden snímek prázdný.
    }
}

/// Tečky v paprscích uvnitř avataru.
private struct ProfileBadgeRays: View {
    var body: some View {
        Canvas { context, size in
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            let radius = min(size.width, size.height) / 2
            let rays = 44
            for ray in 0..<rays {
                let angle = Double(ray) / Double(rays) * 2 * .pi
                for step in 0..<6 {
                    let distance = radius * (0.38 + Double(step) * 0.11)
                    let point = CGPoint(x: center.x + cos(angle) * distance, y: center.y + sin(angle) * distance)
                    let dot = radius * 0.022
                    let alpha = 0.10 + Double(step) * 0.04
                    context.fill(
                        Path(ellipseIn: CGRect(x: point.x - dot, y: point.y - dot, width: dot * 2, height: dot * 2)),
                        with: .color(.white.opacity(alpha))
                    )
                }
            }
        }
        .accessibilityHidden(true)
    }
}

// MARK: - Pozadí

/// Záře v barvě značky z pravého horního rohu, světelný oblouk a jemný rastr teček.
private struct ProfileHeroBackground: View {
    var shown: Bool
    var flash: Bool

    var body: some View {
        ZStack(alignment: .top) {
            glow
                .opacity(shown ? 1 : 0)
            // Roh vpravo nahoře se rozsvítí dřív než zbytek, pak splyne s celou září.
            RadialGradient(
                stops: [
                    .init(color: Theme.brand.opacity(0.58), location: 0),
                    .init(color: Theme.brand.opacity(0.28), location: 0.5),
                    .init(color: .clear, location: 1)
                ],
                center: UnitPoint(x: 1, y: -0.034),
                startRadius: 0,
                endRadius: 280
            )
            .opacity(flash ? 1 : 0)
            ProfileDotGrid(color: .black.opacity(0.32))
                .mask(
                    LinearGradient(stops: [.init(color: .black, location: 0), .init(color: .black.opacity(0.6), location: 0.45), .init(color: .clear, location: 0.75)], startPoint: .top, endPoint: .bottom)
                )
        }
        .frame(height: 620)
        .frame(maxWidth: .infinity)
        .clipped()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    /// Měřeno z předlohy: nejsilnější barva vpravo nahoře, celá horní část barevná,
    /// pod jménem vlevo už černo a vpravo jen dozvuk.
    private var glow: some View {
        ZStack(alignment: .top) {
            // Naměřeno z pixelů předlohy: eliptická záře z pravého horního rohu, 1,47× širší než vyšší.
            // Pravý okraj: y 40 = 0,90, y 200 = 0,47, y 300 = 0,22, y 380 = 0,08. Levý okraj: y 40 = 0,36, y 200 = 0,09.
            RadialGradient(
                stops: [
                    .init(color: Theme.brand, location: 0),
                    .init(color: Theme.brand.opacity(0.9), location: 0.13),
                    .init(color: Theme.brand.opacity(0.47), location: 0.424),
                    .init(color: Theme.brand.opacity(0.22), location: 0.608),
                    .init(color: Theme.brand.opacity(0.08), location: 0.754),
                    .init(color: Theme.brand.opacity(0.03), location: 0.88),
                    .init(color: .clear, location: 0.98)
                ],
                center: UnitPoint(x: 1, y: -0.034),
                startRadius: 0,
                endRadius: 800
            )
            .frame(height: 911)
            .scaleEffect(x: 1, y: 1 / 1.47, anchor: .top)
            .frame(height: 620, alignment: .top)
        }
    }
}

/// Rastr čtverečků jako v předloze: rozteč 7 pt, čtvereček ~2,2 pt.
private struct ProfileDotGrid: View {
    var color: Color
    var dot: CGFloat = 1.6
    /// Každý čtvereček jinak jasný a jinak velký, jako mihotání v předloze.
    var varied = false
    static let spacing: CGFloat = 7
    /// Souřadnice profilu. Na rozdíl od globálních se nemění, když se karta zmenšuje.
    static let space = "profileDotGrid"

    var body: some View {
        GeometryReader { proxy in
            let origin = proxy.frame(in: .named(Self.space)).origin
            let tile = ProfileDotTile.image(color: color, dot: dot, varied: varied)
            let period = tile.size.width
            // Hotová dlaždice vyplněná vzorem. Tisíce čtverečků po jednom by se kreslily pomalu.
            Rectangle()
                .fill(ImagePaint(image: Image(uiImage: tile)))
                .frame(width: proxy.size.width + period * 2, height: proxy.size.height + period * 2)
                .offset(x: -Self.phase(origin.x, period), y: -Self.phase(origin.y, period))
        }
        .clipped()
    }

    /// Posun dlaždice, aby čtverečky ležely na stejné mřížce v pozadí i ve vlně kolem avataru.
    private static func phase(_ value: CGFloat, _ period: CGFloat) -> CGFloat {
        value - (value / period).rounded(.down) * period
    }
}

/// Dlaždice rastru, vyrobená jednou pro každou barvu a velikost.
/// Pestrá dlaždice má 12 × 12 čtverečků s náhodným jasem a velikostí, ať se vzor neopakuje nápadně.
@MainActor
private enum ProfileDotTile {
    private static var cache: [String: UIImage] = [:]

    static func image(color: Color, dot: CGFloat, varied: Bool) -> UIImage {
        let key = "\(color.description)-\(dot)-\(varied)"
        if let image = cache[key] { return image }
        let spacing = ProfileDotGrid.spacing
        let cells = varied ? 12 : 1
        let side = spacing * CGFloat(cells)
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: side, height: side))
        var seed: UInt64 = 0x9E37_79B9_7F4A_7C15
        func random() -> CGFloat {
            seed = seed &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
            return CGFloat(seed >> 40) / CGFloat(1 << 24)
        }
        let image = renderer.image { context in
            let base = UIColor(color)
            for row in 0..<cells {
                for column in 0..<cells {
                    let size = varied ? dot * (0.72 + 0.28 * random()) : dot
                    let alpha = varied ? 0.3 + 0.7 * random() : 1
                    base.withAlphaComponent(base.cgColor.alpha * alpha).setFill()
                    let center = CGPoint(x: (CGFloat(column) + 0.5) * spacing, y: (CGFloat(row) + 0.5) * spacing)
                    let square = CGRect(x: center.x - size / 2, y: center.y - size / 2, width: size, height: size)
                    UIBezierPath(roundedRect: square, cornerRadius: size * 0.18).fill()
                }
            }
        }
        cache[key] = image
        return image
    }
}

/// Vlna rozsvícených čtverečků, která od avataru vyjede ven a dohasne. Opakuje se, dokud je profil otevřený.
/// Tvar prstence a rychlost jsou z předlohy (~80 pt/s, prstenec ~24 pt). Do každého směru ale dojede
/// jinak daleko a každá další vlna má jiný tvar, ať to pulzuje živě a ne jako kruh od pravítka.
/// Překresluje se jen maska nad hotovým rastrem.
private struct ProfileDotPulse: View {
    var active: Bool
    /// Poloměr avataru. Uvnitř se čtverečky nekreslí.
    var hole: CGFloat
    @State private var start = Date()

    /// Nová vlna každé 3 s.
    private static let period: TimeInterval = 3.0
    private static let speed: CGFloat = 85
    /// Nejkratší a nejdelší dosah vlny od středu avataru.
    private static let minReach: CGFloat = 150
    private static let maxReach: CGFloat = 290
    /// Počet výsečí, ze kterých se prstenec skládá.
    private static let slices = 60
    /// Gaussův profil prstence, sigma ~12 pt.
    private static let profile: [(CGFloat, Double)] = [(-36, 0), (-24, 0.14), (-12, 0.6), (0, 1), (12, 0.6), (24, 0.14), (36, 0)]

    var body: some View {
        ProfileDotGrid(color: .white, dot: 2.2, varied: true)
            .mask {
                TimelineView(.animation(minimumInterval: 1.0 / 60, paused: !active)) { context in
                    Canvas { canvas, size in
                        drawRing(in: &canvas, size: size, date: context.date)
                    }
                }
            }
            .mask {
                Rectangle()
                    .overlay(Circle().frame(width: hole * 2, height: hole * 2).blendMode(.destinationOut))
                    .compositingGroup()
            }
            .opacity(active ? 1 : 0)
            .animation(.easeOut(duration: 0.3), value: active)
            .onChange(of: active) { _, on in
                if on { start = Date() }
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    private func drawRing(in canvas: inout GraphicsContext, size: CGSize, date: Date) {
        let elapsed = max(0, date.timeIntervalSince(start))
        let wave = Int(elapsed / Self.period)
        let time = CGFloat(elapsed.truncatingRemainder(dividingBy: Self.period))
        let radius = hole + 3 + Self.speed * time
        let fadeIn = min(1, time / 0.12)
        let center = CGPoint(x: size.width / 2, y: size.height / 2)
        let outer = radius + 36
        let step = 2 * Double.pi / Double(Self.slices)
        for slice in 0..<Self.slices {
            let from = Double(slice) * step
            let reach = Self.reach(angle: from + step / 2, wave: wave)
            // Do ~55 % dosahu plná síla, pak rychle slábne (předloha: 108 pt → 0,7, 128 pt → 0,2 při dosahu ~150 pt).
            let calm = reach * 0.55
            let strength = Double(fadeIn) * (radius <= calm ? 1 : Double(exp(-(radius - calm) / (reach * 0.16))))
            guard strength > 0.01 else { continue }
            var wedge = Path()
            wedge.move(to: center)
            wedge.addArc(center: center, radius: outer, startAngle: .radians(from), endAngle: .radians(from + step + 0.004), clockwise: false)
            wedge.closeSubpath()
            let stops = Self.profile.map { offset, weight in
                Gradient.Stop(color: .black.opacity(strength * weight), location: max(0, (radius + offset) / outer))
            }
            canvas.fill(wedge, with: .radialGradient(Gradient(stops: stops), center: center, startRadius: 0, endRadius: outer))
        }
    }

    /// Dosah vlny v daném směru. Plynule se mění dokola a pro každou vlnu jinak.
    private static func reach(angle: Double, wave: Int) -> CGFloat {
        var seed = UInt64(truncatingIfNeeded: wave &* 2_654_435_761) &+ 0x9E37_79B9
        func random() -> Double {
            seed = seed &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
            return Double(seed >> 11) / Double(1 << 53)
        }
        let shape = 0.5 * sin(2 * angle + random() * 2 * .pi)
            + 0.3 * sin(3 * angle + random() * 2 * .pi)
            + 0.2 * sin(5 * angle + random() * 2 * .pi)
        let unit = (shape + 1) / 2
        return minReach + CGFloat(unit) * (maxReach - minReach)
    }
}

/// Chromový přechod pro velké jméno.
enum ProfileChrome {
    static let gradient = LinearGradient(
        stops: [
            .init(color: Color(white: 0.97), location: 0),
            .init(color: Color(white: 0.82), location: 0.45),
            .init(color: Color(white: 0.62), location: 0.55),
            .init(color: Color(white: 0.46), location: 1)
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
}

// MARK: - Seznam

private struct ProfileGroup<Content: View>: View {
    @Environment(\.profileCardEdge) private var edge
    @ViewBuilder var content: Content

    var body: some View {
        VStack(spacing: 0) {
            content
        }
        .background(Color(white: 0.085), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .padding(.horizontal, edge)
    }
}

private struct ProfileSectionHeader: View {
    var title: String
    init(_ title: String) { self.title = title }

    var body: some View {
        Text(title.uppercased())
            .font(.system(size: 13, weight: .semibold))
            .kerning(1.2)
            .foregroundStyle(.white.opacity(0.42))
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 25)
            .padding(.bottom, 12)
            .accessibilityAddTraits(.isHeader)
    }
}

private struct ProfileLink<Destination: View>: View {
    var symbol: String
    var title: String
    var value: String?
    var valueTint: Color?
    var isLast = false
    @ViewBuilder var destination: Destination

    var body: some View {
        NavigationLink {
            destination
        } label: {
            ProfileRowLabel(symbol: symbol, title: title, value: value, valueTint: valueTint, chevron: true, isLast: isLast)
        }
        .buttonStyle(ProfileRowButtonStyle())
    }
}

private struct ProfileInfoRow: View {
    var symbol: String
    var title: String
    var value: String
    var isLast = false

    var body: some View {
        ProfileRowLabel(symbol: symbol, title: title, value: value, valueTint: nil, chevron: false, isLast: isLast)
            .accessibilityElement(children: .combine)
    }
}

private struct ProfileRowLabel: View {
    @Environment(\.displayScale) private var displayScale
    var symbol: String
    var title: String
    var value: String?
    var valueTint: Color?
    var chevron: Bool
    var isLast: Bool

    var body: some View {
        HStack(spacing: 0) {
            Image(systemName: symbol)
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 54)
                .padding(.trailing, 6)
                .accessibilityHidden(true)
            Text(title)
                .font(.system(size: 17))
                .foregroundStyle(.white)
                .lineLimit(1)
            Spacer(minLength: 12)
            if let value {
                Text(value)
                    .font(.system(size: 17))
                    .monospacedDigit()
                    .foregroundStyle(valueTint ?? .white.opacity(0.45))
                    .lineLimit(1)
                    .padding(.trailing, chevron ? 20 : 22)
            }
            if chevron {
                Image(systemName: "arrowtriangle.right.fill")
                    .font(.system(size: 10))
                    .foregroundStyle(.white.opacity(0.55))
                    .padding(.trailing, 22)
                    .accessibilityHidden(true)
            }
        }
        .frame(height: 60)
        .contentShape(Rectangle())
        .overlay(alignment: .bottom) {
            if !isLast {
                Rectangle()
                    .fill(Color.white.opacity(0.08))
                    .frame(height: 1 / displayScale)
                    .padding(.leading, 60)
            }
        }
    }
}

private struct ProfileRowButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(Color.white.opacity(configuration.isPressed ? 0.07 : 0))
            .animation(.easeOut(duration: configuration.isPressed ? 0.05 : 0.25), value: configuration.isPressed)
    }
}

// MARK: - Milníky

struct Milestone: Identifiable, Equatable {
    var title: String
    var symbol: String
    var done: Bool
    var id: String { title }
}

struct MilestonesView: View {
    var items: [Milestone]

    var body: some View {
        ScrollView {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 96), spacing: 12)], spacing: 20) {
                ForEach(items) { item in
                    VStack(spacing: 10) {
                        Image(systemName: item.done ? item.symbol : "lock.fill")
                            .font(.title2)
                            .foregroundStyle(item.done ? Theme.onAccent : .secondary)
                            .frame(width: 64, height: 64)
                            .background(item.done ? AnyShapeStyle(Theme.accentFill) : AnyShapeStyle(Color.primary.opacity(0.07)), in: Circle())
                        Text(item.title)
                            .font(.caption.weight(.medium))
                            .multilineTextAlignment(.center)
                            .foregroundStyle(item.done ? .primary : .secondary)
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityValue(item.done ? "Splněno" : "Zamčeno")
                }
            }
            .padding(16)
            .readableWidth()
        }
        .screen()
        .navigationTitle("Milníky")
        .navigationSubtitle("\(items.filter(\.done).count) z \(items.count) splněno")
        .navigationBarTitleDisplayMode(.inline)
    }
}

#if DEBUG
#Preview {
    NavigationStack { ProfileView() }
        .environment(\.colorScheme, .dark)
        .environment(ProfileZoom())
        .dartiqoPreview()
}
#endif
