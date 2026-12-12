import SwiftUI
import Testing
@testable import Dartiqo

@MainActor
struct StoryBuilderModelTests {
    @Test func startsWithGradient() {
        let model = StoryBuilderModel()
        #expect(model.background == .gradient("dusk"))
        #expect(model.hasContent == false)
        #expect(model.canShare == true)
    }

    @Test func gradientDraft() async throws {
        let model = StoryBuilderModel()
        model.background = .gradient("ocean")
        let draft = try #require(await model.makeDraft())
        #expect(draft.background == .gradient("ocean"))
        #expect(draft.layers.isEmpty)
        #expect(draft.audience == .everyone)
    }

    @Test func photoDraftIsCanvasSized() async throws {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let image = UIGraphicsImageRenderer(size: CGSize(width: 200, height: 400), format: format).image { ctx in
            UIColor.blue.setFill()
            ctx.fill(CGRect(x: 0, y: 0, width: 200, height: 400))
        }
        let model = StoryBuilderModel()
        model.setPhoto(image)
        let draft = try #require(await model.makeDraft())
        guard case .photo(let data) = draft.background else {
            Issue.record("Čekala se fotka, přišlo \(draft.background)")
            return
        }
        let size = try #require(SocialAPI.imageSize(data))
        #expect(size.width == 1080)
        #expect(size.height == 1920)
        #expect(model.hasContent == true)
    }

    /// Builder i přehrávač počítají střed vrstvy stejnou funkcí.
    @Test func placementMatchesCanvas() {
        let layer = SocialStoryLayer(id: "a", x: 0.25, y: 0.75, scale: 2, rotation: 0, z: 0, variant: .light, content: .emoji("🎯"))
        let geometry = StoryCanvasGeometry(container: CGSize(width: 540, height: 960))
        #expect(geometry.center(of: layer) == CGPoint(x: 135, y: 720))
    }
}
