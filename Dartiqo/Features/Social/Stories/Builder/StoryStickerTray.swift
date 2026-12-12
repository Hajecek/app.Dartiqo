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
/// Po přidání nálepky zavře sheet přes `onDone`.
struct StoryStickerTray: View {
    let model: StoryBuilderModel
    let onDone: () -> Void

    @State private var path: [StoryStickerKind] = []
    /// Spouští haptiku po přidání.
    @State private var added = 0

    init(model: StoryBuilderModel, onDone: @escaping () -> Void) {
        self.model = model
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
        .sensoryFeedback(.impact(weight: .light), trigger: added)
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
        added += 1
        onDone()
    }
}

// MARK: - @hráč

/// Hledání hráče pro zmínku: 250 ms po posledním znaku přes `/users/search`, bez přihlášeného hráče.
private struct StoryMentionPicker: View {
    let onPick: (SocialAuthor) -> Void

    @State private var query = ""
    @State private var users: [SocialAuthor] = []
    @State private var searching = false
    @State private var failed = false
    @FocusState private var focused: Bool

    private var trimmed: String { query.trimmingCharacters(in: .whitespaces) }

    var body: some View {
        List {
            if trimmed.isEmpty {
                hint("Napiš jméno hráče.")
            } else if failed {
                hint("Hledání se nepovedlo. Zkus to znovu.")
            } else if users.isEmpty, !searching {
                hint("Nic jsme nenašli.")
            }
            ForEach(users, id: \.publicId) { user in
                Button { onPick(user) } label: { row(user) }
                    .listRowBackground(Color.white.opacity(0.05))
            }
        }
        .scrollContentBackground(.hidden)
        .overlay {
            if searching && users.isEmpty { ProgressView().tint(.white) }
        }
        .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Hledat hráče")
        .searchFocused($focused)
        .autocorrectionDisabled()
        .textInputAutocapitalization(.never)
        .navigationTitle("Hráč")
        .navigationBarTitleDisplayMode(.inline)
        .task(id: trimmed) { await search() }
        .onAppear { focused = true }
    }

    private func hint(_ text: String) -> some View {
        Text(text)
            .foregroundStyle(.white.opacity(0.6))
            .listRowBackground(Color.clear)
    }

    private func row(_ user: SocialAuthor) -> some View {
        HStack(spacing: 10) {
            SocialAvatar(author: user, size: 34)
            VStack(alignment: .leading, spacing: 1) {
                Text(user.displayName)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                Text("@\(user.username)")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.white.opacity(0.5))
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    /// Server zmínku sebe sama odmítne; účet bez `publicId` se pozná podle jména.
    private static func isMe(_ user: SocialAuthor) -> Bool {
        guard let me = DartiqoAccount.shared.user else { return false }
        if let id = me.publicId, !id.isEmpty { return user.publicId == id }
        return user.username == me.username
    }

    /// Nový dotaz předchozí zruší; staré řádky se hned schovají.
    private func search() async {
        users = []
        failed = false
        let text = trimmed
        guard !text.isEmpty else {
            searching = false
            return
        }
        searching = true
        do {
            try await Task.sleep(for: .milliseconds(250))
        } catch {
            return
        }
        defer { if !Task.isCancelled { searching = false } }
        guard let api = SocialAPI() else {
            failed = true
            return
        }
        do {
            let found = try await api.searchUsers(text)
            guard !Task.isCancelled else { return }
            users = found.filter { !Self.isMe($0) }
        } catch {
            guard !Task.isCancelled else { return }
            failed = true
        }
    }
}

// MARK: - #hashtag

/// Hashtag bez `#`; „Přidat“ jen pro tag, který server přijme (uloží se malými písmeny).
private struct StoryHashtagPicker: View {
    let onPick: (String) -> Void

    @State private var text = ""
    @FocusState private var focused: Bool

    private var tag: String? { SocialStoryHashtag.normalized(text) }

    var body: some View {
        VStack(spacing: 16) {
            HStack(spacing: 6) {
                Text("#")
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(.white.opacity(0.5))
                TextField("hashtag", text: $text)
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(.white)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                    .submitLabel(.done)
                    .focused($focused)
                    .onSubmit(submit)
            }
            .padding(.horizontal, 16)
            .frame(height: 54)
            .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            Text("Písmena, číslice a podtržítko, nejvýš 40 znaků.")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(.white.opacity(0.5))
                .frame(maxWidth: .infinity, alignment: .leading)
            Button(action: submit) {
                Text("Přidat")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(.black)
                    .frame(maxWidth: .infinity)
                    .frame(height: 48)
                    .background(Theme.brand, in: Capsule())
            }
            .disabled(tag == nil)
            .opacity(tag == nil ? 0.4 : 1)
            Spacer()
        }
        .padding(16)
        .navigationTitle("Hashtag")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { focused = true }
    }

    private func submit() {
        guard let tag else { return }
        onPick(tag)
    }
}

// MARK: - Zápas

/// Dohrané zápasy se stejným filtrem a řádkem jako výběr v příspěvku.
private struct StoryMatchPicker: View {
    let onPick: (Match) -> Void

    @EnvironmentObject private var store: AppStore

    var body: some View {
        let matches = SocialMatchForm.finishedMatches(store.matches)
        ScrollView {
            if matches.isEmpty {
                SocialComposerEmptyHint(text: "Zatím nemáš dohraný zápas. Po zápase ho tu najdeš.")
                    .padding(16)
            } else {
                LazyVStack(spacing: 10) {
                    ForEach(matches) { match in
                        Button {
                            onPick(match)
                        } label: {
                            SocialMatchForm.matchRow(match, selected: false)
                        }
                        .buttonStyle(SocialTileStyle())
                    }
                }
                .padding(16)
            }
        }
        .navigationTitle("Zápas")
        .navigationBarTitleDisplayMode(.inline)
    }
}
