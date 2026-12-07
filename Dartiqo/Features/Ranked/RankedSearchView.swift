import SwiftUI

/// Hledání soupeře v rankedu. Zařadí hráče do fronty a čeká na soupeře.
/// Nalezený zápas hráč potvrdí, po potvrzení obou hostitel zápas spustí
/// a krátký odpočet hráče přesune do hry.
struct RankedSearchView: View {
    @ObservedObject var session: OnlineSession
    var standing: RankedStanding
    /// Zápas běží nebo soupeř dlouho nepotvrzuje: pokračuje se do místnosti.
    var onFound: (String) -> Void
    var onCancel: () -> Void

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
    @State private var countdown = 3
    @State private var notice: String?
    @State private var cancelling = false

    /// Na potvrzení zápasu je patnáct sekund.
    private static let acceptWindow: TimeInterval = 15

    private enum Phase: Equatable {
        case queueing
        case searching
        /// Soupeř je tu, čeká se na potvrzení.
        case found
        /// Hráč potvrdil, čeká se na soupeře.
        case accepted
        /// Zápas běží, odpočet do hry.
        case starting
    }

    private var opponent: OnlinePlayer? {
        session.match?.players.first { !$0.you }
    }

    private var paired: Bool {
        phase == .found || phase == .accepted || phase == .starting
    }

    var body: some View {
        VStack(spacing: 0) {
            Text(headline)
                .font(.system(size: 26, weight: .heavy).width(.expanded))
                .kerning(-0.4)
                .foregroundStyle(phase == .found ? Theme.brand : .white)
                .multilineTextAlignment(.center)
                .contentTransition(.opacity)
                .padding(.top, 24)
                .animation(.smooth, value: phase)
            Spacer(minLength: 8)
            if paired, let opponent, notice == nil {
                matchCard(opponent)
                    .transition(.scale(scale: 0.92).combined(with: .opacity))
                Spacer(minLength: 8)
                pairedStatus
            } else {
                radar
                Spacer(minLength: 8)
                status
            }
            Spacer(minLength: 20)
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
        .background(Color.black.ignoresSafeArea())
        .background {
            if paired {
                RadialGradient(colors: [Theme.brand.opacity(0.16), .clear], center: .top, startRadius: 10, endRadius: 420)
                    .ignoresSafeArea()
                    .transition(.opacity)
            }
        }
        .animation(.spring(duration: 0.5, bounce: 0.2), value: phase)
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { screenWidth = $0 }
        .navigationBarBackButtonHidden()
        .toolbar(.hidden, for: .navigationBar)
        .toolbar { actions }
        // Během odpočtu se už nic nevolí, lišta zmizí.
        .toolbar(phase == .starting ? .hidden : .visible, for: .bottomBar)
        .task { await run() }
        .sensoryFeedback(.success, trigger: phase) { _, now in now == .found }
        .sensoryFeedback(.impact(weight: .heavy), trigger: countdown) { _, _ in phase == .starting }
    }

    // MARK: Průběh

    private func run() async {
        guard let api = account.api else {
            notice = "Přihlas se k účtu Dartiqo."
            return
        }
        started = .now
        let id: String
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
                await kickoff()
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
                    // Soupeř nepotvrdil: dál se čeká v lobby, kde je vidět proč.
                    if Date.now.timeIntervalSince(acceptedAt) > 25 {
                        onFound(id)
                        return
                    }
                } else if Date.now > acceptBy {
                    await decline(reason: "Zápas jsi nepotvrdil včas.")
                    return
                }
            } else if paired {
                // Soupeř odešel dřív, než zápas začal. Hledá se dál.
                foundAt = nil
                acceptedAt = nil
                phase = .searching
            }
            try? await Task.sleep(for: .milliseconds(paired ? 700 : 2000))
            await session.pull(id)
        }
    }

    /// Odpočet před vstupem do hry.
    private func kickoff() async {
        phase = .starting
        for value in stride(from: 3, through: 1, by: -1) {
            withAnimation(.spring(duration: 0.35, bounce: 0.4)) { countdown = value }
            try? await Task.sleep(for: .milliseconds(800))
        }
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
                RankedSearchPulse(color: standing.league.style.light)
            }
            RankedBadge(league: standing.league, division: standing.division, size: 132)
        }
        .frame(height: 250)
        .frame(maxWidth: .infinity)
    }

    /// Pod odznakem velký čas hledání.
    private var status: some View {
        VStack(spacing: 8) {
            if let notice {
                Text(notice)
                    .font(.system(size: 15))
                    .foregroundStyle(.red.opacity(0.9))
                    .multilineTextAlignment(.center)
            } else {
                Text("ČAS HLEDÁNÍ")
                    .font(.system(size: 13, weight: .semibold))
                    .kerning(1.2)
                    .foregroundStyle(.white.opacity(0.45))
                TimelineView(.periodic(from: started, by: 1)) { context in
                    Text(elapsed(at: context.date))
                        .font(.system(size: 64, weight: .black).width(.expanded))
                        .monospacedDigit()
                        .foregroundStyle(.white)
                        .contentTransition(.numericText(countsDown: false))
                        .animation(.smooth, value: elapsed(at: context.date))
                }
                Text("501 · double out · na 3 vítězné legy")
                    .font(.system(size: 14))
                    .foregroundStyle(.white.opacity(0.4))
            }
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: Nalezený soupeř

    /// Oba hráči proti sobě: fotka s odznakem, jméno, liga s úrovní, body a jestli už zápas potvrdili.
    private func matchCard(_ opponent: OnlinePlayer) -> some View {
        let me = session.match?.you
        let opponentLeague = RankedLeague(tier: opponent.tier ?? 0)
        return HStack(alignment: .top, spacing: 0) {
            playerColumn(
                name: me?.name ?? "Ty",
                photo: store.profile?.photoJPEG ?? me.flatMap { session.photo($0.photo) },
                league: standing.league,
                division: standing.division,
                points: standing.points,
                ready: me?.ready == true || phase == .starting,
                you: true
            )
            Text("VS")
                .font(.system(size: 22, weight: .black).width(.expanded))
                .foregroundStyle(.white.opacity(0.3))
                .frame(width: 44)
                .padding(.top, 46)
            playerColumn(
                name: opponent.name,
                photo: session.photo(opponent.photo),
                league: opponentLeague,
                division: opponent.division,
                points: opponent.rankedPoints,
                ready: opponent.ready || phase == .starting,
                you: false
            )
        }
        .padding(.vertical, 24)
        .padding(.horizontal, 8)
        .modifier(LobbyPanel(highlight: true))
    }

    private func playerColumn(
        name: String,
        photo: Data?,
        league: RankedLeague,
        division: Int?,
        points: Int?,
        ready: Bool,
        you: Bool
    ) -> some View {
        let title = RankedRank.title(league, division)
        return VStack(spacing: 12) {
            Avatar(name: name, size: 96, photo: photo)
                .padding(4)
                .overlay(Circle().strokeBorder(league.style.gradient, lineWidth: 3))
                .overlay(alignment: .bottom) {
                    RankedBadge(league: league, division: division, size: 36)
                        .offset(y: 22)
                }
                .padding(.bottom, 18)
            VStack(spacing: 4) {
                Text(you ? "Ty" : name)
                    .font(.system(size: 18, weight: .heavy))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text(title)
                    .font(.system(size: 14, weight: .bold).width(.expanded))
                    .foregroundStyle(league.style.gradient)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                if let points {
                    HStack(alignment: .firstTextBaseline, spacing: 3) {
                        Text("\(points)")
                            .font(.system(size: 22, weight: .black).width(.expanded))
                            .monospacedDigit()
                            .foregroundStyle(.white)
                        Text(league.isTop ? "b." : "/ 100 b.")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.45))
                    }
                    RankedPointsBar(league: league, points: points, promoteAt: league.isTop ? nil : 100, height: 5)
                        .frame(width: 96)
                }
            }
            Label(ready ? "Potvrzeno" : "Čeká", systemImage: ready ? "checkmark.circle.fill" : "clock")
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(ready ? Theme.positive : .white.opacity(0.4))
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background((ready ? Theme.positive : Color.white).opacity(ready ? 0.14 : 0.06), in: Capsule())
                .contentTransition(.symbolEffect(.replace))
                .animation(.smooth, value: ready)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(you ? "Ty" : name), \(title)\(points.map { ", \($0) bodů" } ?? "")")
        .accessibilityValue(ready ? "Potvrzeno" : "Čeká na potvrzení")
    }

    /// Pod kartou: čas na potvrzení, čekání na soupeře, nebo odpočet do hry.
    @ViewBuilder
    private var pairedStatus: some View {
        switch phase {
        case .starting:
            VStack(spacing: 4) {
                Text("\(countdown)")
                    .font(.system(size: 96, weight: .black).width(.expanded))
                    .monospacedDigit()
                    .foregroundStyle(Theme.brand)
                    .contentTransition(.numericText(countsDown: true))
                    .id(countdown)
                    .transition(.scale(scale: 1.6).combined(with: .opacity))
                Text("Hra začíná, připrav šipky")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.55))
            }
            .frame(maxWidth: .infinity)
        case .accepted:
            VStack(spacing: 10) {
                ProgressView()
                    .tint(.white)
                Text("Potvrdil jsi zápas. Čeká se, až ho potvrdí i soupeř.")
                    .font(.system(size: 15))
                    .foregroundStyle(.white.opacity(0.55))
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
        default:
            TimelineView(.periodic(from: .now, by: 0.25)) { context in
                let left = max(0, acceptBy.timeIntervalSince(context.date))
                VStack(spacing: 10) {
                    ZStack {
                        Circle()
                            .stroke(Color.white.opacity(0.1), lineWidth: 5)
                        Circle()
                            .trim(from: 0, to: left / Self.acceptWindow)
                            .stroke(Theme.brand, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                            .animation(.linear(duration: 0.25), value: left)
                        Text("\(Int(left.rounded(.up)))")
                            .font(.system(size: 24, weight: .black).width(.expanded))
                            .monospacedDigit()
                            .foregroundStyle(.white)
                    }
                    .frame(width: 64, height: 64)
                    Text("Potvrď zápas · nalezen za \(elapsed(at: foundAt ?? .now))")
                        .font(.system(size: 14))
                        .monospacedDigit()
                        .foregroundStyle(.white.opacity(0.5))
                }
            }
            .frame(maxWidth: .infinity)
        }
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
        case .accepted: return "Čekám na soupeře…"
        case .starting: return "Zápas začíná"
        }
    }

    /// Šířka, kterou lišta dole nabízí. Sama položky neroztáhne.
    private var barWidth: CGFloat { max(200, min(screenWidth, 760) - 72) }

    /// Volby drží spodní lišta: potvrzení s červeným odmítnutím, jinak zrušení hledání.
    @ToolbarContentBuilder
    private var actions: some ToolbarContent {
        if phase == .found {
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
        } else if phase != .starting {
            ToolbarItem(placement: .bottomBar) {
                Button(role: phase == .accepted ? .destructive : nil, action: cancel) {
                    Text(cancelTitle)
                        .font(.headline)
                        .foregroundStyle(phase == .accepted ? .red : .white)
                        .lineLimit(1)
                        .frame(width: barWidth)
                }
                .disabled(cancelling)
            }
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
