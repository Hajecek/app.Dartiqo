import SwiftUI

/// Soustředné kružnice se středem v logu, kreslené programově. Pokračují za hranu displeje,
/// od středu se šíří světelná vlna, linie jemně dýchají a jsou světlejší tam, kam svítí rohová světla.
/// Kružnice se pomalu rozpínají ven; když dorazí k překážce (Dynamic Island), plynule ji obtečou
/// jako proud kolem kamene a pokračují dál za okraj.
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
            // Posun všech kružnic ven; po jedné rozteči se cyklus plynule opakuje.
            let drift = CGFloat((time * Self.speed / Double(spacing)).truncatingRemainder(dividingBy: 1))
            for index in 0...count {
                let radius = spacing * (CGFloat(index) + drift)
                guard radius > spacing * 0.3 else { continue }
                let order = Double(radius / reach)
                let shown = min(max((reveal * 1.2 - order) * 6, 0), 1)
                    * Double(min(1, radius / (spacing * 3)))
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

    /// Jak daleko od překážky se kružnice začnou ohýbat, a kam se nejvýš stlačí. Záporný odstup
    /// znamená kousek pod okrajem ostrůvku: linie se u něj nahustí a pak pod něj vklouznou,
    /// takže místa, kde čáru přerušujeme, zakryje samotný Dynamic Island.
    private static let influence: CGFloat = 30
    private static let clearance: CGFloat = -2.5
    /// Rychlost rozpínání kružnic v bodech za sekundu.
    private static let speed = 7.0

    private func ringPath(radius: CGFloat) -> Path {
        let circle = CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
        guard let obstacle, touches(radius: radius, obstacle: obstacle) else {
            return Path(ellipseIn: circle)
        }
        // Ohne se jen výseč kružnice u ostrůvku: tu kreslíme jako hustou lomenou čáru (bod zhruba
        // každých 0,7 bodu, aby byl ohyb hladký), zbytek zůstává obyčejný oblouk.
        let toObstacle = atan2(obstacle.midY - center.y, obstacle.midX - center.x)
        let reach = obstacle.width / 2 + Self.influence * 3
        let halfWindow = reach >= radius ? Double.pi : min(Double.pi, asin(Double(reach / radius)) * 1.15)
        let start = Double(toObstacle) - halfWindow
        let end = Double(toObstacle) + halfWindow
        let steps = max(24, Int(Double(radius) * (end - start) / 0.7))
        // Když kružnice projde středem ostrůvku, část bodů už obtéká horem a část ještě spodem.
        // Mezi nimi čáru přerušíme: kružnice tak jakoby podjede pod ostrůvkem a místo zlomu
        // zakryje samotný Dynamic Island.
        var path = Path()
        var previous: CGPoint?
        for step in 0...steps {
            let angle = start + (end - start) * Double(step) / Double(steps)
            let point = CGPoint(x: center.x + radius * CGFloat(cos(angle)), y: center.y + radius * CGFloat(sin(angle)))
            let moved = deflect(point, around: obstacle)
            if let previous, hypot(moved.x - previous.x, moved.y - previous.y) < 4 {
                path.addLine(to: moved)
            } else {
                path.move(to: moved)
            }
            previous = moved
        }
        if halfWindow < .pi {
            path.addArc(center: center, radius: radius, startAngle: .radians(end), endAngle: .radians(start + 2 * .pi), clockwise: false)
        }
        return path
    }

    private func touches(radius: CGFloat, obstacle: CGRect) -> Bool {
        let reach = max(obstacle.width, obstacle.height) / 2 + Self.influence * 2
        let distance = hypot(obstacle.midX - center.x, obstacle.midY - center.y)
        return abs(radius - distance) < reach
    }

    /// Posune bod ven od kapsle. Vzdálenost od jejího okraje se přemapuje funkcí softplus:
    /// daleko beze změny, blízko a uvnitř se stlačí k `clearance`. Mapování je rostoucí,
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
        let softness: CGFloat = 11
        let mapped = Self.clearance + softness * log(1 + exp((signed - Self.clearance) / softness))
        let shift = mapped - signed
        return CGPoint(x: point.x + dx / length * shift, y: point.y + dy / length * shift)
    }
}
