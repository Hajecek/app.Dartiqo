import SwiftUI

/// Výsledek ranked zápasu: body naskočí do lišty a při postupu nebo sestupu se odznak vymění.
struct RankedResultView: View {
    var change: RankedChange
    var onClose: () -> Void

    @State private var shownPoints: Int
    @State private var shownLeague: RankedLeague
    @State private var deltaVisible = false
    @State private var swapped = false
    @State private var flash = false
    @State private var burst = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(change: RankedChange, onClose: @escaping () -> Void) {
        self.change = change
        self.onClose = onClose
        _shownPoints = State(initialValue: change.pointsBefore)
        _shownLeague = State(initialValue: change.before)
    }

    private var promoteAt: Int? { shownLeague.isTop ? nil : 100 }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            backdrop
            VStack(spacing: 22) {
                Spacer(minLength: 20)
                Text(eyebrow)
                    .font(.system(size: 13, weight: .semibold))
                    .kerning(1.4)
                    .foregroundStyle(change.won ? Theme.brand : .white.opacity(0.5))
                ZStack {
                    if burst { RankedBurst(league: shownLeague) }
                    RankedBadge(league: shownLeague, size: 170)
                        .id(shownLeague)
                        .transition(.asymmetric(
                            insertion: .scale(scale: 0.2).combined(with: .opacity),
                            removal: .scale(scale: 1.6).combined(with: .opacity)
                        ))
                }
                .frame(height: 250)
                VStack(spacing: 6) {
                    Text(headline)
                        .font(.system(size: 36, weight: .black).width(.expanded))
                        .kerning(-1)
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.white)
                        .contentTransition(.opacity)
                    Text(detail)
                        .font(.system(size: 15))
                        .foregroundStyle(.white.opacity(0.55))
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.horizontal, 24)
                pointsCard
                    .padding(.horizontal, 20)
                Spacer(minLength: 20)
                Button(action: onClose) {
                    Text("Pokračovat")
                        .font(.system(size: 18, weight: .bold).width(.expanded))
                        .foregroundStyle(.black)
                        .frame(maxWidth: .infinity)
                        .frame(height: 58)
                        .background(Theme.brand, in: Capsule())
                }
                .buttonStyle(OnlinePressScale())
                .padding(.horizontal, 20)
                .padding(.bottom, 12)
            }
            .frame(maxWidth: 520)
            Color.white
                .opacity(flash ? 0.7 : 0)
                .ignoresSafeArea()
                .allowsHitTesting(false)
        }
        .preferredColorScheme(.dark)
        .sensoryFeedback(change.event == .relegated ? .warning : .success, trigger: swapped)
        .task { await play() }
    }

    private var backdrop: some View {
        RadialGradient(
            colors: [shownLeague.style.glow.opacity(0.35), .clear],
            center: .init(x: 0.5, y: 0.3),
            startRadius: 10,
            endRadius: 420
        )
        .ignoresSafeArea()
        .animation(.easeInOut(duration: 0.8), value: shownLeague)
    }

    private var eyebrow: String {
        change.won ? "VÝHRA V RANKEDU" : "PROHRA V RANKEDU"
    }

    private var headline: String {
        guard swapped else { return shownLeague.name }
        switch change.event {
        case .promoted: return "Postup do ligy \(change.after.name)"
        case .relegated: return "Sestup do ligy \(change.after.name)"
        case .shielded: return "Ochrana tě podržela"
        case nil: return change.after.name
        }
    }

    private var detail: String {
        switch change.event {
        case .promoted: return "Máš ochranu: další tři zápasy nemůžeš sestoupit."
        case .relegated: return "Začínáš na \(change.pointsAfter) bodech. Pár výher a jsi zpátky."
        case .shielded: return "Body klesly na nulu, ale po postupu ještě nesestupuješ."
        case nil:
            if change.after.isTop { return "Legenda nemá strop. Body rozhodují o pořadí nejlepších." }
            let left = max(0, 100 - change.pointsAfter)
            return change.won ? "Do postupu ti chybí \(left) bodů." : "Do postupu ti chybí \(left) bodů. Příště to vyjde."
        }
    }

    private var pointsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text("\(shownPoints)")
                    .font(.system(size: 34, weight: .black).width(.expanded))
                    .monospacedDigit()
                    .contentTransition(.numericText(value: Double(shownPoints)))
                    .foregroundStyle(.white)
                Text(promoteAt.map { "/ \($0) bodů" } ?? "bodů")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.45))
                Spacer()
                if deltaVisible {
                    Text(change.delta > 0 ? "+\(change.delta)" : "\(change.delta)")
                        .font(.system(size: 22, weight: .heavy).width(.expanded))
                        .monospacedDigit()
                        .foregroundStyle(change.delta >= 0 ? Theme.positive : .red)
                        .transition(.scale.combined(with: .opacity))
                }
            }
            RankedPointsBar(league: shownLeague, points: shownPoints, promoteAt: promoteAt, height: 14)
        }
        .padding(18)
        .modifier(LobbyPanel())
        .accessibilityElement(children: .combine)
    }

    /// Body nejdřív dojedou ke hraně ligy, pak se odznak vymění a lišta pokračuje v nové lize.
    private func play() async {
        let wait: (Double) async -> Void = { seconds in
            try? await Task.sleep(for: .seconds(reduceMotion ? 0.05 : seconds))
        }
        await wait(0.6)
        withAnimation(.spring(duration: 0.4)) { deltaVisible = true }
        await wait(0.3)
        switch change.event {
        case .promoted:
            withAnimation(.easeInOut(duration: 0.9)) { shownPoints = 100 }
            await wait(1.0)
            await swap()
            withAnimation(.easeOut(duration: 0.8)) { shownPoints = change.pointsAfter }
        case .relegated:
            withAnimation(.easeInOut(duration: 0.9)) { shownPoints = 0 }
            await wait(1.0)
            await swap()
            withAnimation(.easeOut(duration: 0.8)) { shownPoints = change.pointsAfter }
        case .shielded, nil:
            withAnimation(.easeInOut(duration: 1.0)) { shownPoints = change.pointsAfter }
            await wait(1.0)
            swapped = true
        }
    }

    private func swap() async {
        if change.event == .promoted && !reduceMotion {
            withAnimation(.easeOut(duration: 0.12)) { flash = true }
            try? await Task.sleep(for: .seconds(0.12))
        }
        withAnimation(.spring(duration: 0.7, bounce: 0.35)) {
            shownLeague = change.after
            swapped = true
            if change.event == .promoted { burst = true }
        }
        withAnimation(.easeIn(duration: 0.5)) { flash = false }
    }
}

/// Výbuch jisker za odznakem při postupu.
private struct RankedBurst: View {
    var league: RankedLeague
    @State private var out = false

    var body: some View {
        let style = league.style
        ZStack {
            ForEach(0..<18, id: \.self) { index in
                let angle = Double(index) / 18 * 2 * .pi
                Image(systemName: index.isMultiple(of: 3) ? "star.fill" : "sparkle")
                    .font(.system(size: index.isMultiple(of: 2) ? 16 : 11, weight: .bold))
                    .foregroundStyle(index.isMultiple(of: 2) ? style.light : style.mid)
                    .offset(x: out ? cos(angle) * 170 : 0, y: out ? sin(angle) * 170 : 0)
                    .opacity(out ? 0 : 1)
                    .scaleEffect(out ? 0.4 : 1.2)
            }
            Circle()
                .stroke(style.light, lineWidth: 3)
                .frame(width: out ? 360 : 40, height: out ? 360 : 40)
                .opacity(out ? 0 : 0.9)
        }
        .allowsHitTesting(false)
        .onAppear {
            withAnimation(.easeOut(duration: 1.2)) { out = true }
        }
    }
}

#Preview("Postup") {
    RankedResultView(
        change: RankedChange(delta: 30, event: .promoted, won: true, tierBefore: 2, pointsBefore: 85, tierAfter: 3, pointsAfter: 15),
        onClose: {}
    )
}
