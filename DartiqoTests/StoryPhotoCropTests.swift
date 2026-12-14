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
        #expect(StoryPhotoFraming(zoom: 0.1).clamped(imageSize: size).zoom == StoryPhotoFraming().fitZoom(imageSize: size))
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

    @Test func fittedPhotoIsWhollyOnCanvas() {
        let size = CGSize(width: 3000, height: 2000)
        let fitted = StoryPhotoFraming().fitted(imageSize: size)
        let rect = fitted.drawRect(imageSize: size)
        #expect(abs(rect.width - 1080) < 0.5)
        #expect(rect.minY >= 0 && rect.maxY <= 1920)
        #expect(!fitted.fills(imageSize: size))
    }

    @Test func quarterTurnKeepsFilling() {
        let size = CGSize(width: 3000, height: 2000)
        let turned = StoryPhotoFraming().rotatedQuarter(imageSize: size)
        #expect(turned.rotation == 90)
        #expect(turned.fills(imageSize: size))
        // Otočená fotka (2000 × 3000 na výšku) pokryje plátno: po otočení je drawRect výška šířkou.
        let rect = turned.drawRect(imageSize: size)
        #expect(rect.height >= 1080 - 0.5)
        #expect(rect.width >= 1920 - 0.5)
    }

    @Test func rotatedFillCoversCorners() {
        let size = CGSize(width: 1080, height: 1920)
        let start = StoryPhotoFraming()
        // Gesto: otočení o 20° a posun daleko ke kraji, vyplňující fotka musí plátno krýt dál.
        let framing = StoryPhotoFraming.gestured(from: start, translation: CGSize(width: 400, height: 900),
                                                 magnification: 1, rotation: 20, k: 1, imageSize: size)
        #expect(framing.fills(imageSize: size))
        let rect = framing.drawRect(imageSize: size)
        let radians = framing.rotation * .pi / 180
        // Každý roh plátna leží uvnitř otočené fotky.
        for corner in [CGPoint(x: 0, y: 0), CGPoint(x: 1080, y: 0), CGPoint(x: 0, y: 1920), CGPoint(x: 1080, y: 1920)] {
            let dx = corner.x - rect.midX, dy = corner.y - rect.midY
            let x = dx * cos(-radians) - dy * sin(-radians)
            let y = dx * sin(-radians) + dy * cos(-radians)
            #expect(abs(x) <= rect.width / 2 + 0.5)
            #expect(abs(y) <= rect.height / 2 + 0.5)
        }
    }

    @Test func fitPhotoRendersCanvasSize() async throws {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let image = UIGraphicsImageRenderer(size: CGSize(width: 600, height: 300), format: format).image { ctx in
            UIColor.blue.setFill()
            ctx.fill(CGRect(x: 0, y: 0, width: 600, height: 300))
        }
        let framing = StoryPhotoFraming().fitted(imageSize: image.size).rotatedQuarter(imageSize: image.size)
        let data = try #require(await StoryMediaPrep.photo(image, framing: framing))
        let size = try #require(SocialAPI.imageSize(data))
        #expect(size.width == 1080)
        #expect(size.height == 1920)
    }
}
