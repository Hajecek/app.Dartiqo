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
    /// Nová výzva z Head to Head (chat otevře formulář výzvy).
    var onChallenge: () -> Void = {}

    @State private var media = SocialChatSharedMedia()
    /// Posun obsahu (0 nahoře, záporný při přetažení dolů).
    @State private var offset: CGFloat = 0
    /// Střed místa pro profilovku v globálních souřadnicích (jede se scrollem).
    @State private var avatarY: CGFloat = 0
    /// Spodní okraj velkého jména (globálně): malý nadpis v liště se ukáže, až jméno zajede pod ni.
    @State private var nameBottom: CGFloat = .infinity
    /// Výška rámu scrollu: obsah je aspoň o dráhu profilovky delší, ať jde vždy schovat do ostrůvku.
    @State private var viewport: CGFloat = 0
    @State private var showProfile = false
    @State private var showSearch = false
    @State private var showHub = false
    @State private var mediaTarget: SocialChatMediaTarget?

    @Environment(\.columnBarTop) private var columnBarTop

    static let avatarSize: CGFloat = 104

    var body: some View {
        let island = SocialChatIsland.rect
        let targetY = SocialChatIsland.target(columnBarTop)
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
                    .modifier(SocialChatFadeUnderBar())
                    .onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).maxY } action: { nameBottom = $0 }
                    .padding(.top, 14)
                    .padding(.horizontal, 24)
                status
                    .modifier(SocialChatFadeUnderBar())
                    .padding(.top, 4)
                actions
                    .modifier(SocialChatFadeUnderBar())
                    .padding(.top, 22)
                    .padding(.horizontal, 16)
                SocialChatMediaSection(media: media, conversationId: model.conversationId,
                                       sender: { $0.mine ? Self.me : other }, onOpen: { mediaTarget = $0 })
                    .padding(.top, 28)
            }
            .detailWidth()
            .padding(.bottom, 40)
            // + rezerva, ať jde dojet i za ostrůvek, až jméno úplně zmizí pod lištou.
            .frame(minHeight: viewport + travel + 100, alignment: .top)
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
                    centerX: proxy.size.width / 2,
                    naturalY: avatarY - originY,
                    restY: restY - originY,
                    progress: progress,
                    stretch: max(0, -offset),
                    top: targetY - originY,
                    island: island.map { $0.offsetBy(dx: 0, dy: -originY) }
                )
            }
            // Jen svisle: do stran by vrstva v širokém okně zasahovala i pod seznam a střed by neseděl.
            .ignoresSafeArea(edges: .vertical)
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
                    .opacity(Double(SocialChatIslandAvatar.smooth(SocialChatIsland.barBottom(columnBarTop) - nameBottom, 0, 16)))
            }
        }
        // Nahoře žádný pruh pozadí: obsah jede pod lištu čistě (jako ve vzoru).
        .scrollEdgeEffectHidden(true, for: .top)
        .toolbarBackground(.hidden, for: .navigationBar)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .hidesTabBarOnPhone()
        .navigationDestination(isPresented: $showProfile) {
            SocialHomeView(tab: .profile, profileID: other.publicId, profileAuthor: other)
        }
        .navigationDestination(isPresented: $showHub) {
            if let id = model.conversationId {
                SocialChatHubView(conversationId: id, other: other, onChallenge: onChallenge,
                                  onBattle: { battle, action in await model.battle(battle, action) })
            }
        }
        .navigationDestination(isPresented: $showSearch) {
            SocialChatSearchView(conversationId: model.conversationId, other: other, onPick: onJump)
        }
        .steadyCover(item: $mediaTarget) { target in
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
            action("H2H", icon: "person.2.fill") { showHub = true }
                .disabled(model.conversationId == nil)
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

    /// Já jako odesílatel (profilovka na mých fotkách a videích).
    static var me: SocialAuthor? {
        DartiqoAccount.shared.user.map {
            SocialAuthor(publicId: $0.publicId ?? "", username: $0.username, first: $0.first, last: $0.last, photo: $0.photo)
        }
    }
}

/// Chat při každé aktualizaci navigace složí profil znovu s novými akcemi. Bez porovnání by se kvůli nim
/// překreslil, tím navigaci změnil a aktualizoval ji znovu; ve vytíženém iPadu se tak aplikace zasekla.
extension SocialChatInfoView: Equatable {
    static func == (lhs: Self, rhs: Self) -> Bool { lhs.model === rhs.model && lhs.other == rhs.other }
}

// MARK: - Sdílené fotky a videa (profil chatu i skupiny)

/// „Fotky a videa“: nadpis s počtem, filtr a mřížka jako příspěvky na profilu.
struct SocialChatMediaSection: View {
    let media: SocialChatSharedMedia
    let conversationId: String?
    /// Kdo fotku nebo video poslal (profilovka v rohu náhledu).
    var sender: (SocialMessage) -> SocialAuthor?
    var onOpen: (SocialChatMediaTarget) -> Void

    /// Přepnulo se na filtr vpravo (obsah přijede zprava)?
    @State private var filterForward = true
    /// Mřížka jako příspěvky na profilu: tři sloupce s mezerou 6 pt.
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 6), count: 3)

    var body: some View { mediaSection }

    private var mediaSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text("Fotky a videa")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .accessibilityAddTraits(.isHeader)
                if let total = media.count(.all), total > 0 {
                    Text("\(total)")
                        .font(.subheadline.weight(.semibold).monospacedDigit())
                        .foregroundStyle(.white.opacity(0.4))
                        .contentTransition(.numericText())
                }
            }
            .modifier(SocialChatFadeUnderBar())
            .padding(.horizontal, 16)
            SocialChatMediaFilter(media: media) { filter in
                filterForward = filter.index > media.filter.index
                Task { await media.select(filter, conversationId: conversationId) }
            }
            .modifier(SocialChatFadeUnderBar())
            .padding(.horizontal, 16)
            // Obsah filtru přijede ze strany, kam se přepnulo; starý odjede na druhou.
            ZStack(alignment: .top) {
                mediaContent
                    .id(media.filter)
                    .transition(.asymmetric(
                        insertion: .opacity.combined(with: .offset(x: filterForward ? 60 : -60)),
                        removal: .opacity.combined(with: .offset(x: filterForward ? -40 : 40))
                    ))
            }
            .frame(maxWidth: .infinity)
            .animation(.spring(response: 0.42, dampingFraction: 0.86), value: media.filter)
            .animation(.snappy, value: media.loaded)
        }
    }

    @ViewBuilder
    private var mediaContent: some View {
        if !media.loaded {
            ProgressView().tint(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 30)
        } else if media.items.isEmpty {
            VStack(spacing: 10) {
                Image(systemName: media.failed ? "wifi.exclamationmark" : media.filter.icon)
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.6))
                    .frame(width: 56, height: 56)
                    .overlay(Circle().strokeBorder(.white.opacity(0.25), lineWidth: 1.5))
                if media.failed {
                    Button("Nepodařilo se načíst – zkusit znovu") {
                        Task { await media.load(conversationId) }
                    }
                    .foregroundStyle(Theme.brand)
                } else {
                    Text(media.filter.empty)
                        .foregroundStyle(.white.opacity(0.5))
                }
            }
            .font(.subheadline.weight(.semibold))
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 26)
            .padding(.horizontal, 24)
        } else {
            VStack(spacing: 0) {
                LazyVGrid(columns: columns, spacing: 6) {
                    ForEach(media.items) { message in
                        thumb(message)
                            .modifier(SocialChatFadeUnderBar())
                            .onAppear {
                                if message.id == media.items.last?.id {
                                    Task { await media.more(conversationId) }
                                }
                            }
                    }
                }
                .padding(.horizontal, 12)
                if media.loadingMore {
                    ProgressView().tint(.white).frame(maxWidth: .infinity).padding(.top, 12)
                }
            }
        }
    }

    @ViewBuilder
    private func thumb(_ message: SocialMessage) -> some View {
        let from = sender(message)
        switch message.attachment {
        case .photo(let item)?:
            Button { onOpen(.photo(item)) } label: { SocialChatMediaThumb(media: item, isVideo: false, sender: from) }
                .buttonStyle(SocialTileStyle())
        case .video(let item)?:
            Button { onOpen(.video(item)) } label: { SocialChatMediaThumb(media: item, isVideo: true, sender: from) }
                .buttonStyle(SocialTileStyle())
        default:
            EmptyView()
        }
    }
}

// MARK: - Profilovka a Dynamic Island

/// Poloha Dynamic Islandu (u telefonů bez něj `nil`). Velikost ostrůvku se mezi modely liší, proto je to
/// kapsle, která leží celá uvnitř každého ostrůvku (černá na černém není vidět) a sahá skoro k jeho
/// spodnímu okraji, odkud kapka visí.
enum SocialChatIsland {
    /// Horní okraj bezpečné oblasti okna (ostrůvek má 59 pt a víc).
    @MainActor static var topInset: CGFloat {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap(\.windows)
            .first(where: \.isKeyWindow)?
            .safeAreaInsets.top ?? 0
    }

    /// Kam profilovka míří: střed ostrůvku, bez něj horní okraj obrazovky, vedle seznamu lišta detailu.
    @MainActor static func target(_ columnBarTop: CGFloat?) -> CGFloat {
        rect?.midY ?? columnBarTop.map { $0 + 22 } ?? topInset / 2
    }

    /// Spodní okraj navigační lišty v souřadnicích okna.
    @MainActor static func barBottom(_ columnBarTop: CGFloat?) -> CGFloat { (columnBarTop ?? topInset) + 44 }

    @MainActor static var rect: CGRect? {
        guard topInset >= 59 else { return nil }
        let width = UIApplication.shared.connectedScenes
            .compactMap { ($0 as? UIWindowScene)?.keyWindow }.first?.bounds.width ?? 393
        let size = CGSize(width: 88, height: 32)
        return CGRect(x: (width - size.width) / 2, y: 31 - size.height / 2, width: size.width, height: size.height)
    }
}

/// Velká profilovka profilu chatu, která se při scrollu změní v černou kapku a vteče do Dynamic Islandu:
/// 1. zmenšuje se, rozmaže a zčerná (do ~45 % dráhy),
/// 2. černá kulička visí pod ostrůvkem a táhne se k němu na krčku (~45–80 %),
/// 3. zmenší se a ostrůvek ji vtáhne (80–100 %).
/// Kulička i kapsle v ostrůvku jsou černé tvary s rozmazáním a prahem průhlednosti: když jsou blízko,
/// splynou v tekutý most.
struct SocialChatIslandAvatar: View {
    var author: SocialAuthor
    /// Skupina: místo kulaté profilovky dlaždice skupiny (název a fotka).
    var group: (title: String, photo: String?)? = nil
    var size: CGFloat
    var centerX: CGFloat
    /// Kde by profilovka byla, kdyby jen jela se scrollem (souřadnice překryvu = celá obrazovka).
    var naturalY: CGFloat
    /// Kde je v klidu (nahoře, bez posunu).
    var restY: CGFloat
    /// 0 = v klidu, 1 = v ostrůvku.
    var progress: CGFloat
    /// Přetažení dolů: profilovka se trochu zvětší.
    var stretch: CGFloat
    /// Výš profilovka bez ostrůvku nejede.
    var top: CGFloat?
    var island: CGRect?
    /// Vlastní obsah místo profilovky (např. logo fantasy klubu); animace je stejná.
    var content: AnyView? = nil

    var body: some View {
        let p = progress
        let scale = Self.scale(p, stretch: stretch, island: island != nil)
        let diameter = size * scale
        let y = island.map { Self.y(p, restY: restY, naturalY: naturalY, radius: diameter / 2, island: $0) }
            ?? max(naturalY, top ?? SocialChatIsland.topInset / 2)
        ZStack {
            if let island, p > 0.2 {
                Canvas { context, _ in
                    context.addFilter(.alphaThreshold(min: 0.5, color: .black))
                    context.addFilter(.blur(radius: 11))
                    context.drawLayer { layer in
                        layer.fill(Path(roundedRect: island, cornerRadius: island.height / 2), with: .color(.black))
                        // Rozmazání a práh kruh trochu zmenší: kreslí se o kousek větší.
                        let r = diameter / 2 + 2
                        layer.fill(Path(ellipseIn: CGRect(x: centerX - r, y: y - r, width: r * 2, height: r * 2)),
                                   with: .color(.black))
                    }
                }
            }
            avatar
                .overlay(Color.black.opacity(Self.smooth(p, 0.2, 0.42)).mask(avatar))
                .blur(radius: 6 * Self.smooth(p, 0.15, 0.4))
                .scaleEffect(scale)
                // S ostrůvkem fotku vystřídá černá kulička z plátna, bez něj profilovka jen zmizí.
                .opacity(island == nil ? 1 - Self.smooth(p, 0.45, 1) : 1 - Self.smooth(p, 0.36, 0.46))
                .position(x: centerX, y: y)
        }
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private var avatar: some View {
        if let content {
            content
        } else if let group {
            SocialGroupAvatar(title: group.title, photo: group.photo, size: size)
        } else {
            SocialAvatar(author: author, size: size)
        }
    }

    /// Velikost vůči klidu: rychle na kuličku, pak jen mírně, nakonec do ostrůvku.
    static func scale(_ p: CGFloat, stretch: CGFloat, island: Bool) -> CGFloat {
        guard p > 0 else { return 1 + min(0.25, stretch / 320) }
        guard island else { return 1 - 0.7 * p }
        if p < 0.45 { return lerp(1, 0.34, ease(p / 0.45)) }
        if p < 0.8 { return lerp(0.34, 0.3, (p - 0.45) / 0.35) }
        return lerp(0.3, 0.12, ease((p - 0.8) / 0.2))
    }

    /// Svislá poloha: k místu pod ostrůvkem, tam visí a pomalu se přibližuje, nakonec se vtáhne.
    static func y(_ p: CGFloat, restY: CGFloat, naturalY: CGFloat, radius: CGFloat, island: CGRect) -> CGFloat {
        guard p > 0 else { return naturalY }
        let hang = island.maxY + radius + 10
        let touch = island.maxY + radius * 0.35
        if p < 0.45 { return lerp(restY, hang, ease(p / 0.45)) }
        if p < 0.8 { return lerp(hang, touch, ease((p - 0.45) / 0.35)) }
        return lerp(touch, island.midY, ease((p - 0.8) / 0.2))
    }

    /// Plynulý přechod 0 → 1 mezi `from` a `to`.
    static func smooth(_ x: CGFloat, _ from: CGFloat, _ to: CGFloat) -> CGFloat {
        ease(min(1, max(0, (x - from) / (to - from))))
    }

    private static func ease(_ t: CGFloat) -> CGFloat {
        let t = min(1, max(0, t))
        return t * t * (3 - 2 * t)
    }

    private static func lerp(_ a: CGFloat, _ b: CGFloat, _ t: CGFloat) -> CGFloat { a + (b - a) * t }
}

// MARK: - Fotky a videa

/// Fotky a videa konverzace po stránkách (od nejnovějších).
@MainActor @Observable
final class SocialChatSharedMedia {
    enum Filter: String, CaseIterable, Identifiable {
        case all, photo, video
        var id: Self { self }
        var title: String {
            switch self {
            case .all: "Vše"
            case .photo: "Fotky"
            case .video: "Videa"
            }
        }
        var icon: String {
            switch self {
            case .all: "square.grid.2x2.fill"
            case .photo: "photo.fill"
            case .video: "play.rectangle.fill"
            }
        }
        /// Pořadí v přepínači (směr animace).
        var index: Int { Self.allCases.firstIndex(of: self) ?? 0 }
        /// Hodnota `type` pro server (`nil` = obojí).
        var type: String? { self == .all ? nil : rawValue }
        var empty: String {
            switch self {
            case .all: "Zatím jste si neposlali žádné fotky ani videa."
            case .photo: "Zatím jste si neposlali žádné fotky."
            case .video: "Zatím jste si neposlali žádná videa."
            }
        }
    }

    /// Načtené stránky jednoho filtru. Každý filtr si drží svoje, takže přepnutí zpět je okamžité.
    struct Page {
        var items: [SocialMessage] = []
        var hasMore = false
        var loaded = false
        var failed = false
    }

    private(set) var filter: Filter = .all
    private(set) var pages: [Filter: Page] = [:]
    private(set) var counts: SocialAPI.MediaCounts?
    private(set) var loadingMore = false
    private var loading: Set<Filter> = []

    private var page: Page { pages[filter] ?? Page() }
    var items: [SocialMessage] { page.items }
    var loaded: Bool { page.loaded }
    var failed: Bool { page.failed }

    /// Počet u filtru (nil, dokud ho server neřekl).
    func count(_ filter: Filter) -> Int? {
        guard let counts else { return nil }
        switch filter {
        case .all: return counts.photo + counts.video
        case .photo: return counts.photo
        case .video: return counts.video
        }
    }

    /// Přepne filtr. Co už je načtené, ukáže hned; jinak to dopočítá z „Vše“, nebo stáhne.
    func select(_ filter: Filter, conversationId: String?) async {
        self.filter = filter
        guard pages[filter]?.loaded != true else { return }
        if let derived = derive(filter) {
            pages[filter] = derived
            return
        }
        await load(conversationId, filter: filter)
    }

    /// Je-li „Vše“ načtené celé, fotky i videa z něj stačí vybrat; bez filtru přes síť.
    /// Stejně tak filtr s nulovým počtem je prázdný hned.
    private func derive(_ filter: Filter) -> Page? {
        guard filter != .all else { return nil }
        if count(filter) == 0 { return Page(loaded: true) }
        guard let all = pages[.all], all.loaded, !all.hasMore else { return nil }
        let items = all.items.filter {
            switch $0.attachment {
            case .photo?: filter == .photo
            case .video?: filter == .video
            default: false
            }
        }
        return Page(items: items, loaded: true)
    }

    func load(_ conversationId: String?, filter: Filter? = nil) async {
        let filter = filter ?? self.filter
        guard let conversationId, let api = SocialAPI() else {
            pages[filter, default: Page()].loaded = true
            return
        }
        guard !loading.contains(filter) else { return }
        loading.insert(filter)
        defer { loading.remove(filter) }
        do {
            let result = try await api.conversationMedia(conversationId, type: filter.type)
            if let counts = result.counts { self.counts = counts }
            pages[filter] = Page(items: result.messages, hasMore: result.hasMore, loaded: true)
        } catch {
            pages[filter, default: Page()].failed = !(error is CancellationError)
            pages[filter, default: Page()].loaded = true
        }
    }

    func more(_ conversationId: String?) async {
        let filter = filter
        guard let conversationId, let current = pages[filter], current.hasMore, !loading.contains(filter),
              let last = current.items.last, let api = SocialAPI() else { return }
        loading.insert(filter)
        if filter == self.filter { loadingMore = true }
        defer { loading.remove(filter); loadingMore = false }
        guard let result = try? await api.conversationMedia(conversationId, before: last.cursor, type: filter.type),
              var page = pages[filter] else { return }
        let known = Set(page.items.map(\.id))
        page.items += result.messages.filter { !known.contains($0.id) }
        page.hasMore = result.hasMore
        pages[filter] = page
    }
}

/// Přepínač Vše / Fotky / Videa: tři stejně široké díly v tmavé kapsli, vybraný podsvítí žlutá
/// kapsle, která mezi nimi přejede. U každého počet; prázdný filtr je ztlumený.
struct SocialChatMediaFilter: View {
    let media: SocialChatSharedMedia
    var onSelect: (SocialChatSharedMedia.Filter) -> Void
    @Namespace private var pill

    var body: some View {
        HStack(spacing: 4) {
            ForEach(SocialChatSharedMedia.Filter.allCases) { filter in
                segment(filter)
            }
        }
        .padding(4)
        .background(.white.opacity(0.06), in: Capsule())
        .overlay(Capsule().strokeBorder(.white.opacity(0.08)))
        .animation(.spring(response: 0.4, dampingFraction: 0.78), value: media.filter)
        .animation(.snappy, value: media.counts)
        .sensoryFeedback(.selection, trigger: media.filter)
    }

    private func segment(_ filter: SocialChatSharedMedia.Filter) -> some View {
        let selected = media.filter == filter
        let count = media.count(filter)
        let empty = count == 0 && filter != .all
        return Button {
            guard !selected else { return }
            onSelect(filter)
        } label: {
            HStack(spacing: 6) {
                Image(systemName: filter.icon)
                    .font(.system(size: 13, weight: .bold))
                Text(filter.title)
                    .font(.system(size: 14, weight: .bold))
                    .lineLimit(1)
                if let count {
                    Text("\(count)")
                        .font(.system(size: 12, weight: .heavy).monospacedDigit())
                        .padding(.horizontal, 6)
                        .frame(minWidth: 20, minHeight: 18)
                        .background(selected ? .black.opacity(0.14) : .white.opacity(0.1), in: Capsule())
                        .contentTransition(.numericText())
                }
            }
            .foregroundStyle(selected ? .black : .white.opacity(empty ? 0.3 : 0.75))
            .frame(maxWidth: .infinity)
            .frame(height: 38)
            .background {
                if selected {
                    Capsule()
                        .fill(Theme.brand)
                        .shadow(color: Theme.brand.opacity(0.35), radius: 10, y: 2)
                        .matchedGeometryEffect(id: "pill", in: pill)
                }
            }
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(count.map { "\(filter.title), \($0)" } ?? filter.title)
        .accessibilityAddTraits(selected ? [.isButton, .isSelected] : .isButton)
    }
}

/// Čtvercový náhled fotky nebo videa v mřížce profilu chatu.
struct SocialChatMediaThumb: View {
    let media: SocialMessageMedia
    let isVideo: Bool
    /// Kdo fotku nebo video poslal (profilovka vlevo nahoře).
    var sender: SocialAuthor?
    @State private var image: UIImage?
    @State private var failed = false
    @Environment(\.displayScale) private var displayScale

    private var path: String? { isVideo ? media.thumbUrl : media.url }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 16, style: .continuous)
        Color(white: 0.14)
            .aspectRatio(3 / 4, contentMode: .fit)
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
            .overlay(alignment: .bottom) {
                // Tmavý přechod dole, ať je délka videa čitelná i na světlé fotce.
                if isVideo {
                    LinearGradient(colors: [.clear, .black.opacity(0.55)], startPoint: .top, endPoint: .bottom)
                        .frame(height: 44)
                        .allowsHitTesting(false)
                }
            }
            .overlay(alignment: .topLeading) {
                if let sender {
                    SocialAvatar(author: sender, size: 24)
                        .padding(1.5)
                        .background(.black.opacity(0.55), in: Circle())
                        .padding(7)
                }
            }
            .overlay(alignment: .bottomTrailing) {
                if isVideo {
                    HStack(spacing: 3) {
                        Image(systemName: "play.fill")
                        if let ms = media.durationMs { Text(SocialChatMediaTile.duration(ms)) }
                    }
                    .font(.caption2.weight(.bold).monospacedDigit())
                    .foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.6), radius: 3)
                    .padding(8)
                }
            }
            .clipShape(shape)
            .overlay {
                shape.strokeBorder(LinearGradient(colors: [.white.opacity(0.16), .white.opacity(0.03)], startPoint: .top, endPoint: .bottom))
            }
            .contentShape(shape)
            .task(id: path) { await load() }
            .accessibilityElement()
            .accessibilityLabel([isVideo ? "Video" : "Fotka", sender.map { "od \($0.displayName)" }].compactMap { $0 }.joined(separator: " "))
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
        .hidesTabBarOnPhone()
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
                    SocialAvatar(author: message.author ?? other, size: 36)
                }
                VStack(alignment: .leading, spacing: 3) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(message.mine ? "Ty" : (message.author ?? other).displayName)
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

// MARK: - Obsah pod lištou

/// Profil chatu nemá pozadí lišty: obsah se těsně pod ní plynule zprůhlední, takže se nepřekrývá
/// s nadpisem ani tlačítkem zpět.
struct SocialChatFadeUnderBar: ViewModifier {
    @Environment(\.columnBarTop) private var columnBarTop

    func body(content: Content) -> some View {
        let limit = SocialChatIsland.barBottom(columnBarTop)
        content.visualEffect { content, proxy in
            let frame = proxy.frame(in: .global)
            // Celé vidět 20 pt pod lištou, pryč, než horní okraj zajede pod ni (10 pt).
            let t = (frame.minY - limit + 10) / 30
            return content.opacity(Double(min(1, max(0, t))))
        }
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
