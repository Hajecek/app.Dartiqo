import SwiftUI

// MARK: - Dart Battle

/// Akce, kterou karta v chatu předá modelu.
enum SocialChatCardAction {
    case battle(SocialBattle, SocialBattle.Action)
    case duel(SocialDuel, SocialDuel.Action)
    case openHub
    /// Group League: akce na lize a spuštění ligového zápasu.
    case league(SocialLeague, SocialLeague.Action)
    case leagueMatch(SocialLeagueFixture)
    /// Watch Together: tip na vítěze a obnova živého skóre.
    case vote(SocialWatch, String)
    case refreshWatch(String)
}

/// Společný vzhled karet v chatu (stejný jako pozvánka do zápasu).
private struct SmartCardChrome: ViewModifier {
    var tint: Color = Theme.brand

    func body(content: Content) -> some View {
        content
            .padding(14)
            .frame(width: SocialChatMediaTile.maxWidth + 20, alignment: .leading)
            .background {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(LinearGradient(colors: [Color(white: 0.2), Color(white: 0.1)], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(tint.opacity(0.35)))
            }
            .accessibilityElement(children: .contain)
    }
}

extension View {
    func smartCard(tint: Color = Theme.brand) -> some View { modifier(SmartCardChrome(tint: tint)) }
}

/// Karta výzvy Dart Battle: hráči proti sobě, pravidla, stav a akce, které server povolil.
struct SocialChatBattleCard: View {
    let battle: SocialBattle
    /// Karta ještě čeká na potvrzení serveru.
    var sent = true
    var busy = false
    var onAction: (SocialChatCardAction) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 6) {
                Image(systemName: "bolt.fill")
                    .foregroundStyle(Theme.challenge)
                Text("DART BATTLE")
                    .font(.caption.weight(.heavy))
                    .tracking(1.2)
                    .foregroundStyle(.white.opacity(0.7))
                Spacer()
                SocialBattleStatusPill(status: battle.status)
            }
            SocialBattleVersus(left: battle.challenger, right: battle.opponent,
                               leftScore: nil, rightScore: nil, highlight: nil)
            VStack(alignment: .leading, spacing: 4) {
                Text(battle.rules.summary)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.85))
                if let at = SocialBattleFormat.date(battle.scheduledAt) {
                    Label(SocialBattleFormat.when(at), systemImage: "calendar")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Theme.brand)
                } else if battle.status == .pending, let at = SocialBattleFormat.date(battle.expiresAt) {
                    Label("Platí do " + SocialBattleFormat.when(at).lowercasedFirst, systemImage: "hourglass")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.5))
                }
            }
            if sent {
                SocialBattleActions(battle: battle, busy: busy, onAction: onAction)
            } else {
                Label("Odesílám výzvu…", systemImage: "paperplane")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.6))
            }
        }
        .smartCard(tint: Theme.challenge)
        .accessibilityLabel("Dart Battle, \(battle.rules.summary), \(SocialBattleFormat.statusText(battle.status))")
    }
}

/// Lokální karta odesílané výzvy (před odpovědí serveru).
struct SocialChatBattleDraftCard: View {
    let draft: SocialBattleDraft
    let me: SocialAuthor?
    let other: SocialAuthor

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("DART BATTLE", systemImage: "bolt.fill")
                .font(.caption.weight(.heavy))
                .foregroundStyle(.white.opacity(0.7))
            Text(draft.rules.summary)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white)
            if let at = draft.scheduledAt {
                Label(SocialBattleFormat.when(at), systemImage: "calendar")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.brand)
            }
            HStack(spacing: 8) {
                ProgressView().tint(.white)
                Text("Odesílám výzvu pro \(other.first.isEmpty ? other.displayName : other.first)…")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.6))
            }
        }
        .smartCard(tint: Theme.challenge)
    }
}

/// Systémová karta s výsledkem Dart Battle: skóre, klíčové statistiky, odveta.
struct SocialChatBattleResultCard: View {
    let battle: SocialBattle
    var busy = false
    var onAction: (SocialChatCardAction) -> Void

    var body: some View {
        let result = battle.result
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 6) {
                Image(systemName: "flag.checkered")
                    .foregroundStyle(Theme.brand)
                Text("VÝSLEDEK")
                    .font(.caption.weight(.heavy))
                    .tracking(1.2)
                    .foregroundStyle(.white.opacity(0.7))
                Spacer()
                if result?.forfeit == true {
                    Text("Skreč")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.orange)
                }
            }
            SocialBattleVersus(left: battle.challenger, right: battle.opponent,
                               leftScore: score(result?.challenger), rightScore: score(result?.opponent),
                               highlight: result?.winner)
            if let a = result?.challenger, let b = result?.opponent {
                VStack(spacing: 6) {
                    SocialBattleStatRow(title: "Průměr", left: SocialBattleFormat.decimal(a.average), right: SocialBattleFormat.decimal(b.average))
                    SocialBattleStatRow(title: "First 9", left: SocialBattleFormat.decimal(a.first9Average), right: SocialBattleFormat.decimal(b.first9Average))
                    SocialBattleStatRow(title: "180", left: "\(a.scores180 ?? 0)", right: "\(b.scores180 ?? 0)")
                    SocialBattleStatRow(title: "Checkout", left: a.bestCheckout.map(String.init) ?? "–", right: b.bestCheckout.map(String.init) ?? "–")
                }
            }
            Text(battle.rules.summary)
                .font(.caption)
                .foregroundStyle(.white.opacity(0.5))
            HStack(spacing: 8) {
                if battle.actions.contains(.rematch) {
                    SocialBattleButton(title: "Odveta", icon: "arrow.counterclockwise", prominent: true, busy: busy) {
                        onAction(.battle(battle, .rematch))
                    }
                }
                SocialBattleButton(title: "Head to Head", icon: "person.2.fill", busy: false) { onAction(.openHub) }
            }
        }
        .smartCard()
        .accessibilityLabel(accessibility)
    }

    private func score(_ line: SocialBattleLine?) -> String? {
        guard let line else { return nil }
        return line.sets.map(String.init) ?? String(line.legs)
    }

    private var accessibility: String {
        let winner = battle.result?.winner == "challenger" ? battle.challenger.displayName : battle.opponent.displayName
        return "Výsledek Dart Battle, vyhrál \(winner), \(score(battle.result?.challenger) ?? "0") : \(score(battle.result?.opponent) ?? "0")"
    }
}

/// Dva hráči proti sobě (fotky, jména, případně skóre).
struct SocialBattleVersus: View {
    let left: SocialAuthor
    let right: SocialAuthor
    var leftScore: String?
    var rightScore: String?
    /// `challenger` | `opponent` – vítěz má zvýrazněné skóre.
    var highlight: String?
    var avatar: CGFloat = 44

    var body: some View {
        HStack(alignment: .center, spacing: 8) {
            player(left, alignment: .leading)
            Spacer(minLength: 4)
            if let leftScore, let rightScore {
                HStack(spacing: 6) {
                    Text(leftScore).foregroundStyle(highlight == "challenger" ? Theme.brand : .white.opacity(0.6))
                    Text(":").foregroundStyle(.white.opacity(0.4))
                    Text(rightScore).foregroundStyle(highlight == "opponent" ? Theme.brand : .white.opacity(0.6))
                }
                .font(.system(size: 28, weight: .heavy, design: .rounded).monospacedDigit())
            } else {
                Text("VS")
                    .font(.system(size: 15, weight: .black, design: .rounded))
                    .foregroundStyle(.black)
                    .frame(width: 34, height: 34)
                    .background(Theme.brand, in: Circle())
            }
            Spacer(minLength: 4)
            player(right, alignment: .trailing)
        }
    }

    private func player(_ author: SocialAuthor, alignment: HorizontalAlignment) -> some View {
        VStack(alignment: alignment == .leading ? .leading : .trailing, spacing: 4) {
            SocialAvatar(author: author, size: avatar)
            Text(author.first.isEmpty ? author.displayName : author.first)
                .font(.caption.weight(.bold))
                .foregroundStyle(.white)
                .lineLimit(1)
        }
        .frame(width: 70, alignment: alignment == .leading ? .leading : .trailing)
    }
}

struct SocialBattleStatRow: View {
    let title: String
    let left: String
    let right: String

    var body: some View {
        HStack {
            Text(left).frame(width: 60, alignment: .leading)
            Spacer()
            Text(title.uppercased())
                .font(.caption2.weight(.bold))
                .tracking(0.8)
                .foregroundStyle(.white.opacity(0.45))
            Spacer()
            Text(right).frame(width: 60, alignment: .trailing)
        }
        .font(.footnote.weight(.bold).monospacedDigit())
        .foregroundStyle(.white)
        .accessibilityElement(children: .combine)
    }
}

struct SocialBattleStatusPill: View {
    let status: SocialBattle.Status

    var body: some View {
        Text(SocialBattleFormat.statusText(status))
            .font(.caption2.weight(.bold))
            .foregroundStyle(color)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(color.opacity(0.15), in: Capsule())
    }

    private var color: Color {
        switch status {
        case .pending, .scheduled: Theme.brand
        case .accepted, .inProgress: Theme.positive
        case .completed: Theme.gold
        case .declined, .cancelled, .expired: .white.opacity(0.55)
        }
    }
}

/// Tlačítka karty podle akcí, které server pro mě povolil.
private struct SocialBattleActions: View {
    let battle: SocialBattle
    let busy: Bool
    var onAction: (SocialChatCardAction) -> Void

    var body: some View {
        let actions = battle.actions.filter { $0 != .unknown }
        if actions.isEmpty {
            EmptyView()
        } else {
            VStack(spacing: 8) {
                HStack(spacing: 8) {
                    ForEach(primary(actions), id: \.self) { action in
                        SocialBattleButton(title: title(action), icon: icon(action), prominent: true, busy: busy) {
                            onAction(.battle(battle, action))
                        }
                    }
                }
                HStack(spacing: 8) {
                    ForEach(secondary(actions), id: \.self) { action in
                        SocialBattleButton(title: title(action), icon: icon(action), busy: busy) {
                            onAction(.battle(battle, action))
                        }
                    }
                }
            }
        }
    }

    private func primary(_ actions: [SocialBattle.Action]) -> [SocialBattle.Action] {
        actions.filter { [.accept, .start, .join, .open, .rematch].contains($0) }
    }

    private func secondary(_ actions: [SocialBattle.Action]) -> [SocialBattle.Action] {
        actions.filter { [.decline, .cancel].contains($0) }
    }

    private func title(_ action: SocialBattle.Action) -> String {
        switch action {
        case .accept: "Přijmout"
        case .decline: "Odmítnout"
        case .cancel: battle.role == .challenger && battle.status == .pending ? "Zrušit výzvu" : "Zrušit"
        case .start: "Hrát teď"
        case .join: "Připojit se"
        case .open: "Do lobby"
        case .rematch: battle.status == .completed ? "Odveta" : "Vyzvat znovu"
        case .unknown: ""
        }
    }

    private func icon(_ action: SocialBattle.Action) -> String {
        switch action {
        case .accept: "checkmark"
        case .decline: "xmark"
        case .cancel: "xmark.circle"
        case .start: "play.fill"
        case .join, .open: "arrow.right.circle.fill"
        case .rematch: "arrow.counterclockwise"
        case .unknown: "questionmark"
        }
    }
}

struct SocialBattleButton: View {
    let title: String
    var icon: String? = nil
    var prominent = false
    var busy = false
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if busy && prominent {
                    ProgressView().tint(.black).controlSize(.small)
                } else if let icon {
                    Image(systemName: icon).font(.caption.weight(.bold))
                }
                Text(title).font(.subheadline.weight(.bold))
            }
            .foregroundStyle(prominent ? .black : .white)
            .frame(maxWidth: .infinity, minHeight: 38)
            .background(prominent ? AnyShapeStyle(Theme.brand) : AnyShapeStyle(.white.opacity(0.1)), in: Capsule())
            .contentShape(Capsule())
        }
        .buttonStyle(SocialTileStyle())
        .disabled(busy)
        .sensoryFeedback(.impact(weight: .light), trigger: busy) { _, new in new }
    }
}

enum SocialBattleFormat {
    static func statusText(_ status: SocialBattle.Status) -> String {
        switch status {
        case .pending: "Čeká"
        case .accepted: "Přijato"
        case .declined: "Odmítnuto"
        case .cancelled: "Zrušeno"
        case .scheduled: "Naplánováno"
        case .inProgress: "Hraje se"
        case .completed: "Dohráno"
        case .expired: "Vypršelo"
        }
    }

    static func date(_ iso: String?) -> Date? {
        guard let iso else { return nil }
        return ISO8601DateFormatter().date(from: iso)
    }

    static func when(_ date: Date) -> String {
        let calendar = Calendar.current
        let time = date.formatted(date: .omitted, time: .shortened)
        if calendar.isDateInToday(date) { return "Dnes v \(time)" }
        if calendar.isDateInTomorrow(date) { return "Zítra v \(time)" }
        return date.formatted(.dateTime.weekday(.wide).day().month(.wide)) + " v \(time)"
    }

    static func decimal(_ value: Double?) -> String {
        guard let value else { return "–" }
        return value.formatted(.number.precision(.fractionLength(1)))
    }
}

// MARK: - Checkout asistent

/// Karta asistenta zavření: doporučená a alternativní cesta, terč se zvýrazněnými segmenty, kroky.
struct SocialChatCheckoutCard: View {
    let checkout: SocialCheckout
    @State private var selected = 0
    @State private var saved = false
    @State private var savePulse = 0
    /// Nadstandardní vysvětlení (AI, nebo pravidla, když AI není); po cestách.
    @State private var explanations: [Int: SocialCheckoutExplanation] = [:]
    @State private var explaining = false
    @State private var explainError: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "sparkles")
                    .foregroundStyle(.black)
                    .frame(width: 28, height: 28)
                    .background(Theme.brand, in: Circle())
                VStack(alignment: .leading, spacing: 0) {
                    Text("Dartiqo asistent")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.white.opacity(0.6))
                    Text("Checkout \(checkout.score)")
                        .font(.headline)
                        .foregroundStyle(.white)
                }
            }
            if checkout.routes.isEmpty {
                Text("\(checkout.score) nejde zavřít třemi šipkami.")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                if let setup = checkout.setup, let dart = setup.dart {
                    Text("Hoď \(dart.label) a nech si \(setup.leave).")
                        .font(.footnote)
                        .foregroundStyle(.white.opacity(0.7))
                }
            } else {
                if checkout.routes.count > 1 {
                    Picker("Cesta", selection: $selected) {
                        Text("Doporučená").tag(0)
                        Text("Alternativa").tag(1)
                    }
                    .pickerStyle(.segmented)
                }
                let route = checkout.routes[min(selected, checkout.routes.count - 1)]
                HStack(spacing: 6) {
                    ForEach(Array(route.darts.enumerated()), id: \.offset) { index, dart in
                        Text(dart.label)
                            .font(.system(size: 17, weight: .heavy, design: .rounded))
                            .foregroundStyle(index == route.darts.count - 1 ? .black : .white)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(index == route.darts.count - 1 ? AnyShapeStyle(Theme.brand) : AnyShapeStyle(.white.opacity(0.12)),
                                        in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                }
                SocialDartboardHighlight(darts: route.darts)
                    .frame(width: 150, height: 150)
                    .frame(maxWidth: .infinity)
                VStack(alignment: .leading, spacing: 3) {
                    ForEach(Array(route.steps.enumerated()), id: \.offset) { index, step in
                        Text("\(index + 1). \(step)")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.white.opacity(0.75))
                    }
                }
                let index = min(selected, checkout.routes.count - 1)
                if let tips = checkout.tips, index < tips.count, !tips[index].isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        ForEach(Array(tips[index].enumerated()), id: \.offset) { _, tip in
                            Label(tip, systemImage: "lightbulb")
                                .font(.caption)
                                .foregroundStyle(.white.opacity(0.7))
                        }
                    }
                }
                if let explanation = explanations[index] {
                    VStack(alignment: .leading, spacing: 4) {
                        Label(explanation.source == "ai" ? "Vysvětlení (AI)" : "Vysvětlení", systemImage: "sparkles")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(Theme.brand)
                        Text(explanation.text)
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.8))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(10)
                    .background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                } else if checkout.aiExplain == true {
                    SocialBattleButton(title: "Vysvětlit podrobněji", icon: "sparkles", busy: explaining) {
                        Task { await explain(index) }
                    }
                }
                if let explainError {
                    Text(explainError)
                        .font(.caption2)
                        .foregroundStyle(.orange)
                }
            }
            if !checkout.routes.isEmpty {
                SocialBattleButton(title: saved ? "Uloženo v tréninku" : "Uložit do tréninku",
                                   icon: saved ? "checkmark" : "tray.and.arrow.down", prominent: !saved) {
                    toggleSaved()
                }
                .accessibilityHint(saved ? "Odebere checkout z tréninku Moje checkouty." : "Přidá checkout do tréninku Moje checkouty.")
            }
        }
        .onAppear { saved = SavedCheckouts.contains(checkout.score) }
        .sensoryFeedback(.success, trigger: savePulse)
        .smartCard()
        .accessibilityLabel("Checkout \(checkout.score): " + (checkout.routes.first?.darts.map(\.label).joined(separator: ", ") ?? "nejde zavřít"))
    }
}

extension SocialChatCheckoutCard {
    private func toggleSaved() {
        if saved {
            SavedCheckouts.remove(checkout.score)
        } else {
            SavedCheckouts.save(checkout.score)
            savePulse += 1
        }
        saved.toggle()
    }

    /// AI jen na vyžádání: cesta je spočítaná pevně, AI ji pouze vysvětlí (server ji cachuje a omezuje).
    private func explain(_ index: Int) async {
        guard !explaining, let api = SocialAPI() else { return }
        explaining = true
        defer { explaining = false }
        do {
            explanations[index] = try await api.explainCheckout(score: checkout.score, route: index)
            explainError = nil
        } catch {
            explainError = (error as? SocialHTTPError)?.message ?? "Vysvětlení se nepodařilo načíst."
        }
    }
}

/// Zjednodušený terč: zvýrazní segmenty cesty (trebl, double, bull) v pořadí hodu.
struct SocialDartboardHighlight: View {
    let darts: [SocialCheckout.Dart]
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shown = false

    private static let order = [20, 1, 18, 4, 13, 6, 10, 15, 2, 17, 3, 19, 7, 16, 8, 11, 14, 9, 12, 5]

    var body: some View {
        ZStack {
            Canvas { context, size in draw(context, size, highlight: false) }
            // Zvýrazněná pole jsou samostatná vrstva: animuje se jen její průhlednost.
            Canvas { context, size in draw(context, size, highlight: true) }
                .opacity(shown ? 1 : 0)
        }
        .onAppear {
            if reduceMotion { shown = true } else { withAnimation(.easeOut(duration: 0.5).delay(0.15)) { shown = true } }
        }
        .accessibilityHidden(true)
    }

    /// Kreslí terč; s `highlight` jen pole, kam míří šipky cesty.
    private func draw(_ context: GraphicsContext, _ size: CGSize, highlight: Bool) {
        let r = min(size.width, size.height) / 2
        let center = CGPoint(x: size.width / 2, y: size.height / 2)
        // Kruhy: double, vnější single, trebl, vnitřní single.
        let rings: [(CGFloat, CGFloat, Int)] = [(0.85, 1.0, 2), (0.6, 0.85, 1), (0.5, 0.6, 3), (0.12, 0.5, 1)]
        for (i, number) in Self.order.enumerated() {
            let start = Angle.degrees(Double(i) * 18 - 99)
            let end = Angle.degrees(Double(i) * 18 - 81)
            for (inner, outer, multiplier) in rings {
                // Single má dva prstence (vnitřní i vnější), zvýrazní se oba.
                let hit = darts.contains { $0.segment == number && $0.multiplier == multiplier }
                if highlight && !hit { continue }
                var path = Path()
                path.addArc(center: center, radius: r * outer, startAngle: start, endAngle: end, clockwise: false)
                path.addArc(center: center, radius: r * inner, startAngle: end, endAngle: start, clockwise: true)
                path.closeSubpath()
                let base: Color = multiplier == 1 ? (i % 2 == 0 ? Color(white: 0.16) : Color(white: 0.24)) : (i % 2 == 0 ? Theme.negative.opacity(0.55) : Theme.positive.opacity(0.45))
                context.fill(path, with: .color(highlight ? Theme.brand : base))
            }
        }
        let outerBull = Path(ellipseIn: CGRect(x: center.x - r * 0.12, y: center.y - r * 0.12, width: r * 0.24, height: r * 0.24))
        let innerBull = Path(ellipseIn: CGRect(x: center.x - r * 0.05, y: center.y - r * 0.05, width: r * 0.1, height: r * 0.1))
        if highlight {
            if darts.contains(where: { $0.segment == 25 && $0.multiplier == 1 }) { context.fill(outerBull, with: .color(Theme.brand)) }
            if darts.contains(where: { $0.segment == 25 && $0.multiplier == 2 }) { context.fill(innerBull, with: .color(Theme.brand)) }
        } else {
            context.fill(outerBull, with: .color(Theme.positive.opacity(0.5)))
            context.fill(innerBull, with: .color(Theme.negative.opacity(0.7)))
        }
    }
}

// MARK: - Statistiky a události

/// Sdílené statistiky hráče (spočítal server): průměr jako hlavní číslo, poměr výher a dlaždice.
struct SocialChatStatsCard: View {
    let share: SocialStatsShare

    private var stats: SocialStatsSummary { share.stats }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            header
            if stats.matches == 0 {
                VStack(spacing: 6) {
                    Image(systemName: "chart.bar.xaxis")
                        .font(.system(size: 22, weight: .semibold))
                        .foregroundStyle(Theme.sky.opacity(0.7))
                    Text("Za toto období žádný dohraný X01 zápas.")
                        .font(.footnote)
                        .foregroundStyle(.white.opacity(0.7))
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
            } else {
                hero
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                    tile("bolt.fill", Theme.brand, SocialBattleFormat.decimal(stats.first9Average), "First 9")
                    tile("flame.fill", Theme.negative, "\(stats.scores180)", "Náhozů 180")
                    tile("scope", Theme.positive, stats.bestCheckout.map(String.init) ?? "–", "Max checkout")
                    tile("percent", Theme.sky, stats.checkoutPercent.map { "\(SocialBattleFormat.decimal($0)) %" } ?? "–", "Úspěšnost CO")
                }
                HStack(spacing: 5) {
                    Image(systemName: "checkmark.seal.fill").foregroundStyle(Theme.sky)
                    Text("\(stats.matches) zápasů · ověřeno serverem")
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(.white.opacity(0.45))
            }
        }
        .smartCard(tint: Theme.sky)
    }

    private var header: some View {
        HStack(spacing: 10) {
            SocialAvatar(author: share.player, size: 38)
                .padding(2)
                .overlay(Circle().strokeBorder(Theme.sky.opacity(0.6), lineWidth: 1.5))
            VStack(alignment: .leading, spacing: 1) {
                Text("STATISTIKY")
                    .font(.system(size: 10, weight: .heavy))
                    .tracking(1.2)
                    .foregroundStyle(Theme.sky)
                Text(share.player.displayName)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
            }
            Spacer(minLength: 4)
            Text(share.period.title)
                .font(.caption2.weight(.bold))
                .foregroundStyle(.white.opacity(0.85))
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Theme.sky.opacity(0.18), in: Capsule())
                .fixedSize()
        }
    }

    /// Průměr velkým číslem a kroužek s poměrem výher.
    private var hero: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 0) {
                Text("PRŮMĚR")
                    .font(.system(size: 10, weight: .heavy))
                    .tracking(1)
                    .foregroundStyle(.white.opacity(0.5))
                Text(SocialBattleFormat.decimal(stats.average))
                    .font(.system(size: 38, weight: .heavy, design: .rounded).monospacedDigit())
                    .foregroundStyle(LinearGradient(colors: [.white, Theme.sky], startPoint: .top, endPoint: .bottom))
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                Text("\(stats.wins) V · \(stats.losses) P")
                    .font(.caption.weight(.bold).monospacedDigit())
                    .foregroundStyle(.white.opacity(0.6))
                if let best = stats.bestLegDarts {
                    Text("Nejkratší leg \(best) šipek")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.45))
                        .padding(.top, 2)
                }
            }
            Spacer(minLength: 4)
            winRing
        }
        .padding(12)
        .background(
            LinearGradient(colors: [Theme.sky.opacity(0.18), .white.opacity(0.03)], startPoint: .topLeading, endPoint: .bottomTrailing),
            in: RoundedRectangle(cornerRadius: 16, style: .continuous)
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Průměr \(SocialBattleFormat.decimal(stats.average)), \(stats.wins) výher, \(stats.losses) proher")
    }

    private var winRing: some View {
        let rate = (stats.winRate ?? 0) / 100
        return ZStack {
            Circle().stroke(.white.opacity(0.1), lineWidth: 7)
            Circle()
                .trim(from: 0, to: max(0.001, min(1, rate)))
                .stroke(Theme.positive, style: StrokeStyle(lineWidth: 7, lineCap: .round))
                .rotationEffect(.degrees(-90))
            VStack(spacing: -1) {
                Text(stats.winRate.map { "\(Int($0.rounded()))" } ?? "–")
                    .font(.system(size: 17, weight: .heavy, design: .rounded).monospacedDigit())
                    .foregroundStyle(.white)
                Text("% výher")
                    .font(.system(size: 8, weight: .bold))
                    .foregroundStyle(.white.opacity(0.5))
            }
        }
        .frame(width: 64, height: 64)
    }

    private func tile(_ icon: String, _ color: Color, _ value: String, _ title: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(color)
                .frame(width: 24, height: 24)
                .background(color.opacity(0.15), in: RoundedRectangle(cornerRadius: 7, style: .continuous))
            VStack(alignment: .leading, spacing: 0) {
                Text(value)
                    .font(.system(size: 15, weight: .heavy, design: .rounded).monospacedDigit())
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text(title)
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.5))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            Spacer(minLength: 0)
        }
        .padding(8)
        .background(.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

/// Událost skupiny (přejmenování, členové, fotka, liga…): samostatný řádek uprostřed chatu s odstupem,
/// ikonou nebo profilovkou toho, kdo ji způsobil, zvýrazněným jménem a časem.
struct SocialChatEventRow: View {
    let event: SocialChatEvent
    var date: Date?

    var body: some View {
        VStack(spacing: 8) {
            HStack(spacing: 12) {
                line(leading: true)
                badge
                line(leading: false)
            }
            Text(attributed)
                .font(.footnote)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            if let date {
                Text(date.formatted(date: .omitted, time: .shortened))
                    .font(.system(size: 10, weight: .semibold).monospacedDigit())
                    .foregroundStyle(.white.opacity(0.3))
            }
        }
        .padding(.horizontal, 28)
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(event.text)
    }

    private var style: (icon: String, color: Color) { Self.style(event) }

    @ViewBuilder
    private var badge: some View {
        if let actor = event.actor, !actor.publicId.isEmpty {
            SocialAvatar(author: actor, size: 34)
                .overlay(Circle().strokeBorder(style.color.opacity(0.7), lineWidth: 1.5))
                .overlay(alignment: .bottomTrailing) {
                    Image(systemName: style.icon)
                        .font(.system(size: 8, weight: .heavy))
                        .foregroundStyle(.black)
                        .frame(width: 17, height: 17)
                        .background(style.color, in: Circle())
                        .overlay(Circle().strokeBorder(Color.black.opacity(0.6), lineWidth: 1.5))
                        .offset(x: 4, y: 3)
                }
        } else {
            Image(systemName: style.icon)
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(style.color)
                .frame(width: 34, height: 34)
                .background(style.color.opacity(0.15), in: Circle())
                .overlay(Circle().strokeBorder(style.color.opacity(0.35), lineWidth: 1))
        }
    }

    private func line(leading: Bool) -> some View {
        Rectangle()
            .fill(LinearGradient(colors: [style.color.opacity(0), style.color.opacity(0.35)],
                                 startPoint: leading ? .leading : .trailing, endPoint: leading ? .trailing : .leading))
            .frame(height: 1)
            .frame(maxWidth: 90)
    }

    /// Jméno autora a text v uvozovkách tučně, zbytek tlumeně.
    private var attributed: AttributedString {
        var result = AttributedString(event.text)
        result.foregroundColor = .white.opacity(0.62)
        if let actor = event.actor, !actor.displayName.isEmpty, let range = result.range(of: actor.displayName), range.lowerBound == result.startIndex {
            result[range].foregroundColor = .white
            result[range].font = .footnote.weight(.bold)
        }
        var search = result.startIndex
        while let open = result[search...].range(of: "„"), let close = result[open.upperBound...].range(of: "“") {
            let quoted = open.lowerBound..<close.upperBound
            result[quoted].foregroundColor = .white
            result[quoted].font = .footnote.weight(.semibold)
            search = close.upperBound
        }
        return result
    }

    /// Ikona a barva podle druhu události.
    static func style(_ event: SocialChatEvent) -> (icon: String, color: Color) {
        let icon = event.icon ?? "info.circle"
        switch event.type {
        case "group_created": return ("person.3.fill", Theme.brand)
        case "member_added": return ("person.badge.plus", Theme.positive)
        case "member_removed": return ("person.badge.minus", Theme.negative)
        case "member_left": return ("figure.walk", Color(red: 1, green: 0.55, blue: 0.25))
        case "renamed": return ("pencil", Theme.sky)
        case "avatar": return ("photo.fill", Theme.quiz)
        case "league_started": return ("trophy.fill", Theme.brand)
        case "league_cancelled": return ("xmark", Theme.negative)
        case "streak_milestone": return ("flame.fill", Color(red: 1, green: 0.55, blue: 0.25))
        default: return (icon, .white.opacity(0.7))
        }
    }
}
