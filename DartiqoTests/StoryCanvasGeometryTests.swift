import SwiftUI
import Testing
@testable import Dartiqo

struct StoryCanvasGeometryTests {
    /// Vysoký telefon: plátno pokryje výšku, do stran přečnívá (záporné `minX`).
    @Test func fillsTallContainer() {
        let g = StoryCanvasGeometry(container: CGSize(width: 390, height: 844))
        #expect(abs(g.k - 844.0 / 1920) < 0.0001)
        #expect(g.frame.height == 844)
        #expect(abs(g.frame.width - 1080 * 844.0 / 1920) < 0.0001)
        #expect(abs(g.frame.minX - (390 - g.frame.width) / 2) < 0.0001)
        #expect(g.frame.minX < 0)
        #expect(g.frame.minY == 0)
        #expect(g.visibleRect.minX > 0)
        #expect(abs(g.visibleRect.height - 1920) < 0.0001)
        #expect(abs(g.visibleRect.midX - 540) < 0.0001)
    }

    /// Široký prostor: plátno pokryje šířku, nahoře a dole přečnívá, vystředěné svisle.
    @Test func fillsWideContainer() {
        let g = StoryCanvasGeometry(container: CGSize(width: 1000, height: 1000))
        #expect(g.frame.width == 1000)
        #expect(abs(g.frame.height - 1000 * 1920.0 / 1080) < 0.0001)
        #expect(abs(g.frame.midY - 500) < 0.0001)
        #expect(g.frame.minY < 0)
        #expect(abs(g.visibleRect.width - 1080) < 0.0001)
        #expect(abs(g.visibleRect.height - 1080) < 0.0001)
        #expect(abs(g.visibleRect.midY - 960) < 0.0001)
    }

    @Test func pointScales() {
        let g = StoryCanvasGeometry(container: CGSize(width: 540, height: 960))
        let p = g.point(x: 0.5, y: 0.25)
        #expect(p == CGPoint(x: 270, y: 240))
        #expect(g.k == 0.5)
        // Střed plátna je vždy střed containeru, i když plátno přečnívá.
        let tall = StoryCanvasGeometry(container: CGSize(width: 390, height: 844))
        let center = tall.point(x: 0.5, y: 0.5)
        #expect(abs(tall.frame.minX + center.x - 195) < 0.0001)
        #expect(abs(tall.frame.minY + center.y - 422) < 0.0001)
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
