import SwiftUI
import Testing
@testable import Dartiqo

@MainActor
struct StoryBuilderStickerTests {
    @Test func addStickerDefaults() throws {
        let model = StoryBuilderModel()
        model.addText()
        model.finishEditing()
        model.layers.append(SocialStoryLayer(
            id: "a", x: 0.5, y: 0.5, scale: 1, rotation: 0, z: 4, variant: .light, content: .emoji("🎯")
        ))
        #expect(model.addSticker(.hashtag("darts")))
        let layer = try #require(model.layers.last)
        #expect(layer.content == .hashtag("darts"))
        #expect(layer.x == 0.5)
        #expect(layer.y == 0.5)
        #expect(layer.scale == 1)
        #expect(layer.rotation == 0)
        #expect(layer.variant == .light)
        #expect(layer.z == 5)
        #expect(model.selectedID == nil)
        #expect(model.editingID == nil)
    }

    @Test func stickerLimits() {
        let model = StoryBuilderModel()
        for _ in 0..<10 { #expect(model.addSticker(.playWithMe)) }
        #expect(model.addSticker(.playWithMe) == false)
        #expect(model.layers.count == 10)
        #expect(model.stickerBlock(for: .playWithMe) == .dartiqo)
        #expect(model.addSticker(.emoji("🎯")))
        while model.layers.count < StoryBuilderModel.maxLayers { model.addSticker(.emoji("🎯")) }
        #expect(model.layers.count == 30)
        #expect(model.stickerBlock(for: .emoji("🎯")) == .layers)
        #expect(model.addSticker(.emoji("🎯")) == false)
    }

    @Test func cycleVariantOrder() throws {
        let model = StoryBuilderModel()
        model.addSticker(.hashtag("darts"))
        let id = try #require(model.layers.first?.id)
        model.cycleVariant(id)
        #expect(model.layers[0].variant == .dark)
        model.cycleVariant(id)
        #expect(model.layers[0].variant == .translucent)
        model.cycleVariant(id)
        #expect(model.layers[0].variant == .light)
    }

    @Test func emojiIgnoresTap() throws {
        let model = StoryBuilderModel()
        model.addSticker(.emoji("🎯"))
        let id = try #require(model.layers.first?.id)
        model.tapLayer(id)
        #expect(model.layers[0].variant == .light)
    }

    @Test func tapStickerCycles() throws {
        let model = StoryBuilderModel()
        model.addSticker(.hashtag("darts"))
        let id = try #require(model.layers.first?.id)
        model.tapLayer(id)
        #expect(model.layers[0].variant == .dark)
        #expect(model.editingID == nil)
    }

    @Test func tapTextEdits() throws {
        let model = StoryBuilderModel()
        model.addText()
        model.updateText(try #require(model.layers.first?.id)) { $0.text = "Ahoj" }
        model.finishEditing()
        let id = try #require(model.layers.first?.id)
        #expect(model.editingID == nil)
        model.tapLayer(id)
        #expect(model.editingID == id)
    }

    @Test func addStickerLeavesNoSelection() {
        let model = StoryBuilderModel()
        model.addSticker(.emoji("🎯"))
        #expect(model.selectedID == nil)
    }

    @Test func tapStickerDropsEmptyTextAndCycles() throws {
        let model = StoryBuilderModel()
        model.addSticker(.hashtag("darts"))
        let sticker = try #require(model.layers.first?.id)
        model.addText()
        #expect(model.layers.count == 2)
        model.tapLayer(sticker)
        #expect(model.layers.count == 1)
        #expect(model.editingID == nil)
        #expect(model.selectedID == nil)
        #expect(model.layers[0].variant == .dark)
    }

    @Test func cycledVariantIsUploaded() throws {
        let model = StoryBuilderModel()
        model.addSticker(.hashtag("darts"))
        let id = try #require(model.layers.first?.id)
        model.cycleVariant(id)
        let json = try #require(model.layers[0].uploadJSON)
        let style = try #require(json["style"] as? [String: Any])
        #expect(style["variant"] as? String == "dark")
    }

    @Test func textIgnoresCycleVariant() throws {
        let model = StoryBuilderModel()
        model.addText()
        let id = try #require(model.layers.first?.id)
        model.cycleVariant(id)
        #expect(model.layers[0].variant == .light)
    }
}
