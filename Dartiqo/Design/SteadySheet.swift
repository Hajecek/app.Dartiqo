import SwiftUI

/// Okna otevřená ze seznamu nebo z detailu (`ListDetail`).
///
/// Když se při změně šířky složí nebo rozloží sloupce, SwiftUI obsah okna otevřeného ze sloupce zahodí
/// a postaví znovu. Zmizel by rozepsaný komentář nebo by začal odznovu rozehraný online zápas.
/// Tady okno otevírá vlastní malý kontroler, kterého se skládání netýká. Mimo sloupce (iPhone,
/// obrazovky přes celé okno) je to obyčejné `.sheet` a `.fullScreenCover`.
extension View {
    func steadySheet<Item: Identifiable>(item: Binding<Item?>, onDismiss: (() -> Void)? = nil, @ViewBuilder content: @escaping (Item) -> some View) -> some View {
        modifier(Steady(active: item.wrappedValue != nil, presenting: SheetItem(item: item, onDismiss: onDismiss, sheet: content)))
    }

    func steadySheet(isPresented: Binding<Bool>, onDismiss: (() -> Void)? = nil, @ViewBuilder content: @escaping () -> some View) -> some View {
        modifier(Steady(active: isPresented.wrappedValue, presenting: SheetFlag(shown: isPresented, onDismiss: onDismiss, sheet: content)))
    }

    func steadyCover<Item: Identifiable>(item: Binding<Item?>, onDismiss: (() -> Void)? = nil, @ViewBuilder content: @escaping (Item) -> some View) -> some View {
        modifier(Steady(active: item.wrappedValue != nil, presenting: CoverItem(item: item, onDismiss: onDismiss, cover: content)))
    }

    func steadyCover(isPresented: Binding<Bool>, onDismiss: (() -> Void)? = nil, @ViewBuilder content: @escaping () -> some View) -> some View {
        modifier(Steady(active: isPresented.wrappedValue, presenting: CoverFlag(shown: isPresented, onDismiss: onDismiss, cover: content)))
    }
}

private struct SheetItem<Item: Identifiable, Sheet: View>: ViewModifier {
    @Binding var item: Item?
    let onDismiss: (() -> Void)?
    @ViewBuilder let sheet: (Item) -> Sheet

    func body(content: Content) -> some View { content.sheet(item: $item, onDismiss: onDismiss, content: sheet) }
}

private struct SheetFlag<Sheet: View>: ViewModifier {
    @Binding var shown: Bool
    let onDismiss: (() -> Void)?
    @ViewBuilder let sheet: () -> Sheet

    func body(content: Content) -> some View { content.sheet(isPresented: $shown, onDismiss: onDismiss, content: sheet) }
}

private struct CoverItem<Item: Identifiable, Cover: View>: ViewModifier {
    @Binding var item: Item?
    let onDismiss: (() -> Void)?
    @ViewBuilder let cover: (Item) -> Cover

    func body(content: Content) -> some View { content.fullScreenCover(item: $item, onDismiss: onDismiss, content: cover) }
}

private struct CoverFlag<Cover: View>: ViewModifier {
    @Binding var shown: Bool
    let onDismiss: (() -> Void)?
    @ViewBuilder let cover: () -> Cover

    func body(content: Content) -> some View { content.fullScreenCover(isPresented: $shown, onDismiss: onDismiss, content: cover) }
}

private struct Steady<Presenting: ViewModifier>: ViewModifier {
    let active: Bool
    let presenting: Presenting
    /// Jen uvnitř `ListDetail` a po celou jeho dobu stejné, takže se větev za běhu nepřepne.
    @Environment(\.unsentTexts) private var insideColumns
    /// Kontroler vznikne až s prvním oknem (v seznamu je karet mnoho) a pak zůstane, ať okno stihne
    /// doběhnout zavření.
    @State private var used = false

    func body(content: Content) -> some View {
        if insideColumns != nil {
            content
                .background {
                    if used { SteadyPresenter(presenting: presenting).allowsHitTesting(false).accessibilityHidden(true) }
                }
                .onChange(of: active, initial: true) { _, new in if new { used = true } }
        } else {
            content.modifier(presenting)
        }
    }
}

/// Neviditelný kontroler, ze kterého se okno otevře. Prostředí dostane od obrazovky, ve které leží.
private struct SteadyPresenter<Presenting: ViewModifier>: UIViewControllerRepresentable {
    let presenting: Presenting

    func makeUIViewController(context: Context) -> UIHostingController<AnyView> {
        let controller = UIHostingController(rootView: root(context.environment))
        controller.view.backgroundColor = .clear
        return controller
    }

    func updateUIViewController(_ controller: UIHostingController<AnyView>, context: Context) {
        controller.rootView = root(context.environment)
    }

    /// Samotné okno už ve sloupcích neleží.
    private func root(_ environment: EnvironmentValues) -> AnyView {
        AnyView(Color.clear
            .modifier(presenting)
            .environment(\.unsentTexts, nil)
            .environment(\.besideList, false)
            .environment(\.columnBarTop, nil)
            .environment(\.self, environment))
    }
}
