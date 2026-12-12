import SwiftUI
import Testing
@testable import Dartiqo

struct StoryCanvasGeometryTests {
    @Test func fitsTallContainer() {
        let g = StoryCanvasGeometry(container: CGSize(width: 390, height: 844))
        #expect(g.frame.width == 390)
        #expect(abs(g.frame.height - 693.33) < 0.01)
        #expect(abs(g.frame.minY - 75.33) < 0.01)
        #expect(abs(g.k - 0.3611) < 0.0001)
    }

    @Test func fitsWideContainer() {
        let g = StoryCanvasGeometry(container: CGSize(width: 1000, height: 1000))
        #expect(g.frame.height == 1000)
        #expect(g.frame.width == 562.5)
        #expect(g.frame.minX == 218.75)
    }

    @Test func pointScales() {
        let g = StoryCanvasGeometry(container: CGSize(width: 540, height: 960))
        let p = g.point(x: 0.5, y: 0.25)
        #expect(p == CGPoint(x: 270, y: 240))
        #expect(g.k == 0.5)
    }

    @Test func hexColor() {
        #expect(Color(storyHex: "#FFCC00") != nil)
        #expect(Color(storyHex: "FFCC00") == nil)
        #expect(Color(storyHex: "#GGGGGG") == nil)
    }

    /// Rozměry sdílené s builderem (fáze 3) jsou v metrikách, ne jako čísla ve vrstvách.
    @Test func metrics() {
        #expect(StoryCanvasMetrics.stickerPadding == 36)
        #expect(StoryCanvasMetrics.textCornerRadius == 20)
    }
}
