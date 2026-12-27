import SwiftUI
import XCTest
@testable import Dartiqo

/// Seznam a detail v opravdovém okně: zúžení, rozšíření a výběr nesmí zahodit rozdělanou práci.
/// Šířku okna test nemění, přepíná jeho třídu velikosti, podle které se sloupce skládají.
@MainActor
final class ListDetailTests: XCTestCase {
    private struct Row: Hashable, Identifiable {
        let id: Int
    }

    /// Co obrazovky v okně hlásí ven a co jim test posílá dovnitř.
    @Observable
    final class Probe {
        var item: Int?
        var pushed = false
        @ObservationIgnored var texts: [Int: String] = [:]
        @ObservationIgnored var stamps: [Int: UUID] = [:]
        @ObservationIgnored var beside: Bool?
        @ObservationIgnored var emptyVisible = false
        @ObservationIgnored var pushedVisible = false
        /// Text, který má otevřený detail „napsat“.
        var typed: String?
    }

    private struct DetailScreen: View {
        let id: Int
        let probe: Probe
        @State private var text = ""
        @State private var stamp = UUID()
        @State private var pushed = false
        @Environment(\.besideList) private var besideList

        var body: some View {
            Text(text)
                .navigationDestination(isPresented: $pushed) {
                    Text("Další")
                        .onAppear { probe.pushedVisible = true }
                        .onDisappear { probe.pushedVisible = false }
                }
                .onChange(of: probe.typed) { _, new in if let new { text = new } }
                .onChange(of: probe.pushed) { _, new in pushed = new }
                .onChange(of: text, initial: true) { _, new in probe.texts[id] = new }
                .onChange(of: stamp, initial: true) { _, new in probe.stamps[id] = new }
                .onChange(of: besideList, initial: true) { _, new in probe.beside = new }
        }
    }

    private struct Screen: View {
        @Bindable var probe: Probe
        var columns = true

        private var item: Binding<Row?> {
            Binding(get: { probe.item.map(Row.init) }, set: { probe.item = $0?.id })
        }

        var body: some View {
            ListDetail(item: item, columns: columns) {
                List(1..<5, id: \.self) { Text("\($0)") }
            } detail: { row in
                DetailScreen(id: row.id, probe: probe)
            } empty: {
                Text("Prázdno")
                    .onAppear { probe.emptyVisible = true }
                    .onDisappear { probe.emptyVisible = false }
            }
        }
    }

    private var window: UIWindow!

    private func show(_ view: some View, _ size: UIUserInterfaceSizeClass) async throws {
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        window = UIWindow(windowScene: scene)
        window.traitOverrides.horizontalSizeClass = size
        window.rootViewController = UIHostingController(rootView: view)
        window.makeKeyAndVisible()
        await settle()
    }

    private func resize(_ size: UIUserInterfaceSizeClass) async {
        window.traitOverrides.horizontalSizeClass = size
        await settle()
    }

    /// Kolik obrazovek leží v navigaci složeného okna.
    private var stackDepth: Int {
        func deepest(_ controller: UIViewController) -> Int {
            let own = (controller as? UINavigationController)?.viewControllers.count ?? 0
            return max(own, controller.children.map(deepest).max() ?? 0)
        }
        return window.rootViewController.map(deepest) ?? 0
    }

    /// Systémové tlačítko Zpět v té navigaci, která má kam se vracet.
    private func goBack() async throws {
        func find(_ controller: UIViewController) -> UINavigationController? {
            for child in controller.children { if let found = find(child) { return found } }
            guard let own = controller as? UINavigationController, own.viewControllers.count > 1 else { return nil }
            return own
        }
        let navigation = try XCTUnwrap(window.rootViewController.flatMap(find))
        navigation.popViewController(animated: false)
        await settle()
    }

    private func settle() async { try? await Task.sleep(for: .milliseconds(700)) }

    override func setUp() async throws {
        try XCTSkipUnless(WideLayout.usesColumns, "Dva sloupce jsou jen na iPadu")
    }

    override func tearDown() async throws {
        window?.isHidden = true
        window = nil
    }

    func testResizingKeepsTheDetailAndItsText() async throws {
        let probe = Probe()
        try await show(Screen(probe: probe), .regular)
        XCTAssertTrue(probe.emptyVisible)
        probe.item = 1
        await settle()
        probe.typed = "rozepsáno"
        await settle()
        let stamp = try XCTUnwrap(probe.stamps[1])
        XCTAssertEqual(probe.beside, true)

        for size in [UIUserInterfaceSizeClass.compact, .regular, .compact] {
            await resize(size)
            XCTAssertEqual(probe.item, 1)
            XCTAssertEqual(probe.stamps[1], stamp, "detail nesmí vzniknout znovu")
            XCTAssertEqual(probe.texts[1], "rozepsáno")
            XCTAssertEqual(probe.beside, size == .regular)
        }
    }

    func testResizingKeepsTheScreenInsideTheDetail() async throws {
        let probe = Probe()
        try await show(Screen(probe: probe), .regular)
        probe.item = 1
        await settle()
        probe.pushed = true
        await settle()
        XCTAssertTrue(probe.pushedVisible)
        await resize(.compact)
        XCTAssertTrue(probe.pushedVisible)
        await resize(.regular)
        XCTAssertTrue(probe.pushedVisible)
    }

    /// Zpět z podobrazovky vede do detailu, výběr v seznamu zůstává.
    func testBackFromTheScreenInsideKeepsTheDetail() async throws {
        let probe = Probe()
        try await show(Screen(probe: probe), .regular)
        probe.item = 1
        await settle()
        probe.pushed = true
        await settle()
        XCTAssertTrue(probe.pushedVisible)
        try await goBack()
        XCTAssertFalse(probe.pushedVisible)
        XCTAssertEqual(probe.item, 1)
        XCTAssertFalse(probe.emptyVisible)
    }

    /// Totéž ve složeném okně: první Zpět vede do detailu, až druhé na seznam.
    func testBackInACompactWindowGoesOneScreenAtATime() async throws {
        let probe = Probe()
        try await show(Screen(probe: probe), .compact)
        probe.item = 1
        await settle()
        probe.pushed = true
        await settle()
        XCTAssertTrue(probe.pushedVisible)
        try await goBack()
        XCTAssertFalse(probe.pushedVisible)
        XCTAssertEqual(probe.item, 1)
        XCTAssertEqual(stackDepth, 2)
        try await goBack()
        XCTAssertNil(probe.item)
        XCTAssertEqual(stackDepth, 1)
    }

    /// Po návratu z podobrazovky musí jít otevřít znovu a výběr se dá zrušit i odjinud (smazaný záznam).
    func testDetailWorksAfterBackInACompactWindow() async throws {
        let probe = Probe()
        try await show(Screen(probe: probe), .compact)
        probe.item = 1
        await settle()
        probe.pushed = true
        await settle()
        try await goBack()
        probe.pushed = false
        await settle()
        probe.pushed = true
        await settle()
        XCTAssertTrue(probe.pushedVisible)
        try await goBack()
        XCTAssertEqual(probe.item, 1)
        XCTAssertEqual(stackDepth, 2)
        probe.item = nil
        await settle()
        XCTAssertEqual(stackDepth, 1)
        probe.item = 2
        await settle()
        XCTAssertEqual(stackDepth, 2)
        XCTAssertNotNil(probe.stamps[2])
    }

    /// Jiný chat z upozornění, když nad detailem leží podobrazovka otevřená podruhé.
    func testAnotherItemAfterBackInACompactWindow() async throws {
        let probe = Probe()
        try await show(Screen(probe: probe), .compact)
        probe.item = 1
        await settle()
        probe.pushed = true
        await settle()
        try await goBack()
        probe.pushed = false
        await settle()
        probe.pushed = true
        await settle()
        probe.item = 2
        await settle()
        XCTAssertFalse(probe.pushedVisible)
        XCTAssertNotNil(probe.stamps[2])
        XCTAssertEqual(stackDepth, 2)
        try await goBack()
        XCTAssertNil(probe.item)
        XCTAssertEqual(stackDepth, 1)
    }

    /// Návrat z podobrazovky nesmí pokazit pozdější změnu velikosti okna.
    func testResizingAfterBackKeepsTheDetail() async throws {
        for start in [UIUserInterfaceSizeClass.compact, .regular] {
            let probe = Probe()
            try await show(Screen(probe: probe), start)
            probe.item = 1
            await settle()
            probe.pushed = true
            await settle()
            try await goBack()
            let stamp = probe.stamps[1]
            for size in [UIUserInterfaceSizeClass.regular, .compact] {
                await resize(size)
                XCTAssertEqual(probe.item, 1)
                XCTAssertEqual(probe.stamps[1], stamp)
                XCTAssertFalse(probe.pushedVisible)
            }
            XCTAssertEqual(stackDepth, 2)
            try await goBack()
            XCTAssertNil(probe.item)
            XCTAssertEqual(stackDepth, 1)
            window.isHidden = true
        }
    }

    /// Ve složeném okně vede Zpět z detailu na seznam a výběr zruší.
    func testBackInACompactWindowClearsTheSelection() async throws {
        let probe = Probe()
        try await show(Screen(probe: probe), .compact)
        probe.item = 1
        await settle()
        try await goBack()
        XCTAssertNil(probe.item)
        XCTAssertEqual(stackDepth, 1)
    }

    /// Jiný řádek otevře svůj detail, ne podobrazovku toho předchozího.
    func testAnotherRowOpensItsOwnDetail() async throws {
        let probe = Probe()
        try await show(Screen(probe: probe), .regular)
        probe.item = 1
        await settle()
        probe.typed = "pro prvního"
        await settle()
        probe.pushed = true
        await settle()
        probe.item = 2
        await settle()
        XCTAssertFalse(probe.pushedVisible)
        XCTAssertEqual(probe.texts[2], "", "text prvního nesmí skončit u druhého")
    }

    /// Totéž, když se otevřený záznam smaže a pod podobrazovkou už nic není.
    func testClearedSelectionClosesTheScreenInsideTheDetail() async throws {
        let probe = Probe()
        try await show(Screen(probe: probe), .regular)
        probe.item = 1
        await settle()
        probe.pushed = true
        await settle()
        probe.item = nil
        await settle()
        XCTAssertFalse(probe.pushedVisible)
        XCTAssertTrue(probe.emptyVisible)
    }

    /// Složené okno: zrušený výběr vrátí seznam a další výběr otevře čistý detail.
    func testCompactWindowGoesBackToTheList() async throws {
        let probe = Probe()
        try await show(Screen(probe: probe), .compact)
        probe.item = 1
        await settle()
        XCTAssertEqual(stackDepth, 2)
        probe.pushed = true
        await settle()
        probe.item = nil
        await settle()
        XCTAssertEqual(stackDepth, 1)
        probe.item = 2
        await settle()
        XCTAssertEqual(stackDepth, 2)
        XCTAssertFalse(probe.pushedVisible)
    }

    func testClearedSelectionShowsTheEmptyColumn() async throws {
        let probe = Probe()
        try await show(Screen(probe: probe), .regular)
        probe.item = 1
        await settle()
        XCTAssertFalse(probe.emptyVisible)
        probe.item = nil
        await settle()
        XCTAssertTrue(probe.emptyVisible)
    }

    /// Bez sloupců se nic nedrží a detail nikdy nestojí vedle seznamu: tak to má iPhone.
    func testWithoutColumnsItIsAPlainPush() async throws {
        let probe = Probe()
        try await show(NavigationStack { Screen(probe: probe, columns: false) }, .regular)
        probe.item = 1
        await settle()
        probe.typed = "text"
        await settle()
        XCTAssertEqual(probe.beside, false)
        probe.item = nil
        await settle()
        probe.texts = [:]
        probe.item = 1
        await settle()
        XCTAssertEqual(probe.texts[1], "")
    }
}
