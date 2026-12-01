import SwiftUI
import UIKit

/// Úvod po startu. Systémová launch screen je čistě černá. Pak:
/// 1. ikona aplikace se ze zrnité mlhy zaostří do normální podoby,
/// 2. chvíli ostře drží,
/// 3. jakmile je aplikace připravená (`leaving`), rozpadne se odshora do zrna,
///    které se nasaje nahoru do širokého kužele (u zdroje žhne do běla),
/// 4. oblak vystoupá a rozplyne se, chvilka černé a `onFinished` odkryje aplikaci.
struct LaunchView: View {
    var leaving = false
    var onFinished: () -> Void = {}

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var start: Date?
    @State private var leftAt: Date?
    @State private var backdrop = 1.0
    @State private var done = false

    private let dust = LaunchDust.shared

    var body: some View {
        ZStack {
            Color("LaunchBackground")
            if reduceMotion {
                LaunchIcon()
            } else {
                TimelineView(.animation(paused: done)) { timeline in
                    let now = timeline.date
                    let t = start.map { now.timeIntervalSince($0) } ?? 0
                    let gone = leftAt.map { now.timeIntervalSince($0) }
                    ZStack {
                        // Ostrá ikona, dokud se nezačne rozpadat.
                        if gone == nil {
                            LaunchIcon()
                                .blur(radius: LaunchDust.iconBlur(at: t))
                                .opacity(LaunchDust.iconOpacity(at: t))
                        }
                        if gone != nil {
                            // Záře oblaku: stejný prach rozmazaný, sečtený přes ostrá zrnka.
                            Canvas { context, size in
                                dust.draw(in: &context, size: size, time: t, gone: gone, glow: true)
                            }
                            .blur(radius: 10)
                            .blendMode(.plusLighter)
                        }
                        Canvas { context, size in
                            dust.draw(in: &context, size: size, time: t, gone: gone)
                        }
                    }
                }
            }
        }
        .ignoresSafeArea()
        .opacity(backdrop)
        .environment(\.colorScheme, .dark)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Dartiqo se načítá")
        .onAppear { if start == nil { start = .now } }
        .onChange(of: leaving, initial: true) { _, leaving in
            guard leaving, leftAt == nil else { return }
            Task { await leave() }
        }
    }

    @MainActor
    private func leave() async {
        if reduceMotion {
            leftAt = .now
            withAnimation(.easeOut(duration: 0.3)) { backdrop = 0 }
            try? await Task.sleep(for: .milliseconds(320))
        } else {
            // Ikona se nejdřív musí celá zaostřit, teprve pak se může rozpadnout.
            let shown = start.map { Date.now.timeIntervalSince($0) } ?? 0
            if shown < LaunchDust.sharpAt {
                try? await Task.sleep(for: .seconds(LaunchDust.sharpAt - shown))
            }
            leftAt = .now
            // Prach dolétne, pak jako ve videu chvilka čisté černé, než naskočí aplikace.
            try? await Task.sleep(for: .seconds(LaunchDust.dissolveLength + 0.4))
            withAnimation(.easeOut(duration: 0.16)) { backdrop = 0 }
            try? await Task.sleep(for: .milliseconds(180))
        }
        done = true
        onFinished()
    }
}

/// Ikona aplikace ve tvaru, v jakém ji systém kreslí na ploše.
private struct LaunchIcon: View {
    var body: some View {
        Image("LaunchIcon")
            .resizable()
            .frame(width: LaunchDust.side, height: LaunchDust.side)
            .clipShape(RoundedRectangle(cornerRadius: LaunchDust.corner, style: .continuous))
    }
}

/// Zrnka ikony. Vzorkují se jednou z obrázku LaunchIcon, pohyb se pak
/// počítá čistě z času, takže každý snímek je jen pár desítek výplní cest.
final class LaunchDust {
    static let shared = LaunchDust()

    /// Velikost ikony v bodech a zaoblení rohů jako na ploše.
    static let side: CGFloat = 96
    static let corner: CGFloat = side * 0.225

    // Zaostření z mlhy
    private static let gatherStart = 0.08
    private static let gatherLength = 0.42
    private static let iconIn = (from: 0.26, to: 0.52)
    private static let grainOut = (from: 0.44, to: 0.6)
    /// Od kdy je ikona úplně ostrá a smí se začít rozpadat.
    static let sharpAt = 0.6

    // Rozpad
    /// Za jak dlouho se uvolní poslední zrnko (levý dolní roh).
    private static let releaseSpread = 0.5
    /// Jak dlouho jedno zrnko letí do oblaku.
    private static let flight = 0.62
    /// Za jak dlouho po startu rozpadu zmizí poslední zrnko.
    static let dissolveLength = releaseSpread + flight * 1.12 + 0.04

    private static let step: CGFloat = 1
    private static let alphaLevels = 5

    static func iconOpacity(at t: Double) -> Double {
        ramp(t, iconIn.from, iconIn.to)
    }

    static func iconBlur(at t: Double) -> CGFloat {
        CGFloat(1 - ramp(t, iconIn.from, iconIn.to)) * 5
    }

    private static func ramp(_ t: Double, _ a: Double, _ b: Double) -> Double {
        min(1, max(0, (t - a) / (b - a)))
    }

    private struct Grain {
        var x: CGFloat, y: CGFloat          // místo v ikoně vůči jejímu středu
        var brightness: Double              // jas pixelu (hrany a vyhlazení jsou tmavší)
        var fogX: CGFloat, fogY: CGFloat    // posun v mlze před zaostřením
        var gatherDelay: Double
        var release: Double
        var dirX: CGFloat, dirY: CGFloat    // směr do kužele
        var twinX: CGFloat, twinY: CGFloat  // směr druhého zrnka, které se oddělí v letu
        var reach: CGFloat                  // jak vysoko vystoupá
        var drift: CGFloat                  // stočení oblaku doprava
        var fade: Double                    // kdy v letu začne zhasínat
    }

    /// 0 klid (barva ikony), 1 žhavé u zdroje, 2 světlé, 3 značková, 4 jantarová v řídkém oblaku.
    private let shades: [Color] = [
        Theme.brand,
        Color(red: 1, green: 1, blue: 0.86),
        Color(red: 1, green: 0.98, blue: 0.5),
        Theme.brand,
        Color(red: 1, green: 0.74, blue: 0.08),
    ]

    private let grains: [Grain]

    private init() {
        grains = Self.sample()
    }

    private static func sample() -> [Grain] {
        guard let cg = UIImage(named: "LaunchIcon")?.cgImage else { return [] }
        let n = Int((side / step).rounded())
        var pixels = [UInt8](repeating: 0, count: n * n * 4)
        let drawn = pixels.withUnsafeMutableBytes { buffer -> Bool in
            guard let ctx = CGContext(
                data: buffer.baseAddress, width: n, height: n, bitsPerComponent: 8, bytesPerRow: n * 4,
                space: CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            ) else { return false }
            let rect = CGRect(x: 0, y: 0, width: n, height: n)
            ctx.addPath(UIBezierPath(roundedRect: rect, cornerRadius: CGFloat(n) * 0.225).cgPath)
            ctx.clip()
            ctx.interpolationQuality = .high
            ctx.draw(cg, in: rect)
            return true
        }
        guard drawn else { return [] }

        var rng = SplitMix(seed: 0xDA27)
        var result: [Grain] = []
        result.reserveCapacity(n * n)
        let half = side / 2

        for row in 0..<n {
            for col in 0..<n {
                // Řádek 0 v paměti je horní řádek obrázku.
                let i = (row * n + col) * 4
                let r = Double(pixels[i]) / 255, g = Double(pixels[i + 1]) / 255
                // Černé „D" na černém pozadí není vidět, zrnka má jen žlutá plocha.
                let brightness = (r + g) / 2
                guard brightness > 0.18 else { continue }

                let x = (CGFloat(col) + 0.5) * step - half
                let y = (CGFloat(row) + 0.5) * step - half
                let fx = Double(x / side + 0.5)  // 0 vlevo ... 1 vpravo
                let fy = Double(y / side + 0.5)  // 0 nahoře ... 1 dole

                // Mlha: tvar ikony, ale rozmazaný a zrnitý.
                let fogRadius = 3 + 16 * CGFloat(pow(rng.unit(), 1.8))
                let fogAngle = rng.unit() * 2 * .pi

                // Rozpad jde odshora dolů a zprava doleva, levý dolní roh je zdroj kužele.
                let order = fy * 0.78 + (1 - fx) * 0.22
                let release = order * releaseSpread + (rng.unit() - 0.5) * 0.06

                // Kužel míří nahoru, mírně doprava, a hodně se rozevírá.
                let angle = (-78 + gaussian(&rng) * 26) * Double.pi / 180
                let twin = (-74 + gaussian(&rng) * 30) * Double.pi / 180

                result.append(Grain(
                    x: x, y: y,
                    brightness: min(1, brightness * 1.05),
                    fogX: cos(fogAngle) * fogRadius, fogY: sin(fogAngle) * fogRadius,
                    gatherDelay: rng.unit() * 0.1,
                    release: max(0, release),
                    dirX: CGFloat(cos(angle)), dirY: CGFloat(sin(angle)),
                    twinX: CGFloat(cos(twin)), twinY: CGFloat(sin(twin)),
                    reach: 300 + 170 * CGFloat(rng.unit()),
                    drift: 30 + 70 * CGFloat(rng.unit()),
                    fade: 0.55 + 0.3 * rng.unit()
                ))
            }
        }
        return result
    }

    private static func gaussian(_ rng: inout SplitMix) -> Double {
        let u = max(1e-9, rng.unit()), v = rng.unit()
        return sqrt(-2 * log(u)) * cos(2 * .pi * v)
    }

    func draw(in context: inout GraphicsContext, size: CGSize, time t: Double, gone: Double?, glow: Bool = false) {
        let cx = size.width / 2, cy = size.height / 2
        let levels = Self.alphaLevels
        var paths = [Path](repeating: Path(), count: shades.count * levels)

        func put(_ x: CGFloat, _ y: CGFloat, _ g: CGFloat, _ alpha: Double, _ shade: Int) {
            let level = Int((alpha * Double(levels)).rounded(.up))
            guard level > 0 else { return }
            paths[shade * levels + min(levels, level) - 1]
                .addRect(CGRect(x: cx + x - g / 2, y: cy + y - g / 2, width: g, height: g))
        }

        if let gone {
            // Rozpad: neuvolněná zrnka jsou ikona, uvolněná letí do kužele.
            for grain in grains {
                let d = gone - grain.release
                guard d > 0 else {
                    if !glow { put(grain.x, grain.y, Self.step, grain.brightness, 0) }
                    continue
                }
                let p = d / Self.flight
                let end = 1.12 + grain.fade * 0.2
                guard p < end else { continue }
                // Rozjezd zrychluje a nahoře se oblak zpomalí a jen se vznáší.
                let e: CGFloat
                if p < 1 {
                    e = CGFloat(p < 0.5 ? 2 * p * p : 1 - 2 * (1 - p) * (1 - p))
                } else {
                    e = 1 + CGFloat(p - 1) * 0.25
                }
                let pp = CGFloat(min(p, 1.3))

                var alpha = grain.brightness
                if p > grain.fade { alpha *= max(0, 1 - (p - grain.fade) / (end - grain.fade)) }
                if glow { alpha *= 0.55 }
                let shade = p < 0.1 ? 1 : p < 0.24 ? 2 : p < 0.55 ? 3 : 4
                let size = 1.05 + 0.35 * min(1, pp)

                // Každé zrnko se v letu rozdělí na dvě, ať je kužel hustý jako na videu.
                let x = grain.x + grain.dirX * grain.reach * e + grain.drift * pp * pp
                let y = grain.y + grain.dirY * grain.reach * e
                put(x, y, size, alpha, shade)
                let x2 = grain.x + grain.twinX * grain.reach * 0.86 * e + grain.drift * 1.3 * pp * pp
                let y2 = grain.y + grain.twinY * grain.reach * 0.86 * e
                put(x2, y2, size, alpha * 0.85, shade)
            }
        } else {
            // Mlha, která se stahuje do tvaru ikony a pak přejde v ostrou ikonu.
            let grainAlpha = 1 - Self.ramp(t, Self.grainOut.from, Self.grainOut.to)
            guard grainAlpha > 0 else { return }
            for grain in grains {
                let a = Self.ramp(t, Self.gatherStart + grain.gatherDelay, Self.gatherStart + grain.gatherDelay + Self.gatherLength)
                guard a > 0 else { continue }
                let e = CGFloat(1 - pow(1 - a, 3))
                put(grain.x + grain.fogX * (1 - e), grain.y + grain.fogY * (1 - e),
                    1.1, grain.brightness * min(1, a * 1.8) * grainAlpha, 0)
            }
        }

        // Sčítání jasu: hustý prach u zdroje se slije do bílého světla.
        context.blendMode = .plusLighter
        for (index, path) in paths.enumerated() where !path.isEmpty {
            let opacity = Double(index % levels + 1) / Double(levels)
            context.fill(path, with: .color(shades[index / levels].opacity(opacity)))
        }
    }
}

/// Stálé pseudonáhodné číslo, aby se prach rozfoukal pokaždé stejně.
private struct SplitMix {
    var state: UInt64
    init(seed: UInt64) { state = seed }
    mutating func next() -> UInt64 {
        state &+= 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }
    mutating func unit() -> Double { Double(next() >> 11) / Double(1 << 53) }
}

#if DEBUG
private struct LaunchPreview: View {
    @State private var leaving = false
    @State private var run = 0

    var body: some View {
        ZStack {
            Color.red.opacity(0.3).ignoresSafeArea()
            Text("Obsah aplikace").font(.title)
            LaunchView(leaving: leaving) {}
                .id(run)
        }
        .task(id: run) {
            try? await Task.sleep(for: .milliseconds(1200))
            leaving = true
            try? await Task.sleep(for: .milliseconds(2600))
            leaving = false
            run += 1
        }
    }
}

#Preview("Launch") {
    LaunchPreview()
}
#endif
