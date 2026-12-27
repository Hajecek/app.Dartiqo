import SwiftUI

/// Skupiny karet pod sebou, v širším okně vedle sebe ve sloupcích. Sloupce si bere z nabídnuté šířky,
/// takže nic nečeká na druhé kreslení, a pohledy zůstávají stejné: změna okna nic nenačítá znovu.
struct CardColumns: Layout {
    /// Kolik sloupců se vejde do dané šířky.
    var count: @Sendable (CGFloat) -> Int
    var margin: CGFloat = 0
    var gap: CGFloat = 20
    /// Mezera mezi skupinami pod sebou.
    var rowGap: CGFloat
    /// Největší šířka i s okraji pro jeden sloupec a pro víc sloupců.
    var single: CGFloat = .infinity
    var widest: CGFloat = .infinity

    private struct Slot {
        var origin: CGPoint
        var width: CGFloat
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? 402
        guard width.isFinite else { return CGSize(width: 402, height: arrange(width: 402, subviews: subviews).height) }
        return CGSize(width: width, height: arrange(width: width, subviews: subviews).height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for (slot, view) in zip(arrange(width: bounds.width, subviews: subviews).slots, subviews) {
            view.place(
                at: CGPoint(x: bounds.minX + slot.origin.x, y: bounds.minY + slot.origin.y),
                proposal: ProposedViewSize(width: slot.width, height: nil)
            )
        }
    }

    private func arrange(width: CGFloat, subviews: Subviews) -> (slots: [Slot], height: CGFloat) {
        let columns = max(1, count(width))
        let content = max(0, min(width, columns == 1 ? single : widest) - 2 * margin)
        let column = max(0, (content - CGFloat(columns - 1) * gap) / CGFloat(columns))
        let left = (width - content) / 2
        var bottoms = Array(repeating: CGFloat(0), count: columns)
        var slots = Array(repeating: Slot(origin: .zero, width: column), count: subviews.count)
        // Pod sebou jdou skupiny tak, jak jsou napsané. Ve sloupcích se rozdávají zleva doprava podle `columnOrder`.
        let order = columns == 1 ? Array(subviews.indices) : subviews.indices.sorted {
            (subviews[$0][ColumnOrder.self] ?? $0) < (subviews[$1][ColumnOrder.self] ?? $1)
        }
        for (turn, index) in order.enumerated() {
            let target = turn % columns
            let y = bottoms[target] > 0 ? bottoms[target] + rowGap : 0
            slots[index].origin = CGPoint(x: left + CGFloat(target) * (column + gap), y: y)
            bottoms[target] = y + subviews[index].sizeThatFits(ProposedViewSize(width: column, height: nil)).height
        }
        return (slots, bottoms.max() ?? 0)
    }
}

private struct ColumnOrder: LayoutValueKey {
    static let defaultValue: Int? = nil
}

extension View {
    /// Pořadí skupiny ve víc sloupcích `CardColumns`. V jednom sloupci platí pořadí v kódu.
    func columnOrder(_ order: Int) -> some View {
        layoutValue(key: ColumnOrder.self, value: order)
    }
}

/// Stránka uprostřed okna. Největší šířku si určí podle nabídnuté šířky, takže nebliká při otevření.
struct CenteredPage: Layout {
    var limit: @Sendable (CGFloat) -> CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width.flatMap { $0.isFinite ? $0 : nil } ?? 402
        let content = ProposedViewSize(width: min(width, limit(width)), height: nil)
        return CGSize(width: width, height: subviews.map { $0.sizeThatFits(content).height }.max() ?? 0)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let content = ProposedViewSize(width: min(bounds.width, limit(bounds.width)), height: nil)
        for view in subviews {
            view.place(at: CGPoint(x: bounds.midX, y: bounds.minY), anchor: .top, proposal: content)
        }
    }
}
