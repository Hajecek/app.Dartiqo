import CoreGraphics
import Foundation
import Testing
@testable import Dartiqo

/// `StoryCanvas.hitLayer`: obrácené `storyPlacement` (pozice, zvětšení, otočení) a výběr nejvyšší vrstvy s akcí.
struct StoryLayerHitTests {
    /// Plátno 1:1 (k = 1, počátek v nule): body plátna jsou body obrazovky.
    private let geometry = StoryCanvasGeometry(container: CGSize(width: 1080, height: 1920))

    private func layer(
        _ id: String,
        x: Double = 0.5,
        y: Double = 0.5,
        scale: Double = 1,
        rotation: Double = 0,
        z: Int = 1,
        content: SocialStoryLayer.Content = .hashtag("darts")
    ) -> SocialStoryLayer {
        SocialStoryLayer(id: id, x: x, y: y, scale: scale, rotation: rotation, z: z, variant: .light, content: content)
    }

    private func hit(_ point: CGPoint, _ layers: [SocialStoryLayer], sizes: [String: CGSize]) -> String? {
        StoryCanvas.hitLayer(at: point, layers: layers, sizes: sizes, geometry: geometry)?.id
    }

    @Test func plainHit() {
        let layers = [layer("a")]
        let sizes = ["a": CGSize(width: 200, height: 100)]
        #expect(hit(CGPoint(x: 540, y: 960), layers, sizes: sizes) == "a")
        #expect(hit(CGPoint(x: 540 + 99, y: 960 - 49), layers, sizes: sizes) == "a")
    }

    @Test func miss() {
        let layers = [layer("a")]
        let sizes = ["a": CGSize(width: 200, height: 100)]
        #expect(hit(CGPoint(x: 540 + 101, y: 960), layers, sizes: sizes) == nil)
        #expect(hit(CGPoint(x: 540, y: 960 + 51), layers, sizes: sizes) == nil)
        #expect(hit(CGPoint(x: 10, y: 10), layers, sizes: sizes) == nil)
    }

    /// Bod uvnitř otočeného obdélníku, ale mimo neotočený (a naopak).
    @Test func rotatedLayer() {
        let sizes = ["a": CGSize(width: 200, height: 100)]
        let upright = [layer("a", rotation: .pi / 2)]
        #expect(hit(CGPoint(x: 540, y: 960 + 90), upright, sizes: sizes) == "a")
        #expect(hit(CGPoint(x: 540 + 90, y: 960), upright, sizes: sizes) == nil)

        // `rotationEffect` s kladným úhlem otáčí po směru hodin (osa y dolů): pravý konec tyče klesne.
        let barSizes = ["b": CGSize(width: 200, height: 20)]
        let end = CGPoint(x: 540 + 90 * cos(Double.pi / 6), y: 960 + 90 * sin(Double.pi / 6))
        #expect(hit(end, [layer("b", rotation: .pi / 6)], sizes: barSizes) == "b")
        #expect(hit(end, [layer("b", rotation: -.pi / 6)], sizes: barSizes) == nil)
        #expect(hit(end, [layer("b")], sizes: barSizes) == nil)
    }

    @Test func scaledLayer() {
        let sizes = ["a": CGSize(width: 200, height: 100)]
        #expect(hit(CGPoint(x: 540 + 180, y: 960), [layer("a", scale: 2)], sizes: sizes) == "a")
        #expect(hit(CGPoint(x: 540 + 210, y: 960), [layer("a", scale: 2)], sizes: sizes) == nil)
        #expect(hit(CGPoint(x: 540 + 60, y: 960), [layer("a", scale: 0.5)], sizes: sizes) == nil)
        #expect(hit(CGPoint(x: 540 + 40, y: 960), [layer("a", scale: 0.5)], sizes: sizes) == "a")
    }

    /// Překryv: vyhraje vyšší `z` bez ohledu na pořadí v poli.
    @Test func overlapResolvedByZ() {
        let sizes = ["low": CGSize(width: 300, height: 300), "high": CGSize(width: 100, height: 100)]
        let layers = [layer("high", z: 5), layer("low", z: 1)]
        #expect(hit(CGPoint(x: 540, y: 960), layers, sizes: sizes) == "high")
        #expect(hit(CGPoint(x: 540, y: 960), layers.reversed(), sizes: sizes) == "high")
        // Mimo horní vrstvu, ale na spodní.
        #expect(hit(CGPoint(x: 540 + 120, y: 960), layers, sizes: sizes) == "low")
    }

    /// Vrstva bez akce (emoji, čas) se přeskočí, i když leží nahoře.
    @Test func noActionLayerIgnored() {
        let sizes = ["m": CGSize(width: 200, height: 100), "e": CGSize(width: 300, height: 300), "t": CGSize(width: 300, height: 300)]
        let mention = layer("m", z: 1, content: .mention(username: "jana", publicId: "j1"))
        let emoji = layer("e", z: 9, content: .emoji("🎯"))
        let time = layer("t", z: 8, content: .time(.now))
        #expect(hit(CGPoint(x: 540, y: 960), [mention, emoji, time], sizes: sizes) == "m")
        #expect(hit(CGPoint(x: 540, y: 960), [emoji, time], sizes: sizes) == nil)
    }

    /// Nezměřená vrstva se nedá trefit.
    @Test func unmeasuredLayerIgnored() {
        #expect(hit(CGPoint(x: 540, y: 960), [layer("a")], sizes: [:]) == nil)
    }

    /// Menší plátno (k = 0.5): střed vrstvy z `geometry.center`, rozměry v bodech obrazovky.
    @Test func usesGeometryCenter() {
        let small = StoryCanvasGeometry(container: CGSize(width: 540, height: 960))
        let layers = [layer("a", x: 0.25, y: 0.75)]
        let sizes = ["a": CGSize(width: 100, height: 50)]
        #expect(StoryCanvas.hitLayer(at: CGPoint(x: 135 + 45, y: 720), layers: layers, sizes: sizes, geometry: small)?.id == "a")
        #expect(StoryCanvas.hitLayer(at: CGPoint(x: 135 + 55, y: 720), layers: layers, sizes: sizes, geometry: small) == nil)
    }
}
