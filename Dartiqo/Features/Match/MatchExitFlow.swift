import SwiftUI

// Odchod z lokálního zápasu: list „Přerušit zápas?“, uložení a potvrzení na Domů.

/// Co se se zápasem stalo při odchodu. Domovská obrazovka podle toho ukáže banner.
struct MatchExitNotice: Identifiable, Equatable {
    enum Kind: Equatable { case saved, finished, deleted }

    let id = UUID()
    let kind: Kind
    let title: String
    let detail: String?

    /// Rozehranou hru jde z banneru rovnou otevřít.
    var resumable: Bool { kind == .saved }

    init(kind: Kind, title: String, detail: String?) {
        self.kind = kind
        self.title = title
        self.detail = detail
    }

    /// Banner pro uložený zápas: rozehraný ukáže stav, dohraný vítěze a skóre.
    init(saved game: Match) {
        if game.finished {
            self.init(kind: .finished, title: "Zápas uložen", detail: Self.result(of: game))
        } else {
            self.init(kind: .saved, title: "Hra uložena", detail: Self.standing(of: game))
        }
    }

    static let deleted = MatchExitNotice(kind: .deleted, title: "Zápas vymazán", detail: nil)

    private static func result(of game: Match) -> String? {
        guard let winner = game.winner, game.players.indices.contains(winner) else {
            return "Najdeš ho v Moje hry"
        }
        let sets = game.config.setsToWin > 1
        let score: (Int) -> Int = { index in
            guard game.states.indices.contains(index) else { return 0 }
            return sets ? game.states[index].sets : game.states[index].legs
        }
        let others = game.players.indices.filter { $0 != winner }.map(score)
        let name = game.players[winner].name
        guard let best = others.max() else { return "\(name) vyhrál" }
        return "\(name) vyhrál \(score(winner)) : \(best)"
    }

    private static func standing(of game: Match) -> String? {
        let names = game.players.map(\.name)
        if game.config.mode == .x01, game.states.count == game.players.count, game.players.count <= 3 {
            let left = game.states.map { "\($0.remaining)" }.joined(separator: " : ")
            return "Zbývá \(left)"
        }
        return names.joined(separator: " vs ")
    }
}

// MARK: - List „Přerušit zápas?“

/// Spodní list místo systémového alertu: stav zápasu a tři jasné volby.
struct MatchLeaveSheet: View {
    let game: Match
    let haptics: Bool
    /// Dostane rámeček tlačítka „Uložit a odejít“ (`.global`), odkud vyrazí vlna.
    var onSave: (CGRect) -> Void
    var onDelete: () -> Void
    var onContinue: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var saving: SaveState = .idle
    @State private var saveFrame: CGRect = .zero
    @State private var confirmDelete = false

    private enum SaveState { case idle, saving, saved }

    var body: some View {
        VStack(spacing: 0) {
            header
                .padding(.bottom, 18)
            scoreboard
                .padding(.bottom, 22)
            actions
        }
        .padding(.horizontal, 20)
        .padding(.top, 26)
        .padding(.bottom, 12)
        .sensoryFeedback(.success, trigger: saving == .saved) { _, now in haptics && now }
        .sensoryFeedback(.warning, trigger: confirmDelete) { _, now in haptics && now }
    }

    // MARK: Hlavička

    private var header: some View {
        HStack(alignment: .firstTextBaseline) {
            Text("Přerušit zápas?")
                .font(AppFont.title(24, weight: .bold))
                .foregroundStyle(.white)
            Spacer(minLength: 12)
            Text(modeLine)
                .font(AppFont.caption(12, weight: .semibold))
                .tracking(0.6)
                .foregroundStyle(MatchColors.green)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(MatchColors.green.opacity(0.14), in: Capsule())
        }
    }

    private var modeLine: String {
        var parts = [game.config.mode.title]
        if game.config.mode == .x01 { parts.append("\(game.config.startingScore)") }
        parts.append("Leg \(game.leg)")
        return parts.joined(separator: " · ").uppercased()
    }

    // MARK: Stav zápasu

    private var scoreboard: some View {
        let shown = Array(game.players.indices.prefix(4))
        return VStack(spacing: 0) {
            ForEach(Array(shown.enumerated()), id: \.element) { offset, index in
                if offset > 0 {
                    Rectangle()
                        .fill(Color.white.opacity(0.07))
                        .frame(height: 1)
                        .padding(.leading, 62)
                }
                playerRow(index)
            }
            if game.players.count > shown.count {
                Text("+ \(game.players.count - shown.count) další")
                    .font(AppFont.caption(12, weight: .medium))
                    .foregroundStyle(.white.opacity(0.45))
                    .padding(.bottom, 10)
            }
        }
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .strokeBorder(Color.white.opacity(0.06), lineWidth: 1)
        )
    }

    private func playerRow(_ index: Int) -> some View {
        let player = game.players[index]
        let state = game.states.indices.contains(index) ? game.states[index] : nil
        let onTurn = index == game.active && !game.finished
        let sets = game.config.setsToWin > 1
        let won = sets ? (state?.sets ?? 0) : (state?.legs ?? 0)
        let x01 = game.config.mode == .x01
        let clock = game.config.mode == .aroundClock
        let main = x01 ? (state?.remaining ?? 0) : clock ? (state?.clockTarget ?? 1) : (state?.points ?? 0)

        return HStack(spacing: 12) {
            Text(String(player.name.prefix(1)).uppercased())
                .font(.system(size: 15, weight: .bold, design: .rounded))
                .foregroundStyle(onTurn ? Color.black : .white.opacity(0.75))
                .frame(width: 36, height: 36)
                .background(onTurn ? MatchColors.coral : Color.white.opacity(0.08), in: Circle())

            VStack(alignment: .leading, spacing: 2) {
                Text(player.name)
                    .font(AppFont.body(16, weight: .semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                Text(rowDetail(index: index, won: won, sets: sets, onTurn: onTurn))
                    .font(AppFont.caption(12, weight: .medium))
                    .monospacedDigit()
                    .foregroundStyle(onTurn ? MatchColors.coral : .white.opacity(0.5))
            }

            Spacer(minLength: 8)

            VStack(alignment: .trailing, spacing: 0) {
                Text("\(main)")
                    .font(.system(size: 26, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.white)
                Text(x01 ? "zbývá" : clock ? "cíl" : "body")
                    .font(AppFont.caption(10, weight: .semibold))
                    .textCase(.uppercase)
                    .foregroundStyle(.white.opacity(0.4))
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
    }

    private func rowDetail(index: Int, won: Int, sets: Bool, onTurn: Bool) -> String {
        var parts: [String] = []
        if onTurn { parts.append("Na tahu") }
        parts.append("\(sets ? "Sety" : "Legy") \(won)")
        if game.config.mode == .x01, game.thrownDarts(for: index) > 0 {
            parts.append("Ø " + game.average(for: index).formatted(.number.precision(.fractionLength(1))))
        }
        return parts.joined(separator: " · ")
    }

    // MARK: Volby

    private var actions: some View {
        VStack(spacing: 10) {
            Button(action: save) {
                ZStack {
                    switch saving {
                    case .idle:
                        Label("Uložit a odejít", systemImage: "house.fill")
                            .transition(.blurReplace)
                    case .saving:
                        HStack(spacing: 10) {
                            ProgressView().tint(.white)
                            Text("Ukládám…")
                        }
                        .transition(.blurReplace)
                    case .saved:
                        Label("Uloženo", systemImage: "checkmark")
                            .transition(.blurReplace)
                    }
                }
                .font(.headline)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity, minHeight: 54)
                .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .glassEffect(.regular.tint(MatchColors.finish).interactive(), in: Capsule())
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { saveFrame = $0 }
            .disabled(saving != .idle)

            Button(action: onContinue) {
                Label("Hrát dál", systemImage: "play.fill")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 54)
                    .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .glassEffect(.regular.interactive(), in: Capsule())
            .disabled(saving != .idle)

            Button { confirmDelete = true } label: {
                Label("Vymazat zápas", systemImage: "trash.fill")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 54)
                    .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .glassEffect(.regular.tint(MatchColors.coral.opacity(0.85)).interactive(), in: Capsule())
            .disabled(saving != .idle)
            .accessibilityHint("Vymaže zápas bez uložení, po potvrzení")
            .confirmationDialog("Vymazat zápas?", isPresented: $confirmDelete, titleVisibility: .visible) {
                Button("Vymazat zápas", role: .destructive, action: onDelete)
                Button("Zrušit", role: .cancel) {}
            } message: {
                Text("Zápas se neuloží a nepůjde vrátit.")
            }
        }
    }

    private func save() {
        guard saving == .idle else { return }
        let fast = reduceMotion
        withAnimation(.snappy(duration: 0.25)) { saving = .saving }
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: fast ? 150_000_000 : 320_000_000)
            withAnimation(.snappy(duration: 0.25)) { saving = .saved }
            try? await Task.sleep(nanoseconds: fast ? 200_000_000 : 380_000_000)
            onSave(saveFrame)
        }
    }
}

// MARK: - Banner z Dynamic Islandu

/// Potvrzení na Domů jako tekutá kapka z Dynamic Islandu:
/// 1. ostrůvek se nafoukne a vypustí kulatou kapku na krčku,
/// 2. kapka odkápne a krček praskne,
/// 3. kapka se rozlije do šířky lišty s pružným překmitem a vynoří se obsah.
/// Zpátky stejně obráceně: obsah se rozplyne, kapsle se stáhne do kapky a ostrůvek ji vsaje.
struct MatchExitToast: View {
    let notice: MatchExitNotice
    var onResume: () -> Void
    var onClose: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// Svislá dráha kapky: 0 = v ostrůvku, 1 = pod ním.
    @State private var drop: CGFloat = 0
    /// Rozlití do šířky: 0 = kulatá kapka, 1 = kapsle lišty.
    @State private var spread: CGFloat = 0
    /// Obsah kapsle (text, tlačítko).
    @State private var reveal: CGFloat = 0
    @State private var closing = false
    @State private var arrived = false

    var body: some View {
        IslandToastStage(drop: drop, spread: spread, island: Self.island, topInset: SocialChatIsland.topInset) {
            content
                .opacity(reveal)
                .blur(radius: (1 - reveal) * 6)
                .scaleEffect(0.92 + 0.08 * reveal)
                .allowsHitTesting(reveal > 0.9 && !closing)
                .contentShape(Capsule())
                .onTapGesture { close() }
                .gesture(
                    DragGesture(minimumDistance: 6)
                        .onChanged { value in
                            guard !closing else { return }
                            // Tah nahoru: kapsle se za prstem stahuje zpátky k ostrůvku.
                            let pull = min(0, value.translation.height)
                            drop = max(0.55, 1 + pull / 160)
                            spread = max(0.6, 1 + pull / 220)
                        }
                        .onEnded { value in
                            if value.translation.height < -28 {
                                close()
                            } else {
                                withAnimation(.spring(response: 0.38, dampingFraction: 0.62)) {
                                    drop = 1
                                    spread = 1
                                }
                            }
                        }
                )
        }
        .sensoryFeedback(.impact(flexibility: .soft, intensity: 0.7), trigger: arrived) { _, now in now }
        .task(id: notice.id) { await play() }
    }

    /// Skutečný ostrůvek, nebo bez něj místo nad horním okrajem, odkud kapsle sjede.
    private static var island: CGRect {
        if let rect = SocialChatIsland.rect { return rect }
        let width = UIApplication.shared.connectedScenes
            .compactMap { ($0 as? UIWindowScene)?.keyWindow }.first?.bounds.width ?? 393
        return CGRect(x: (width - 88) / 2, y: -44, width: 88, height: 32)
    }

    private var content: some View {
        HStack(spacing: 12) {
            icon
            VStack(alignment: .leading, spacing: 1) {
                Text(notice.title)
                    .font(AppFont.body(15, weight: .semibold))
                    .foregroundStyle(.white)
                if let detail = notice.detail {
                    Text(detail)
                        .font(AppFont.caption(13, weight: .medium))
                        .monospacedDigit()
                        .foregroundStyle(.white.opacity(0.6))
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 6)
            if notice.resumable {
                Button(action: onResume) {
                    Text("Pokračovat")
                        .font(AppFont.caption(13, weight: .bold))
                        .foregroundStyle(.black)
                        .padding(.horizontal, 14)
                        .frame(minHeight: 34)
                        .background(Theme.brand, in: Capsule())
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 14)
        .accessibilityElement(children: .combine)
    }

    private var icon: some View {
        let (symbol, tint): (String, Color) = switch notice.kind {
        case .saved: ("checkmark", MatchColors.green)
        case .finished: ("trophy.fill", MatchColors.amber)
        case .deleted: ("trash.fill", MatchColors.coral)
        }
        return Image(systemName: symbol)
            .font(.system(size: 14, weight: .bold))
            .foregroundStyle(.white)
            .frame(width: 34, height: 34)
            .background(tint, in: Circle())
            .symbolEffect(.bounce, value: arrived)
            .accessibilityHidden(true)
    }

    private func play() async {
        // Domovská obrazovka se nejdřív rozsvítí ze tmy, pak teprve kapka odkápne.
        try? await Task.sleep(nanoseconds: 520_000_000)
        guard !Task.isCancelled else { return }
        if reduceMotion {
            withAnimation(.easeOut(duration: 0.25)) { drop = 1; spread = 1; reveal = 1 }
        } else {
            // Kapka odkápne…
            withAnimation(.spring(response: 0.5, dampingFraction: 0.68)) { drop = 1 }
            // …a ještě v letu se začne rozlévat; pružina s překmitem ji rozhoupe jako želé.
            withAnimation(.spring(response: 0.5, dampingFraction: 0.58).delay(0.2)) { spread = 1 }
            withAnimation(.easeOut(duration: 0.28).delay(0.42)) { reveal = 1 }
        }
        try? await Task.sleep(nanoseconds: 450_000_000)
        arrived = true
        AccessibilityNotification.Announcement([notice.title, notice.detail].compactMap { $0 }.joined(separator: ". ")).post()
        try? await Task.sleep(nanoseconds: notice.resumable ? 4_500_000_000 : 3_000_000_000)
        guard !Task.isCancelled else { return }
        close()
    }

    private func close() {
        guard !closing else { return }
        closing = true
        if reduceMotion {
            withAnimation(.easeIn(duration: 0.2)) { reveal = 0; spread = 0; drop = 0 }
        } else {
            withAnimation(.easeIn(duration: 0.16)) { reveal = 0 }
            // Kapsle se stáhne do kapky…
            withAnimation(.spring(response: 0.42, dampingFraction: 0.78).delay(0.08)) { spread = 0 }
            // …a ostrůvek ji vsaje.
            withAnimation(.spring(response: 0.46, dampingFraction: 0.82).delay(0.3)) { drop = 0 }
        }
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: reduceMotion ? 260_000_000 : 900_000_000)
            onClose()
        }
    }
}

/// Ostrůvek a kapka jako jedna tekutá hmota (rozmazání + práh průhlednosti, jako kapka u obnovy).
private struct IslandToastStage<Content: View>: View, Animatable {
    var drop: CGFloat
    var spread: CGFloat
    let island: CGRect
    let topInset: CGFloat
    @ViewBuilder let content: Content

    var animatableData: AnimatablePair<CGFloat, CGFloat> {
        get { AnimatablePair(drop, spread) }
        set {
            drop = newValue.first
            spread = newValue.second
        }
    }

    @Environment(\.horizontalSizeClass) private var horizontalSize
    @Environment(\.verticalSizeClass) private var verticalSize

    private static var height: CGFloat { 62 }
    /// Velké okno iPadu: kapsle nesmí být přes celou šířku ani zakrýt záložky nahoře.
    private var roomy: Bool { horizontalSize == .regular && verticalSize == .regular }
    private var top: CGFloat { max(topInset, island.maxY) + (roomy ? 60 : 6) }

    var body: some View {
        GeometryReader { geo in
            let width = min(geo.size.width - 24, roomy ? 440 : .infinity)
            let full = CGRect(
                x: (geo.size.width - width) / 2,
                y: top,
                width: width,
                height: Self.height
            )
            let pill = Self.pill(drop: drop, spread: spread, island: island, full: full)
            ZStack(alignment: .topLeading) {
                Canvas { context, _ in
                    guard drop > 0.002 || spread > 0.002 else { return }
                    context.addFilter(.alphaThreshold(min: 0.5, color: .black))
                    context.addFilter(.blur(radius: 10))
                    context.drawLayer { layer in
                        // Ostrůvek se při vypouštění i vsávání kapky lehce nafoukne.
                        let swell = 5 * sin(.pi * min(1, max(0, drop)))
                        let isle = island.insetBy(dx: 2 - swell, dy: -swell * 0.35)
                        layer.fill(Path(roundedRect: isle, cornerRadius: isle.height / 2), with: .color(.black))
                        // Krček: s délkou se tenčí a pak praskne.
                        let neck = 30 * (1 - Self.smooth(drop, 0.32, 0.78))
                        if neck > 0.5 {
                            layer.fill(
                                Path(roundedRect: CGRect(x: island.midX - neck / 2, y: island.midY,
                                                         width: neck, height: max(0, pill.midY - island.midY)),
                                     cornerRadius: neck / 2),
                                with: .color(.black)
                            )
                        }
                        // Rozmazání a práh tvar trochu zmenší: kreslí se o kousek větší.
                        let body = pill.insetBy(dx: -3, dy: -3)
                        layer.fill(Path(roundedRect: body, cornerRadius: body.height / 2), with: .color(.black))
                    }
                }
                .allowsHitTesting(false)

                content
                    .frame(width: full.width, height: full.height)
                    .position(x: pill.midX, y: pill.midY)
            }
        }
        .frame(height: top + Self.height + 34)
        .frame(maxHeight: .infinity, alignment: .top)
        .ignoresSafeArea()
    }

    /// Tvar kapky: kulatá kapka (na krčku protažená dolů), rozlitím kapsle se zachováním „objemu“
    /// – když se při překmitu natáhne do šířky, o kousek splaskne.
    private static func pill(drop: CGFloat, spread: CGFloat, island: CGRect, full: CGRect) -> CGRect {
        let ball: CGFloat = 34
        let s = max(0, spread)
        let width = lerp(ball, full.width, min(s, 1)) + max(0, s - 1) * 60
        var height = lerp(ball, full.height, smooth(s, 0, 0.75))
        height *= 1 - max(0, s - 1) * 0.9
        // Na krčku se kapka protáhne dolů, po utržení se zakulatí.
        let hanging = 1 - smooth(drop, 0.35, 0.8)
        height += 10 * hanging * min(1, drop * 2.5) * (1 - min(s, 1))
        let midY = lerp(island.midY, full.midY, drop)
        return CGRect(x: full.midX - width / 2, y: midY - height / 2, width: max(0, width), height: max(0, height))
    }

    private static func smooth(_ x: CGFloat, _ from: CGFloat, _ to: CGFloat) -> CGFloat {
        let t = min(1, max(0, (x - from) / (to - from)))
        return t * t * (3 - 2 * t)
    }

    private static func lerp(_ a: CGFloat, _ b: CGFloat, _ t: CGFloat) -> CGFloat { a + (b - a) * t }
}
