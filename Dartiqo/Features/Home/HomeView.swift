import SwiftUI
import UIKit

/// Lobby ve stylu herní aplikace. Navigace a tab bar zůstávají systémové.
struct HomeView: View {
    @EnvironmentObject private var store: AppStore
    @State private var preview: LockedPreview?
    @State private var showOnline = false
    @State private var showRanked = false
    @State private var showDaily = false
    @State private var showStreak = false
    @State private var openLocalSetup = false
    @State private var showQuickPlay = false
    @State private var quickSetup: SetupDraft?
    @State private var openQuickSetup = false
    /// Naposledy hraná kariéra pro kartu pod hlavními tlačítky.
    @State private var activeCareer: CareerSummary?
    @State private var launchQuickMatch = false
    /// Jen zápis zdroje zoomu. Čtení `visible` drží malé podřízené pohledy, ať se při otevírání profilu nepřekresluje celá domovská obrazovka.
    @Environment(ProfileZoom.self) private var profileZoom

    private let canvas = Color.black
    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                HomeHero(
                    name: store.profile?.name ?? "Hráč",
                    average: store.ownVisits.isEmpty ? nil : store.average,
                    trend: averageTrend
                )
                    .padding(.bottom, 14)
                // Ranked hned pod hlavičkou, stejně na očích jako lokální hra.
                HomeRankedCard(open: showRanked) {
                    store.tapHaptic()
                    showRanked = true
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 14)
                VStack(spacing: 14) {
                    Button {
                        store.tapHaptic()
                        openLocalSetup = true
                    } label: {
                        Text("Hrát lokálně")
                            .font(.system(size: 19, weight: .bold).width(.expanded))
                            .foregroundStyle(.black)
                            .frame(maxWidth: .infinity)
                            .frame(height: 60)
                            .background(Color.white, in: Capsule())
                    }
                    .buttonStyle(HomePressStyle())
                    HStack(spacing: 12) {
                        Button {
                            store.tapHaptic(.medium)
                            showQuickPlay = true
                        } label: {
                            Label("Rychlá hra", systemImage: "plus")
                                .font(.system(size: 17, weight: .bold).width(.expanded))
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .frame(height: 60)
                                .background(Color(white: 0.12), in: Capsule())
                                .overlay(Capsule().strokeBorder(Color.white.opacity(0.08), lineWidth: 1))
                        }
                        .buttonStyle(HomePressStyle())

                        // Moje hry hned pod rukou: celá historie zápasů a tréninků.
                        NavigationLink {
                            HistoryView()
                        } label: {
                            Label("Moje hry", systemImage: "clock.arrow.circlepath")
                                .font(.system(size: 17, weight: .bold).width(.expanded))
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .frame(height: 60)
                                .background(Color(white: 0.12), in: Capsule())
                                .overlay(Capsule().strokeBorder(Color.white.opacity(0.08), lineWidth: 1))
                        }
                        .buttonStyle(HomePressStyle())
                        .simultaneousGesture(TapGesture().onEnded { store.tapHaptic() })
                        .accessibilityHint("Otevře historii zápasů a tréninků")
                    }
                    // Rozehraná kariéra hned pod hlavními tlačítky, ať je na očích bez scrollování.
                    if let activeCareer {
                        HomeCareerCard(career: activeCareer, reload: loadActiveCareer)
                            .transition(.opacity.combined(with: .scale(scale: 0.97)))
                    }
                }
                .padding(.horizontal, 20)

                HomeActivityCard()
                    .padding(.horizontal, 20)
                    .padding(.top, 34)

                VStack(alignment: .leading, spacing: 12) {
                    Text("MOJE HRY")
                        .font(.system(size: 13, weight: .semibold))
                        .kerning(1.2)
                        .foregroundStyle(.white.opacity(0.42))
                        .padding(.horizontal, 5)
                        .accessibilityAddTraits(.isHeader)
                    RecentGamesCard()
                }
                .padding(.horizontal, 20)
                .padding(.top, 34)

                moreGroup
                    .padding(.top, 34)
            }
            .padding(.bottom, 40)
            .frame(maxWidth: 700)
            .frame(maxWidth: .infinity)
            // Barva značky jede se scrollem: nad obsahem sahá až pod horní lištu.
            .background(alignment: .top) {
                HomeHeroBackground()
                    .offset(y: -HomeHeroBackground.overhang)
            }
        }
        .scrollIndicators(.hidden)
        // Bez rozmazaného pozadí pod lištou: obsah při scrollu jede čistě pod logem a avatarem.
        .scrollEdgeEffectHidden(true, for: .top)
        // Potažení dolů a puštění: čerstvá data z účtu, kapka z ostrůvku mezitím ukazuje načítání.
        .islandRefresh {
            await DartiqoAccount.shared.refresh(into: store)
            await loadActiveCareer()
        }
        .task(id: store.profile?.id) { await loadActiveCareer() }
        .background(canvas.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                // Logo Dartiqo: šipka přiletí do D. Bíle, ať je vidět na žluté.
                AnimatedLogo(size: 32)
                    .accessibilityLabel("Dartiqo")
                    .accessibilityAddTraits(.isHeader)
            }
            .sharedBackgroundVisibility(.hidden)
            // Vedle loga tlačítko do sociální sítě Dartiqo.
            ToolbarItem(placement: .topBarLeading) {
                SocialSwitchButton()
            }
            .sharedBackgroundVisibility(.hidden)
            // Ikona vedle avataru: klepnutím se rozbalí animovaný detail výher a levelu.
            ToolbarItem(placement: .topBarTrailing) {
                HomeStatsButton()
            }
            .sharedBackgroundVisibility(.hidden)
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    openProfile(from: .toolbar)
                } label: {
                    ProfileZoomSourceBadge(source: .toolbar, size: 44, glass: true)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Profil")
            }
            .sharedBackgroundVisibility(.hidden)
        }
        .toolbarColorScheme(.dark, for: .navigationBar)
        .task(id: "\(store.profile?.id.uuidString ?? "")-\(store.matches.count)-\(store.trainingHistory.count)") {
            // Čísla do profilu se spočítají v klidu, ne v okamžiku klepnutí na avatar.
            try? await Task.sleep(for: .milliseconds(400))
            guard !Task.isCancelled else { return }
            profileZoom.summary = ProfileSummary.make(store)
        }
        .fullScreenCover(isPresented: $showOnline) {
            OnlineHomeView()
                .environmentObject(store)
        }
        .fullScreenCover(isPresented: $showRanked) {
            RankedHomeView()
                .environmentObject(store)
        }
        .sheet(item: $preview) { item in
            FeaturePreview(preview: item)
        }
        .sheet(isPresented: $showDaily) {
            DailyChallengeSheet()
                .environmentObject(store)
        }
        .sheet(isPresented: $showStreak) {
            StreakSheet()
                .environmentObject(store)
        }
        .sheet(isPresented: $showQuickPlay) {
            QuickPlaySheet(
                onPick: { draft in
                    showQuickPlay = false
                    quickSetup = draft
                    Task { @MainActor in
                        try? await Task.sleep(nanoseconds: 280_000_000)
                        openQuickSetup = true
                    }
                },
                onResume: {
                    showQuickPlay = false
                    Task { @MainActor in
                        try? await Task.sleep(nanoseconds: 280_000_000)
                        launchQuickMatch = true
                    }
                }
            )
            .environmentObject(store)
        }
        .fullScreenCover(isPresented: $launchQuickMatch) {
            NavigationStack { MatchView() }
                .environmentObject(store)
        }
        .navigationDestination(isPresented: $openLocalSetup) {
            SetupView(mode: .x01, preset: store.lastSetup, coversLiveBar: true)
        }
        .navigationDestination(isPresented: $openQuickSetup) {
            SetupView(
                mode: quickSetup?.config.mode ?? .x01,
                preset: quickSetup,
                coversLiveBar: true,
                startAtOpening: true
            )
        }
        // Tichý návrat ze zápasu: domovská obrazovka se nepřestaví, jen se zavřou průvodci nad ní.
        // Průvodci se zavřou ještě pod zápasem, bez animace, ať při jeho odjetí nevykouknou.
        .onChange(of: store.homeWizardReset) { _, _ in closeWizards() }
        .onChange(of: store.homeGeneration) { _, _ in
            closeWizards()
            launchQuickMatch = false
        }
    }

    private func closeWizards() {
        var quiet = Transaction(animation: nil)
        quiet.disablesAnimations = true
        withTransaction(quiet) {
            openLocalSetup = false
            openQuickSetup = false
            showQuickPlay = false
        }
    }

    private var streakToolbarButton: some View {
        let streak = store.trainingStreak
        return Button {
            showStreak = true
        } label: {
            Image(systemName: "flame.fill")
                .badge(streak)
        }
        .tint(Theme.brand)
        .accessibilityLabel(streak == 0 ? "Série, žádný den v řadě" : "Série, \(trainingDayCount(streak)) v řadě")
    }

    private var dailyToolbarButton: some View {
        let tasks = TrainingDaily.tasks(in: store.trainingHistory, profile: store.profile?.id)
        let done = tasks.filter(\.done).count
        let left = tasks.count - done
        return Button {
            showDaily = true
        } label: {
            Image(systemName: "flag.fill")
                .badge(left)
        }
        .tint(Theme.brand)
        .accessibilityLabel(left == 0 ? "Denní výzva, splněno" : "Denní výzva, \(done) z \(tasks.count)")
    }

    /// Průměr z posledních dohraných X01 zápasů, od nejstaršího po nejnovější: křivka v hlavičce.
    private var averageTrend: [Double] {
        guard let me = store.profile?.id else { return [] }
        return store.x01Matches
            .filter { $0.finished && $0.onlineForfeit != true }
            .sorted { $0.createdAt < $1.createdAt }
            .suffix(20)
            .compactMap { match -> Double? in
                guard let index = match.players.firstIndex(where: { $0.id == me }) else { return nil }
                let average = match.average(for: index)
                return average > 0 ? average : nil
            }
    }

    private func loadActiveCareer() async {
        let latest = await HomeCareerCard.latest(current: activeCareer)
        guard latest != activeCareer else { return }
        withAnimation(.snappy(duration: 0.3)) { activeCareer = latest }
    }

    private func openProfile(from source: ProfileZoom.Source) {
        guard !store.showProfile else { return }
        profileZoom.source = source
        store.tapHaptic()
        store.showProfile = true
    }

    /// Další části aplikace jako mozaika buněk ve stylu karet profilu.
    private var moreGroup: some View {
        let tasks = TrainingDaily.tasks(in: store.trainingHistory, profile: store.profile?.id)
        let done = tasks.filter(\.done).count
        let streak = store.trainingStreak
        return VStack(alignment: .leading, spacing: 12) {
            Text("DALŠÍ")
                .font(.system(size: 13, weight: .semibold))
                .kerning(1.2)
                .foregroundStyle(.white.opacity(0.42))
                .padding(.horizontal, 5)

            NavigationLink { TrainingCenterView() } label: {
                HomeCell(symbol: "scope", label: "TRÉNINK") {
                    HStack(alignment: .bottom) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Trénovat")
                                .font(.system(size: 26, weight: .black).width(.expanded))
                                .kerning(-0.8)
                                .foregroundStyle(.white)
                            Text("Přesnost, výzvy a rekordy")
                                .font(.system(size: 14))
                                .foregroundStyle(.white.opacity(0.45))
                        }
                        Spacer(minLength: 8)
                        Image(systemName: "target")
                            .font(.system(size: 54, weight: .light))
                            .foregroundStyle(Theme.brand.opacity(0.9))
                            .accessibilityHidden(true)
                    }
                }
            }

            HStack(alignment: .top, spacing: 12) {
                Button { showDaily = true } label: {
                    HomeCell(symbol: "flag.fill", label: "VÝZVA") {
                        HStack(spacing: 12) {
                            HomeRing(progress: tasks.isEmpty ? 0 : Double(done) / Double(tasks.count))
                                .frame(width: 52, height: 52)
                                .overlay {
                                    Text(tasks.isEmpty ? "—" : "\(done)/\(tasks.count)")
                                        .font(.system(size: 14, weight: .heavy))
                                        .monospacedDigit()
                                        .foregroundStyle(.white)
                                }
                            Text("Denní\nvýzva")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundStyle(.white)
                                .lineLimit(2)
                        }
                    }
                }
                Button { showStreak = true } label: {
                    HomeCell(symbol: "flame.fill", label: "SÉRIE") {
                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            Text("\(streak)")
                                .font(.system(size: 40, weight: .black).width(.expanded))
                                .monospacedDigit()
                                .foregroundStyle(streak > 0 ? Theme.brand : .white)
                            Text(streak == 1 ? "den" : (2...4).contains(streak) ? "dny" : "dní")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(.white.opacity(0.45))
                        }
                    }
                }
            }
            .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 12) {
                Button { showOnline = true } label: {
                    HomeCell(symbol: "globe", label: "ONLINE") {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("Hrát online")
                                .font(.system(size: 18, weight: .heavy).width(.expanded))
                                .kerning(-0.4)
                                .foregroundStyle(.white)
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)
                            Text("Lobby a kamarádi")
                                .font(.system(size: 13))
                                .foregroundStyle(.white.opacity(0.45))
                                .lineLimit(1)
                        }
                    }
                }
                NavigationLink { CareerHomeView() } label: {
                    HomeCell(symbol: "trophy.fill", label: "KARIÉRA") {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("Kariéra")
                                .font(.system(size: 18, weight: .heavy).width(.expanded))
                                .kerning(-0.4)
                                .foregroundStyle(.white)
                                .lineLimit(1)
                            Text("Až po Tour Card")
                                .font(.system(size: 13))
                                .foregroundStyle(.white.opacity(0.45))
                                .lineLimit(1)
                        }
                    }
                }
            }
            .fixedSize(horizontal: false, vertical: true)

            Button { preview = .tournaments } label: {
                HStack(spacing: 12) {
                    Image(systemName: "flag.2.crossed.fill")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(.white.opacity(0.5))
                    Text("Turnaje")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.6))
                    Spacer()
                    Text("BRZY")
                        .font(.system(size: 12, weight: .bold))
                        .kerning(1)
                        .foregroundStyle(Theme.onAccent)
                        .padding(.horizontal, 10)
                        .frame(height: 24)
                        .background(Theme.brand, in: Capsule())
                }
                .padding(.horizontal, 18)
                .frame(height: 58)
                .background(Color(white: 0.085), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.08), style: StrokeStyle(lineWidth: 1, dash: [5, 4]))
                )
                .contentShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            }
            .accessibilityLabel("Turnaje, brzy")
        }
        .buttonStyle(HomePressStyle())
        .padding(.horizontal, 20)
    }

    private var profileRow: some View {
        let progress = store.levelProgress
        return Button {
            openProfile(from: .card)
        } label: {
            HStack(spacing: 14) {
                ProfileZoomSourceBadge(source: .card, size: 76)
                VStack(alignment: .leading, spacing: 8) {
                    Text(store.profile?.name ?? "Hráč")
                        .font(.title3.bold())
                        .foregroundStyle(.white)
                    levelBadge(progress: progress.fraction, xpInLevel: progress.intoLevel, needed: progress.needed)
                }
                Spacer(minLength: 8)
                VStack(alignment: .trailing, spacing: 2) {
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text("Ø")
                            .font(.title2.weight(.bold))
                            .accessibilityHidden(true)
                        Text(averageText)
                            .font(.system(size: 36, weight: .bold))
                            .monospacedDigit()
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }
                    .foregroundStyle(Theme.brand)
                    Text("průměr")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.white.opacity(0.62))
                    Text(completionText)
                        .font(.caption2.weight(.medium))
                        .monospacedDigit()
                        .foregroundStyle(.white.opacity(0.62))
                        .padding(.top, 2)
                }
            }
            .padding(.top, 8)
            .padding(.bottom, 4)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(store.profile?.name ?? "Hráč"), level \(store.level), \(progress.intoLevel) z \(progress.needed) XP, průměr \(averageText), \(completionText)")
    }

    private func levelBadge(progress: Double, xpInLevel: Int, needed: Int) -> some View {
        HStack(spacing: 8) {
            Text("\(store.level)")
                .font(AppFont.body(14, weight: .heavy))
                .monospacedDigit()
                .foregroundStyle(Theme.onAccent)
                .frame(width: 28, height: 28)
                .background(Theme.brand, in: Circle())

            VStack(alignment: .leading, spacing: 4) {
                Text("Level")
                    .font(AppFont.caption(11, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.55))
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color.white.opacity(0.14))
                        Capsule()
                            .fill(Theme.brand)
                            .frame(width: max(5, geo.size.width * progress))
                    }
                }
                .frame(width: 72, height: 3)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Level \(store.level), \(xpInLevel) z \(needed) XP")
    }

    private var averageText: String {
        store.ownVisits.isEmpty ? "—" : String(format: "%.1f", store.average)
    }

    private var completionText: String {
        guard let percent = store.matchCompletion.percent else { return "dokončeno —" }
        return "dokončeno \(Int(percent.rounded())) %"
    }

    private var actionGrid: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                LobbyCard(
                    title: "Hrát lokálně",
                    detail: "X01 s kamarády nebo boty",
                    symbol: "target",
                    colors: [Color(red: 1.0, green: 0.42, blue: 0.29), Color(red: 0.86, green: 0.20, blue: 0.20)],
                    height: 190
                )
                .overlay {
                    TapOrHoldOverlay(
                        onTap: { openLocalSetup = true },
                        onLongPress: {
                            store.tapHaptic(.medium)
                            showQuickPlay = true
                        }
                    )
                }
                .accessibilityAddTraits(.isButton)
                .accessibilityHint("Podrž pro rychlou hru")
                .accessibilityAction(.default) { openLocalSetup = true }
                .accessibilityAction(named: "Rychlá hra") {
                    showQuickPlay = true
                }
                NavigationLink { TrainingCenterView() } label: {
                    LobbyCard(
                        title: "Trénovat",
                        detail: store.trainingStreak > 0 ? "\(trainingDayCount(store.trainingStreak)) v řadě" : "Přesnost, výzvy a rekordy",
                        symbol: "scope",
                        colors: [Color(red: 1.0, green: 0.72, blue: 0.20), Color(red: 0.95, green: 0.48, blue: 0.08)],
                        height: 190
                    )
                }
            }
            HStack(spacing: 12) {
                Button { showOnline = true } label: {
                    LobbyCard(
                        title: "Hrát online",
                        detail: "Lobby, kód nebo pozvánka kamaráda",
                        symbol: "globe",
                        colors: [Color(red: 0.18, green: 0.48, blue: 0.98), Color(red: 0.08, green: 0.22, blue: 0.72)],
                        height: 190
                    )
                }
                .accessibilityHint("Založí lobby, nebo tě pustí do zápasu kódem")
                Button { preview = .tournaments } label: {
                    LobbyCard(
                        title: "Turnaje",
                        detail: "Uzamčeno · tabulka, pavouk a ceny",
                        symbol: "flag.2.crossed",
                        colors: [Color(red: 0.58, green: 0.28, blue: 0.96), Color(red: 0.34, green: 0.12, blue: 0.70)],
                        height: 190,
                        locked: true
                    )
                }
                .accessibilityHint("Otevře, co v turnajích přibude")
            }
        }
        .buttonStyle(.plain)
    }

    private var wideCards: some View {
        NavigationLink { CareerHomeView() } label: {
            LobbyCard(
                title: "Kariéra",
                detail: "Od klubových turnajů po Tour Card",
                symbol: "trophy.fill",
                colors: [Color(red: 0.28, green: 0.24, blue: 0.08), Color(red: 0.12, green: 0.10, blue: 0.05)],
                height: 136,
                wide: true
            )
        }
        .buttonStyle(.plain)
        .accessibilityHint("Otevře tvoje kariéry")
    }
}

/// Klepnutí otevře hru, podržení na místě rychlou hru. Tah ve scrollu nespustí ani jedno
/// a nesmí spolknout následující klepnutí.
private struct TapOrHoldOverlay: UIViewRepresentable {
    var onTap: () -> Void
    var onLongPress: () -> Void

    func makeUIView(context: Context) -> TapOrHoldControl {
        let control = TapOrHoldControl()
        control.onTap = onTap
        control.onLongPress = onLongPress
        return control
    }

    func updateUIView(_ uiView: TapOrHoldControl, context: Context) {
        uiView.onTap = onTap
        uiView.onLongPress = onLongPress
    }

    func sizeThatFits(_ proposal: ProposedViewSize, uiView: TapOrHoldControl, context: Context) -> CGSize? {
        proposal.replacingUnspecifiedDimensions()
    }
}

/// Tlačítko ve scrollu: pustění prstu je klepnutí, klid 0,45 s otevře sheet.
/// Scroll dotek zruší, takže tah jen posune obsah.
private final class TapOrHoldControl: UIControl {
    var onTap: () -> Void = {}
    var onLongPress: () -> Void = {}

    private enum Phase {
        case pressing
        case held
        case dragged
    }

    private var phase: Phase = .pressing
    private var originInWindow: CGPoint = .zero
    private var holdTimer: Timer?

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        isAccessibilityElement = false
        isMultipleTouchEnabled = false
        addTarget(self, action: #selector(touchUp), for: .touchUpInside)
    }

    required init?(coder: NSCoder) {
        nil
    }

    deinit {
        holdTimer?.invalidate()
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        phase = .pressing
        originInWindow = touches.first?.location(in: nil) ?? .zero
        scheduleHold()
        super.touchesBegan(touches, with: event)
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        super.touchesMoved(touches, with: event)
        guard phase == .pressing, let touch = touches.first else { return }
        let point = touch.location(in: nil)
        let dx = point.x - originInWindow.x
        let dy = point.y - originInWindow.y
        let distance = (dx * dx + dy * dy).squareRoot()
        // Měří se na obrazovce. Karta při scrollu jede s prstem, takže poloha v ní zůstává skoro stejná.
        if distance > 12 {
            cancelHold()
        }
        if distance > 28 {
            phase = .dragged
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        cancelHold()
        super.touchesEnded(touches, with: event)
        phase = .pressing
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        cancelHold()
        phase = .dragged
        super.touchesCancelled(touches, with: event)
    }

    private func scheduleHold() {
        holdTimer?.invalidate()
        let timer = Timer(timeInterval: 0.45, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.fireHold()
            }
        }
        holdTimer = timer
        RunLoop.main.add(timer, forMode: .common)
    }

    private func cancelHold() {
        holdTimer?.invalidate()
        holdTimer = nil
    }

    private func fireHold() {
        holdTimer = nil
        guard phase == .pressing, isTracking else { return }
        phase = .held
        onLongPress()
    }

    @objc private func touchUp() {
        guard phase == .pressing else { return }
        onTap()
    }
}

/// Barevná karta s velkým symbolem v pozadí, text v systémovém písmu.
private struct LobbyCard: View {
    let title: String
    let detail: String
    let symbol: String
    let colors: [Color]
    var height: CGFloat
    var wide = false
    var locked = false

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 22, style: .continuous)
        VStack(alignment: .leading, spacing: 6) {
            Image(systemName: symbol)
                .font(.title2.weight(.semibold))
                .foregroundStyle(.white)
                .frame(width: 44, height: 44)
                .background(.white.opacity(0.18), in: Circle())
                .accessibilityHidden(true)
            Spacer(minLength: 12)
            Text(title)
                .font(.title3.bold())
                .foregroundStyle(.white)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
            Text(detail)
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.85))
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .padding(.trailing, wide ? 96 : 0)
        .frame(maxWidth: .infinity, minHeight: height, alignment: .topLeading)
        .background {
            ZStack(alignment: .bottomTrailing) {
                LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing)
                Image(systemName: symbol)
                    .font(.system(size: wide ? 120 : 110, weight: .bold))
                    .foregroundStyle(.white.opacity(0.14))
                    .rotationEffect(.degrees(-12))
                    .offset(x: wide ? -8 : 28, y: wide ? 22 : 30)
                    .accessibilityHidden(true)
            }
        }
        .clipShape(shape)
        .overlay(shape.stroke(.white.opacity(0.12), lineWidth: 1))
        .shadow(color: colors.first?.opacity(0.35) ?? .clear, radius: 12, y: 6)
        .overlay(alignment: .topTrailing) {
            Group {
                if locked {
                    Image(systemName: "lock.fill")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.black)
                        .frame(width: 28, height: 28)
                        .background(Theme.brand, in: Circle())
                } else {
                    Image(systemName: "chevron.right")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.7))
                }
            }
            .padding(16)
            .accessibilityHidden(true)
        }
        .contentShape(shape)
        .accessibilityElement(children: .combine)
    }
}

/// Rychlý lokální zápas — výběr formátu, pak stejný start jako u běžného zápasu.
private struct QuickPlaySheet: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss
    var onPick: (SetupDraft) -> Void
    var onResume: () -> Void

    @State private var replace = false
    @State private var pending: SetupDraft?

    private var options: [QuickPlayOption] {
        QuickPlayOption.build(store: store)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text("Vyber formát. Pak zvolíš, kdo hází první — stejně jako u běžného zápasu.")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.68))
                        .fixedSize(horizontal: false, vertical: true)

                    VStack(spacing: 10) {
                        ForEach(options) { option in
                            Button {
                                pick(option.draft)
                            } label: {
                                optionRow(option)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(16)
                .padding(.bottom, 12)
            }
            .scrollIndicators(.hidden)
            .background(Color.black.ignoresSafeArea())
            .navigationTitle("Rychlá hra")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button { dismiss() } label: {
                        Image(systemName: "xmark")
                            .font(.subheadline.weight(.bold))
                    }
                    .accessibilityLabel("Zavřít")
                }
            }
            .toolbarColorScheme(.dark, for: .navigationBar)
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .confirmationDialog("Máš rozehraný zápas", isPresented: $replace, titleVisibility: .visible) {
            Button("Pokračovat v rozehraném") {
                pending = nil
                onResume()
            }
            Button("Zahodit rozehraný a spustit nový", role: .destructive) {
                if let draft = pending {
                    pending = nil
                    onPick(draft)
                }
            }
            Button("Zrušit", role: .cancel) { pending = nil }
        }
    }

    private func optionRow(_ option: QuickPlayOption) -> some View {
        let shape = RoundedRectangle(cornerRadius: 22, style: .continuous)
        return HStack(spacing: 14) {
            Image(systemName: option.symbol)
                .font(.title3.weight(.semibold))
                .foregroundStyle(.white)
                .frame(width: 48, height: 48)
                .background(
                    LinearGradient(colors: option.colors, startPoint: .topLeading, endPoint: .bottomTrailing),
                    in: Circle()
                )
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text(option.title)
                    .font(.headline)
                    .foregroundStyle(.white)
                Text(option.detail)
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.62))
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 8)
            Image(systemName: "chevron.right")
                .font(.footnote.weight(.bold))
                .foregroundStyle(.white.opacity(0.45))
                .accessibilityHidden(true)
        }
        .padding(14)
        .background(Color.white.opacity(0.06), in: shape)
        .overlay(shape.stroke(.white.opacity(0.1), lineWidth: 1))
        .contentShape(shape)
        .accessibilityElement(children: .combine)
        .accessibilityHint("Otevře výběr, kdo hází první")
    }

    private func pick(_ draft: SetupDraft) {
        store.tapHaptic(.medium)
        if let active = store.activeMatch, !active.finished {
            pending = draft
            replace = true
        } else {
            onPick(draft)
        }
    }
}

private struct QuickPlayOption: Identifiable {
    let id: String
    let title: String
    let detail: String
    let symbol: String
    let colors: [Color]
    let draft: SetupDraft

    static func build(store: AppStore) -> [QuickPlayOption] {
        var items: [QuickPlayOption] = []
        let botLevel = preferredBotLevel(store: store)

        if let last = store.lastSetup, store.canStartLocalMatch(from: last) {
            items.append(QuickPlayOption(
                id: "last",
                title: "Poslední sestava",
                detail: last.config.summary,
                symbol: "arrow.counterclockwise",
                colors: [Color(red: 1.0, green: 0.42, blue: 0.29), Color(red: 0.86, green: 0.20, blue: 0.20)],
                draft: last
            ))
        }

        for preset in store.presets where store.canStartLocalMatch(from: preset.setup) {
            items.append(QuickPlayOption(
                id: "preset-\(preset.id.uuidString)",
                title: preset.name,
                detail: preset.setup.config.summary,
                symbol: "bookmark.fill",
                colors: [Color(red: 0.95, green: 0.72, blue: 0.22), Color(red: 0.85, green: 0.45, blue: 0.10)],
                draft: preset.setup
            ))
        }

        items.append(contentsOf: [
            QuickPlayOption(
                id: "501",
                title: "501",
                detail: "1 leg · Double out · proti botovi",
                symbol: "target",
                colors: [Color(red: 1.0, green: 0.42, blue: 0.29), Color(red: 0.86, green: 0.20, blue: 0.20)],
                draft: quickDraft(mode: .x01, score: 501, botLevel: botLevel)
            ),
            QuickPlayOption(
                id: "301",
                title: "301",
                detail: "1 leg · Double out · proti botovi",
                symbol: "target",
                colors: [Color(red: 0.98, green: 0.55, blue: 0.22), Color(red: 0.88, green: 0.28, blue: 0.14)],
                draft: quickDraft(mode: .x01, score: 301, botLevel: botLevel)
            ),
            QuickPlayOption(
                id: "cricket",
                title: "Cricket",
                detail: "1 leg · s body · proti botovi",
                symbol: GameMode.cricket.symbol,
                colors: [Color(red: 0.22, green: 0.72, blue: 0.48), Color(red: 0.10, green: 0.48, blue: 0.32)],
                draft: quickDraft(mode: .cricket, botLevel: botLevel)
            ),
            QuickPlayOption(
                id: "clock",
                title: "Kolem hodin",
                detail: "1–20 + bull · proti botovi",
                symbol: GameMode.aroundClock.symbol,
                colors: [Color(red: 0.28, green: 0.55, blue: 0.98), Color(red: 0.12, green: 0.28, blue: 0.78)],
                draft: quickDraft(mode: .aroundClock, botLevel: botLevel)
            ),
            QuickPlayOption(
                id: "countup",
                title: "Count Up",
                detail: "Nejvyšší skóre · proti botovi",
                symbol: GameMode.countUp.symbol,
                colors: [Color(red: 0.62, green: 0.36, blue: 0.96), Color(red: 0.38, green: 0.16, blue: 0.72)],
                draft: quickDraft(mode: .countUp, botLevel: botLevel)
            ),
        ])
        return items
    }

    private static func preferredBotLevel(store: AppStore) -> Int {
        if let last = store.lastSetup,
           let bot = last.seats.first(where: \.isBot) {
            return min(BotDifficulty.count, max(1, bot.level))
        }
        if let id = store.profile?.id {
            return AdaptiveBotEngine.recommendedLevel(matches: store.matches, playerID: id)
        }
        return 3
    }

    private static func quickDraft(mode: GameMode, score: Int = 501, botLevel: Int) -> SetupDraft {
        var draft = SetupDraft(mode: mode)
        draft.config.startingScore = score
        draft.config.outRule = .double
        draft.config.legsToWin = 1
        draft.config.setsToWin = 1
        draft.config.format = .firstTo
        draft.seats = [
            SeatDraft(name: "Já"),
            SeatDraft(name: "Bot", isBot: true, level: botLevel, adaptiveBot: true),
        ]
        return draft
    }
}

/// Obsah náhledu uzamčeného režimu v lobby.
private struct LockedPreview: Identifiable {
    let id: String
    let title: String
    let headline: String
    let summary: String
    let items: [(symbol: String, title: String, detail: String)]

    static let tournaments = LockedPreview(
        id: "tournaments",
        title: "Turnaje",
        headline: "Turnaje jsou zatím uzamčené",
        summary: "Turnaj sjednotí víc zápasů do tabulky nebo pavouka. Zatím si ho můžeš jen prohlédnout.",
        items: [
            ("person.3.fill", "Startovní listina", "Přihláška, kapacita a rozlosování hráčů."),
            ("arrow.triangle.branch", "Pavouk", "Vyřazovací zápasy až do finále."),
            ("list.number", "Tabulka", "Skupiny, body a vzájemné zápasy."),
            ("trophy.fill", "Ceny", "Pořadí, odznaky a odměny pro nejlepší.")
        ]
    )

    static let career = LockedPreview(
        id: "career",
        title: "Kariéra",
        headline: "Kariéra je zatím uzamčená",
        summary: "Kariéra spojí level, hodnost a milníky do jednoho postupu. Zatím si ji můžeš jen prohlédnout.",
        items: [
            ("crown.fill", "Hodnosti", "Postup od začátečníka po experta podle nasbíraných XP."),
            ("flag.fill", "Výzvy", "Denní a týdenní úkoly navázané na tvoje zápasy."),
            ("medal.fill", "Odznaky", "Milníky za 180, vysoká zavření a série výher."),
            ("calendar", "Sezóny", "Žebříček a odměny, které se s novou sezónou obnoví.")
        ]
    )
}

/// Denní výzva z lišty. Žlutý souhrn a karty úkolů se stavem.
private struct DailyChallengeSheet: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let tasks = TrainingDaily.tasks(in: store.trainingHistory, profile: store.profile?.id)
        let done = tasks.filter(\.done).count
        let complete = done == tasks.count && !tasks.isEmpty
        let nextID = tasks.first { !$0.done }?.id
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    hero(tasks: tasks, done: done, complete: complete)
                    VStack(spacing: 10) {
                        ForEach(tasks) { task in
                            taskCard(task, featured: task.id == nextID)
                        }
                    }
                }
                .padding(16)
                .padding(.bottom, 12)
            }
            .scrollIndicators(.hidden)
            .background(Color.black.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button { dismiss() } label: {
                        Image(systemName: "xmark")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(.white)
                            .frame(width: 30, height: 30)
                            .background(.white.opacity(0.14), in: Circle())
                    }
                    .accessibilityLabel("Zavřít")
                }
            }
            .toolbarBackground(.hidden, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
        }
        .presentationDetents([.large, .medium])
        .presentationDragIndicator(.visible)
        .presentationBackground(Color.black)
        .presentationCornerRadius(28)
        .preferredColorScheme(.dark)
    }

    private func hero(tasks: [TrainingDailyTask], done: Int, complete: Bool) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                Text("Denní výzva")
                    .font(.caption.weight(.bold))
                Spacer(minLength: 8)
                Text("+50 XP")
                    .font(.caption.weight(.bold))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(.black.opacity(0.1), in: Capsule())
            }
            .foregroundStyle(.black.opacity(0.58))

            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(complete ? "Hotovo" : "\(done)")
                    .font(.system(size: complete ? 42 : 58, weight: .bold))
                    .foregroundStyle(.black)
                if !complete {
                    Text("/ \(tasks.count)")
                        .font(.title.weight(.bold))
                        .foregroundStyle(.black.opacity(0.34))
                }
                Spacer(minLength: 0)
                Image(systemName: complete ? "checkmark.seal.fill" : "flag.fill")
                    .font(.title2.weight(.bold))
                    .foregroundStyle(.black.opacity(complete ? 0.9 : 0.22))
                    .accessibilityHidden(true)
            }

            HStack(spacing: 6) {
                ForEach(tasks) { task in
                    Capsule()
                        .fill(task.done ? Color.black : Color.black.opacity(0.16))
                        .frame(height: 7)
                }
            }
            .accessibilityHidden(true)

            Text(complete
                 ? "Všechny dnešní úkoly jsou hotové. Zítra přijde úplně nová trojice her."
                 : "Každý den jiná náhodná trojice. Splň všechny tři — za úkol spuštěný odtud přibude 50 XP.")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.black.opacity(0.72))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.brand, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityLabel(complete ? "Denní výzva hotová" : "Denní výzva, \(done) z \(tasks.count)")
    }

    private func taskCard(_ task: TrainingDailyTask, featured: Bool) -> some View {
        let shape = RoundedRectangle(cornerRadius: 22, style: .continuous)
        return VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .center, spacing: 12) {
                ZStack {
                    Circle()
                        .fill(task.done || featured ? Theme.brand : Color.white.opacity(0.08))
                        .frame(width: 48, height: 48)
                    Image(systemName: task.done ? "checkmark" : task.symbol)
                        .font(.body.weight(.bold))
                        .foregroundStyle(task.done || featured ? Color.black : Color.white)
                }
                .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 3) {
                    Text(task.title)
                        .font(.headline)
                        .foregroundStyle(.white)
                    Text(task.detail)
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(task.done ? 0.48 : 0.68))
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 8)
                if task.done {
                    Text("Hotovo")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.black)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Theme.brand, in: Capsule())
                }
            }
            if !task.done {
                NavigationLink {
                    TrainingHomeView(gameIDs: [task.gameID], marksDaily: true)
                } label: {
                    Text(featured ? "Hrát teď" : "Hrát")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(featured ? Color.black : Theme.brand)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, featured ? 13 : 11)
                        .background {
                            if featured {
                                Capsule().fill(Theme.brand)
                            } else {
                                Capsule().strokeBorder(Theme.brand.opacity(0.55), lineWidth: 1.5)
                            }
                        }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(14)
        .background((task.done ? Theme.brand.opacity(0.07) : Color.white.opacity(featured ? 0.07 : 0.04)), in: shape)
        .overlay(shape.stroke(stroke(done: task.done, featured: featured), lineWidth: featured && !task.done ? 1.5 : 1))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(task.title), \(task.done ? "hotovo" : "zbývá"). \(task.detail)")
    }

    private func stroke(done: Bool, featured: Bool) -> Color {
        if done { return Theme.brand.opacity(0.28) }
        if featured { return Theme.brand.opacity(0.9) }
        return .white.opacity(0.08)
    }
}

/// Série z lišty. Stejné okno jako denní výzva: žlutý souhrn a jak se počítá.
private struct StreakSheet: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    private var streak: Int { store.trainingStreak }
    private var todayDone: Bool { trained(on: Date()) }
    private var days: [StreakDay] { recentDays() }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    hero
                    VStack(spacing: 10) {
                        infoCard(
                            symbol: "flame.fill",
                            title: "Jeden den, jeden trénink",
                            detail: "Počítá se dokončená hra. Rozehraný trénink sérii nedrží."
                        )
                        infoCard(
                            symbol: "calendar",
                            title: "Bez přerušení",
                            detail: "Den bez tréninku sérii vynuluje. Dnešek máš čas do půlnoci."
                        )
                        infoCard(
                            symbol: "medal.fill",
                            title: "Sedm dní",
                            detail: streak >= 7 ? "Odznak Sedm dní v řadě už máš." : "Za sedm dní v řadě získáš odznak."
                        )
                    }
                    if !todayDone {
                        NavigationLink {
                            TrainingCenterView()
                        } label: {
                            Text(streak == 0 ? "Začít sérii" : "Udržet sérii")
                                .font(.headline)
                                .foregroundStyle(.black)
                                .frame(maxWidth: .infinity, minHeight: 52)
                                .background(Theme.brand, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(16)
                .padding(.bottom, 12)
            }
            .scrollIndicators(.hidden)
            .background(Color.black.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button { dismiss() } label: {
                        Image(systemName: "xmark")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(.white)
                            .frame(width: 30, height: 30)
                            .background(.white.opacity(0.14), in: Circle())
                    }
                    .accessibilityLabel("Zavřít")
                }
            }
            .toolbarBackground(.hidden, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
        }
        .presentationDetents([.large, .medium])
        .presentationDragIndicator(.visible)
        .presentationBackground(Color.black)
        .presentationCornerRadius(28)
        .preferredColorScheme(.dark)
    }

    private var hero: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                Text("Série")
                    .font(.caption.weight(.bold))
                Spacer(minLength: 8)
                Text(todayDone ? "Dnes hotovo" : "Dnes chybí")
                    .font(.caption.weight(.bold))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(.black.opacity(0.1), in: Capsule())
            }
            .foregroundStyle(.black.opacity(0.58))

            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text("\(streak)")
                    .font(.system(size: 58, weight: .bold))
                    .monospacedDigit()
                    .foregroundStyle(.black)
                Text(streak == 1 ? "den" : (2...4).contains(streak) ? "dny" : "dní")
                    .font(.title.weight(.bold))
                    .foregroundStyle(.black.opacity(0.34))
                Spacer(minLength: 0)
                Image(systemName: "flame.fill")
                    .font(.title2.weight(.bold))
                    .foregroundStyle(.black.opacity(streak == 0 ? 0.22 : 0.9))
                    .accessibilityHidden(true)
            }

            HStack(spacing: 0) {
                ForEach(days) { day in
                    VStack(spacing: 6) {
                        Text(day.label)
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(.black.opacity(day.isToday ? 0.9 : 0.42))
                        Circle()
                            .fill(day.trained ? Color.black : Color.black.opacity(0.16))
                            .frame(width: 28, height: 28)
                            .overlay {
                                if day.trained {
                                    Image(systemName: "checkmark")
                                        .font(.caption2.weight(.bold))
                                        .foregroundStyle(Theme.brand)
                                } else if day.isToday {
                                    Circle()
                                        .strokeBorder(Color.black.opacity(0.45), lineWidth: 1.5)
                                }
                            }
                    }
                    .frame(maxWidth: .infinity)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(day.label), \(day.trained ? "trénink hotový" : "bez tréninku")\(day.isToday ? ", dnes" : "")")
                }
            }

            Text(summary)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.black.opacity(0.72))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.brand, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityLabel(streak == 0 ? "Série, žádný den v řadě" : "Série, \(trainingDayCount(streak)) v řadě")
    }

    private var summary: String {
        if streak == 0 {
            return "Série se počítá za každý den s dokončeným tréninkem. Vynecháš den a začínáš znovu od nuly."
        }
        if todayDone {
            return "Dnešek je v sérii. Zítra navážeš dalším tréninkem."
        }
        return "Dnešek ještě chybí. Dokonči trénink a série \(trainingDayCount(streak)) zůstane."
    }

    private func infoCard(symbol: String, title: String, detail: String) -> some View {
        HStack(alignment: .center, spacing: 12) {
            ZStack {
                Circle()
                    .fill(Theme.brand)
                    .frame(width: 48, height: 48)
                Image(systemName: symbol)
                    .font(.body.weight(.bold))
                    .foregroundStyle(.black)
            }
            .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(.white)
                Text(detail)
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.68))
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 8)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(.white.opacity(0.08), lineWidth: 1))
        .accessibilityElement(children: .combine)
    }

    private func trained(on date: Date) -> Bool {
        let calendar = Calendar.current
        let day = calendar.startOfDay(for: date)
        return store.trainingHistory.contains { session in
            guard session.status == .completed, let finished = session.finishedAt else { return false }
            return calendar.isDate(finished, inSameDayAs: day)
        }
    }

    private func recentDays() -> [StreakDay] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        return (0..<7).reversed().compactMap { offset in
            guard let date = calendar.date(byAdding: .day, value: -offset, to: today) else { return nil }
            return StreakDay(
                date: date,
                label: Self.weekday.string(from: date).prefix(2).uppercased(),
                trained: trained(on: date),
                isToday: offset == 0
            )
        }
    }

    private static let weekday: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "cs_CZ")
        formatter.dateFormat = "EE"
        return formatter
    }()
}

private struct StreakDay: Identifiable {
    var date: Date
    var label: String
    var trained: Bool
    var isToday: Bool
    var id: Date { date }
}

/// Náhled uzamčeného režimu. Okno jen říká, co přibude.
private struct FeaturePreview: View {
    @Environment(\.dismiss) private var dismiss
    let preview: LockedPreview

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    HStack(spacing: 14) {
                        Image(systemName: "lock.fill")
                            .font(.title3.weight(.semibold))
                            .foregroundStyle(.black)
                            .frame(width: 52, height: 52)
                            .background(Theme.brand, in: Circle())
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Připravujeme")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(Theme.brand)
                            Text(preview.headline)
                                .font(.title3.bold())
                                .foregroundStyle(.white)
                        }
                    }

                    Text(preview.summary)
                        .font(.body)
                        .foregroundStyle(.white.opacity(0.82))
                        .fixedSize(horizontal: false, vertical: true)

                    VStack(spacing: 10) {
                        ForEach(preview.items, id: \.title) { item in
                            HStack(alignment: .top, spacing: 12) {
                                Image(systemName: item.symbol)
                                    .font(.body.weight(.semibold))
                                    .foregroundStyle(Theme.brand)
                                    .frame(width: 36, height: 36)
                                    .background(Theme.brand.opacity(0.14), in: Circle())
                                    .accessibilityHidden(true)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(item.title)
                                        .font(.headline)
                                        .foregroundStyle(.white)
                                    Text(item.detail)
                                        .font(.subheadline)
                                        .foregroundStyle(.white.opacity(0.72))
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                                Spacer(minLength: 0)
                            }
                            .padding(14)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .accessibilityElement(children: .combine)
                        }
                    }
                }
                .padding(20)
                .padding(.bottom, 8)
            }
            .background(Color.black.ignoresSafeArea())
            .navigationTitle(preview.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Zavřít") { dismiss() }
                        .tint(Theme.brand)
                }
            }
            .toolbarColorScheme(.dark, for: .navigationBar)
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .preferredColorScheme(.dark)
    }
}

#if DEBUG
#Preview {
    NavigationStack { HomeView() }.environment(ProfileZoom()).environment(SocialSwitch()).dartiqoPreview(PreviewSupport.store(activeMatch: true))
}
#endif

// MARK: - Nová domovská obrazovka

/// Hlavička: velký průměr vpravo nahoře, dnešní datum s vějířem čárek a velké „Vítej, jméno“ v chromu nad rastrem teček.
private struct HomeHero: View {
    var name: String
    var average: Double?
    /// Průměry posledních zápasů pro křivku vedle čísla.
    var trend: [Double]
    @Environment(\.launchCovering) private var launchCovering
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// 0…1: jak daleko čísla naběhla.
    @State private var counted: Double = 0

    var body: some View {
        ZStack(alignment: .top) {
            VStack(spacing: 0) {
                ZStack {
                    HomeTicks()
                        .frame(height: 60)
                    VStack(spacing: 3) {
                        Text("DNES")
                            .font(.system(size: 12, weight: .semibold))
                            .kerning(1)
                            .foregroundStyle(.white.opacity(0.55))
                        Text(HomeDateText.today)
                            .font(.system(size: 18, weight: .bold).width(.expanded))
                            .kerning(-0.6)
                            .foregroundStyle(.white)
                    }
                }
                .padding(.top, 2)

                ZStack {
                    HomeDots()
                        .frame(height: 120)
                        .mask(
                            RadialGradient(colors: [.black, .black.opacity(0.6), .clear], center: .center, startRadius: 20, endRadius: 160)
                        )
                    VStack(spacing: -4) {
                        Text("VÍTEJ")
                        Text(name.uppercased())
                    }
                    .font(.system(size: 36, weight: .black).width(.expanded))
                    .kerning(-1.4)
                    .lineLimit(1)
                    .minimumScaleFactor(0.4)
                    .foregroundStyle(ProfileChrome.gradient)
                    .shadow(color: .black.opacity(0.45), radius: 8, y: 4)
                    .padding(.horizontal, 20)
                }
                .padding(.top, 4)

                statsPanel
                    .padding(.horizontal, 20)
                    .padding(.top, 2)
            }
        }
        .frame(maxWidth: .infinity)
        // Čísla naběhnou spolu s úvodem pozadí, až když je obrazovka vidět.
        .onAppear { if !launchCovering { countUp() } }
        .onChange(of: launchCovering) { _, covering in
            if !covering { countUp() }
        }
    }

    private func countUp() {
        guard counted == 0 else { return }
        if reduceMotion {
            counted = 1
            return
        }
        withAnimation(.timingCurve(0.2, 0.7, 0.2, 1, duration: 1.6).delay(0.45)) { counted = 1 }
    }

    /// Průměr v horním panelu: velké číslo vlevo, vpravo křivka, jak se průměr vyvíjí zápas od zápasu.
    private var statsPanel: some View {
        HStack(alignment: .center, spacing: 16) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text("Ø")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(Theme.brand)
                    // Průměr naběhne od nuly, když se úvod rozjede.
                    CountingNumber(value: average.map { $0 * counted } , format: "%.1f")
                        .font(.system(size: 40, weight: .black).width(.expanded))
                        .kerning(-1.2)
                        .monospacedDigit()
                        .foregroundStyle(.white)
                }
                Text("PRŮMĚR")
                    .font(.system(size: 11, weight: .semibold))
                    .kerning(1.2)
                    .foregroundStyle(.white.opacity(0.5))
            }
            .fixedSize()
            HomeAverageTrend(values: trend, progress: counted)
                .frame(maxWidth: .infinity)
                .frame(height: 58)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 14)
        .glassEffect(.regular.tint(Color.black.opacity(0.25)), in: RoundedRectangle(cornerRadius: 26, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Průměr \(average.map { String(format: "%.1f", $0) } ?? "zatím žádný")")
        .accessibilityValue(HomeAverageTrend.summary(trend))
    }

}

/// Dnešní datum v hlavičce domovské obrazovky, třeba „9. pro, st“.
enum HomeDateText {
    static var today: String {
        let parts = Calendar.current.dateComponents([.day, .month, .weekday], from: Date())
        let months = ["led", "úno", "bře", "dub", "kvě", "čvn", "čvc", "srp", "zář", "říj", "lis", "pro"]
        let days = ["ne", "po", "út", "st", "čt", "pá", "so"]
        let month = months[max(1, min(12, parts.month ?? 1)) - 1]
        let weekday = days[max(1, min(7, parts.weekday ?? 1)) - 1]
        return "\(parts.day ?? 1). \(month), \(weekday)"
    }
}

/// Vějíř tenkých čárek po obou stranách data, jako stupnice na oblouku.
struct HomeTicks: View {
    /// Pootočení stupnice ve stupních (kladně po směru hodin). Čárky jedou po oblouku,
    /// u data a na krajích plynule mizí, takže se vějíř točí jako kolečko.
    var spin: Double = 0

    var body: some View {
        Canvas { context, size in
            // Plochý oblouk z velkého kruhu: čárky začínají těsně u data a rozbíhají se k okrajům.
            let radius: CGFloat = 560
            let center = CGPoint(x: size.width / 2, y: size.height * 0.42 + radius)
            let gap = 0.72
            let span = gap * 22
            for side in [-1.0, 1.0] {
                // Posun čárek po oblouku od data ven, jen zbytek po rozestupu.
                let shift = ((side * spin).truncatingRemainder(dividingBy: gap) + gap).truncatingRemainder(dividingBy: gap)
                for step in -1..<23 {
                    let distance = Double(step) * gap + shift
                    // Okraje vějíře: čárka se rozsvítí/zhasne během jednoho rozestupu.
                    let edge = min(max((distance + gap) / gap, 0), 1) * min(max((span - distance) / gap, 0), 1)
                    guard edge > 0.01 else { continue }
                    let angle = (7.5 + distance) * .pi / 180 * side
                    let fade = (1 - distance / (gap * 24)) * edge
                    let inner = radius - 8
                    let outer = radius + 22
                    var path = Path()
                    path.move(to: CGPoint(x: center.x + sin(angle) * inner, y: center.y - cos(angle) * inner))
                    path.addLine(to: CGPoint(x: center.x + sin(angle) * outer, y: center.y - cos(angle) * outer))
                    context.stroke(path, with: .color(.white.opacity(0.5 * fade)), lineWidth: 2.4)
                }
            }
        }
        .accessibilityHidden(true)
    }
}

/// Jemný rastr teček za pozdravem.
struct HomeDots: View {
    var color: Color = .white.opacity(0.09)

    var body: some View {
        Canvas { context, size in
            let spacing: CGFloat = 9
            var y: CGFloat = spacing / 2
            while y < size.height {
                var x: CGFloat = spacing / 2
                while x < size.width {
                    context.fill(Path(roundedRect: CGRect(x: x - 1.2, y: y - 1.2, width: 2.4, height: 2.4), cornerRadius: 0.5), with: .color(color))
                    x += spacing
                }
                y += spacing
            }
        }
        .drawingGroup()
        .accessibilityHidden(true)
    }
}

/// Barva značky nahoře. Při prvním zobrazení se rozlije shora a rozsvítí se záře,
/// pak tři záře pomalu plují každá jinam. Vodorovný a svislý pohyb mají různé délky cyklu,
/// takže se dráhy nikdy přesně neopakují a nepůsobí to jako kyvadlo.
struct HomeHeroBackground: View {
    /// O kolik přesahuje nad začátek obsahu, pod horní lištu a stavový řádek.
    static let overhang: CGFloat = 130
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.launchCovering) private var launchCovering
    @Environment(\.islandOverscroll) private var islandOverscroll

    /// Úvod: barva a záře se objeví.
    @State private var shown = false
    @State private var glowsShown = false
    /// Nezávislé osy pohybu, každá se svou délkou cyklu.
    @State private var ax = false
    @State private var ay = false
    @State private var bx = false
    @State private var by = false
    @State private var cx = false
    @State private var cy = false
    @State private var breathe = false

    var body: some View {
        ZStack(alignment: .top) {
            LinearGradient(
                stops: [
                    .init(color: Theme.brand, location: 0),
                    .init(color: Color(red: 0.93, green: 0.82, blue: 0.0), location: 0.12),
                    .init(color: Color(red: 0.62, green: 0.5, blue: 0.0), location: 0.3),
                    .init(color: Color(red: 0.24, green: 0.18, blue: 0.0), location: 0.48),
                    .init(color: Color(red: 0.06, green: 0.05, blue: 0.0), location: 0.62),
                    .init(color: .black, location: 0.72)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            // Úvod: žlutá se rozleje shora dolů.
            .scaleEffect(x: 1, y: shown ? 1 : 0.35, anchor: .top)
            .opacity(shown ? 1 : 0)

            // Oranžová záře: putuje vpravo nahoře mezi rohem a středem.
            glow(Color(red: 1, green: 0.5, blue: 0.0).opacity(0.5), size: 320, blur: 70)
                .scaleEffect(breathe ? 1.18 : 0.92)
                .offset(x: ax ? 160 : 60, y: ay ? 170 : 40)
            // Světle žlutá záře: kříží levou stranu šikmo dolů.
            glow(Color(red: 1, green: 1, blue: 0.6).opacity(0.5), size: 270, blur: 60)
                .scaleEffect(breathe ? 0.88 : 1.15)
                .offset(x: bx ? -40 : -170, y: by ? 150 : 40)
            // Tmavší jantarová záře: pomalu krouží uprostřed za pozdravem.
            glow(Color(red: 0.95, green: 0.62, blue: 0.0).opacity(0.22), size: 280, blur: 80)
                .offset(x: cx ? 80 : -90, y: cy ? 220 : 140)
        }
        // Při potažení na obnovu se pozadí natáhne: horní okraj drží nahoře, spodek jede s obsahem.
        // Barva nahoře se tak nemění a nad hlavičkou nevykoukne jiná žlutá.
        .frame(height: 640 + islandOverscroll)
        .frame(maxWidth: .infinity)
        .clipped()
        .offset(y: -islandOverscroll)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        // Úvod hraje, až když je obrazovka opravdu vidět, ne pod úvodní animací aplikace.
        .onAppear { if !launchCovering { start() } }
        .onChange(of: launchCovering) { _, covering in
            if !covering { start() }
        }
    }

    private func glow(_ color: Color, size: CGFloat, blur: CGFloat) -> some View {
        Circle()
            .fill(color)
            .frame(width: size, height: size)
            .blur(radius: blur)
            .scaleEffect(glowsShown ? 1 : 0.2)
            .opacity(glowsShown ? 1 : 0)
    }

    private func start() {
        guard !shown else { return }
        if reduceMotion {
            shown = true
            glowsShown = true
            return
        }
        withAnimation(.easeOut(duration: 1.1).delay(0.15)) { shown = true }
        withAnimation(.spring(response: 1.5, dampingFraction: 0.78).delay(0.5)) { glowsShown = true }
        // Po úvodu se rozjede volné plutí. Každá osa má jinou délku, dráhy se tak pořád mění.
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(1400))
            func loop(_ duration: Double, _ change: @escaping () -> Void) {
                withAnimation(.easeInOut(duration: duration).repeatForever(autoreverses: true)) { change() }
            }
            loop(9) { ax = true }
            loop(13) { ay = true }
            loop(11) { bx = true }
            loop(7.5) { by = true }
            loop(15) { cx = true }
            loop(10) { cy = true }
            loop(6) { breathe = true }
        }
    }
}

/// Aktivita: souhrn měsíce, sloupcový graf tohoto týdne a pás teček za celý měsíc.
private struct HomeActivityCard: View {
    @EnvironmentObject private var store: AppStore

    private static let months = ["LEDEN", "ÚNOR", "BŘEZEN", "DUBEN", "KVĚTEN", "ČERVEN",
                                 "ČERVENEC", "SRPEN", "ZÁŘÍ", "ŘÍJEN", "LISTOPAD", "PROSINEC"]
    private static let weekdays = ["Po", "Út", "St", "Čt", "Pá", "So", "Ne"]
    /// Kalendář s týdnem od pondělí.
    private static let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.firstWeekday = 2
        return calendar
    }()

    var body: some View {
        let calendar = Self.calendar
        let now = Date()
        let todayStart = calendar.startOfDay(for: now)
        let counts = activity(calendar: calendar)
        let monthDays = calendar.range(of: .day, in: .month, for: now)?.count ?? 30
        let monthStart = calendar.date(from: calendar.dateComponents([.year, .month], from: now)) ?? now
        let monthDates = (0..<monthDays).compactMap { calendar.date(byAdding: .day, value: $0, to: monthStart) }
        let weekStart = calendar.dateInterval(of: .weekOfYear, for: now)?.start ?? todayStart
        let weekDates = (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: weekStart) }
        let activeMonth = monthDates.filter { (counts[$0] ?? 0) > 0 }.count
        let weekTotal = weekDates.reduce(0) { $0 + (counts[$1] ?? 0) }
        let best = monthDates.map { counts[$0] ?? 0 }.max() ?? 0
        let month = Self.months[max(1, min(12, calendar.component(.month, from: now))) - 1]

        VStack(alignment: .leading, spacing: 20) {
            HStack(spacing: 8) {
                Image(systemName: "chart.bar.fill")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(Theme.brand)
                Text("AKTIVITA")
                    .font(.system(size: 12, weight: .semibold))
                    .kerning(1.2)
                    .foregroundStyle(.white.opacity(0.6))
                Spacer()
                Text(month)
                    .font(.system(size: 12, weight: .semibold))
                    .kerning(1.2)
                    .foregroundStyle(.white.opacity(0.4))
            }

            // Souhrn: velký počet aktivních dní a dvě malá čísla vedle.
            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 0) {
                    Text("\(activeMonth)")
                        .font(.system(size: 52, weight: .black).width(.expanded))
                        .kerning(-1.5)
                        .monospacedDigit()
                        .foregroundStyle(activeMonth > 0 ? Theme.brand : .white)
                    Text(dayWord(activeMonth))
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(.white.opacity(0.5))
                }
                Spacer(minLength: 12)
                mini("\(weekTotal)", "tento týden")
                mini("\(best)", "nejvíc za den")
                    .padding(.leading, 18)
            }

            // Tento týden jako sloupce: výška podle počtu her, dnešek zvýrazněný.
            HStack(alignment: .bottom, spacing: 10) {
                ForEach(Array(weekDates.enumerated()), id: \.offset) { index, date in
                    let count = counts[date] ?? 0
                    let isToday = date == todayStart
                    let future = date > todayStart
                    VStack(spacing: 8) {
                        ZStack(alignment: .bottom) {
                            Capsule()
                                .fill(Color.white.opacity(future ? 0.04 : 0.08))
                            Capsule()
                                .fill(
                                    LinearGradient(colors: [Theme.brand, Color(red: 1, green: 0.62, blue: 0)], startPoint: .top, endPoint: .bottom)
                                )
                                .frame(height: count == 0 ? 0 : max(14, 86 * min(1, Double(count) / Double(max(best, 3)))))
                                .shadow(color: Theme.brand.opacity(count > 0 ? 0.35 : 0), radius: 8)
                        }
                        .frame(width: 18, height: 86)
                        .overlay {
                            if isToday {
                                Capsule().strokeBorder(Theme.brand, lineWidth: 1.5)
                            }
                        }
                        Text(Self.weekdays[index])
                            .font(.system(size: 12, weight: isToday ? .bold : .medium))
                            .foregroundStyle(isToday ? Theme.brand : .white.opacity(future ? 0.25 : 0.5))
                    }
                    .frame(maxWidth: .infinity)
                }
            }

            // Celý měsíc jako pás teček.
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 3) {
                    ForEach(monthDates, id: \.self) { date in
                        let active = (counts[date] ?? 0) > 0
                        Capsule()
                            .fill(active ? Theme.brand : Color.white.opacity(date > todayStart ? 0.06 : 0.14))
                            .frame(height: date == todayStart ? 14 : 8)
                            .frame(maxWidth: .infinity)
                    }
                }
                .frame(height: 14)
                HStack {
                    Text("1.")
                    Spacer()
                    Text(activeMonth > 0 && (counts[todayStart] ?? 0) > 0 ? "Dnes odehráno" : "Dnes ještě nic")
                        .foregroundStyle((counts[todayStart] ?? 0) > 0 ? Theme.brand : .white.opacity(0.45))
                    Spacer()
                    Text("\(monthDays).")
                }
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.white.opacity(0.3))
            }
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .fill(LinearGradient(colors: [Color(white: 0.11), Color(white: 0.07)], startPoint: .top, endPoint: .bottom))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .strokeBorder(Color.white.opacity(0.06), lineWidth: 1)
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Aktivita, \(month.lowercased()): \(activeMonth) \(dayWord(activeMonth)), tento týden \(weekTotal) her")
    }

    private func mini(_ value: String, _ label: String) -> some View {
        VStack(alignment: .trailing, spacing: 2) {
            Text(value)
                .font(.system(size: 22, weight: .heavy))
                .monospacedDigit()
                .foregroundStyle(.white)
            Text(label)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.white.opacity(0.45))
        }
    }

    /// Počet dohraných zápasů a tréninků za každý den (klíč je začátek dne).
    private func activity(calendar: Calendar) -> [Date: Int] {
        guard let me = store.profile?.id else { return [:] }
        var counts: [Date: Int] = [:]
        for match in store.matches where match.players.contains(where: { $0.id == me }) {
            counts[calendar.startOfDay(for: match.completedAt ?? match.createdAt), default: 0] += 1
        }
        for session in store.trainingHistory where session.owner == me {
            guard let date = session.finishedAt else { continue }
            counts[calendar.startOfDay(for: date), default: 0] += 1
        }
        return counts
    }

    private func dayWord(_ count: Int) -> String {
        switch count {
        case 1: return "aktivní den"
        case 2...4: return "aktivní dny"
        default: return "aktivních dní"
        }
    }
}

/// Buňka ve stylu karet profilu: žlutá ikona a štítek nahoře, šipka vpravo, obsah dole.
private struct HomeCell<Content: View>: View {
    var symbol: String
    var label: String
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 8) {
                Image(systemName: symbol)
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(Theme.brand)
                Text(label)
                    .font(.system(size: 12, weight: .semibold))
                    .kerning(1.2)
                    .foregroundStyle(.white.opacity(0.6))
                    .lineLimit(1)
                Spacer(minLength: 6)
                Image(systemName: "arrowtriangle.right.fill")
                    .font(.system(size: 9))
                    .foregroundStyle(.white.opacity(0.5))
            }
            content
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(18)
        .frame(minWidth: 0, maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Color(white: 0.085), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(Color.white.opacity(0.05), lineWidth: 1)
        )
        .contentShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

/// Ranked na Domů hned pod hlavičkou: odznak ligy, body do postupu a bilance.
/// Klepnutí na kartu otevře přehled rankedu. Bez účtu láká na první zápas.
private struct HomeRankedCard: View {
    var open: Bool
    var onOpen: () -> Void
    @ObservedObject private var account = DartiqoAccount.shared
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var standing: RankedStanding?
    /// Lišta bodů naběhne od nuly, až se data načtou.
    @State private var filled = false
    /// Odznak se jemně vznáší.
    @State private var hover = false

    var body: some View {
        let league = standing?.league ?? .bronze
        let style = league.style
        let signedIn = account.user != nil
        VStack(spacing: 0) {
            Button(action: onOpen) {
                HStack(spacing: 14) {
                    RankedBadge(league: league, division: standing?.division ?? 3, size: 50)
                        .frame(width: 68, height: 68)
                        .offset(y: hover ? -3 : 3)
                        .rotation3DEffect(.degrees(hover ? 8 : -8), axis: (x: 0, y: 1, z: 0))
                        .shadow(color: style.mid.opacity(0.45), radius: 14)
                    VStack(alignment: .leading, spacing: 7) {
                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            Text(standing?.title ?? "Ligy od Bronzu po Legendu")
                                .font(.system(size: standing == nil ? 17 : 22, weight: .heavy).width(.expanded))
                                .kerning(-0.5)
                                .foregroundStyle(standing == nil ? AnyShapeStyle(Color.white) : AnyShapeStyle(style.gradient))
                                .lineLimit(1)
                                .minimumScaleFactor(0.6)
                            Spacer(minLength: 6)
                            if let standing, standing.played > 0 {
                                record(standing)
                            } else {
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundStyle(.white.opacity(0.4))
                            }
                        }
                        if let standing {
                            HStack(spacing: 10) {
                                RankedPointsBar(league: league, points: filled ? standing.points : 0, promoteAt: standing.promoteAt, height: 7)
                                Text(standing.promoteAt.map { "\(standing.points)/\($0)" } ?? "\(standing.points) b.")
                                    .font(.system(size: 12, weight: .bold))
                                    .monospacedDigit()
                                    .foregroundStyle(style.light)
                                    .fixedSize()
                            }
                        } else {
                            Text(signedIn ? "Sbírej body a postupuj" : "Zápasy se stejnými pravidly pro všechny")
                                .font(.system(size: 13))
                                .foregroundStyle(.white.opacity(0.5))
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                        }
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(HomePressStyle())
            .accessibilityElement(children: .combine)
            .accessibilityHint("Otevře přehled rankedu")
        }
        .padding(16)
        .background {
            // Záře v overlayi: velikost pozadí určuje jen karta, ne kruh.
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .fill(LinearGradient(colors: [style.dark.opacity(0.7), Color(white: 0.07)], startPoint: .topLeading, endPoint: .bottomTrailing))
                .overlay(alignment: .topLeading) {
                    Circle()
                        .fill(style.mid.opacity(0.35))
                        .frame(width: 160, height: 160)
                        .blur(radius: 50)
                        .offset(x: -30, y: -50)
                }
                .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        }
        .overlay(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .strokeBorder(LinearGradient(colors: [style.mid.opacity(0.6), .white.opacity(0.05)], startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1)
        )
        .animation(.smooth(duration: 0.4), value: standing)
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 2.6).repeatForever(autoreverses: true)) { hover = true }
        }
        // Po zavření rankedu se body načtou znovu.
        .task(id: "\(account.user?.id ?? 0)-\(open)") {
            guard !open else { return }
            guard let api = account.api, account.user != nil else {
                standing = nil
                filled = false
                return
            }
            if let overview = try? await api.rankedOverview() {
                standing = overview.standing
                try? await Task.sleep(for: .milliseconds(250))
                filled = true
            }
        }
    }

    private func record(_ standing: RankedStanding) -> some View {
        HStack(spacing: 6) {
            Text("\(standing.wins)V")
                .foregroundStyle(Theme.positive)
            Text("\(standing.losses)P")
                .foregroundStyle(Color(red: 1, green: 0.42, blue: 0.42))
            if standing.streak > 1 {
                HStack(spacing: 1) {
                    Image(systemName: "flame.fill")
                        .font(.system(size: 9, weight: .bold))
                    Text("\(standing.streak)")
                }
                .foregroundStyle(Theme.brand)
            }
        }
        .font(.system(size: 12, weight: .heavy, design: .rounded))
        .monospacedDigit()
    }
}

/// Kroužek postupu denní výzvy.
private struct HomeRing: View {
    var progress: Double

    var body: some View {
        ZStack {
            Circle().stroke(Color.white.opacity(0.1), lineWidth: 5)
            Circle()
                .trim(from: 0, to: max(0.001, min(1, progress)))
                .stroke(Theme.brand, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .opacity(progress > 0 ? 1 : 0)
        }
    }
}

private struct HomeRow: View {
    var symbol: String
    var title: String
    var value: String?
    var highlight = false
    var isLast = false

    var body: some View {
        HStack(spacing: 0) {
            Image(systemName: symbol)
                .font(.system(size: 19, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 54)
                .padding(.trailing, 6)
                .accessibilityHidden(true)
            Text(title)
                .font(.system(size: 17))
                .foregroundStyle(.white)
            Spacer(minLength: 12)
            if let value {
                Text(value)
                    .font(.system(size: 17))
                    .monospacedDigit()
                    .foregroundStyle(highlight ? Theme.brand : .white.opacity(0.45))
                    .padding(.trailing, 20)
            }
            Image(systemName: "arrowtriangle.right.fill")
                .font(.system(size: 10))
                .foregroundStyle(.white.opacity(0.55))
                .padding(.trailing, 22)
        }
        .frame(height: 60)
        .contentShape(Rectangle())
        .overlay(alignment: .bottom) {
            if !isLast {
                Rectangle().fill(Color.white.opacity(0.08)).frame(height: 0.5).padding(.leading, 60)
            }
        }
    }
}

private struct HomeRowPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(Color.white.opacity(configuration.isPressed ? 0.07 : 0))
    }
}

private struct HomePressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

/// Číslo, které při animaci plynule naběhne. Bez hodnoty ukáže pomlčku.
/// Skleněné kolečko s pohárem v liště; po klepnutí vyjede z něj bublina s výhrami, levelem a formou.
private struct HomeStatsButton: View {
    @EnvironmentObject private var store: AppStore
    @State private var open = false

    var body: some View {
        Button {
            store.tapHaptic()
            open = true
        } label: {
            Image(systemName: "trophy.fill")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(.white)
                .symbolEffect(.bounce, value: open)
                .frame(width: 44, height: 44)
                .glassEffect(.regular.interactive(), in: .circle)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Výhry a level")
        .popover(isPresented: $open, arrowEdge: .top) {
            HomeStatsDetail()
                .presentationCompactAdaptation(.popover)
        }
    }
}

/// Detail v bublině: dva kroužky (úspěšnost a postup v levelu), které se při otevření dotočí,
/// čísla naběhnou od nuly a forma z posledních zápasů naskáče tečku po tečce.
private struct HomeStatsDetail: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shown: Double = 0
    @State private var dots = 0

    private static let loss = Color(red: 1, green: 0.36, blue: 0.33)

    var body: some View {
        let played = store.matches.count
        let wins = store.wins
        let rate = played > 0 ? Double(wins) / Double(played) : 0
        let progress = store.levelProgress
        let form = recentForm
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 14) {
                ringCard(
                    fraction: rate,
                    color: Theme.brand,
                    value: CountingNumber(value: rate * 100 * shown, format: "%.0f", suffix: " %"),
                    label: "VÝHRY",
                    detail: "\(wins) z \(played) zápasů"
                )
                ringCard(
                    fraction: progress.fraction,
                    color: .white,
                    value: CountingNumber(value: Double(store.level) * shown, format: "%.0f"),
                    label: "LEVEL",
                    detail: "\(progress.intoLevel) / \(progress.needed) XP"
                )
            }
            if !form.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("FORMA · POSLEDNÍCH \(form.count)")
                        .font(.system(size: 10, weight: .bold))
                        .kerning(1)
                        .foregroundStyle(.white.opacity(0.5))
                    HStack(spacing: 6) {
                        ForEach(Array(form.enumerated()), id: \.offset) { index, won in
                            Text(won ? "V" : "P")
                                .font(.system(size: 10, weight: .black))
                                .foregroundStyle(won ? .black : .white)
                                .frame(width: 20, height: 20)
                                .background(Circle().fill(won ? Theme.brand : Self.loss))
                                .scaleEffect(index < dots ? 1 : 0.2)
                                .opacity(index < dots ? 1 : 0)
                        }
                    }
                }
            }
        }
        .padding(20)
        .frame(width: 300)
        .environment(\.colorScheme, .dark)
        .onAppear(perform: animateIn)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Výhry \(wins) z \(played) zápasů, level \(store.level), \(progress.intoLevel) z \(progress.needed) XP")
    }

    private func ringCard(fraction: Double, color: Color, value: CountingNumber, label: String, detail: String) -> some View {
        VStack(spacing: 10) {
            ZStack {
                Circle()
                    .stroke(Color.white.opacity(0.1), lineWidth: 7)
                Circle()
                    .trim(from: 0, to: max(0.001, min(1, fraction)) * shown)
                    .stroke(color, style: StrokeStyle(lineWidth: 7, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .shadow(color: color.opacity(0.45), radius: 6)
                VStack(spacing: 0) {
                    value
                        .font(.system(size: 20, weight: .black).width(.expanded))
                        .monospacedDigit()
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                    Text(label)
                        .font(.system(size: 9, weight: .bold))
                        .kerning(1)
                        .foregroundStyle(.white.opacity(0.55))
                }
                .padding(.horizontal, 12)
            }
            .frame(width: 104, height: 104)
            Text(detail)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.white.opacity(0.7))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    /// Posledních až 10 rozhodnutých zápasů, od nejstaršího: true = výhra.
    private var recentForm: [Bool] {
        guard let me = store.profile?.id else { return [] }
        return store.matches
            .filter { $0.countsForCompetitiveRecord && $0.winner != nil }
            .sorted { $0.createdAt < $1.createdAt }
            .suffix(10)
            .map { match in match.winner.map { match.players[$0].id == me } ?? false }
    }

    private func animateIn() {
        if reduceMotion {
            shown = 1
            dots = 10
            return
        }
        withAnimation(.timingCurve(0.2, 0.7, 0.2, 1, duration: 1.1).delay(0.15)) { shown = 1 }
        for index in 0..<10 {
            withAnimation(.spring(response: 0.32, dampingFraction: 0.55).delay(0.35 + Double(index) * 0.05)) {
                dots = index + 1
            }
        }
    }
}

/// Lehká křivka průměru z posledních zápasů: při úvodu se nakreslí zleva doprava,
/// plocha pod ní se rozsvítí a poslední zápas dostane tečku. Nad ní posun proti dřívějším zápasům.
private struct HomeAverageTrend: View {
    var values: [Double]
    /// 0…1 z úvodní animace hlavičky.
    var progress: Double

    private static let down = Color(red: 1, green: 0.36, blue: 0.33)

    /// Posun: průměr novější poloviny proti starší.
    static func delta(_ values: [Double]) -> Double? {
        guard values.count >= 4 else { return nil }
        let half = values.count / 2
        let older = values.prefix(half), newer = values.suffix(half)
        return newer.reduce(0, +) / Double(newer.count) - older.reduce(0, +) / Double(older.count)
    }

    static func summary(_ values: [Double]) -> String {
        guard let delta = delta(values) else { return "Zatím málo zápasů na vývoj" }
        let amount = String(format: "%.1f", abs(delta))
        return delta >= 0 ? "Za posledních \(values.count) zápasů roste o \(amount)" : "Za posledních \(values.count) zápasů klesá o \(amount)"
    }

    var body: some View {
        if values.count < 2 {
            Text("Křivka se ukáže\npo pár zápasech")
                .font(.system(size: 11, weight: .semibold))
                .multilineTextAlignment(.trailing)
                .foregroundStyle(.white.opacity(0.4))
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .trailing)
        } else {
            let delta = Self.delta(values)
            let color = (delta ?? 0) >= 0 ? Theme.brand : Self.down
            VStack(alignment: .trailing, spacing: 4) {
                if let delta {
                    HStack(spacing: 3) {
                        Image(systemName: delta >= 0 ? "arrow.up.right" : "arrow.down.right")
                            .font(.system(size: 9, weight: .heavy))
                        Text(String(format: "%@%.1f", delta >= 0 ? "+" : "−", abs(delta)))
                            .font(.system(size: 11, weight: .heavy).width(.expanded))
                            .monospacedDigit()
                        Text("· \(values.count) z.")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.45))
                    }
                    .foregroundStyle(color)
                    // Hodnota z úvodu je hned konečná (animuje se jen kreslení), proto vlastní zpožděný nájezd.
                    .opacity(progress >= 1 ? 1 : 0)
                    .animation(.easeOut(duration: 0.4).delay(progress >= 1 ? 1.1 : 0), value: progress >= 1)
                }
                GeometryReader { geo in
                    let points = Self.points(values, in: geo.size)
                    ZStack(alignment: .topLeading) {
                        Self.area(points, height: geo.size.height)
                            .fill(LinearGradient(colors: [color.opacity(0.32), color.opacity(0)], startPoint: .top, endPoint: .bottom))
                            .opacity(progress)
                            .mask(alignment: .leading) {
                                Rectangle().frame(width: geo.size.width * progress)
                            }
                        Self.line(points)
                            .trim(from: 0, to: progress)
                            .stroke(color, style: StrokeStyle(lineWidth: 2.2, lineCap: .round, lineJoin: .round))
                            .shadow(color: color.opacity(0.55), radius: 5)
                        if let last = points.last {
                            Circle()
                                .fill(color)
                                .frame(width: 7, height: 7)
                                .background(Circle().fill(color.opacity(0.3)).frame(width: 15, height: 15))
                                .scaleEffect(progress >= 1 ? 1 : 0.2)
                                .opacity(progress >= 1 ? 1 : 0)
                                // Tečka naskočí, až čára dojede na konec.
                                .animation(.spring(response: 0.35, dampingFraction: 0.55).delay(progress >= 1 ? 1.55 : 0), value: progress >= 1)
                                .position(last)
                        }
                    }
                }
            }
            .accessibilityHidden(true)
        }
    }

    private static func points(_ values: [Double], in size: CGSize) -> [CGPoint] {
        let low = values.min() ?? 0, high = values.max() ?? 1
        let span = max(high - low, 4)
        let mid = (high + low) / 2
        let inset: CGFloat = 5
        return values.enumerated().map { index, value in
            CGPoint(
                x: inset + (size.width - inset * 2) * CGFloat(index) / CGFloat(values.count - 1),
                y: inset + (size.height - inset * 2) * CGFloat(0.5 - (value - mid) / span)
            )
        }
    }

    /// Hladká křivka přes body (střední body úseků jako kotvy).
    private static func line(_ points: [CGPoint]) -> Path {
        Path { path in
            guard let first = points.first else { return }
            path.move(to: first)
            for index in 1..<points.count {
                let previous = points[index - 1], point = points[index]
                let mid = CGPoint(x: (previous.x + point.x) / 2, y: (previous.y + point.y) / 2)
                path.addQuadCurve(to: mid, control: previous)
                if index == points.count - 1 { path.addQuadCurve(to: point, control: point) }
            }
        }
    }

    private static func area(_ points: [CGPoint], height: CGFloat) -> Path {
        var path = line(points)
        guard let first = points.first, let last = points.last else { return path }
        path.addLine(to: CGPoint(x: last.x, y: height))
        path.addLine(to: CGPoint(x: first.x, y: height))
        path.closeSubpath()
        return path
    }
}

struct CountingNumber: View, Animatable {
    var value: Double?
    var format: String
    var suffix = ""

    var animatableData: Double {
        get { value ?? 0 }
        set { if value != nil { value = newValue } }
    }

    var body: some View {
        Text(value.map { String(format: format, $0) + suffix } ?? "—")
    }
}

/// Logo Dartiqo: D je na místě, šipka po načtení přiletí zprava shora a zapíchne se dovnitř.
/// Na místě šipky se pak objeví výřez jako v logu.
private struct AnimatedLogo: View {
    var size: CGFloat
    @Environment(\.launchCovering) private var launchCovering
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var dShown = false
    /// 0 = šipka daleko vpravo nahoře, 1 = zapíchnutá v D.
    @State private var flight: CGFloat = 0
    @State private var landed = false

    var body: some View {
        ZStack {
            // D s výřezem šipky, který se objeví při dopadu.
            Image("LogoD")
                .resizable()
                .scaledToFit()
                .overlay {
                    Image("LogoDart")
                        .resizable()
                        .scaledToFit()
                        .opacity(landed ? 1 : 0)
                        .blendMode(.destinationOut)
                }
                .compositingGroup()
                .foregroundStyle(.white)

            // Letící šipka: jede po své ose z pravého horního rohu.
            Image("LogoDart")
                .resizable()
                .scaledToFit()
                .foregroundStyle(.white)
                .offset(x: (1 - flight) * size * 1.6, y: -(1 - flight) * size * 1.6)
                .opacity(landed ? 0 : (flight > 0 ? 1 : 0))
        }
        .frame(width: size, height: size)
        .shadow(color: .black.opacity(0.15), radius: 4, y: 2)
        .onAppear { if !launchCovering { play() } }
        .onChange(of: launchCovering) { _, covering in
            if !covering { play() }
        }
        .onTapGesture { replay() }
    }

    private func play() {
        guard !dShown else { return }
        if reduceMotion {
            dShown = true
            landed = true
            flight = 1
            return
        }
        dShown = true
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(250))
            withAnimation(.easeIn(duration: 0.32)) { flight = 1 } completion: {
                landed = true
            }
        }
    }

    /// Klepnutí na logo pustí přílet šipky znovu.
    private func replay() {
        guard landed, !reduceMotion else { return }
        landed = false
        var reset = Transaction()
        reset.disablesAnimations = true
        withTransaction(reset) { flight = 0 }
        withAnimation(.easeIn(duration: 0.32)) { flight = 1 } completion: {
            landed = true
        }
    }
}
