import SwiftUI
import UIKit

// MARK: - Profil chatu

/// Profil chatu (klepnutí na hlavičku nebo profilovku v chatu): velká profilovka, která při scrollu
/// splyne s Dynamic Islandem, akce (profil, hledání, ztlumení) a fotky a videa, které si hráči poslali.
struct SocialChatInfoView: View {
    let model: SocialChatModel
    let other: SocialAuthor
    /// Klepnutí na výsledek hledání: chat se vrátí a odscrolluje na zprávu.
    var onJump: (SocialMessage) -> Void

    @State private var media = SocialChatSharedMedia()
    /// Posun obsahu (0 nahoře, záporný při přetažení dolů).
    @State private var offset: CGFloat = 0
    /// Střed místa pro profilovku v globálních souřadnicích (jede se scrollem).
    @State private var avatarY: CGFloat = 0
    /// Výška rámu scrollu: obsah je aspoň o dráhu profilovky delší, ať jde vždy schovat do ostrůvku.
    @State private var viewport: CGFloat = 0
    @State private var showProfile = false
    @State private var showSearch = false
    @State private var mediaTarget: SocialChatMediaTarget?

    static let avatarSize: CGFloat = 104
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 2), count: 3)

    var body: some View {
        let island = SocialChatIsland.rect
        // Kam profilovka míří: střed ostrůvku, bez něj horní okraj obrazovky.
        let targetY = island?.midY ?? SocialChatIsland.topInset / 2
        let restY = avatarY + offset
        let travel = max(1, restY - targetY)
        let progress = min(1, max(0, offset / travel))

        ScrollView {
            VStack(spacing: 0) {
                Color.clear
                    .frame(width: Self.avatarSize, height: Self.avatarSize)
                    .onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).midY } action: { avatarY = $0 }
                    .padding(.top, 4)
                Text(other.displayName)
                    .font(.title2.weight(.bold))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .padding(.top, 14)
                    .padding(.horizontal, 24)
                status
                    .padding(.top, 4)
                actions
                    .padding(.top, 22)
                    .padding(.horizontal, 16)
                mediaSection
                    .padding(.top, 28)
            }
            .padding(.bottom, 40)
            .frame(minHeight: viewport + travel, alignment: .top)
        }
        .onScrollGeometryChange(for: CGFloat.self) { $0.contentOffset.y + $0.contentInsets.top } action: { _, new in
            offset = new
        }
        // Celý rám scrollu (i pod lištou): obsah nižší než rám SwiftUI po puštění vrátí nahoru.
        .onScrollGeometryChange(for: CGFloat.self) { $0.containerSize.height } action: { _, new in
            viewport = new
        }
        .overlay(alignment: .top) {
            GeometryReader { proxy in
                let originY = proxy.frame(in: .global).minY
                SocialChatIslandAvatar(
                    author: other,
                    size: Self.avatarSize,
                    center: CGPoint(x: proxy.size.width / 2, y: max(avatarY, targetY) - originY),
                    progress: progress,
                    stretch: max(0, -offset),
                    island: island.map { $0.offsetBy(dx: 0, dy: -originY) }
                )
            }
            .ignoresSafeArea()
            .allowsHitTesting(false)
        }
        .background { SocialProfileBackground().ignoresSafeArea() }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            // Jméno nahoře, až profilovka zmizí v ostrůvku.
            ToolbarItem(placement: .principal) {
                Text(other.displayName)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .opacity(Double(SocialChatIslandAvatar.smooth(progress, 0.85, 1)))
            }
        }
        .toolbarColorScheme(.dark, for: .navigationBar)
        .toolbar(.hidden, for: .tabBar)
        .navigationDestination(isPresented: $showProfile) {
            SocialHomeView(tab: .profile, profileID: other.publicId, profileAuthor: other)
        }
        .navigationDestination(isPresented: $showSearch) {
            SocialChatSearchView(conversationId: model.conversationId, other: other, onPick: onJump)
        }
        .fullScreenCover(item: $mediaTarget) { target in
            SocialChatMediaViewer(target: target)
        }
        .task { await media.load(model.conversationId) }
    }

    // MARK: Části

    private var status: some View {
        TimelineView(.periodic(from: .now, by: SocialDate.tick)) { context in
            Group {
                if model.presence.typing {
                    HStack(spacing: 4) {
                        Text("píše")
                        SocialChatTypingDots(color: Theme.positive, size: 3.5)
                    }
                    .foregroundStyle(Theme.positive)
                } else if model.presence.inChat {
                    Text("V chatu").foregroundStyle(Theme.positive)
                } else {
                    let active = SocialLastActive.text(model.lastActiveAt, activeNow: model.activeNow, now: context.date)
                    let now = SocialLastActive.isNow(model.lastActiveAt, activeNow: model.activeNow, now: context.date)
                    Text(["@\(other.username)", active].compactMap { $0 }.joined(separator: " · "))
                        .foregroundStyle(now ? Theme.positive : .white.opacity(0.55))
                }
            }
            .font(.subheadline.weight(.semibold))
            .animation(.snappy, value: model.presence)
        }
    }

    private var actions: some View {
        HStack(spacing: 10) {
            action("Profil", icon: "person.crop.circle") { showProfile = true }
            action("Hledat", icon: "magnifyingglass") { showSearch = true }
                .disabled(model.conversationId == nil)
            action(model.muted ? "Zapnout" : "Ztlumit", icon: model.muted ? "bell.slash.fill" : "bell.fill") {
                Task { await model.setMuted(!model.muted) }
            }
            .disabled(model.conversationId == nil)
        }
    }

    private func action(_ title: String, icon: String, run: @escaping () -> Void) -> some View {
        Button(action: run) {
            VStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 19, weight: .semibold))
                    .foregroundStyle(Theme.brand)
                    .contentTransition(.symbolEffect(.replace))
                Text(title)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.white)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private var mediaSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Fotky a videa")
                .font(.headline)
                .foregroundStyle(.white)
                .padding(.horizontal, 16)
                .accessibilityAddTraits(.isHeader)
            if !media.loaded {
                ProgressView().tint(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 30)
            } else if media.items.isEmpty {
                Group {
                    if media.failed {
                        Button("Nepodařilo se načíst – zkusit znovu") {
                            Task { await media.load(model.conversationId) }
                        }
                        .foregroundStyle(Theme.brand)
                    } else {
                        Text("Zatím jste si neposlali žádné fotky ani videa.")
                            .foregroundStyle(.white.opacity(0.5))
                    }
                }
                .font(.subheadline.weight(.semibold))
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 30)
                .padding(.horizontal, 24)
            } else {
                LazyVGrid(columns: columns, spacing: 2) {
                    ForEach(media.items) { message in
                        thumb(message)
                            .onAppear {
                                if message.id == media.items.last?.id {
                                    Task { await media.more(model.conversationId) }
                                }
                            }
                    }
                }
                if media.loadingMore {
                    ProgressView().tint(.white).frame(maxWidth: .infinity).padding(.top, 12)
                }
            }
        }
    }

    @ViewBuilder
    private func thumb(_ message: SocialMessage) -> some View {
        switch message.attachment {
        case .photo(let item)?:
            Button { mediaTarget = .photo(item) } label: { SocialChatMediaThumb(media: item, isVideo: false) }
                .buttonStyle(.plain)
        case .video(let item)?:
            Button { mediaTarget = .video(item) } label: { SocialChatMediaThumb(media: item, isVideo: true) }
                .buttonStyle(.plain)
        default:
            EmptyView()
        }
    }
}

// MARK: - Profilovka a Dynamic Island

/// Poloha Dynamic Islandu (u telefonů bez něj `nil`). Velikost ostrůvku se mezi modely liší, proto je to
/// menší kapsle uprostřed, která leží celá uvnitř každého ostrůvku (černá na černém není vidět).
enum SocialChatIsland {
    /// Horní okraj bezpečné oblasti okna (ostrůvek má 59 pt a víc).
    @MainActor static var topInset: CGFloat {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap(\.windows)
            .first(where: \.isKeyWindow)?
            .safeAreaInsets.top ?? 0
    }

    @MainActor static var rect: CGRect? {
        guard topInset >= 59 else { return nil }
        let width = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }.first?.screen.bounds.width ?? 393
        let size = CGSize(width: 72, height: 26)
        return CGRect(x: (width - size.width) / 2, y: 30 - size.height / 2, width: size.width, height: size.height)
    }
}

/// Velká profilovka profilu chatu. Při scrollu se zmenšuje, rozmaže a ztmavne a „vteče“ do Dynamic
/// Islandu: černé tvary s rozmazáním a prahem průhlednosti mezi sebou vytvoří tekutý most.
struct SocialChatIslandAvatar: View {
    var author: SocialAuthor
    var size: CGFloat
    /// Střed profilovky v souřadnicích překryvu (celá obrazovka).
    var center: CGPoint
    /// 0 = v klidu, 1 = v ostrůvku.
    var progress: CGFloat
    /// Přetažení dolů: profilovka se trochu zvětší.
    var stretch: CGFloat
    var island: CGRect?

    var body: some View {
        let p = progress
        let scale = p > 0 ? 1 - 0.7 * p : 1 + min(0.25, stretch / 320)
        let diameter = size * scale
        ZStack {
            if let island, p > 0.15 {
                Canvas { context, _ in
                    context.addFilter(.alphaThreshold(min: 0.5, color: .black))
                    context.addFilter(.blur(radius: 9))
                    context.drawLayer { layer in
                        layer.fill(Path(roundedRect: island, cornerRadius: island.height / 2), with: .color(.black))
                        let r = diameter / 2
                        layer.fill(Path(ellipseIn: CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2)),
                                   with: .color(.black))
                    }
                }
            }
            SocialAvatar(author: author, size: size)
                .overlay(Circle().fill(.black).opacity(Self.smooth(p, 0.3, 0.8)))
                .blur(radius: 7 * Self.smooth(p, 0.35, 1))
                .scaleEffect(scale)
                .opacity(island == nil ? 1 - Self.smooth(p, 0.45, 1) : (p >= 0.97 ? 0 : 1))
                .position(center)
        }
        .accessibilityHidden(true)
    }

    /// Plynulý přechod 0 → 1 mezi `from` a `to`.
    static func smooth(_ x: CGFloat, _ from: CGFloat, _ to: CGFloat) -> CGFloat {
        let t = min(1, max(0, (x - from) / (to - from)))
        return t * t * (3 - 2 * t)
    }
}

// MARK: - Fotky a videa

/// Fotky a videa konverzace po stránkách (od nejnovějších).
@MainActor @Observable
final class SocialChatSharedMedia {
    private(set) var items: [SocialMessage] = []
    private(set) var hasMore = false
    private(set) var loaded = false
    private(set) var failed = false
    private(set) var loadingMore = false
    private var loading = false

    func load(_ conversationId: String?) async {
        guard let conversationId, let api = SocialAPI() else { loaded = true; return }
        guard !loading else { return }
        loading = true
        defer { loading = false }
        do {
            let page = try await api.conversationMedia(conversationId)
            items = page.messages
            hasMore = page.hasMore
            failed = false
        } catch {
            failed = !(error is CancellationError)
        }
        loaded = true
    }

    func more(_ conversationId: String?) async {
        guard let conversationId, hasMore, !loading, let last = items.last, let api = SocialAPI() else { return }
        loading = true
        loadingMore = true
        defer { loading = false; loadingMore = false }
        guard let page = try? await api.conversationMedia(conversationId, before: last.cursor) else { return }
        let known = Set(items.map(\.id))
        items += page.messages.filter { !known.contains($0.id) }
        hasMore = page.hasMore
    }
}

/// Čtvercový náhled fotky nebo videa v mřížce profilu chatu.
struct SocialChatMediaThumb: View {
    let media: SocialMessageMedia
    let isVideo: Bool
    @State private var image: UIImage?
    @State private var failed = false
    @Environment(\.displayScale) private var displayScale

    private var path: String? { isVideo ? media.thumbUrl : media.url }

    var body: some View {
        Color(white: 0.14)
            .aspectRatio(1, contentMode: .fit)
            .overlay {
                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                } else if failed {
                    Image(systemName: isVideo ? "video" : "photo")
                        .foregroundStyle(.white.opacity(0.35))
                } else {
                    ProgressView().tint(.white.opacity(0.6))
                }
            }
            .clipped()
            .overlay(alignment: .bottomTrailing) {
                if isVideo {
                    HStack(spacing: 3) {
                        Image(systemName: "play.fill")
                        if let ms = media.durationMs { Text(SocialChatMediaTile.duration(ms)) }
                    }
                    .font(.caption2.weight(.bold).monospacedDigit())
                    .foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.6), radius: 3)
                    .padding(6)
                }
            }
            .contentShape(Rectangle())
            .task(id: path) { await load() }
            .accessibilityElement()
            .accessibilityLabel(isVideo ? "Video" : "Fotka")
            .accessibilityAddTraits(.isButton)
    }

    private func load() async {
        guard let path, !path.isEmpty else { failed = true; return }
        guard let data = await SocialMediaCache.shared.messageImage(path: path) else {
            if !Task.isCancelled { failed = true }
            return
        }
        let side = 160 * displayScale
        let decoded = await Task.detached(priority: .userInitiated) {
            guard let full = UIImage(data: data) else { return nil as UIImage? }
            return full.preparingThumbnail(of: SocialChatMediaTile.fit(full.size, side: side)) ?? full
        }.value
        guard !Task.isCancelled else { return }
        if let decoded { image = decoded } else { failed = true }
    }
}

// MARK: - Hledání

/// Hledání ve zprávách konverzace. Výsledek vrátí chat na zprávu (`onPick`).
struct SocialChatSearchView: View {
    let conversationId: String?
    let other: SocialAuthor
    var onPick: (SocialMessage) -> Void

    @State private var query = ""
    @State private var results: [SocialMessage] = []
    @State private var hasMore = false
    /// Dotaz, ke kterému patří `results`.
    @State private var searched: String?
    @State private var loading = false
    @State private var failed = false
    @State private var presented = true

    private var trimmed: String { query.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        List {
            content
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .scrollDismissesKeyboard(.immediately)
        .background { SocialProfileBackground().ignoresSafeArea() }
        .navigationTitle("Hledat ve zprávách")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .toolbar(.hidden, for: .tabBar)
        .searchable(text: $query, isPresented: $presented, placement: .navigationBarDrawer(displayMode: .always),
                    prompt: "Hledat ve zprávách")
        .task(id: trimmed) { await search() }
    }

    @ViewBuilder
    private var content: some View {
        if trimmed.count < 2 {
            note("Napiš aspoň 2 znaky. Hledá se v textu zpráv i v popiscích fotek a videí.")
        } else if failed, results.isEmpty {
            Button("Hledání se nepovedlo – zkusit znovu") { Task { await search(debounce: false) } }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.brand)
                .frame(maxWidth: .infinity)
                .padding(.top, 40)
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
        } else if searched != trimmed, results.isEmpty {
            ProgressView().tint(.white)
                .frame(maxWidth: .infinity)
                .padding(.top, 40)
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
        } else if results.isEmpty {
            ContentUnavailableView.search(text: trimmed)
                .foregroundStyle(.white)
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
        } else {
            ForEach(results) { message in
                row(message)
                    .onAppear {
                        if message.id == results.last?.id { Task { await more() } }
                    }
            }
            .opacity(searched == trimmed ? 1 : 0.5)
        }
    }

    private func note(_ text: String) -> some View {
        Text(text)
            .font(.subheadline)
            .foregroundStyle(.white.opacity(0.5))
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .padding(.top, 40)
            .padding(.horizontal, 20)
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
    }

    private func row(_ message: SocialMessage) -> some View {
        Button { onPick(message) } label: {
            HStack(alignment: .top, spacing: 10) {
                if message.mine {
                    Text("Ty")
                        .font(.caption.weight(.heavy))
                        .foregroundStyle(.black)
                        .frame(width: 36, height: 36)
                        .background(Theme.brand, in: Circle())
                } else {
                    SocialAvatar(author: other, size: 36)
                }
                VStack(alignment: .leading, spacing: 3) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(message.mine ? "Ty" : other.displayName)
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                        Spacer(minLength: 8)
                        Text(SocialChatView.label(SocialDate.parse(message.createdAt)))
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.45))
                    }
                    Text(Self.highlighted(Self.text(message), query: trimmed))
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.75))
                        .lineLimit(3)
                        .multilineTextAlignment(.leading)
                }
            }
            .padding(.vertical, 4)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .listRowBackground(Color.clear)
        .listRowSeparatorTint(.white.opacity(0.1))
        .accessibilityHint("Otevře zprávu v chatu.")
    }

    private func search(debounce: Bool = true) async {
        let text = trimmed
        guard text.count >= 2, let conversationId, let api = SocialAPI() else {
            results = []
            searched = nil
            failed = false
            return
        }
        if debounce {
            try? await Task.sleep(for: .milliseconds(300))
            guard !Task.isCancelled else { return }
        }
        loading = true
        defer { loading = false }
        do {
            let page = try await api.searchMessages(conversationId, query: text)
            guard !Task.isCancelled else { return }
            results = page.messages
            hasMore = page.hasMore
            searched = text
            failed = false
        } catch {
            guard !Task.isCancelled else { return }
            failed = true
            results = []
            searched = text
        }
    }

    private func more() async {
        guard hasMore, !loading, let conversationId, let last = results.last, let api = SocialAPI(),
              let text = searched, text == trimmed else { return }
        loading = true
        defer { loading = false }
        guard let page = try? await api.searchMessages(conversationId, query: text, before: last.cursor), text == trimmed else { return }
        let known = Set(results.map(\.id))
        results += page.messages.filter { !known.contains($0.id) }
        hasMore = page.hasMore
    }

    /// Text výsledku: u přílohy druh a popisek.
    static func text(_ message: SocialMessage) -> String {
        let body = message.displayText ?? message.body ?? ""
        switch message.kind {
        case .photo: return "Fotka · \(body)"
        case .video: return "Video · \(body)"
        default: return body
        }
    }

    /// Nalezený text zvýrazněný; dlouhá zpráva začne kousek před prvním výskytem.
    static func highlighted(_ full: String, query: String) -> AttributedString {
        let options: String.CompareOptions = [.caseInsensitive, .diacriticInsensitive]
        var text = full
        if let first = full.range(of: query, options: options),
           full.distance(from: full.startIndex, to: first.lowerBound) > 60 {
            let start = full.index(first.lowerBound, offsetBy: -30)
            text = "…" + full[start...]
        }
        var result = AttributedString(text)
        var searchRange = text.startIndex..<text.endIndex
        while let found = text.range(of: query, options: options, range: searchRange) {
            if let range = Range(NSRange(found, in: text), in: result) {
                result[range].foregroundColor = Theme.brand
                result[range].font = .subheadline.weight(.bold)
            }
            searchRange = found.upperBound..<text.endIndex
        }
        return result
    }
}

// MARK: - Zvýraznění zprávy po skoku

/// Zpráva, na kterou se skočilo z hledání: krátce se zvětší a rozsvítí.
struct SocialChatFlash: ViewModifier {
    var active: Bool

    func body(content: Content) -> some View {
        content
            .scaleEffect(active ? 1.04 : 1)
            .shadow(color: Theme.brand.opacity(active ? 0.75 : 0), radius: active ? 14 : 0)
            .animation(.spring(response: 0.35, dampingFraction: 0.55), value: active)
    }
}
