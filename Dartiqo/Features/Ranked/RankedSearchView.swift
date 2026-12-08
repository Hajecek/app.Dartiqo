import SwiftUI

/// Hledání soupeře v rankedu. Zařadí hráče do fronty a čeká na soupeře.
/// Nalezený zápas hráč potvrdí, po potvrzení obou hostitel zápas spustí.
/// Úvod ukáže vzájemné zápasy a formu obou hráčů a odpočet hráče přesune do hry.
struct RankedSearchView: View {
    @ObservedObject var session: OnlineSession
    /// Stav z ranked obrazovky. Může být ještě prázdný, proto se při otevření načte znovu.
    var initialStanding: RankedStanding
    /// Zápas běží nebo soupeř dlouho nepotvrzuje: pokračuje se do místnosti.
    var onFound: (String) -> Void
    var onCancel: () -> Void
    /// Zavře celý ranked a vrátí Domů.
    var onHome: () -> Void

    @EnvironmentObject private var store: AppStore
    @ObservedObject private var account = DartiqoAccount.shared
    @State private var screenWidth: CGFloat = 390
    @State private var phase: Phase = .queueing
    @State private var started = Date()
    /// Čas hledání se po nalezení soupeře zastaví.
    @State private var foundAt: Date?
    /// Do kdy musí hráč zápas potvrdit.
    @State private var acceptBy = Date()
    @State private var acceptedAt: Date?
    @State private var countdown = 5
    @State private var notice: String?
    @State private var cancelling = false
    /// Vzájemné zápasy a forma pro úvod zápasu.
    @State private var versus: RankedVersus?
    @State private var versusFailed = false
    @State private var versusIn = false
    /// Nové hledání po propadlém zápase spustí průběh znovu.
    @State private var attempt = 0
    /// Čerstvě načtený stav hráče ze serveru.
    @State private var loadedStanding: RankedStanding?
    /// Kdy se po soupeřově nepotvrzení samo spustí nové hledání.
    @State private var retryAt: Date?

    private var standing: RankedStanding { loadedStanding ?? initialStanding }

    /// Na potvrzení zápasu je patnáct sekund.
    private static let acceptWindow: TimeInterval = 15
    /// Soupeř mohl zápas uvidět o chvíli později, má pár sekund navíc.
    private static let opponentGrace: TimeInterval = 4
    /// Když potvrdili oba, čeká se ještě na spuštění od hostitele.
    private static let startGrace: TimeInterval = 12
    /// Úvod zápasu s odpočtem.
    private static let introSeconds = 8
    /// Po soupeřově nepotvrzení se za chvíli hledá samo znovu.
    private static let autoRetry: TimeInterval = 5

    private enum Phase: Equatable {
        case queueing
        case searching
        /// Soupeř je tu, čeká se na potvrzení.
        case found
        /// Hráč potvrdil, čeká se na soupeře.
        case accepted
        /// Oba potvrdili: úvod se vzájemnými zápasy a odpočet do hry.
        case starting
        /// Hráč zápas nepotvrdil včas.
        case missed
        /// Soupeř zápas nepotvrdil, nebo se nespustil.
        case opponentMissed
    }

    private var opponentReady: Bool { opponent?.ready == true }

    private var opponent: OnlinePlayer? {
        session.match?.players.first { !$0.you }
    }

    private var paired: Bool {
        phase == .found || phase == .accepted || phase == .starting
    }

    /// Zápas je nalezený a čeká se na potvrzení jednoho z hráčů.
    private var awaitingConfirm: Bool {
        (phase == .found || phase == .accepted) && opponent != nil && notice == nil
    }

    private var expired: Bool {
        phase == .missed || phase == .opponentMissed
    }

    var body: some View {
        screen
            .navigationBarBackButtonHidden()
            .toolbar(.hidden, for: .navigationBar)
            .toolbar { actions }
            // Během odpočtu se už nic nevolí, lišta zmizí.
            .toolbar(phase == .starting ? Visibility.hidden : Visibility.visible, for: .bottomBar)
            .task {
                if let fresh = try? await account.api?.rankedOverview().standing {
                    loadedStanding = fresh
                }
            }
            .task(id: attempt) { await run() }
            .task(id: phase) { await autoSearchAgain() }
            .modifier(feedback)
    }

    private var feedback: RankedSearchFeedback {
        RankedSearchFeedback(
            success: phase == .found || phase == .starting,
            failure: phase == .missed || phase == .opponentMissed,
            phase: phase.hashValue,
            tick: phase == .starting ? countdown : 0
        )
    }

    private var screen: some View {
        VStack(spacing: 0) {
            Text(headline)
                .font(.system(size: 26, weight: .heavy).width(.expanded))
                .kerning(-0.4)
                .foregroundStyle(headlineColor)
                .multilineTextAlignment(.center)
                .contentTransition(.opacity)
                .padding(.top, 24)
                .animation(.smooth, value: phase)
            Spacer(minLength: 8)
            middle
            Spacer(minLength: 20)
            // Potvrzení drží dole, hned nad tlačítky, kde má hráč palec.
            if awaitingConfirm {
                pairedStatus
                    .padding(.bottom, 8)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
            // Body obou hráčů ukazuje karta zápasu, pod ní už by se opakovaly.
            if !paired {
                pointsCard
                    .padding(.bottom, 8)
                    .transition(.opacity)
            }
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 12)
        .frame(maxWidth: 560)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background { glow }
        .background(Color.black.ignoresSafeArea())
        .animation(.spring(duration: 0.5, bounce: 0.2), value: phase)
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { screenWidth = $0 }
    }

    @ViewBuilder
    private var glow: some View {
        if phase == .missed {
            // Propadlý zápas: celá obrazovka do červena, ať je hned jasné, co se stalo.
            ZStack {
                LinearGradient(colors: [Self.missedRed, Self.missedRed.opacity(0.55), Color(red: 0.12, green: 0.02, blue: 0.03)],
                               startPoint: .top, endPoint: .bottom)
                RadialGradient(colors: [Color.white.opacity(0.12), .clear], center: .init(x: 0.5, y: 0.38), startRadius: 10, endRadius: 260)
            }
            .ignoresSafeArea()
            .transition(.opacity)
        } else if paired || expired {
            RadialGradient(colors: [(expired ? Color.orange : Theme.brand).opacity(0.16), .clear], center: .top, startRadius: 10, endRadius: 420)
                .ignoresSafeArea()
                .transition(.opacity)
        } else if notice == nil {
            // Hledání: za odznakem jemná záře v barvě vlastní ligy.
            RadialGradient(colors: [standing.league.style.mid.opacity(0.22), .clear],
                           center: .init(x: 0.5, y: 0.33), startRadius: 20, endRadius: 360)
                .ignoresSafeArea()
                .transition(.opacity)
        }
    }

    private static let missedRed = Color(red: 0.78, green: 0.1, blue: 0.13)

    /// Střed obrazovky podle fáze: hledání, nalezený zápas s úvodem, nebo propadlý zápas.
    @ViewBuilder
    private var middle: some View {
            if expired {
                expiredView
                    .transition(.scale(scale: 0.9).combined(with: .opacity))
            } else if paired, let opponent, notice == nil {
                matchCard(opponent)
                    .transition(.scale(scale: 0.92).combined(with: .opacity))
                if phase == .starting, !versusFailed {
                    Spacer(minLength: 12)
                    versusPanel
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
                if phase == .starting {
                    Spacer(minLength: 8)
                    pairedStatus
                }
            } else {
                radar
                Spacer(minLength: 8)
                status
            }
    }

    // MARK: Průběh

    private func run() async {
        guard let api = account.api else {
            notice = "Přihlas se k účtu Dartiqo."
            return
        }
        started = .now
        phase = .queueing
        notice = nil
        foundAt = nil
        acceptedAt = nil
        versus = nil
        versusFailed = false
        cancelling = false
        var id: String
        do {
            let found = try await api.rankedQueue()
            session.adopt(found.match)
            id = found.match.id
        } catch let failure as OnlineFailure {
            if let match = failure.match, match.member {
                session.adopt(match)
                onFound(match.id)
            } else {
                notice = failure.message
            }
            return
        } catch {
            notice = error.localizedDescription
            return
        }
        phase = .searching

        while !Task.isCancelled, !cancelling {
            guard let match = session.match, match.id == id else { return }
            if match.isLive {
                await kickoff(id)
                if !Task.isCancelled, !cancelling { onFound(id) }
                return
            }
            if !match.isOpen {
                notice = "Lobby vypršelo. Zkus hledat znovu."
                return
            }
            if match.players.count == 2 {
                if !paired {
                    foundAt = .now
                    acceptBy = .now.addingTimeInterval(Self.acceptWindow)
                    acceptedAt = nil
                    phase = .found
                }
                if let acceptedAt {
                    if match.you?.ready != true {
                        await session.setReady(true)
                    } else if match.isHost, match.players.allSatisfy(\.ready) {
                        await session.start()
                    }
                    if session.match?.isLive == true { continue }
                    // Soupeř nestihl potvrdit, nebo se zápas nespustil.
                    let bothReady = session.match?.players.allSatisfy(\.ready) == true
                    let grace = bothReady ? Self.startGrace : Self.opponentGrace
                    if Date.now > max(acceptBy, acceptedAt).addingTimeInterval(grace) {
                        await expire(.opponentMissed)
                        return
                    }
                } else if Date.now > acceptBy {
                    await expire(.missed)
                    return
                }
            } else if paired {
                // Soupeř odešel dřív, než zápas začal. Hledá se dál.
                foundAt = nil
                acceptedAt = nil
                phase = .searching
            }
            try? await Task.sleep(for: .milliseconds(paired ? 700 : 2000))
            if paired || Task.isCancelled || cancelling {
                await session.pull(id)
            } else if let next = try? await api.rankedQueue().match {
                // Během čekání se fronta volá znovu: server rozšíří okruh lig a spojí nás s jiným čekajícím.
                session.adopt(next)
                id = next.id
            } else {
                await session.pull(id)
            }
        }
    }

    /// Úvod zápasu: vzájemné zápasy, forma a odpočet do hry.
    private func kickoff(_ id: String) async {
        countdown = Self.introSeconds
        phase = .starting
        if let api = account.api {
            Task {
                let loaded = try? await api.rankedVersus(id)
                withAnimation(.smooth) {
                    versus = loaded
                    versusFailed = loaded == nil
                }
            }
        }
        for value in stride(from: Self.introSeconds, through: 1, by: -1) {
            withAnimation(.spring(duration: 0.35, bounce: 0.4)) { countdown = value }
            try? await Task.sleep(for: .seconds(1))
        }
    }

    /// Zápas propadl: lobby se zruší a hráč už jen odejde nebo hledá znovu.
    private func expire(_ next: Phase) async {
        cancelling = true
        if session.match != nil, session.match?.isLive != true {
            _ = await session.abandon()
        }
        cancelling = false
        phase = next
    }

    private func searchAgain() {
        retryAt = nil
        session.returnToHall()
        attempt += 1
    }

    /// Soupeř nepotvrdil: hráč za nic nemůže, takže se po chvíli hledá dál samo.
    private func autoSearchAgain() async {
        guard phase == .opponentMissed else {
            retryAt = nil
            return
        }
        retryAt = .now.addingTimeInterval(Self.autoRetry)
        try? await Task.sleep(for: .seconds(Self.autoRetry))
        guard !Task.isCancelled, phase == .opponentMissed else { return }
        searchAgain()
    }

    private func accept() {
        guard phase == .found else { return }
        acceptedAt = .now
        phase = .accepted
        Task { await session.setReady(true) }
    }

    private func decline(reason: String? = nil) async {
        cancelling = true
        if session.match != nil, session.match?.isLive != true {
            _ = await session.abandon()
        }
        if let reason {
            cancelling = false
            notice = reason
        } else {
            onCancel()
        }
    }

    private func cancel() {
        guard !cancelling else { return }
        if notice != nil {
            onCancel()
            return
        }
        Task { await decline() }
    }

    // MARK: Hledání

    private var radar: some View {
        ZStack {
            if notice == nil {
                RankedSearchSweep(color: standing.league.style.light)
                RankedSearchPulse(color: standing.league.style.light)
            }
            RankedBadge(league: standing.league, division: standing.division, size: 132)
        }
        .frame(height: 250)
        .frame(maxWidth: .infinity)
    }

    /// Pod odznakem čas hledání a okruh, ve kterém se zrovna hledá.
    private var status: some View {
        VStack(spacing: 22) {
            if let notice {
                Text(notice)
                    .font(.system(size: 15))
                    .foregroundStyle(.red.opacity(0.9))
                    .multilineTextAlignment(.center)
            } else {
                TimelineView(.periodic(from: started, by: 1)) { context in
                    VStack(spacing: 22) {
                        Text(elapsed(at: context.date))
                            .font(.system(size: 56, weight: .black).width(.expanded))
                            .monospacedDigit()
                            .foregroundStyle(.white)
                            .contentTransition(.numericText(countsDown: false))
                            .animation(.smooth, value: elapsed(at: context.date))
                            .accessibilityLabel("Čas hledání \(elapsed(at: context.date))")
                        searchScope(at: context.date)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity)
    }

    /// Okruh hledání se s čekáním rozšiřuje stejně jako na serveru (RankedLeagues::SEARCH_STEPS).
    private static let scopeSteps: [TimeInterval] = [20, 45]

    private func scopeStage(at date: Date) -> Int {
        let waited = date.timeIntervalSince(started)
        return Self.scopeSteps.filter { waited >= $0 }.count
    }

    /// Jak daleko je čekání v daném kroku: krok se plní, dokud se okruh nerozšíří.
    private func scopeFill(_ step: Int, at date: Date) -> CGFloat {
        let waited = date.timeIntervalSince(started)
        let from = step == 0 ? 0 : Self.scopeSteps[step - 1]
        guard step < Self.scopeSteps.count else { return waited >= from ? 1 : 0 }
        let to = Self.scopeSteps[step]
        return CGFloat(min(1, max(0, (waited - from) / (to - from))))
    }

    /// Tři kroky okruhu hledání: vlastní liga, liga výš a níž, všechny ligy.
    private func searchScope(at date: Date) -> some View {
        let stage = scopeStage(at: date)
        let style = standing.league.style
        let labels = [standing.league.name, "± 1 liga", "Všechny"]
        let text: String
        switch stage {
        case 0: text = "Hledám v lize \(standing.league.name)"
        case 1: text = "Hledám i o ligu výš a níž"
        default: text = "Hledám ve všech ligách"
        }
        return VStack(spacing: 14) {
            HStack(spacing: 6) {
                ForEach(0..<3, id: \.self) { step in
                    VStack(alignment: .leading, spacing: 8) {
                        GeometryReader { proxy in
                            ZStack(alignment: .leading) {
                                Capsule().fill(Color.white.opacity(0.1))
                                Capsule()
                                    .fill(style.gradient)
                                    .frame(width: proxy.size.width * scopeFill(step, at: date))
                                    .animation(.linear(duration: 1), value: scopeFill(step, at: date))
                            }
                        }
                        .frame(height: 5)
                        Text(labels[step])
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(.white.opacity(step == stage ? 0.9 : step < stage ? 0.5 : 0.3))
                            .lineLimit(1)
                    }
                }
            }
            Text(text)
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(.white.opacity(0.6))
                .contentTransition(.opacity)
                .animation(.smooth, value: stage)
        }
        .padding(.horizontal, 8)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(text)
    }

    // MARK: Nalezený soupeř

    /// Souboj dvou stran: každá polovina v barvě ligy svého hráče, šikmý řez a VS uprostřed.
    private func matchCard(_ opponent: OnlinePlayer) -> some View {
        let me = session.match?.you
        let opponentLeague = RankedLeague(tier: opponent.tier ?? 0)
        let shape = RoundedRectangle(cornerRadius: 28, style: .continuous)
        return HStack(spacing: 0) {
            fighterSide(
                name: me?.name ?? "Ty",
                photo: store.profile?.photoJPEG ?? me.flatMap { session.photo($0.photo) },
                league: standing.league,
                division: standing.division,
                points: standing.points,
                ready: me?.ready == true || phase == .starting,
                you: true
            )
            .offset(x: versusIn ? 0 : -60)
            fighterSide(
                name: opponent.name,
                photo: session.photo(opponent.photo),
                league: opponentLeague,
                division: opponent.division,
                points: opponent.rankedPoints,
                ready: opponent.ready || phase == .starting,
                you: false
            )
            .offset(x: versusIn ? 0 : 60)
        }
        .opacity(versusIn ? 1 : 0)
        .background {
            RankedVersusBackdrop(
                left: standing.league.style,
                right: opponentLeague.style,
                leftReady: me?.ready == true || phase == .starting,
                rightReady: opponent.ready || phase == .starting,
                stripHeight: compact ? 0 : Self.stripHeight
            )
        }
        .overlay(alignment: .top) {
            versusEmblem
                .padding(.top, fighterTop + avatarSize / 2 + 4 - 24)
                .scaleEffect(versusIn ? 1 : 2.2)
                .opacity(versusIn ? 1 : 0)
        }
        .clipShape(shape)
        .overlay(shape.strokeBorder(Color.white.opacity(0.1), lineWidth: 1))
        .shadow(color: .black.opacity(0.5), radius: 24, y: 12)
        .onAppear {
            withAnimation(.spring(duration: 0.6, bounce: 0.32)) { versusIn = true }
        }
        .onDisappear { versusIn = false }
    }

    /// V úvodu zápasu se karta zmenší, ať se vejdou vzájemné zápasy.
    private var compact: Bool { phase == .starting }
    private var avatarSize: CGFloat { compact ? 64 : 92 }
    private var fighterTop: CGFloat { compact ? 18 : 26 }

    private var versusEmblem: some View {
        ZStack {
            Circle()
                .fill(Color.black)
            Circle()
                .strokeBorder(Theme.brand, lineWidth: 2)
            if phase == .starting {
                Text("\(countdown)")
                    .font(.system(size: 24, weight: .black).width(.expanded))
                    .monospacedDigit()
                    .foregroundStyle(Theme.brand)
                    .contentTransition(.numericText(countsDown: true))
            } else {
                Text("VS")
                    .font(.system(size: 16, weight: .black).width(.expanded))
                    .italic()
                    .foregroundStyle(Theme.brand)
            }
        }
        .frame(width: 48, height: 48)
        .shadow(color: Theme.brand.opacity(0.45), radius: 14)
        .accessibilityHidden(true)
    }

    private func fighterSide(
        name: String,
        photo: Data?,
        league: RankedLeague,
        division: Int?,
        points: Int?,
        ready: Bool,
        you: Bool
    ) -> some View {
        let title = RankedRank.title(league, division)
        // Po potvrzení se kroužek obarví zeleně, soupeř, na kterého se čeká, pulzuje.
        let waiting = phase == .accepted && !ready
        let ringReady = ready && phase != .starting
        return VStack(spacing: 0) {
            Avatar(name: name, size: avatarSize, photo: photo)
                .padding(4)
                .overlay(Circle().strokeBorder(ringReady ? AnyShapeStyle(Theme.positive) : AnyShapeStyle(league.style.gradient), lineWidth: 3))
                .background {
                    Circle()
                        .fill(league.style.mid.opacity(0.35))
                        .blur(radius: 22)
                        .scaleEffect(1.25)
                    if waiting {
                        RankedWaitingPulse(color: league.style.light, size: avatarSize + 8)
                    }
                }
                .overlay(alignment: .topLeading) {
                    if you {
                        Text("TY")
                            .font(.system(size: 10, weight: .black).width(.expanded))
                            .foregroundStyle(.black)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(Theme.brand, in: Capsule())
                            .offset(x: -2, y: 2)
                    }
                }
                .overlay(alignment: .bottom) {
                    RankedBadge(league: league, division: division, size: compact ? 26 : 34)
                        .offset(y: compact ? 14 : 20)
                }
                .padding(.top, fighterTop)
                .padding(.bottom, compact ? 18 : 26)
            Text(name)
                .font(.system(size: compact ? 15 : 17, weight: .heavy))
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.65)
                .padding(.horizontal, 10)
            Text(title.uppercased())
                .font(.system(size: 11, weight: .black).width(.expanded))
                .tracking(1.2)
                .foregroundStyle(league.style.gradient)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .padding(.top, 3)
            if let points, !compact {
                HStack(alignment: .firstTextBaseline, spacing: 3) {
                    Text("\(points)")
                        .font(.system(size: 24, weight: .black).width(.expanded))
                        .monospacedDigit()
                        .foregroundStyle(.white)
                    Text(league.promoteAt(division).map { "/ \($0)" } ?? "b.")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(.white.opacity(0.4))
                }
                .padding(.top, 10)
                RankedPointsBar(league: league, points: points, promoteAt: league.promoteAt(division), height: 4)
                    .frame(width: 88)
                    .padding(.top, 6)
            }
            if !compact {
                statusStrip(ready: ready)
                    .padding(.top, 18)
            }
        }
        .padding(.bottom, compact ? 16 : 0)
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(you ? "Ty" : name), \(title)\(points.map { ", \($0) bodů" } ?? "")")
        .accessibilityValue(ready ? "Potvrzeno" : "Čeká na potvrzení")
    }

    /// Výška stavového pruhu dole na kartě.
    static let stripHeight: CGFloat = 36

    /// Pruh přes spodek poloviny. Podklad kreslí pozadí karty, aby končil na šikmém řezu.
    private func statusStrip(ready: Bool) -> some View {
        HStack(spacing: 6) {
            Image(systemName: ready ? "checkmark.circle.fill" : "clock")
                .contentTransition(.symbolEffect(.replace))
            Text(ready ? "POTVRZENO" : "ČEKÁ")
                .tracking(1)
        }
        .font(.system(size: 11, weight: .black).width(.expanded))
        .foregroundStyle(ready ? Theme.positive : .white.opacity(0.4))
        .frame(maxWidth: .infinity)
        .frame(height: Self.stripHeight)
        .animation(.smooth, value: ready)
    }

    /// Pod kartou: čas na potvrzení, čekání na soupeře, nebo odpočet do hry.
    @ViewBuilder
    private var pairedStatus: some View {
        switch phase {
        case .starting:
            HStack(spacing: 8) {
                Image(systemName: "timer")
                    .foregroundStyle(Theme.brand)
                Text("Hra začíná za \(countdown) s")
                    .foregroundStyle(.white)
                    .contentTransition(.numericText(countsDown: true))
                Text("·").foregroundStyle(.white.opacity(0.3))
                Text("501 · double out · na 3 legy")
                    .foregroundStyle(.white.opacity(0.5))
            }
            .font(.system(size: 13, weight: .semibold))
            .monospacedDigit()
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .frame(maxWidth: .infinity)
            .accessibilityElement(children: .combine)
        case .accepted where opponentReady:
            VStack(spacing: 12) {
                ZStack {
                    Circle()
                        .stroke(Theme.positive.opacity(0.35), lineWidth: 5)
                    ProgressView()
                        .controlSize(.large)
                        .tint(Theme.positive)
                }
                .frame(width: 64, height: 64)
                VStack(spacing: 4) {
                    Text("Oba jste potvrdili")
                        .font(.system(size: 17, weight: .heavy))
                        .foregroundStyle(.white)
                    Text("Připravuju zápas…")
                        .font(.system(size: 14))
                        .foregroundStyle(.white.opacity(0.5))
                }
            }
            .frame(maxWidth: .infinity)
            .accessibilityElement(children: .combine)
        case .accepted:
            TimelineView(.animation(minimumInterval: 1 / 30)) { context in
                let deadline = max(acceptBy, acceptedAt ?? acceptBy).addingTimeInterval(Self.opponentGrace)
                let total = Self.acceptWindow + Self.opponentGrace
                let left = max(0, deadline.timeIntervalSince(context.date))
                countdownBlock(
                    left: left,
                    total: total,
                    tint: Theme.positive,
                    title: Text("\(Image(systemName: "checkmark.circle.fill")) Potvrzeno")
                        .foregroundStyle(Theme.positive),
                    caption: "Čekáme, až potvrdí i soupeř",
                    warns: false
                )
            }
            .frame(maxWidth: .infinity)
        default:
            TimelineView(.animation(minimumInterval: 1 / 30)) { context in
                let left = max(0, acceptBy.timeIntervalSince(context.date))
                let urgent = left <= 5
                countdownBlock(
                    left: left,
                    total: Self.acceptWindow,
                    tint: urgent ? Self.urgentRed : Theme.brand,
                    title: Text("Přijmi zápas")
                        .foregroundStyle(.white),
                    caption: urgent
                        ? "Pospěš si, zápas za chvíli propadne"
                        : "Klepni na Přijmout. Bez potvrzení zápas propadne."
                )
            }
            .frame(maxWidth: .infinity)
        }
    }

    private static let urgentRed = Color(red: 1, green: 0.27, blue: 0.27)

    /// Odpočet potvrzení: kruh se sekundami, který ubývá, a vedle něj co se po hráči chce.
    private func countdownBlock(left: TimeInterval, total: TimeInterval, tint: Color, title: Text, caption: String, warns: Bool = true) -> some View {
        let seconds = Int(left.rounded(.up))
        let progress = total > 0 ? min(max(left / total, 0), 1) : 0
        let urgent = warns && left <= 5
        let accent = urgent ? Self.urgentRed : tint
        let shape = RoundedRectangle(cornerRadius: 26, style: .continuous)
        return HStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(accent.opacity(0.1))
                Circle()
                    .stroke(Color.white.opacity(0.08), lineWidth: 6)
                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(accent, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .shadow(color: accent.opacity(0.7), radius: urgent ? 8 : 5)
                VStack(spacing: -2) {
                    Text("\(seconds)")
                        .font(.system(size: 26, weight: .black).width(.expanded))
                        .monospacedDigit()
                        .contentTransition(.numericText(countsDown: true))
                        .animation(.snappy, value: seconds)
                    Text("SEK")
                        .font(.system(size: 9, weight: .heavy).width(.expanded))
                        .tracking(1)
                        .opacity(0.55)
                }
                .foregroundStyle(urgent ? accent : .white)
            }
            .frame(width: 72, height: 72)
            .scaleEffect(urgent && seconds > 0 ? 1.06 : 1)
            .animation(.spring(duration: 0.3, bounce: 0.5), value: seconds)
            VStack(alignment: .leading, spacing: 5) {
                title
                    .font(.system(size: 20, weight: .heavy))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Text(caption)
                    .font(.system(size: 14))
                    .foregroundStyle(urgent ? accent.opacity(0.9) : .white.opacity(0.55))
                    .fixedSize(horizontal: false, vertical: true)
                    .contentTransition(.opacity)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(14)
        .padding(.trailing, 6)
        .background {
            shape.fill(LinearGradient(colors: [accent.opacity(0.16), accent.opacity(0.04)], startPoint: .leading, endPoint: .trailing))
        }
        .overlay(shape.strokeBorder(accent.opacity(0.3), lineWidth: 1))
        .animation(.smooth, value: urgent)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(caption)
        .accessibilityValue("Zbývá \(seconds) sekund")
    }

    // MARK: Úvod zápasu

    /// Vzájemné zápasy a forma obou hráčů. Do příchodu dat drží místo.
    private var versusPanel: some View {
        let mine = standing.league.style
        let theirs = RankedLeague(tier: opponent?.tier ?? 0).style
        return VStack(spacing: 18) {
            if let versus {
                headToHead(versus.mutual, mine: mine, theirs: theirs)
                if !versus.recent.isEmpty {
                    recentGames(versus.recent)
                }
                tape(versus, mine: mine, theirs: theirs)
            } else {
                ProgressView()
                    .tint(.white)
                    .frame(maxWidth: .infinity, minHeight: 140)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 18)
        .modifier(LobbyPanel())
    }

    private func sectionLabel(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 11, weight: .bold))
            .kerning(1.3)
            .foregroundStyle(.white.opacity(0.4))
            .frame(maxWidth: .infinity)
    }

    /// Bilance vzájemných zápasů: výhry obou stran v barvách jejich lig a pruh převahy.
    private func headToHead(_ mutual: RankedVersus.Mutual, mine: RankedLeagueStyle, theirs: RankedLeagueStyle) -> some View {
        VStack(spacing: 10) {
            sectionLabel("VZÁJEMNÉ ZÁPASY")
            if mutual.played == 0 {
                VStack(spacing: 4) {
                    Text("První vzájemný zápas")
                        .font(.system(size: 19, weight: .heavy).width(.expanded))
                        .foregroundStyle(.white)
                    Text("Kdo dnes vyhraje, povede vzájemnou bilanci.")
                        .font(.system(size: 13))
                        .foregroundStyle(.white.opacity(0.5))
                }
                .multilineTextAlignment(.center)
            } else {
                HStack(alignment: .center) {
                    scoreColumn(mutual.wins, label: "TY", style: mine, leading: mutual.wins >= mutual.losses)
                    Spacer()
                    VStack(spacing: 1) {
                        Text("\(mutual.played)")
                            .font(.system(size: 17, weight: .heavy).width(.expanded))
                            .foregroundStyle(.white)
                        Text(mutual.draws > 0 ? "\(matchWord(mutual.played)) · \(mutual.draws) R" : matchWord(mutual.played))
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.45))
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 7)
                    .background(Color.white.opacity(0.06), in: Capsule())
                    Spacer()
                    scoreColumn(mutual.losses, label: "SOUPEŘ", style: theirs, leading: mutual.losses >= mutual.wins)
                }
                dominanceBar(left: mutual.wins, draws: mutual.draws, right: mutual.losses, mine: mine, theirs: theirs)
                Text(leaderText(mutual))
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(mutual.wins > mutual.losses ? Theme.brand : .white.opacity(0.6))
            }
        }
        .accessibilityElement(children: .combine)
    }

    private func scoreColumn(_ value: Int, label: String, style: RankedLeagueStyle, leading: Bool) -> some View {
        VStack(spacing: 0) {
            Text("\(value)")
                .font(.system(size: 44, weight: .black).width(.expanded))
                .monospacedDigit()
                .foregroundStyle(leading ? AnyShapeStyle(LinearGradient(colors: [style.light, style.mid], startPoint: .top, endPoint: .bottom)) : AnyShapeStyle(Color.white.opacity(0.4)))
            Text(label)
                .font(.system(size: 10, weight: .black).width(.expanded))
                .kerning(1)
                .foregroundStyle(.white.opacity(0.4))
        }
        .frame(minWidth: 72)
    }

    private func dominanceBar(left: Int, draws: Int, right: Int, mine: RankedLeagueStyle, theirs: RankedLeagueStyle) -> some View {
        let total = max(1, left + draws + right)
        return GeometryReader { proxy in
            let gaps = CGFloat([left, draws, right].filter { $0 > 0 }.count - 1) * 3
            let width = max(0, proxy.size.width - max(0, gaps))
            HStack(spacing: 3) {
                if left > 0 {
                    Capsule().fill(LinearGradient(colors: [mine.light, mine.mid], startPoint: .leading, endPoint: .trailing))
                        .frame(width: width * CGFloat(left) / CGFloat(total))
                }
                if draws > 0 {
                    Capsule().fill(Color.white.opacity(0.25))
                        .frame(width: width * CGFloat(draws) / CGFloat(total))
                }
                if right > 0 {
                    Capsule().fill(LinearGradient(colors: [theirs.mid, theirs.light], startPoint: .leading, endPoint: .trailing))
                        .frame(width: width * CGFloat(right) / CGFloat(total))
                }
            }
        }
        .frame(height: 8)
    }

    private func leaderText(_ mutual: RankedVersus.Mutual) -> String {
        if mutual.wins > mutual.losses { return "Vedeš \(mutual.wins):\(mutual.losses)" }
        if mutual.losses > mutual.wins { return "Soupeř vede \(mutual.losses):\(mutual.wins). Čas to otočit." }
        return "Vyrovnaná bilance \(mutual.wins):\(mutual.losses)"
    }

    private func matchWord(_ count: Int) -> String {
        count == 1 ? "zápas" : (2...4).contains(count) ? "zápasy" : "zápasů"
    }

    /// Poslední vzájemné zápasy od nejnovějšího: výsledek, kdy a průměry obou.
    private func recentGames(_ games: [RankedVersus.Game]) -> some View {
        VStack(spacing: 6) {
            sectionLabel("POSLEDNÍ ZÁPASY")
                .padding(.bottom, 2)
            ForEach(Array(games.sorted { $0.playedAt > $1.playedAt }.prefix(3).enumerated()), id: \.offset) { _, game in
                recentRow(game)
            }
        }
    }

    private func recentRow(_ game: RankedVersus.Game) -> some View {
        let mineBetter = (game.myAverage ?? 0) >= (game.theirAverage ?? 0)
        return HStack(spacing: 10) {
            resultChip(game)
            VStack(alignment: .leading, spacing: 1) {
                Text(playedText(game.playedAt))
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)
                Text(game.ranked ? "Ranked" : "Online")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(game.ranked ? Theme.brand : .white.opacity(0.4))
            }
            Spacer(minLength: 8)
            HStack(spacing: 6) {
                Text(game.myAverage.map { String(format: "%.1f", $0) } ?? "–")
                    .foregroundStyle(mineBetter ? .white : .white.opacity(0.45))
                Text(":").foregroundStyle(.white.opacity(0.25))
                Text(game.theirAverage.map { String(format: "%.1f", $0) } ?? "–")
                    .foregroundStyle(mineBetter ? .white.opacity(0.45) : .white)
            }
            .font(.system(size: 14, weight: .heavy).width(.expanded))
            .monospacedDigit()
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(Color.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    private func playedText(_ iso: String) -> String {
        guard let date = ISO8601DateFormatter().date(from: iso) else { return "Dříve" }
        if Calendar.current.isDateInToday(date) { return "Dnes" }
        if Calendar.current.isDateInYesterday(date) { return "Včera" }
        return date.formatted(.relative(presentation: .named).locale(Locale(identifier: "cs_CZ")))
    }

    private func resultChip(_ game: RankedVersus.Game) -> some View {
        let won = game.result == "won"
        let lost = game.result == "lost"
        return Text(won ? "V" : lost ? "P" : "R")
            .font(.system(size: 13, weight: .black))
            .foregroundStyle(won ? .black : .white)
            .frame(width: 28, height: 28)
            .background(won ? Theme.positive : lost ? Color.red.opacity(0.8) : Color.white.opacity(0.2), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .accessibilityLabel(won ? "Výhra" : lost ? "Prohra" : "Remíza")
    }

    /// Srovnání formy: hodnoty obou a oboustranný pruh, delší má lepší hráč.
    private func tape(_ versus: RankedVersus, mine: RankedLeagueStyle, theirs: RankedLeagueStyle) -> some View {
        VStack(spacing: 12) {
            sectionLabel("FORMA")
            tapeRow("Průměr",
                    left: versus.you.average.map { String(format: "%.1f", $0) } ?? "–",
                    right: versus.opponent.average.map { String(format: "%.1f", $0) } ?? "–",
                    values: (versus.you.average, versus.opponent.average), mine: mine, theirs: theirs)
            tapeRow("Výhry",
                    left: rate(versus.you).map { "\(Int(($0 * 100).rounded())) %" } ?? "–",
                    right: rate(versus.opponent).map { "\(Int(($0 * 100).rounded())) %" } ?? "–",
                    values: (rate(versus.you), rate(versus.opponent)), mine: mine, theirs: theirs)
            tapeRow("Série",
                    left: streak(versus.you.streak),
                    right: streak(versus.opponent.streak),
                    values: (Double(max(0, versus.you.streak)), Double(max(0, versus.opponent.streak))), mine: mine, theirs: theirs)
        }
    }

    private func tapeRow(_ label: String, left: String, right: String, values: (Double?, Double?), mine: RankedLeagueStyle, theirs: RankedLeagueStyle) -> some View {
        let better = compare(values.0, values.1)
        let top = max(values.0 ?? 0, values.1 ?? 0)
        let leftShare = top > 0 ? CGFloat((values.0 ?? 0) / top) : 0
        let rightShare = top > 0 ? CGFloat((values.1 ?? 0) / top) : 0
        return VStack(spacing: 6) {
            HStack {
                Text(left)
                    .foregroundStyle(better == .orderedAscending ? .white.opacity(0.5) : .white)
                    .frame(width: 90, alignment: .leading)
                Spacer()
                Text(label)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.45))
                Spacer()
                Text(right)
                    .foregroundStyle(better == .orderedDescending ? .white.opacity(0.5) : .white)
                    .frame(width: 90, alignment: .trailing)
            }
            .font(.system(size: 16, weight: .heavy).width(.expanded))
            .monospacedDigit()
            HStack(spacing: 4) {
                halfBar(share: leftShare, colors: [mine.mid, mine.light], alignment: .trailing, dim: better == .orderedAscending)
                halfBar(share: rightShare, colors: [theirs.light, theirs.mid], alignment: .leading, dim: better == .orderedDescending)
            }
            .frame(height: 5)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(label): ty \(left), soupeř \(right)")
    }

    private func halfBar(share: CGFloat, colors: [Color], alignment: Alignment, dim: Bool) -> some View {
        GeometryReader { proxy in
            ZStack(alignment: alignment) {
                Capsule().fill(Color.white.opacity(0.06))
                Capsule()
                    .fill(LinearGradient(colors: colors, startPoint: .leading, endPoint: .trailing))
                    .frame(width: proxy.size.width * min(1, max(0, share)))
                    .opacity(dim ? 0.45 : 1)
            }
        }
    }

    private func compare(_ mine: Double?, _ theirs: Double?) -> ComparisonResult {
        guard let mine, let theirs, mine != theirs else { return .orderedSame }
        return mine > theirs ? .orderedDescending : .orderedAscending
    }

    private func rate(_ form: RankedVersus.Form) -> Double? {
        form.played > 0 ? Double(form.wins) / Double(form.played) : nil
    }

    private func streak(_ value: Int) -> String {
        if value > 0 { return "\(value)V" }
        if value < 0 { return "\(-value)P" }
        return "–"
    }

    // MARK: Propadlý zápas

    /// Zápas se nepotvrdil včas: jen vysvětlení, body se nemění.
    private var expiredView: some View {
        let mine = phase == .missed
        let accent: Color = mine ? .white : .orange
        return VStack(spacing: 20) {
            ZStack {
                Circle()
                    .fill(accent.opacity(mine ? 0.12 : 0.14))
                    .frame(width: 156, height: 156)
                Circle()
                    .strokeBorder(accent.opacity(mine ? 0.35 : 0.4), style: StrokeStyle(lineWidth: 3, dash: mine ? [4, 7] : []))
                    .frame(width: 156, height: 156)
                VStack(spacing: 2) {
                    Image(systemName: mine ? "hourglass.bottomhalf.filled" : "person.fill.questionmark")
                        .font(.system(size: 50, weight: .semibold))
                        .foregroundStyle(accent)
                        .symbolEffect(.wiggle, options: .nonRepeating)
                    if mine {
                        Text("0:00")
                            .font(.system(size: 15, weight: .heavy).width(.expanded))
                            .monospacedDigit()
                            .foregroundStyle(.white.opacity(0.7))
                    }
                }
            }
            VStack(spacing: 8) {
                if mine {
                    Text("Čas na potvrzení vypršel")
                        .font(.system(size: 19, weight: .bold))
                        .foregroundStyle(.white)
                }
                Text(mine
                     ? "Na Přijmout bylo \(Int(Self.acceptWindow)) sekund. Zápas propadl a soupeř už hledá dalšího hráče."
                     : "Soupeř zápas včas nepotvrdil, takže se nespustil. Hned ti najdu dalšího.")
                    .font(.system(size: 16))
                    .foregroundStyle(.white.opacity(mine ? 0.75 : 0.6))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Label("Body ani bilance se nezměnily", systemImage: "checkmark.shield.fill")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(mine ? .white : Theme.positive)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background((mine ? Color.white : Theme.positive).opacity(mine ? 0.16 : 0.12), in: Capsule())
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: Spodek

    /// Tvoje liga a body. O ty se v zápase hraje.
    private var pointsCard: some View {
        let league = standing.league
        return HStack(spacing: 14) {
            RankedBadge(league: league, division: standing.division, size: 40)
                .frame(width: 54, height: 56)
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(standing.title)
                        .font(.system(size: 17, weight: .heavy).width(.expanded))
                        .foregroundStyle(league.style.gradient)
                        .lineLimit(1)
                    Spacer(minLength: 8)
                    Text("\(standing.points)")
                        .font(.system(size: 28, weight: .black).width(.expanded))
                        .monospacedDigit()
                        .foregroundStyle(.white)
                    Text(standing.promoteAt.map { "/ \($0) b." } ?? "bodů")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.45))
                }
                RankedPointsBar(league: league, points: standing.points, promoteAt: standing.promoteAt, height: 8)
            }
        }
        .padding(16)
        .modifier(LobbyPanel())
        .accessibilityElement(children: .combine)
    }

    private var headline: String {
        if notice != nil { return "Hledání skončilo" }
        switch phase {
        case .queueing: return "Řadím tě do fronty…"
        case .searching: return "Hledám soupeře…"
        case .found: return "Soupeř nalezen!"
        case .accepted: return opponentReady ? "Spouštím zápas…" : "Čekám na soupeře…"
        case .starting: return "Zápas začíná"
        case .missed: return "Zápas ti utekl"
        case .opponentMissed: return "Soupeř nepotvrdil"
        }
    }

    private var headlineColor: Color {
        switch phase {
        case .found: return Theme.brand
        case .missed: return .white
        case .opponentMissed: return .orange
        default: return .white
        }
    }

    /// Šířka, kterou lišta dole nabízí. Sama položky neroztáhne.
    private var barWidth: CGFloat { max(200, min(screenWidth, 760) - 72) }

    /// Volby drží spodní lišta: potvrzení s červeným odmítnutím, jinak zrušení hledání.
    @ToolbarContentBuilder
    private var actions: some ToolbarContent {
        switch phase {
        case .found: foundActions
        case .missed: missedActions
        case .opponentMissed: opponentMissedActions
        case .starting: ToolbarItem(placement: .bottomBar) { EmptyView() }
        default: cancelActions
        }
    }

    @ToolbarContentBuilder
    private var foundActions: some ToolbarContent {
        ToolbarItem(placement: .bottomBar) {
            Button(role: .destructive, action: cancel) {
                // Ikona je součástí textu: lišta z tlačítka s obrázkem a textem nechá jen obrázek.
                Text("\(Image(systemName: "xmark"))  Odmítnout")
                    .font(.headline)
                    .foregroundStyle(.red)
                    .lineLimit(1)
                    .fixedSize()
            }
            .disabled(cancelling)
        }
        ToolbarSpacer(.fixed, placement: .bottomBar)
        ToolbarItem(placement: .bottomBar) {
            Button(action: accept) {
                Text("\(Image(systemName: "checkmark"))  Přijmout")
                    .font(.headline)
                    .foregroundStyle(.black)
                    .lineLimit(1)
                    // Zbytek lišty po „Odmítnout“ a mezerách. Širší položku by lišta schovala do menu.
                    .frame(width: max(110, barWidth - 205))
            }
            .buttonStyle(.glassProminent)
            .tint(Theme.brand)
            .accessibilityLabel("Přijmout zápas")
        }
    }

    /// Propadlý zápas: už nejde potvrdit ani odmítnout, jen odejít domů.
    private var missedActions: some ToolbarContent {
        ToolbarItem(placement: .bottomBar) {
            Button(action: onHome) {
                Text("\(Image(systemName: "house.fill"))  Zpět domů")
                    .font(.headline)
                    .foregroundStyle(.black)
                    .lineLimit(1)
                    .frame(width: barWidth - 32)
            }
            .buttonStyle(.glassProminent)
            .tint(.white)
        }
    }

    @ToolbarContentBuilder
    private var opponentMissedActions: some ToolbarContent {
        ToolbarItem(placement: .bottomBar) {
            Button(action: onHome) {
                Text("\(Image(systemName: "house.fill"))  Domů")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .fixedSize()
            }
        }
        ToolbarSpacer(.fixed, placement: .bottomBar)
        ToolbarItem(placement: .bottomBar) {
            Button(action: searchAgain) {
                retryLabel(width: max(120, barWidth - 170))
            }
            .buttonStyle(.glassProminent)
            .tint(Theme.brand)
            .accessibilityHint("Hledání se spustí samo za pár sekund")
        }
    }

    /// „Hledat znovu“ s pruhem, který se za pět sekund naplní a hledání spustí samo.
    private func retryLabel(width: CGFloat) -> some View {
        TimelineView(.animation(minimumInterval: 1 / 30)) { context in
            let left = max(0, (retryAt ?? context.date).timeIntervalSince(context.date))
            let progress = retryAt == nil ? 0 : 1 - left / Self.autoRetry
            Text("\(Image(systemName: "bolt.fill"))  Hledat znovu")
                .font(.headline)
                .foregroundStyle(.black)
                .lineLimit(1)
                .frame(width: width, height: 34)
                .background(alignment: .leading) {
                    Capsule()
                        .fill(.black.opacity(0.18))
                        .frame(width: max(0, width * progress))
                }
        }
    }

    private var cancelActions: some ToolbarContent {
        ToolbarItem(placement: .bottomBar) {
            Button(role: phase == .accepted ? .destructive : nil, action: cancel) {
                Text(cancelTitle)
                    .font(.headline)
                    .foregroundStyle(phase == .accepted ? Color.red : Color.white)
                    .lineLimit(1)
                    .frame(width: barWidth)
            }
            .disabled(cancelling)
        }
    }

    private var cancelTitle: String {
        if notice != nil { return "Zpět" }
        return phase == .accepted ? "Opustit zápas" : "Zrušit hledání"
    }

    private func elapsed(at date: Date) -> String {
        let seconds = max(0, Int(date.timeIntervalSince(started)))
        return String(format: "%d:%02d", seconds / 60, seconds % 60)
    }
}

/// Rozbíhající se kruhy kolem odznaku během hledání.
private struct RankedSearchPulse: View {
    var color: Color

    var body: some View {
        TimelineView(.animation) { context in
            let time = context.date.timeIntervalSinceReferenceDate
            ZStack {
                ForEach(0..<3, id: \.self) { ring in
                    let progress = (time / 2.4 + Double(ring) / 3).truncatingRemainder(dividingBy: 1)
                    Circle()
                        .stroke(color.opacity(0.55 * (1 - progress)), lineWidth: 2)
                        .frame(width: 140 + 160 * progress, height: 140 + 160 * progress)
                }
            }
        }
        .accessibilityHidden(true)
    }
}

/// Paprsek radaru, který během hledání obíhá kolem odznaku.
private struct RankedSearchSweep: View {
    var color: Color

    var body: some View {
        TimelineView(.animation) { context in
            let angle = (context.date.timeIntervalSinceReferenceDate / 3).truncatingRemainder(dividingBy: 1) * 360
            ZStack {
                Circle()
                    .stroke(color.opacity(0.08), lineWidth: 1)
                Circle()
                    .fill(AngularGradient(colors: [color.opacity(0), color.opacity(0), color.opacity(0.22)],
                                          center: .center, startAngle: .degrees(0), endAngle: .degrees(360)))
                    .rotationEffect(.degrees(angle))
                    .mask(RadialGradient(colors: [.clear, .black, .black.opacity(0.2)], center: .center, startRadius: 40, endRadius: 150))
            }
            .frame(width: 300, height: 300)
        }
        .accessibilityHidden(true)
    }
}

/// Kroužek kolem soupeře, na jehož potvrzení se čeká.
private struct RankedWaitingPulse: View {
    var color: Color
    var size: CGFloat

    var body: some View {
        TimelineView(.animation) { context in
            let progress = CGFloat((context.date.timeIntervalSinceReferenceDate / 1.6).truncatingRemainder(dividingBy: 1))
            let diameter: CGFloat = size + 34 * progress
            Circle()
                .stroke(color.opacity(Double(0.6 * (1 - progress))), lineWidth: 3)
                .frame(width: diameter, height: diameter)
        }
        .accessibilityHidden(true)
    }
}

/// Hmatová odezva hledání: nalezení a začátek zápasu, propadlý zápas a tikání odpočtu.
private struct RankedSearchFeedback: ViewModifier {
    var success: Bool
    var failure: Bool
    var phase: Int
    var tick: Int

    func body(content: Content) -> some View {
        content
            .sensoryFeedback(.success, trigger: phase) { _, _ in success }
            .sensoryFeedback(.error, trigger: phase) { _, _ in failure }
            .sensoryFeedback(.impact(weight: .heavy), trigger: tick) { _, now in now > 0 }
    }
}

/// Pozadí karty souboje: dvě poloviny v barvách lig, mezi nimi šikmý řez.
private struct RankedVersusBackdrop: View {
    var left: RankedLeagueStyle
    var right: RankedLeagueStyle
    var leftReady = false
    var rightReady = false
    /// Spodní pruh se stavem potvrzení, každá polovina končí na šikmém řezu.
    var stripHeight: CGFloat = 0

    var body: some View {
        ZStack {
            Color(white: 0.07)
            RankedSlantHalf(leading: true)
                .fill(LinearGradient(colors: [left.mid.opacity(0.5), left.dark.opacity(0.25), .clear], startPoint: .topLeading, endPoint: .bottomTrailing))
            RankedSlantHalf(leading: false)
                .fill(LinearGradient(colors: [right.mid.opacity(0.5), right.dark.opacity(0.25), .clear], startPoint: .topTrailing, endPoint: .bottomLeading))
            if stripHeight > 0 {
                strip(leading: true, ready: leftReady)
                strip(leading: false, ready: rightReady)
            }
            RankedSlantLine()
                .stroke(LinearGradient(colors: [.white.opacity(0.35), .white.opacity(0.04)], startPoint: .top, endPoint: .bottom), lineWidth: 1.5)
        }
    }
}

/// Levá nebo pravá polovina karty, rozdělená šikmo.
extension RankedVersusBackdrop {
    private func strip(leading: Bool, ready: Bool) -> some View {
        RankedSlantHalf(leading: leading)
            .fill((ready ? Theme.positive : Color.white).opacity(ready ? 0.16 : 0.04))
            .mask(alignment: .bottom) {
                Rectangle().frame(height: stripHeight)
            }
            .animation(.smooth, value: ready)
    }
}

private struct RankedSlantHalf: Shape {
    var leading: Bool
    static let slant: CGFloat = 22

    func path(in rect: CGRect) -> Path {
        let mid = rect.midX
        let s = Self.slant
        var path = Path()
        if leading {
            path.move(to: CGPoint(x: rect.minX, y: rect.minY))
            path.addLine(to: CGPoint(x: mid + s, y: rect.minY))
            path.addLine(to: CGPoint(x: mid - s, y: rect.maxY))
            path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        } else {
            path.move(to: CGPoint(x: mid + s, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
            path.addLine(to: CGPoint(x: mid - s, y: rect.maxY))
        }
        path.closeSubpath()
        return path
    }
}

private struct RankedSlantLine: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX + RankedSlantHalf.slant, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.midX - RankedSlantHalf.slant, y: rect.maxY))
        return path
    }
}
