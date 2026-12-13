import SwiftUI

/// Druh nálepky v nabídce builderu.
nonisolated enum StoryStickerKind: CaseIterable, Identifiable, Hashable {
    case mention, hashtag, location, time, emoji, match, achievement, playWithMe

    var id: Self { self }

    var title: String {
        switch self {
        case .mention: "Hráč"
        case .hashtag: "Hashtag"
        case .location: "Místo"
        case .time: "Čas"
        case .emoji: "Emoji"
        case .match: "Zápas"
        case .achievement: "Úspěch"
        case .playWithMe: "Zahraj si se mnou"
        }
    }

    var icon: String {
        switch self {
        case .mention: "at"
        case .hashtag: "number"
        case .location: "mappin.circle.fill"
        case .time: "clock.fill"
        case .emoji: "face.smiling"
        case .match: "target"
        case .achievement: "trophy.fill"
        case .playWithMe: "person.2.fill"
        }
    }

    /// Nálepky Dartiqo se počítají do limitu 10 na Story.
    var isDartiqo: Bool {
        switch self {
        case .match, .achievement, .playWithMe: true
        default: false
        }
    }

    /// Čas a „Zahraj si se mnou“ se přidají hned, ostatní mají svůj výběr.
    var needsPicker: Bool {
        switch self {
        case .time, .playWithMe: false
        default: true
        }
    }
}

/// Nabídka nálepek: mřížka druhů a výběr obsahu ve stejném sheetu (navigace se šipkou zpět).
/// Po přidání nálepky ohlásí `onAdded` (haptika v builderu, sheet se hned zavírá) a zavře sheet přes `onDone`.
struct StoryStickerTray: View {
    let model: StoryBuilderModel
    let onAdded: () -> Void
    let onDone: () -> Void

    @State private var path: [StoryStickerKind] = []

    init(model: StoryBuilderModel, onAdded: @escaping () -> Void = {}, onDone: @escaping () -> Void) {
        self.model = model
        self.onAdded = onAdded
        self.onDone = onDone
    }

    /// Reakce ze Social, pak šipkové a sportovní emoji. Každé je jeden grafém.
    static let storyEmoji: [String] = SocialAPI.emojis + [
        "😎", "🙌", "👑", "🍀", "👏", "💯",
        "🥇", "🎉", "🥳", "😂", "🤯", "😱",
        "😤", "🤞", "🍻", "💥", "🌟", "🤩"
    ]

    private static let columns = Array(repeating: GridItem(.flexible(), spacing: 10), count: 4)

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(spacing: 16) {
                    LazyVGrid(columns: Self.columns, spacing: 10) {
                        ForEach(StoryStickerKind.allCases) { kind in
                            tile(kind)
                        }
                    }
                    if let limit = limitText {
                        Text(limit)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.6))
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: .infinity)
                    }
                }
                .padding(16)
            }
            .navigationTitle("Nálepky")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Zavřít", systemImage: "xmark", action: onDone)
                }
            }
            .navigationDestination(for: StoryStickerKind.self) { kind in
                picker(kind)
            }
        }
    }

    // MARK: - Mřížka

    /// Za blok se u Dartiqo druhů považuje `.playWithMe`, u ostatních libovolná běžná nálepka.
    private func block(_ kind: StoryStickerKind) -> StoryBuilderModel.StickerBlock? {
        model.stickerBlock(for: kind.isDartiqo ? .playWithMe : .emoji("🎯"))
    }

    private var limitText: String? {
        let blocks = StoryStickerKind.allCases.compactMap(block)
        if blocks.contains(.layers) { return "Story může mít nejvýš \(StoryBuilderModel.maxLayers) prvků." }
        if blocks.contains(.dartiqo) { return "Story může mít nejvýš \(StoryBuilderModel.maxDartiqo) nálepek Dartiqo." }
        return nil
    }

    private func tile(_ kind: StoryStickerKind) -> some View {
        let disabled = block(kind) != nil
        return Button {
            switch kind {
            case .time: add(.time(.now))
            case .playWithMe: add(.playWithMe)
            default: path.append(kind)
            }
        } label: {
            VStack(spacing: 8) {
                Image(systemName: kind.icon)
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(kind.isDartiqo ? Theme.brand : .white)
                    .frame(width: 52, height: 52)
                    .background(.white.opacity(0.1), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                Text(kind.title)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity, minHeight: 96, alignment: .top)
            .contentShape(Rectangle())
        }
        .buttonStyle(SocialTileStyle())
        .disabled(disabled)
        .opacity(disabled ? 0.35 : 1)
        .accessibilityHint(kind.needsPicker ? "Otevře výběr" : "Přidá nálepku")
    }

    // MARK: - Výběry

    @ViewBuilder private func picker(_ kind: StoryStickerKind) -> some View {
        switch kind {
        case .mention:
            StoryMentionPicker { user in add(.mention(username: user.username, publicId: user.publicId)) }
        case .hashtag:
            StoryHashtagPicker { tag in add(.hashtag(tag)) }
        case .location:
            SocialLocationPicker(embedded: true) { location in add(.location(location)) }
        case .emoji:
            emojiGrid
        case .match:
            StoryMatchPicker { match in add(.match(SocialMatchCard(match: match))) }
        case .achievement:
            ScrollView {
                SocialAchievementPicker(selected: nil) { achievement in
                    add(achievement.source == .record ? .record(achievement) : .achievement(achievement))
                }
                .padding(16)
            }
            .navigationTitle("Úspěch")
            .navigationBarTitleDisplayMode(.inline)
        case .time, .playWithMe:
            EmptyView()
        }
    }

    private var emojiGrid: some View {
        ScrollView {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 6), spacing: 8) {
                ForEach(Self.storyEmoji, id: \.self) { emoji in
                    Button {
                        add(.emoji(emoji))
                    } label: {
                        Text(emoji)
                            .font(.system(size: 34))
                            .frame(maxWidth: .infinity, minHeight: 52)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(SocialTileStyle())
                }
            }
            .padding(16)
        }
        .navigationTitle("Emoji")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func add(_ content: SocialStoryLayer.Content) {
        guard model.addSticker(content) else { return }
        onAdded()
        onDone()
    }
}
