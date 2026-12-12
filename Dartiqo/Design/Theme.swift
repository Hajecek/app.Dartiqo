import SwiftUI
import UIKit

/// SF Rounded. Velikosti drží Dynamic Type tam, kde jde o text rozhraní.
enum AppFont {
    static func display(_ size: CGFloat, weight: Font.Weight = .bold) -> Font {
        .system(size: size, weight: weight)
    }
    static func title(_ size: CGFloat = 22, weight: Font.Weight = .bold) -> Font {
        .system(size: size, weight: weight)
    }
    static func body(_ size: CGFloat = 17, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight)
    }
    static func caption(_ size: CGFloat = 13, weight: Font.Weight = .medium) -> Font {
        .system(size: size, weight: weight)
    }
    static var score: Font { .system(size: 56, weight: .bold) }
}

/// Dartiqo — značková žlutá #FEFC03 a černá, zelená jen pro úspěch.
/// Pozadí jsou systémová, aby seděl světlý i tmavý režim, zvýšený kontrast a materiály.
enum Theme {
    /// Značková žlutá #FEFC03.
    static let brand = Color(red: 254 / 255, green: 252 / 255, blue: 3 / 255)
    static let brandBlack = Color.black

    /// Text a ikony. Žlutá na bílém pozadí není čitelná, proto ve světlém režimu černá.
    static let accent = Color(uiColor: UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 254 / 255, green: 252 / 255, blue: 3 / 255, alpha: 1)
            : .black
    })
    /// Výplň tlačítek a zvýraznění.
    static let accentFill = brand
    /// Text na `accentFill`.
    static let onAccent = Color.black
    /// Úspěch, výhra, průběh. Nezávislá na akcentu, aby barva nebyla jediný signál u ikon s textem.
    static let positive = Color(uiColor: UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 0.30, green: 0.85, blue: 0.52, alpha: 1)   // #4DD984
            : UIColor(red: 0.05, green: 0.48, blue: 0.28, alpha: 1)   // #0D7A47
    })
    /// Chyba, špatná odpověď. Protějšek `positive`.
    static let negative = Color(uiColor: UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 1.00, green: 0.42, blue: 0.42, alpha: 1)   // #FF6B6B
            : UIColor(red: 0.76, green: 0.13, blue: 0.16, alpha: 1)   // #C22129
    })

    static let background = Color(uiColor: .systemGroupedBackground)
    static let card = Color(uiColor: .secondarySystemGroupedBackground)
    static let stroke = Color(uiColor: .separator).opacity(0.35)
    /// Tmavé plátno kamery. Není to barva textu.
    static let ink = Color.black

    static let action = accent
    /// Barva hráče podle pořadí v zápase. Všechny jsou světlé, text na nich je černý.
    static let playerColors: [Color] = [
        brand,
        Color(red: 0.35, green: 0.78, blue: 1),
        Color(red: 1, green: 0.55, blue: 0.25),
        Color(red: 0.95, green: 0.45, blue: 0.85)
    ]
    static func playerColor(_ index: Int) -> Color { playerColors[((index % playerColors.count) + playerColors.count) % playerColors.count] }
    /// Světle modrá (fotky, ankety). Stejná jako druhá barva hráče.
    static let sky = playerColors[1]
    static let mint = positive
    static let volt = positive
    /// Teplá zlatá (kariérní úspěchy, trofeje). Přechod ze značkové žluté do ní.
    static let gold = Color(red: 1, green: 0.66, blue: 0.12)
    /// Odstín typu „Úspěch“ (karta, dlaždice, pruh druhů v composeru).
    static let achievement = gold
    /// Odstín typu „Kvíz“ (karta, dlaždice). Fialová, aby se nepletla se správně/špatně.
    static let quiz = Color(red: 0.66, green: 0.55, blue: 1)
    /// Upozornění ve formuláři (stejná odpověď, chybí správná, blížící se limit).
    static let warning = Color.orange
    /// Odstín typu „This or That“ (karta, dlaždice). Korálová, první polovina; druhá je `sky`.
    static let thisOrThat = Color(red: 1, green: 0.42, blue: 0.42)
    /// Tmavý spodek prémiových karet ve feedu, do kterého se přelévá barva zdroje.
    static let cardInk = Color(red: 0.06, green: 0.06, blue: 0.07)

    /// Přechody pozadí Stories podle klíče ze serveru. Tmavé, aby pod nimi byl čitelný bílý text.
    static let storyGradients: [String: [Color]] = [
        "dusk": [Color(red: 0.16, green: 0.12, blue: 0.36), Color(red: 0.48, green: 0.20, blue: 0.46), Color(red: 0.80, green: 0.36, blue: 0.40)],
        "ember": [Color(red: 0.32, green: 0.07, blue: 0.10), Color(red: 0.70, green: 0.20, blue: 0.12), Color(red: 0.88, green: 0.42, blue: 0.10)],
        "ocean": [Color(red: 0.03, green: 0.14, blue: 0.30), Color(red: 0.05, green: 0.38, blue: 0.55), Color(red: 0.10, green: 0.56, blue: 0.62)],
        "forest": [Color(red: 0.04, green: 0.18, blue: 0.14), Color(red: 0.10, green: 0.38, blue: 0.24), Color(red: 0.30, green: 0.52, blue: 0.22)],
        "violet": [Color(red: 0.18, green: 0.08, blue: 0.40), Color(red: 0.44, green: 0.18, blue: 0.68), Color(red: 0.66, green: 0.30, blue: 0.72)],
        "steel": [Color(red: 0.10, green: 0.12, blue: 0.16), Color(red: 0.24, green: 0.28, blue: 0.34), Color(red: 0.38, green: 0.43, blue: 0.50)],
        "sunrise": [Color(red: 0.50, green: 0.14, blue: 0.30), Color(red: 0.82, green: 0.34, blue: 0.26), Color(red: 0.90, green: 0.56, blue: 0.20)],
        "night": [Color(red: 0.02, green: 0.03, blue: 0.10), Color(red: 0.07, green: 0.09, blue: 0.22)],
    ]

    /// Paleta barev textu ve Story (`#RRGGBB`): bílá, černá, značková žlutá a sedm dalších.
    static let storyTextColors = [
        "#FFFFFF", "#000000", "#FEFC03", "#FF3B30", "#FF9500",
        "#34C759", "#00C7BE", "#0A84FF", "#AF52DE", "#FF2D92",
    ]

    static let heroWash = LinearGradient(
        colors: [Color(white: 0.14), .black],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
}

struct PrimaryButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .foregroundStyle(Theme.onAccent)
            .background(Theme.accentFill, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .opacity(configuration.isPressed ? 0.82 : 1)
    }
}

struct Surface: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(16)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(Theme.stroke, lineWidth: 0.5)
            )
    }
}

extension View {
    func surface() -> some View { modifier(Surface()) }
    func screen() -> some View { frame(maxWidth: .infinity, maxHeight: .infinity).background(Theme.background) }
}

/// Tmavé pozadí hlavní karty obrazovky (hráč, bilance): přechod, žlutá záře vlevo nahoře a jemný okraj.
struct HeroCardBackground: View {
    var cornerRadius: CGFloat = 28
    var glow: Color = Theme.brand

    var body: some View {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            .fill(Theme.heroWash)
            .overlay(alignment: .topLeading) {
                Circle()
                    .fill(glow.opacity(0.16))
                    .frame(width: 140, height: 140)
                    .blur(radius: 36)
                    .offset(x: -36, y: -48)
                    .accessibilityHidden(true)
            }
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.08), lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
    }
}

/// Nadpis sekce: ikona v akcentu a titulek.
struct BlockLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 8) {
            configuration.icon
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.accent)
            configuration.title
        }
    }
}

struct Eyebrow: View {
    var text: String
    var body: some View {
        Text(text.uppercased())
            .font(.caption.weight(.semibold))
            .foregroundStyle(.secondary)
    }
}

struct StatTile: View {
    var value: String
    var label: String
    var icon: String
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(label, systemImage: icon)
                .font(.caption)
                .foregroundStyle(.secondary)
                .labelStyle(.titleAndIcon)
            Text(value)
                .font(.title.weight(.bold))
                .monospacedDigit()
                .minimumScaleFactor(0.6)
                .lineLimit(1)
                .foregroundStyle(Theme.positive)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .surface()
    }
}

struct Avatar: View {
    var name: String
    var bot = false
    var size: CGFloat = 44
    var photo: Data?
    /// Obrázek z assetů, třeba portrét bota.
    var asset: String?
    var body: some View {
        ZStack {
            Circle()
                .fill(bot ? Theme.positive.opacity(0.18) : Theme.accent.opacity(0.16))
            if let asset {
                Image(asset)
                    .resizable()
                    .scaledToFill()
            } else if let photo, let image = UIImage(data: photo) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else if bot {
                Image(systemName: "cpu")
                    .font(.system(size: size * 0.4, weight: .semibold))
                    .foregroundStyle(Theme.positive)
            } else {
                Text(String(name.prefix(1)).uppercased())
                    .font(.system(size: size * 0.4, weight: .semibold))
                    .foregroundStyle(Theme.accent)
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .accessibilityHidden(true)
    }
}

struct DartboardArt: View {
    var body: some View {
        Canvas { context, size in
            let c = CGPoint(x: size.width / 2, y: size.height / 2)
            let r = min(size.width, size.height) * 0.46
            func wedge(_ inner: Double, _ outer: Double, _ a: Double, _ b: Double) -> Path {
                var p = Path()
                p.addArc(center: c, radius: r * outer, startAngle: .degrees(a), endAngle: .degrees(b), clockwise: false)
                p.addArc(center: c, radius: r * inner, startAngle: .degrees(b), endAngle: .degrees(a), clockwise: true)
                p.closeSubpath()
                return p
            }
            for i in 0..<20 {
                let a = Double(i) * 18 - 99
                let b = a + 18
                let base = i % 2 == 0 ? Color.white.opacity(0.08) : Color.white.opacity(0.18)
                let band = i % 2 == 0 ? Theme.brand : Color.white.opacity(0.85)
                context.fill(wedge(0.12, 0.93, a, b), with: .color(base))
                context.fill(wedge(0.87, 0.94, a, b), with: .color(band))
                context.fill(wedge(0.53, 0.60, a, b), with: .color(band))
                context.stroke(wedge(0.12, 0.94, a, b), with: .color(.white.opacity(0.16)), lineWidth: 0.8)
            }
            context.fill(Path(ellipseIn: CGRect(x: c.x - r * 0.10, y: c.y - r * 0.10, width: r * 0.20, height: r * 0.20)), with: .color(.white.opacity(0.85)))
            context.fill(Path(ellipseIn: CGRect(x: c.x - r * 0.04, y: c.y - r * 0.04, width: r * 0.08, height: r * 0.08)), with: .color(Theme.brand))
        }
        .accessibilityHidden(true)
    }
}

struct EmptyCard: View {
    var title: String
    var subtitle: String
    var symbol = "target"
    var body: some View {
        ContentUnavailableView(title, systemImage: symbol, description: Text(subtitle))
            .frame(maxWidth: .infinity)
    }
}

#if DEBUG
#Preview("Avatar") {
    HStack(spacing: 16) {
        Avatar(name: "Ty", size: 64)
        Avatar(name: "Bot", bot: true, size: 64, asset: BotLevel.get(5).photo)
    }
    .padding()
    .background(Color.black)
}
#Preview("EmptyCard") {
    EmptyCard(title: "Zatím nic", subtitle: "Až odehraješ první zápas, uvidíš ho tady.")
        .padding()
}
#endif
