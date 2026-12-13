import SwiftUI

/// Jedna vrstva Story (text nebo nálepka), velikosti násobí `k` plátna.
/// `scale` a `rotation` aplikuje plátno až na hotovou vrstvu.
struct StoryLayerView: View {
    var layer: SocialStoryLayer
    var k: CGFloat
    var onTap: (() -> Void)?
    /// Přehrávač: vrstva dotyky nechytá, o klepnutí rozhodne gesto plátna přes
    /// `StoryCanvas.hitLayer`. `onTap` tu slouží jen VoiceOveru. Builder chce klepnutí pro sebe.
    var passive = false

    var body: some View {
        if passive {
            content
                .allowsHitTesting(false)
                .modifier(StoryLayerAccessibilityAction(onTap: onTap))
        } else {
            content
                .contentShape(Rectangle())
                .onTapGesture { onTap?() }
                // Bez obsluhy klepnutí vrstva nic nechytá.
                .allowsHitTesting(onTap != nil)
                .accessibilityAddTraits(onTap != nil ? .isButton : [])
        }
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
        case .match(let match):
            StoryMatchSticker(match: match, variant: layer.variant, k: k)
        case .achievement(let achievement), .record(let achievement):
            StoryAchievementSticker(achievement: achievement, variant: layer.variant, k: k)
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

/// Vrstva s akcí je pro VoiceOver jedno tlačítko; aktivace volá `onTap` přímo.
private struct StoryLayerAccessibilityAction: ViewModifier {
    var onTap: (() -> Void)?

    func body(content: Content) -> some View {
        if let onTap {
            content
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(.isButton)
                .accessibilityAction { onTap() }
        } else {
            content
        }
    }
}

/// Textová vrstva: font, zarovnání a podklad podle stylu.
private struct StoryTextView: View {
    var text: SocialStoryText
    var k: CGFloat

    var body: some View {
        Text(text.text)
            .font(text.storyFont(k: k))
            .foregroundStyle(text.storyColor)
            .multilineTextAlignment(text.storyTextAlignment)
            .frame(width: text.width * k, alignment: text.storyFrameAlignment)
            .storyTextBackground(text, k: k)
            .fixedSize()
    }
}

/// Vzhled textové vrstvy; sdílí ho přehrávač i editor textu v builderu, aby vypadaly stejně.
extension SocialStoryText {
    func storyFont(k: CGFloat) -> SwiftUI.Font {
        let size = self.size * k
        switch font {
        case .classic: return .system(size: size, weight: .semibold)
        case .bold: return .system(size: size, weight: .black)
        case .mono: return .system(size: size, weight: .bold, design: .monospaced)
        case .serif: return .system(size: size, weight: .semibold, design: .serif)
        case .rounded: return .system(size: size, weight: .bold, design: .rounded)
        }
    }

    var storyTextAlignment: TextAlignment {
        switch align {
        case .left: return .leading
        case .center: return .center
        case .right: return .trailing
        }
    }

    var storyFrameAlignment: Alignment {
        switch align {
        case .left: return .leading
        case .center: return .center
        case .right: return .trailing
        }
    }

    var storyColor: Color { Color(storyHex: color) ?? .white }

    /// Plná barva podle kontrastu: světlý text na černé, tmavý na bílé.
    var storySolidBackground: Color {
        guard let (r, g, b) = Color.storyRGB(color) else { return .black }
        let luminance = 0.299 * r + 0.587 * g + 0.114 * b
        return luminance > 0.5 ? .black : .white
    }
}

extension View {
    /// Odsazení a podklad textu (žádný, plný, průsvitný).
    func storyTextBackground(_ text: SocialStoryText, k: CGFloat) -> some View {
        padding(StoryCanvasMetrics.textPadding * k)
            .background {
                switch text.background {
                case .none: EmptyView()
                case .solid: RoundedRectangle(cornerRadius: StoryCanvasMetrics.textCornerRadius * k).fill(text.storySolidBackground)
                case .translucent: RoundedRectangle(cornerRadius: StoryCanvasMetrics.textCornerRadius * k).fill(Color.black.opacity(0.45))
                }
            }
    }
}

/// Kapsle nálepky ve třech variantách. Nejvýš tak široká jako `safeZone`, delší text se zkrátí na konci.
private struct StorySticker<Content: View>: View {
    var variant: SocialStoryLayer.Variant
    var k: CGFloat
    @ViewBuilder var content: Content

    var body: some View {
        StoryWidthLimit(maxWidth: StoryCanvasGeometry.maxStickerWidth * k) {
            content
                .font(.system(size: StoryCanvasMetrics.stickerFont * k, weight: .bold))
                .foregroundStyle(variant.stickerForeground)
                .lineLimit(1)
                .truncationMode(.tail)
                .padding(.horizontal, StoryCanvasMetrics.stickerPadding * k)
                .frame(height: StoryCanvasMetrics.stickerHeight * k)
                .background { background }
        }
        .fixedSize()
    }

    @ViewBuilder private var background: some View {
        switch variant {
        case .light: Capsule().fill(Color.white)
        case .dark: Capsule().fill(Theme.cardInk)
        case .translucent: Capsule().fill(.thinMaterial).environment(\.colorScheme, .dark)
        }
    }
}

/// Nabídne obsahu nejvýš `maxWidth` (i bez nabídky, např. pod `.fixedSize()`), ale nenatahuje ho:
/// krátký obsah zůstane ve své přirozené šířce. `.frame(maxWidth:)` by vyplnil celou nabídku.
private struct StoryWidthLimit: Layout {
    var maxWidth: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = min(proposal.width ?? .infinity, maxWidth)
        return subviews.first?.sizeThatFits(ProposedViewSize(width: width, height: proposal.height)) ?? .zero
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        subviews.first?.place(
            at: CGPoint(x: bounds.midX, y: bounds.midY),
            anchor: .center,
            proposal: ProposedViewSize(width: bounds.width, height: bounds.height)
        )
    }
}

extension SocialStoryLayer.Variant {
    /// Barva obsahu nálepky: tmavá na bílé, jinak bílá.
    var stickerForeground: Color { self == .light ? Theme.cardInk : .white }
}

/// Podklad karty nálepky Dartiqo ve stejných variantách jako kapsle.
private struct StoryCardBackground: View {
    var variant: SocialStoryLayer.Variant
    var k: CGFloat

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: StoryCanvasMetrics.cardCornerRadius * k, style: .continuous)
        switch variant {
        case .light: shape.fill(Color.white)
        case .dark: shape.fill(Theme.cardInk)
        case .translucent: shape.fill(.thinMaterial).environment(\.colorScheme, .dark)
        }
    }
}

extension View {
    /// Pevná šířka, odsazení, podklad a popis pro VoiceOver karty nálepky.
    fileprivate func storyCard(width: CGFloat, variant: SocialStoryLayer.Variant, k: CGFloat, label: String) -> some View {
        padding(StoryCanvasMetrics.cardPadding * k)
            .frame(width: width * k, alignment: .leading)
            .foregroundStyle(variant.stickerForeground)
            .background { StoryCardBackground(variant: variant, k: k) }
            .fixedSize()
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(label)
    }
}

/// Jedna hodnota pod skóre na kartě zápasu ve Story.
struct StoryMatchStat: Equatable {
    var label: String
    var value: String
}

extension SocialMatchCard {
    /// Hodnoty nálepky, jen ty, které karta má: průměr vítěze, nejvyšší zavření, počet 180 (nad nulou).
    var stickerStats: [StoryMatchStat] {
        var stats: [StoryMatchStat] = []
        if let average = players.first(where: \.winner)?.average {
            stats.append(StoryMatchStat(label: "Průměr", value: SocialMatchCardView.decimal(average)))
        }
        if let highestCheckout { stats.append(StoryMatchStat(label: "Zavření", value: "\(highestCheckout)")) }
        if oneEighties > 0 { stats.append(StoryMatchStat(label: "180", value: "\(oneEighties)×")) }
        return stats
    }
}

/// Kompaktní karta zápasu: terč a název, hráči se skóre (vítěz nahoře) a hodnoty,
/// které karta má (průměr vítěze, nejvyšší zavření, 180).
private struct StoryMatchSticker: View {
    var match: SocialMatchCard
    var variant: SocialStoryLayer.Variant
    var k: CGFloat

    /// Vítěz nahoře, pak podle skóre.
    private var ordered: [SocialMatchCard.Player] {
        match.players.sorted { a, b in a.winner != b.winner ? a.winner : a.score > b.score }
    }

    private var stats: [StoryMatchStat] { match.stickerStats }

    var body: some View {
        VStack(alignment: .leading, spacing: StoryCanvasMetrics.cardSpacing * k) {
            HStack(spacing: StoryCanvasMetrics.cardSpacing * k) {
                Image(systemName: "target")
                    .font(.system(size: StoryCanvasMetrics.cardIconSize * k, weight: .bold))
                Text(match.title)
                    .font(.system(size: StoryCanvasMetrics.cardTitleFont * k, weight: .heavy))
                    .lineLimit(1)
                Spacer(minLength: 0)
            }
            ForEach(ordered.indices, id: \.self) { index in
                let player = ordered[index]
                HStack(spacing: StoryCanvasMetrics.cardSpacing * k) {
                    Text(player.name)
                        .font(.system(size: StoryCanvasMetrics.cardNameFont * k, weight: player.winner ? .heavy : .semibold))
                        .lineLimit(1)
                    if player.winner {
                        Image(systemName: "trophy.fill")
                            .font(.system(size: StoryCanvasMetrics.cardStatFont * k, weight: .bold))
                            .foregroundStyle(Theme.gold)
                    }
                    Spacer(minLength: 0)
                    Text("\(player.score)")
                        .font(.system(size: StoryCanvasMetrics.cardScoreFont * k, weight: .black).monospacedDigit())
                }
                .opacity(player.winner || !match.players.contains(where: \.winner) ? 1 : 0.7)
            }
            if !stats.isEmpty {
                HStack(spacing: StoryCanvasMetrics.cardSpacing * 2 * k) {
                    ForEach(stats.indices, id: \.self) { index in
                        VStack(alignment: .leading, spacing: 2 * k) {
                            Text(stats[index].label)
                                .font(.system(size: StoryCanvasMetrics.cardLabelFont * k, weight: .semibold))
                                .opacity(0.7)
                            Text(stats[index].value)
                                .font(.system(size: StoryCanvasMetrics.cardStatFont * k, weight: .heavy).monospacedDigit())
                        }
                    }
                }
                .lineLimit(1)
            }
        }
        .storyCard(width: StoryCanvasMetrics.matchCardWidth, variant: variant, k: k, label: match.accessibilitySummary)
    }
}

/// Kompaktní karta úspěchu nebo rekordu: symbol v barvách zdroje, štítek zdroje, titulek a hodnota.
private struct StoryAchievementSticker: View {
    var achievement: SocialAchievement
    var variant: SocialStoryLayer.Variant
    var k: CGFloat

    var body: some View {
        HStack(spacing: StoryCanvasMetrics.cardSpacing * 1.5 * k) {
            Image(systemName: achievement.symbol)
                .font(.system(size: StoryCanvasMetrics.cardIconSize * k, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: StoryCanvasMetrics.cardEmblemSize * k, height: StoryCanvasMetrics.cardEmblemSize * k)
                .background {
                    Circle().fill(LinearGradient(colors: achievement.tints, startPoint: .topLeading, endPoint: .bottomTrailing))
                }
            VStack(alignment: .leading, spacing: 4 * k) {
                Text(achievement.sourceLabel)
                    .font(.system(size: StoryCanvasMetrics.cardLabelFont * k, weight: .heavy))
                    .textCase(.uppercase)
                    .opacity(0.7)
                    .lineLimit(1)
                Text(achievement.title)
                    .font(.system(size: StoryCanvasMetrics.cardTitleFont * k, weight: .heavy))
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
                if let value = achievement.value {
                    Text(value)
                        .font(.system(size: StoryCanvasMetrics.cardValueFont * k, weight: .black).monospacedDigit())
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                }
            }
            Spacer(minLength: 0)
        }
        .storyCard(width: StoryCanvasMetrics.achievementCardWidth, variant: variant, k: k, label: achievement.accessibilitySummary)
    }
}

#Preview("Nálepky Dartiqo") {
    let match = SocialMatchCard(
        id: "m1", title: "Páteční liga", mode: "501", playedAt: nil, scoreLabel: "3:1",
        players: [
            SocialMatchCard.Player(name: "Jana Nováková", score: 1, average: 65.2, winner: false),
            SocialMatchCard.Player(name: "Petr Svoboda", score: 3, average: 78.4, winner: true),
        ],
        highestCheckout: 121, oneEighties: 2)
    let career = SocialAchievement(source: .career, key: "first_title", title: "První titul v kariéře",
                                   detail: nil, value: nil, date: nil, careerId: nil)
    let record = SocialAchievement(source: .record, key: "highest-checkout",
                                   title: PlayerRecord.title(for: "highest-checkout") ?? "Nejvyšší zavření",
                                   detail: nil, value: "121", date: nil, careerId: nil)
    let training = SocialAchievement(source: .training, key: TrainingAchievements.keys[3],
                                     title: TrainingAchievements.title(TrainingAchievements.keys[3]),
                                     detail: nil, value: nil, date: nil, careerId: nil)
    func layer(_ id: String, y: Double, _ variant: SocialStoryLayer.Variant, _ content: SocialStoryLayer.Content) -> SocialStoryLayer {
        SocialStoryLayer(id: id, x: 0.5, y: y, scale: 1, rotation: 0, z: 1, variant: variant, content: content)
    }
    return StoryCanvas(
        background: .local(.gradient("dusk")),
        layers: [
            layer("m", y: 0.15, .light, .match(match)),
            layer("a", y: 0.38, .dark, .achievement(career)),
            layer("r", y: 0.55, .translucent, .record(record)),
            layer("t", y: 0.71, .light, .achievement(training)),
            layer("p", y: 0.84, .dark, .playWithMe),
            layer("h", y: 0.92, .translucent, .hashtag("darts")),
        ]
    )
    .ignoresSafeArea()
}
