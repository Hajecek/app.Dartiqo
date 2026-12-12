import SwiftUI
import Testing
@testable import Dartiqo

@MainActor
struct StoryBackgroundDesignTests {
    /// Palety ve stejném pořadí jako `DESIGN_PALETTES` na serveru (Task 8a).
    private static let serverPalettes = [
        "coral-prism", "neon-contour", "lime-ripple", "coral-night", "lavender-haze", "olive-glow",
        "ice-spectrum", "rose-heat", "iridescent-swirl", "signal-arcs", "album-crate", "party-glow",
        "signal-green", "coral-sweep", "ember-tide", "mint-silk", "neon-poster",
    ]
    /// `DESIGN_STYLES` na serveru (Task 8a).
    private static let serverStyles = ["liquid", "rings", "edges", "corners", "ribbon", "arcs", "glow", "signal", "sweep", "tide"]

    @Test func keyRoundTrip() throws {
        let design = try #require(StoryBackgroundDesign(key: "rings.coral-prism.flow"))
        #expect(design.key == "rings.coral-prism.flow")
        #expect(design.style == .rings)
        #expect(design.palette.id == "coral-prism")
        #expect(design.motion == .flow)
        #expect(StoryBackgroundDesign(key: "rings.coral-prism") == nil)
        #expect(StoryBackgroundDesign(key: "rings.nope.flow") == nil)
        #expect(StoryBackgroundDesign(key: "x.signal-green.still") == nil)
        #expect(StoryBackgroundDesign(key: "rings.coral-prism.fast") == nil)
        #expect(StoryBackgroundDesign(key: "rings.coral-prism.flow.x") == nil)
    }

    @Test func paletteData() throws {
        let palettes = Theme.storyPalettes
        #expect(palettes.map(\.id) == Self.serverPalettes)
        for palette in palettes {
            #expect(palette.colors.count == 5, "\(palette.id)")
            for hex in palette.colors + [palette.base] {
                #expect(Color.storyRGB(hex) != nil, "\(palette.id): \(hex)")
            }
            #expect(!palette.name.isEmpty)
        }
        let green = try #require(palettes.first { $0.id == "signal-green" })
        #expect(green.colors == ["#4434B0", "#5D82E4", "#8FD8C6", "#5E9C34", "#447E24"])
        #expect(green.base == "#1E1D25")
    }

    @Test func legacyKeysResolve() {
        let map = [
            "dusk": "liquid.lavender-haze.still",
            "ember": "glow.ember-tide.still",
            "ocean": "sweep.ice-spectrum.still",
            "forest": "rings.signal-green.still",
            "violet": "ribbon.party-glow.still",
            "steel": "edges.lavender-haze.still",
            "sunrise": "arcs.coral-sweep.still",
            "night": "signal.signal-arcs.still",
        ]
        for (old, new) in map {
            #expect(StoryBackgroundDesign.resolve(old).key == new, "\(old)")
        }
        #expect(StoryBackgroundDesign.resolve("tide.mint-silk.flow").key == "tide.mint-silk.flow")
        #expect(StoryBackgroundDesign.resolve("nesmysl") == .default)
        #expect(StoryBackgroundDesign.resolve("") == .default)
        #expect(StoryBackgroundDesign.default.key == "liquid.signal-green.flow")
    }

    @Test func stylesMatchServer() {
        #expect(StoryBackgroundStyle.allCases.map(\.rawValue) == Self.serverStyles)
    }

    @Test func draftCarriesDesignKey() async throws {
        let model = StoryBuilderModel()
        let design = try #require(StoryBackgroundDesign(key: "tide.ember-tide.still"))
        model.setDesign(design)
        #expect(model.design == design)
        let draft = try #require(await model.makeDraft())
        #expect(draft.background == .gradient("tide.ember-tide.still"))
    }

    /// Nový builder začíná výchozím návrhem a ten se nepočítá jako obsah.
    @Test func builderStartsWithDefaultDesign() {
        let model = StoryBuilderModel()
        #expect(model.background == .gradient("liquid.signal-green.flow"))
        #expect(model.design == .default)
        #expect(model.hasContent == false)
    }
}
