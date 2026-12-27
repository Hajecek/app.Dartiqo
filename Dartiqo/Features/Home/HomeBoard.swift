import SwiftUI

/// Jak jsou karty na Domů poskládané. Rozhoduje velikost okna, ne typ zařízení.
nonisolated enum HomeArrangement: Equatable {
    /// Jeden sloupec: telefon a úzké okno.
    case phone
    /// Dvě poloviny: iPad na výšku.
    case tall
    /// Velké Hrát a kolem něj zbytek: iPad na šířku.
    case wide

    /// Kolik posledních her se vejde vedle ostatních karet.
    var recentGames: Int {
        switch self {
        case .phone: 3
        case .tall: 4
        case .wide: 2
        }
    }
}

/// Karty na Domů. V každém rozvržení jsou to pořád tytéž, mění se jen jejich místo.
enum HomeItem: CaseIterable {
    case greeting, average
    case ranked, local, career
    case activity
    case recentTitle, recent
    case moreTitle, training, challenge, streak, online, careerMode, tournaments, fantasy
}

/// Rozvržení Domů. Karty zůstávají při změně velikosti okna stejné, takže nezavřou obrazovku, kterou otevřely.
struct HomeBoard: Layout {
    var arrangement: HomeArrangement
    /// Výška, do které se má obsah vejít bez posouvání. Co v ní zbude, dostane karta Hrát lokálně.
    var viewport: CGFloat

    static let widest: CGFloat = 1360
    static let gap: CGFloat = 16
    static let margin: CGFloat = 20
    /// Karta Hrát lokálně na velkém okně.
    static let playHeight: ClosedRange<CGFloat> = 220...380

    struct Plan {
        var frames: [HomeItem: CGRect] = [:]
        var height: CGFloat = 0
        /// Karty, které mají vyplnit celou výšku svého místa.
        var filled: Set<HomeItem> = []
    }

    /// Místa karet. `height` vrátí výšku, kterou karta potřebuje při dané šířce, `items` karty, které na obrazovce jsou.
    static func plan(
        _ arrangement: HomeArrangement, width: CGFloat, viewport: CGFloat, items: Set<HomeItem>,
        height: (HomeItem, CGFloat) -> CGFloat
    ) -> Plan {
        switch arrangement {
        case .phone: phone(width: width, items: items, height: height)
        case .tall, .wide: large(arrangement, width: width, viewport: viewport, items: items, height: height)
        }
    }

    private static func phone(width: CGFloat, items: Set<HomeItem>, height: (HomeItem, CGFloat) -> CGFloat) -> Plan {
        var plan = Plan()
        let content = max(0, min(width, 700) - 2 * margin)
        let left = (width - content) / 2
        var y: CGFloat = 0

        func add(_ item: HomeItem, after space: CGFloat) {
            guard items.contains(item) else { return }
            let h = height(item, content)
            plan.frames[item] = CGRect(x: left, y: y + space, width: content, height: h)
            y += space + h
        }
        func pair(_ first: HomeItem, _ second: HomeItem, after space: CGFloat) {
            let half = (content - 12) / 2
            let h = max(height(first, half), height(second, half))
            plan.frames[first] = CGRect(x: left, y: y + space, width: half, height: h)
            plan.frames[second] = CGRect(x: left + half + 12, y: y + space, width: half, height: h)
            plan.filled.formUnion([first, second])
            y += space + h
        }

        // Pozdrav jde přes celou šířku, vějíř čárek sahá až ke krajům.
        let greeting = height(.greeting, width)
        plan.frames[.greeting] = CGRect(x: 0, y: 0, width: width, height: greeting)
        y = greeting
        add(.average, after: 2)
        add(.ranked, after: 14)
        add(.local, after: 14)
        add(.career, after: 14)
        add(.activity, after: 34)
        add(.recentTitle, after: 34)
        add(.recent, after: 12)
        add(.moreTitle, after: 34)
        add(.training, after: 12)
        pair(.challenge, .streak, after: 12)
        pair(.online, .careerMode, after: 12)
        add(.tournaments, after: 12)
        add(.fantasy, after: 12)
        plan.height = y
        return plan
    }

    /// Velké okno stojí na dvanácti sloupcích, takže hrany karet v řadách nad sebou lícují.
    private static func large(
        _ arrangement: HomeArrangement, width: CGFloat, viewport: CGFloat, items: Set<HomeItem>,
        height: (HomeItem, CGFloat) -> CGFloat
    ) -> Plan {
        var plan = Plan()
        let content = max(0, min(width, widest) - 2 * margin)
        let left = (width - content) / 2
        let unit = (content - 11 * gap) / 12
        func span(_ columns: Int) -> CGFloat { unit * CGFloat(columns) + gap * CGFloat(columns - 1) }
        func need(_ item: HomeItem, _ columns: Int) -> CGFloat { height(item, span(columns)) }
        func put(_ item: HomeItem, _ column: Int, _ columns: Int, _ y: CGFloat, _ h: CGFloat) {
            plan.frames[item] = CGRect(x: left + CGFloat(column) * (unit + gap), y: y, width: span(columns), height: h)
            plan.filled.insert(item)
        }
        let wide = arrangement == .wide
        let half = 6

        let header = wide ? max(need(.greeting, 8), need(.average, 4)) : max(need(.greeting, half), need(.average, half))
        let career = items.contains(.career) ? need(.career, 12) : 0
        let tiles: [HomeItem] = [.training, .careerMode, .tournaments, .fantasy]
        let tile = tiles.map { need($0, wide ? 3 : half) }.max() ?? 0
        let side = max(need(.ranked, wide ? 4 : half), need(.online, wide ? 4 : half))

        // Spodní řada: aktivita, výzva se sérií a poslední hry končí ve stejné výšce.
        let bottom: CGFloat
        let small: CGFloat
        if wide {
            small = max(need(.challenge, 3), need(.streak, 3))
            bottom = max(need(.activity, 5), 2 * small + gap, need(.recent, 4))
        } else {
            small = max(need(.challenge, 3), need(.streak, 3))
            bottom = max(need(.activity, half) + gap + small, need(.recent, half))
        }

        // Hrát lokálně dostane, co ve výšce okna zbude.
        var fixed = header + gap + bottom + gap
        fixed += wide ? tile + gap : side + gap + 2 * (tile + gap)
        if career > 0 { fixed += career + gap }
        let least = wide ? max(playHeight.lowerBound, 2 * side + gap) : playHeight.lowerBound
        let play = max(least, min(playHeight.upperBound, (viewport - fixed).rounded(.down)))

        var y: CGFloat = 0
        put(.greeting, 0, wide ? 8 : half, y, header)
        put(.average, wide ? 8 : half, wide ? 4 : half, y, header)
        y += header + gap
        if wide {
            put(.local, 0, 8, y, play)
            let each = (play - gap) / 2
            put(.ranked, 8, 4, y, each)
            put(.online, 8, 4, y + each + gap, each)
            y += play + gap
        } else {
            put(.local, 0, 12, y, play)
            y += play + gap
            put(.ranked, 0, half, y, side)
            put(.online, half, half, y, side)
            y += side + gap
        }
        if career > 0 {
            put(.career, 0, 12, y, career)
            y += career + gap
        }
        for (index, item) in tiles.enumerated() {
            let perRow = wide ? 4 : 2
            let columns = 12 / perRow
            put(item, index % perRow * columns, columns, y + CGFloat(index / perRow) * (tile + gap), tile)
        }
        y += CGFloat(wide ? 1 : 2) * (tile + gap)
        if wide {
            put(.activity, 0, 5, y, bottom)
            let each = (bottom - gap) / 2
            put(.challenge, 5, 3, y, each)
            put(.streak, 5, 3, y + each + gap, each)
            put(.recent, 8, 4, y, bottom)
        } else {
            let activity = bottom - small - gap
            put(.activity, 0, half, y, activity)
            put(.challenge, 0, 3, y + activity + gap, small)
            put(.streak, 3, 3, y + activity + gap, small)
            put(.recent, half, half, y, bottom)
        }
        plan.height = y + bottom
        return plan
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width.flatMap { $0.isFinite ? $0 : nil } ?? 402
        return CGSize(width: width, height: plan(width: width, subviews: subviews).height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let plan = plan(width: bounds.width, subviews: subviews)
        for view in subviews {
            guard let item = view[HomeItemKey.self], let frame = plan.frames[item] else { continue }
            view.place(
                at: CGPoint(x: bounds.minX + frame.minX, y: bounds.minY + frame.minY),
                proposal: ProposedViewSize(width: frame.width, height: plan.filled.contains(item) ? frame.height : nil)
            )
        }
    }

    private func plan(width: CGFloat, subviews: Subviews) -> Plan {
        var views: [HomeItem: LayoutSubview] = [:]
        for view in subviews { if let item = view[HomeItemKey.self] { views[item] = view } }
        return Self.plan(arrangement, width: width, viewport: viewport, items: Set(views.keys)) { item, width in
            views[item]?.sizeThatFits(ProposedViewSize(width: width, height: nil)).height ?? 0
        }
    }
}

private struct HomeItemKey: LayoutValueKey {
    static let defaultValue: HomeItem? = nil
}

extension View {
    /// Která karta Domů to je. Místo jí určí `HomeBoard`.
    func homeItem(_ item: HomeItem) -> some View {
        layoutValue(key: HomeItemKey.self, value: item)
    }
}

extension EnvironmentValues {
    /// Domů je ve velkém okně: karty vyplní svoje místo a mají podobu pro iPad.
    @Entry var homeLarge = false
}

/// Rozvržení a výška, kterou má Domů k dispozici. Telefon má vždycky stejnou hodnotu.
nonisolated struct HomePage: Equatable {
    var arrangement = HomeArrangement.phone
    /// Volná výška pod horní lištou. Na telefonu se nepoužívá.
    var height: CGFloat = 0

    /// Místo pod poslední kartou.
    var bottom: CGFloat { arrangement == .phone ? 40 : 20 }

    init() {}

    init(size: CGSize, tall: Bool) {
        arrangement = WideLayout.home(width: size.width, tall: tall)
        if arrangement != .phone { height = max(0, size.height - bottom).rounded(.down) }
    }
}
