import Combine
import SwiftUI
import XCTest
@testable import Dartiqo

/// Okno otevřené z obrazovky v záložce: změna šířky přepne záložky mezi horní a dolní lištou a rozepsaný
/// komentář nebo rozehraný online zápas přitom nesmí začít znovu.
@MainActor
final class SteadySheetTests: XCTestCase {
    private struct Item: Identifiable { let id = 1 }

    @Observable
    final class Probe {
        enum Kind: CaseIterable { case item, flag, coverItem, coverFlag }
        var kind = Kind.item
        var shown = false
        @ObservationIgnored var stamps: Set<UUID> = []
        @ObservationIgnored var dismissed = 0
        @ObservationIgnored var tag: String?
    }

    private final class Tag: ObservableObject {
        @Published var name = "z aplikace"
    }

    private struct Screen: View {
        let probe: Probe
        @StateObject private var tag = Tag()

        var body: some View {
            TabView {
                Tab("Social", systemImage: "circle") { NavigationStack { Opener(probe: probe) } }
                Tab("Jiná", systemImage: "square") { EmptyView() }
            }
            .environmentObject(tag)
        }
    }

    private struct Opener: View {
        let probe: Probe

        private func flag(_ kind: Probe.Kind) -> Binding<Bool> {
            Binding(get: { probe.shown && probe.kind == kind }, set: { probe.shown = $0 })
        }

        private func item(_ kind: Probe.Kind) -> Binding<Item?> {
            Binding(get: { flag(kind).wrappedValue ? Item() : nil }, set: { probe.shown = $0 != nil })
        }

        var body: some View {
            Text("Obsah")
                .steadySheet(item: item(.item), onDismiss: { probe.dismissed += 1 }) { _ in Opened(probe: probe) }
                .steadySheet(isPresented: flag(.flag), onDismiss: { probe.dismissed += 1 }) { Opened(probe: probe) }
                .steadyCover(item: item(.coverItem), onDismiss: { probe.dismissed += 1 }) { _ in Opened(probe: probe) }
                .steadyCover(isPresented: flag(.coverFlag), onDismiss: { probe.dismissed += 1 }) { Opened(probe: probe) }
        }
    }

    private struct Opened: View {
        let probe: Probe
        @State private var stamp = UUID()
        @EnvironmentObject private var tag: Tag

        var body: some View {
            Text("Rozepsáno").onAppear {
                probe.stamps.insert(stamp)
                probe.tag = tag.name
            }
        }
    }

    private var window: UIWindow!

    private func settle() async { try? await Task.sleep(for: .milliseconds(700)) }

    override func setUp() async throws {
        try XCTSkipUnless(WideLayout.usesColumns, "Velké okno je jen na iPadu")
    }

    override func tearDown() async throws {
        window?.rootViewController?.dismiss(animated: false)
        window?.isHidden = true
        window = nil
    }

    private func check(_ kind: Probe.Kind) async throws {
        let probe = Probe()
        probe.kind = kind
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        window = UIWindow(windowScene: scene)
        window.traitOverrides.horizontalSizeClass = .regular
        window.rootViewController = UIHostingController(rootView: Screen(probe: probe))
        window.makeKeyAndVisible()
        await settle()
        probe.shown = true
        await settle()
        XCTAssertEqual(probe.stamps.count, 1)
        XCTAssertEqual(probe.tag, "z aplikace")

        for size in [UIUserInterfaceSizeClass.compact, .regular] {
            window.traitOverrides.horizontalSizeClass = size
            await settle()
            XCTAssertEqual(probe.stamps.count, 1, "okno nesmí vzniknout znovu")
            XCTAssertTrue(probe.shown)
            XCTAssertNotNil(window.rootViewController?.presentedViewController)
        }

        probe.shown = false
        await settle()
        XCTAssertNil(window.rootViewController?.presentedViewController)
        XCTAssertEqual(probe.dismissed, 1)

        // Druhé otevření ze stejného místa.
        probe.shown = true
        await settle()
        XCTAssertEqual(probe.stamps.count, 2)
    }

    func testSheetForAnItem() async throws { try await check(.item) }
    func testSheetForAFlag() async throws { try await check(.flag) }
    func testCoverForAnItem() async throws { try await check(.coverItem) }
    func testCoverForAFlag() async throws { try await check(.coverFlag) }
}
