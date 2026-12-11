import SwiftUI

extension SocialChallenge {
    nonisolated enum Phase: Equatable { case upcoming, running, ended }

    /// Před začátkem, běží, skončila. Server může skončení potvrdit (`ended`) dřív než hodiny v appce.
    func phase(now: Date = .now) -> Phase {
        if ended || now >= endDate { return .ended }
        return now < startDate ? .upcoming : .running
    }

    /// Hodnota hráče: průměr na jedno desetinné místo, ostatní celé číslo, u `legDarts` „šipek“. Bez hodnoty „–“.
    func formatted(_ value: Double?) -> String {
        guard let value else { return "–" }
        let czech = Locale(identifier: "cs_CZ")
        if discipline == .average {
            return value.formatted(.number.precision(.fractionLength(1)).locale(czech))
        }
        let number = Int(value.rounded()).formatted(.number.locale(czech))
        return discipline == .legDarts ? "\(number) \(discipline.unit)" : number
    }

    /// Průběh k cíli (0…1). Jen u formátu Cíl: u součtů a maxima `hodnota / cíl`,
    /// u `legDarts` 1 při splnění (hodnota nejvýš cíl), jinak 0. Žebříček ukazatel nemá.
    var progress: Double? {
        guard format == .goal, let goal, goal > 0 else { return nil }
        guard let value = me?.value else { return 0 }
        if discipline == .legDarts { return value <= goal ? 1 : 0 }
        return min(max(value / goal, 0), 1)
    }

    /// Cíl větou, např. „Cíl: 10×“, „Cíl: nejvýš 18 šipek“.
    var goalText: String? {
        guard format == .goal, let goal else { return nil }
        switch discipline {
        case .legDarts: return "Cíl: nejvýš \(formatted(goal))"
        case .average, .checkout: return "Cíl: \(formatted(goal))"
        case .oneEighties: return "Cíl: \(formatted(goal))×"
        case .wins: return "Cíl: \(formatted(goal)) výher"
        }
    }
}

/// Texty výzvy na jednom místě.
enum SocialChallengeCopy {
    static let title = "Výzva"
    static let icon = "flag.checkered"
    static let join = "Zapojit se"
    static let joined = "Jsi ve výzvě"
    static let board = "Celý žebříček"
    static let leave = "Odejít z výzvy"
    static let note = "Počítají se zápasy nahrané na Dartiqo po zapojení."
    static let ended = "Skončila"
    static let winners = "Vítězové"
    static let noValue = "zatím bez výsledku"
    static let medals = ["🥇", "🥈", "🥉"]

    /// Medaile podle pořadí (1…3), jinak nic. Bezpečné i pro 0, záporné a chybějící pořadí.
    static func medal(_ rank: Int?) -> String? {
        guard let rank, (1...3).contains(rank) else { return nil }
        return medals[rank - 1]
    }

    /// „2 min“, „5 h“, „3 d“. Pod minutu „méně než minuta“.
    static func span(_ seconds: TimeInterval) -> String {
        if seconds < 60 { return "méně než minuta" }
        if seconds < 3600 { return "\(Int(seconds / 60)) min" }
        if seconds < 86_400 { return "\(Int(seconds / 3600)) h" }
        return "\(Int(seconds / 86_400)) d"
    }

    static func countdown(_ challenge: SocialChallenge, now: Date) -> String {
        switch challenge.phase(now: now) {
        case .upcoming: "Začíná za \(span(challenge.startDate.timeIntervalSince(now)))"
        case .running: "Končí za \(span(challenge.endDate.timeIntervalSince(now)))"
        case .ended: ended
        }
    }

    static func completed(_ count: Int) -> String {
        switch count {
        case 1: "1 hráč splnil"
        case 2...4: "\(count) hráči splnili"
        default: "\(count) hráčů splnilo"
        }
    }

    static func players(_ count: Int) -> String {
        switch count {
        case 1: "1 hráč"
        case 2...4: "\(count) hráči"
        default: "\(count) hráčů"
        }
    }

    /// Moje místo: „Ty: #3 · 61,4“, bez pořadí „Ty: zatím bez výsledku“.
    static func mine(_ challenge: SocialChallenge) -> String {
        guard let me = challenge.me, let rank = me.rank, me.value != nil else { return "Ty: \(noValue)" }
        return "Ty: #\(rank) · \(challenge.formatted(me.value))"
    }
}

/// Výzva v kartě příspěvku. Název výzvy je text příspěvku nad kartou. Výsledky počítá server ze zápasů.
struct SocialChallengeCard: View {
    let post: SocialPost
    let challenge: SocialChallenge
    /// Zapojení; skončí, až server odpoví. Vrací, jestli se zapojení povedlo.
    let onJoin: () async -> Bool
    let onShowBoard: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var sending = false
    @State private var success = 0
    @State private var failure = 0

    var body: some View {
        TimelineView(.periodic(from: .now, by: SocialDate.tick)) { context in
            content(now: context.date)
        }
        .sensoryFeedback(.success, trigger: success)
        .sensoryFeedback(.error, trigger: failure)
    }

    private func content(now: Date) -> some View {
        let phase = challenge.phase(now: now)
        return VStack(alignment: .leading, spacing: 12) {
            header(now: now)
            if let description = challenge.description, !description.isEmpty {
                Text(description)
                    .font(.system(size: 14))
                    .foregroundStyle(.white.opacity(0.75))
                    .fixedSize(horizontal: false, vertical: true)
            }
            if let goalText = challenge.goalText {
                Text(goalText)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(.white)
            }
            if challenge.format == .leaderboard {
                standings(phase: phase)
            } else {
                goalProgress(phase: phase)
            }
            footer(phase: phase)
            Text(SocialChallengeCopy.note)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.white.opacity(0.4))
                .fixedSize(horizontal: false, vertical: true)
        }
        .socialAttachmentFrame()
        .animation(reduceMotion ? nil : .easeOut(duration: 0.25), value: challenge.joined)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.35), value: challenge.progress)
    }

    // MARK: Hlavička

    private func header(now: Date) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Label(challenge.discipline.title, systemImage: challenge.discipline.symbol)
                .font(.system(size: 12, weight: .heavy))
                .kerning(0.6)
                .textCase(.uppercase)
                .foregroundStyle(Theme.challenge)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Spacer(minLength: 4)
            Text(SocialChallengeCopy.countdown(challenge, now: now))
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.white.opacity(0.55))
                .contentTransition(.numericText())
                .lineLimit(1)
        }
    }

    // MARK: Žebříček

    @ViewBuilder
    private func standings(phase: SocialChallenge.Phase) -> some View {
        let finished = phase == .ended
        VStack(alignment: .leading, spacing: 6) {
            if finished {
                Text(SocialChallengeCopy.winners)
                    .font(.system(size: 11, weight: .heavy))
                    .kerning(0.5)
                    .textCase(.uppercase)
                    .foregroundStyle(.white.opacity(0.5))
            }
            if challenge.top.isEmpty {
                Text(SocialChallengeCopy.players(challenge.participants))
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.white.opacity(0.55))
            }
            ForEach(challenge.top.prefix(3)) { entry in
                SocialChallengeRow(challenge: challenge, entry: entry, medal: finished ? SocialChallengeCopy.medal(entry.rank) : nil)
            }
            if challenge.joined {
                Text(SocialChallengeCopy.mine(challenge))
                    .font(.system(size: 13, weight: .bold).monospacedDigit())
                    .foregroundStyle(Theme.brand)
                    .padding(.top, 2)
            }
        }
    }

    // MARK: Cíl

    @ViewBuilder
    private func goalProgress(phase: SocialChallenge.Phase) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            if challenge.joined, let progress = challenge.progress {
                ProgressView(value: progress)
                    .tint(progress >= 1 ? Theme.positive : Theme.challenge)
                    .accessibilityLabel("Můj průběh")
                    .accessibilityValue(Text(progress, format: .percent.precision(.fractionLength(0))))
                Text("Ty: \(challenge.formatted(challenge.me?.value))\(progress >= 1 ? " · splněno" : "")")
                    .font(.system(size: 13, weight: .bold).monospacedDigit())
                    .foregroundStyle(progress >= 1 ? Theme.positive : Theme.brand)
            }
            Text(SocialChallengeCopy.completed(challenge.completed))
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(.white.opacity(0.6))
        }
    }

    // MARK: Patka

    @ViewBuilder
    private func footer(phase: SocialChallenge.Phase) -> some View {
        HStack(spacing: 10) {
            if phase != .ended {
                joinButton
            }
            if challenge.format == .leaderboard || phase == .ended {
                Button(action: onShowBoard) {
                    Text(SocialChallengeCopy.board)
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity, minHeight: 40)
                        .background(.white.opacity(0.1), in: Capsule())
                }
                .buttonStyle(SocialTileStyle())
            }
        }
    }

    @ViewBuilder
    private var joinButton: some View {
        if challenge.joined {
            Label(SocialChallengeCopy.joined, systemImage: "checkmark.circle.fill")
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(Theme.positive)
                .frame(maxWidth: .infinity, minHeight: 40)
                .background(Theme.positive.opacity(0.14), in: Capsule())
                .accessibilityElement(children: .combine)
        } else {
            Button {
                guard !sending else { return }
                sending = true
                Task {
                    if await onJoin() { success += 1 } else { failure += 1 }
                    sending = false
                }
            } label: {
                Text(SocialChallengeCopy.join)
                    .font(.system(size: 14, weight: .heavy))
                    .foregroundStyle(.black)
                    .frame(maxWidth: .infinity, minHeight: 40)
                    .background(Theme.brand, in: Capsule())
                    .opacity(sending ? 0.6 : 1)
            }
            .buttonStyle(SocialTileStyle())
        }
    }
}

/// Řádek žebříčku: pořadí (nebo medaile), hráč a hodnota. Klepnutí otevře profil, když ho řádek umí otevřít.
struct SocialChallengeRow: View {
    let challenge: SocialChallenge
    let entry: SocialChallenge.Entry
    var medal: String? = nil
    var onProfile: ((SocialAuthor) -> Void)? = nil

    var body: some View {
        if let onProfile {
            Button { onProfile(entry.author) } label: { row }
                .buttonStyle(.plain)
                .accessibilityAddTraits(.isButton)
        } else {
            row
        }
    }

    private var row: some View {
        HStack(spacing: 10) {
            Group {
                if let medal {
                    Text(medal).font(.system(size: 18))
                } else {
                    Text(entry.rank.map { "\($0)" } ?? "–")
                        .font(.system(size: 14, weight: .heavy).monospacedDigit())
                        .foregroundStyle(.white.opacity(0.6))
                }
            }
            .frame(width: 26)
            SocialAvatar(author: entry.author, size: 28)
            Text(entry.author.displayName)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(.white)
                .lineLimit(1)
            Spacer(minLength: 6)
            Text(challenge.formatted(entry.value))
                .font(.system(size: 14, weight: .bold).monospacedDigit())
                .foregroundStyle(entry.value == nil ? .white.opacity(0.4) : Theme.brand)
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            (medal != nil || entry.rank != nil ? "\(entry.rank ?? 0). místo, " : "")
                + entry.author.displayName + ", " + challenge.formatted(entry.value)
        )
    }
}

#Preview("Výzva") {
    let me = SocialAuthor(publicId: "u1", username: "michal", first: "Michal", last: "H.", photo: nil)
    let jana = SocialAuthor(publicId: "u2", username: "jana", first: "Jana", last: "Nováková", photo: nil)
    let petr = SocialAuthor(publicId: "u3", username: "petr", first: "Petr", last: "Svoboda", photo: nil)
    let top = [
        SocialChallenge.Entry(rank: 1, author: jana, value: 72.4, completedAt: nil),
        SocialChallenge.Entry(rank: 2, author: petr, value: 66, completedAt: nil),
        SocialChallenge.Entry(rank: 3, author: me, value: 61.4, completedAt: nil)
    ]
    func make(_ discipline: SocialChallenge.Discipline = .average, format: SocialChallenge.Format = .leaderboard, goal: Double? = nil,
              joined: Bool, ended: Bool = false, mine: SocialChallenge.Standing? = nil, top: [SocialChallenge.Entry] = [], completed: Int = 0) -> SocialChallenge {
        let now = Date.now
        return SocialChallenge(
            discipline: discipline, format: format, goal: goal, description: "Kdo to dá nejlíp za týden?",
            startsAt: SocialDate.iso(now.addingTimeInterval(ended ? -7 * 86_400 : -86_400)),
            endsAt: SocialDate.iso(now.addingTimeInterval(ended ? -3600 : 5 * 86_400)),
            ended: ended, participants: 8, completed: completed, joined: joined, me: mine, top: top
        )
    }
    func post(_ challenge: SocialChallenge) -> SocialPost {
        var post = SocialPost(id: "c", cursor: 1, kind: .challenge, body: "Týdenní výzva", createdAt: SocialDate.iso(.now), author: jana, mine: false,
                              hidden: false, likes: 0, comments: 0, liked: false)
        post.challenge = challenge
        return post
    }
    let cases: [SocialChallenge] = [
        make(joined: false, top: top),
        make(joined: true, mine: .init(value: 61.4, rank: 3, completedAt: nil), top: top),
        make(.oneEighties, format: .goal, goal: 10, joined: true, mine: .init(value: 4, rank: nil, completedAt: nil), completed: 2),
        make(.wins, format: .goal, goal: 5, joined: true, mine: .init(value: 6, rank: nil, completedAt: "2026-12-10T10:00:00Z"), completed: 3),
        make(.legDarts, joined: false, ended: true, top: [
            .init(rank: 1, author: petr, value: 15, completedAt: nil), .init(rank: 2, author: jana, value: 18, completedAt: nil),
            .init(rank: 3, author: me, value: 21, completedAt: nil)
        ])
    ]
    return ScrollView {
        VStack(spacing: 16) {
            ForEach(Array(cases.enumerated()), id: \.offset) { _, challenge in
                SocialChallengeCard(post: post(challenge), challenge: challenge, onJoin: { true }, onShowBoard: {})
            }
        }
        .padding()
    }
    .background(.black)
    .preferredColorScheme(.dark)
}
