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
    /// Klíč v2 z testů serveru (Task 9a).
    private static let v2Key = "rings.flow.c24a3a22cf6e3c8cf086a8f6d2d6ff1c1214.095100095080035055050"

    @Test func v2RoundTrip() throws {
        let design = try #require(StoryBackgroundDesign(key: Self.v2Key))
        #expect(design.style == .rings)
        #expect(design.motion == .flow)
        #expect(design.colors == ["#C24A3A", "#22CF6E", "#3C8CF0", "#86A8F6", "#D2D6FF"])
        #expect(design.base == "#1C1214")
        #expect(design.params == StoryBackgroundParams(bands: 0.95, fill: 1, warp: 0.95, blur: 0.8, angle: -0.3, grain: 0.55, motion: 0.5))
        #expect(design.key == Self.v2Key)
    }

    @Test func v2Strict() {
        #expect(StoryBackgroundDesign(key: Self.v2Key) != nil)
        // Trojice 101.
        #expect(StoryBackgroundDesign(key: "rings.flow.c24a3a22cf6e3c8cf086a8f6d2d6ff1c1214.101100095080035055050") == nil)
        // Velká písmena.
        #expect(StoryBackgroundDesign(key: "rings.flow.C24A3A22cf6e3c8cf086a8f6d2d6ff1c1214.095100095080035055050") == nil)
        // 35 hex znaků.
        #expect(StoryBackgroundDesign(key: "rings.flow.c24a3a22cf6e3c8cf086a8f6d2d6ff1c121.095100095080035055050") == nil)
        // Chybějící část.
        #expect(StoryBackgroundDesign(key: "rings.flow.c24a3a22cf6e3c8cf086a8f6d2d6ff1c1214") == nil)
        #expect(StoryBackgroundDesign(key: "rings.c24a3a22cf6e3c8cf086a8f6d2d6ff1c1214.095100095080035055050") == nil)
        // Neznámý styl, pohyb, nečíselné parametry, 20 číslic.
        #expect(StoryBackgroundDesign(key: "x.flow.c24a3a22cf6e3c8cf086a8f6d2d6ff1c1214.095100095080035055050") == nil)
        #expect(StoryBackgroundDesign(key: "rings.fast.c24a3a22cf6e3c8cf086a8f6d2d6ff1c1214.095100095080035055050") == nil)
        #expect(StoryBackgroundDesign(key: "rings.flow.c24a3a22cf6e3c8cf086a8f6d2d6ff1c1214.0951000950800350550+0") == nil)
        #expect(StoryBackgroundDesign(key: "rings.flow.c24a3a22cf6e3c8cf086a8f6d2d6ff1c1214.09510009508003505505") == nil)
        // Klíč z Task 8a není v2.
        #expect(StoryBackgroundDesign(key: "rings.coral-prism.flow") == nil)
    }

    @Test func paramsEncode() {
        func digits(_ params: StoryBackgroundParams) -> String {
            var design = StoryBackgroundDesign.default
            design.params = params
            return String(design.key.split(separator: ".")[3])
        }
        var params = StoryBackgroundParams.default
        params.angle = -1
        #expect(digits(params).dropFirst(12).prefix(3) == "000")
        params.angle = 1
        #expect(digits(params).dropFirst(12).prefix(3) == "100")
        params.angle = -0.15
        #expect(digits(params).dropFirst(12).prefix(3) == "042")
        params.angle = -3
        #expect(digits(params).dropFirst(12).prefix(3) == "000")
        // Mimo rozsah se ořízne, setiny se zaokrouhlí.
        let wild = StoryBackgroundParams(bands: 1.7, fill: -0.4, warp: 0.304, blur: 0.956, angle: 2, grain: 0.35, motion: 0.5)
        #expect(digits(wild) == "100000030096100035050")
        #expect(digits(.default) == "050050030095050035050")
    }

    @Test func resolvesOldKeys() throws {
        let palette = try #require(Theme.storyPalettes.first { $0.id == "ember-tide" })
        let fromPhase3 = StoryBackgroundDesign.resolve("tide.ember-tide.still")
        #expect(fromPhase3.style == .tide)
        #expect(fromPhase3.motion == .still)
        #expect(fromPhase3.colors == palette.colors)
        #expect(fromPhase3.base == palette.base)
        #expect(fromPhase3.params == .default)

        let lavender = try #require(Theme.storyPalettes.first { $0.id == "lavender-haze" })
        let old = StoryBackgroundDesign.resolve("dusk")
        #expect(old.style == .liquid)
        #expect(old.motion == .still)
        #expect(old.colors == lavender.colors)
        #expect(old.base == lavender.base)
        #expect(old.params == .default)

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
            #expect(StoryBackgroundDesign.resolve(old) == StoryBackgroundDesign.resolve(new), "\(old)")
        }
        #expect(StoryBackgroundDesign.resolve(Self.v2Key).key == Self.v2Key)
        #expect(StoryBackgroundDesign.resolve("liquid.signal-green.flow") == .default)
        #expect(StoryBackgroundDesign.resolve("nesmysl") == .default)
        #expect(StoryBackgroundDesign.resolve("") == .default)
    }

    @Test func presets() throws {
        let presets = Theme.storyPresets
        #expect(presets.count == 19)
        #expect(Set(presets.map(\.id)).count == 19)
        #expect(presets.first?.id == "signal-waves")
        #expect(presets.last?.id == "rose-liquid")
        let neon = try #require(presets.first { $0.id == "neon-rings" })
        let contour = try #require(Theme.storyPalettes.first { $0.id == "neon-contour" })
        #expect(neon.design.style == .rings)
        #expect(neon.design.colors == contour.colors)
        #expect(neon.design.base == "#222121")
        #expect(neon.design.params.angle == -0.12)
        #expect(neon.design.params == StoryBackgroundParams(bands: 0.55, fill: 0.7, warp: 0.5, blur: 0.85, angle: -0.12, grain: 0.5, motion: 0.5))
        // Hotové návrhy z tabulky: styl, paleta.
        let palettes = [
            "signal-green", "signal-arcs", "coral-sweep", "ember-tide", "neon-poster", "mint-silk", "iridescent-swirl",
            "party-glow", "album-crate", "coral-prism", "neon-contour", "lime-ripple", "olive-glow", "neon-contour",
            "coral-night", "lavender-haze", "neon-contour", "ice-spectrum", "rose-heat",
        ]
        for (preset, paletteID) in zip(presets, palettes) {
            let palette = try #require(Theme.storyPalettes.first { $0.id == paletteID })
            #expect(preset.design.colors == palette.colors, "\(preset.id)")
        }
        for preset in presets {
            #expect(!preset.name.isEmpty)
            #expect(StoryBackgroundDesign(key: preset.design.key) != nil, "\(preset.id)")
        }
        #expect(Theme.storyBases.map(\.hex) == ["#1F1F1F", "#141414", "#262521", "#232239"])
    }

    @Test func reversedSwapsColors() {
        let design = StoryBackgroundDesign.default
        let reversed = design.reversed()
        #expect(reversed.colors == design.colors.reversed())
        #expect(reversed.base == design.base)
        #expect(reversed.style == design.style)
        #expect(reversed.params == design.params)
        #expect(reversed.reversed() == design)
    }

    @Test func randomIsValid() throws {
        var generator = SeededGenerator(seed: 42)
        let presets = Theme.storyPresets.map(\.design.params)
        for _ in 0..<50 {
            let design = StoryBackgroundDesign.random(using: &generator)
            let decoded = try #require(StoryBackgroundDesign(key: design.key))
            #expect(decoded.key == design.key)
            #expect(decoded.colors.count == 5)
            #expect(design.params.bands >= presets.map(\.bands).min()! && design.params.bands <= presets.map(\.bands).max()!)
            #expect(design.params.angle >= presets.map(\.angle).min()! && design.params.angle <= presets.map(\.angle).max()!)
        }
    }

    @Test func hexFromColor() {
        #expect(Color(red: 1, green: 0, blue: 0).storyHex == "#FF0000")
        #expect(Color(storyHex: "#C24A3A")?.storyHex == "#C24A3A")
        // Display P3 červená je mimo sRGB: složky se ořežou do platného hexu.
        let p3 = Color(.displayP3, red: 1, green: 0, blue: 0).storyHex
        #expect(p3 == "#FF0000")
        #expect(Color.storyRGB(p3) != nil)
        // Rozšířený rozsah (> 1) se také ořeže.
        #expect(Color(.sRGB, red: 1.4, green: -0.2, blue: 0.5).storyHex == "#FF0080")
    }

    @Test func nonFiniteParamsEncode() {
        var design = StoryBackgroundDesign.default
        design.params = StoryBackgroundParams(bands: .nan, fill: .infinity, warp: -.infinity, blur: 0.95, angle: .nan, grain: 0.35, motion: 0.5)
        #expect(String(design.key.split(separator: ".")[3]) == "000000000095050035050")
        #expect(StoryBackgroundDesign(key: design.key) != nil)
    }

    /// Změna rychlosti v t = 120 s nezmění fázi v tom okamžiku, dál běží novou rychlostí.
    @Test func phaseContinuousOnMotionChange() {
        var phase = StoryBackgroundPhase(motion: 0.5)
        let before = phase.phase(at: 120)
        #expect(abs(before - 0.0) < 1e-9)  // 120 × 0.5 / 10 = 6 celých cyklů
        let at = phase.phase(at: 121.3)
        phase.setMotion(0.9, at: 121.3)
        #expect(abs(phase.phase(at: 121.3) - at) < 1e-9)
        // Další 2 s rychlostí 0.9: +0.18 cyklu.
        let later = phase.phase(at: 123.3)
        #expect(abs(later - (at + 0.18).truncatingRemainder(dividingBy: 1)) < 1e-9)

        var change = StoryBackgroundPhase(motion: 0.2)
        let still = change.phase(at: 120)
        change.setMotion(1, at: 120)
        #expect(abs(change.phase(at: 120) - still) < 1e-9)
        // Rychlost 0 fázi zastaví.
        change.setMotion(0, at: 130)
        #expect(abs(change.phase(at: 500) - change.phase(at: 130)) < 1e-9)
        #expect((0..<1).contains(change.phase(at: 500)))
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

    @Test func stylesMatchServer() {
        #expect(StoryBackgroundStyle.allCases.map(\.rawValue) == Self.serverStyles)
    }

    @Test func draftCarriesV2Key() async throws {
        let model = StoryBuilderModel()
        let design = try #require(StoryBackgroundDesign(key: Self.v2Key))
        model.setDesign(design)
        #expect(model.design == design)
        let draft = try #require(await model.makeDraft())
        #expect(draft.background == .gradient(Self.v2Key))
        // Ze starého klíče se posílá v2.
        model.setDesign(.resolve("tide.ember-tide.still"))
        let second = try #require(await model.makeDraft())
        guard case .gradient(let key) = second.background else { Issue.record("není gradient"); return }
        #expect(key.split(separator: ".").count == 4)
    }

    /// Nový builder začíná výchozím návrhem a ten se nepočítá jako obsah.
    @Test func builderStartsWithDefaultDesign() {
        let model = StoryBuilderModel()
        #expect(model.background == .gradient(StoryBackgroundDesign.default.key))
        #expect(model.design == .default)
        #expect(model.hasContent == false)
    }

    /// Nejdelší možný klíč v2 (každý styl × pohyb, nejdelší číslice) se vejde do 72 znaků serveru.
    @Test func longestKeyFitsServer() {
        var longest = 0
        for style in StoryBackgroundStyle.allCases {
            for motion in [StoryBackgroundMotion.still, .flow] {
                // Parametry 1 (100) dávají nejdelší triplety; délka hex barev je pevná.
                let params = StoryBackgroundParams(bands: 1, fill: 1, warp: 1, blur: 1, angle: 1, grain: 1, motion: 1)
                let design = StoryBackgroundDesign(style: style, colors: StoryBackgroundDesign.default.colors, base: StoryBackgroundDesign.default.base, params: params, motion: motion)
                longest = max(longest, design.key.count)
            }
        }
        #expect(longest <= 72)
        #expect(longest == 72)
    }
}
