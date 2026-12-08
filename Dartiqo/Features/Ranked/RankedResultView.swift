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
    /// Lišta bodů na obrazovce odchodu soupeře naběhne ze stavu před zápasem.
    @State private var appeared = false

    /// Hranice úrovně po zápase.
    private var afterLimit: Int? { change.after.promoteAt(change.divisionAfter) }

    private var moved: Bool { change.event == .promoted || change.event == .relegated }
    /// Výhra odchodem soupeře, která se nezapočítala (odešel před koncem prvního legu).
    private var voided: Bool { change.event == .void }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            RadialGradient(
                colors: [(voided ? Color.white.opacity(0.4) : change.after.style.mid).opacity(0.3), .clear],
                center: .init(x: 0.5, y: 0.3),
                startRadius: 10,
                endRadius: 420
            )
            .ignoresSafeArea()
            if opponentLeft && change.won {
                opponentLeftContent
            } else {
                standardContent
            }
        }
        .preferredColorScheme(.dark)
        .sensoryFeedback(change.event == .relegated || voided ? .warning : .success, trigger: true)
        .onAppear {
            withAnimation(.spring(duration: 0.7, bounce: 0.25).delay(0.15)) { appeared = true }
        }
    }

    // MARK: Soupeř odešel

    /// Vlastní obrazovka pro výhru odchodem soupeře: ikona odchodu, jasný verdikt a liga s body pod ním.
    private var opponentLeftContent: some View {
        let accent: Color = voided ? .white.opacity(0.75) : Theme.positive
        return VStack(spacing: 0) {
            Spacer(minLength: 16)
            ZStack {
                Circle()
                    .fill(accent.opacity(0.12))
                Circle()
                    .strokeBorder(accent.opacity(0.35), lineWidth: 1.5)
                Image(systemName: "figure.walk.departure")
                    .font(.system(size: 54, weight: .semibold))
                    .foregroundStyle(accent)
            }
            .frame(width: 132, height: 132)
            .scaleEffect(appeared ? 1 : 0.6)
            .opacity(appeared ? 1 : 0)
            .accessibilityHidden(true)

            Text(voided ? "SOUPEŘ ODEŠEL HNED NA ZAČÁTKU" : "SOUPEŘ ODEŠEL ZE ZÁPASU")
                .font(.system(size: 13, weight: .semibold))
                .kerning(1.4)
                .foregroundStyle(voided ? .white.opacity(0.5) : Theme.brand)
                .padding(.top, 28)
            Text(voided ? "Zápas se\nnezapočítal" : "Výhra\nkontumačně")
                .font(.system(size: 36, weight: .black).width(.expanded))
                .kerning(-1.2)
                .multilineTextAlignment(.center)
                .foregroundStyle(.white)
                .minimumScaleFactor(0.7)
                .padding(.top, 10)
            Text(voided
                 ? "Odešel dřív, než skončil první leg. Za takovou výhru body nejsou, soupeř o své body přišel."
                 : "Soupeř zápas opustil, výhra je tvoje. " + outcome)
                .font(.system(size: 15))
                .foregroundStyle(.white.opacity(0.55))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 28)
                .padding(.top, 10)

            leagueRow
                .padding(.horizontal, 20)
                .padding(.top, 28)

            if voided {
                Label("Výhra odchodem soupeře se počítá až po prvním dohraném legu, aby se body nedaly nahrávat.", systemImage: "lock.shield.fill")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.white.opacity(0.5))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(14)
                    .background(Color.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .padding(.horizontal, 20)
                    .padding(.top, 12)
            }

            Spacer(minLength: 20)
            closeButton
        }
        .frame(maxWidth: 520)
    }

    /// Liga po zápase: odznak, název, změna bodů a lišta, která naběhne ze stavu před zápasem.
    private var leagueRow: some View {
        let league = change.after
        let shown = appeared ? change.pointsAfter : (change.changedLeague ? 0 : change.pointsBefore)
        return HStack(spacing: 16) {
            RankedBadge(league: league, division: change.divisionAfter, size: 54)
                .frame(width: 74, height: 74)
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .firstTextBaseline) {
                    Text(change.afterTitle)
                        .font(.system(size: 20, weight: .heavy).width(.expanded))
                        .kerning(-0.4)
                        .foregroundStyle(league.style.gradient)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    Spacer(minLength: 8)
                    Text(shownDelta > 0 ? "+\(shownDelta)" : shownDelta == 0 ? "±0" : "\(shownDelta)")
                        .font(.system(size: 20, weight: .heavy).width(.expanded))
                        .monospacedDigit()
                        .foregroundStyle(shownDelta > 0 ? Theme.positive : shownDelta < 0 ? .red : .white.opacity(0.45))
                }
                RankedPointsBar(league: league, points: shown, promoteAt: league.promoteAt(change.divisionAfter), height: 10)
                Text(league.promoteAt(change.divisionAfter).map { "\(change.pointsAfter) / \($0) bodů" } ?? "\(change.pointsAfter) bodů")
                    .font(.system(size: 12, weight: .semibold))
                    .monospacedDigit()
                    .foregroundStyle(.white.opacity(0.45))
                breakdown
            }
        }
        .padding(18)
        .modifier(LobbyPanel())
        .accessibilityElement(children: .combine)
    }

    private var closeButton: some View {
        Button(action: onClose) {
            HStack(spacing: 10) {
                if opponentLeft && !forfeit { Image(systemName: "magnifyingglass") }
                Text(forfeit ? "Zpět domů" : opponentLeft ? "Hledat další zápas" : "Pokračovat")
            }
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

    // MARK: Běžný výsledek

    private var standardContent: some View {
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
                closeButton
            }
            .frame(maxWidth: 520)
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
        case .void: return "Zápas se nezapočítal"
        case nil: return change.afterTitle
        }
    }

    private var detail: String {
        let reason = forfeit ? "Odešel jsi ze zápasu, prohra se ti započítala. "
            : opponentLeft ? "Soupeř odešel ze zápasu, výhra je tvoje. " : ""
        return reason + outcome
    }

    private var outcome: String {
        switch change.event {
        case .promoted where change.changedLeague: return "Máš ochranu: další tři zápasy nemůžeš sestoupit."
        case .promoted: return "O úroveň výš. Další krok je \(nextTitle ?? "Legenda")."
        case .relegated: return "Začínáš na \(change.pointsAfter) bodech. Pár výher a jsi zpátky."
        case .shielded: return "Body klesly na nulu, ale po postupu do nové ligy ještě nesestupuješ."
        case .void: return "Soupeř odešel dřív, než skončil první leg. Za takovou výhru body nejsou."
        case nil:
            if change.after.isTop { return "Legenda nemá strop. Body rozhodují o pořadí nejlepších." }
            let left = max(0, (afterLimit ?? 0) - change.pointsAfter)
            return "Do postupu na \(nextTitle ?? "") ti chybí \(left) bodů."
        }
    }

    private var nextTitle: String? {
        let standing = RankedStanding(
            tier: change.tierAfter, division: change.divisionAfter, points: change.pointsAfter, promoteAt: afterLimit,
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
                Text(afterLimit.map { "/ \($0) bodů" } ?? "bodů")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.45))
                Spacer()
                Text(shownDelta > 0 ? "+\(shownDelta)" : "\(shownDelta)")
                    .font(.system(size: 22, weight: .heavy).width(.expanded))
                    .monospacedDigit()
                    .foregroundStyle(shownDelta > 0 ? Theme.positive : shownDelta < 0 ? .red : .white.opacity(0.45))
            }
            RankedPointsBar(league: change.after, points: change.pointsAfter, promoteAt: afterLimit, height: 14)
            breakdown
        }
        .padding(18)
        .modifier(LobbyPanel())
        .accessibilityElement(children: .combine)
    }

    // MARK: Rozpis bodů

    private var bonuses: [RankedBonus] { change.bonuses ?? [] }

    /// Za výsledek, za 180 a za zavírání. Bez bonusů se rozpis neukazuje.
    @ViewBuilder
    private var breakdown: some View {
        if let base = change.base, !bonuses.isEmpty, !voided {
            VStack(spacing: 10) {
                Rectangle()
                    .fill(Color.white.opacity(0.08))
                    .frame(height: 1)
                breakdownRow(symbol: change.won ? "trophy.fill" : "xmark.circle.fill",
                             title: change.won ? "Výhra" : "Prohra",
                             points: base)
                ForEach(bonuses, id: \.self) { bonus in
                    breakdownRow(symbol: bonus.symbol, title: bonus.title, points: bonus.points)
                }
                // Prohra vezme vždycky aspoň pár bodů, i když bonusy byly vyšší.
                let capped = change.delta - (base + bonuses.reduce(0) { $0 + $1.points })
                if capped != 0 {
                    breakdownRow(symbol: "lock.fill", title: "Prohra bere vždy aspoň \(-change.delta) b.", points: capped)
                }
            }
            .padding(.top, 4)
        }
    }

    private func breakdownRow(symbol: String, title: String, points: Int) -> some View {
        HStack(spacing: 10) {
            Image(systemName: symbol)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.white.opacity(0.45))
                .frame(width: 20)
            Text(title)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(.white.opacity(0.7))
            Spacer(minLength: 8)
            Text(points > 0 ? "+\(points)" : "\(points)")
                .font(.system(size: 15, weight: .heavy).width(.expanded))
                .monospacedDigit()
                .foregroundStyle(points > 0 ? Theme.positive : points < 0 ? .red : .white.opacity(0.45))
        }
    }
}

extension RankedBonus {
    var symbol: String {
        switch kind {
        case .oneEighty: return "flame.fill"
        case .checkout: return points > 0 ? "scope" : "exclamationmark.triangle.fill"
        }
    }

    private var percentText: String {
        (percent ?? 0).formatted(.number.precision(.fractionLength(0...1)))
    }

    /// Řádek rozpisu na obrazovce výsledku.
    var title: String {
        switch kind {
        case .oneEighty:
            let count = count ?? 1
            return count == 1 ? "180" : "\(count)× 180"
        case .checkout:
            return points > 0 ? "Zavírání \(percentText) %" : "Slabé zavírání \(percentText) %"
        }
    }

    /// Krátký štítek do historie zápasů.
    var shortTitle: String {
        switch kind {
        case .oneEighty:
            let count = count ?? 1
            return count == 1 ? "180" : "\(count)× 180"
        case .checkout:
            return "\(percentText) %"
        }
    }
}

/// Bonusy jednoho zápasu jako malé štítky s body.
struct RankedBonusChips: View {
    var bonuses: [RankedBonus]

    var body: some View {
        HStack(spacing: 6) {
            ForEach(bonuses, id: \.self) { bonus in
                let tint: Color = bonus.points > 0 ? Theme.positive : .red
                HStack(spacing: 4) {
                    Image(systemName: bonus.symbol)
                        .font(.system(size: 9, weight: .bold))
                    Text("\(bonus.shortTitle) \(bonus.points > 0 ? "+" : "")\(bonus.points)")
                        .font(.system(size: 11, weight: .bold))
                        .monospacedDigit()
                }
                .foregroundStyle(tint)
                .padding(.horizontal, 7)
                .padding(.vertical, 3)
                .background(tint.opacity(0.14), in: Capsule())
                .fixedSize()
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(bonuses.map { "\($0.title) \($0.points > 0 ? "plus" : "minus") \(abs($0.points))" }.joined(separator: ", "))
    }
}

#Preview("Soupeř odešel") {
    RankedResultView(
        change: RankedChange(delta: 25, event: nil, won: true, tierBefore: 0, divisionBefore: 3, pointsBefore: 0, tierAfter: 0, divisionAfter: 3, pointsAfter: 25),
        opponentLeft: true,
        onClose: {}
    )
}

#Preview("Soupeř odešel hned") {
    RankedResultView(
        change: RankedChange(delta: 0, event: .void, won: true, tierBefore: 0, divisionBefore: 3, pointsBefore: 25, tierAfter: 0, divisionAfter: 3, pointsAfter: 25),
        opponentLeft: true,
        onClose: {}
    )
}

#Preview("Postup") {
    RankedResultView(
        change: RankedChange(delta: 30, event: .promoted, won: true, tierBefore: 2, divisionBefore: 1, pointsBefore: 85, tierAfter: 3, divisionAfter: 3, pointsAfter: 15),
        onClose: {}
    )
}

#Preview("Výhra s bonusy") {
    RankedResultView(
        change: RankedChange(
            delta: 31, event: nil, won: true, tierBefore: 0, divisionBefore: 3, pointsBefore: 25, tierAfter: 0, divisionAfter: 3, pointsAfter: 56,
            base: 25,
            bonuses: [RankedBonus(kind: .oneEighty, points: 4, count: 2), RankedBonus(kind: .checkout, points: -3, percent: 16.7)]
        ),
        onClose: {}
    )
}

#Preview("Prohra s bonusy") {
    RankedResultView(
        change: RankedChange(
            delta: -2, event: nil, won: false, tierBefore: 0, divisionBefore: 3, pointsBefore: 25, tierAfter: 0, divisionAfter: 3, pointsAfter: 23,
            base: -10,
            bonuses: [RankedBonus(kind: .oneEighty, points: 6, count: 3), RankedBonus(kind: .checkout, points: 4, percent: 50)]
        ),
        onClose: {}
    )
}
