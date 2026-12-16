import SwiftUI

// MARK: - Watch Together

/// Sdílený zápas: živé skóre od poskytovatele, tipy na vítěze a výsledek tipování.
/// Živý zápas se obnovuje, dokud je karta vidět (podle `refreshSeconds` ze serveru).
struct SocialChatWatchCard: View {
    let watch: SocialWatch
    var busy = false
    var onAction: (SocialChatCardAction) -> Void
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 6) {
                Image(systemName: "tv.fill")
                    .foregroundStyle(Theme.brand)
                Text("SLEDUJEME SPOLU")
                    .font(.caption.weight(.heavy))
                    .tracking(1.2)
                    .foregroundStyle(.white.opacity(0.7))
                Spacer()
                statusPill
            }
            if let match = watch.match {
                VStack(alignment: .leading, spacing: 2) {
                    Text(match.tournament)
                        .font(.caption.weight(.bold))
                        .foregroundStyle(Theme.brand)
                    Text(match.title)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.6))
                }
                scoreboard(match)
                if !match.stats.isEmpty {
                    VStack(spacing: 4) {
                        ForEach(match.stats) { stat in
                            HStack {
                                Text(Self.number(stat.home)).frame(width: 60, alignment: .leading)
                                Text(stat.label).frame(maxWidth: .infinity)
                                    .foregroundStyle(.white.opacity(0.45))
                                Text(Self.number(stat.away)).frame(width: 60, alignment: .trailing)
                            }
                            .font(.caption.weight(.semibold).monospacedDigit())
                            .foregroundStyle(.white.opacity(0.8))
                        }
                    }
                }
                if match.status == "scheduled", let at = SocialBattleFormat.date(match.startsAt) {
                    Label("Začátek " + SocialBattleFormat.when(at).lowercasedFirst, systemImage: "calendar")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.6))
                }
                if let url = match.detailUrl.flatMap(URL.init(string:)) {
                    Link(destination: url) {
                        Label("Detail zápasu", systemImage: "arrow.up.right.square")
                            .font(.footnote.weight(.semibold))
                    }
                    .tint(Theme.brand)
                }
            } else {
                Text("\(watch.homeName) vs \(watch.awayName)")
                    .font(.headline)
                    .foregroundStyle(.white)
                Text("Živá data teď nejsou k dispozici.")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.55))
            }
            voting
        }
        .smartCard()
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Sledujeme spolu: \(watch.homeName) proti \(watch.awayName)")
        // Živé skóre: obnova jen u běžícího zápasu a v popředí.
        .task(id: "\(watch.refreshSeconds ?? 0)-\(scenePhase == .active)") {
            guard let seconds = watch.refreshSeconds, scenePhase == .active else { return }
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(seconds))
                guard !Task.isCancelled else { break }
                onAction(.refreshWatch(watch.watchId))
            }
        }
    }

    private var statusPill: some View {
        let live = watch.status == "live"
        return HStack(spacing: 4) {
            if live {
                Circle().fill(.red).frame(width: 6, height: 6)
            }
            Text(Self.statusText(watch.status))
        }
        .font(.caption2.weight(.bold))
        .foregroundStyle(.white)
        .padding(.horizontal, 8)
        .padding(.vertical, 3)
        .background(live ? AnyShapeStyle(Color.red.opacity(0.35)) : AnyShapeStyle(.white.opacity(0.15)), in: Capsule())
    }

    private func scoreboard(_ match: SocialWatchMatch) -> some View {
        let sets = (match.format?.setsToWin ?? 1) > 1
        return HStack(alignment: .center, spacing: 8) {
            side(match.home, winner: watch.winner == "home", alignment: .leading)
            Spacer(minLength: 2)
            VStack(spacing: 2) {
                // Skóre má přednost před jmény (jména se zkrátí, číslo ne).
                HStack(spacing: 6) {
                    Text(sets ? "\(match.home.sets)" : "\(match.home.legs)")
                    Text(":").foregroundStyle(.white.opacity(0.4))
                    Text(sets ? "\(match.away.sets)" : "\(match.away.legs)")
                }
                .font(.system(size: 26, weight: .heavy, design: .rounded).monospacedDigit())
                .foregroundStyle(.white)
                .fixedSize()
                Text(sets ? "sety" : "legy")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.45))
            }
            .layoutPriority(1)
            Spacer(minLength: 2)
            side(match.away, winner: watch.winner == "away", alignment: .trailing)
        }
    }

    private func side(_ side: SocialWatchSide, winner: Bool, alignment: HorizontalAlignment) -> some View {
        VStack(alignment: alignment, spacing: 3) {
            SocialAvatar(author: side.author, size: 40)
                .overlay(alignment: .topTrailing) {
                    if winner {
                        Image(systemName: "crown.fill").font(.caption2).foregroundStyle(Theme.brand).offset(x: 3, y: -5)
                    }
                }
            Text(side.name)
                .font(.caption.weight(.bold))
                .foregroundStyle(.white)
                .lineLimit(1)
            if let score = side.score, watch.status == "live" {
                Text("zbývá \(score)")
                    .font(.caption2.weight(.semibold).monospacedDigit())
                    .foregroundStyle(Theme.brand)
            }
        }
        .frame(maxWidth: 96, alignment: alignment == .leading ? .leading : .trailing)
    }

    @ViewBuilder
    private var voting: some View {
        let total = max(watch.votes.total, 1)
        VStack(alignment: .leading, spacing: 8) {
            Text(watch.canVote ? "Kdo vyhraje?" : "Tipy")
                .font(.caption.weight(.bold))
                .foregroundStyle(.white.opacity(0.6))
            HStack(spacing: 8) {
                voteButton("home", name: watch.homeName, count: watch.votes.home, total: total)
                voteButton("away", name: watch.awayName, count: watch.votes.away, total: total)
            }
            if let correct = watch.myVoteCorrect {
                Label(correct ? "Tipnul jsi správně!" : "Tentokrát to nevyšlo.",
                      systemImage: correct ? "checkmark.seal.fill" : "xmark.seal")
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(correct ? Theme.positive : .white.opacity(0.6))
            }
            if !watch.voters.isEmpty {
                HStack(spacing: -8) {
                    ForEach(watch.voters.prefix(8)) { voter in
                        SocialAvatar(author: voter.player, size: 22)
                            .overlay(Circle().strokeBorder(voter.pick == "home" ? Theme.brand : .white.opacity(0.6), lineWidth: 1.5))
                    }
                }
                .accessibilityHidden(true)
            }
        }
    }

    private func voteButton(_ pick: String, name: String, count: Int, total: Int) -> some View {
        let mine = watch.myVote == pick
        let share = Double(count) / Double(total)
        return Button {
            onAction(.vote(watch, pick))
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                Text(name)
                    .font(.caption.weight(.bold))
                    .lineLimit(1)
                Text(watch.votes.total == 0 ? "–" : "\(Int((share * 100).rounded())) % · \(count)")
                    .font(.caption2.weight(.semibold).monospacedDigit())
                    .opacity(0.75)
            }
            .foregroundStyle(mine ? .black : .white)
            .frame(maxWidth: .infinity, minHeight: 40, alignment: .leading)
            .padding(.horizontal, 10)
            .background(alignment: .leading) {
                GeometryReader { proxy in
                    ZStack(alignment: .leading) {
                        Capsule().fill(mine ? AnyShapeStyle(Theme.brand) : AnyShapeStyle(.white.opacity(0.1)))
                        if !mine, watch.votes.total > 0 {
                            Capsule().fill(.white.opacity(0.12)).frame(width: proxy.size.width * share)
                        }
                    }
                }
            }
            .contentShape(Capsule())
        }
        .buttonStyle(SocialTileStyle())
        .disabled(!watch.canVote || busy)
        .accessibilityLabel("\(name), \(count) tipů")
        .accessibilityAddTraits(mine ? .isSelected : [])
    }

    static func statusText(_ status: String) -> String {
        switch status {
        case "live": "ŽIVĚ"
        case "scheduled": "Brzy"
        case "finished": "Dohráno"
        default: "Bez dat"
        }
    }

    static func number(_ value: Double?) -> String {
        guard let value else { return "–" }
        return value.rounded() == value ? String(Int(value)) : value.formatted(.number.precision(.fractionLength(1)))
    }
}
