import SwiftUI

// MARK: - Model

/// Tvar pole pozadí. Raw hodnoty se shodují s `DESIGN_STYLES` na serveru (pořadí v panelu).
nonisolated enum StoryBackgroundStyle: String, CaseIterable {
    case liquid, rings, edges, corners, ribbon, arcs, glow, signal, sweep, tide

    /// Název v panelu „Pozadí“.
    var name: String {
        switch self {
        case .liquid: "Tekutina"
        case .rings: "Kruhy"
        case .edges: "Okraje"
        case .corners: "Rohy"
        case .ribbon: "Stuha"
        case .arcs: "Oblouky"
        case .glow: "Záře"
        case .signal: "Signál"
        case .sweep: "Vějíř"
        case .tide: "Příliv"
        }
    }

    /// Číslo stylu pro shader (`style` v `storyBackground`).
    var shaderIndex: Float {
        Float(Self.allCases.firstIndex(of: self) ?? 0)
    }
}

/// `flow` = pruhy se pomalu vlní, `still` = statický snímek.
nonisolated enum StoryBackgroundMotion: String {
    case still, flow
}

/// Paleta: 5 barev `#RRGGBB` od okraje k jádru a tmavý základ. Zdroj barev pro výběr v panelu.
nonisolated struct StoryBackgroundPalette: Equatable {
    var id: String
    var name: String
    var colors: [String]
    var base: String
}

/// Tmavý základ z nabídky v panelu.
nonisolated struct StoryBackgroundBase: Equatable {
    var name: String
    var hex: String
}

/// Hotový návrh v panelu „Pozadí“.
nonisolated struct StoryBackgroundPreset: Equatable {
    var id: String
    var name: String
    var design: StoryBackgroundDesign
}

/// Parametry vzhledu. `angle` je −1…1, ostatní 0…1. Význam v shaderu popisuje `storyBackground`.
nonisolated struct StoryBackgroundParams: Equatable {
    var bands, fill, warp, blur, angle, grain, motion: Double

    static let `default` = StoryBackgroundParams(bands: 0.5, fill: 0.5, warp: 0.3, blur: 0.95, angle: 0, grain: 0.35, motion: 0.5)

    /// 21 číslic: 7 trojic 000–100 v pořadí pruhy, výplň, zvlnění, rozmazání, úhel, zrno, pohyb.
    /// Hodnoty se zaokrouhlí na setiny a ořežou do rozsahu; úhel se ukládá jako (úhel + 1) × 50.
    /// Nekonečno a NaN (např. z rozbitého posuvníku) se berou jako 0, `Int(NaN)` by spadl.
    var digits: String {
        func finite(_ value: Double) -> Double { value.isFinite ? value : 0 }
        func unit(_ value: Double) -> Int { Int((min(max(finite(value), 0), 1) * 100).rounded()) }
        // Úhel v celých setinách, pak polovina dolů: −0.15 → 85 / 2 = 42.
        let hundredths = Int((min(max(finite(angle), -1), 1) * 100).rounded())
        let triplets = [unit(bands), unit(fill), unit(warp), unit(blur), (hundredths + 100) / 2, unit(grain), unit(motion)]
        return triplets.map { String(format: "%03d", $0) }.joined()
    }

    /// Ze 21 číslic; trojice nad 100 nebo jiný tvar je nil.
    init?(digits: Substring) {
        guard digits.count == 21, digits.allSatisfy({ ("0"..."9").contains($0) }) else { return nil }
        let chars = Array(digits)
        var values: [Double] = []
        for index in stride(from: 0, to: 21, by: 3) {
            guard let value = Int(String(chars[index..<index + 3])), value <= 100 else { return nil }
            values.append(Double(value))
        }
        self.init(
            bands: values[0] / 100, fill: values[1] / 100, warp: values[2] / 100, blur: values[3] / 100,
            angle: (values[4] * 2 - 100) / 100, grain: values[5] / 100, motion: values[6] / 100
        )
    }

    init(bands: Double, fill: Double, warp: Double, blur: Double, angle: Double, grain: Double, motion: Double) {
        self.bands = bands
        self.fill = fill
        self.warp = warp
        self.blur = blur
        self.angle = angle
        self.grain = grain
        self.motion = motion
    }
}

/// Návrh pozadí Story. Na serveru je v poli `gradient` jako klíč v2
/// `styl.pohyb.<36 hex>.<21 číslic>` (5 barev okraj → jádro, základ; 7 parametrů).
nonisolated struct StoryBackgroundDesign: Equatable {
    var style: StoryBackgroundStyle
    /// 5 barev `#RRGGBB` od okraje k jádru.
    var colors: [String]
    /// Základ `#RRGGBB` (mezery mezi pruhy a okolí).
    var base: String
    var params: StoryBackgroundParams
    var motion: StoryBackgroundMotion

    static let `default` = StoryBackgroundDesign(style: .liquid, palette: palette("signal-green"), motion: .flow)

    /// Staré klíče přechodů z fáze 1 a 2 → klíč z Task 8a.
    private static let legacy: [String: String] = [
        "dusk": "liquid.lavender-haze.still",
        "ember": "glow.ember-tide.still",
        "ocean": "sweep.ice-spectrum.still",
        "forest": "rings.signal-green.still",
        "violet": "ribbon.party-glow.still",
        "steel": "edges.lavender-haze.still",
        "sunrise": "arcs.coral-sweep.still",
        "night": "signal.signal-arcs.still",
    ]

    init(style: StoryBackgroundStyle, colors: [String], base: String, params: StoryBackgroundParams, motion: StoryBackgroundMotion) {
        self.style = style
        self.colors = colors
        self.base = base
        self.params = params
        self.motion = motion
    }

    /// Barvy a základ z palety, výchozí parametry.
    init(style: StoryBackgroundStyle, palette: StoryBackgroundPalette, params: StoryBackgroundParams = .default, motion: StoryBackgroundMotion) {
        self.init(style: style, colors: palette.colors, base: palette.base, params: params, motion: motion)
    }

    /// Klíč v2, striktně: malá hex písmena, přesné délky, trojice nejvýš 100. Cokoli jiného je nil.
    init?(key: String) {
        let parts = key.split(separator: ".", omittingEmptySubsequences: false)
        guard parts.count == 4,
              let style = StoryBackgroundStyle(rawValue: String(parts[0])),
              let motion = StoryBackgroundMotion(rawValue: String(parts[1])),
              parts[2].count == 36,
              parts[2].allSatisfy({ ("0"..."9").contains($0) || ("a"..."f").contains($0) }),
              let params = StoryBackgroundParams(digits: parts[3]) else { return nil }
        let hex = Array(parts[2])
        let all = stride(from: 0, to: 36, by: 6).map { "#" + String(hex[$0..<$0 + 6]).uppercased() }
        self.init(style: style, colors: Array(all.prefix(5)), base: all[5], params: params, motion: motion)
    }

    var key: String {
        let hex = (colors + [base]).map { $0.dropFirst().lowercased() }.joined()
        return "\(style.rawValue).\(motion.rawValue).\(hex).\(params.digits)"
    }

    /// Klíč v2, klíč z Task 8a (`styl.paleta.pohyb`), starý klíč (mapa), jinak výchozí návrh.
    /// Přehrávač tak nakreslí každou Story.
    static func resolve(_ key: String) -> StoryBackgroundDesign {
        if let design = StoryBackgroundDesign(key: key) { return design }
        if let design = paletteDesign(key) { return design }
        if let mapped = legacy[key], let design = paletteDesign(mapped) { return design }
        return .default
    }

    /// Pořadí 5 barev obrácené (jádro ↔ okraj), základ zůstává.
    func reversed() -> StoryBackgroundDesign {
        var next = self
        next.colors.reverse()
        return next
    }

    /// Náhodný styl a paleta z `Theme`, parametry z rozsahů hotových návrhů.
    static func random<G: RandomNumberGenerator>(using generator: inout G) -> StoryBackgroundDesign {
        let style = StoryBackgroundStyle.allCases.randomElement(using: &generator) ?? .liquid
        let palette = Theme.storyPalettes.randomElement(using: &generator) ?? Theme.storyPalettes[0]
        let ranges = Theme.storyPresets.map(\.design.params)
        func pick(_ value: KeyPath<StoryBackgroundParams, Double>) -> Double {
            let values = ranges.map { $0[keyPath: value] }
            let low = values.min() ?? 0, high = values.max() ?? 1
            // Na setiny, aby návrh odpovídal svému klíči.
            return (Double.random(in: low...high, using: &generator) * 100).rounded(.down) / 100
        }
        let params = StoryBackgroundParams(
            bands: pick(\.bands), fill: pick(\.fill), warp: pick(\.warp), blur: pick(\.blur),
            angle: pick(\.angle), grain: pick(\.grain), motion: pick(\.motion)
        )
        return StoryBackgroundDesign(style: style, palette: palette, params: params, motion: .flow)
    }

    /// Klíč z Task 8a `styl.paleta.pohyb` → návrh s barvami palety a výchozími parametry.
    private static func paletteDesign(_ key: String) -> StoryBackgroundDesign? {
        let parts = key.split(separator: ".", omittingEmptySubsequences: false)
        guard parts.count == 3,
              let style = StoryBackgroundStyle(rawValue: String(parts[0])),
              let palette = Theme.storyPalettes.first(where: { $0.id == parts[1] }),
              let motion = StoryBackgroundMotion(rawValue: String(parts[2])) else { return nil }
        return StoryBackgroundDesign(style: style, palette: palette, motion: motion)
    }

    private static func palette(_ id: String) -> StoryBackgroundPalette {
        Theme.storyPalettes.first { $0.id == id } ?? Theme.storyPalettes[0]
    }
}

extension Color {
    /// Barva jako sRGB `#RRGGBB` (velká písmena); složky mimo 0–1 se ořežou.
    var storyHex: String {
        let srgb = CGColorSpace(name: CGColorSpace.sRGB)!
        let cg = UIColor(self).cgColor.converted(to: srgb, intent: .defaultIntent, options: nil)
        let components = cg?.components ?? [0, 0, 0]
        let rgb = components.count >= 3 ? Array(components.prefix(3)) : [components[0], components[0], components[0]]
        return "#" + rgb.map { String(format: "%02X", Int((min(max($0, 0), 1) * 255).rounded())) }.joined()
    }
}

/// Fáze pohybu v cyklech (0–1). Nastřádá se po úsecích se stálou rychlostí, takže změna
/// rychlosti (posuvník „Rychlost pohybu“) nepřepočítá celou minulost a animace neskočí.
/// Celý cyklus trvá 10 / motion s.
nonisolated struct StoryBackgroundPhase: Equatable {
    /// Fáze na začátku úseku (v cyklech) a čas začátku úseku v sekundách.
    private(set) var origin: Double = 0
    private(set) var since: Double = 0
    private(set) var motion: Double

    init(motion: Double) {
        self.motion = motion
    }

    /// Fáze v čase `time` (0–1).
    func phase(at time: Double) -> Double {
        let value = origin + max(0, time - since) * max(motion, 0) / 10
        return value - value.rounded(.down)
    }

    /// Nová rychlost od času `time`; fáze v tom okamžiku zůstane stejná.
    mutating func setMotion(_ motion: Double, at time: Double) {
        origin = phase(at: time)
        since = time
        self.motion = motion
    }
}

// MARK: - Pohled

/// Pozadí „wrapped“ z vlastního shaderu. Vyplní dodaný rámec plátna (1080 × 1920 × `k`),
/// takže vypadá stejně v builderu, přehrávači i na každém displeji.
struct StoryBackgroundDesignView: View {
    var design: StoryBackgroundDesign
    var k: CGFloat
    /// Čas běží: `flow`, bez omezení pohybu, přehrává se a je vidět. Rozhoduje volající.
    var animated: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var visible = false
    /// Čas nastřádaný před poslední pauzou a začátek běžícího úseku; po pauze pokračuje bez skoku.
    @State private var stored: Double = 0
    @State private var runningSince: Date?
    /// Fáze pohybu nad nastřádaným časem; změna rychlosti ji nepřeskočí.
    @State private var phase: StoryBackgroundPhase

    init(design: StoryBackgroundDesign, k: CGFloat, animated: Bool) {
        self.design = design
        self.k = k
        self.animated = animated
        _phase = State(initialValue: StoryBackgroundPhase(motion: design.params.motion))
    }

    /// Rychlost ≈ 0 stojí, takže se nepřekresluje 30× za sekundu.
    private var running: Bool {
        animated && design.motion == .flow && design.params.motion > 0.001 && !reduceMotion && visible
    }

    var body: some View {
        // Barvy se převedou jednou za vykreslení pohledu, ne při každém snímku animace.
        let colors = StoryBackgroundSurface.colors(of: design)
        Group {
            if running {
                TimelineView(.animation(minimumInterval: 1.0 / 30)) { context in
                    StoryBackgroundSurface(
                        style: design.style, colors: colors, params: design.params, k: k,
                        phase: phase.phase(at: time(at: context.date))
                    )
                }
            } else {
                // `still` je vždy snímek z fáze 0, aby builder i přehrávač ukázaly totéž.
                StoryBackgroundSurface(
                    style: design.style, colors: colors, params: design.params, k: k,
                    phase: design.motion == .still ? 0 : phase.phase(at: stored)
                )
            }
        }
        .onAppear { visible = true }
        .onDisappear { visible = false }
        // Nová rychlost platí od teď; dosavadní fáze zůstane.
        .onChange(of: design.params.motion) { _, motion in
            phase.setMotion(motion, at: time(at: .now))
        }
        .onChange(of: running, initial: true) { _, now in
            if now {
                runningSince = .now
            } else if let since = runningSince {
                stored += Date.now.timeIntervalSince(since)
                runningSince = nil
            }
        }
    }

    private func time(at date: Date) -> Double {
        stored + (runningSince.map { max(0, date.timeIntervalSince($0)) } ?? 0)
    }
}

/// Jeden snímek shaderu v daném čase.
private struct StoryBackgroundSurface: View {
    var style: StoryBackgroundStyle
    /// Základ a 5 barev (okraj → jádro).
    var colors: [Color]
    var params: StoryBackgroundParams
    var k: CGFloat
    /// Fáze pohybu v cyklech (0–1).
    var phase: Double

    @Environment(\.displayScale) private var displayScale

    static func colors(of design: StoryBackgroundDesign) -> [Color] {
        ([design.base] + design.colors).map { Color(storyHex: $0) ?? .black }
    }

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            Rectangle()
                .fill(.black)
                .colorEffect(ShaderLibrary.storyBackground(
                    .float2(size),
                    .float(Float(phase)),
                    .float(style.shaderIndex),
                    .float(Float(max(k, 0.001))),
                    .float(Float(1 / max(displayScale, 1))),
                    .float(Float(params.bands)), .float(Float(params.fill)), .float(Float(params.warp)),
                    .float(Float(params.blur)), .float(Float(params.angle)), .float(Float(params.grain)),
                    .color(colors[0]), .color(colors[1]), .color(colors[2]),
                    .color(colors[3]), .color(colors[4]), .color(colors[5])
                ))
        }
        .accessibilityHidden(true)
    }
}

// MARK: - Náhled

#Preview("Hotové návrhy") {
    ScrollView {
        VStack(spacing: 12) {
            StoryBackgroundDesignView(design: .default, k: 160.0 / 1080, animated: true)
                .frame(width: 160, height: 284)
                .clipShape(.rect(cornerRadius: 12))
            LazyVGrid(columns: Array(repeating: GridItem(.fixed(60), spacing: 8), count: 5), spacing: 8) {
                ForEach(Theme.storyPresets, id: \.id) { preset in
                    StoryBackgroundDesignView(design: preset.design, k: 60.0 / 1080, animated: false)
                        .frame(width: 60, height: 106)
                        .clipShape(.rect(cornerRadius: 8))
                }
            }
        }
        .padding()
    }
    .background(.black)
}
