import SwiftUI
import XCTest
@testable import Dartiqo

/// Social a Zprávy vedle detailu s ukázkovými daty: rozepsaný text a otevřený detail přežijí
/// zúžení okna, jiný řádek i to, když feed otevřený příspěvek vyřadí ze seznamu.
@MainActor
final class SocialColumnsTests: XCTestCase {
    private var window: UIWindow!

    override func setUp() async throws {
        try XCTSkipUnless(WideLayout.usesColumns, "Dva sloupce jsou jen na iPadu")
    }

    override func tearDown() async throws {
        window?.isHidden = true
        window = nil
    }

    private func show(_ view: some View) async throws {
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        window = UIWindow(windowScene: scene)
        window.traitOverrides.horizontalSizeClass = .regular
        window.rootViewController = UIHostingController(rootView: view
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

    /// Pole pro zprávu nebo komentář v otevřeném detailu.
    private var field: UITextView? {
        func find(_ view: UIView) -> UITextView? {
            if let text = view as? UITextView, text.isEditable, !text.isHidden { return text }
            for child in view.subviews { if let hit = find(child) { return hit } }
            return nil
        }
        return find(window)
    }

    private func type(_ text: String) async throws {
        let field = try XCTUnwrap(field, "detail nemá pole pro text")
        field.becomeFirstResponder()
        field.insertText(text)
        await settle()
        XCTAssertEqual(self.field?.text, text)
    }

    // MARK: Zprávy

    private func openChat(_ id: String, in model: SocialMessagesModel) async {
        model.requestOpen(chat: id)
        await settle()
    }

    func testUnsentMessageSurvivesResizingAndAnotherChat() async throws {
        let model = SocialMessagesPreviewData.filledModel()
        try await show(SocialMessagesView(columns: true, model: model, assumeSignedIn: true, previewChat: {
            SocialChatPreviewData.chat(with: $0.other, id: $0.conversationId)
        }))
        XCTAssertNil(field, "bez výběru je vpravo prázdný sloupec")

        await openChat("c1", in: model)
        try await type("Rozepsaná zpráva")
        await resize(.compact)
        XCTAssertEqual(field?.text, "Rozepsaná zpráva")
        await resize(.regular)
        XCTAssertEqual(field?.text, "Rozepsaná zpráva")

        await openChat("c2", in: model)
        XCTAssertEqual(field?.text, "", "jiný chat nesmí převzít cizí text")
        await openChat("c1", in: model)
        XCTAssertEqual(field?.text, "Rozepsaná zpráva")
    }

    // MARK: Feed

    func testUnsentCommentSurvivesResizing() async throws {
        try await show(SocialHomeView(preview: SocialFeedPreviewData.filledModel(), opened: .post("post5")))
        try await type("Rozepsaný komentář")
        await resize(.compact)
        XCTAssertEqual(field?.text, "Rozepsaný komentář")
        await resize(.regular)
        XCTAssertEqual(field?.text, "Rozepsaný komentář")
    }

    func testOpenPostStaysWhenTheFeedDropsIt() async throws {
        let feed = SocialFeedPreviewData.filledModel()
        try await show(SocialHomeView(preview: feed, opened: .post("post5")))
        try await type("Rozepsaný komentář")
        feed.select(.friends)
        await settle()
        XCTAssertTrue(feed.posts.isEmpty)
        XCTAssertEqual(field?.text, "Rozepsaný komentář")
        feed.select(.everyone)
        await settle()
        XCTAssertEqual(field?.text, "Rozepsaný komentář")
    }

    func testHeldPostKeepsAnswersAndCounts() {
        let held = SocialFeedModel(source: .everyone)
        let post = SocialFeedPreviewData.filledModel().posts[0]
        held.hold(post)
        XCTAssertEqual(held.posts.map(\.id), [post.id])
        XCTAssertTrue(held.loaded)
        held.setCommentCount(post.id, 9)
        XCTAssertEqual(held.posts.first?.comments, 9)
        held.hold(SocialFeedPreviewData.filledModel().posts[1])
        XCTAssertEqual(held.posts.count, 1, "drží se jen otevřený příspěvek")
    }
}
