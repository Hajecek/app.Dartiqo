import SwiftUI

/// Karty vedle sebe, v řadě stejně vysoké. S jedním sloupcem stojí pod sebou bez mezer.
struct EvenGrid: Layout {
    var columns: Int
    /// Mezera mezi kartami. Pod sebou si ji karty drží samy.
    var gap: CGFloat = 12

    private struct Row {
        var y: CGFloat
        var height: CGFloat
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width.flatMap { $0.isFinite ? $0 : nil } ?? 402
        let last = rows(width: width, subviews: subviews).last
        return CGSize(width: width, height: last.map { $0.y + $0.height } ?? 0)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let rows = rows(width: bounds.width, subviews: subviews)
        let cell = cell(bounds.width)
        for (index, view) in subviews.enumerated() {
            let row = rows[index / columns]
            view.place(
                at: CGPoint(x: bounds.minX + CGFloat(index % columns) * (cell + gap), y: bounds.minY + row.y),
                proposal: ProposedViewSize(width: cell, height: columns > 1 ? row.height : nil)
            )
        }
    }

    private func cell(_ width: CGFloat) -> CGFloat {
        max(0, (width - CGFloat(columns - 1) * gap) / CGFloat(columns))
    }

    private func rows(width: CGFloat, subviews: Subviews) -> [Row] {
        let offer = ProposedViewSize(width: cell(width), height: nil)
        var out: [Row] = []
        for start in stride(from: 0, to: subviews.count, by: columns) {
            let height = subviews[start ..< min(start + columns, subviews.count)].map { $0.sizeThatFits(offer).height }.max() ?? 0
            let y = out.last.map { $0.y + $0.height + (columns > 1 ? gap : 0) } ?? 0
            out.append(Row(y: y, height: height))
        }
        return out
    }
}
