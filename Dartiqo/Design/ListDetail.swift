import SwiftUI

/// Seznam a detail. Ve velkém okně stojí vedle sebe, v úzkém se složí do jednoho sloupce.
///
/// `columns` patří jen kořenu záložky na iPadu: tam kontejner nese vlastní navigaci. Všude jinde
/// (iPhone, obrazovka otevřená z jiné) se detail otevírá do navigace, ve které seznam leží.
///
/// Detail má vlastní `NavigationStack` a výběr řídí `preferredCompactColumn`. `navigationDestination`
/// přímo ze seznamu by neotevřel další obrazovku v detailu a `NavigationStack` uvnitř cíle by při
/// zúžení okna přišel o stav (rozepsanou zprávu).
struct ListDetail<Item: Hashable & Identifiable, Master: View, Detail: View, Empty: View>: View {
    @Binding var item: Item?
    var columns: Bool
    @ViewBuilder var list: Master
    @ViewBuilder var detail: (Item) -> Detail
    /// Pravý sloupec, dokud není nic vybráno.
    @ViewBuilder var empty: Empty

    @Environment(\.horizontalSizeClass) private var sizeClass
    @State private var width: CGFloat = 0
    /// Kde pod horním okrajem okna začíná lišta sloupců (stavový řádek a lišta záložek).
    @State private var barTop: CGFloat = 0
    @State private var unsent = UnsentTexts()
    @State private var path = NavigationPath()
    /// V detailu leží další obrazovka (profil chatu, záznam hodů).
    @State private var covered = false
    /// Složené okno se na seznam vrátí, až když je podobrazovka pryč. Dřívější žádost systém zahodí.
    @State private var popping = false
    /// Systém ve složeném okně ohlásil seznam, i když se vracel jen z podobrazovky do detailu.
    /// Drží se toho, dokud se na seznam opravdu nevrátí nebo dokud se okno nerozšíří.
    @State private var misreported = false
    @State private var columnsInWindow = SplitReference()

    var body: some View {
        if columns {
            split
                // Sloupce sahají až k hornímu okraji okna, jejich obsah si lištu záložek odečte sám.
                // Úzké okno ji má dole a tlačítko Zpět by tu zajelo pod ovládání okna.
                .ignoresSafeArea(.container, edges: sizeClass == .regular ? .top : [])
                .background { SplitCompanion(reference: columnsInWindow) }
                .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
                .onGeometryChange(for: CGFloat.self) { $0.safeAreaInsets.top } action: { barTop = $0 }
        } else {
            list.navigationDestination(item: $item) { detail($0).id($0.id) }
        }
    }

    private var split: some View {
        NavigationSplitView(columnVisibility: .constant(.all), preferredCompactColumn: compactColumn) {
            list
                .toolbar(removing: .sidebarToggle)
                .navigationSplitViewColumnWidth(WideLayout.listColumn(width: width))
        } detail: {
            NavigationStack(path: $path) {
                root.navigationDestination(for: PopMark.self) { _ in Color.clear }
            }
        }
        .navigationSplitViewStyle(.balanced)
        .environment(\.besideList, sizeClass == .regular)
        .environment(\.columnBarTop, sizeClass == .regular ? barTop : nil)
        .environment(\.unsentTexts, unsent)
        .onChange(of: item?.id) { old, new in
            if covered, old != nil { popToRoot() }
            guard misreported else { return }
            // Pro systém už je na seznamu, detail se sám nezavře.
            if new == nil { columnsInWindow.popToList() }
            if new == nil || columnsInWindow.showsOnlyList { misreported = false }
        }
        .onChange(of: sizeClass) { misreported = false }
    }

    @ViewBuilder
    private var root: some View {
        if let item {
            detail(item)
                .id(item.id)
                .onAppear { covered = false }
                .onDisappear {
                    covered = true
                    if columnsInWindow.showsOnlyList { clear(item) }
                }
        } else {
            empty
        }
    }

    /// Jiný řádek má ukázat svůj detail, ne podobrazovku toho předchozího. Systém ji ale nechá ležet,
    /// i když pod ní vznikne nový detail nebo celá navigace. Zavře ji až změna cesty. Když se obě
    /// změny sejdou v jednom překreslení, systém žádnou neuvidí, proto se výsledek kontroluje.
    private func popToRoot() {
        var quiet = Transaction()
        quiet.disablesAnimations = true
        withTransaction(quiet) {
            popping = true
            path.append(PopMark())
        }
        Task {
            withTransaction(quiet) { path = NavigationPath() }
            try? await Task.sleep(for: .milliseconds(80))
            for _ in 0..<5 where columnsInWindow.detailIsCovered {
                withTransaction(quiet) { path.append(PopMark()) }
                try? await Task.sleep(for: .milliseconds(40))
                withTransaction(quiet) { path = NavigationPath() }
                try? await Task.sleep(for: .milliseconds(80))
            }
            // Pro systém už bylo okno na seznamu a skončil až tam: nový detail se otevře znovu.
            if misreported, columnsInWindow.showsOnlyList {
                withTransaction(quiet) { misreported = false }
                await columnsInWindow.settle()
            }
            popping = false
        }
    }

    private struct PopMark: Hashable {}

    /// Složené okno ukazuje detail, dokud je něco vybrané. Zpět na seznam výběr zruší.
    ///
    /// Systém hlásí seznam i při návratu z podobrazovky do detailu. V širokém okně to nic neznamená.
    /// Ve složeném si to musí nechat potvrdit, jinak by podobrazovku při dalším překreslení vrátil.
    private var compactColumn: Binding<NavigationSplitViewColumn> {
        Binding {
            (item == nil && !popping) || misreported ? .sidebar : .detail
        } set: { column in
            guard column == .sidebar, columnsInWindow.isCollapsed else { return }
            if columnsInWindow.showsOnlyList { item = nil } else { misreported = true }
        }
    }

    /// Detail zmizel a zbyl jen seznam. Chvíli se počká: při skládání okna je to jen mezistav.
    private func clear(_ closed: Item) {
        Task {
            await columnsInWindow.settle()
            if columnsInWindow.showsOnlyList, !popping, item?.id == closed.id { item = nil }
        }
    }
}

/// Sloupce, jak je drží UIKit.
private final class SplitReference {
    weak var split: UISplitViewController?

    var isCollapsed: Bool { split?.isCollapsed ?? false }

    /// Okno je složené a nad seznamem nic neleží.
    var showsOnlyList: Bool {
        guard isCollapsed, let navigation else { return false }
        return navigation.viewControllers.count < 2
    }

    /// Nad detailem leží podobrazovka.
    var detailIsCovered: Bool {
        if isCollapsed { return (navigation?.viewControllers.count ?? 0) > 2 }
        return (split?.viewController(for: .secondary).flatMap(first)?.viewControllers.count ?? 0) > 1
    }

    /// Složené okno drží seznam, detail i podobrazovky v jedné navigaci.
    private var navigation: UINavigationController? { split.flatMap(first) }

    private func first(in controller: UIViewController) -> UINavigationController? {
        controller as? UINavigationController ?? controller.children.lazy.compactMap(first).first
    }

    func popToList() {
        guard isCollapsed else { return }
        navigation?.popToRootViewController(animated: true)
    }

    /// Počká, až doběhne přechod mezi obrazovkami.
    func settle() async {
        repeat { try? await Task.sleep(for: .milliseconds(80)) } while navigation?.transitionCoordinator != nil
    }
}

/// Prázdný kontroler vedle sloupců, který řeší dvě věci, na které SwiftUI nestačí:
/// - Když je v záložce jen `NavigationSplitView`, systém při prvním zobrazení započítá horní lištu
///   záložek dvakrát (do záložky i do sloupců) a nad obsahem zůstane mezera 64 bodů, která zmizí až
///   po přepnutí tam a zpět. S druhým kontrolerem se počítá jednou.
/// - Seznam se nedá schovat, tlačítko „Skrýt boční panel“ tu nemá co dělat. `toolbar(removing:)` ho ale
///   u feedu odebere jen někdy.
private struct SplitCompanion: UIViewControllerRepresentable {
    let reference: SplitReference

    func makeUIViewController(context: Context) -> Controller { Controller(reference: reference) }

    func updateUIViewController(_ controller: Controller, context: Context) { controller.lockColumns() }

    final class Controller: UIViewController {
        private let reference: SplitReference

        init(reference: SplitReference) {
            self.reference = reference
            super.init(nibName: nil, bundle: nil)
        }

        @available(*, unavailable)
        required init?(coder: NSCoder) { nil }

        override func viewDidLoad() {
            super.viewDidLoad()
            view.isUserInteractionEnabled = false
        }

        override func didMove(toParent parent: UIViewController?) {
            super.didMove(toParent: parent)
            lockColumns()
        }

        override func viewIsAppearing(_ animated: Bool) {
            super.viewIsAppearing(animated)
            lockColumns()
        }

        func lockColumns() {
            for case let split as UISplitViewController in parent?.children ?? [] {
                reference.split = split
                if split.displayModeButtonVisibility != .never { split.displayModeButtonVisibility = .never }
            }
        }
    }
}

/// Prázdný pravý sloupec: tichá ikona a co udělat. Bez pozadí, to má každá sekce svoje.
struct DetailPlaceholder: View {
    let symbol: String
    let title: String

    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: symbol)
                .font(.system(size: 40, weight: .semibold))
                .foregroundStyle(.white.opacity(0.22))
                .accessibilityHidden(true)
            Text(title)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(.white.opacity(0.5))
                .multilineTextAlignment(.center)
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// Rozepsané texty detailů. Vedle seznamu stačí jedno klepnutí na jiný řádek a detail vznikne znovu,
/// text se proto drží tady a po návratu se vrátí do pole.
final class UnsentTexts {
    var texts: [String: String] = [:]
}

extension EnvironmentValues {
    /// Detail opravdu stojí vedle seznamu (ne přes něj). Na iPhonu vždy `false`.
    @Entry var besideList = false
    /// Horní okraj navigační lišty detailu v souřadnicích okna. Nad ní je ještě lišta záložek,
    /// bezpečná oblast okna proto nestačí. Mimo dva sloupce `nil`.
    @Entry var columnBarTop: CGFloat?
    /// Jen v kontejneru se dvěma sloupci, jinde se rozepsaný text chová jako dřív. Podle toho poznají
    /// kontejner i okna otevřená ze sloupců (`steadySheet`).
    @Entry var unsentTexts: UnsentTexts?
}

private struct KeepsUnsent: ViewModifier {
    let key: String
    @Binding var text: String
    let draft: String
    @Environment(\.unsentTexts) private var unsent

    func body(content: Content) -> some View {
        content
            .onAppear {
                if text.isEmpty, let saved = unsent?.texts[key] { text = saved }
            }
            .onChange(of: draft) { _, new in unsent?.texts[key] = new }
    }
}

private struct HidesTabBarOnPhone: ViewModifier {
    @Environment(\.besideList) private var besideList

    func body(content: Content) -> some View {
        content.toolbar(besideList ? .automatic : .hidden, for: .tabBar)
    }
}

private struct DetailWidth: ViewModifier {
    @Environment(\.besideList) private var besideList

    func body(content: Content) -> some View {
        content
            .frame(maxWidth: besideList ? WideLayout.detailContent : .infinity)
            .frame(maxWidth: .infinity)
    }
}

extension View {
    /// Rozepsaný text přežije přepnutí na jiný řádek seznamu. `draft` je to, co se má vrátit
    /// (při úpravě odeslané zprávy je v poli něco jiného).
    func keepsUnsent(_ key: String, text: Binding<String>, draft: String) -> some View {
        modifier(KeepsUnsent(key: key, text: text, draft: draft))
    }

    /// Lišta záložek zmizí, jen když detail zakryl celé okno. Vedle seznamu zůstává.
    func hidesTabBarOnPhone() -> some View { modifier(HidesTabBarOnPhone()) }

    /// Čitelná šířka obsahu v širokém detailu. Mimo dva sloupce nic nemění.
    func detailWidth() -> some View { modifier(DetailWidth()) }
}
