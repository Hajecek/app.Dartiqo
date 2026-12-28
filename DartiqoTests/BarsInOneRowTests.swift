import SwiftUI
import XCTest
@testable import Dartiqo

/// Záložka, která se poprvé ukáže zrovna při změně barev lišty, musí mít tlačítka ve stejném řádku jako záložky.
@MainActor
final class BarsInOneRowTests: XCTestCase {
    @Observable final class Probe { var tab = 0 }

    private struct Screen: View {
        let probe: Probe

        var body: some View {
            @Bindable var probe = probe
            let light = probe.tab == 0
            TabView(selection: $probe.tab) {
                Tab("Světlá", systemImage: "circle", value: 0) { root(.yellow) }
                Tab("Tmavá", systemImage: "square", value: 1) { root(.black) }
            }
            .toolbarColorScheme(light ? .light : .dark, for: .tabBar)
            .tint(light ? .black : .yellow)
            .tabViewStyle(.tabBarOnly)
            .environment(\.colorScheme, light ? .light : .dark)
            .preferredColorScheme(light ? .light : .dark)
        }

        private func root(_ color: Color) -> some View {
            NavigationStack {
                color
                    .barsInOneRow()
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar { ToolbarItem(placement: .topBarLeading) { Button("Zavřít", systemImage: "xmark") {} } }
            }
        }
    }

    private func navigation(in controller: UIViewController?) -> UINavigationController? {
        guard let controller else { return nil }
        if let tabs = controller as? UITabBarController { return navigation(in: tabs.selectedViewController) }
        if let found = controller as? UINavigationController { return found }
        return controller.children.lazy.compactMap { self.navigation(in: $0) }.first
    }

    private func pushedDown() async throws -> Bool {
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let probe = Probe()
        let window = UIWindow(windowScene: scene)
        window.rootViewController = UIHostingController(rootView: Screen(probe: probe))
        window.makeKeyAndVisible()
        defer { window.isHidden = true }
        try await Task.sleep(for: .seconds(1))
        probe.tab = 1
        try await Task.sleep(for: .seconds(1.2))
        let navigation = try XCTUnwrap(navigation(in: window.rootViewController))
        return BarRowKeeper.isPushedDown(navigation)
    }

    func testTabThatChangesBarColorsKeepsItsButtonsNextToTheTabs() async throws {
        try XCTSkipUnless(WideLayout.usesColumns, "Záložky nahoře má jen iPad")
        let pushed = try await pushedDown()
        XCTAssertFalse(pushed)
    }
}
