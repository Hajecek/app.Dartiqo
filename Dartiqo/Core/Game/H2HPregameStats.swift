import Foundation

/// Jak ukázat hodnotu v řádku srovnání.
public enum H2HValueFormat: Equatable {
    case decimal, percent, integer, perLeg
}

public enum H2HBetter: Equatable {
    case mine, theirs
}

/// Jeden řádek srovnání: tvoje hodnota proti soupeřově. Vyšší vyhrává.
public struct H2HCompareRow: Identifiable, Equatable {
    public enum Kind: String {
        case average, first9, checkout, oneEighties, oneEightiesPerLeg
    }

    public var kind: Kind
    public var title: String
    public var mine: Double?
    public var theirs: Double?
    public var format: H2HValueFormat

    public var id: String { kind.rawValue }

    /// Nil při rovnosti nebo když jedna strana chybí.
    public var better: H2HBetter? {
        guard let mine, let theirs, abs(mine - theirs) > 0.0001 else { return nil }
        return mine > theirs ? .mine : .theirs
    }
}

/// Data grafu na obrazovce před zápasem.
public struct H2HChart: Equatable {
    public enum Kind: Equatable {
        /// Průměr obou stran v každém vzájemném X01 zápase.
        case averages
        /// Kumulativní výhry obou stran, když spolu nehrajete X01.
        case record
        /// Tvůj průměr v posledních zápasech před prvním vzájemným.
        case form
    }

    public var kind: Kind
    public var mine: [Double]
    public var theirs: [Double]
    public var outcomes: [H2HOutcome]
    /// Úroveň bota u `.form`.
    public var reference: Double?
}

/// Čísla pro obrazovku před zápasem.
public struct H2HPregameStats: Equatable {
    public var isDebut: Bool
    /// Podíl tvých výher z rozhodnutých zápasů. Nil bez rozhodnutého zápasu.
    public var winShare: Double?
    public var rows: [H2HCompareRow]
    public var chart: H2HChart?
    /// Reference minus průměr tvé formy. Kladné číslo znamená, kolik chybí.
    public var gapToReference: Double?

    static let formLength = 10
    /// Víc bodů se do grafu nevejde, kroužky výsledků by se slily.
    static let chartLength = 12

    public static func make(series: HeadToHead, me: UUID, allMatches: [Match]) -> H2HPregameStats {
        series.played == 0
            ? debut(series: series, me: me, allMatches: allMatches)
            : rivalry(series: series, me: me)
    }

    // MARK: Odehraná série

    private static func rivalry(series: HeadToHead, me: UUID) -> H2HPregameStats {
        let mine = series.side(me: me, mine: true)
        let theirs = series.side(me: me, mine: false)
        let playsX01 = series.matches.contains { $0.config.mode == .x01 }

        var rows: [H2HCompareRow] = [
            H2HCompareRow(kind: .average, title: "PRŮMĚR", mine: mine.average, theirs: theirs.average, format: .decimal),
            H2HCompareRow(kind: .first9, title: "PRVNÍCH 9", mine: mine.first9, theirs: theirs.first9, format: .decimal),
            H2HCompareRow(
                kind: .checkout,
                title: "CHECKOUT",
                mine: mine.checkout.percentage,
                theirs: theirs.checkout.percentage,
                format: .percent
            )
        ]
        // Řádek 180 jen když někdo opravdu házel šipky, jinak by ukazoval prázdné 0 : 0.
        if playsX01 && (mine.average != nil || theirs.average != nil) {
            rows.append(H2HCompareRow(
                kind: .oneEighties,
                title: "180",
                mine: Double(mine.oneEighties),
                theirs: Double(theirs.oneEighties),
                format: .integer
            ))
        }
        rows.removeAll { $0.mine == nil && $0.theirs == nil }

        let decided = series.myWins + series.theirWins
        return H2HPregameStats(
            isDebut: false,
            winShare: decided > 0 ? series.myWinRate : nil,
            rows: rows,
            chart: rivalryChart(series: series, me: me),
            gapToReference: nil
        )
    }

    private static func rivalryChart(series: HeadToHead, me: UUID) -> H2HChart? {
        let averages = Array(series.matchAverages(me: me).suffix(chartLength))
        if averages.count >= 2 {
            return H2HChart(
                kind: .averages,
                mine: averages.map(\.mine),
                theirs: averages.map(\.theirs),
                outcomes: averages.map(\.outcome),
                reference: nil
            )
        }
        guard series.played >= 2 else { return nil }
        let points = series.formPoints(me: me).suffix(chartLength)
        return H2HChart(
            kind: .record,
            mine: points.map { Double($0.myWins) },
            theirs: points.map { Double($0.theirWins) },
            outcomes: Array(series.outcomesChronological(me: me).suffix(chartLength)),
            reference: nil
        )
    }

    // MARK: První vzájemný zápas

    private static func debut(series: HeadToHead, me: UUID, allMatches: [Match]) -> H2HPregameStats {
        let form = recentX01(allMatches, me: me)
        let averages = form.compactMap { match -> Double? in
            guard let index = match.players.firstIndex(where: { $0.id == me }) else { return nil }
            return HeadToHead.average(of: match, player: index)
        }
        guard !averages.isEmpty else {
            return H2HPregameStats(isDebut: true, winShare: nil, rows: [], chart: nil, gapToReference: nil)
        }

        var checkout = CheckoutStats()
        var oneEighties = 0
        var legs = 0
        var points = 0
        var darts = 0
        for match in form {
            guard let index = match.players.firstIndex(where: { $0.id == me }) else { continue }
            checkout.merge(CheckoutStats.make(from: match, player: index))
            let visits = match.visits.filter { $0.player == index }
            oneEighties += visits.filter { !$0.bust && $0.credited == 180 }.count
            points += visits.reduce(0) { $0 + $1.credited }
            darts += visits.reduce(0) { $0 + $1.darts.count }
            // Stavy se po uzavření setu nulují, odehrané legy proto počítá podle návštěv.
            legs += Set(match.visits.map(\.leg)).count
        }
        let myAverage = darts > 0 ? Double(points) * 3 / Double(darts) : nil
        let bot = series.opponentBotLevel.map(BotLevel.get)

        let rows: [H2HCompareRow] = [
            H2HCompareRow(kind: .average, title: "PRŮMĚR", mine: myAverage, theirs: bot?.matchAverage, format: .decimal),
            H2HCompareRow(kind: .checkout, title: "CHECKOUT", mine: checkout.percentage, theirs: bot?.checkoutRate, format: .percent),
            H2HCompareRow(
                kind: .oneEightiesPerLeg,
                title: "180 / LEG",
                mine: legs > 0 ? Double(oneEighties) / Double(legs) : nil,
                theirs: bot?.oneEightiesPerLeg,
                format: .perLeg
            )
        ].filter { $0.mine != nil || $0.theirs != nil }

        let chart = averages.count >= 2
            ? H2HChart(kind: .form, mine: averages, theirs: [], outcomes: [], reference: bot?.matchAverage)
            : nil
        let gap: Double? = {
            guard let reference = bot?.matchAverage, let myAverage else { return nil }
            return reference - myAverage
        }()
        return H2HPregameStats(isDebut: true, winShare: nil, rows: rows, chart: chart, gapToReference: gap)
    }

    /// Posledních deset dokončených X01 zápasů s tvými hody, od nejstaršího.
    /// Zápasy bez uložených šipek (online, import) se přeskočí, průměr z nich nejde spočítat.
    private static func recentX01(_ all: [Match], me: UUID) -> [Match] {
        let mine = all.filter { match in
            guard match.finished, match.config.mode == .x01,
                  let index = match.players.firstIndex(where: { $0.id == me })
            else { return false }
            return HeadToHead.average(of: match, player: index) != nil
        }
        let sorted = mine.sorted { ($0.completedAt ?? $0.createdAt) < ($1.completedAt ?? $1.createdAt) }
        return Array(sorted.suffix(formLength))
    }
}
