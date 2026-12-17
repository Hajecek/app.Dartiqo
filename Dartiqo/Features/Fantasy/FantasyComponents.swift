import SwiftUI

/// Vizuální jazyk Fantasy: černé plochy, žlutý akcent Dartiqo, výrazná široká typografie.
enum FantasyStyle {
    static let surface = Color.white.opacity(0.075)
    static let raised = Color.white.opacity(0.13)
    static let line = Color.white.opacity(0.08)
    static let dim = Color.white.opacity(0.45)

    static func categoryColor(_ code: String) -> Color {
        switch code {
        case "SUPERSTAR": Theme.brand
        case "ELITE": Color(red: 1, green: 0.55, blue: 0.2)
        case "CHALLENGER": Color(red: 0.36, green: 0.66, blue: 1)
        case "CONTENDER": Color(red: 0.3, green: 0.85, blue: 0.55)
        case "UNDERDOG": Color(red: 0.78, green: 0.5, blue: 1)
        default: .white
        }
    }

    static func color(hex: String) -> Color {
        let s = hex.trimmingCharacters(in: CharacterSet(charactersIn: "#"))
        guard s.count == 6, let v = UInt32(s, radix: 16) else { return Theme.brand }
        return Color(red: Double((v >> 16) & 0xFF) / 255, green: Double((v >> 8) & 0xFF) / 255, blue: Double(v & 0xFF) / 255)
    }

    static func display(_ size: CGFloat) -> Font { .system(size: size, weight: .black).width(.expanded) }
}

/// Klubový emblém: symbol na barevném štítu.
struct FantasyEmblemBadge: View {
    var code: String
    var primary: Color = Theme.brand
    var secondary: Color = .black
    var size: CGFloat = 44

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.3, style: .continuous)
                .fill(primary.gradient)
            Image(systemName: FantasyText.emblemSymbol(code))
                .font(.system(size: size * 0.46, weight: .black))
                .foregroundStyle(secondary)
        }
        .frame(width: size, height: size)
        .overlay(
            // Tenký okraj: emblém zůstane vidět i na stejně barevném podkladu (zvýrazněný řádek)
            RoundedRectangle(cornerRadius: size * 0.3, style: .continuous).strokeBorder(Color.black.opacity(0.35), lineWidth: max(1, size / 36))
        )
        .accessibilityHidden(true)
    }
}

/// Štítek kategorie s násobičem bodů.
struct FantasyCategoryTag: View {
    var code: String
    var showMultiplier = false

    var body: some View {
        let cat = FantasyCategory(rawValue: code)
        HStack(spacing: 4) {
            Text((cat?.name ?? code).uppercased())
            if showMultiplier, let cat { Text(cat.multiplier).opacity(0.6) }
        }
        .font(.system(size: 10, weight: .heavy))
        .kerning(0.8)
        .lineLimit(1)
        .fixedSize()
        .foregroundStyle(.black)
        .padding(.horizontal, 7)
        .padding(.vertical, 3)
        .background(FantasyStyle.categoryColor(code), in: Capsule())
    }
}

/// Malý kulatý odznak (C = kapitán, V = vicekapitán).
struct FantasyArmband: View {
    var letter: String
    var filled = true

    var body: some View {
        Text(letter)
            .font(.system(size: 11, weight: .black))
            .foregroundStyle(filled ? .black : .white)
            .frame(width: 20, height: 20)
            .background(filled ? Theme.brand : Color.white.opacity(0.18), in: Circle())
            .accessibilityLabel(letter == "C" ? "Kapitán" : "Vicekapitán")
    }
}

/// Iniciály hráče (fotky jen z licencovaného zdroje – zatím žádné).
struct FantasyPlayerAvatar: View {
    var name: String
    var category: String
    var size: CGFloat = 48

    var body: some View {
        let initials = name.split(separator: " ").prefix(2).compactMap(\.first).map(String.init).joined()
        Text(initials)
            .font(.system(size: size * 0.36, weight: .heavy).width(.expanded))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(
                Circle().fill(LinearGradient(colors: [FantasyStyle.categoryColor(category).opacity(0.55), Color(white: 0.12)], startPoint: .topLeading, endPoint: .bottomTrailing))
            )
            .overlay(Circle().strokeBorder(FantasyStyle.categoryColor(category).opacity(0.8), lineWidth: 1.5))
            .accessibilityHidden(true)
    }
}

/// Výrazné číslo s popiskem (body, hotovost, pořadí).
struct FantasyStat: View {
    var label: String
    var value: String
    var tint: Color = .white
    var large = false

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label.uppercased())
                .font(.system(size: 10, weight: .bold))
                .kerning(1)
                .foregroundStyle(FantasyStyle.dim)
            Text(value)
                .font(FantasyStyle.display(large ? 30 : 20))
                .kerning(-0.6)
                .foregroundStyle(tint)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .contentTransition(.numericText())
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

struct FantasySectionTitle: View {
    var title: String
    var trailing: String?

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title.uppercased())
                .font(.system(size: 12, weight: .heavy))
                .kerning(1.4)
                .foregroundStyle(FantasyStyle.dim)
            Spacer()
            if let trailing {
                Text(trailing)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(FantasyStyle.dim)
            }
        }
        .padding(.horizontal, 22)
        .padding(.top, 26)
        .padding(.bottom, 10)
        .accessibilityAddTraits(.isHeader)
    }
}

struct FantasyCard<Content: View>: View {
    var padding: CGFloat = 18
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(FantasyStyle.surface, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
            .padding(.horizontal, 20)
    }
}

/// Prázdný / chybový stav.
struct FantasyPlaceholder: View {
    var symbol: String
    var title: String
    var text: String?
    var tint: Color = .white

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: symbol)
                .font(.system(size: 30, weight: .bold))
                .foregroundStyle(tint.opacity(0.8))
            Text(title)
                .font(.system(size: 18, weight: .heavy).width(.expanded))
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
            if let text {
                Text(text)
                    .font(.system(size: 14))
                    .foregroundStyle(FantasyStyle.dim)
                    .multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 36)
        .padding(.horizontal, 28)
    }
}

/// Kostra při načítání.
struct FantasySkeleton: View {
    var height: CGFloat = 120
    @State private var on = false

    var body: some View {
        RoundedRectangle(cornerRadius: 24, style: .continuous)
            .fill(FantasyStyle.surface)
            .overlay(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(Color.white.opacity(on ? 0.05 : 0.0))
            )
            .frame(height: height)
            .padding(.horizontal, 20)
            .onAppear { withAnimation(.easeInOut(duration: 0.9).repeatForever()) { on = true } }
            .accessibilityHidden(true)
    }
}

/// Hlavní žluté tlačítko.
struct FantasyPrimaryButtonStyle: ButtonStyle {
    var enabled = true

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 17, weight: .heavy).width(.expanded))
            .foregroundStyle(enabled ? .black : .white.opacity(0.4))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 17)
            .background(enabled ? Theme.brand : Color.white.opacity(0.1), in: Capsule())
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.snappy(duration: 0.15), value: configuration.isPressed)
    }
}

struct FantasyPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.85 : 1)
            .animation(.snappy(duration: 0.15), value: configuration.isPressed)
    }
}

/// Odpočet do uzávěrky (aktualizuje se každou minutu).
struct FantasyCountdown: View {
    var deadline: String?

    var body: some View {
        TimelineView(.periodic(from: .now, by: 30)) { ctx in
            Text(text(now: ctx.date))
                .contentTransition(.numericText())
        }
    }

    private func text(now: Date) -> String {
        guard let d = FantasyText.date(deadline) else { return "—" }
        let s = Int(d.timeIntervalSince(now))
        if s <= 0 { return "Uzavřeno" }
        let days = s / 86_400, hours = (s % 86_400) / 3600, minutes = (s % 3600) / 60
        if days > 0 { return "\(days) d \(hours) h" }
        if hours > 0 { return "\(hours) h \(minutes) min" }
        return "\(minutes) min"
    }
}

/// Štítek ukázkových dat (jen DEBUG demo režim).
struct FantasyDemoBanner: View {
    var body: some View {
        Label("Ukázková data – smyšlení hráči a výsledky", systemImage: "testtube.2")
            .font(.system(size: 12, weight: .bold))
            .foregroundStyle(.black)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(Color.orange, in: Capsule())
    }
}
