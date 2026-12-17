import SwiftUI

/// Soustředné kružnice se středem v logu, kreslené programově. Pokračují za hranu displeje,
/// od středu se šíří světelná vlna, linie jemně dýchají a jsou světlejší tam, kam svítí rohová světla.
struct RadialWavesView: View {
    var center: CGPoint
    /// Nepřetržitý čas v sekundách (pod Reduce Motion stojí na nule).
    var time: Double
    /// Intro: kružnice se vykreslují od středu ven (0–1).
    var reveal: Double
    var count = 64

    var body: some View {
        Canvas { context, size in
            let corners = [CGPoint.zero, CGPoint(x: size.width, y: 0), CGPoint(x: 0, y: size.height), CGPoint(x: size.width, y: size.height)]
            let reach = (corners.map { hypot($0.x - center.x, $0.y - center.y) }.max() ?? size.height) + 24
            let spacing = reach / CGFloat(count)
            let front = CGFloat((time / 6.5).truncatingRemainder(dividingBy: 1)) * reach * 1.2
            let waveWidth = spacing * 5
            // Rohová světla vlevo nahoře a vpravo dole: linie tam září, uprostřed jsou tlumené.
            let shading = GraphicsContext.Shading.linearGradient(
                Gradient(stops: [
                    .init(color: WelcomePalette.ringTint, location: 0),
                    .init(color: WelcomePalette.ringTint.opacity(0.4), location: 0.4),
                    .init(color: WelcomePalette.ringTint.opacity(0.4), location: 0.6),
                    .init(color: WelcomePalette.ringTint, location: 1),
                ]),
                startPoint: .zero,
                endPoint: CGPoint(x: size.width, y: size.height)
            )
            for index in 0..<count {
                let radius = spacing * CGFloat(index + 1)
                let order = Double(index) / Double(count)
                let shown = min(max((reveal * 1.2 - order) * 6, 0), 1)
                guard shown > 0 else { continue }
                let distance = Double((radius - front) / waveWidth)
                let wave = exp(-distance * distance)
                let breath = 0.9 + 0.1 * sin(time * 0.9 - Double(radius) * 0.025)
                let base = 0.16 + 0.34 * Double(min(radius / (reach * 0.7), 1))
                var ring = context
                ring.opacity = (base * breath + wave * 0.3) * shown
                let rect = CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
                ring.stroke(Path(ellipseIn: rect), with: shading, lineWidth: 0.75)
            }
        }
        .blendMode(.plusLighter)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
