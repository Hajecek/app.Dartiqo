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
            screen(phase(at: context.date))
        }
    }

    private func screen(_ phase: Phase?) -> some View {
        let kind = phase?.kind
        return ZStack {
            content(phase)
        }
        .animation(.smooth(duration: 0.35), value: kind)
        .sensoryFeedback(.warning, trigger: kind) { _, now in now == .offline || now == .opponent }
    }

    @ViewBuilder
    private func content(_ phase: Phase?) -> some View {
        if let phase, phase.kind == .gone {
            // Odpočet doběhl bez spojení: rovnou konečná obrazovka prohry.
            OnlineDropResult(session: session, match: match, youDropped: true, closeTitle: "Zpět", onClose: onGiveUp)
                .transition(.opacity)
        } else if let phase {
            waiting(phase)
                .transition(.opacity)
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

    // MARK: Čekání

    private func waiting(_ phase: Phase) -> some View {
        let urgent = phase.remaining <= 20 && phase.kind != .closing
        let tint: Color = urgent ? .orange : Theme.brand
        let opponent = match.players.first { !$0.you }
        return ZStack {
            Color.black.ignoresSafeArea()
            RadialGradient(colors: [tint.opacity(0.15), .clear], center: .init(x: 0.5, y: 0.22), startRadius: 8, endRadius: 380)
                .ignoresSafeArea()
                .animation(.smooth(duration: 0.6), value: urgent)
            VStack(spacing: 0) {
                Spacer(minLength: 24)
                ConnectionBridge(
                    you: OnlineDropResult.node(for: match.you, session: session),
                    opponent: OnlineDropResult.node(for: opponent, session: session),
                    cut: phase.kind == .offline ? .you : .opponent,
                    tint: tint,
                    animated: true
                )
                .padding(.horizontal, 28)

                countdown(phase, tint: tint)
                    .padding(.top, 36)

                Text(title(phase.kind))
                    .font(.system(size: 30, weight: .black).width(.expanded))
                    .kerning(-0.8)
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.6)
                    .accessibilityAddTraits(.isHeader)
                    .padding(.top, 28)
                Text(detail(phase.kind))
                    .font(.system(size: 16))
                    .foregroundStyle(.white.opacity(0.6))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 10)
                    .padding(.horizontal, 28)

                OnlineDropScore(match: match, caption: "Zápas je uložený, nic se neztratí")
                    .padding(.horizontal, 20)
                    .padding(.top, 28)

                Spacer(minLength: 24)

                Label(footnote(phase.kind), systemImage: phase.kind == .offline ? "clock.badge.exclamationmark" : "trophy")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(.white.opacity(0.5))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 28)
                    .padding(.bottom, 20)
            }
            .frame(maxWidth: 520)
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .contain)
    }

    /// Velký odpočet s tenkou ubývající lištou. Kolem konce zčervená do oranžova.
    private func countdown(_ phase: Phase, tint: Color) -> some View {
        let share = Double(phase.remaining) / Double(max(1, match.grace))
        return VStack(spacing: 14) {
            if phase.kind == .closing {
                ProgressView()
                    .controlSize(.large)
                    .tint(.white)
                    .frame(height: 84)
            } else {
                Text(Self.clock(phase.remaining))
                    .font(.system(size: 84, weight: .heavy).width(.expanded).monospacedDigit())
                    .kerning(-3)
                    .foregroundStyle(.white)
                    .contentTransition(.numericText(countsDown: true))
                    .animation(.smooth, value: phase.remaining)
                    .frame(height: 84)
            }
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.08))
                    Capsule()
                        .fill(tint)
                        .frame(width: proxy.size.width * share)
                        .animation(.linear(duration: 1), value: phase.remaining)
                }
            }
            .frame(width: 220, height: 6)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(phase.kind == .closing ? "Ukončuji zápas" : "Zbývá \(Self.clock(phase.remaining))")
    }

    private func title(_ kind: Kind) -> String {
        switch kind {
        case .offline, .gone: "Čekám na spojení"
        case .opponent: "Soupeř je offline"
        case .closing: "Soupeř se nevrátil"
        }
    }

    private var opponentName: String {
        match.disconnectedOpponent?.name ?? match.players.first { !$0.you }?.name ?? "Soupeř"
    }

    private func detail(_ kind: Kind) -> String {
        switch kind {
        case .offline, .gone:
            "Vypadl internet nebo spojení se serverem. Jakmile se připojíš, pokračuješ tam, kde jsi skončil."
        case .opponent:
            "\(opponentName) ztratil spojení. Zápas na něj počká."
        case .closing:
            "Ukončuji zápas, výhra je tvoje."
        }
    }

    private func footnote(_ kind: Kind) -> String {
        let limit = Self.spoken(match.grace)
        switch kind {
        case .offline, .gone: return "Když se do \(limit) nepřipojíš, zápas skončí jako prohra."
        case .opponent, .closing: return "Když se do konce odpočtu nevrátí, vyhráváš."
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

// MARK: Konečná obrazovka

/// Konec zápasu kvůli výpadku spojení: výhra pro toho, kdo zůstal, prohra pro toho, kdo vypadl.
struct OnlineDropResult: View {
    @ObservedObject var session: OnlineSession
    var match: OnlineMatch
    var youDropped: Bool
    var closeTitle = "Zpět do lobby"
    var onClose: () -> Void

    @State private var appeared = false

    private static let loss = Color(red: 1, green: 0.3, blue: 0.27)

    private var tint: Color { youDropped ? Self.loss : Theme.positive }
    private var opponent: OnlinePlayer? { match.players.first { !$0.you } }
    private var limit: String { OnlineConnectionOverlay.spoken(match.grace) }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            RadialGradient(colors: [tint.opacity(0.26), .clear], center: .init(x: 0.5, y: 0.2), startRadius: 8, endRadius: 420)
                .ignoresSafeArea()
            VStack(spacing: 0) {
                ScrollView {
                    VStack(spacing: 0) {
                        ConnectionBridge(
                            you: Self.node(for: match.you, session: session),
                            opponent: Self.node(for: opponent, session: session),
                            cut: youDropped ? .you : .opponent,
                            // Při prohře je soupeř v pořádku: jeho strana zůstane neutrální, ne červená.
                            tint: youDropped ? Color.white.opacity(0.75) : tint,
                            animated: false
                        )
                        .padding(.horizontal, 28)
                        .padding(.top, 36)

                        Text(youDropped ? "Prohra" : "Výhra")
                            .font(.system(size: 64, weight: .black).width(.expanded))
                            .kerning(-2.4)
                            .foregroundStyle(.white)
                            .shadow(color: tint.opacity(0.55), radius: 24)
                            .scaleEffect(appeared ? 1 : 0.85)
                            .opacity(appeared ? 1 : 0)
                            .accessibilityAddTraits(.isHeader)
                            .padding(.top, 30)
                        Text(verdict)
                            .font(.system(size: 16))
                            .foregroundStyle(.white.opacity(0.6))
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.horizontal, 28)
                            .padding(.top, 8)

                        OnlineDropScore(match: match, caption: "Stav ve chvíli výpadku")
                            .padding(.horizontal, 20)
                            .padding(.top, 28)

                        if let change = match.leagueChange {
                            league(change)
                                .padding(.horizontal, 20)
                                .padding(.top, 12)
                        }

                        if youDropped {
                            Label("Příště nech aplikaci otevřenou. Když se připojíš do \(limit), hraješ dál od stejného místa.", systemImage: "wifi.exclamationmark")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundStyle(.white.opacity(0.55))
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(16)
                                .background(Color.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                                .padding(.horizontal, 20)
                                .padding(.top, 12)
                        }
                    }
                    .frame(maxWidth: 520)
                    .frame(maxWidth: .infinity)
                }
                .scrollBounceBehavior(.basedOnSize)

                Button(action: onClose) {
                    Text(closeTitle)
                        .font(.system(size: 18, weight: .bold).width(.expanded))
                        .foregroundStyle(.black)
                        .frame(maxWidth: .infinity)
                        .frame(height: 58)
                        .background(youDropped ? Color.white : Theme.brand, in: Capsule())
                }
                .buttonStyle(OnlinePressScale())
                .frame(maxWidth: 520)
                .padding(.horizontal, 20)
                .padding(.bottom, 12)
            }
        }
        .preferredColorScheme(.dark)
        .sensoryFeedback(youDropped ? .error : .success, trigger: appeared) { _, now in now }
        .onAppear {
            withAnimation(.spring(duration: 0.6, bounce: 0.3).delay(0.1)) { appeared = true }
        }
    }

    private var verdict: String {
        if youDropped {
            return "Spojení se nevrátilo do \(limit), zápas proto skončil."
        }
        return "\(opponent?.name ?? "Soupeř") ztratil spojení a do \(limit) se nevrátil."
    }

    /// Ranked: body, které zápas přinesl nebo vzal.
    private func league(_ change: RankedChange) -> some View {
        HStack(spacing: 14) {
            RankedBadge(league: change.after, division: change.divisionAfter, size: 40)
                .frame(width: 52, height: 52)
            Text(change.afterTitle)
                .font(.system(size: 18, weight: .heavy).width(.expanded))
                .foregroundStyle(change.after.style.gradient)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Spacer(minLength: 8)
            Text(change.delta > 0 ? "+\(change.delta)" : change.delta == 0 ? "±0" : "\(change.delta)")
                .font(.system(size: 20, weight: .heavy).width(.expanded))
                .monospacedDigit()
                .foregroundStyle(change.delta > 0 ? Theme.positive : change.delta < 0 ? Self.loss : .white.opacity(0.45))
        }
        .padding(16)
        .modifier(LobbyPanel())
        .accessibilityElement(children: .combine)
    }

    static func node(for player: OnlinePlayer?, session: OnlineSession) -> ConnectionBridge.Node {
        ConnectionBridge.Node(
            name: player.map { $0.you ? "Ty" : firstName($0.name) } ?? "Soupeř",
            fullName: player?.name ?? "Soupeř",
            photo: session.photo(player?.photo),
            you: player?.you ?? false
        )
    }

    private static func firstName(_ name: String) -> String {
        String(name.split(separator: " ").first ?? Substring(name))
    }
}

// MARK: Části

/// Stav zápasu: oba hráči vedle sebe, zbývající body (X01) a legy uprostřed.
struct OnlineDropScore: View {
    var match: OnlineMatch
    var caption: String

    var body: some View {
        let you = match.you
        let opponent = match.players.first { !$0.you }
        let x01 = match.playRules.gameMode == .x01
        VStack(spacing: 14) {
            Text(caption)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(.white.opacity(0.4))
                .frame(maxWidth: .infinity, alignment: .leading)
            HStack(alignment: .center, spacing: 8) {
                side(you, alignment: .leading, x01: x01)
                VStack(spacing: 2) {
                    Text("\(you?.legs ?? 0) : \(opponent?.legs ?? 0)")
                        .font(.system(size: 22, weight: .heavy).width(.expanded).monospacedDigit())
                        .foregroundStyle(.white)
                    Text(match.rules.playsSets ? "legy v setu" : "legy")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.white.opacity(0.4))
                }
                .fixedSize()
                side(opponent, alignment: .trailing, x01: x01)
            }
        }
        .padding(18)
        .modifier(LobbyPanel())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibility(you: you, opponent: opponent, x01: x01))
    }

    private func side(_ player: OnlinePlayer?, alignment: HorizontalAlignment, x01: Bool) -> some View {
        VStack(alignment: alignment, spacing: 2) {
            if x01 {
                Text("\(player?.remaining ?? match.rules.startingScore)")
                    .font(.system(size: 34, weight: .black).width(.expanded).monospacedDigit())
                    .kerning(-1)
                    .foregroundStyle(.white)
            }
            Text(player?.name ?? "Soupeř")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(.white.opacity(0.6))
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: alignment == .leading ? .leading : .trailing)
    }

    private func accessibility(you: OnlinePlayer?, opponent: OnlinePlayer?, x01: Bool) -> String {
        var text = "\(caption). Legy \(you?.legs ?? 0) : \(opponent?.legs ?? 0)."
        if x01 {
            text += " Tobě zbývá \(you?.remaining ?? 0), soupeři \(opponent?.remaining ?? 0)."
        }
        return text
    }
}

/// Dva hráči spojení tečkovanou linkou. Na straně, kde spojení vypadlo, je linka přerušená
/// a hráč zešedne. Při čekání běží po živé části signál k místu přerušení.
struct ConnectionBridge: View {
    struct Node {
        var name: String
        var fullName: String
        var photo: Data?
        var you: Bool
    }

    enum Cut { case you, opponent }

    var you: Node
    var opponent: Node
    var cut: Cut
    var tint: Color
    var animated: Bool

    @EnvironmentObject private var store: AppStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            avatar(you, dropped: cut == .you)
            TimelineView(.animation(paused: !animated || reduceMotion)) { context in
                Canvas { canvas, size in
                    draw(in: &canvas, size: size, time: context.date.timeIntervalSinceReferenceDate)
                }
            }
            .frame(height: 72)
            .accessibilityHidden(true)
            avatar(opponent, dropped: cut == .opponent)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(cut == .you ? "Tvoje spojení je přerušené" : "\(opponent.fullName) ztratil spojení")
    }

    private func avatar(_ node: Node, dropped: Bool) -> some View {
        let photo = node.you ? (store.profile?.photoJPEG ?? node.photo) : node.photo
        return VStack(spacing: 8) {
            Avatar(name: node.fullName, size: 72, photo: photo)
                .saturation(dropped ? 0 : 1)
                .opacity(dropped ? 0.45 : 1)
                .overlay {
                    Circle().strokeBorder(dropped ? Color.white.opacity(0.15) : tint, lineWidth: 2.5)
                }
                .overlay(alignment: .bottomTrailing) {
                    if dropped {
                        Image(systemName: "wifi.slash")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 26, height: 26)
                            .background(Color(white: 0.2), in: Circle())
                            .overlay(Circle().strokeBorder(Color.black, lineWidth: 2))
                            .offset(x: 2, y: 2)
                    }
                }
            Text(node.name)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(.white.opacity(dropped ? 0.4 : 0.8))
                .lineLimit(1)
                .frame(maxWidth: 88)
        }
    }

    /// Tečky mezi fotkami. Přerušení je u hráče, kterému spojení vypadlo.
    private func draw(in canvas: inout GraphicsContext, size: CGSize, time: TimeInterval) {
        let mid = 36.0
        let spacing = 11.0
        let count = max(2, Int(size.width / spacing))
        let step = size.width / Double(count)
        let breakX = cut == .you ? size.width * 0.28 : size.width * 0.72
        let gap = 16.0
        // Signál běží od živého hráče k přerušení a znovu.
        let live: ClosedRange<Double> = cut == .you ? (breakX + gap)...size.width : 0...(breakX - gap)
        let travel = (time * 0.9).truncatingRemainder(dividingBy: 1)
        let pulse = cut == .you
            ? live.upperBound - (live.upperBound - live.lowerBound) * travel
            : live.lowerBound + (live.upperBound - live.lowerBound) * travel
        for index in 0...count {
            let x = Double(index) * step
            if abs(x - breakX) < gap { continue }
            let alive = live.contains(x)
            var alpha = alive ? 0.35 : 0.12
            var radius = 2.0
            if alive && animated && !reduceMotion {
                let glow = exp(-pow((x - pulse) / 16, 2))
                alpha += 0.65 * glow
                radius += 1.2 * glow
            }
            let rect = CGRect(x: x - radius, y: mid - radius, width: radius * 2, height: radius * 2)
            canvas.fill(Path(ellipseIn: rect), with: .color(alive ? tint.opacity(alpha) : Color.white.opacity(alpha)))
        }
        let mark = canvas.resolve(
            Text(Image(systemName: "xmark"))
                .font(.system(size: 13, weight: .heavy))
                .foregroundStyle(Color.white.opacity(0.55))
        )
        canvas.draw(mark, at: CGPoint(x: breakX, y: mid))
    }
}
