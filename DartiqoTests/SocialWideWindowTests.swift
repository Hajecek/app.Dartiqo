import SwiftUI
import XCTest
@testable import Dartiqo

/// Social a Zprávy na iPadu s ukázkovými daty: příspěvek i chat se otevřou přes seznam jako na iPhonu,
/// nic se nedělí na sloupce a rozepsaný text přežije změnu šířky okna.
@MainActor
final class SocialWideWindowTests: XCTestCase {
    private var window: UIWindow!

    override func setUp() async throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "Velké okno je jen na iPadu")
    }

    override func tearDown() async throws {
        window?.isHidden = true
        window = nil
    }

    /// Obrazovka v záložce jako v aplikaci: okna otevřená ze záložky se při změně šířky chovají jinak než mimo ni.
    private func show(_ view: some View) async throws {
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        window = UIWindow(windowScene: scene)
        window.traitOverrides.horizontalSizeClass = .regular
        window.rootViewController = UIHostingController(rootView: TabView {
            Tab("Social", systemImage: "circle") { NavigationStack { view } }
        }
        .environmentObject(AppStore(preview: StoredData()))
        .environment(SocialSwitch())
        .preferredColorScheme(.dark))
        window.makeKeyAndVisible()
        await settle()
    }

    private func resize(_ size: UIUserInterfaceSizeClass) async {
        window.traitOverrides.horizontalSizeClass = size
        await settle()
    }

    private func settle() async { try? await Task.sleep(for: .milliseconds(900)) }

    /// Pole pro text v tom, co je právě nahoře.
    private var field: UITextView? {
        func find(_ view: UIView) -> UITextView? {
            if let text = view as? UITextView, text.isEditable, !text.isHidden { return text }
            for child in view.subviews { if let hit = find(child) { return hit } }
            return nil
        }
        return find(window)
    }

    /// Kolik obrazovek leží v navigaci na sobě.
    private var stackDepth: Int {
        func deepest(_ controller: UIViewController) -> Int {
            let own = (controller as? UINavigationController)?.viewControllers.count ?? 0
            return max(own, controller.children.map(deepest).max() ?? 0)
        }
        return window.rootViewController.map(deepest) ?? 0
    }

    private func checkText(_ text: String) async throws {
        let field = try XCTUnwrap(field, "chybí pole pro text")
        field.becomeFirstResponder()
        field.insertText(text)
        await settle()
        XCTAssertEqual(self.field?.text, text, "před změnou šířky")
        for size in [UIUserInterfaceSizeClass.compact, .regular] {
            await resize(size)
            XCTAssertEqual(self.field?.text, text)
        }
    }

    /// Obsah leží uprostřed okna a není roztažený přes celou šířku.
    private func checkCentered() throws {
        let field = try XCTUnwrap(field)
        let frame = field.convert(field.bounds, to: window)
        XCTAssertLessThanOrEqual(frame.width, WideLayout.readable)
        let side = max(0, (window.bounds.width - WideLayout.readable) / 2)
        XCTAssertGreaterThanOrEqual(frame.minX, side)
        XCTAssertLessThanOrEqual(frame.maxX, window.bounds.width - side)
    }

    func testChatOpensOverTheListAndKeepsItsText() async throws {
        let model = SocialMessagesPreviewData.filledModel()
        try await show(SocialMessagesView(model: model, assumeSignedIn: true, previewChat: {
            SocialChatPreviewData.chat(with: $0.other, id: $0.conversationId)
        }))
        XCTAssertNil(field, "v seznamu není vedle otevřený chat")
        XCTAssertEqual(stackDepth, 1)
        model.requestOpen(chat: "c1")
        await settle()
        XCTAssertEqual(stackDepth, 2)
        try checkCentered()
        try await checkText("Rozepsaná zpráva")
        XCTAssertEqual(stackDepth, 2)
    }

    func testPostOpensOverTheFeedAndKeepsTheComment() async throws {
        try await show(SocialHomeView(preview: SocialFeedPreviewData.filledModel(), opened: "post5"))
        XCTAssertEqual(stackDepth, 2)
        try checkCentered()
        try await checkText("Rozepsaný komentář")
        XCTAssertEqual(stackDepth, 2)
    }

    func testNewPostKeepsItsText() async throws {
        try await show(SocialHomeView(preview: SocialFeedPreviewData.filledModel(), request: .constant(SocialComposeRequest())))
        XCTAssertEqual(stackDepth, 2)
        try checkCentered()
        try await checkText("Rozepsaný příspěvek")
        XCTAssertEqual(stackDepth, 2)
    }
}
