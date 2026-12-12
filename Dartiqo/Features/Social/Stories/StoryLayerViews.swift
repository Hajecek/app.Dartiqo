import SwiftUI

/// Jedna vrstva Story (text nebo nálepka), velikosti násobí `k` plátna.
/// `scale` a `rotation` aplikuje plátno až na hotovou vrstvu.
struct StoryLayerView: View {
    var layer: SocialStoryLayer
    var k: CGFloat
    var onTap: (() -> Void)?

    var body: some View {
        content
            .contentShape(Rectangle())
            .onTapGesture { onTap?() }
            // Bez obsluhy klepnutí vrstva nic nechytá a klepnutí projde k přehrávači.
            .allowsHitTesting(onTap != nil)
    }

    @ViewBuilder private var content: some View {
        switch layer.content {
        case .text(let text):
            StoryTextView(text: text, k: k)
        case .emoji(let emoji):
            Text(emoji)
                .font(.system(size: StoryCanvasMetrics.emojiSize * k))
                .fixedSize()
        case .mention(let username, _):
            StorySticker(variant: layer.variant, k: k) { Text("@\(username)") }
        case .hashtag(let tag):
            StorySticker(variant: layer.variant, k: k) { Text("#\(tag)") }
        case .location(let location):
            StorySticker(variant: layer.variant, k: k) {
                Label(location.name, systemImage: "mappin.circle.fill")
            }
        case .time(let date):
            StorySticker(variant: layer.variant, k: k) { Text(Self.time(date)) }
        case .playWithMe:
            StorySticker(variant: layer.variant, k: k) {
                Label("Zahraj si se mnou", systemImage: "target")
            }
        case .unsupported:
            EmptyView()
        }
    }

    /// `HH:mm` v místní časové zóně (formatter jen jeden, ne při každém vykreslení).
    private static let timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return formatter
    }()

    private static func time(_ date: Date) -> String {
        timeFormatter.timeZone = .current
        return timeFormatter.string(from: date)
    }
}

/// Textová vrstva: font, zarovnání a podklad podle stylu.
private struct StoryTextView: View {
    var text: SocialStoryText
    var k: CGFloat

    private var font: Font {
        let size = text.size * k
        switch text.font {
        case .classic: return .system(size: size, weight: .semibold)
        case .bold: return .system(size: size, weight: .black)
        case .mono: return .system(size: size, weight: .bold, design: .monospaced)
        case .serif: return .system(size: size, weight: .semibold, design: .serif)
        case .rounded: return .system(size: size, weight: .bold, design: .rounded)
        }
    }

    private var textAlignment: TextAlignment {
        switch text.align {
        case .left: return .leading
        case .center: return .center
        case .right: return .trailing
        }
    }

    private var frameAlignment: Alignment {
        switch text.align {
        case .left: return .leading
        case .center: return .center
        case .right: return .trailing
        }
    }

    private var color: Color { Color(storyHex: text.color) ?? .white }

    /// Plná barva podle kontrastu: světlý text na černé, tmavý na bílé.
    private var solidBackground: Color {
        guard let (r, g, b) = Color.storyRGB(text.color) else { return .black }
        let luminance = 0.299 * r + 0.587 * g + 0.114 * b
        return luminance > 0.5 ? .black : .white
    }

    var body: some View {
        let padding = StoryCanvasMetrics.textPadding * k
        Text(text.text)
            .font(font)
            .foregroundStyle(color)
            .multilineTextAlignment(textAlignment)
            .frame(width: text.width * k, alignment: frameAlignment)
            .padding(padding)
            .background {
                switch text.background {
                case .none: EmptyView()
                case .solid: RoundedRectangle(cornerRadius: StoryCanvasMetrics.textCornerRadius * k).fill(solidBackground)
                case .translucent: RoundedRectangle(cornerRadius: StoryCanvasMetrics.textCornerRadius * k).fill(Color.black.opacity(0.45))
                }
            }
            .fixedSize()
    }
}

/// Kapsle nálepky ve třech variantách.
private struct StorySticker<Content: View>: View {
    var variant: SocialStoryLayer.Variant
    var k: CGFloat
    @ViewBuilder var content: Content

    private var foreground: Color { variant == .light ? Theme.cardInk : .white }

    var body: some View {
        content
            .font(.system(size: StoryCanvasMetrics.stickerFont * k, weight: .bold))
            .foregroundStyle(foreground)
            .lineLimit(1)
            .padding(.horizontal, StoryCanvasMetrics.stickerPadding * k)
            .frame(height: StoryCanvasMetrics.stickerHeight * k)
            .background { background }
            .fixedSize()
    }

    @ViewBuilder private var background: some View {
        switch variant {
        case .light: Capsule().fill(Color.white)
        case .dark: Capsule().fill(Theme.cardInk)
        case .translucent: Capsule().fill(.ultraThinMaterial)
        }
    }
}
