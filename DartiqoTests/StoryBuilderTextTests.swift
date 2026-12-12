import SwiftUI
import Testing
@testable import Dartiqo

@MainActor
struct StoryBuilderTextTests {
    private static func text(_ layer: SocialStoryLayer?) -> SocialStoryText? {
        guard case .text(let text)? = layer?.content else { return nil }
        return text
    }

    @Test func addTextDefaults() throws {
        let model = StoryBuilderModel()
        model.addText()
        #expect(model.layers.count == 1)
        let layer = try #require(model.layers.first)
        let text = try #require(Self.text(layer))
        #expect(text.font == .classic)
        #expect(text.color == "#FFFFFF")
        #expect(text.background == .none)
        #expect(text.align == .center)
        #expect(text.size == 64)
        #expect(text.width == 800)
        #expect(layer.x == 0.5)
        #expect(layer.y == 0.4)
        #expect(layer.scale == 1)
        #expect(layer.rotation == 0)
        #expect(layer.z == 0)
        #expect(model.editingID == layer.id)
        #expect(model.selectedID == layer.id)
    }

    /// Výchozí text i s podkladem se vejde do viditelné části plátna na nejužším iPhonu (402 × 874).
    @Test func defaultTextFitsNarrowestPhone() throws {
        let model = StoryBuilderModel()
        model.addText()
        let text = try #require(Self.text(model.layers.first))
        let visible = StoryCanvasGeometry(container: CGSize(width: 402, height: 874)).visibleRect
        #expect(text.width + 2 * StoryCanvasMetrics.textPadding <= visible.width)
        #expect(StoryCanvasGeometry.safeZone == visible)
        #expect(StoryCanvasGeometry.maxSafeTextWidth + 2 * StoryCanvasMetrics.textPadding <= visible.width)
    }

    @Test func emptyTextIsDropped() throws {
        let model = StoryBuilderModel()
        model.addText()
        let id = try #require(model.editingID)
        model.updateText(id) { $0.text = "   " }
        model.finishEditing()
        #expect(model.layers.isEmpty)
        #expect(model.editingID == nil)
        #expect(model.selectedID == nil)
    }

    @Test func filledTextStaysAfterFinishing() throws {
        let model = StoryBuilderModel()
        model.addText()
        let id = try #require(model.editingID)
        model.updateText(id) { $0.text = "Ahoj" }
        model.finishEditing()
        #expect(model.layers.count == 1)
        #expect(Self.text(model.layers.first)?.text == "Ahoj")
        #expect(model.editingID == nil)
        model.beginEditing(id)
        #expect(model.editingID == id)
    }

    @Test func textIsCappedAt500() throws {
        let model = StoryBuilderModel()
        model.addText()
        let id = try #require(model.editingID)
        model.updateText(id) { $0.text = String(repeating: "a", count: 600) }
        #expect(Self.text(model.layers.first)?.text.count == StoryBuilderModel.maxText)
        #expect(StoryBuilderModel.maxText == 500)

        // Server počítá znaky jako kódové body (mb_strlen): rodina se ZWJ má 7 bodů.
        let family = "👨‍👩‍👧‍👦"
        #expect(family.unicodeScalars.count == 7)
        model.updateText(id) { $0.text = String(repeating: family, count: 200) }
        let capped = try #require(Self.text(model.layers.first)?.text)
        #expect(capped.unicodeScalars.count <= StoryBuilderModel.maxText)
        #expect(capped.unicodeScalars.count == 497)
        #expect(capped.count == 71)
        #expect(capped.last.map(String.init) == family)
    }

    @Test func layerLimit() throws {
        let model = StoryBuilderModel()
        for index in 0..<StoryBuilderModel.maxLayers {
            model.addText()
            let id = try #require(model.editingID)
            model.updateText(id) { $0.text = "Text \(index)" }
        }
        #expect(model.layers.count == 30)
        model.addText()
        #expect(model.layers.count == 30)
        #expect(StoryBuilderModel.maxLayers == 30)
    }

    @Test func bringToFrontRaisesZ() throws {
        let model = StoryBuilderModel()
        model.addText()
        let first = try #require(model.editingID)
        model.updateText(first) { $0.text = "První" }
        model.addText()
        let second = try #require(model.editingID)
        model.updateText(second) { $0.text = "Druhá" }
        model.finishEditing()
        #expect(model.layers.first { $0.id == second }!.z > model.layers.first { $0.id == first }!.z)
        model.bringToFront(first)
        let firstZ = try #require(model.layers.first { $0.id == first }?.z)
        #expect(model.layers.allSatisfy { $0.id == first || $0.z < firstZ })
    }
}
