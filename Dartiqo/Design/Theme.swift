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
    /// Odstín typu „Výzva“ (karta, dlaždice). Purpurová do růžova, jiná než kvíz, This or That i žlutá značky.
    static let challenge = Color(red: 0.96, green: 0.38, blue: 0.74)
    /// Odstín typu „Hledám soupeře“ (karta, dlaždice). Tyrkysová, jiná než výzva, kvíz i žlutá značky.
    static let opponent = Color(red: 0.2, green: 0.8, blue: 0.78)
    /// Tmavý spodek prémiových karet ve feedu, do kterého se přelévá barva zdroje.
    static let cardInk = Color(red: 0.06, green: 0.06, blue: 0.07)

    /// Palety pozadí Stories ve stylu „wrapped“: 5 barev od okraje k jádru a tmavý základ.
    /// Id se shodují s `DESIGN_PALETTES` na serveru, pořadí je pořadí v panelu „Pozadí“.
    nonisolated static let storyPalettes: [StoryBackgroundPalette] = [
        StoryBackgroundPalette(id: "coral-prism", name: "Korálový hranol", colors: ["#6A782E", "#F8715F", "#989CFB", "#CFF6FC", "#67CFD6"], base: "#262521"),
        StoryBackgroundPalette(id: "neon-contour", name: "Neonové vrstevnice", colors: ["#643837", "#B16254", "#14D66B", "#48A2DC", "#A4DEF8"], base: "#222121"),
        StoryBackgroundPalette(id: "lime-ripple", name: "Limetkové vlnky", colors: ["#3E3A6D", "#4C4A97", "#A0A0F4", "#7FA83A", "#CCEC74"], base: "#1F1F1F"),
        StoryBackgroundPalette(id: "coral-night", name: "Korálová noc", colors: ["#3B2A29", "#714945", "#CC5C4C", "#F4948C", "#52A280"], base: "#1F1F1F"),
        StoryBackgroundPalette(id: "lavender-haze", name: "Levandulový opar", colors: ["#232239", "#3E3A6D", "#4C4A97", "#7293AB", "#A0A0F4"], base: "#1F1F1F"),
        StoryBackgroundPalette(id: "olive-glow", name: "Olivová záře", colors: ["#222F1E", "#42452D", "#5A5A3A", "#C7797C", "#CCEC74"], base: "#1F1F1F"),
        StoryBackgroundPalette(id: "ice-spectrum", name: "Ledové spektrum", colors: ["#B16254", "#14D66B", "#48A2DC", "#A0A0F4", "#CFF6FC"], base: "#141414"),
        StoryBackgroundPalette(id: "rose-heat", name: "Růžový žár", colors: ["#CC5C4C", "#F8715F", "#D387B0", "#989CFB", "#CFF6FC"], base: "#302020"),
        StoryBackgroundPalette(id: "iridescent-swirl", name: "Duhový vír", colors: ["#C24A3A", "#22CF6E", "#3C8CF0", "#86A8F6", "#D2D6FF"], base: "#1C1214"),
        StoryBackgroundPalette(id: "signal-arcs", name: "Signální oblouky", colors: ["#3A2F9E", "#7F8BE6", "#638149", "#A8C8A8", "#CDF1F2"], base: "#161618"),
        StoryBackgroundPalette(id: "album-crate", name: "Bedna desek", colors: ["#3A35B0", "#6F6AF0", "#3FBF7A", "#C9E46A", "#F2B54A"], base: "#1C1A3A"),
        StoryBackgroundPalette(id: "party-glow", name: "Párty záře", colors: ["#3E3A8C", "#F4948C", "#78D8F0", "#A0A0F4", "#DCD8FF"], base: "#141320"),
        StoryBackgroundPalette(id: "signal-green", name: "Signální zelená", colors: ["#4434B0", "#5D82E4", "#8FD8C6", "#5E9C34", "#447E24"], base: "#1E1D25"),
        StoryBackgroundPalette(id: "coral-sweep", name: "Korálový oblouk", colors: ["#5E7A2E", "#F07264", "#9C9CF8", "#62D3D3", "#E2FBF6"], base: "#1F1F1F"),
        StoryBackgroundPalette(id: "ember-tide", name: "Žhavý příliv", colors: ["#E2501E", "#F2913A", "#2F6FE0", "#74C9F2", "#EEF7FF"], base: "#1D1D21"),
        StoryBackgroundPalette(id: "mint-silk", name: "Mátové hedvábí", colors: ["#26C998", "#9CE9D2", "#F2CDE9", "#9CE9D2", "#26C998"], base: "#16C291"),
        StoryBackgroundPalette(id: "neon-poster", name: "Neonový plakát", colors: ["#8E2C2C", "#E0503C", "#22C86A", "#3C7EEA", "#7FE3EE"], base: "#121012"),
    ]

    /// Hotové návrhy pozadí Stories (pořadí v panelu „Pozadí“). Parametry: pruhy, výplň, zvlnění,
    /// rozmazání, úhel, zrno, pohyb.
    nonisolated static let storyPresets: [StoryBackgroundPreset] = [
        preset("signal-waves", "Signální vlny", .signal, "signal-green", "#1E1D25", [0.5, 0.5, 0.3, 0.95, 0, 0.35, 0.5]),
        preset("signal-arcs", "Signální oblouky", .arcs, "signal-arcs", "#161618", [0.5, 0.5, 0.35, 0.75, 0, 0.35, 0.5]),
        preset("coral-sweep", "Korálový vějíř", .sweep, "coral-sweep", "#1F1F1F", [0.55, 0.5, 0.2, 0.75, 0, 0.3, 0.5]),
        preset("ember-tide", "Žhavý příliv", .tide, "ember-tide", "#1D1D21", [0.4, 0.45, 0.6, 0.9, 0, 0.4, 0.5]),
        preset("neon-swirl", "Neonový vír", .liquid, "neon-poster", "#121012", [0.9, 0.25, 0.8, 0.85, 0, 0.45, 0.2]),
        preset("mint-silk", "Mátové hedvábí", .liquid, "mint-silk", "#16C291", [1, 0.55, 0.25, 0.65, 0, 0.15, 0.2]),
        preset("iridescent-swirl", "Duhový vír", .rings, "iridescent-swirl", "#1C1214", [0.95, 1, 0.95, 0.8, -0.15, 0.55, 0.5]),
        preset("party-glow", "Párty záře", .glow, "party-glow", "#141320", [0.5, 0.55, 0.6, 0.95, 0, 0.5, 0.2]),
        preset("album-crate", "Bedna desek", .liquid, "album-crate", "#1C1A3A", [0.55, 0.75, 0.6, 0.95, 0, 0.5, 0.2]),
        preset("prism-liquid", "Hranolová tekutina", .liquid, "coral-prism", "#262521", [0.85, 0.7, 0.8, 0.8, 0, 0.5, 0.2]),
        preset("neon-rings", "Neonové kruhy", .rings, "neon-contour", "#222121", [0.55, 0.7, 0.5, 0.85, -0.12, 0.5, 0.5]),
        preset("lime-arcs", "Limetkové oblouky", .edges, "lime-ripple", "#1F1F1F", [0.6, 0.5, 0.3, 0.85, 0, 0.35, 0.5]),
        preset("olive-corners", "Olivové rohy", .corners, "olive-glow", "#1F1F1F", [0.4, 0.6, 0.6, 0.95, 0, 0.4, 0.5]),
        preset("spectrum-corners", "Spektrální rohy", .corners, "neon-contour", "#222121", [0.55, 0.55, 0.6, 0.85, 0, 0.4, 0.5]),
        preset("coral-arcs", "Korálové oblouky", .arcs, "coral-night", "#1F1F1F", [0.35, 0.55, 0.3, 0.4, 0, 0.35, 0.5]),
        preset("lavender-corners", "Levandulové rohy", .corners, "lavender-haze", "#1F1F1F", [0.45, 0.6, 0.5, 0.85, 0, 0.4, 0.5]),
        preset("neon-ribbon", "Neonová stuha", .ribbon, "neon-contour", "#222121", [0.5, 0.65, 0.6, 0.85, 0.06, 0.5, 0.5]),
        preset("ice-rings", "Ledové kruhy", .rings, "ice-spectrum", "#141414", [0.7, 0.85, 0.4, 0.7, 0, 0.5, 0.5]),
        preset("rose-liquid", "Růžová tekutina", .liquid, "rose-heat", "#302020", [0.55, 0.5, 0.7, 0.85, 0, 0.5, 0.2]),
    ]

    /// Základy pozadí Stories v panelu „Pozadí“ (vedle nich je vlastní barva).
    nonisolated static let storyBases: [StoryBackgroundBase] = [
        StoryBackgroundBase(name: "Uhel", hex: "#1F1F1F"),
        StoryBackgroundBase(name: "Skoro černá", hex: "#141414"),
        StoryBackgroundBase(name: "Olivově černá", hex: "#262521"),
        StoryBackgroundBase(name: "Inkoust", hex: "#232239"),
    ]

    private nonisolated static func preset(
        _ id: String, _ name: String, _ style: StoryBackgroundStyle, _ palette: String, _ base: String, _ p: [Double]
    ) -> StoryBackgroundPreset {
        guard let colors = storyPalettes.first(where: { $0.id == palette })?.colors else {
            preconditionFailure("Neznámá paleta návrhu \(id): \(palette)")
        }
        let params = StoryBackgroundParams(bands: p[0], fill: p[1], warp: p[2], blur: p[3], angle: p[4], grain: p[5], motion: p[6])
        return StoryBackgroundPreset(id: id, name: name, design: StoryBackgroundDesign(style: style, colors: colors, base: base, params: params, motion: .flow))
    }

    /// Paleta barev textu ve Story (`#RRGGBB`): bílá, černá, značková žlutá a sedm dalších.
    /// Název čte VoiceOver místo hex kódu.
    static let storyTextColors: [(hex: String, name: String)] = [
        ("#FFFFFF", "Bílá"), ("#000000", "Černá"), ("#FEFC03", "Žlutá"), ("#FF3B30", "Červená"), ("#FF9500", "Oranžová"),
        ("#34C759", "Zelená"), ("#00C7BE", "Tyrkysová"), ("#0A84FF", "Modrá"), ("#AF52DE", "Fialová"), ("#FF2D92", "Růžová"),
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
    /// Barva double/treble kruhu a středu. Zásady v Safety ji mění na červenou.
    var ring: Color = Theme.brand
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
                let band = i % 2 == 0 ? ring : Color.white.opacity(0.85)
                context.fill(wedge(0.12, 0.93, a, b), with: .color(base))
                context.fill(wedge(0.87, 0.94, a, b), with: .color(band))
                context.fill(wedge(0.53, 0.60, a, b), with: .color(band))
                context.stroke(wedge(0.12, 0.94, a, b), with: .color(.white.opacity(0.16)), lineWidth: 0.8)
            }
            context.fill(Path(ellipseIn: CGRect(x: c.x - r * 0.10, y: c.y - r * 0.10, width: r * 0.20, height: r * 0.20)), with: .color(.white.opacity(0.85)))
            context.fill(Path(ellipseIn: CGRect(x: c.x - r * 0.04, y: c.y - r * 0.04, width: r * 0.08, height: r * 0.08)), with: .color(ring))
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
