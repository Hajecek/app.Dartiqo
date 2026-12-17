import SwiftUI

/// Soustředné kružnice se středem v logu, kreslené programově. Pokračují za hranu displeje,
/// od středu se šíří světelná vlna, linie jemně dýchají a jsou světlejší tam, kam svítí rohová světla.
/// Kolem překážky (Dynamic Island) linie plynule uhnou, jako proud kolem kamene.
struct RadialWavesView: View {
    var center: CGPoint
    /// Překážka ve tvaru kapsle v souřadnicích plátna, kterou kružnice obtékají.
    var obstacle: CGRect?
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
                ring.stroke(ringPath(radius: radius), with: shading, lineWidth: 0.75)
            }
        }
        .blendMode(.plusLighter)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    // MARK: - Obtékání překážky

    /// Jak daleko od překážky se kružnice začnou ohýbat, a nejmenší odstup, na který se k ní přimknou.
    private static let influence: CGFloat = 26
    private static let clearance: CGFloat = 5

    private func ringPath(radius: CGFloat) -> Path {
        let circle = CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
        guard let obstacle, touches(radius: radius, obstacle: obstacle) else {
            return Path(ellipseIn: circle)
        }
        // Jen kružnice, které jdou blízko ostrůvku, kreslíme jako lomenou čáru s posunutými body.
        let steps = max(180, Int(radius * 1.2))
        var path = Path()
        for step in 0...steps {
            let angle = Double(step) / Double(steps) * 2 * .pi
            let point = CGPoint(x: center.x + radius * CGFloat(cos(angle)), y: center.y + radius * CGFloat(sin(angle)))
            let moved = deflect(point, around: obstacle)
            if step == 0 { path.move(to: moved) } else { path.addLine(to: moved) }
        }
        path.closeSubpath()
        return path
    }

    private func touches(radius: CGFloat, obstacle: CGRect) -> Bool {
        let reach = max(obstacle.width, obstacle.height) / 2 + Self.influence * 2
        let distance = hypot(obstacle.midX - center.x, obstacle.midY - center.y)
        return abs(radius - distance) < reach
    }

    /// Posune bod ven od kapsle. Vzdálenost od jejího okraje se přemapuje funkcí softplus:
    /// daleko beze změny, blízko a uvnitř se stlačí na `clearance`. Mapování je rostoucí,
    /// takže se sousední kružnice nikdy nepřekříží, jen se u ostrůvku nahustí.
    private func deflect(_ point: CGPoint, around obstacle: CGRect) -> CGPoint {
        let radius = obstacle.height / 2
        let left = obstacle.minX + radius, right = obstacle.maxX - radius
        let closest = CGPoint(x: min(max(point.x, left), right), y: obstacle.midY)
        var dx = point.x - closest.x, dy = point.y - closest.y
        var length = hypot(dx, dy)
        if length < 0.001 { dx = 0; dy = 1; length = 1 }
        let signed = length - radius
        guard signed < Self.influence * 3 else { return point }
        let softness: CGFloat = 9
        let mapped = Self.clearance + softness * log(1 + exp((signed - Self.clearance) / softness))
        let shift = mapped - signed
        return CGPoint(x: point.x + dx / length * shift, y: point.y + dy / length * shift)
    }
}
