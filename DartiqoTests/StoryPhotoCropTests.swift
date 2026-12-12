import SwiftUI
import Testing
@testable import Dartiqo

struct StoryPhotoCropTests {
    @Test func fillsCanvasAtZoomOne() {
        let rect = StoryPhotoFraming().drawRect(imageSize: CGSize(width: 1000, height: 1000))
        #expect(rect == CGRect(x: -420, y: 0, width: 1920, height: 1920))
    }

    @Test func zoomScalesAroundCenter() {
        let framing = StoryPhotoFraming(zoom: 2)
        let rect = framing.drawRect(imageSize: CGSize(width: 1080, height: 1920))
        #expect(rect == CGRect(x: -540, y: -960, width: 2160, height: 3840))
    }

    @Test func offsetIsClamped() {
        let framing = StoryPhotoFraming(zoom: 2, offset: CGSize(width: 5000, height: 0))
        let clamped = framing.clamped(imageSize: CGSize(width: 1080, height: 1920))
        #expect(clamped.offset.width == 540)
        #expect(clamped.drawRect(imageSize: CGSize(width: 1080, height: 1920)).minX == 0)
    }

    @Test func zoomIsClamped() {
        let size = CGSize(width: 1080, height: 1920)
        #expect(StoryPhotoFraming(zoom: 0.5).clamped(imageSize: size).zoom == 1)
        #expect(StoryPhotoFraming(zoom: 9).clamped(imageSize: size).zoom == 4)
    }

    @Test func photoRendersCanvasSize() async throws {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let image = UIGraphicsImageRenderer(size: CGSize(width: 300, height: 300), format: format).image { ctx in
            UIColor.red.setFill()
            ctx.fill(CGRect(x: 0, y: 0, width: 300, height: 300))
        }
        let data = try #require(await StoryMediaPrep.photo(image, framing: .init()))
        let size = try #require(SocialAPI.imageSize(data))
        #expect(size.width == 1080)
        #expect(size.height == 1920)
    }
}
