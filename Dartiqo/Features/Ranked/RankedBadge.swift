import SwiftUI

// MARK: Vzhled lig

/// Barvy a emblém jedné ligy. Odznaky jsou statické, ať jsou čisté a čitelné i v malém.
struct RankedLeagueStyle {
    var light: Color
    var mid: Color
    var dark: Color
    var emblem: String
    /// Vavříny po stranách (Mistr a Legenda).
    var laurels: Bool

    /// Barvy pro text a lištu postupu.
    var gradient: LinearGradient {
        LinearGradient(colors: [light, mid], startPoint: .leading, endPoint: .trailing)
    }
}

extension RankedLeague {
    var style: RankedLeagueStyle {
        switch self {
        case .bronze:
            RankedLeagueStyle(light: Color(hex: 0xF3B985), mid: Color(hex: 0xB5683A), dark: Color(hex: 0x4E2711), emblem: "target", laurels: false)
        case .silver:
            RankedLeagueStyle(light: Color(hex: 0xFFFFFF), mid: Color(hex: 0xA9B4C0), dark: Color(hex: 0x3D4550), emblem: "scope", laurels: false)
        case .gold:
            RankedLeagueStyle(light: Color(hex: 0xFFF0A0), mid: Color(hex: 0xF2B10C), dark: Color(hex: 0x6B4300), emblem: "star.fill", laurels: false)
        case .platinum:
            RankedLeagueStyle(light: Color(hex: 0xD8FFF7), mid: Color(hex: 0x3FC9B9), dark: Color(hex: 0x0E4B47), emblem: "bolt.fill", laurels: false)
        case .diamond:
            RankedLeagueStyle(light: Color(hex: 0xE2F1FF), mid: Color(hex: 0x4E9BFF), dark: Color(hex: 0x15277A), emblem: "diamond.fill", laurels: false)
        case .master:
            RankedLeagueStyle(light: Color(hex: 0xF8D6FF), mid: Color(hex: 0xA54BFF), dark: Color(hex: 0x33106B), emblem: "crown.fill", laurels: true)
        case .legend:
            RankedLeagueStyle(light: Color(hex: 0xFFF6B0), mid: Color(hex: 0xFF7A1A), dark: Color(hex: 0x7A0A12), emblem: "flame.fill", laurels: true)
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

/// Statický odznak ligy: kovový rám, emblém ligy a štítek s úrovní (III, II, I).
/// `division` je nil u Legendy nebo tam, kde se ukazuje jen liga.
/// `locked` ukáže ligu, kam hráč ještě nedosáhl: tlumeně a se zámkem.
struct RankedBadge: View {
    var league: RankedLeague
    var division: Int? = nil
    var size: CGFloat = 120
    var locked = false

    var body: some View {
        let style = league.style
        ZStack {
            if style.laurels { laurels(style) }
            plate(style)
        }
        .frame(width: size * 1.36, height: size * 1.36)
        .overlay(alignment: .bottom) {
            if let division, !league.isTop {
                divisionTag(style, division: division)
            }
        }
        .saturation(locked ? 0.35 : 1)
        .opacity(locked ? 0.6 : 1)
        .overlay(alignment: .topTrailing) {
            if locked {
                Image(systemName: "lock.fill")
                    .font(.system(size: size * 0.15, weight: .bold))
                    .foregroundStyle(.white.opacity(0.85))
                    .padding(size * 0.07)
                    .background(Color(white: 0.16), in: Circle())
                    .offset(x: -size * 0.1, y: size * 0.1)
            }
        }
        .accessibilityElement()
        .accessibilityLabel(accessibilityText)
    }

    private var accessibilityText: String {
        let name = RankedRank.title(league, division)
        return locked ? "\(name), zatím zamčeno" : name
    }

    private func laurels(_ style: RankedLeagueStyle) -> some View {
        HStack(spacing: size * 0.62) {
            Image(systemName: "laurel.leading")
            Image(systemName: "laurel.trailing")
        }
        .font(.system(size: size * 0.5, weight: .semibold))
        .foregroundStyle(LinearGradient(colors: [style.light, style.mid], startPoint: .top, endPoint: .bottom))
        .offset(y: size * 0.06)
    }

    private func plate(_ style: RankedLeagueStyle) -> some View {
        let shape = RankedBadgeShape(league: league)
        let width = size * (league == .legend ? 1.02 : 0.86)
        let height = size * (league == .legend || league == .platinum ? 1.02 : 1)
        return ZStack {
            // Kovový rám.
            shape
                .fill(LinearGradient(colors: [style.light, style.mid, style.dark], startPoint: .topLeading, endPoint: .bottomTrailing))
            // Vnitřní pole o kus menší a tmavší, ať rám vystoupí.
            shape
                .fill(RadialGradient(colors: [style.mid, style.dark], center: .init(x: 0.5, y: 0.3), startRadius: 0, endRadius: size * 0.6))
                .padding(size * 0.075)
            shape
                .stroke(style.light.opacity(0.7), lineWidth: max(1, size * 0.012))
                .padding(size * 0.075)
            // Jemný odlesk v horní polovině, statický.
            shape
                .fill(LinearGradient(colors: [.white.opacity(0.22), .white.opacity(0)], startPoint: .top, endPoint: .center))
                .padding(size * 0.075)
            Image(systemName: style.emblem)
                .font(.system(size: size * 0.36, weight: .black))
                .foregroundStyle(LinearGradient(colors: [.white, style.light], startPoint: .top, endPoint: .bottom))
                .shadow(color: style.dark.opacity(0.9), radius: size * 0.015, y: size * 0.015)
                .offset(y: emblemOffset)
        }
        .frame(width: width, height: height)
        .compositingGroup()
        .shadow(color: .black.opacity(0.45), radius: size * 0.04, y: size * 0.03)
    }

    private var emblemOffset: CGFloat {
        switch league {
        case .diamond: -size * 0.1
        case .master: size * 0.06
        case .bronze, .silver, .gold: -size * 0.03
        default: 0
        }
    }

    /// Štítek s římskou číslicí přes spodní hranu odznaku.
    private func divisionTag(_ style: RankedLeagueStyle, division: Int) -> some View {
        Text(RankedRank.roman(division))
            .font(.system(size: max(9, size * 0.17), weight: .black).width(.expanded))
            .foregroundStyle(style.light)
            .padding(.horizontal, size * 0.1)
            .padding(.vertical, size * 0.025)
            .background(style.dark, in: Capsule())
            .overlay(Capsule().strokeBorder(style.light.opacity(0.8), lineWidth: max(1, size * 0.015)))
            .offset(y: -size * 0.06)
            .fixedSize()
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
                    .shadow(color: style.mid.opacity(0.5), radius: 6)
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
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 110))], spacing: 20) {
            ForEach(RankedLeague.allCases) { league in
                ForEach(league.isTop ? [1] : [3, 2, 1], id: \.self) { division in
                    VStack {
                        RankedBadge(league: league, division: league.isTop ? nil : division, size: 80)
                        Text(RankedRank.title(league, league.isTop ? nil : division)).font(.caption).foregroundStyle(.white)
                    }
                }
            }
        }
        .padding()
    }
    .background(Color.black)
}
