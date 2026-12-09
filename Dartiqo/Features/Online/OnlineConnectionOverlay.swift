import SwiftUI

/// Výpadek spojení v živém online zápase. Hráč bez internetu vidí odpočet do konce zápasu,
/// jeho soupeř vidí, jak dlouho ještě čeká. Po návratu spojení obrazovka zmizí a hraje se dál.
struct OnlineConnectionOverlay: View {
    @ObservedObject var session: OnlineSession
    var match: OnlineMatch
    /// Odpočet doběhl a spojení se nevrátilo: zápas skončil, hráč odejde.
    var onGiveUp: () -> Void

    /// Bez odpovědi serveru déle než tohle se ukáže výpadek. Zápas se ptá zhruba každou sekundu.
    private static let silence: TimeInterval = 5

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let phase = phase(at: context.date)
            ZStack {
                if let phase {
                    Color.black.opacity(0.82)
                        .background(.ultraThinMaterial)
                        .ignoresSafeArea()
                        .contentShape(Rectangle())
                        .transition(.opacity)
                    card(phase)
                        .padding(.horizontal, 24)
                        .transition(.scale(scale: 0.94).combined(with: .opacity))
                }
            }
            .animation(.smooth(duration: 0.3), value: phase?.kind)
            .sensoryFeedback(.warning, trigger: phase?.kind) { _, now in now != nil && now != .gone }
        }
    }

    private enum Kind: Equatable { case offline, gone, opponent, closing }

    private struct Phase: Equatable {
        var kind: Kind
        var remaining: Int
    }

    private func phase(at now: Date) -> Phase? {
        let quiet = now.timeIntervalSince(session.lastContact)
        if quiet > Self.silence {
            let left = max(0, Int((Double(match.grace) - quiet).rounded(.up)))
            return Phase(kind: left > 0 ? .offline : .gone, remaining: left)
        }
        if match.disconnectedOpponent != nil, let deadline = session.opponentDeadline {
            let left = max(0, Int(deadline.timeIntervalSince(now).rounded(.up)))
            return Phase(kind: left > 0 ? .opponent : .closing, remaining: left)
        }
        return nil
    }

    private var opponentName: String {
        match.disconnectedOpponent?.name ?? "Soupeř"
    }

    private func card(_ phase: Phase) -> some View {
        VStack(spacing: 22) {
            dial(phase)
            VStack(spacing: 10) {
                Text(eyebrow(phase.kind).uppercased())
                    .font(.system(size: 13, weight: .semibold))
                    .kerning(1.2)
                    .foregroundStyle(phase.kind == .gone ? Color.red : Theme.brand)
                Text(title(phase.kind))
                    .font(.system(size: 30, weight: .black).width(.expanded))
                    .kerning(-0.8)
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.6)
                    .accessibilityAddTraits(.isHeader)
                Text(detail(phase))
                    .font(.system(size: 15))
                    .foregroundStyle(.white.opacity(0.6))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if phase.kind == .gone {
                Button(action: onGiveUp) {
                    Text("Zpět")
                        .font(.headline)
                        .foregroundStyle(Color.black)
                        .frame(maxWidth: .infinity, minHeight: 52)
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .glassEffect(.regular.tint(Theme.brand).interactive(), in: Capsule())
            }
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 28)
        .frame(maxWidth: 420)
        .modifier(LobbyPanel(highlight: phase.kind == .offline || phase.kind == .opponent))
        .accessibilityElement(children: .contain)
    }

    /// Kruh s odpočtem. Ubývá spolu s časem na návrat.
    private func dial(_ phase: Phase) -> some View {
        let total = Double(max(1, match.grace))
        let share = Double(phase.remaining) / total
        let tint: Color = phase.kind == .gone ? .red : (phase.remaining <= 20 ? .orange : Theme.brand)
        return ZStack {
            Circle()
                .stroke(Color.white.opacity(0.08), lineWidth: 8)
            Circle()
                .trim(from: 0, to: share)
                .stroke(tint, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.linear(duration: 1), value: phase.remaining)
            VStack(spacing: 4) {
                Image(systemName: symbol(phase.kind))
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(tint)
                    .symbolEffect(.pulse, options: .repeating, isActive: phase.kind == .offline || phase.kind == .opponent)
                if phase.kind == .closing {
                    ProgressView().tint(.white)
                } else {
                    Text(Self.clock(phase.remaining))
                        .font(.system(size: 28, weight: .heavy).monospacedDigit())
                        .foregroundStyle(.white)
                        .contentTransition(.numericText(countsDown: true))
                        .animation(.smooth, value: phase.remaining)
                }
            }
        }
        .frame(width: 132, height: 132)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(phase.kind == .closing ? "Ukončuji zápas" : "Zbývá \(Self.clock(phase.remaining))")
    }

    private func symbol(_ kind: Kind) -> String {
        switch kind {
        case .offline, .gone: "wifi.slash"
        case .opponent, .closing: "person.crop.circle.badge.exclamationmark"
        }
    }

    private func eyebrow(_ kind: Kind) -> String {
        switch kind {
        case .offline: "Spojení přerušeno"
        case .gone: "Spojení se nevrátilo"
        case .opponent, .closing: "Soupeř bez spojení"
        }
    }

    private func title(_ kind: Kind) -> String {
        switch kind {
        case .offline: "Čekám na spojení"
        case .gone: "Zápas skončil"
        case .opponent: "Čekáme na soupeře"
        case .closing: "Soupeř se nevrátil"
        }
    }

    private func detail(_ phase: Phase) -> String {
        let limit = Self.spoken(match.grace)
        switch phase.kind {
        case .offline:
            return "Vypadl internet nebo se přerušilo spojení se serverem. Jakmile se připojíš, dohraješ zápas tam, kde jsi skončil. Když se spojení do \(limit) nevrátí, zápas skončí a počítá se jako prohra."
        case .gone:
            return "Spojení se nevrátilo do \(limit). Zápas skončil a počítá se jako prohra."
        case .opponent:
            return "\(opponentName) ztratil spojení. Když se do konce odpočtu nevrátí, zápas skončí a výhra je tvoje."
        case .closing:
            return "Ukončuji zápas, výhra je tvoje."
        }
    }

    static func clock(_ seconds: Int) -> String {
        String(format: "%d:%02d", seconds / 60, seconds % 60)
    }

    /// „2 minut", „90 sekund" – do vět typu „do … se nevrátí".
    static func spoken(_ seconds: Int) -> String {
        if seconds % 60 == 0 {
            let minutes = seconds / 60
            return minutes == 1 ? "1 minuty" : "\(minutes) minut"
        }
        return "\(seconds) sekund"
    }
}
