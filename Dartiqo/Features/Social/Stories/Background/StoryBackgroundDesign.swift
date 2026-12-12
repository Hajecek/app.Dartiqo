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

/// Paleta: 5 barev `#RRGGBB` od okraje k jádru a tmavý základ.
nonisolated struct StoryBackgroundPalette: Equatable {
    var id: String
    var name: String
    var colors: [String]
    var base: String
}

/// Návrh pozadí Story. Na serveru je uložený v poli `gradient` jako `styl.paleta.pohyb`.
nonisolated struct StoryBackgroundDesign: Equatable {
    var style: StoryBackgroundStyle
    var palette: StoryBackgroundPalette
    var motion: StoryBackgroundMotion

    static let `default` = StoryBackgroundDesign(style: .liquid, palette: palette("signal-green"), motion: .flow)

    /// Staré klíče přechodů z fáze 1 a 2 → návrh.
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

    init(style: StoryBackgroundStyle, palette: StoryBackgroundPalette, motion: StoryBackgroundMotion) {
        self.style = style
        self.palette = palette
        self.motion = motion
    }

    /// Nový klíč `styl.paleta.pohyb`; cokoli jiného je nil.
    init?(key: String) {
        let parts = key.split(separator: ".", omittingEmptySubsequences: false)
        guard parts.count == 3,
              let style = StoryBackgroundStyle(rawValue: String(parts[0])),
              let palette = Theme.storyPalettes.first(where: { $0.id == parts[1] }),
              let motion = StoryBackgroundMotion(rawValue: String(parts[2])) else { return nil }
        self.init(style: style, palette: palette, motion: motion)
    }

    var key: String { "\(style.rawValue).\(palette.id).\(motion.rawValue)" }

    /// Nový klíč, starý klíč (mapa), jinak výchozí návrh. Přehrávač tak nakreslí každou Story.
    static func resolve(_ key: String) -> StoryBackgroundDesign {
        if let design = StoryBackgroundDesign(key: key) { return design }
        if let mapped = legacy[key], let design = StoryBackgroundDesign(key: mapped) { return design }
        return .default
    }

    private static func palette(_ id: String) -> StoryBackgroundPalette {
        Theme.storyPalettes.first { $0.id == id } ?? Theme.storyPalettes[0]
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

    init(design: StoryBackgroundDesign, k: CGFloat, animated: Bool) {
        self.design = design
        self.k = k
        self.animated = animated
    }

    private var running: Bool {
        animated && design.motion == .flow && !reduceMotion && visible
    }

    var body: some View {
        // Barvy se převedou jednou za vykreslení pohledu, ne při každém snímku animace.
        let colors = StoryBackgroundSurface.colors(of: design.palette)
        Group {
            if running {
                TimelineView(.animation(minimumInterval: 1.0 / 30)) { context in
                    StoryBackgroundSurface(style: design.style, colors: colors, k: k, time: time(at: context.date))
                }
            } else {
                // `still` je vždy snímek z času 0, aby builder i přehrávač ukázaly totéž.
                StoryBackgroundSurface(style: design.style, colors: colors, k: k, time: design.motion == .still ? 0 : stored)
            }
        }
        .onAppear { visible = true }
        .onDisappear { visible = false }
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
    /// Základ a 5 barev palety (okraj → jádro).
    var colors: [Color]
    var k: CGFloat
    var time: Double

    @Environment(\.displayScale) private var displayScale

    static func colors(of palette: StoryBackgroundPalette) -> [Color] {
        ([palette.base] + palette.colors).map { Color(storyHex: $0) ?? .black }
    }

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            Rectangle()
                .fill(.black)
                .colorEffect(ShaderLibrary.storyBackground(
                    .float2(size),
                    // Pohyb shaderu se opakuje po 20 s (motion 0.5 v shaderu), zalomení času je tedy bez skoku a float neztrácí přesnost.
                    .float(Float(time.truncatingRemainder(dividingBy: 20))),
                    .float(style.shaderIndex),
                    .float(Float(max(k, 0.001))),
                    .float(Float(1 / max(displayScale, 1))),
                    .color(colors[0]), .color(colors[1]), .color(colors[2]),
                    .color(colors[3]), .color(colors[4]), .color(colors[5])
                ))
        }
        .accessibilityHidden(true)
    }
}

// MARK: - Náhled

#Preview("Styly × palety") {
    let palettes = ["coral-prism", "signal-green", "ember-tide"].compactMap { id in Theme.storyPalettes.first { $0.id == id } }
    ScrollView {
        VStack(spacing: 12) {
            StoryBackgroundDesignView(design: .default, k: 160.0 / 1080, animated: true)
                .frame(width: 160, height: 284)
                .clipShape(.rect(cornerRadius: 12))
            ForEach(palettes, id: \.id) { palette in
                LazyVGrid(columns: Array(repeating: GridItem(.fixed(60), spacing: 8), count: 5), spacing: 8) {
                    ForEach(StoryBackgroundStyle.allCases, id: \.self) { style in
                        StoryBackgroundDesignView(
                            design: StoryBackgroundDesign(style: style, palette: palette, motion: .still),
                            k: 60.0 / 1080,
                            animated: false
                        )
                        .frame(width: 60, height: 106)
                        .clipShape(.rect(cornerRadius: 8))
                    }
                }
            }
        }
        .padding()
    }
    .background(.black)
}
