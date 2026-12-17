import SwiftUI

// MARK: - Moderní pozadí hracího pole

/// Pozadí sestavy: pomalu se vlnící barevný přechod v barvě klubu, perspektivní světelná mřížka
/// ubíhající k horizontu, prstence pod formací (abstraktní kruhy terče) s pulzem a dva šikmé světelné
/// paprsky shora. Animace stojí při Omezit pohyb. Jen dekorace – bez interakce a mimo VoiceOver.
struct FantasyStageBackdrop: View {
    var accent: Color = Theme.brand
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: reduceMotion)) { context in
            let t = reduceMotion ? 0 : context.date.timeIntervalSinceReferenceDate
            ZStack {
                Color.black
                mesh(t)
                FantasyStageGrid(accent: accent, time: t)
                beams
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private static let electric = Color(red: 0.30, green: 0.36, blue: 1.0)

    private func mesh(_ t: TimeInterval) -> some View {
        let a = Float(sin(t * 0.35)) * 0.12, b = Float(cos(t * 0.28)) * 0.10
        return MeshGradient(width: 3, height: 3, points: [
            [0, 0], [0.5 + a, 0], [1, 0],
            [0, 0.45 + b], [0.5 - a, 0.38 + b], [1, 0.5 - b],
            [0, 1], [0.5, 1], [1, 1],
        ], colors: [
            accent.opacity(0.30), Color.black, Self.electric.opacity(0.32),
            Color.black, accent.opacity(0.16), Color.black,
            Color.black, Color.black, Color.black,
        ])
        .blur(radius: 30)
    }

    private var beams: some View {
        GeometryReader { geo in
            ZStack {
                ForEach([-1.0, 1.0], id: \.self) { side in
                    LinearGradient(colors: [.white.opacity(0.16), .clear], startPoint: .top, endPoint: .bottom)
                        .frame(width: geo.size.width * 0.32, height: geo.size.height * 0.75)
                        .blur(radius: 26)
                        .rotationEffect(.degrees(side * 18), anchor: .top)
                        .offset(x: side * geo.size.width * 0.28, y: -geo.size.height * 0.08)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height, alignment: .top)
            .blendMode(.plusLighter)
        }
    }
}

/// Perspektivní mřížka podlahy, která pomalu ubíhá k divákovi, a světelné prstence pod formací.
struct FantasyStageGrid: View {
    var accent: Color
    var time: TimeInterval

    var body: some View {
        Canvas { ctx, size in
            let w = size.width, h = size.height
            let horizon = h * 0.24
            let depth = h - horizon
            let vanish = CGPoint(x: w / 2, y: horizon)

            // Záře horizontu
            ctx.drawLayer { layer in
                layer.addFilter(.blur(radius: 22))
                layer.fill(Path(ellipseIn: CGRect(x: w * 0.1, y: horizon - 14, width: w * 0.8, height: 28)),
                           with: .color(accent.opacity(0.55)))
            }

            // Ubíhající čáry k úběžníku
            for i in -14...14 {
                let x = w / 2 + CGFloat(i) * w / 7
                var p = Path()
                p.move(to: vanish)
                p.addLine(to: CGPoint(x: x, y: h))
                ctx.stroke(p, with: .linearGradient(Gradient(colors: [accent.opacity(0), accent.opacity(0.28)]),
                                                     startPoint: vanish, endPoint: CGPoint(x: w / 2, y: h)),
                           lineWidth: 1)
            }

            // Příčné čáry – rozestupy podle perspektivy, pomalý posun k divákovi
            let shift = (time * 0.35).truncatingRemainder(dividingBy: 1)
            for k in 0..<26 {
                let z = CGFloat(k) + 1 - shift
                guard z > 0.35 else { continue }
                let y = horizon + depth * 0.9 / z
                guard y < h else { continue }
                let fade = min(1, (y - horizon) / depth * 2.2)
                var p = Path()
                p.move(to: CGPoint(x: 0, y: y))
                p.addLine(to: CGPoint(x: w, y: y))
                ctx.stroke(p, with: .color(accent.opacity(0.26 * fade)), lineWidth: 1)
            }

            // Prstence pod formací + pulz
            let center = CGPoint(x: w / 2, y: h * 0.58)
            func ring(_ rx: CGFloat, opacity: Double, width: CGFloat) {
                let ry = rx * 0.30
                let rect = CGRect(x: center.x - rx, y: center.y - ry, width: rx * 2, height: ry * 2)
                ctx.drawLayer { layer in
                    layer.addFilter(.blur(radius: 6))
                    layer.stroke(Path(ellipseIn: rect), with: .color(accent.opacity(opacity * 0.8)), lineWidth: width * 3)
                }
                ctx.stroke(Path(ellipseIn: rect), with: .color(accent.opacity(opacity)), lineWidth: width)
            }
            ctx.drawLayer { layer in
                layer.addFilter(.blur(radius: 40))
                layer.fill(Path(ellipseIn: CGRect(x: center.x - w * 0.42, y: center.y - w * 0.13, width: w * 0.84, height: w * 0.26)),
                           with: .color(accent.opacity(0.22)))
            }
            for (i, r) in [0.16, 0.29, 0.42].enumerated() {
                ring(w * r, opacity: 0.55 - Double(i) * 0.15, width: 1.5)
            }
            let pulse = (time / 3.2).truncatingRemainder(dividingBy: 1)
            ring(w * (0.10 + 0.42 * pulse), opacity: 0.6 * (1 - pulse), width: 2)
        }
    }
}
