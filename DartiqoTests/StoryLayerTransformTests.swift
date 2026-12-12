import CoreGraphics
import Foundation
import Testing
@testable import Dartiqo

struct StoryLayerTransformTests {
    private static let canvas = CGSize(width: 540, height: 960)

    @Test func moveConvertsToFractions() {
        let result = StoryLayerTransform.moved(x: 0.5, y: 0.5, by: CGSize(width: 54, height: -96), canvas: Self.canvas)
        #expect(abs(result.x - 0.6) < 1e-9)
        #expect(abs(result.y - 0.4) < 1e-9)
        #expect(!result.snapX)
        #expect(!result.snapY)
    }

    @Test func moveClampsToCanvas() {
        let result = StoryLayerTransform.moved(x: 0.9, y: 0.1, by: CGSize(width: 500, height: -500), canvas: Self.canvas)
        #expect(result.x == 1.0)
        #expect(result.y == 0.0)
    }

    @Test func snapsToCenter() {
        // 0.49 + 2.7 / 540 = 0.495, do 0.015 od středu.
        let result = StoryLayerTransform.moved(x: 0.49, y: 0.3, by: CGSize(width: 2.7, height: 0), canvas: Self.canvas)
        #expect(result.x == 0.5)
        #expect(result.snapX)
        #expect(!result.snapY)
        #expect(abs(result.y - 0.3) < 1e-9)
    }

    @Test func scaleClamped() {
        #expect(StoryLayerTransform.scaled(1, by: 10) == 4)
        #expect(StoryLayerTransform.scaled(1, by: 0.1) == 0.3)
        #expect(StoryLayerTransform.scaled(2, by: 1.5) == 3)
    }

    @Test func rotationNormalized() {
        let rotation = StoryLayerTransform.rotated(3, by: 1)
        #expect(rotation > -Double.pi && rotation <= Double.pi)
        #expect(abs(rotation - (4 - 2 * Double.pi)) < 1e-9)
    }

    @Test func trashHit() {
        let center = CGPoint(x: 200, y: 700)
        #expect(StoryLayerTransform.isOverTrash(CGPoint(x: 200, y: 660), trashCenter: center))
        #expect(!StoryLayerTransform.isOverTrash(CGPoint(x: 250, y: 700), trashCenter: center))
    }

    // MARK: - Model

    @MainActor @Test func transformChangesLayer() throws {
        let model = StoryBuilderModel()
        model.addText()
        let id = try #require(model.layers.first?.id)
        model.updateText(id) { $0.text = "Ahoj" }
        model.finishEditing()
        model.transform(id) {
            $0.x = 0.2
            $0.rotation = 1
        }
        #expect(model.layers.first?.x == 0.2)
        #expect(model.layers.first?.rotation == 1)
    }

    @MainActor @Test func removeDropsLayerAndSelection() throws {
        let model = StoryBuilderModel()
        model.addText()
        let id = try #require(model.layers.first?.id)
        model.updateText(id) { $0.text = "Ahoj" }
        model.finishEditing()
        model.selectedID = id
        model.remove(id)
        #expect(model.layers.isEmpty)
        #expect(model.selectedID == nil)
    }
}
