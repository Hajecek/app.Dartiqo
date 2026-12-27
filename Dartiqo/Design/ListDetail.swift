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
    @State private var unsent = UnsentTexts()
    @State private var path = NavigationPath()
    /// V detailu leží další obrazovka (profil chatu, záznam hodů).
    @State private var covered = false
    /// Složené okno se na seznam vrátí, až když je podobrazovka pryč. Dřívější žádost systém zahodí.
    @State private var popping = false

    var body: some View {
        if columns {
            split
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
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
        .environment(\.besideList, sizeClass == .regular)
        .environment(\.unsentTexts, unsent)
        .onChange(of: item?.id) { old, _ in
            if covered, old != nil { popToRoot() }
        }
    }

    @ViewBuilder
    private var root: some View {
        if let item {
            detail(item)
                .id(item.id)
                .onAppear { covered = false }
                .onDisappear { covered = true }
        } else {
            empty
        }
    }

    /// Jiný řádek má ukázat svůj detail, ne podobrazovku toho předchozího. Systém ji ale nechá ležet,
    /// i když pod ní vznikne nový detail nebo celá navigace. Zavře ji až změna cesty.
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
            popping = false
        }
    }

    private struct PopMark: Hashable {}

    /// Složené okno ukazuje detail, dokud je něco vybrané. Zpět výběr zruší.
    private var compactColumn: Binding<NavigationSplitViewColumn> {
        Binding(get: { item == nil && !popping ? .sidebar : .detail }, set: { if $0 == .sidebar { item = nil } })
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
    /// Jen v kontejneru se dvěma sloupci, jinde se rozepsaný text chová jako dřív.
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
        content.frame(maxWidth: besideList ? WideLayout.detailContent : .infinity)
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
