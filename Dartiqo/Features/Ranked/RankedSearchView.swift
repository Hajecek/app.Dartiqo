import SwiftUI

/// Hledání soupeře v rankedu. Zařadí hráče do fronty, čeká na soupeře,
/// sám se označí jako připravený a hostitel zápas rovnou spustí.
struct RankedSearchView: View {
    @ObservedObject var session: OnlineSession
    var standing: RankedStanding
    /// Zápas běží nebo se čeká příliš dlouho: pokračuje se do místnosti.
    var onFound: (String) -> Void
    var onCancel: () -> Void

    @ObservedObject private var account = DartiqoAccount.shared
    @State private var phase: Phase = .queueing
    @State private var started = Date()
    /// Čas se po nalezení soupeře zastaví.
    @State private var foundAt: Date?
    @State private var notice: String?
    @State private var cancelling = false

    private enum Phase: Equatable {
        case queueing
        case searching
        case found
    }

    private var opponent: OnlinePlayer? {
        session.match?.players.first { !$0.you }
    }

    var body: some View {
        VStack(spacing: 0) {
            Text(headline)
                .font(.system(size: 26, weight: .heavy).width(.expanded))
                .kerning(-0.4)
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
                .contentTransition(.opacity)
                .padding(.top, 24)
            Spacer(minLength: 8)
            radar
            Spacer(minLength: 8)
            status
            Spacer(minLength: 20)
            pointsCard
                .padding(.bottom, 16)
            cancelButton
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black.ignoresSafeArea())
        .navigationBarBackButtonHidden()
        .toolbar(.hidden, for: .navigationBar)
        .task { await run() }
        .sensoryFeedback(.success, trigger: phase) { _, now in now == .found }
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
        withAnimation(.smooth) { phase = .searching }

        var pairedAt: Date?
        while !Task.isCancelled, !cancelling {
            guard let match = session.match, match.id == id else { return }
            if match.isLive {
                try? await Task.sleep(for: .milliseconds(pairedAt == nil ? 0 : 900))
                if !Task.isCancelled, !cancelling { onFound(id) }
                return
            }
            if !match.isOpen {
                notice = "Lobby vypršelo. Zkus hledat znovu."
                return
            }
            if match.players.count == 2 {
                if pairedAt == nil {
                    pairedAt = .now
                    foundAt = .now
                    withAnimation(.smooth) { phase = .found }
                }
                if match.you?.ready != true {
                    await session.setReady(true)
                } else if match.isHost, match.players.allSatisfy(\.ready) {
                    await session.start()
                }
                if session.match?.isLive == true { continue }
                // Soupeř se nepřipravil: dál se pokračuje v lobby, kde je vidět proč.
                if let pairedAt, Date.now.timeIntervalSince(pairedAt) > 20 {
                    onFound(id)
                    return
                }
            } else if pairedAt != nil {
                // Soupeř odešel dřív, než zápas začal.
                pairedAt = nil
                foundAt = nil
                withAnimation(.smooth) { phase = .searching }
            }
            try? await Task.sleep(for: .seconds(pairedAt == nil ? 2 : 1))
            await session.pull(id)
        }
    }

    private func cancel() {
        guard !cancelling else { return }
        cancelling = true
        Task {
            if session.match != nil, session.match?.isLive != true {
                _ = await session.abandon()
            }
            onCancel()
        }
    }

    // MARK: Části

    private var radar: some View {
        ZStack {
            if phase != .found, notice == nil {
                RankedSearchPulse(color: standing.league.style.light)
            }
            HStack(spacing: phase == .found ? 18 : 0) {
                RankedBadge(league: standing.league, division: standing.division, size: phase == .found ? 92 : 132)
                if phase == .found, let opponent {
                    Text("VS")
                        .font(.system(size: 22, weight: .black).width(.expanded))
                        .foregroundStyle(.white.opacity(0.6))
                        .transition(.scale.combined(with: .opacity))
                    RankedBadge(league: RankedLeague(tier: opponent.tier ?? 0), size: 92)
                        .transition(.move(edge: .trailing).combined(with: .opacity))
                }
            }
        }
        .frame(height: 250)
        .frame(maxWidth: .infinity)
        .animation(.spring(duration: 0.5, bounce: 0.25), value: phase)
    }

    /// Pod odznakem velký čas hledání, po nalezení soupeř.
    private var status: some View {
        VStack(spacing: 8) {
            if let notice {
                Text(notice)
                    .font(.system(size: 15))
                    .foregroundStyle(.red.opacity(0.9))
                    .multilineTextAlignment(.center)
            } else if phase == .found, let opponent {
                Text(opponent.name)
                    .font(.system(size: 24, weight: .heavy).width(.expanded))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text("\(RankedLeague(tier: opponent.tier ?? 0).name) · zápas se spouští…")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.55))
                Text("Nalezen za \(elapsed(at: foundAt ?? .now))")
                    .font(.system(size: 14))
                    .monospacedDigit()
                    .foregroundStyle(.white.opacity(0.4))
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
        .animation(.smooth, value: phase)
    }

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
        if notice != nil { return "Hledání se nepovedlo" }
        switch phase {
        case .queueing: return "Řadím tě do fronty…"
        case .searching: return "Hledám soupeře…"
        case .found: return "Soupeř nalezen"
        }
    }

    private var cancelButton: some View {
        Button(action: cancel) {
            Text(notice == nil ? "Zrušit hledání" : "Zpět")
                .font(.system(size: 17, weight: .bold))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 56)
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .glassEffect(.regular.interactive(), in: Capsule())
        .disabled(cancelling || phase == .found)
        .opacity(phase == .found ? 0.4 : 1)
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
