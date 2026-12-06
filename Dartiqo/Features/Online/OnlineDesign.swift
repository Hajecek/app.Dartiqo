import SwiftUI

/// Hlavička obrazovky jako v průvodci zápasem: žlutý eyebrow, velký nadpis a popisek.
struct OnlineHeader: View {
    var eyebrow: String
    var title: String
    var subtitle: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(eyebrow.uppercased())
                .font(.system(size: 13, weight: .semibold))
                .kerning(1.2)
                .foregroundStyle(Theme.brand)
            Text(title)
                .font(.system(size: 46, weight: .black).width(.expanded))
                .kerning(-1.4)
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.55)
                .accessibilityAddTraits(.isHeader)
            if let subtitle {
                Text(subtitle)
                    .font(.system(size: 15))
                    .foregroundStyle(.white.opacity(0.5))
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 2)
    }
}

/// Nadpis skupiny velkými písmeny, stejně jako „MOJE HRY“ na Domů a skupiny pravidel v průvodci.
struct OnlineSectionHeader: View {
    var title: String
    var value: String?

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title.uppercased())
            Spacer(minLength: 8)
            if let value {
                Text(value.uppercased())
                    .monospacedDigit()
                    .foregroundStyle(Theme.brand)
            }
        }
        .font(.system(size: 13, weight: .semibold))
        .kerning(1.2)
        .foregroundStyle(.white.opacity(0.42))
        .padding(.horizontal, 5)
        .accessibilityAddTraits(.isHeader)
    }
}

/// Tmavá karta lobby. Stejná jako karty průvodce zápasem (`setupCard`).
struct LobbyPanel: ViewModifier {
    var highlight = false

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: 24, style: .continuous)
        content
            .background(Color(white: 0.085), in: shape)
            .clipShape(shape)
            .overlay(shape.strokeBorder(highlight ? Theme.brand : Color.white.opacity(0.06), lineWidth: highlight ? 1.5 : 1))
    }
}

/// Oddělovač řádků uvnitř karty.
struct OnlineRowDivider: View {
    var leading: CGFloat = 0
    var body: some View {
        Rectangle()
            .fill(Color.white.opacity(0.06))
            .frame(height: 1)
            .padding(.leading, leading)
    }
}

/// Malá žlutá ikona v zaobleném čtverci, jako u karty „Jako minule“.
struct OnlineTileIcon: View {
    var symbol: String
    var filled = true
    var size: CGFloat = 44

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: size * 0.4, weight: .bold))
            .foregroundStyle(filled ? Color.black : Theme.brand)
            .frame(width: size, height: size)
            .background(filled ? Theme.brand : Theme.brand.opacity(0.14), in: RoundedRectangle(cornerRadius: size * 0.3, style: .continuous))
            .accessibilityHidden(true)
    }
}

/// Upozornění v kartě. Úspěch zeleně, chyba červeně.
struct OnlineNotice: View {
    var text: String
    var success = false

    var body: some View {
        Label(text, systemImage: success ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
            .font(.system(size: 15, weight: .medium))
            .foregroundStyle(success ? Theme.positive : Color.red)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .background((success ? Theme.positive : Color.red).opacity(0.12), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }
}

/// Malý žlutý štítek.
struct OnlinePill: View {
    var text: String
    var accent = true

    var body: some View {
        Text(text)
            .font(.system(size: 11, weight: .heavy))
            .kerning(0.4)
            .foregroundStyle(accent ? Color.black : .white.opacity(0.75))
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(accent ? Theme.brand : Color.white.opacity(0.08), in: Capsule())
    }
}

/// Stisk zmenší kartu, stejně jako v průvodci.
struct OnlinePressScale: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.smooth(duration: 0.2), value: configuration.isPressed)
    }
}

/// Malé žluté tlačítko do řádku (Připojit, Pozvat).
struct OnlineCapsuleButton: View {
    var title: String
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(.black)
                .padding(.horizontal, 16)
                .padding(.vertical, 9)
                .background(Theme.brand, in: Capsule())
        }
        .buttonStyle(OnlinePressScale())
    }
}

/// Barva procenta dokončených zápasů: zelená spolehlivý, žlutá průměr, červená časté vzdávání.
enum OnlineCompletion {
    static func color(_ percent: Double?) -> Color {
        guard let percent else { return .white.opacity(0.5) }
        if percent >= 90 { return Theme.positive }
        if percent >= 70 { return Theme.brand }
        return .red
    }
}

struct OnlineToast: Equatable {
    var text: String
    var serial: Int
}

/// Potvrzení ve skleněné kapsli nahoře nad obsahem. Samo zmizí po dvou sekundách.
struct OnlineToastView: View {
    var toast: OnlineToast

    var body: some View {
        Label(toast.text, systemImage: "checkmark.circle.fill")
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(.white)
            .symbolRenderingMode(.palette)
            .labelStyle(OnlineToastLabel())
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .glassEffect(.regular, in: Capsule())
            .accessibilityAddTraits(.isStaticText)
    }
}

private struct OnlineToastLabel: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 8) {
            configuration.icon.foregroundStyle(Theme.positive)
            configuration.title
        }
    }
}
