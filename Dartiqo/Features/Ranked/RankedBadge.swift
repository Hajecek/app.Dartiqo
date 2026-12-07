import SwiftUI

// MARK: Vzhled lig

/// Barvy a ozdoby jedné ligy. Vyšší liga má víc světla, paprsků a jisker.
struct RankedLeagueStyle {
    var light: Color
    var mid: Color
    var dark: Color
    var glow: Color
    var emblem: String
    /// Otáčející se paprsky za odznakem.
    var rays: Int
    /// Jiskry obíhající kolem odznaku.
    var sparks: Int
    /// Vavříny po stranách (Mistr a Legenda).
    var laurels: Bool
    /// Síla záře 0…1.
    var glowStrength: Double

    /// Barvy pro text a lištu postupu.
    var gradient: LinearGradient {
        LinearGradient(colors: [light, mid], startPoint: .leading, endPoint: .trailing)
    }
}

extension RankedLeague {
    var style: RankedLeagueStyle {
        switch self {
        case .bronze:
            RankedLeagueStyle(light: Color(hex: 0xF3B985), mid: Color(hex: 0xB5683A), dark: Color(hex: 0x4E2711), glow: Color(hex: 0xD9844A),
                              emblem: "target", rays: 0, sparks: 0, laurels: false, glowStrength: 0.25)
        case .silver:
            RankedLeagueStyle(light: Color(hex: 0xFFFFFF), mid: Color(hex: 0xA9B4C0), dark: Color(hex: 0x3D4550), glow: Color(hex: 0xC9D3DE),
                              emblem: "scope", rays: 0, sparks: 0, laurels: false, glowStrength: 0.3)
        case .gold:
            RankedLeagueStyle(light: Color(hex: 0xFFF0A0), mid: Color(hex: 0xF2B10C), dark: Color(hex: 0x6B4300), glow: Color(hex: 0xFFC930),
                              emblem: "star.fill", rays: 8, sparks: 0, laurels: false, glowStrength: 0.45)
        case .platinum:
            RankedLeagueStyle(light: Color(hex: 0xD8FFF7), mid: Color(hex: 0x3FC9B9), dark: Color(hex: 0x0E4B47), glow: Color(hex: 0x5EF0DC),
                              emblem: "bolt.fill", rays: 10, sparks: 3, laurels: false, glowStrength: 0.55)
        case .diamond:
            RankedLeagueStyle(light: Color(hex: 0xE2F1FF), mid: Color(hex: 0x4E9BFF), dark: Color(hex: 0x15277A), glow: Color(hex: 0x6FB4FF),
                              emblem: "diamond.fill", rays: 12, sparks: 5, laurels: false, glowStrength: 0.65)
        case .master:
            RankedLeagueStyle(light: Color(hex: 0xF8D6FF), mid: Color(hex: 0xA54BFF), dark: Color(hex: 0x33106B), glow: Color(hex: 0xC27BFF),
                              emblem: "crown.fill", rays: 14, sparks: 6, laurels: true, glowStrength: 0.8)
        case .legend:
            RankedLeagueStyle(light: Color(hex: 0xFFF6B0), mid: Color(hex: 0xFF7A1A), dark: Color(hex: 0x7A0A12), glow: Color(hex: 0xFF8A2A),
                              emblem: "flame.fill", rays: 16, sparks: 8, laurels: true, glowStrength: 1)
        }
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}

// MARK: Tvar

/// Obrys odznaku. Každá liga má vlastní siluetu, ať jde poznat i bez barvy.
struct RankedBadgeShape: Shape {
    var league: RankedLeague

    func path(in rect: CGRect) -> Path {
        switch league {
        case .bronze, .silver: shield(in: rect, flare: 0)
        case .gold: shield(in: rect, flare: 0.08)
        case .platinum: hexagon(in: rect)
        case .diamond: gem(in: rect)
        case .master: crownShield(in: rect)
        case .legend: star(in: rect, points: 8, inner: 0.78)
        }
    }

    /// Štít: rovná horní hrana se zkosenými rohy a špička dole.
    private func shield(in r: CGRect, flare: CGFloat) -> Path {
        let w = r.width, h = r.height
        var p = Path()
        p.move(to: CGPoint(x: r.minX + w * (0.16 - flare), y: r.minY + h * 0.04))
        p.addLine(to: CGPoint(x: r.midX, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX - w * (0.16 - flare), y: r.minY + h * 0.04))
        p.addLine(to: CGPoint(x: r.maxX - w * 0.04, y: r.minY + h * 0.18))
        p.addCurve(
            to: CGPoint(x: r.midX, y: r.maxY),
            control1: CGPoint(x: r.maxX - w * 0.02, y: r.minY + h * 0.62),
            control2: CGPoint(x: r.midX + w * 0.28, y: r.maxY - h * 0.1)
        )
        p.addCurve(
            to: CGPoint(x: r.minX + w * 0.04, y: r.minY + h * 0.18),
            control1: CGPoint(x: r.midX - w * 0.28, y: r.maxY - h * 0.1),
            control2: CGPoint(x: r.minX + w * 0.02, y: r.minY + h * 0.62)
        )
        p.closeSubpath()
        return p
    }

    private func hexagon(in r: CGRect) -> Path {
        var p = Path()
        let c = CGPoint(x: r.midX, y: r.midY)
        let radius = min(r.width, r.height) / 2
        for i in 0..<6 {
            let angle = Double(i) * .pi / 3 - .pi / 2
            let point = CGPoint(x: c.x + radius * cos(angle), y: c.y + radius * sin(angle))
            i == 0 ? p.move(to: point) : p.addLine(to: point)
        }
        p.closeSubpath()
        return p
    }

    /// Broušený drahokam: široká horní hrana a dlouhá špička.
    private func gem(in r: CGRect) -> Path {
        let w = r.width, h = r.height
        var p = Path()
        p.move(to: CGPoint(x: r.minX + w * 0.22, y: r.minY + h * 0.04))
        p.addLine(to: CGPoint(x: r.maxX - w * 0.22, y: r.minY + h * 0.04))
        p.addLine(to: CGPoint(x: r.maxX, y: r.minY + h * 0.32))
        p.addLine(to: CGPoint(x: r.midX, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX, y: r.minY + h * 0.32))
        p.closeSubpath()
        return p
    }

    /// Štít s korunou: tři hroty nahoře.
    private func crownShield(in r: CGRect) -> Path {
        let w = r.width, h = r.height
        var p = Path()
        p.move(to: CGPoint(x: r.minX + w * 0.04, y: r.minY + h * 0.06))
        p.addLine(to: CGPoint(x: r.minX + w * 0.27, y: r.minY + h * 0.2))
        p.addLine(to: CGPoint(x: r.midX, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX - w * 0.27, y: r.minY + h * 0.2))
        p.addLine(to: CGPoint(x: r.maxX - w * 0.04, y: r.minY + h * 0.06))
        p.addLine(to: CGPoint(x: r.maxX - w * 0.04, y: r.minY + h * 0.42))
        p.addCurve(
            to: CGPoint(x: r.midX, y: r.maxY),
            control1: CGPoint(x: r.maxX - w * 0.04, y: r.minY + h * 0.72),
            control2: CGPoint(x: r.midX + w * 0.24, y: r.maxY - h * 0.08)
        )
        p.addCurve(
            to: CGPoint(x: r.minX + w * 0.04, y: r.minY + h * 0.42),
            control1: CGPoint(x: r.midX - w * 0.24, y: r.maxY - h * 0.08),
            control2: CGPoint(x: r.minX + w * 0.04, y: r.minY + h * 0.72)
        )
        p.closeSubpath()
        return p
    }

    private func star(in r: CGRect, points: Int, inner: CGFloat) -> Path {
        var p = Path()
        let c = CGPoint(x: r.midX, y: r.midY)
        let outer = min(r.width, r.height) / 2
        let count = points * 2
        for i in 0..<count {
            let radius = i.isMultiple(of: 2) ? outer : outer * inner
            let angle = Double(i) * .pi / Double(points) - .pi / 2
            let point = CGPoint(x: c.x + radius * cos(angle), y: c.y + radius * sin(angle))
            i == 0 ? p.move(to: point) : p.addLine(to: point)
        }
        p.closeSubpath()
        return p
    }
}

// MARK: Odznak

/// Animovaný odznak ligy. Lesk přejíždí po kovu, vyšší ligy září, mají paprsky a jiskry.
/// `locked` ukáže ligu, kam hráč ještě nedosáhl: šedě a se zámkem.
struct RankedBadge: View {
    var league: RankedLeague
    var size: CGFloat = 120
    var animated = true
    var locked = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Group {
            if animated && !reduceMotion && !locked {
                TimelineView(.animation) { context in
                    badge(time: context.date.timeIntervalSinceReferenceDate)
                }
            } else {
                badge(time: 0.6)
            }
        }
        .frame(width: size * 1.36, height: size * 1.36)
        .accessibilityElement()
        .accessibilityLabel(locked ? "Liga \(league.name), zatím zamčená" : "Liga \(league.name)")
    }

    private func badge(time: Double) -> some View {
        let style = league.style
        let pulse = 0.5 + 0.5 * sin(time * 2.1)
        let float = reduceMotion || !animated ? 0 : sin(time * 1.4) * size * 0.025
        return ZStack {
            if !locked {
                glow(style, pulse: pulse)
                if style.rays > 0 { rays(style, time: time) }
                if style.laurels { laurels(style) }
            }
            plate(style, time: time)
                .offset(y: float)
            if !locked && style.sparks > 0 {
                sparks(style, time: time)
            }
        }
        .saturation(locked ? 0.35 : 1)
        .opacity(locked ? 0.6 : 1)
        .overlay(alignment: .bottomTrailing) {
            if locked {
                Image(systemName: "lock.fill")
                    .font(.system(size: size * 0.16, weight: .bold))
                    .foregroundStyle(.white.opacity(0.85))
                    .padding(size * 0.08)
                    .background(Color(white: 0.16), in: Circle())
                    .offset(x: -size * 0.12, y: -size * 0.12)
            }
        }
    }

    private func glow(_ style: RankedLeagueStyle, pulse: Double) -> some View {
        Circle()
            .fill(style.glow)
            .frame(width: size * 0.95, height: size * 0.95)
            .blur(radius: size * 0.22)
            .opacity(style.glowStrength * (0.45 + 0.35 * pulse))
            .scaleEffect(1 + 0.08 * pulse)
    }

    private func rays(_ style: RankedLeagueStyle, time: Double) -> some View {
        let count = style.rays
        return ZStack {
            ForEach(0..<count, id: \.self) { index in
                Capsule()
                    .fill(
                        LinearGradient(colors: [style.light.opacity(0.55), style.light.opacity(0)], startPoint: .top, endPoint: .bottom)
                    )
                    .frame(width: size * 0.045, height: size * 0.66)
                    .offset(y: -size * 0.33)
                    .rotationEffect(.degrees(Double(index) / Double(count) * 360))
            }
        }
        .rotationEffect(.degrees(time * 14))
        .blendMode(.screen)
        .opacity(0.4 + 0.25 * style.glowStrength)
    }

    private func laurels(_ style: RankedLeagueStyle) -> some View {
        HStack(spacing: size * 0.62) {
            Image(systemName: "laurel.leading")
            Image(systemName: "laurel.trailing")
        }
        .font(.system(size: size * 0.5, weight: .semibold))
        .foregroundStyle(LinearGradient(colors: [style.light, style.mid], startPoint: .top, endPoint: .bottom))
        .shadow(color: style.dark.opacity(0.6), radius: 2, y: 1)
        .offset(y: size * 0.08)
    }

    private func plate(_ style: RankedLeagueStyle, time: Double) -> some View {
        let shape = RankedBadgeShape(league: league)
        let width = size * (league == .legend ? 1.02 : 0.86)
        let height = size * (league == .legend || league == .platinum ? 1.02 : 1)
        return ZStack {
            // Kovový rám.
            shape
                .fill(LinearGradient(colors: [style.light, style.mid, style.dark], startPoint: .topLeading, endPoint: .bottomTrailing))
            // Vnitřní pole o kus menší a tmavší, ať rám vystoupí.
            shape
                .fill(
                    RadialGradient(colors: [style.mid, style.dark], center: .init(x: 0.5, y: 0.35), startRadius: 0, endRadius: size * 0.6)
                )
                .padding(size * 0.075)
            shape
                .stroke(style.light.opacity(0.7), lineWidth: max(1, size * 0.012))
                .padding(size * 0.075)
            emblem(style)
            // Lesk leží v překryvu, ať jeho dlouhý pruh nemění velikost odznaku.
            Color.clear
                .overlay { shine(time: time) }
                .mask(shape)
        }
        .frame(width: width, height: height)
        .compositingGroup()
        .shadow(color: .black.opacity(0.5), radius: size * 0.06, y: size * 0.04)
    }

    private func emblem(_ style: RankedLeagueStyle) -> some View {
        VStack(spacing: size * 0.03) {
            Image(systemName: style.emblem)
                .font(.system(size: size * 0.34, weight: .black))
                .foregroundStyle(LinearGradient(colors: [.white, style.light], startPoint: .top, endPoint: .bottom))
                .shadow(color: style.dark.opacity(0.9), radius: size * 0.02, y: size * 0.015)
            pips(style)
        }
        .offset(y: league == .diamond ? -size * 0.08 : league == .master ? size * 0.05 : 0)
    }

    /// Tečky pod emblémem: kolikátá liga to je.
    private func pips(_ style: RankedLeagueStyle) -> some View {
        HStack(spacing: size * 0.025) {
            ForEach(0..<(league.rawValue + 1), id: \.self) { _ in
                Circle()
                    .fill(style.light)
                    .frame(width: size * 0.035, height: size * 0.035)
            }
        }
        .opacity(0.9)
    }

    /// Lesklý pruh, který jednou za pár vteřin přejede přes odznak.
    private func shine(time: Double) -> some View {
        let period = 3.2
        let phase = (time.truncatingRemainder(dividingBy: period)) / period
        let x = -size + phase * size * 3
        return LinearGradient(
            colors: [.white.opacity(0), .white.opacity(0.55), .white.opacity(0)],
            startPoint: .leading,
            endPoint: .trailing
        )
        .frame(width: size * 0.32, height: size * 2)
        .rotationEffect(.degrees(24))
        .offset(x: x)
        .blendMode(.overlay)
        .allowsHitTesting(false)
    }

    private func sparks(_ style: RankedLeagueStyle, time: Double) -> some View {
        ZStack {
            ForEach(0..<style.sparks, id: \.self) { index in
                let seed = Double(index)
                let angle = time * (0.6 + seed * 0.07) + seed * 2 * .pi / Double(style.sparks)
                let radius = size * (0.56 + 0.06 * sin(time * 1.3 + seed))
                let twinkle = 0.5 + 0.5 * sin(time * 3 + seed * 1.7)
                Image(systemName: "sparkle")
                    .font(.system(size: size * (0.07 + 0.04 * twinkle), weight: .bold))
                    .foregroundStyle(style.light)
                    .shadow(color: style.glow, radius: size * 0.04)
                    .opacity(0.35 + 0.65 * twinkle)
                    .offset(x: cos(angle) * radius, y: sin(angle) * radius)
            }
        }
    }
}

// MARK: Lišta bodů

/// Body v lize jako lišta k postupu. Legenda ukazuje jen body bez stropu.
struct RankedPointsBar: View {
    var league: RankedLeague
    var points: Int
    var promoteAt: Int?
    var height: CGFloat = 12

    var body: some View {
        let style = league.style
        let progress = promoteAt.map { min(max(Double(points) / Double(max($0, 1)), 0), 1) } ?? 1
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.white.opacity(0.08))
                Capsule()
                    .fill(style.gradient)
                    .frame(width: max(height, proxy.size.width * progress))
                    .shadow(color: style.glow.opacity(0.6), radius: 6)
                    .opacity(points > 0 || promoteAt == nil ? 1 : 0.25)
            }
        }
        .frame(height: height)
        .animation(.spring(duration: 0.8, bounce: 0.2), value: points)
        .accessibilityElement()
        .accessibilityLabel(promoteAt.map { "\(points) z \($0) bodů k postupu" } ?? "\(points) bodů")
    }
}

#Preview("Ligy") {
    ScrollView {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 150))], spacing: 24) {
            ForEach(RankedLeague.allCases) { league in
                VStack {
                    RankedBadge(league: league, size: 100)
                    Text(league.name).font(.headline).foregroundStyle(.white)
                }
            }
            RankedBadge(league: .master, size: 100, locked: true)
        }
        .padding()
    }
    .background(Color.black)
}
