import SwiftUI

/// Výsledek ranked zápasu: kolik bodů přibylo nebo ubylo a jestli hráč postoupil nebo sestoupil.
/// Odznaky jsou statické. Při změně stupně stojí starý a nový vedle sebe.
struct RankedResultView: View {
    var change: RankedChange
    /// Prohra odchodem ze zápasu.
    var forfeit = false
    /// Soupeř zápas opustil a výhra připadla hráči.
    var opponentLeft = false
    var onClose: () -> Void

    private var moved: Bool { change.event == .promoted || change.event == .relegated }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            RadialGradient(
                colors: [change.after.style.mid.opacity(0.3), .clear],
                center: .init(x: 0.5, y: 0.3),
                startRadius: 10,
                endRadius: 420
            )
            .ignoresSafeArea()
            VStack(spacing: 22) {
                Spacer(minLength: 20)
                Text(change.won ? (opponentLeft ? "VÝHRA · SOUPEŘ ODEŠEL" : "VÝHRA V RANKEDU") : forfeit ? "PROHRA ODCHODEM ZE ZÁPASU" : "PROHRA V RANKEDU")
                    .font(.system(size: 13, weight: .semibold))
                    .kerning(1.4)
                    .foregroundStyle(change.won ? Theme.brand : forfeit ? .red : .white.opacity(0.5))
                badges
                VStack(spacing: 6) {
                    Text(headline)
                        .font(.system(size: 34, weight: .black).width(.expanded))
                        .kerning(-1)
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.white)
                        .minimumScaleFactor(0.7)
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
                    Text(forfeit ? "Zpět domů" : "Pokračovat")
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
        }
        .preferredColorScheme(.dark)
        .sensoryFeedback(change.event == .relegated ? .warning : .success, trigger: true)
    }

    @ViewBuilder
    private var badges: some View {
        if moved {
            HStack(spacing: 10) {
                RankedBadge(league: change.before, division: change.divisionBefore, size: 96)
                    .opacity(0.55)
                Image(systemName: "arrow.right")
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(change.event == .promoted ? Theme.brand : .red)
                RankedBadge(league: change.after, division: change.divisionAfter, size: 130)
            }
            .frame(height: 200)
        } else {
            RankedBadge(league: change.after, division: change.divisionAfter, size: 150)
                .frame(height: 220)
        }
    }

    private var headline: String {
        switch change.event {
        case .promoted: return change.changedLeague ? "Nová liga: \(change.afterTitle)" : "Postup na \(change.afterTitle)"
        case .relegated: return "Sestup na \(change.afterTitle)"
        case .shielded: return "Ochrana tě podržela"
        case nil: return change.afterTitle
        }
    }

    private var detail: String {
        let reason = forfeit ? "Odešel jsi ze zápasu, soupeř dostal výhru. "
            : opponentLeft ? "Soupeř odešel ze zápasu, výhra je tvoje. " : ""
        return reason + outcome
    }

    private var outcome: String {
        switch change.event {
        case .promoted where change.changedLeague: return "Máš ochranu: další tři zápasy nemůžeš sestoupit."
        case .promoted: return "O úroveň výš. Další krok je \(nextTitle ?? "Legenda")."
        case .relegated: return "Začínáš na \(change.pointsAfter) bodech. Pár výher a jsi zpátky."
        case .shielded: return "Body klesly na nulu, ale po postupu do nové ligy ještě nesestupuješ."
        case nil:
            if change.after.isTop { return "Legenda nemá strop. Body rozhodují o pořadí nejlepších." }
            let left = max(0, 100 - change.pointsAfter)
            return "Do postupu na \(nextTitle ?? "") ti chybí \(left) bodů."
        }
    }

    private var nextTitle: String? {
        let standing = RankedStanding(
            tier: change.tierAfter, division: change.divisionAfter, points: change.pointsAfter, promoteAt: 100,
            peakTier: change.tierAfter, peakDivision: change.divisionAfter, played: 0, wins: 0, losses: 0, streak: 0, shield: 0
        )
        return standing.next.map { RankedRank.title($0.league, $0.division) }
    }

    /// Kolik bodů opravdu přibylo nebo ubylo. Bez postupu a sestupu body neklesnou pod nulu,
    /// takže prohra na nule ukáže 0 místo celé ztráty, kterou hráč neměl odkud zaplatit.
    private var shownDelta: Int {
        change.event == nil ? change.pointsAfter - change.pointsBefore : change.delta
    }

    private var pointsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text("\(change.pointsAfter)")
                    .font(.system(size: 34, weight: .black).width(.expanded))
                    .monospacedDigit()
                    .foregroundStyle(.white)
                Text(change.after.isTop ? "bodů" : "/ 100 bodů")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.45))
                Spacer()
                Text(shownDelta > 0 ? "+\(shownDelta)" : "\(shownDelta)")
                    .font(.system(size: 22, weight: .heavy).width(.expanded))
                    .monospacedDigit()
                    .foregroundStyle(shownDelta > 0 ? Theme.positive : shownDelta < 0 ? .red : .white.opacity(0.45))
            }
            RankedPointsBar(league: change.after, points: change.pointsAfter, promoteAt: change.after.isTop ? nil : 100, height: 14)
        }
        .padding(18)
        .modifier(LobbyPanel())
        .accessibilityElement(children: .combine)
    }
}

#Preview("Postup") {
    RankedResultView(
        change: RankedChange(delta: 30, event: .promoted, won: true, tierBefore: 2, divisionBefore: 1, pointsBefore: 85, tierAfter: 3, divisionAfter: 3, pointsAfter: 15),
        onClose: {}
    )
}
