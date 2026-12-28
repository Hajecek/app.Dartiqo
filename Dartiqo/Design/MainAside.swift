import SwiftUI

/// Podoba stránky podle velikosti okna.
nonisolated enum PageShape: Equatable, Sendable {
    /// Telefon nebo úzké okno: dnešní jeden sloupec.
    case phone
    /// iPad na výšku: větší karty, ale pořád pod sebou.
    case tall
    /// Velká část a vedle ní sloupec karet.
    case wide
}

/// Velká část a vedle ní sloupec menších karet (`aside()`). Mimo `wide` stojí všechno pod sebou v pořadí z kódu.
/// Pohledy jsou v každé podobě tytéž, takže změna okna nic nezavře ani nenačte znovu.
struct MainAside: Layout {
    nonisolated static let widest: CGFloat = 1360

    var wide: Bool
    /// Mezera mezi velkou částí a sloupcem.
    var gap: CGFloat = 16
    /// Mezera mezi kartami pod sebou.
    var spacing: CGFloat = 16
    /// Nejširší karty, když stojí pod sebou.
    var narrow: CGFloat = WideLayout.readable
    /// Sloupec karet stojí vlevo a velká část vpravo.
    var asideFirst = false

    nonisolated static func columns(width: CGFloat, gap: CGFloat) -> (main: CGFloat, aside: CGFloat) {
        let content = min(width, widest)
        let aside = min(420, max(320, (content * 0.34).rounded(.down)))
        return (max(0, content - gap - aside), aside)
    }

    private struct Slot {
        var origin: CGPoint
        var width: CGFloat
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width.flatMap { $0.isFinite ? $0 : nil } ?? 402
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
        // Bez karet vpravo by zůstal prázdný sloupec
        let split = wide && subviews.contains { $0[AsideKey.self] } && subviews.contains { !$0[AsideKey.self] }
        let columns = Self.columns(width: width, gap: gap)
        let single = min(width, narrow)
        let left = split ? (width - columns.main - gap - columns.aside) / 2 : (width - single) / 2
        var bottoms: [CGFloat] = [0, 0]
        var slots: [Slot] = []
        for view in subviews {
            let column = split && view[AsideKey.self] ? 1 : 0
            let place = split ? (column == 1 ? columns.aside : columns.main) : single
            // Kolik místa před sebou má druhý sloupec
            let shift = !split || (column == 1) == asideFirst ? 0 : (asideFirst ? columns.aside : columns.main) + gap
            let height = view.sizeThatFits(ProposedViewSize(width: place, height: nil)).height
            let y = bottoms[column] > 0 && height > 0 ? bottoms[column] + spacing : bottoms[column]
            slots.append(Slot(origin: CGPoint(x: left + shift, y: y), width: place))
            bottoms[column] = y + height
        }
        return (slots, bottoms.max() ?? 0)
    }
}

private nonisolated struct AsideKey: LayoutValueKey {
    static let defaultValue = false
}

extension View {
    /// Karta patří v širokém okně do vedlejšího sloupce.
    func aside(_ on: Bool = true) -> some View { layoutValue(key: AsideKey.self, value: on) }

    /// Sleduje velikost stránky a hlásí její podobu.
    func tracksPage(_ shape: Binding<PageShape>) -> some View { modifier(PageTracking(shape: shape)) }

    /// Seznam v čitelné šířce: řádky drží uprostřed, posouvat jde celou plochou. Na iPhonu nic nemění.
    @ViewBuilder
    func readableList() -> some View {
        if WideLayout.usesColumns { modifier(ReadableList()) } else { self }
    }
}

private struct PageTracking: ViewModifier {
    @Binding var shape: PageShape
    @Environment(\.verticalSizeClass) private var verticalSize

    func body(content: Content) -> some View {
        content.onGeometryChange(for: PageShape.self) { [tall = verticalSize != .compact] geo in
            WideLayout.page(width: geo.size.width, tall: tall && geo.size.height >= WideLayout.pageHeight)
        } action: {
            shape = $0
            PageShape.last = $0
        }
    }
}

private struct ReadableList: ViewModifier {
    /// `nil` nechá okraje, které seznam má sám.
    @State private var margin: CGFloat?

    func body(content: Content) -> some View {
        content
            .contentMargins(.horizontal, margin, for: .scrollContent)
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width in
                let side = ((width - WideLayout.readable) / 2).rounded(.down)
                margin = side > 20 ? side : nil
            }
    }
}

extension PageShape {
    /// Podoba, kterou měla stránka naposledy. Nová obrazovka s ní začne, ať na iPadu nejdřív neblikne podoba telefonu.
    @MainActor static var last: PageShape = {
        let window = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first?.windows.first
        guard let size = window?.bounds.size else { return .phone }
        return WideLayout.page(width: size.width, tall: size.height >= WideLayout.tallEnough)
    }()
}
