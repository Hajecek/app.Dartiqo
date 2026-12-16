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
    var onSave: () -> Void
    var onDelete: () -> Void
    var onContinue: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var saving: SaveState = .idle
    @State private var armedDelete = false
    @State private var disarm: Task<Void, Never>?

    private enum SaveState { case idle, saving, saved }

    var body: some View {
        VStack(spacing: 0) {
            header
                .padding(.bottom, 18)
            scoreboard
                .padding(.bottom, 14)
            Label("Uloží se i rozehrané kolo. Navážeš tam, kde jsi skončil.", systemImage: "tray.and.arrow.down.fill")
                .font(AppFont.caption(13, weight: .medium))
                .foregroundStyle(.white.opacity(0.55))
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 4)
                .padding(.bottom, 22)
            actions
        }
        .padding(.horizontal, 20)
        .padding(.top, 26)
        .padding(.bottom, 12)
        .sensoryFeedback(.success, trigger: saving == .saved) { _, now in haptics && now }
        .sensoryFeedback(.warning, trigger: armedDelete) { _, now in haptics && now }
        .onDisappear { disarm?.cancel() }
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

            Button(action: tapDelete) {
                Label(armedDelete ? "Klepni znovu – zápas se nevrátí" : "Vymazat zápas", systemImage: "trash")
                    .font(AppFont.body(15, weight: .semibold))
                    .foregroundStyle(armedDelete ? Color.white : MatchColors.coral)
                    .frame(maxWidth: .infinity, minHeight: 46)
                    .background(armedDelete ? MatchColors.coral.opacity(0.9) : Color.clear, in: Capsule())
                    .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .disabled(saving != .idle)
            .accessibilityHint(armedDelete ? "Klepni znovu pro trvalé vymazání" : "Vymaže zápas bez uložení")
        }
    }

    private func save() {
        guard saving == .idle else { return }
        disarm?.cancel()
        armedDelete = false
        let fast = reduceMotion
        withAnimation(.snappy(duration: 0.25)) { saving = .saving }
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: fast ? 150_000_000 : 320_000_000)
            withAnimation(.snappy(duration: 0.25)) { saving = .saved }
            try? await Task.sleep(nanoseconds: fast ? 200_000_000 : 380_000_000)
            onSave()
        }
    }

    private func tapDelete() {
        if armedDelete {
            disarm?.cancel()
            onDelete()
            return
        }
        withAnimation(.snappy(duration: 0.22)) { armedDelete = true }
        disarm?.cancel()
        disarm = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 3_000_000_000)
            guard !Task.isCancelled else { return }
            withAnimation(.snappy(duration: 0.22)) { armedDelete = false }
        }
    }
}

// MARK: - Banner z Dynamic Islandu

/// Potvrzení na Domů: černá kapsle vyteče z Dynamic Islandu (jako kapka u obnovy), roztáhne se
/// do šířky lišty a po chvíli se zase vtáhne zpátky. Jde odsunout nahoru nebo zavřít klepnutím.
struct MatchExitToast: View {
    let notice: MatchExitNotice
    var onResume: () -> Void
    var onClose: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// 0 = schovaná v ostrůvku, 1 = venku. Pružina ji nechá lehce přestřelit.
    @State private var progress: CGFloat = 0
    @State private var closing = false
    @State private var arrived = false

    var body: some View {
        IslandToastStage(progress: progress, island: Self.island, topInset: SocialChatIsland.topInset) {
            content
                .contentShape(Capsule())
                .onTapGesture { close() }
                .gesture(
                    DragGesture(minimumDistance: 6)
                        .onChanged { value in
                            guard !closing else { return }
                            // Tah nahoru ji vrací do ostrůvku za prstem.
                            progress = max(0.4, 1 + min(0, value.translation.height) / 140)
                        }
                        .onEnded { value in
                            if value.translation.height < -28 {
                                close()
                            } else {
                                withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) { progress = 1 }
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
            .compactMap { $0 as? UIWindowScene }.first?.screen.bounds.width ?? 393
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
        // Počká, až zápas sjede dolů, ať kapsle nevyteče pod ním.
        try? await Task.sleep(nanoseconds: 520_000_000)
        guard !Task.isCancelled else { return }
        withAnimation(reduceMotion ? .easeOut(duration: 0.25) : .spring(response: 0.62, dampingFraction: 0.66)) {
            progress = 1
        }
        try? await Task.sleep(nanoseconds: 250_000_000)
        arrived = true
        AccessibilityNotification.Announcement([notice.title, notice.detail].compactMap { $0 }.joined(separator: ". ")).post()
        try? await Task.sleep(nanoseconds: notice.resumable ? 4_500_000_000 : 3_000_000_000)
        guard !Task.isCancelled else { return }
        close()
    }

    private func close() {
        guard !closing else { return }
        closing = true
        withAnimation(reduceMotion ? .easeIn(duration: 0.2) : .spring(response: 0.6, dampingFraction: 0.88)) {
            progress = 0
        }
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 650_000_000)
            onClose()
        }
    }
}

/// Ostrůvek a kapsle jako jedna tekutá hmota (rozmazání + práh průhlednosti, stejně jako kapka u obnovy).
/// Celé to řídí jedno animované `progress`: kapsle se odlepí na krčku, sjede, roztáhne se a ukáže obsah.
private struct IslandToastStage<Content: View>: View, Animatable {
    var progress: CGFloat
    let island: CGRect
    let topInset: CGFloat
    @ViewBuilder let content: Content

    var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }

    private static var height: CGFloat { 62 }

    var body: some View {
        GeometryReader { geo in
            let full = CGRect(
                x: 12,
                y: max(topInset, island.maxY) + 6,
                width: geo.size.width - 24,
                height: Self.height
            )
            let pill = Self.pill(progress, island: island, full: full)
            ZStack(alignment: .topLeading) {
                Canvas { context, _ in
                    guard progress > 0.002 else { return }
                    context.addFilter(.alphaThreshold(min: 0.5, color: .black))
                    context.addFilter(.blur(radius: 9))
                    context.drawLayer { layer in
                        layer.fill(Path(roundedRect: island.insetBy(dx: 2, dy: 0), cornerRadius: island.height / 2),
                                   with: .color(.black))
                        // Krček mezi ostrůvkem a kapslí: tenčí se, až praskne.
                        let neck = 28 * (1 - Self.smooth(progress, 0.3, 0.75))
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
                    .scaleEffect(0.86 + 0.14 * Self.smooth(progress, 0.6, 1))
                    .opacity(Self.smooth(progress, 0.72, 0.97))
                    .position(x: pill.midX, y: pill.midY)
                    .allowsHitTesting(progress > 0.9)
            }
        }
        .frame(height: max(topInset, island.maxY) + Self.height + 40)
        .frame(maxHeight: .infinity, alignment: .top)
        .ignoresSafeArea()
    }

    /// Kapsle podle průběhu: nejdřív sjede jako malá kapka, pak se roztáhne do šířky lišty.
    private static func pill(_ p: CGFloat, island: CGRect, full: CGRect) -> CGRect {
        let overshoot = max(0, p - 1)
        let grow = smooth(p, 0.28, 1) + overshoot * 0.12
        let width = lerp(island.width * 0.7, full.width, grow)
        let height = lerp(island.height * 0.9, full.height, smooth(p, 0.15, 0.85) + overshoot * 0.2)
        let midY = lerp(island.midY, full.midY, p)
        return CGRect(x: full.midX - width / 2, y: midY - height / 2, width: max(0, width), height: max(0, height))
    }

    private static func smooth(_ x: CGFloat, _ from: CGFloat, _ to: CGFloat) -> CGFloat {
        let t = min(1, max(0, (x - from) / (to - from)))
        return t * t * (3 - 2 * t)
    }

    private static func lerp(_ a: CGFloat, _ b: CGFloat, _ t: CGFloat) -> CGFloat { a + (b - a) * t }
}
